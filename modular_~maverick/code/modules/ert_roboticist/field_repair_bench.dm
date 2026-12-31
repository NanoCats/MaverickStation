/**
 * The field repair bench: the ERT roboticist's temporary Robotics, for when the station's own has been destroyed.
 *
 * It is an operating table with clamps and a diagnostic hookup. A synthetic laid on it counts as being in Robotics,
 * so the station's AMAS roboticist and the ERT roboticist both work on it there. It holds no supplies of its own: the
 * repairs still use up the roboticist's welder charge, cable and repair kit. Anyone can break it or pack it back up,
 * which is how a skilled player takes it away from a response team.
 *
 * The operating table is TG's, the flat-pack item and the repacking element are Skyrat's colony gear. This bench is Maverick's.
 */
/obj/structure/table/optable/field_repair
	name = "field repair bench"
	desc = "A folding workbench with cable clamps and a diagnostic hookup, for patching up synthetics where Robotics can't."
	color = "#d9c4ee"
	buildstack = /obj/item/stack/sheet/iron
	framestack = /obj/item/stack/rods
	custom_materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT)
	max_integrity = 120
	/// Set when it is folded back up, so it leaves no scrap behind
	var/repacked = FALSE

/obj/structure/table/optable/field_repair/Initialize(mapload, obj/structure/table_frame/frame_used, obj/item/stack/stack_used)
	. = ..()
	AddElement(/datum/element/repackable, /obj/item/flatpacked_machine/field_repair_bench, 5 SECONDS)
	RegisterSignal(src, COMSIG_REPACKABLE_REPACKED, PROC_REF(on_repacked))
	GLOB.amas_field_repair_benches += src

/obj/structure/table/optable/field_repair/Destroy()
	GLOB.amas_field_repair_benches -= src
	return ..()

/obj/structure/table/optable/field_repair/proc/on_repacked(datum/source, obj/item/packed)
	SIGNAL_HANDLER
	repacked = TRUE

/obj/structure/table/optable/field_repair/atom_deconstruct(disassembled = TRUE)
	if(repacked)
		return
	return ..()

/// Every field repair bench standing in the round
GLOBAL_LIST_EMPTY(amas_field_repair_benches)

/obj/item/flatpacked_machine/field_repair_bench
	name = "folded field repair bench"
	icon_state = "arc_furnace_folded"
	color = "#d9c4ee"
	w_class = WEIGHT_CLASS_TINY
	type_to_deploy = /obj/structure/table/optable/field_repair
	deploy_time = 4 SECONDS
	custom_materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT)

/obj/item/flatpacked_machine/field_repair_bench/give_manufacturer_examine()
	return

/// Whether something lies on a field repair bench
/proc/amas_on_field_bench(atom/thing)
	var/turf/spot = get_turf(thing)
	return !isnull(spot) && !isnull(locate(/obj/structure/table/optable/field_repair) in spot)
