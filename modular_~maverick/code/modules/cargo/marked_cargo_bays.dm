// Marked cargo bays: the supply shuttle puts crates on tiles marked with a delivery, bot or box
// decal before it uses any other free tile. When every marked tile is taken, or the shuttle has
// none, crates land on random free tiles like upstream. A tile that is pried up loses its marking,
// and the floor painter can add new ones.

/// Turns marked cargo bays on. Off means crates always land on random free tiles.
/datum/config_entry/flag/maverick_cargo_marked_bays
	default = TRUE

/// Decal icon states that mark a cargo bay. All of them come from icons/turf/decals.dmi.
GLOBAL_LIST_INIT(maverick_cargo_bay_marks, list(
	"bot" = TRUE,
	"bot_left" = TRUE,
	"bot_right" = TRUE,
	"box" = TRUE,
	"box_corners" = TRUE,
	"box_red" = TRUE,
	"box_corners_red" = TRUE,
	"box_white" = TRUE,
	"box_corners_white" = TRUE,
	"delivery" = TRUE,
	"delivery_red" = TRUE,
	"delivery_white" = TRUE,
))

/// Returns TRUE if the turf carries a delivery, bot or box marking.
/proc/turf_is_cargo_bay(turf/checking)
	var/list/decals = list()
	SEND_SIGNAL(checking, COMSIG_ATOM_DECALS_ROTATING, decals)
	for(var/datum/element/decal/decal as anything in decals)
		if(decal.pic.icon == 'icons/turf/decals.dmi' && GLOB.maverick_cargo_bay_marks[decal.base_icon_state])
			return TRUE
	return FALSE

/obj/docking_port/mobile/supply
	/// Set once the shuttle is known to have had marked bays, so we only tell the crew when they are all gone
	var/bays_were_marked = FALSE

/obj/docking_port/mobile/supply/Initialize(mapload)
	. = ..()
	SSticker.OnRoundstart(CALLBACK(src, PROC_REF(note_marked_bays)))

/// Remembers whether the shuttle started with any marked bays.
/obj/docking_port/mobile/supply/proc/note_marked_bays()
	for(var/area/shuttle/shuttle_area as anything in shuttle_areas)
		for(var/turf/open/floor/shuttle_turf in shuttle_area.get_turfs_from_all_zlevels())
			if(turf_is_cargo_bay(shuttle_turf))
				bays_were_marked = TRUE
				return

/**
 * Returns the free tiles in empty_turfs that carry a bay marking, for take_cargo_turf().
 * With tell_crew set, a shuttle that had marked bays and has none left says so on the supply channel, once.
 */
/obj/docking_port/mobile/supply/proc/find_marked_bay_turfs(list/empty_turfs, tell_crew = FALSE)
	var/list/free_bays = list()
	if(!CONFIG_GET(flag/maverick_cargo_marked_bays))
		return free_bays

	var/bay_count = 0
	for(var/area/shuttle/shuttle_area as anything in shuttle_areas)
		for(var/turf/open/floor/shuttle_turf in shuttle_area.get_turfs_from_all_zlevels())
			if(!turf_is_cargo_bay(shuttle_turf))
				continue
			bay_count++
			if(shuttle_turf in empty_turfs)
				free_bays += shuttle_turf

	if(bay_count)
		bays_were_marked = TRUE
	else if(bays_were_marked && tell_crew && (length(SSshuttle.shopping_list) || length(SSshuttle.chef_groceries)))
		bays_were_marked = FALSE
		aas_config_announce(/datum/aas_config_entry/cargo_bays_missing, list(), null, list(RADIO_CHANNEL_SUPPLY))
	return free_bays

/// Takes a tile out of empty_turfs for a delivery: a free marked bay first, any free tile once the bays are full.
/proc/take_cargo_turf(list/empty_turfs, list/marked_bays)
	if(length(marked_bays))
		var/turf/bay = pick_n_take(marked_bays)
		empty_turfs -= bay
		return bay
	return pick_n_take(empty_turfs)

/datum/aas_config_entry/cargo_bays_missing
	name = "Cargo Alert: Loading Bays Missing"
	announcement_lines_map = list(
		"Message" = "The supply shuttle's loading bay markings are gone. The autoloader has gone freestyle and left crates wherever they fit. Please do not ask it how it feels about this."
	)
	general_tooltip = "Sent when the supply shuttle has lost all of its marked bays."
