/*
*	SIGNATURE WEAPON CASES
*
*	A locked case that holds a role's personal weapon. Unlock it with the right ID, pick one option from
*	the radial, and the case unpacks around your choice. The case stays a real case afterwards: it can be
*	locked again, it holds what it came with, and it will not take anything else.
*
*	To add a case, make a subtype, give it a list of /datum/signature_choice types and an access, and you
*	are done. To add an option to an existing case, make a new choice datum and put it on the list.
*
*	The base type is the joke one. It turns up in maintenance once in a blue moon.
*/

/// How many things a signature case holds once it is unpacked
#define SIGNATURE_CASE_SLOTS 6
/// Total weight class a signature case holds, enough for a bulky weapon and its ammunition
#define SIGNATURE_CASE_TOTAL_STORAGE 16
/// How much of a beating the case takes before the lock gives way
#define SIGNATURE_CASE_LOCK_STRENGTH 250
/// What an issued signature weapon is protected from, so a steal objective can never become impossible
#define SIGNATURE_WEAPON_PROTECTION (INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF)

/// Cached radial previews, keyed by item type. Spawning a real item once per round is cheaper than getting the overlays wrong.
GLOBAL_LIST_EMPTY(signature_case_previews)
/// One instance of each /datum/signature_choice, keyed by type
GLOBAL_LIST_EMPTY(signature_choices)

/// Returns the shared instance of a signature choice type
/proc/get_signature_choice(choice_type)
	var/datum/signature_choice/choice = GLOB.signature_choices[choice_type]
	if(isnull(choice))
		choice = new choice_type
		GLOB.signature_choices[choice_type] = choice
	return choice

/obj/item/storage/toolbox/guncase/signature
	name = "signature weapon case"
	desc = "A strange, banged up gun case in Jumpsuit Grey. It reeks of shitty booze and gunpowder."
	icon = 'modular_~maverick/icons/obj/signature_case_gags.dmi'
	icon_state = "case_signature"
	greyscale_config = /datum/greyscale_config/signature_case
	greyscale_colors = "#B3B3B3#5A5D63"
	flags_1 = parent_type::flags_1 | NO_NEW_GAGS_PREVIEW_1
	material_flags = NONE
	max_integrity = SIGNATURE_CASE_LOCK_STRENGTH
	resistance_flags = INDESTRUCTIBLE
	/// If set, only an ID with this trim works the lock, and access is ignored. The gun for poor people.
	var/datum/id_trim/required_trim = /datum/id_trim/job/assistant
	weapon_to_spawn = null
	extra_to_spawn = null
	/// The options this case offers, as /datum/signature_choice types
	var/list/choices = list(
		/datum/signature_choice/surplus/regal_pipegun,
		/datum/signature_choice/surplus/heroic_musket,
	)
	/// Things packed in no matter what gets picked
	var/list/bonus_contents = list(
		/obj/item/reagent_containers/cup/glass/bottle/hooch,
		/obj/item/bedsheet/rev,
	)
	/// Types the case accepts back on top of whatever it was unpacked with
	var/list/extra_holdables = list(
		/obj/item/ammo_box,
		/obj/item/ammo_casing/junk,
	)
	/// Groups this case's picks in the blackbox tally
	var/blackbox_id = "surplus"
	/// The steal objective that tracks this case and the weapon it hands out, if any
	var/datum/objective_item/steal/signature_weapon/objective_item_type
	/// Shown on examine while the case is unlocked but still unopened
	var/unlocked_flavor = "Whatever is in here, it has been in here for a while."
	/// Shown on examine only to someone holding the case
	var/held_flavor = "Abstract."
	/// Is the case's lock still engaged
	var/case_locked = TRUE
	/// Registered name this case has been stamped to, the way a claimed personal locker is. Blank means
	/// unclaimed and the lock works on access alone. Set when a case is issued through the loadout.
	var/keyed_to
	/// Whether someone else holding the right access can still work the lock on a keyed case. Leaving
	/// this TRUE is what lets security confiscate one; FALSE makes a keyed case openable by its owner only.
	var/allow_confiscation = TRUE
	/// Has a weapon been picked from the case yet
	var/weapon_chosen = FALSE
	/// Whether the lock has been forced open
	var/lock_broken = FALSE
	/// Cosmetic damage tally. The case is genuinely indestructible, so nothing here is real integrity;
	/// it exists so the case can complain convincingly and so the lock has something to give way to.
	var/scuffing = 0

/obj/item/storage/toolbox/guncase/signature/PopulateContents()
	return

/obj/item/storage/toolbox/guncase/signature/Initialize(mapload)
	. = ..()
	atom_storage.set_locked(STORAGE_FULLY_LOCKED)
	atom_storage.max_slots = SIGNATURE_CASE_SLOTS
	atom_storage.max_total_storage = SIGNATURE_CASE_TOTAL_STORAGE
	atom_storage.max_specific_storage = WEIGHT_CLASS_BULKY
	register_context()

/obj/item/storage/toolbox/guncase/signature/add_stealing_item_objective()
	if(isnull(objective_item_type))
		return
	return add_item_to_steal(src, initial(objective_item_type.targetitem))

/obj/item/storage/toolbox/guncase/signature/add_context(atom/source, list/context, obj/item/held_item, mob/user)
	if(isnull(held_item) || lock_broken || isnull(held_item.GetID()))
		return NONE
	context[SCREENTIP_CONTEXT_LMB] = case_locked ? "Unlock with ID" : "Lock with ID"
	return CONTEXTUAL_SCREENTIP_SET

/// The case never actually loses integrity. It keeps its own tally of the beating instead, reports
/// that as though it were real damage, and pops its lock when the tally gets high enough. Until a
/// weapon has been chosen there is nothing inside to spill, so it must never be destroyed outright.
/obj/item/storage/toolbox/guncase/signature/take_damage(damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armour_penetration)
	. = ..()
	if(isnull(damage_amount) || damage_amount <= 0)
		return
	scuffing += damage_amount
	if(scuffing < max_integrity)
		return
	scuffing = 0
	break_lock()

/obj/item/storage/toolbox/guncase/signature/examine(mob/user)
	. = ..()
	if(held_flavor && user.is_holding(src))
		. += span_hypnophrase(held_flavor)
	if(lock_broken)
		. += span_notice("The lock appears to be broken.")
	else if(!case_locked && !weapon_chosen)
		. += span_notice(unlocked_flavor)
	var/wear = (scuffing / max_integrity) * 100
	switch(wear)
		if(1 to 25)
			. += "It looks a little scuffed."
		if(25 to 60)
			. += "It looks slightly damaged."
		if(60 to 90)
			. += "It appears heavily damaged."
		if(90 to INFINITY)
			. += span_warning("It's falling apart!")

/// Forces the lock and leaves the case intact
/obj/item/storage/toolbox/guncase/signature/proc/break_lock()
	if(lock_broken)
		return
	lock_broken = TRUE
	case_locked = FALSE
	playsound(src, 'sound/effects/structure_stress/pop3.ogg', 60, TRUE)
	atom_storage.set_locked(weapon_chosen ? STORAGE_NOT_LOCKED : STORAGE_FULLY_LOCKED)
	update_appearance()

/obj/item/storage/toolbox/guncase/signature/update_icon_state()
	. = ..()
	if(opened)
		return
	if(lock_broken)
		icon_state = "[initial(icon_state)]-broken"
		return
	if(case_locked)
		return
	icon_state = "[initial(icon_state)]_unlocked"

/// Whether this ID is allowed to work the lock
/obj/item/storage/toolbox/guncase/signature/proc/can_unlock(obj/item/card/id/id_card)
	if(keyed_to)
		if(id_card.registered_name == keyed_to)
			return TRUE
		// Not the owner. Anyone with the case's own access can still get it open unless that is switched off,
		// because a case literally nobody else can open is an antagonist's dream.
		return allow_confiscation && check_access(id_card)
	if(required_trim)
		return istype(id_card.trim, required_trim)
	return check_access(id_card)

/obj/item/storage/toolbox/guncase/signature/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	var/obj/item/card/id/id_card = tool.GetID()
	if(isnull(id_card))
		return NONE
	if(!can_unlock(id_card))
		balloon_alert(user, "access denied!")
		playsound(src, 'sound/machines/buzz/buzz-sigh.ogg', 30, TRUE)
		return ITEM_INTERACT_BLOCKING
	if(!case_locked && opened)
		balloon_alert(user, "close the lid first!")
		return ITEM_INTERACT_BLOCKING
	if(lock_broken)
		balloon_alert(user, "lock is broken!")
		return ITEM_INTERACT_BLOCKING
	case_locked = !case_locked
	// the storage itself only opens up once something has actually been put in it
	atom_storage.set_locked(case_locked || !weapon_chosen ? STORAGE_FULLY_LOCKED : STORAGE_NOT_LOCKED)
	if(case_locked)
		atom_storage.hide_contents(user)
	balloon_alert(user, case_locked ? "case locked" : "case unlocked")
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	update_appearance()
	return ITEM_INTERACT_SUCCESS

/obj/item/storage/toolbox/guncase/signature/attack_hand_secondary(mob/user, list/modifiers)
	if(!weapon_chosen)
		balloon_alert(user, "it won't budge!")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	return ..()

/obj/item/storage/toolbox/guncase/signature/attack_self(mob/user)
	if(case_locked)
		balloon_alert(user, "it's locked!")
		return
	if(!weapon_chosen)
		choose_weapon(user)
		return
	return ..()

/obj/item/storage/toolbox/guncase/signature/click_alt(mob/user)
	if(case_locked)
		balloon_alert(user, "it's locked!")
		return CLICK_ACTION_BLOCKING
	if(!weapon_chosen)
		balloon_alert(user, "pick a weapon first!")
		return CLICK_ACTION_BLOCKING
	return ..()

/// Offers the user a radial menu of the case's options, then unpacks the case around their choice
/obj/item/storage/toolbox/guncase/signature/proc/choose_weapon(mob/user)
	var/list/radial_options = list()
	var/list/name_to_choice = list()
	for(var/choice_type in choices)
		var/datum/signature_choice/choice = get_signature_choice(choice_type)
		var/datum/radial_menu_choice/option = new
		option.image = choice.get_preview()
		option.info = span_boldnotice(choice.blurb)
		radial_options[choice.name] = option
		name_to_choice[choice.name] = choice

	var/picked_name = show_radial_menu(user, src, radial_options, require_near = TRUE, tooltips = TRUE, autopick_single_option = FALSE)
	if(!picked_name || weapon_chosen || QDELETED(src))
		return
	if(!user.can_perform_action(src, NEED_DEXTERITY|NEED_HANDS|ALLOW_RESTING))
		return
	unpack(user, name_to_choice[picked_name])

/// Fills the case around the chosen option and hands the signature weapon over to the steal objective
/obj/item/storage/toolbox/guncase/signature/proc/unpack(mob/user, datum/signature_choice/choice)
	weapon_chosen = TRUE
	atom_storage.set_locked(STORAGE_NOT_LOCKED)
	for(var/bonus_path in bonus_contents)
		new bonus_path(src)
	var/obj/item/signature_weapon = choice.unpack(src)

	// the case only takes back what it came with, plus spare ammunition
	var/list/holdable = extra_holdables.Copy()
	for(var/obj/item/packed in src)
		holdable |= packed.type
	atom_storage.set_holdable(holdable)
	// set_holdable rebuilds this from initial(name), and the abstract ammo box's name is a placeholder
	atom_storage.can_hold_description = "whatever it was packed with, and spare ammunition"
	calibrate_storage()

	if(signature_weapon)
		issue_signature_weapon(signature_weapon)

	// tallied so maintainers can see which option actually gets picked round to round
	SSblackbox.record_feedback("nested tally", "signature_case_choice", 1, list(blackbox_id, choice.name))
	user.log_message("chose [choice.name] from [src]", LOG_GAME)
	balloon_alert(user, "case unpacked")
	atom_storage.show_contents(user)

/// Shrinks the case to fit exactly what it was packed with. A signature case is a fitted case, not a
/// general-purpose box: once it has been unpacked it holds its own kit and nothing on top of it. The
/// generous limits it starts with only exist so that unpacking has room to work.
/obj/item/storage/toolbox/guncase/signature/proc/calibrate_storage()
	if(isnull(atom_storage) || !length(contents))
		return
	var/slots = 0
	var/total = 0
	var/biggest = WEIGHT_CLASS_TINY
	for(var/obj/item/packed in contents)
		slots++
		total += packed.w_class
		biggest = max(biggest, packed.w_class)
	atom_storage.max_slots = slots
	atom_storage.max_total_storage = total
	atom_storage.max_specific_storage = biggest

/// Points this role's steal objective at the weapon, and protects it so the objective can always be done
/obj/item/storage/toolbox/guncase/signature/proc/issue_signature_weapon(obj/item/signature_weapon)
	if(isnull(objective_item_type))
		return
	signature_weapon.resistance_flags |= SIGNATURE_WEAPON_PROTECTION
	var/datum/objective_item/steal/signature_weapon/objective_item = locate(objective_item_type) in GLOB.possible_items
	objective_item?.register_issued_weapon(signature_weapon)

/*
*	CHOICES
*/

/// One option offered by a signature case
/datum/signature_choice
	/// Shown on the radial and in the logs. Must be unique within a case.
	var/name = "nothing at all"
	/// One line shown when hovering the option
	var/blurb = "There is nothing in here."
	/// What actually comes out of the case
	var/obj/item/item_path
	/// If the weapon ships inside a container, like a holster or a sheath, the weapon's own type.
	/// The weapon, not the container, is what thieves get told to steal.
	var/obj/item/signature_path
	/// What the radial shows, if not item_path
	var/obj/item/preview_path
	/// Anything else packed alongside, as typepath = how many
	var/list/extras

/// Spawns this option into the case. Returns the signature weapon.
/datum/signature_choice/proc/unpack(obj/item/storage/toolbox/guncase/signature/case)
	var/obj/item/issued = new item_path(case)
	for(var/extra_path in extras)
		for(var/count in 1 to extras[extra_path])
			new extra_path(case)
	if(isnull(signature_path))
		return issued
	return locate(signature_path) in issued.get_all_contents()

/// Returns an image of the real item, overlays and all, for the radial menu
/datum/signature_choice/proc/get_preview()
	var/obj/item/shown_path = preview_path || item_path
	var/cached_appearance = GLOB.signature_case_previews[shown_path]
	if(isnull(cached_appearance))
		var/obj/item/sample = new shown_path()
		cached_appearance = sample.appearance
		GLOB.signature_case_previews[shown_path] = cached_appearance
		qdel(sample)
	var/image/preview = new
	preview.appearance = cached_appearance
	return preview

/datum/signature_choice/surplus/regal_pipegun
	name = "Regal Pipegun"
	blurb = "A crown for the commoner. It fires whatever you can fit down the barrel, and you can fit a lot of things down this barrel."
	item_path = /obj/item/gun/ballistic/rifle/boltaction/pipegun/prime
	extras = list(/obj/effect/spawner/random/junk_shell = 4)

/datum/signature_choice/surplus/heroic_musket
	name = "Heroic Laser Musket"
	blurb = "Turn the crank. Pull the trigger. Turn the crank. Pull the trigger. Turn the crank. The revolution will not be quick."
	item_path = /obj/item/gun/energy/laser/musket/prime

/*
*	OBJECTIVES
*/

/// Steal objective for a role's signature weapon. Points at the locked case until it is opened,
/// then follows whatever the owner took out of it.
/datum/objective_item/steal/signature_weapon
	name = "a strange grey gun case"
	targetitem = /obj/item/storage/toolbox/guncase/signature
	exists_on_map = TRUE
	difficulty = 3
	steal_hint = "A locked gun case. Once it has been opened, whatever its owner chose from it."
	/// Who the weapon belongs to, for the objective text
	var/owner_title = "nobody's"
	/// Every weapon this role's case has handed out
	var/list/datum/weakref/issued_weapons = list()

/datum/objective_item/steal/signature_weapon/check_special_completion(obj/item/thing)
	// another gun of the same make does not count, only the one that came out of the case
	for(var/datum/weakref/issued_ref as anything in issued_weapons)
		if(issued_ref.resolve() == thing)
			return TRUE
	// an unopened case still has the weapon in it, an emptied one is just luggage
	if(istype(thing, /obj/item/storage/toolbox/guncase/signature))
		var/obj/item/storage/toolbox/guncase/signature/case = thing
		return !case.weapon_chosen
	return FALSE

/// Starts tracking a weapon that just came out of the case, and tells anyone already after it what changed
/datum/objective_item/steal/signature_weapon/proc/register_issued_weapon(obj/item/signature_weapon)
	issued_weapons += WEAKREF(signature_weapon)
	altitems |= signature_weapon.type
	name = "[signature_weapon.name], [owner_title] signature weapon"

	for(var/datum/objective/steal/steal_objective in GLOB.objectives)
		if(steal_objective.targetinfo != src)
			continue
		steal_objective.explanation_text = "Steal [name]."
		for(var/datum/mind/owner as anything in steal_objective.get_owners())
			if(isnull(owner.current))
				continue
			to_chat(owner.current, span_notice("Your objective has been updated: [steal_objective.explanation_text]"))
			for(var/datum/antagonist/antag as anything in owner.antag_datums)
				antag.update_static_data(owner.current)

#undef SIGNATURE_CASE_SLOTS
#undef SIGNATURE_CASE_TOTAL_STORAGE
#undef SIGNATURE_CASE_LOCK_STRENGTH
#undef SIGNATURE_WEAPON_PROTECTION
