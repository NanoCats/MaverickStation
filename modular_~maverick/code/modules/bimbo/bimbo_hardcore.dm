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
	lose_text = ""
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
	// Transfers inherit the completed identity without a new blackout or wardrobe change.
	if(human_owner.mind?.GetComponent(/datum/component/bimbo_history))
		bimbo.refresh(instant = TRUE)
		return
	// The third overwrite just happened, so there is nothing left to change. It simply stays this time.
	if(bimbo.overwrites >= BIMBO_HARDCORE_OVERWRITES)
		bimbo.remember_identity()
		bimbo.refresh()
		to_chat(owner, span_notice("Reality Overwrite is now permanent."))
		return
	// The onset grows the body on cue, so hold the gradual growth until it is done
	if(!bimbo.transforming)
		bimbo.transforming = TRUE
		bimbo.hardcore_onset_step(1)

/datum/brain_trauma/very_special/bimbo_hardcore/on_lose(silent)
	var/datum/component/bimbo/bimbo = owner.GetComponent(/datum/component/bimbo)
	if(bimbo && owner.mind?.GetComponent(/datum/component/bimbo_history))
		return ..()
	if(bimbo)
		bimbo.hardcore = FALSE
		bimbo.remove_pink_hud()
		bimbo.refresh()
	return ..()

// LustWish pills: two of them is an overdose.
/obj/item/reagent_containers/applicator/pill/bimbonium
	name = "Bimbonium pill"
	desc = "A glittery pink pill shaped like a little heart. LustWish warns not to take more than one."
	// The pink candy heart sprite is already pill sized, so it needs no tint.
	icon = 'icons/obj/holiday/holiday_misc.dmi'
	icon_state = "candyheart"
	list_reagents = list(/datum/reagent/drug/aphrodisiac/bimbonium = BIMBONIUM_PILL_DOSE)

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

/// Maintain the cover identity without replaying the transformation.
/datum/component/bimbo/proc/hardcore_upkeep()
	if(transforming)
		return
	reslut_new_id()

/// Hardcore is permanent, so a fresh ID only lasts until you wear it or pick it up
/datum/component/bimbo/proc/reslut_new_id()
	var/mob/living/carbon/human/holder = parent
	for(var/obj/item/card/id/advanced/card as anything in get_ids_in_use())
		if(card.assignment == BIMBO_ID_ASSIGNMENT && (card.trim_assignment_override == BIMBO_ID_ASSIGNMENT || card.trim?.assignment == BIMBO_ID_ASSIGNMENT))
			continue
		overwrite_job()
		to_chat(holder, span_userlove("[card] shimmers. Huh. It says [BIMBO_ID_ASSIGNMENT]. Like, obviously."))
		return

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

/// A completed overwrite belongs to this mind, even during a temporary nonhuman transfer.
/datum/component/bimbo/proc/remember_identity()
	var/mob/living/carbon/human/holder = parent
	if(holder.mind && !holder.mind.GetComponent(/datum/component/bimbo_history))
		holder.mind.AddComponent(/datum/component/bimbo_history, lipstick_color)

/datum/component/bimbo_history
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/gloss_color

/datum/component/bimbo_history/Initialize(color)
	if(!istype(parent, /datum/mind))
		return COMPONENT_INCOMPATIBLE
	gloss_color = color

/datum/component/bimbo_history/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MIND_TRANSFERRED, PROC_REF(on_transfer))

/datum/component/bimbo_history/UnregisterFromParent()
	UnregisterSignal(parent, COMSIG_MIND_TRANSFERRED)

/datum/component/bimbo_history/proc/on_transfer(datum/mind/source, mob/living/old_body)
	SIGNAL_HANDLER
	if(ishuman(old_body) && !QDELETED(old_body))
		UnregisterSignal(old_body, COMSIG_MOB_LOGIN)
		var/mob/living/carbon/human/previous = old_body
		var/datum/component/bimbo/old_effect = previous.GetComponent(/datum/component/bimbo)
		if(old_effect?.hardcore)
			previous.cure_trauma_type(/datum/brain_trauma/very_special/bimbo_hardcore, TRAUMA_RESILIENCE_ABSOLUTE)
			if(!QDELETED(old_effect))
				qdel(old_effect)
	if(ishuman(source.current))
		if(!source.current.client)
			RegisterSignal(source.current, COMSIG_MOB_LOGIN, PROC_REF(on_return), override = TRUE)
		else
			addtimer(CALLBACK(src, PROC_REF(restore_identity), source.current), 1)

/datum/component/bimbo_history/proc/on_return(mob/living/carbon/human/body)
	SIGNAL_HANDLER
	UnregisterSignal(body, COMSIG_MOB_LOGIN)
	addtimer(CALLBACK(src, PROC_REF(restore_identity), body), 1)

/datum/component/bimbo_history/proc/restore_identity(mob/living/carbon/human/body)
	var/datum/mind/identity = parent
	if(QDELETED(body) || identity.current != body || !bimbo_quirk_allowed(body.client?.prefs))
		return
	var/datum/component/bimbo/effect = body.GetComponent(/datum/component/bimbo) || body.AddComponent(/datum/component/bimbo)
	if(!effect || effect.hardcore)
		return
	effect.lipstick_color = gloss_color
	effect.hardcore = TRUE
	body.gain_trauma(/datum/brain_trauma/very_special/bimbo_hardcore, TRAUMA_RESILIENCE_ABSOLUTE)
	if(!body.has_trauma_type(/datum/brain_trauma/very_special/bimbo_hardcore))
		effect.apply_pink_hud()
	effect.refresh(instant = TRUE)
	effect.overwrite_job()
	effect.queue_record_update()
