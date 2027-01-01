// Vampire countermeasures, step one: a smashed vampire rack leaves evidence.
// Security carries the sample to Science, a destructive scan of it unlocks the UV lamp node.
// The rack itself is Bubberstation code (modular_zubbers/.../bloodsucker/structures/crypt.dm).

/obj/item/vampire_evidence
	name = "Transylvanian scrap"
	desc = "A splintered strut from a persuasion rack, black with old blood."
	icon = 'icons/obj/stack_objects.dmi'
	icon_state = "sheet-wood"
	inhand_icon_state = "sheet-wood"
	lefthand_file = 'icons/mob/inhands/items/sheets_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/items/sheets_righthand.dmi'
	color = "#5c2424"
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = FLAMMABLE

/obj/item/vampire_evidence/examine(mob/user)
	. = ..()
	. += span_notice("Science could learn something from this with an experimental destructive scanner.")

/obj/structure/bloodsucker/ghoulrack
	/// TRUE once a vampire has made or secured this rack. Only these leave evidence.
	var/vampire_made = FALSE
	/// One sample per rack, ever.
	var/evidence_dropped = FALSE

/obj/structure/bloodsucker/ghoulrack/on_craft_completion(list/components, datum/crafting_recipe/current_recipe, atom/crafter)
	. = ..()
	var/mob/maker = crafter
	if(istype(maker) && IS_BLOODSUCKER(maker))
		vampire_made = TRUE

/obj/structure/bloodsucker/ghoulrack/bolt(mob/user)
	. = ..()
	if(user && IS_BLOODSUCKER(user))
		vampire_made = TRUE

/// Violent destruction only. Tool disassembly, unbolting and admin deletion never get here with disassembled FALSE.
/obj/structure/bloodsucker/ghoulrack/atom_deconstruct(disassembled = TRUE)
	if(!disassembled && vampire_made && !evidence_dropped)
		evidence_dropped = TRUE
		new /obj/item/vampire_evidence(drop_location())
	return ..()

/datum/experiment/scanning/vampire_evidence
	name = "Vampire Lair Evidence"
	description = "Security has found a lair kept by something that feeds on blood. Destructively scan a sample from one of its racks."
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
	unlocked_designs = list(/datum/design/uv_lamp)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)
	required_experiments = list(/datum/experiment/scanning/vampire_evidence)
	announce_channels = list(RADIO_CHANNEL_SCIENCE, RADIO_CHANNEL_SECURITY, RADIO_CHANNEL_ENGINEERING)

/datum/design/uv_lamp
	name = "UV Lamp"
	desc = "A replacement lamp that fits any bulb or tube socket. Vampires burn in its light."
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(
		/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2,
		/datum/material/iron = SMALL_MATERIAL_AMOUNT,
	)
	build_path = /obj/item/light/uv
	category = list(
		RND_CATEGORY_CONSTRUCTION + RND_SUBCATEGORY_CONSTRUCTION_LIGHTING,
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_ENGINEERING | DEPARTMENT_BITFLAG_SERVICE | DEPARTMENT_BITFLAG_SCIENCE
