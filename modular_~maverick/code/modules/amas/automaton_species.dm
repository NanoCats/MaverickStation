/// The body AMAS automatons are built on. A human frame with full cybernetics, head and torso included.
/datum/species/android/amas_automaton
	name = "AMAS Unit"
	id = SPECIES_AMAS_AUTOMATON
	changesource_flags = MIRROR_BADMIN
	// Always show the real species name and lore in the examine panel. Automatons have no character prefs to fill them in.
	lore_protected = TRUE
	// Synth brain and synthetic parts, so the same reboot surgery that revives synths revives automatons
	mutantbrain = /obj/item/organ/brain/synth/amas_automaton
	// A synth liver and stomach, so automatons take synth chems like synths do. Size chems like succubus milk included.
	mutantliver = /obj/item/organ/liver/synth
	mutantstomach = /obj/item/organ/stomach/synth
	reagent_flags = PROCESS_SYNTHETIC
	bodypart_overrides = list(
		BODY_ZONE_HEAD = /obj/item/bodypart/head/robot/android/amas_automaton,
		BODY_ZONE_CHEST = /obj/item/bodypart/chest/robot/android/amas_automaton,
		BODY_ZONE_L_ARM = /obj/item/bodypart/arm/left/robot/advanced/amas_automaton,
		BODY_ZONE_R_ARM = /obj/item/bodypart/arm/right/robot/advanced/amas_automaton,
		BODY_ZONE_L_LEG = /obj/item/bodypart/leg/left/robot/advanced/amas_automaton,
		BODY_ZONE_R_LEG = /obj/item/bodypart/leg/right/robot/advanced/amas_automaton,
	)

// The synth brain does not carry the traits a normal brain gives, so the frame provides them. Without these an automaton cannot pull a trigger or read.
// The android frame it is built on is also fireproof and heatproof. Automatons are not: they catch fire and burn like a synth does.
// They stay vacuum and cold rated, since the frontier frames are built for hull work.
// They run on oil like synths do: they bleed it, and a medic can top it up. With no heart to stop, it needs no pump.
// They wear underwear like synths do.
// They overdose like synths do. The android frame is overdose immune, which kept size chems like succubus milk from ever overdosing.
/datum/species/android/amas_automaton/New()
	. = ..()
	inherent_traits = inherent_traits + list(TRAIT_ADVANCEDTOOLUSER, TRAIT_LITERATE, TRAIT_CAN_STRIP) - list(TRAIT_LIVERLESS_METABOLISM, TRAIT_NOFIRE, TRAIT_RESISTHEAT, TRAIT_NOBLOOD, TRAIT_NO_UNDERWEAR, TRAIT_OVERDOSEIMMUNE)

/// The synth brain sits in the chest, so losing the head leaves it running. Pulling the brain itself still ends the unit,
/// like it would for anyone else: the synth brain drops the vital flag a normal brain has, and this puts it back.
/obj/item/organ/brain/synth/amas_automaton
	organ_flags = ORGAN_ROBOTIC | ORGAN_SYNTHETIC_FROM_SPECIES | ORGAN_VITAL

// The head and torso match the advanced robotic limbs: dark plating with cyan lights that glow in the dark.
/obj/item/bodypart/head/robot/android/amas_automaton
	name = "advanced cyborg head"
	desc = "A dark plated cyborg head built by Micron Control Systems, made to match its advanced robotic limbs."
	custom_materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 10, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 3, /datum/material/gold = SHEET_MATERIAL_AMOUNT * 3, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	icon_static = 'modular_~maverick/icons/mob/augmentation/amas_frame.dmi'
	icon = 'modular_~maverick/icons/mob/augmentation/amas_frame.dmi'
	bodytype = BODYTYPE_ROBOTIC | BODYTYPE_SYNTHETIC
	is_emissive = TRUE

/obj/item/bodypart/chest/robot/android/amas_automaton
	name = "advanced cyborg torso"
	desc = "A dark plated cyborg torso built by Micron Control Systems, made to match its advanced robotic limbs. It has space for a standard power cell."
	custom_materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 20, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 6, /datum/material/gold = SHEET_MATERIAL_AMOUNT * 3)
	icon_static = 'modular_~maverick/icons/mob/augmentation/amas_frame.dmi'
	icon = 'modular_~maverick/icons/mob/augmentation/amas_frame.dmi'
	bodytype = BODYTYPE_ROBOTIC | BODYTYPE_SYNTHETIC
	is_emissive = TRUE

// Robotic limbs normally survive a species change. Species limbs must not, or the old limbs stay stuck on the mob.
/obj/item/bodypart/arm/left/robot/advanced/amas_automaton
	bodytype = BODYTYPE_ROBOTIC | BODYTYPE_SYNTHETIC
	change_exempt_flags = NONE

/obj/item/bodypart/arm/right/robot/advanced/amas_automaton
	bodytype = BODYTYPE_ROBOTIC | BODYTYPE_SYNTHETIC
	change_exempt_flags = NONE

/obj/item/bodypart/leg/left/robot/advanced/amas_automaton
	bodytype = BODYTYPE_ROBOTIC | BODYTYPE_SYNTHETIC
	change_exempt_flags = NONE

/obj/item/bodypart/leg/right/robot/advanced/amas_automaton
	bodytype = BODYTYPE_ROBOTIC | BODYTYPE_SYNTHETIC
	change_exempt_flags = NONE

// Players can pick the frame in the character editor, to make a test character that looks and examines like an AMAS unit.
// The body alone does not make them one: AMAS only counts and commands units it built a brain for.
// Only when the server config lists roundstart species at all. With no list, humans are the only pick, and the frame
// must not push them out (the preference default would fall back to it).
/datum/species/android/amas_automaton/check_roundstart_eligible()
	return length(CONFIG_GET(keyed_list/roundstart_races)) > 0

// The character editor here reads the description as a list of paragraphs. A plain string crashes it.
/datum/species/android/amas_automaton/get_species_description()
	return list("Synthetic staff built by Micron Control Systems to fill crew shortages on the frontier.")

/datum/species/android/amas_automaton/get_species_lore()
	return list(AMAS_AUTOMATON_FLAVOR_TEXT)

/datum/species/android/amas_automaton/on_species_gain(mob/living/carbon/human/human_who_gained_species, datum/species/old_species, pref_load, regenerate_icons = TRUE, replace_missing = TRUE)
	. = ..()
	RegisterSignal(human_who_gained_species, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))

/datum/species/android/amas_automaton/on_species_loss(mob/living/carbon/human/human, datum/species/new_species, pref_load)
	UnregisterSignal(human, COMSIG_ATOM_EXAMINE)
	return ..()

/// Every automaton is clearly marked on examine, so nobody mistakes one for a crewmember
/datum/species/android/amas_automaton/proc/on_examine(mob/living/carbon/human/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	examine_list += span_notice("[source.p_They()] [source.p_are()] an AMAS automaton, built by Micron Control Systems.")

/// Returns TRUE if the mob is an AMAS automaton
/proc/is_amas_automaton(mob/living/target)
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human_target = target
	return istype(human_target.dna?.species, /datum/species/android/amas_automaton)

/// A shut down unit never had a soul to lose: it reads as a machine that has stopped, waiting on Robotics
/mob/living/carbon/human/generate_death_examine_text()
	if(!is_amas_automaton(src) || key)
		return ..()
	return span_deadsay("[p_They()] [p_have()] shut down; no lights, no movement. Robotics might be able to get [p_them()] running again.")

// The advanced head and torso print beside the advanced limbs, so a roboticist can rebuild a unit's frame (Aeri, Dec 31)
/datum/design/advanced_head
	name = "Advanced Cyborg Head"
	build_type = MECHFAB
	build_path = /obj/item/bodypart/head/robot/android/amas_automaton
	materials = list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 10,
		/datum/material/titanium = SHEET_MATERIAL_AMOUNT * 3,
		/datum/material/gold = SHEET_MATERIAL_AMOUNT * 3,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 2,
	)
	construction_time = 20 SECONDS
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ADVANCED_LIMBS
	)

/datum/design/advanced_chest
	name = "Advanced Cyborg Torso"
	build_type = MECHFAB
	build_path = /obj/item/bodypart/chest/robot/android/amas_automaton
	materials = list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 20,
		/datum/material/titanium = SHEET_MATERIAL_AMOUNT * 6,
		/datum/material/gold = SHEET_MATERIAL_AMOUNT * 3,
	)
	construction_time = 30 SECONDS
	category = list(
		RND_CATEGORY_CYBERNETICS + RND_SUBCATEGORY_CYBERNETICS_ADVANCED_LIMBS
	)

/datum/techweb_node/cybernetics/New()
	unlocked_designs += list(
		/datum/design/advanced_head,
		/datum/design/advanced_chest,
	)
	. = ..()

/**
 * Fire does not husk an AMAS unit, as it does not husk a synth: Aeri, Dec 31, a unit that burned after it died in an
 * engine fire came back "husked" and nothing would fix it. A changeling draining one still leaves a husk.
 */
/mob/living/carbon/human/become_husk(source)
	if(source == BURN && istype(dna?.species, /datum/species/android/amas_automaton))
		return
	return ..()
