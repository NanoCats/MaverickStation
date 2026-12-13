/**
 * Pathfinding fixes AMAS found the hard way.
 *
 * Plastic flaps stop anyone standing up who is not tiny, a ventcrawler or a bot, but the pathfinder let every
 * other living mob plan a route through them. AMAS units then walked into the flaps forever. Paths now go around
 * flaps for the same mobs the flaps really stop. Bots, ventcrawlers, tiny mobs and PASSFLAPS movers still path through.
 */
/obj/structure/plasticflaps/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(require_resting && pass_info.is_living && !pass_info.is_bot && !(pass_info.pass_flags & PASSFLAPS) && !pass_info.can_ventcrawl && pass_info.mob_size != MOB_SIZE_TINY)
		return FALSE
	return ..()

/**
 * A welded airlock does not open for anyone, but the pathfinder let anyone with access plan a route through it.
 * Units then walked into the weld over and over in maintenance. Paths now go around welded airlocks.
 */
/obj/machinery/door/airlock/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(density && welded)
		return FALSE
	return ..()
