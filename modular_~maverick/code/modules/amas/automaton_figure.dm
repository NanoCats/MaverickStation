/**
 * Automaton figures: each humanoid automaton gets a random chest and rear from a sensible range, so the crew does not all
 * look stamped from one mould. The sizes are real genital organs, so size chems like succubus milk work on them.
 */

/// Breast sizes female automatons can roll, by weight. 1 is an A cup, 5 an E cup. Nothing bigger.
/datum/amas_globals/var/list/breast_sizes = list("1" = 2, "2" = 4, "3" = 4, "4" = 3, "5" = 2)
/// The plating colours of an automaton frame: the grey of its chest, then the gunmetal of its limbs for the shading and detail
#define AMAS_FRAME_COLOURS list("#707078", "#484751", "#2F2E3B")

/// Butt sizes any automaton can roll, by weight. 1 is average, 4 is hefty. Nothing bigger.
/datum/amas_globals/var/list/butt_sizes = list("1" = 4, "2" = 4, "3" = 2, "4" = 1)

/**
 * The content preferences an automaton answers yes to. Automatons have no player behind them, so they cannot hold
 * preferences of their own. They take size changes from chems. Nothing that adds, removes or swaps parts.
 */
/datum/amas_globals/var/list/automaton_erp_prefs

/// Reads a size chem's content preference for a mob. Players answer from their prefs, automatons from the list above.
/proc/amas_aphro_pref(mob/living/carbon/human/target, pref_type)
	if(isnull(target))
		return FALSE
	if(!target.client && istype(target.dna?.species, /datum/species/android/amas_automaton))
		return !!GLOB.amas.automaton_erp_prefs[pref_type]
	// Players read their own prefs, and debug consent covers everyone else
	return target.mob_consents(pref_type)

/// Gives a fresh automaton its random figure. Breasts for female frames, a butt for everyone.
/proc/amas_give_figure(mob/living/carbon/human/automaton)
	if(CONFIG_GET(flag/disable_erp_preferences) || CONFIG_GET(flag/disable_lewd_items))
		return
	var/datum/dna/dna = automaton.dna
	if(automaton.gender == FEMALE)
		dna.features["breasts_size"] = text2num(pick_weight(GLOB.amas.breast_sizes))
		// Plated to match the frame, not skin toned: the limbs are metal
		dna.features["breasts_uses_skincolor"] = FALSE
		// The skin tone sprites are shaded like skin, nipples and all, and come out pale over the plating
		dna.features["breasts_uses_skintones"] = FALSE
		dna.features["breasts_lactation"] = FALSE
		amas_grow_part(automaton, ORGAN_SLOT_BREASTS, /obj/item/organ/genital/breasts, "Pair (Alt)")
	dna.features["butt_size"] = text2num(pick_weight(GLOB.amas.butt_sizes))
	dna.features["butt_uses_skincolor"] = FALSE
	dna.features["butt_uses_skintones"] = FALSE
	amas_grow_part(automaton, ORGAN_SLOT_BUTT, /obj/item/organ/genital/butt)

/proc/amas_grow_part(mob/living/carbon/human/automaton, slot, part_type, sprite_name = "Pair")
	var/obj/item/organ/genital/old_part = automaton.get_organ_slot(slot)
	if(old_part)
		qdel(old_part)
	automaton.dna.mutant_bodyparts[slot] = list(MUTANT_INDEX_NAME = sprite_name, MUTANT_INDEX_COLOR_LIST = AMAS_FRAME_COLOURS)
	// Examine reads the species copy of the parts list, which was made when the species was set. Without this there is no
	// "exposed genitals" line and no size to look closer at.
	automaton.dna.species.mutant_bodyparts[slot] = automaton.dna.mutant_bodyparts[slot].Copy()
	var/obj/item/organ/genital/part = new part_type
	part.build_from_dna(automaton.dna, slot)
	part.Insert(automaton, FALSE, FALSE)
	return part

#undef AMAS_FRAME_COLOURS

/datum/amas_globals/New()
	. = ..()
	automaton_erp_prefs = typecacheof(list(
	/datum/preference/toggle/erp,
	/datum/preference/toggle/erp/breast_enlargement,
	/datum/preference/toggle/erp/breast_shrinkage,
	/datum/preference/toggle/erp/penis_enlargement,
	/datum/preference/toggle/erp/penis_shrinkage,
), only_root_path = TRUE)
