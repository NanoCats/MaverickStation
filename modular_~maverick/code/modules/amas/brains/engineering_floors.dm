/**
 * Damaged floors: tiles broken by a blast or burnt by a fire get replaced, the way an engineer goes round with a crowbar
 * and a stack of tiles after the fire is out. Round 70: Aeri lit a big fire and the burnt floor was never touched.
 *
 * A station floor tile that breaks or burns during the round is noted when it happens, so nobody scans the map. The
 * new tile is paid for out of the ore silo, like every other repair.
 */
/datum/controller/subsystem/amas
	/// Station floor tiles broken or burnt during the round, as an assoc list of turfs
	var/list/damaged_floors = list()

/turf/open/break_tile()
	. = ..()
	if(.)
		SSamas?.note_damaged_floor(src)

/turf/open/burn_tile()
	. = ..()
	if(.)
		SSamas?.note_damaged_floor(src)

/datum/controller/subsystem/amas/proc/note_damaged_floor(turf/open/spot)
	if(!isfloorturf(spot) || !is_station_level(spot.z) || !istype(spot.loc, /area/station))
		return
	damaged_floors[spot] = TRUE

/// Whether a floor tile still needs replacing
/proc/amas_floor_damaged(turf/open/spot)
	return isfloorturf(spot) && (spot.broken || spot.burnt)

/datum/amas_task/fix_floor
	name = "Replacing a damaged floor tile"
	work_time = 2 SECONDS

/datum/amas_task/fix_floor/get_candidates()
	. = list()
	for(var/turf/open/spot as anything in SSamas.damaged_floors)
		if(QDELETED(spot) || !amas_floor_damaged(spot))
			SSamas.damaged_floors -= spot
			continue
		. += spot

/datum/amas_task/fix_floor/needs_job(turf/open/spot)
	if(!amas_floor_damaged(spot) || !amas_spot_holds_air(spot) || (locate(/obj/effect/hotspot) in spot))
		return FALSE
	return amas_silo_has(amas_hull_cost(AMAS_HULL_TILE, spot))

/datum/amas_task/fix_floor/describe()
	return "replacing a damaged floor tile in [get_area_name(target, TRUE)]"

/datum/amas_task/fix_floor/brief()
	return "Fixing the floor ([get_area_name(target, TRUE)])"

/datum/amas_task/fix_floor/do_job(mob/living/worker)
	var/turf/open/spot = target
	if(!needs_job(spot))
		return
	if(!amas_silo_pay(amas_hull_cost(AMAS_HULL_TILE, spot), "floor tiles", worker))
		return
	amas_restore_floor(spot)
	SSamas.damaged_floors -= spot
	playsound(spot, 'sound/items/weapons/genhit.ogg', 30, TRUE)
	brain.log_activity("Replaced a damaged floor tile in [get_area_name(spot, TRUE)].")

/// Finish a paid repair without adding a second layer on top of an existing tile.
/proc/amas_restore_floor(turf/open/floor/spot)
	// Repair deliberately bare plating in place. A blast can leave plating where a tile used to be.
	if(isplatingturf(spot))
		spot.broken = FALSE
		spot.burnt = FALSE
		spot.update_appearance()
		var/floor_type = SSamas.blueprint_floors[spot]
		if(floor_type)
			spot.place_on_top(floor_type, flags = CHANGETURF_INHERIT_AIR)
	else
		spot.ChangeTurf(spot.type, flags = CHANGETURF_INHERIT_AIR | CHANGETURF_FORCEOP)
