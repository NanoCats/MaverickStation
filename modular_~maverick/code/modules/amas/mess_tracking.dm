/// Messes made during the round that a mop can clean. Anything there before the round started is left alone:
/// mapped grime and the trash spawners scatter it on purpose.
/datum/amas_globals/var/list/messes = list()

/obj/effect/decal/cleanable/Initialize(mapload, list/datum/disease/diseases)
	. = ..()
	if(mapload || . == INITIALIZE_HINT_QDEL || !is_mopped || !SSticker.HasRoundStarted())
		return
	GLOB.amas.messes += src

/obj/effect/decal/cleanable/Destroy()
	GLOB.amas.messes -= src
	return ..()

/// Turfs in kept areas with at least one tracked mess on them, on station levels
/proc/amas_messy_turfs()
	var/list/turfs = list()
	for(var/obj/effect/decal/cleanable/mess as anything in GLOB.amas.messes)
		var/turf/mess_turf = mess.loc
		if(!isturf(mess_turf) || turfs[mess_turf] || !is_station_level(mess_turf.z))
			continue
		if(!amas_is_kept_area(mess_turf.loc))
			continue
		turfs[mess_turf] = TRUE
	return turfs
