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
	var/datum/objective/plant_explosive/bomb_objective = new
	for(var/sanity in 1 to 100)
		var/area/selected_area = pick(GLOB.areas)
		if(!is_station_level(selected_area.z) || !(selected_area.area_flags & VALID_TERRITORY))
			continue
		bomb_objective.detonation_location = selected_area
		break
	if(isnull(bomb_objective.detonation_location))
		qdel(bomb_objective)
		return
	bomb_objective.explanation_text = "Detonate your starter bomb in [bomb_objective.detonation_location]. Note that the bomb will not work anywhere else!"
	// Ahead of the survival objective, which reads best last
	var/datum/objective/survive/survival = locate() in objectives
	var/position = survival ? objectives.Find(survival) : length(objectives) + 1
	objectives.Insert(position, bomb_objective)
