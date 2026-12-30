// Vampire countermeasures, step one: a smashed piece of a vampire's lair leaves evidence.
// Security carries the sample to Science, a destructive scan of it unlocks the UV lamp node.
// The lair furniture is Bubberstation code (modular_zubbers/.../bloodsucker/structures/crypt.dm and coffin.dm).

/obj/item/vampire_evidence
	name = "Transylvanian scrap"
	desc = "A splintered strut from a persuasion rack, black with old blood."
	icon = 'modular_~maverick/icons/obj/antags/vampire_evidence.dmi'
	icon_state = "scrap_rack"
	inhand_icon_state = "sheet-wood"
	lefthand_file = 'icons/mob/inhands/items/sheets_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/items/sheets_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = FLAMMABLE

/obj/item/vampire_evidence/examine(mob/user)
	. = ..()
	. += span_notice("Science could learn something from this with an experimental destructive scanner.")

/obj/item/vampire_evidence/wood
	desc = "A jagged piece of a coffin lid. Dark wood, one brass stud still in it."
	icon_state = "scrap_wood"

/obj/item/vampire_evidence/metal
	desc = "A torn strip of metal trim, crusted with old blood."
	icon_state = "scrap_metal"
	inhand_icon_state = "sheet-metal"
	resistance_flags = NONE

/obj/item/vampire_evidence/meat
	desc = "A ragged shred of a meat coffin. Still warm."
	icon_state = "scrap_meat"
	inhand_icon_state = null

// Furniture a vampire built or claimed leaves one piece of evidence when smashed, on top of its normal salvage.
// Tool disassembly, burning, melting and plain deletion leave none. The drop happens in handle_deconstruct, before
// the furniture's own salvage code runs, because some of it (the rack) deletes itself from inside atom_deconstruct.

/obj/structure/bloodsucker
	/// What this leaves when smashed, once a vampire has built or claimed it.
	var/lair_evidence_type = /obj/item/vampire_evidence/metal
	/// TRUE once a vampire has built or claimed this.
	var/vampire_lair = FALSE

/obj/structure/bloodsucker/ghoulrack
	lair_evidence_type = /obj/item/vampire_evidence

/obj/structure/bloodsucker/on_craft_completion(list/components, datum/crafting_recipe/current_recipe, atom/crafter)
	. = ..()
	if(is_vampire_mob(crafter))
		vampire_lair = TRUE

/obj/structure/bloodsucker/bolt(mob/user)
	. = ..()
	if(is_vampire_mob(user))
		vampire_lair = TRUE

/obj/structure/bloodsucker/handle_deconstruct(disassembled = TRUE)
	if(!disassembled && vampire_lair)
		new lair_evidence_type(drop_location())
	return ..()

/obj/structure/closet/crate/coffin
	/// What this leaves when smashed, once a vampire has built or claimed it. Coffins nobody claimed leave nothing.
	var/lair_evidence_type = /obj/item/vampire_evidence/wood
	/// TRUE once a vampire has built or claimed this. Stays TRUE after they unclaim it.
	var/vampire_lair = FALSE

/obj/structure/closet/crate/coffin/metalcoffin
	lair_evidence_type = /obj/item/vampire_evidence/metal

/obj/structure/closet/crate/coffin/securecoffin
	lair_evidence_type = /obj/item/vampire_evidence/metal

/obj/structure/closet/crate/coffin/meatcoffin
	lair_evidence_type = /obj/item/vampire_evidence/meat

/obj/structure/closet/crate/coffin/on_craft_completion(list/components, datum/crafting_recipe/current_recipe, atom/crafter)
	. = ..()
	if(is_vampire_mob(crafter))
		vampire_lair = TRUE

/obj/structure/closet/crate/coffin/claim_coffin(mob/living/claimant, area/current_area)
	. = ..()
	if(. && is_vampire_mob(claimant))
		vampire_lair = TRUE

/obj/structure/closet/crate/coffin/handle_deconstruct(disassembled = TRUE)
	if(!disassembled && vampire_lair)
		new lair_evidence_type(drop_location())
	return ..()

/proc/is_vampire_mob(atom/thing)
	var/mob/maybe_vampire = thing
	return istype(maybe_vampire) && IS_BLOODSUCKER(maybe_vampire)

/datum/experiment/scanning/vampire_evidence
	name = "Vampire Lair Evidence"
	description = "Security has found a lair kept by something that feeds on blood. Destructively scan a piece of its smashed furniture."
	exp_tag = "Scan"
	traits = EXPERIMENT_TRAIT_DESTRUCTIVE
	allowed_experimentors = list(/obj/machinery/destructive_scanner)
	performance_hint = "Load the sample into the experimental destructive scanner."
	required_atoms = list(/obj/item/vampire_evidence = 1)
	scan_message = "Destructively scan Transylvanian scrap"

/datum/techweb_node/uv_countermeasures
	display_name = "Ultraviolet Countermeasures"
	description = "Lamps tuned to the light that blood drinkers cannot stand."
	prerequisite_nodes = list(/datum/techweb_node/construction)
	unlocked_designs = list(/datum/design/uv_lamp, /datum/design/uv_lamp/bulb)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)
	required_experiments = list(/datum/experiment/scanning/vampire_evidence)
	announce_channels = list(RADIO_CHANNEL_SCIENCE, RADIO_CHANNEL_SECURITY, RADIO_CHANNEL_ENGINEERING)

/datum/design/uv_lamp
	name = "Full-Spectrum LED Tube"
	desc = "A plastic LED tube for tube sockets and floodlights. Vampires burn in its light."
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/light/tube/uv
	category = list(
		RND_CATEGORY_CONSTRUCTION + RND_SUBCATEGORY_CONSTRUCTION_LIGHTING,
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_ENGINEERING | DEPARTMENT_BITFLAG_SERVICE | DEPARTMENT_BITFLAG_SCIENCE

/datum/design/uv_lamp/bulb
	name = "Full-Spectrum LED Bulb"
	desc = "A plastic LED bulb for bulb sockets. Vampires burn in its light."
	build_path = /obj/item/light/bulb/uv
