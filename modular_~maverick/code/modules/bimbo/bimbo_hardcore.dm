// Hardcore bimbofication: permanent, absolute, and announced like it means it.
// Ways in: the quirk's Hardcore box, or a third reality overwrite (Bimbonium overdoses, from pulses or pills).

/datum/component/bimbo
	/// Hardcore: intensity is pinned at max for good
	var/hardcore = FALSE
	/// Reality overwrites so far. The third one makes it permanent.
	var/overwrites = 0

/// Counts an overwrite, warns on the second, and makes the third permanent.
/datum/component/bimbo/proc/count_overwrite()
	if(hardcore)
		return
	overwrites++
	var/mob/living/carbon/human/holder = parent
	if(overwrites == BIMBO_HARDCORE_WARNING_OVERWRITES)
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(to_chat), holder, boxed_message(span_userdanger("Something about you feels... loose. Like one more push of pink and you'll stay this way forever. Like, permanently permanently."))), BIMBO_OVERWRITE_KNOCKOUT + 2 SECONDS)
	else if(overwrites >= BIMBO_HARDCORE_OVERWRITES)
		holder.gain_trauma(/datum/brain_trauma/very_special/bimbo_hardcore, TRAUMA_RESILIENCE_ABSOLUTE)

/datum/brain_trauma/very_special/bimbo_hardcore
	name = "Total Bimbofication"
	desc = "The patient's personality has been overwritten by something pink, giggly and very sure of itself. No known treatment."
	scan_desc = "total bimbofication"
	gain_text = ""
	lose_text = span_notice("The pink haze finally lifts. You feel like yourself again.")
	can_gain = TRUE
	random_gain = FALSE
	resilience = TRAUMA_RESILIENCE_ABSOLUTE

/datum/brain_trauma/very_special/bimbo_hardcore/on_gain()
	. = ..()
	var/mob/living/carbon/human/human_owner = owner
	if(!istype(human_owner))
		return
	var/datum/component/bimbo/bimbo = human_owner.GetComponent(/datum/component/bimbo) || human_owner.AddComponent(/datum/component/bimbo)
	if(!bimbo)
		return
	bimbo.hardcore = TRUE
	bimbo.apply_pink_hud()
	COOLDOWN_START(bimbo, attack_cooldown, BIMBO_ATTACK_MIN_GAP)
	// The third overwrite just happened, so there is nothing left to change. It simply stays this time.
	if(bimbo.overwrites >= BIMBO_HARDCORE_OVERWRITES)
		bimbo.refresh()
		to_chat(owner, span_userlove("Something deep in your head goes click. This time, it's staying."))
		return
	// The onset grows the body on cue, so hold the gradual growth until it is done
	bimbo.transforming = TRUE
	bimbo.refresh()
	bimbo.hardcore_onset_step(1)

/datum/brain_trauma/very_special/bimbo_hardcore/on_lose(silent)
	var/datum/component/bimbo/bimbo = owner.GetComponent(/datum/component/bimbo)
	if(bimbo)
		bimbo.hardcore = FALSE
		bimbo.remove_pink_hud()
		bimbo.refresh()
	return ..()

// LustWish pills: two of them is an overdose.
/obj/item/reagent_containers/applicator/pill/bimbonium
	name = "Bimbonium pill"
	desc = "A glittery pink pill shaped like a pair of lips. LustWish warns not to take more than one."
	icon_state = "pill_happy"
	list_reagents = list(/datum/reagent/drug/aphrodisiac/bimbonium = BIMBONIUM_PILL_DOSE)

/obj/item/reagent_containers/applicator/pill/bimbonium/Initialize(mapload)
	. = ..()
	add_atom_colour(BIMBO_LUSTWISH_PINK, FIXED_COLOUR_PRIORITY)

/obj/item/storage/pill_bottle/bimbonium
	name = "LustWish Bimbonium pills"
	desc = "A pink bottle of pink pills. The label says \"Take ONE. Results may be permanent. Like, totally.\""
	spawn_count = 4
	spawn_type = /obj/item/reagent_containers/applicator/pill/bimbonium

/obj/machinery/vending/dorms/build_inventories(start_empty)
	contraband[/obj/item/storage/pill_bottle/bimbonium] = 2
	return ..()

/datum/component/bimbo
	COOLDOWN_DECLARE(attack_cooldown)

/// Hardcore upkeep, every few life ticks: new IDs turn back, and now and then a pink attack.
/datum/component/bimbo/proc/hardcore_upkeep()
	if(transforming)
		return
	reslut_new_id()
	try_pink_attack()

/// Hardcore is permanent, so a fresh ID from the HoP only lasts until you hold it
/datum/component/bimbo/proc/reslut_new_id()
	var/mob/living/carbon/human/holder = parent
	var/obj/item/card/id/advanced/card = holder.get_idcard(hand_first = FALSE)
	if(!istype(card) || card.assignment == BIMBO_ID_ASSIGNMENT)
		return
	overwrite_job()
	to_chat(holder, span_userlove("[card] shimmers. Huh. It says [BIMBO_ID_ASSIGNMENT]. Like, obviously."))

// The pink HUD: hardcore holders get Midnight, but pink.

/datum/component/bimbo/proc/apply_pink_hud()
	var/mob/living/carbon/human/holder = parent
	// Logging in puts the player's own style back, so paint it pink again after
	RegisterSignal(holder, COMSIG_MOB_LOGIN, PROC_REF(on_login), override = TRUE)
	holder.hud_used?.update_ui_style(BIMBO_UI_STYLE)

/datum/component/bimbo/proc/remove_pink_hud()
	var/mob/living/carbon/human/holder = parent
	UnregisterSignal(holder, COMSIG_MOB_LOGIN)
	holder.hud_used?.update_ui_style(ui_style2icon(holder.client?.prefs?.read_preference(/datum/preference/choiced/ui_style)))

/datum/component/bimbo/proc/on_login()
	SIGNAL_HANDLER
	var/mob/living/carbon/human/holder = parent
	holder.hud_used?.update_ui_style(BIMBO_UI_STYLE)

// The LustWish retainer: overwritten accounts get paid extra every payday. They were hired for their body.

/datum/bank_account
	/// LustWish pays this account a retainer every payday. Set by a bimbo reality overwrite.
	var/bimbo_retainer = FALSE

/datum/bank_account/payday(amount_of_paychecks, free = FALSE, skippable = FALSE, event = "Payday")
	. = ..()
	if(!. || !bimbo_retainer)
		return
	adjust_money(BIMBO_RETAINER, "LustWish: Talent Retainer")
	bank_card_talk("LustWish Talent Retainer: [BIMBO_RETAINER] [MONEY_SYMBOL] deposited. Thanks for being so easy on the eyes!")
