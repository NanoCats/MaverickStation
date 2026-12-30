/// Percent chance per second that a lit smokable sets off a fuel tank next to it.
#define MAVERICK_CIG_FUELTANK_CHANCE 0.5
/// The chance is multiplied by this when the tank's tap is wrenched open and leaking fuel.
#define MAVERICK_CIG_FUELTANK_LEAKING_MULT 4
/// A tank needs at least this much fuel to explode at all (the same floor boom() uses).
#define MAVERICK_CIG_FUELTANK_MIN_FUEL 25

/**
 * Smoking next to a fuel tank is a bad idea.
 *
 * Every tick a lit cigarette (or cigar, or pipe) is on or next to a fuel tank with fuel in it,
 * there is a small chance the tank goes up. A tank with its tap open is much riskier.
 */
/obj/item/cigarette/process(seconds_per_tick)
	. = ..()
	if(!lit || QDELETED(src))
		return
	var/obj/structure/reagent_dispensers/fueltank/tank = find_ignitable_fueltank()
	if(isnull(tank))
		return
	var/chance = MAVERICK_CIG_FUELTANK_CHANCE * seconds_per_tick
	if(tank.leaking)
		chance *= MAVERICK_CIG_FUELTANK_LEAKING_MULT
	if(!prob(chance))
		return
	var/mob/living/smoker = isliving(loc) ? loc : null
	tank.visible_message(span_danger("An ember from [src] drifts into [tank]!"))
	if(smoker)
		log_bomber(smoker, "detonated a", tank, "by smoking [src] next to it")
	else
		log_bomber(null, "detonated a", tank, "via [src] smoldering next to it")
	tank.boom()

/// Returns a fuel tank on or next to us that has enough fuel to explode, or null.
/obj/item/cigarette/proc/find_ignitable_fueltank()
	var/turf/our_turf = get_turf(src)
	if(isnull(our_turf))
		return null
	for(var/obj/structure/reagent_dispensers/fueltank/tank in range(1, our_turf))
		if(QDELETED(tank) || !tank.reagents)
			continue
		if(tank.reagents.get_reagent_amount(/datum/reagent/fuel) < MAVERICK_CIG_FUELTANK_MIN_FUEL)
			continue
		return tank
	return null

#undef MAVERICK_CIG_FUELTANK_CHANCE
#undef MAVERICK_CIG_FUELTANK_LEAKING_MULT
#undef MAVERICK_CIG_FUELTANK_MIN_FUEL
