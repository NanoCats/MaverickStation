// TEMPORARY - BYOND 516.1692 soak test for PR 147. CI copies this into the build; it is not in tgstation.dme.
// Waits for a real round to start, then every minute spawns every energy gun, fires it, cycles its fire
// modes, drains and refills its cell, and deletes it. Then it shuts the world down.

#define SOAK_CYCLES 10

/datum/controller/subsystem/ticker/Initialize()
	. = ..()
	soak_log("SOAK: ticker initialized, harness armed")
	spawn(0)
		maverick_soak_loop()

/proc/soak_log(text)
	world.log << text
	text2file("[world.timeofday] [text]", "data/soak.txt")

/proc/maverick_soak_loop()
	var/waited = 0
	while(!SSticker?.HasRoundStarted())
		sleep(5 SECONDS)
		waited += 5
		if(waited % 60 == 0)
			soak_log("SOAK: waiting for round start, ticker state [SSticker?.current_state], [waited] s")
		if(waited >= 900)
			soak_log("SOAK: FAIL round never started")
			del(world)
			return
	soak_log("SOAK: round started after about [waited] s")
	var/list/gun_types = list()
	for(var/obj/item/gun/energy/path as anything in subtypesof(/obj/item/gun/energy))
		if(path == initial(path.abstract_type))
			continue
		gun_types += path
	soak_log("SOAK: [length(gun_types)] energy gun types")
	for(var/cycle in 1 to SOAK_CYCLES)
		sleep(1 MINUTES)
		var/turf/spot = get_safe_random_station_turf_equal_weight()
		if(!spot)
			spot = find_safe_turf()
		var/mob/living/carbon/human/consistent/gunner = new(spot)
		var/mob/living/carbon/human/consistent/victim = new(spot)
		ADD_TRAIT(victim, TRAIT_GODMODE, "soak")
		var/fired = 0
		var/errors = 0
		for(var/path in gun_types)
			try
				var/obj/item/gun/energy/gun = new path(spot)
				var/datum/component/gun_safety/safety = gun.GetComponent(/datum/component/gun_safety)
				if(safety)
					qdel(safety)
				gunner.put_in_hands(gun, forced = TRUE)
				gun.fire_gun(victim, gunner, FALSE)
				if(length(gun.ammo_type) > 1)
					gun.select_fire(gunner)
					gun.fire_gun(victim, gunner, FALSE)
				if(gun.cell)
					gun.cell.use(gun.cell.charge, force = TRUE)
					gun.update_appearance()
					gun.cell.give(gun.cell.maxcharge)
					gun.update_appearance()
				gunner.dropItemToGround(gun, force = TRUE)
				qdel(gun)
				fired++
			catch(var/exception/error)
				errors++
				soak_log("SOAK: [path] threw [error] at [error.file]:[error.line]")
			if(fired % 20 == 0)
				sleep(world.tick_lag)
		qdel(gunner)
		qdel(victim)
		soak_log("SOAK: cycle [cycle] of [SOAK_CYCLES] done at [get_area_name(spot)], [fired] guns cycled, [errors] errors, [length(GLOB.mob_list)] mobs, time dilation [SStime_track?.time_dilation_current]")
	soak_log("SOAK: DONE")
	sleep(10 SECONDS)
	del(world)

#undef SOAK_CYCLES
