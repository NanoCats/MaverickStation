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
	bimbo.refresh()
	to_chat(owner, span_userlove("Something deep in your head goes click. Pink, pink, pink..."))
	// Like a werewolf: a few seconds of normal, then the change takes you
	addtimer(CALLBACK(bimbo, TYPE_PROC_REF(/datum/component/bimbo, reality_overwrite)), BIMBO_HARDCORE_TURN_DELAY)

/datum/brain_trauma/very_special/bimbo_hardcore/on_lose(silent)
	var/datum/component/bimbo/bimbo = owner.GetComponent(/datum/component/bimbo)
	if(bimbo)
		bimbo.hardcore = FALSE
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
