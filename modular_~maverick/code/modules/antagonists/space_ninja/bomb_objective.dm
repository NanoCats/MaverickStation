/**
 * The spider charge objective, back for every ninja.
 *
 * Skyrat only gave the bombing objective once the round had 30 crew minds (80 before Bubber lowered it). Below that the
 * ninja still spawned with the spider charge, but with no area set it could not be planted anywhere. A Maverick round
 * often has one player and an AMAS crew, so the charge was always dead weight (Aeri, Dec 31).
 */
/datum/antagonist/ninja/addObjectives()
	. = ..()
	if(locate(/datum/objective/plant_explosive) in objectives)
		return
	var/area/target_area = amas_ninja_bomb_area()
	if(isnull(target_area))
		return
	var/datum/objective/plant_explosive/bomb_objective = new
	bomb_objective.detonation_location = target_area
	bomb_objective.explanation_text = "Detonate your starter bomb in [bomb_objective.detonation_location]. Note that the bomb will not work anywhere else!"
	// Ahead of the survival objective, which reads best last
	var/datum/objective/survive/survival = locate() in objectives
	var/position = survival ? objectives.Find(survival) : length(objectives) + 1
	objectives.Insert(position, bomb_objective)

/// A random station room the spider charge can go off in, or null if the station has none. Picks from the rooms that
/// qualify, where the old code tried 100 random areas of any kind and could miss on a small map.
/proc/amas_ninja_bomb_area()
	var/list/candidates = list()
	for(var/area/station_area as anything in GLOB.areas)
		if(is_station_level(station_area.z) && (station_area.area_flags & VALID_TERRITORY))
			candidates += station_area
	return length(candidates) ? pick(candidates) : null
