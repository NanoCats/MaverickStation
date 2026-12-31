/// Source for the traits that hold a built-in MODsuit on its automaton
#define AMAS_BUILT_IN_SUIT_TRAIT "amas_built_in_suit"

/**
 * Some automatons are built with their MODsuit as part of the frame: the paramedic and the atmospheric technician.
 * The suit goes on in place of the backpack, folded, with the theme's own modules for the job. It cannot
 * be taken off or stripped, so it is never a free suit for whoever finds the body, and it falls apart if it ever comes
 * off some other way, like the body being torn apart. Whatever was in the backpack goes into the suit's storage.
 */
/proc/amas_give_built_in_suit(mob/living/carbon/human/automaton, suit_type)
	if(!istype(automaton) || istype(automaton.back, /obj/item/mod/control))
		return automaton?.back
	var/obj/item/mod/control/suit = new suit_type(automaton.drop_location())
	// The suit runs off the automaton's own power, not a cell anyone could take out of it
	if(suit.core)
		qdel(suit.core)
	var/obj/item/mod/core/infinite/amas_frame/frame_core = new(suit)
	frame_core.install(suit)
	// The backpack's things go along into the suit
	var/obj/item/old_back = automaton.back
	var/list/carried = list()
	if(old_back)
		for(var/obj/item/thing in old_back.contents)
			carried += thing
		automaton.temporarilyRemoveItemFromInventory(old_back, force = TRUE)
	// What hangs off the suit slot, like an officer's flashlight, would fall to the floor with the suit it hangs on
	var/obj/item/hung = automaton.s_store
	if(hung)
		automaton.temporarilyRemoveItemFromInventory(hung, force = TRUE)
		carried += hung
	// The clothes the suit's parts cover stay on: the parts go on over them when the suit comes out, and they are
	// what the unit wears while the suit is folded
	if(!automaton.equip_to_slot_if_possible(suit, ITEM_SLOT_BACK, disable_warning = TRUE))
		qdel(suit)
		if(old_back)
			automaton.equip_to_slot_if_possible(old_back, ITEM_SLOT_BACK, disable_warning = TRUE)
		return null
	for(var/obj/item/thing as anything in carried)
		if(!suit.atom_storage?.attempt_insert(thing, automaton, messages = FALSE) && !automaton.put_in_hands(thing))
			thing.forceMove(automaton.drop_location())
	qdel(old_back)
	ADD_TRAIT(suit, TRAIT_NODROP, AMAS_BUILT_IN_SUIT_TRAIT)
	for(var/obj/item/part as anything in suit.get_parts())
		ADD_TRAIT(part, TRAIT_NODROP, AMAS_BUILT_IN_SUIT_TRAIT)
	suit.name = "built-in [suit.name]"
	suit.desc += " This one is part of an AMAS automaton's frame, and comes apart if it is ever taken off."
	return suit

/// A built-in suit that came off its automaton falls apart rather than lie about for anyone to take
/obj/item/mod/control/dropped(mob/user, silent)
	. = ..()
	if(QDELETED(src) || !HAS_TRAIT_FROM(src, TRAIT_NODROP, AMAS_BUILT_IN_SUIT_TRAIT))
		return
	visible_message(span_warning("[src] comes apart, its seals and frame useless off the automaton it was built into."))
	QDEL_IN(src, 0)

/**
 * The core of a built-in suit: the automaton's own power plant. It never runs down, and it is no use to anyone
 * outside the frame, so it falls apart if it is ever taken out.
 */
/obj/item/mod/core/infinite/amas_frame
	name = "automaton frame tap"
	desc = "A power tap that feeds a MODsuit from the automaton it is built into. It is worthless on its own."

/obj/item/mod/core/infinite/amas_frame/get_chargebar_string()
	return "Frame power"

/obj/item/mod/core/infinite/amas_frame/uninstall()
	. = ..()
	if(!QDELING(src))
		QDEL_IN(src, 0)

/datum/amas_brain
	/// A MODsuit built into the automaton's frame, put on when the brain takes the body. Null for none.
	var/obj/item/mod/control/built_in_suit

/// The automaton paramedic has a medical suit built in, for whatever it walks into to fetch a body
/datum/amas_brain/paramedic
	built_in_suit = /obj/item/mod/control/pre_equipped/medical

/// Security's medic keeps its own gear
/datum/amas_brain/paramedic/brig_physician
	built_in_suit = null

/// Whether a MODsuit is built into an automaton
/proc/amas_is_built_in_suit(obj/item/thing)
	return istype(thing, /obj/item/mod/control) && HAS_TRAIT_FROM(thing, TRAIT_NODROP, AMAS_BUILT_IN_SUIT_TRAIT)

/**
 * Leadership's call after snapshot 132: a unit keeps its built-in suit folded on its back, and puts it on only when
 * it needs a module that works only with the suit on, like an officer's jetpack, or the air around it is dangerous:
 * fire, bad air, open space. It folds the suit again a little while after the last reason passes.
 */
/datum/amas_brain
	/// When the last reason to wear our built-in suit passed, while the suit is still out. Null while it is needed.
	var/suit_safe_since
	/// Until when a job wants our built-in suit kept out, like a flight outside
	var/suit_wanted_until = 0

/// Our built-in suit, if we still wear it
/datum/amas_brain/proc/own_built_in_suit()
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton))
		return null
	var/obj/item/mod/control/suit = automaton.back
	if(!amas_is_built_in_suit(suit) || suit.wearer != automaton)
		return null
	return suit

/// Whether any part of a suit is out on its wearer
/proc/amas_suit_parts_out(obj/item/mod/control/suit)
	for(var/obj/item/part as anything in suit.get_parts())
		if(part.loc != suit)
			return TRUE
	return FALSE

/// Whether a suit is running with every part out
/proc/amas_suit_fully_out(obj/item/mod/control/suit)
	if(!suit.active || suit.activating)
		return FALSE
	for(var/obj/item/part as anything in suit.get_parts())
		if(part.loc == suit)
			return FALSE
	return TRUE

/// Asks for our built-in suit to stay out for a while, and puts it on if it is folded. Returns TRUE once it is out.
/datum/amas_brain/proc/want_suit(duration = AMAS_SUIT_WANTED_FOR)
	suit_wanted_until = max(suit_wanted_until, world.time + duration)
	return deploy_built_in_suit()

/// Puts our built-in suit on, every part out. Never sleeps. Returns TRUE if it is already out and running.
/datum/amas_brain/proc/deploy_built_in_suit()
	var/obj/item/mod/control/suit = own_built_in_suit()
	if(isnull(suit) || suit.activating)
		return FALSE
	if(amas_suit_fully_out(suit))
		return TRUE
	INVOKE_ASYNC(suit, TYPE_PROC_REF(/obj/item/mod/control, quick_activation))
	return FALSE

/// Whether the air or fire around us calls for the suit
/datum/amas_brain/proc/suit_hazard()
	var/mob/living/carbon/human/worker = body
	if(worker.on_fire)
		return TRUE
	if(!isturf(worker.loc))
		return FALSE
	if(amas_out_in_space(worker.loc))
		return TRUE
	for(var/turf/open/spot in RANGE_TURFS(1, worker))
		if(!amas_spot_holds_air(spot) || (locate(/obj/effect/hotspot) in spot))
			return TRUE
		var/datum/gas_mixture/air = spot.return_air()
		if(air.return_pressure() > HAZARD_HIGH_PRESSURE || air.temperature >= BODYTEMP_HEAT_WARNING_1 || air.moles[/datum/gas/plasma] > MINIMUM_MOLE_COUNT || air.moles[/datum/gas/tritium] > MINIMUM_MOLE_COUNT)
			return TRUE
	return FALSE

/// Whether we should have our built-in suit out right now
/datum/amas_brain/proc/needs_built_in_suit()
	return world.time < suit_wanted_until || amas_flying(body) || suit_hazard()

/// Puts our built-in suit on when something calls for it, and folds it away a little while after nothing does
/datum/amas_brain/proc/manage_built_in_suit()
	var/obj/item/mod/control/suit = own_built_in_suit()
	if(isnull(suit) || suit.activating || body.stat >= SOFT_CRIT)
		return
	if(needs_built_in_suit())
		suit_safe_since = null
		if(deploy_built_in_suit() && amas_out_in_space(get_turf(body)))
			start_jetpack()
		return
	if(!suit.active && !amas_suit_parts_out(suit))
		suit_safe_since = null
		return
	if(isnull(suit_safe_since))
		suit_safe_since = world.time
	if(world.time < suit_safe_since + AMAS_SUIT_FOLD_DELAY)
		return
	fold_built_in_suit(suit)

/// Folds our built-in suit away on our back
/datum/amas_brain/proc/fold_built_in_suit(obj/item/mod/control/suit)
	var/mob/living/carbon/human/worker = body
	// What hangs in the suit slot, like an officer's sidearm, stays on the clothes the chestplate covered. With nothing
	// under the chestplate it would fall to the floor, so it goes in the suit's storage first.
	var/obj/item/hung = worker.s_store
	var/datum/mod_part/chest = suit.get_part_datum_from_slot(ITEM_SLOT_OCLOTHING)
	if(hung && chest && !chest.overslotting)
		suit.atom_storage?.attempt_insert(hung, worker, messages = FALSE)
	for(var/obj/item/part as anything in suit.get_parts())
		if(part.loc == worker)
			suit.retract(null, part, instant = TRUE)
	if(suit.check_retracted())
		suit.control_activation(is_on = FALSE)
		suit_safe_since = null
		log_activity("Folded my suit away.")
	else
		suit_safe_since = world.time

/// A walk that leaves the hull waits for the suit to come out first, when its jetpack is in a folded built-in suit.
/// Returns TRUE while we wait.
/datum/amas_brain/proc/suit_needed_for_route(atom/target)
	var/obj/item/mod/control/suit = own_built_in_suit()
	if(isnull(suit) || !(locate(/obj/item/mod/module/jetpack) in suit.modules))
		return FALSE
	var/turf/goal = get_turf(target)
	if(isnull(goal) || goal.z != body.z || (!amas_out_in_space(goal) && !amas_out_in_space(get_turf(body))))
		return FALSE
	return !want_suit()

/// Checks the suit after each step too, so it comes out at the edge of a fire or a breach, not a second later
/datum/amas_brain/proc/check_suit_on_move()
	SIGNAL_HANDLER
	if(!body.client && body.stat == STABLE)
		// Sealing and retracting the suit can wait on timed actions, which a move signal must not do
		INVOKE_ASYNC(src, PROC_REF(manage_built_in_suit))

#undef AMAS_BUILT_IN_SUIT_TRAIT
