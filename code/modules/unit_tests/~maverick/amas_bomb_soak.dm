/**
 * The bomb soak: Aeri's engineering standard as a test. Bombs go off on a staffed station with nobody playing, and given
 * time AMAS has to put every bombed area back: holes to space sealed, walls and windows up, floor tiles back on, cables
 * joined, and the debris picked up for recycling, without a unit getting stuck or wandering off on patrol while known
 * damage waits.
 *
 * It only exists in a build made with -DAMAS_SOAK -DAMAS_SOAK_BOMBS, so CI never runs it. Run it with
 * AMAS_SOAK_EXTRA="-DAMAS_SOAK_BOMBS" tools/maverick/amas_soak.sh <map> <minutes>. Add -DAMAS_SOAK_BOMB_BIG for a
 * syndicate bomb on top. It writes what it saw to data/amas_soak.txt and data/amas_soak.json.
 *
 * Each site is photographed just before its bomb goes off. A site counts as restored once nothing in it is worse
 * than in the photograph. Debris is anything loose that the blast left behind: shards, rods, sheets, tiles, girders,
 * wrecked machine frames and the mess on the floor.
 */
#if defined(AMAS_SOAK) && defined(AMAS_SOAK_BOMBS)

#ifndef AMAS_SOAK_MINUTES
#define AMAS_SOAK_MINUTES 40
#endif
/// How often the soak looks over the sites and the units
#define AMAS_BOMB_SOAK_SAMPLE (30 SECONDS)

/datum/unit_test/amas_bomb_soak
	test_flags = UNIT_TEST_FOCUS
	priority = TEST_LONGER

/// One bombed place: what it looked like before the bomb, and what is still wrong with it
/datum/amas_bomb_site
	var/name
	var/turf/epicenter
	var/list/ranges
	/// How far around the epicenter the soak looks
	var/reach
	var/detonated_at = 0
	/// The photograph, taken just before the bomb: turf to what stood there
	var/list/turf/had_wall = list()
	var/list/turf/had_window = list()
	var/list/turf/had_grille = list()
	var/list/turf/had_tile = list()
	var/list/turf/had_dir_windows = list()
	var/list/turf/station_turfs = list()
	var/cables_before = 0
	var/pipes_before = 0
	/// Every object in the site before the bomb, by ref, so anything new afterwards is debris or a repair
	var/list/old_things = list()
	/// The worst count seen in each category, and when each category was last seen non-zero
	var/list/peak = list()
	var/list/last_bad = list()
	var/list/latest = list()
	/// When the whole site was first seen restored, and whether it stayed that way
	var/restored_at = 0
	/// What debris was left at the last look, by type, for the report
	var/list/debris_left = list()

/datum/amas_bomb_site/New(name, turf/epicenter, list/ranges)
	src.name = name
	src.epicenter = epicenter
	src.ranges = ranges
	reach = max(ranges) + 1
	photograph()

/datum/amas_bomb_site/proc/site_turfs()
	return RANGE_TURFS(reach, epicenter)

/datum/amas_bomb_site/proc/photograph()
	for(var/turf/spot as anything in site_turfs())
		if(!istype(spot.loc, /area/station))
			continue
		station_turfs[spot] = TRUE
		if(iswallturf(spot))
			had_wall[spot] = TRUE
		if(isfloorturf(spot) && !isplatingturf(spot))
			had_tile[spot] = TRUE
		var/dir_windows = 0
		for(var/obj/structure/window/window in spot)
			if(window.fulltile)
				had_window[spot] = TRUE
			else
				dir_windows++
		if(dir_windows)
			had_dir_windows[spot] = dir_windows
		if(locate(/obj/structure/grille) in spot)
			had_grille[spot] = TRUE
		for(var/obj/structure/cable/cable in spot)
			cables_before++
		for(var/obj/machinery/atmospherics/pipe/pipe in spot)
			pipes_before++
		for(var/atom/movable/thing as anything in spot)
			old_things[REF(thing)] = TRUE

/// Whether a new object left in the site counts as debris the crew should clear away: scrap, wreckage and mess.
/// Tools, clothes and the like blown off a table are belongings, counted apart and not part of the standard.
/proc/amas_soak_is_debris(atom/movable/thing)
	if(istype(thing, /obj/effect/decal/cleanable))
		var/obj/effect/decal/cleanable/mess = thing
		return mess.is_mopped
	if(istype(thing, /obj/structure/girder) || istype(thing, /obj/structure/frame))
		return TRUE
	if(isitem(thing))
		var/obj/item/item = thing
		return !item.anchored && amas_scrap_type(item)
	return FALSE

/proc/amas_soak_is_belonging(atom/movable/thing)
	if(!isitem(thing))
		return FALSE
	var/obj/item/item = thing
	return !item.anchored && !amas_scrap_type(item)

/// Looks the site over. Returns TRUE if nothing in it is worse than in the photograph.
/datum/amas_bomb_site/proc/look(elapsed)
	var/list/counts = list("breach" = 0, "wall" = 0, "window" = 0, "grille" = 0, "dir_window" = 0, "tile" = 0, "damaged_tile" = 0, "cable" = 0, "pipe" = 0, "debris" = 0, "belongings" = 0, "no_air" = 0)
	debris_left = list()
	var/cables = 0
	var/pipes = 0
	for(var/turf/spot as anything in site_turfs())
		for(var/obj/structure/cable/cable in spot)
			cables++
		for(var/obj/machinery/atmospherics/pipe/pipe in spot)
			pipes++
		for(var/atom/movable/thing as anything in spot)
			if(old_things[REF(thing)])
				continue
			if(amas_soak_is_debris(thing))
				counts["debris"]++
				debris_left["[thing.type]"] += 1
			else if(amas_soak_is_belonging(thing))
				counts["belongings"]++
		if(!station_turfs[spot])
			continue
		if(isspaceturf(spot) || istype(spot, /turf/open/misc/asteroid/airless))
			counts["breach"]++
			continue
		if(had_wall[spot] && !iswallturf(spot))
			counts["wall"]++
		if(had_window[spot] && !(locate(/obj/structure/window) in spot))
			counts["window"]++
		if(had_grille[spot] && !(locate(/obj/structure/grille) in spot))
			counts["grille"]++
		if(had_dir_windows[spot])
			var/dir_windows = 0
			for(var/obj/structure/window/window in spot)
				if(!window.fulltile)
					dir_windows++
			counts["dir_window"] += max(0, had_dir_windows[spot] - dir_windows)
		if(had_tile[spot] && (!isfloorturf(spot) || isplatingturf(spot)))
			counts["tile"]++
		else if(isfloorturf(spot))
			var/turf/open/floor/floor = spot
			if(floor.broken || floor.burnt)
				counts["damaged_tile"]++
		if(isopenturf(spot) && !iswallturf(spot) && !amas_spot_holds_air(spot))
			counts["no_air"]++
	counts["cable"] = max(0, cables_before - cables)
	counts["pipe"] = max(0, pipes_before - pipes)
	latest = counts
	var/whole = TRUE
	for(var/kind in counts)
		peak[kind] = max(peak[kind], counts[kind])
		if(counts[kind])
			last_bad[kind] = elapsed
			// Pipes, belongings and air are counted for the record but not part of the standard yet. Air is the
			// atmospheric technicians' job, and on some maps the vents have nothing to give from the start.
			if(kind != "pipe" && kind != "belongings" && kind != "no_air")
				whole = FALSE
	if(whole && !restored_at)
		restored_at = elapsed
	else if(!whole)
		restored_at = 0
	return whole

/datum/amas_bomb_site/proc/summary(elapsed)
	var/list/parts = list()
	for(var/kind in peak)
		if(!peak[kind])
			continue
		parts += "[kind] [peak[kind]]->[latest[kind]][latest[kind] ? "" : " (clear by [DisplayTimeText(last_bad[kind] - detonated_at)])"]"
	var/when = restored_at ? "restored [DisplayTimeText(restored_at - detonated_at)] after the bomb" : "NOT restored after [DisplayTimeText(elapsed - detonated_at)]"
	return "[name] at [AREACOORD(epicenter)] ([jointext(ranges, "/")]): [when]. [jointext(parts, ", ")]"

/// For rooms in the site still without air: whether their vents have anything to give, to tell a broken supply from a slow one
/datum/amas_bomb_site/proc/air_summary()
	var/list/rooms = list()
	for(var/turf/spot as anything in site_turfs())
		if(station_turfs[spot] && isopenturf(spot) && !amas_spot_holds_air(spot))
			rooms[spot.loc] = TRUE
	if(!length(rooms))
		return null
	var/list/parts = list()
	for(var/area/room as anything in rooms)
		var/vents = 0
		var/fed = 0
		for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in room.air_vents)
			vents++
			var/datum/gas_mixture/supply = vent.airs[1]
			if(vent.is_operational && vent.on && !vent.welded && vent.nodes[1] && supply?.return_pressure() > ONE_ATMOSPHERE * 0.5)
				fed++
		var/obj/machinery/airalarm/alarm
		for(var/obj/machinery/airalarm/candidate as anything in GLOB.air_alarms)
			if(get_area(candidate) == room)
				alarm = candidate
				break
		parts += "[room.name]: [fed] of [vents] vents fed[alarm ? ", alarm mode [alarm.selected_mode?.name]" : ""]"
	return "    no air: [jointext(parts, "; ")]"

/// For hull work still left at the end, what is around each spot, to tell why nobody could get to it
/datum/amas_bomb_site/proc/hull_summary()
	var/list/parts = list()
	for(var/turf/spot as anything in site_turfs())
		if(length(parts) >= 6)
			break
		var/fault = amas_hull_fault(spot, refit = TRUE)
		if(!fault)
			continue
		var/list/around = list()
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(spot, direction)
			var/what = isspaceturf(next) ? "space" : (isclosedturf(next) ? "wall" : "floor")
			var/obj/machinery/door/firedoor/firelock = locate() in next
			if(firelock?.density)
				what += "+firelock"
			var/obj/machinery/door/airlock/airlock = locate() in next
			if(airlock)
				what += airlock.locked ? "+bolted airlock" : "+airlock"
			if(next.is_blocked_turf(exclude_mobs = TRUE) && !firelock && !airlock && !isclosedturf(next))
				what += "+blocked"
			around += "[dir2text(direction)] [what]"
		var/obj/blocker
		for(var/obj/thing in spot)
			if(thing.density && thing.anchored)
				blocker = thing
				break
		parts += "[fault] at [spot.x],[spot.y] ([get_area_name(spot, TRUE)])[blocker ? " under [blocker.name]" : ""]: [jointext(around, ", ")]"
	if(!length(parts))
		return null
	return "    hull left: [jointext(parts, "; ")]"

/datum/amas_bomb_site/proc/debris_summary()
	if(!length(debris_left))
		return null
	var/list/parts = list()
	for(var/kind in debris_left)
		parts += "[debris_left[kind]]x [kind]"
	return "    debris left: [jointext(parts, ", ")]"

/datum/unit_test/amas_bomb_soak/Run()
	SSamas.note_blueprints()
	SSamas.roundstart_staffing()
	SSamas.start_interaction_log()
	var/runtimes_at_start = GLOB.total_runtimes
	var/started = world.time
	var/ends = started + AMAS_SOAK_MINUTES MINUTES
	var/list/plan = list(
		list("time" = 3 MINUTES, "name" = "Hallway minibomb", "kind" = "inner", "ranges" = list(1, 2, 4)),
		list("time" = 4 MINUTES, "name" = "Hull minibomb", "kind" = "hull", "ranges" = list(1, 2, 4)),
		list("time" = 6 MINUTES, "name" = "TTV", "kind" = "room", "ranges" = list(2, 4, 8)),
	)
#ifdef AMAS_SOAK_BOMB_BIG
	plan += list(list("time" = 9 MINUTES, "name" = "Syndicate bomb", "kind" = "room", "ranges" = list(3, 9, 17)))
#endif
	var/vents_at_start = amas_soak_fed_vents()
	var/silo_at_start = amas_soak_silo_text()
	var/list/datum/amas_bomb_site/sites = list()
	var/list/watches = list()
	// Every watch with its unit, kept apart from the list keyed by brain, whose keys go null when a unit is destroyed
	var/list/all_watches = list()
	// Engineers and janitors seen patrolling or standing by while a site still needs work, in samples, by unit name
	var/list/idle_with_work = list()
	var/list/lines = list()
	var/next_look = started
	while(world.time < ends)
		sleep(5 SECONDS)
		var/elapsed = world.time - started
		while(length(plan) && elapsed >= plan[1]["time"])
			var/list/bomb = plan[1]
			plan.Cut(1, 2)
			var/turf/spot = pick_site(bomb["kind"], sites)
			if(isnull(spot))
				lines += "[DisplayTimeText(elapsed)]: no spot for the [bomb["name"]]"
				continue
			var/datum/amas_bomb_site/site = new(bomb["name"], spot, bomb["ranges"])
			site.detonated_at = elapsed
			sites += site
			var/list/ranges = bomb["ranges"]
			explosion(spot, devastation_range = ranges[1], heavy_impact_range = ranges[2], light_impact_range = ranges[3])
			lines += "[DisplayTimeText(elapsed)]: [bomb["name"]] at [AREACOORD(spot)]"
		if(world.time < next_look)
			continue
		next_look = world.time + AMAS_BOMB_SOAK_SAMPLE
		var/work_left = FALSE
		for(var/datum/amas_bomb_site/site as anything in sites)
			if(world.time - site.detonated_at < 10 SECONDS)
				work_left = TRUE
				continue
			if(!site.look(elapsed))
				work_left = TRUE
		for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
			if(QDELETED(brain.body))
				continue
			var/datum/amas_soak_watch/watch = watches[brain]
			if(isnull(watch))
				watch = new(brain)
				watches[brain] = watch
				all_watches[watch] = WEAKREF(brain)
			watch.look(brain, elapsed)
			if(work_left && brain.body.stat == STABLE && (istype(brain, /datum/amas_brain/engineering) || istype(brain, /datum/amas_brain/janitor)))
				if(isnull(brain.current_task) || istype(brain.current_task, /datum/amas_task/patrol))
					idle_with_work[watch.name] += 1
	var/elapsed = world.time - started
	var/list/report_lines = list("AMAS bomb soak on [SSmapping.current_map.map_name], [AMAS_SOAK_MINUTES] minutes")
	report_lines += "Runtimes during the soak: [GLOB.total_runtimes - runtimes_at_start]"
	report_lines += lines
	report_lines += "Station vents with air to give: [vents_at_start] at the start, [amas_soak_fed_vents()] at the end"
	report_lines += "Ore silo: [silo_at_start] at the start, [amas_soak_silo_text()] at the end"
	var/unrestored = 0
	var/list/site_report = list()
	for(var/datum/amas_bomb_site/site as anything in sites)
		site.look(elapsed)
		if(!site.restored_at)
			unrestored++
		report_lines += site.summary(elapsed)
		var/debris = site.debris_summary()
		if(debris)
			report_lines += debris
		var/hull = site.hull_summary()
		if(hull)
			report_lines += hull
		var/air = site.air_summary()
		if(air)
			report_lines += air
		site_report[site.name] = list(
			"restored_after_seconds" = site.restored_at ? (site.restored_at - site.detonated_at) / 10 : -1,
			"peak" = site.peak,
			"left" = site.latest,
			"debris_left" = site.debris_left,
		)
	var/stuck_units = 0
	var/list/unit_report = list()
	for(var/datum/amas_soak_watch/watch as anything in all_watches)
		var/datum/weakref/brain_ref = all_watches[watch]
		var/datum/amas_brain/brain = brain_ref?.resolve()
		var/is_crew = istype(brain, /datum/amas_brain/engineering) || istype(brain, /datum/amas_brain/janitor)
		var/list/notes = watch.finish(brain)
		if(length(notes))
			stuck_units++
		if(!is_crew && !length(notes))
			continue
		var/idle = idle_with_work[watch.name] || 0
		unit_report[watch.name] = watch.as_list(brain) + list("idle_with_work_samples" = idle)
		report_lines += "[watch.summary(brain)]. Idle or patrolling with damage left: [idle] looks"
		for(var/note in notes)
			report_lines += "    STUCK [note]"
	report_lines += "Sites not restored: [unrestored] of [length(sites)]. Units stuck at least once: [stuck_units] of [length(all_watches)]"
	rustg_file_write(json_encode(list("sites" = site_report, "units" = unit_report)), "data/amas_soak.json")
	rustg_file_write(jointext(report_lines, "\n"), "data/amas_soak.txt")
	for(var/line in report_lines)
		log_world(line)
	if(unrestored)
		TEST_FAIL("[unrestored] bomb sites were not restored. See data/amas_soak.txt.")
	if(stuck_units)
		TEST_FAIL("[stuck_units] AMAS units got stuck during the bomb soak. See data/amas_soak.txt.")

/// The iron, glass and plasteel in the ore silo, in sheets
/proc/amas_soak_silo_text()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return "no silo"
	var/list/parts = list()
	for(var/mat_type in list(/datum/material/iron, /datum/material/glass, /datum/material/alloy/plasteel))
		var/datum/material/mat = SSmaterials.get_material(mat_type)
		parts += "[round(silo.materials.get_material_amount(mat) / SHEET_MATERIAL_AMOUNT)] [LOWER_TEXT(mat.name)]"
	return jointext(parts, ", ")

/// How many vents on the station have air behind them to give, as "fed of total"
/proc/amas_soak_fed_vents()
	var/total = 0
	var/fed = 0
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/unary/vent_pump))
		if(!is_station_level(vent.z) || !istype(get_area(vent), /area/station))
			continue
		total++
		var/datum/gas_mixture/supply = vent.airs[1]
		if(vent.is_operational && vent.on && !vent.welded && vent.nodes[1] && supply?.return_pressure() > ONE_ATMOSPHERE * 0.5)
			fed++
	return "[fed] of [total]"

/**
 * A spot for a bomb, away from the sites already used. inner: a hallway by a plain wall, well away from space.
 * hull: a station tile within two tiles of space, so the blast opens the station to space. room: any department room.
 */
/datum/unit_test/amas_bomb_soak/proc/pick_site(kind, list/datum/amas_bomb_site/sites)
	var/list/turf/candidates = list()
	for(var/area/station/room in GLOB.areas)
		if(kind == "inner" && !istype(room, /area/station/hallway))
			continue
		if(kind == "room" && (istype(room, /area/station/hallway) || istype(room, /area/station/maintenance) || istype(room, /area/station/solars) || istype(room, /area/station/engineering/supermatter) || istype(room, /area/station/ai)))
			continue
		for(var/turf/open/floor/spot in room.get_turfs_from_all_zlevels())
			if(is_station_level(spot.z))
				candidates += spot
	for(var/i in 1 to 200)
		if(!length(candidates))
			return null
		var/turf/spot = pick_n_take(candidates)
		var/too_close = FALSE
		for(var/datum/amas_bomb_site/site as anything in sites)
			if(spot.z == site.epicenter.z && get_dist(spot, site.epicenter) < site.reach + 6)
				too_close = TRUE
				break
		if(too_close)
			continue
		var/space_near = FALSE
		for(var/turf/near as anything in RANGE_TURFS(kind == "hull" ? 2 : 5, spot))
			if(isspaceturf(near))
				space_near = TRUE
				break
		if(kind == "hull" ? !space_near : space_near)
			continue
		if(kind == "inner" && !(locate(/turf/closed/wall) in orange(1, spot)))
			continue
		return spot
	return null

#undef AMAS_SOAK_MINUTES
#undef AMAS_BOMB_SOAK_SAMPLE
#endif
