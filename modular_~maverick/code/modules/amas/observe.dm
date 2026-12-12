// AMAS units and automatons have no mind and no player, and the observe menu hides mindless mobs
// unless they are bosses, bots and the like. Let ghosts find and follow them like any bot.
/datum/orbit_menu/validate_mob_poi(datum/point_of_interest/mob_poi/potential_poi)
	var/mob/potential_mob_poi = potential_poi.target
	if(!potential_mob_poi.mind && !potential_mob_poi.ckey && ((potential_mob_poi in SSamas.units) || (potential_mob_poi in SSamas.automatons)))
		return potential_poi.validate()
	return ..()
