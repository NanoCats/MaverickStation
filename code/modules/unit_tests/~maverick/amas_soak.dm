/**
 * The AMAS soak round: a long unattended stretch of a real map with AMAS staffing it and nobody playing, to catch the
 * breakdowns that only show up over time. Units stuck on one job, shut in a room, giving up on everything, or runtimes.
 *
 * It only exists in a build made with -DAMAS_SOAK, so CI never runs it. tools/maverick/amas_soak.sh builds and runs it.
 * It staffs the station the way roundstart does, lets it run, makes a few messes along the way (a blast, a fire, broken
 * lights) so the repair jobs get exercised, and writes what it saw to data/amas_soak.json and data/amas_soak.txt.
 *
 * A unit counts as stuck when it has not moved and finished nothing for AMAS_SOAK_STUCK_TIME, while it is not dozing,
 * standing by or riding something out on purpose.
 */
#ifdef AMAS_SOAK

#ifndef AMAS_SOAK_MINUTES
#define AMAS_SOAK_MINUTES 20
#endif
/// How often the soak looks at every unit
#define AMAS_SOAK_SAMPLE (15 SECONDS)
/// No movement and no finished work for this long counts as stuck
#define AMAS_SOAK_STUCK_TIME (4 MINUTES)
#ifndef AMAS_SOAK_VINE_PLAYER_PACE
/// How often the stand-in player cuts a vine, in deciseconds
#define AMAS_SOAK_VINE_PLAYER_PACE 20
#endif
/// Giving up on this many targets in one soak means a unit is looping, not working
#define AMAS_SOAK_GIVE_UP_LIMIT 25

/datum/unit_test/amas_soak
	test_flags = UNIT_TEST_FOCUS
	priority = TEST_LONGER
	/// The killer the soak lets loose, and their wanted entry
	var/datum/weakref/soak_killer
	var/datum/amas_wanted/soak_killer_entry
	/// How many vines the stand-in player cut, with AMAS_SOAK_VINE_PLAYER
	var/stand_in_cuts = 0

/// What the soak remembers about one unit between looks. The bomb soak uses it too.
/datum/amas_soak_watch
	var/name
	var/job
	var/turf/last_turf
	var/last_jobs = 0
	var/still_since = 0
	var/flagged = FALSE
	var/longest_still = 0
	var/list/stuck_notes = list()
	var/trapped_count = 0
	var/was_trapped = FALSE
	var/start_jobs = 0
	var/start_give_ups = 0

/datum/amas_soak_watch/New(datum/amas_brain/brain)
	name = brain.body.real_name
	job = brain.job?.title || brain.name
	last_turf = get_turf(brain.body)
	last_jobs = brain.jobs_done
	start_jobs = brain.jobs_done
	start_give_ups = brain.give_ups_total
	still_since = world.time

/// One look at the unit: notes when it stays put with nothing finished for too long
/datum/amas_soak_watch/proc/look(datum/amas_brain/brain, elapsed)
	var/trapped = brain.trapped_since != 0
	if(trapped && !was_trapped)
		trapped_count++
	was_trapped = trapped
	var/turf/here = get_turf(brain.body)
	var/resting = brain.dozing || brain.standing_by() || brain.body.stat != STABLE || brain.current_task?.is_waiting()
	if(here != last_turf || brain.jobs_done != last_jobs || resting)
		last_turf = here
		last_jobs = brain.jobs_done
		still_since = world.time
		flagged = FALSE
		return
	var/still_for = world.time - still_since
	longest_still = max(longest_still, still_for)
	if(still_for >= AMAS_SOAK_STUCK_TIME && !flagged)
		flagged = TRUE
		stuck_notes += "[DisplayTimeText(elapsed)]: still for [DisplayTimeText(still_for)] at [AREACOORD(here)], doing: [brain.doing_text]"

/// The stuck notes at the end of the soak, with one for a unit that gave up on too much
/datum/amas_soak_watch/proc/finish(datum/amas_brain/brain)
	var/give_ups = (QDELETED(brain) || QDELETED(brain.body)) ? -1 : brain.give_ups_total - start_give_ups
	if(give_ups >= AMAS_SOAK_GIVE_UP_LIMIT)
		stuck_notes += "gave up on [give_ups] targets during the soak"
	return stuck_notes

/datum/amas_soak_watch/proc/as_list(datum/amas_brain/brain)
	var/alive = !QDELETED(brain) && !QDELETED(brain.body)
	return list(
		"job" = job,
		"jobs_done" = alive ? brain.jobs_done - start_jobs : -1,
		"give_ups" = alive ? brain.give_ups_total - start_give_ups : -1,
		"trapped" = trapped_count,
		"longest_still_seconds" = longest_still / 10,
		"stuck" = stuck_notes,
		"last_doing" = alive ? brain.doing_text : "gone",
	)

/datum/amas_soak_watch/proc/summary(datum/amas_brain/brain)
	var/alive = !QDELETED(brain) && !QDELETED(brain.body)
	return "[name] ([job]): [alive ? brain.jobs_done - start_jobs : -1] jobs, [alive ? brain.give_ups_total - start_give_ups : -1] give-ups, trapped [trapped_count]x, longest still [DisplayTimeText(longest_still)]. Last: [alive ? brain.doing_text : "gone"]"

#if !defined(AMAS_SOAK_BOMBS) && !defined(AMAS_SOAK_POWER)
/datum/unit_test/amas_soak/Run()
#ifdef AMAS_SOAK_QUIET
	// No storyteller events, so a comparison between two soaks is about the mess the soak makes and nothing else
	SSgamemode.storyteller_halted = TRUE
#endif
	SSamas.note_blueprints()
	SSamas.roundstart_staffing()
	// The same per-unit log Aeri sends from her rounds, for reading what went wrong
	SSamas.start_interaction_log()
	var/runtimes_at_start = GLOB.total_runtimes
	var/list/watches = list()
	var/started = world.time
	var/ends = started + AMAS_SOAK_MINUTES MINUTES
	// When each mess happens, and what it is
#ifdef AMAS_SOAK_VINES
	// A vine outbreak and nothing else, so the report shows how the crew does against the vines alone
	var/list/mess_times = list(1 MINUTES)
	var/list/mess_kinds = list("vines")
#else
	var/list/mess_times = list(2 MINUTES, 3 MINUTES, 5 MINUTES, 6 MINUTES, 7 MINUTES, 8 MINUTES, 12 MINUTES)
	var/list/mess_kinds = list("blast", "killer", "fire", "relief", "breach", "lights", "blast")
#endif
	var/list/mess_log = list()
	// How security answers a killer on the loose: when the first officer got there, and how many came
	var/killer_at = 0
	var/first_officer_at = 0
	var/most_officers = 0
	// How the crew does against a vine outbreak: the most vines at once, and when the last one went
	var/vines_at = 0
	var/most_vines = 0
	var/vines_gone_at = 0
	var/list/vine_counts = list()
	var/list/vine_notes = list()
	while(world.time < ends)
		sleep(AMAS_SOAK_SAMPLE)
		var/elapsed = world.time - started
		if(length(mess_times) && elapsed >= mess_times[1])
			mess_log += "[DisplayTimeText(elapsed)]: [make_mess(mess_kinds[1])]"
			if(mess_kinds[1] == "killer")
				killer_at = world.time
			if(mess_kinds[1] == "vines")
				vines_at = world.time
#ifdef AMAS_SOAK_VINE_PLAYER
				INVOKE_ASYNC(src, PROC_REF(stand_in_player), ends)
#endif
			mess_times.Cut(1, 2)
			mess_kinds.Cut(1, 2)
		if(vines_at && !vines_gone_at)
			var/vine_count = amas_soak_station_vines()
			most_vines = max(most_vines, vine_count)
			if(!(round(elapsed / AMAS_SOAK_SAMPLE) % 4))
				vine_counts += "[DisplayTimeText(elapsed)] [vine_count]"
				vine_notes += "[DisplayTimeText(elapsed)]: [amas_soak_vine_note()]"
			if(!vine_count && world.time > vines_at + AMAS_SOAK_SAMPLE)
				vines_gone_at = world.time
		var/mob/living/carbon/human/killer = soak_killer?.resolve()
		if(killer_at && killer && !QDELETED(killer))
			var/near = 0
			for(var/datum/amas_brain/security/officer in SSamas.all_brains())
				if(!QDELETED(officer.body) && officer.body.stat == STABLE && officer.body.z == killer.z && get_dist(officer.body, killer) <= 7)
					near++
			if(near && !first_officer_at)
				first_officer_at = world.time
			most_officers = max(most_officers, near)
		for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
			if(QDELETED(brain.body))
				continue
			var/datum/amas_soak_watch/watch = watches[brain]
			if(isnull(watch))
				watch = new(brain)
				watches[brain] = watch
			watch.look(brain, elapsed)
	var/list/report = list()
	var/list/lines = list("AMAS soak on [SSmapping.current_map.map_name], [AMAS_SOAK_MINUTES] minutes")
	lines += "Runtimes during the soak: [GLOB.total_runtimes - runtimes_at_start]"
#ifdef AMAS_SOAK_QUIET
	lines += "Storyteller halted for the soak, so no random events ran after it started"
#endif
	lines += "Messes: [jointext(mess_log, "; ")]"
	if(killer_at)
		var/datum/amas_wanted/killer_entry = soak_killer_entry
		var/mob/living/carbon/human/caught = soak_killer?.resolve()
		lines += "Killer on the loose: first officer there [first_officer_at ? "after [DisplayTimeText(first_officer_at - killer_at)]" : "never"], most officers at once [most_officers], backup called [killer_entry?.reinforcements_sent ? "yes" : "no"], [killer_entry?.jailed ? "jailed" : (caught ? (caught.handcuffed ? "cuffed" : (caught.stat == DEAD ? "dead" : "still loose")) : "gone")]"
#ifdef AMAS_SOAK_VINE_PLAYER
#ifdef AMAS_SOAK_VINE_PLAYER_ALONE
	lines += "Stand-in player cut [stand_in_cuts] vines, and the crew were not told about it"
#else
	lines += "Stand-in player cut [stand_in_cuts] vines, and the crew were told the way a real player's cuts tell them"
#endif
#endif
	if(length(vine_notes))
		lines += "Vine work each minute (reported vines, on the edge, then per unit with a tool: what it is doing, and of the reported vines how many it could take, are skipped, claimed, near danger, or not its job):"
		lines += vine_notes
	if(vines_at)
		var/list/mutation_counts = list()
		for(var/obj/structure/spacevine/vine as anything in SSamas.all_vines)
			if(!is_station_level(vine.z))
				continue
			for(var/datum/spacevine_mutation/mutation as anything in vine.mutations)
				mutation_counts[mutation.name] += 1
		var/list/mutation_parts = list()
		for(var/name in mutation_counts)
			mutation_parts += "[name] [mutation_counts[name]]"
		lines += "Mutations on the vines left: [length(mutation_parts) ? jointext(mutation_parts, ", ") : "none"]"
		lines += "Vines: most at once [most_vines], [vines_gone_at ? "all cleared after [DisplayTimeText(vines_gone_at - vines_at)]" : "[amas_soak_station_vines()] left at the end"]. Count over time: [jointext(vine_counts, ", ")]"
	var/stuck_units = 0
	for(var/datum/amas_brain/brain as anything in watches)
		var/datum/amas_soak_watch/watch = watches[brain]
		// A unit deleted outright leaves a null key behind
		if(isnull(watch))
			continue
		if(length(watch.finish(brain)))
			stuck_units++
		report[watch.name] = watch.as_list(brain)
		lines += watch.summary(brain)
		for(var/note in watch.stuck_notes)
			lines += "    STUCK [note]"
	lines += "Units stuck at least once: [stuck_units] of [length(watches)]"
	rustg_file_write(json_encode(report), "data/amas_soak.json")
	rustg_file_write(jointext(lines, "\n"), "data/amas_soak.txt")
	for(var/line in lines)
		log_world(line)
	if(stuck_units)
		TEST_FAIL("[stuck_units] AMAS units got stuck during the soak. See data/amas_soak.txt.")

/// A stand-in for a player who joins the vine fight a minute after it starts. It is no mob: it walks a point toward the
/// nearest vine at about four tiles a second, ignoring walls, and cuts one vine every AMAS_SOAK_VINE_PLAYER_PACE once it
/// gets there (two seconds by default; a slower pace stands in for a player who also does other things).
/// Unless AMAS_SOAK_VINE_PLAYER_ALONE is set, each cut tells the crew the same way a real player's cut does.
/datum/unit_test/amas_soak/proc/stand_in_player(ends)
	sleep(1 MINUTES)
	var/turf/at
	while(world.time < ends)
		sleep(AMAS_SOAK_VINE_PLAYER_PACE)
		var/obj/structure/spacevine/target
		var/best = INFINITY
		for(var/obj/structure/spacevine/vine as anything in SSamas.all_vines)
			if(QDELETED(vine) || !is_station_level(vine.z))
				continue
			var/far = at ? get_dist(at, vine) : 0
			if(at && vine.z != at.z)
				far += 50
			if(far < best)
				best = far
				target = vine
		if(!target)
			continue
		var/turf/goal = get_turf(target)
		if(!at || at.z != goal.z)
			at = goal
		for(var/i in 1 to max(1, round(AMAS_SOAK_VINE_PLAYER_PACE / 2.5)))
			if(get_dist(at, goal) <= 1)
				break
			at = get_step_towards(at, goal)
		if(get_dist(at, goal) > 1)
			continue
#ifndef AMAS_SOAK_VINE_PLAYER_ALONE
		SSamas.player_cut_vines(null, target)
#endif
		qdel(target)
		stand_in_cuts++

/// The fixed outbreak spot: the hallway floor nearest the middle of the station that a vine can grow on
/proc/amas_soak_fixed_vine_turf()
	var/obj/structure/spacevine/probe = new
	var/turf/best
	var/best_dist = INFINITY
	var/turf/middle = locate(world.maxx / 2, world.maxy / 2, SSmapping.levels_by_trait(ZTRAIT_STATION)[1])
	for(var/area/station/hallway/area in GLOB.areas)
		for(var/turf/open/floor in area.get_turfs_from_all_zlevels())
			if(isopenspaceturf(floor) || floor.z != middle.z)
				continue
			var/dist = get_dist(floor, middle)
			if(dist < best_dist && floor.Enter(probe))
				best_dist = dist
				best = floor
	qdel(probe)
	return best

/// One line on why units are or are not cutting the vines they know about
/proc/amas_soak_vine_note()
	var/edge = 0
	for(var/atom/growth as anything in SSamas.vine_reports)
		if(!QDELETED(growth) && amas_growth_on_edge(growth))
			edge++
	var/list/units = list()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(QDELETED(brain.body) || !length(brain.vine_kit()))
			continue
		var/datum/amas_task/cut_vines/probe = new(brain)
		var/list/claimed = SSamas.claimed_targets(probe.type, brain)
		var/ok = 0
		var/skipped = 0
		var/taken = 0
		var/danger = 0
		var/not_needed = 0
		for(var/atom/growth as anything in probe.get_candidates())
			if(QDELETED(growth) || growth.z != brain.body.z)
				continue
			if(claimed[growth])
				taken++
			else if(!brain.is_reachable(growth))
				skipped++
			else if(brain.in_danger_zone(growth))
				danger++
			else if(!probe.needs_job(growth))
				not_needed++
			else
				ok++
		qdel(probe)
		units += "[brain.body.real_name] ([brain.current_task ? brain.current_task.name : "idle"]) [ok]/[skipped]/[taken]/[danger]/[not_needed]"
	var/list/mutation_counts = list()
	for(var/obj/structure/spacevine/vine as anything in SSamas.all_vines)
		if(!is_station_level(vine.z))
			continue
		for(var/datum/spacevine_mutation/mutation as anything in vine.mutations)
			mutation_counts[mutation.name] += 1
	var/list/mutation_parts = list()
	for(var/name in mutation_counts)
		mutation_parts += "[name] [mutation_counts[name]]"
	return "[length(SSamas.vine_reports)] reported, [edge] on the edge[length(mutation_parts) ? " (mutations: [jointext(mutation_parts, ", ")])" : ""]. [jointext(units, "; ")]"

/// How many vines there are on the station
/proc/amas_soak_station_vines()
	. = 0
	for(var/obj/structure/spacevine/vine as anything in SSamas.all_vines)
		if(is_station_level(vine.z))
			.++

/// Whether a unit's job is one that waits on purpose, like riding a shuttle or sitting out a storm
/datum/unit_test/amas_soak/proc/current_task_waits(datum/amas_brain/brain)
	return brain.current_task?.is_waiting()

/// Makes one kind of mess somewhere on the station, and says what it did
/datum/unit_test/amas_soak/proc/make_mess(kind)
	var/list/hallway_turfs = list()
	for(var/area/station/hallway/hall in GLOB.areas)
		for(var/turf/open/floor/spot in hall.get_turfs_from_all_zlevels())
			if(is_station_level(spot.z))
				hallway_turfs += spot
	if(!length(hallway_turfs))
		return "no hallway for a [kind]"
	switch(kind)
		if("blast")
			// Next to a plain wall, so there is something for the engineers to rebuild
			for(var/i in 1 to 50)
				var/turf/spot = pick(hallway_turfs)
				var/near_space = FALSE
				for(var/turf/near as anything in RANGE_TURFS(3, spot))
					if(isspaceturf(near))
						near_space = TRUE
						break
				if(near_space)
					continue
				for(var/turf/closed/wall/wall in orange(1, spot))
					if(istype(wall, /turf/closed/wall/r_wall))
						continue
					explosion(spot, devastation_range = 1, heavy_impact_range = 1, light_impact_range = 2)
					return "blast at [AREACOORD(spot)]"
			return "no wall for a blast"
		if("killer")
			// Someone wanted for murder, standing in a hallway with a gun out. Security has to find and bring them in.
			var/turf/open/spot = pick(hallway_turfs)
			var/mob/living/carbon/human/consistent/killer = new(spot)
			killer.fully_replace_character_name(killer.real_name, "Soak Killer")
			killer.put_in_hands(new /obj/item/gun/ballistic/automatic/pistol(killer))
			soak_killer = WEAKREF(killer)
			soak_killer_entry = SSamas.get_or_make_wanted(killer)
			soak_killer_entry.add_charge("Murder", AMAS_ASSAULT_STARS_MAX, "soak")
			soak_killer_entry.seen(killer)
			return "killer loose at [AREACOORD(spot)]"
		if("relief")
			// A relief team on station, so its medics and engineer get a full shift of work to show for
			// Keep it here for the rest of the soak, as a casualty event that drags on would
			SSamas.relief_needed_at = world.time + 30 MINUTES
			SSamas.drop_relief_team("the soak")
			return "relief team dropped at arrivals"
		if("breach")
			// A hole to space in a hallway, behind firelocks, the kind of job the relief engineer could not reach
			for(var/i in 1 to 50)
				var/turf/spot = pick(hallway_turfs)
				var/turf/space
				for(var/turf/near as anything in RANGE_TURFS(3, spot))
					if(isspaceturf(near))
						space = near
						break
				if(isnull(space))
					continue
				explosion(spot, devastation_range = 1, heavy_impact_range = 2, light_impact_range = 3)
				return "breach at [AREACOORD(spot)]"
			return "no hull for a breach"
		if("fire")
			var/turf/open/spot = pick(hallway_turfs)
			spot.atmos_spawn_air("[GAS_PLASMA]=30;[GAS_O2]=30;[TURF_TEMPERATURE(1000)]")
			return "fire at [AREACOORD(spot)]"
		if("vines")
			// The real event's start, so the vines begin where and how they would in a round
			var/datum/round_event_control/spacevine/control = locate() in SSevents.control
			var/datum/round_event/spacevine/outbreak = new(FALSE, control)
#ifdef AMAS_SOAK_VINE_FIXED
			// The same start every run, so two soaks can be compared: plain vines with middling stats in one hallway spot
			outbreak.override_turf = amas_soak_fixed_vine_turf()
			outbreak.mutations_overridden = TRUE
			outbreak.potency = 75
			outbreak.production = 3
#endif
#ifdef AMAS_SOAK_VINE_MUTATION
			outbreak.mutations_overridden = TRUE
			outbreak.override_mutations = list(AMAS_SOAK_VINE_MUTATION)
#endif
			outbreak.start()
			SSevents.running -= outbreak
			qdel(outbreak)
			var/obj/structure/spacevine/first
			for(var/obj/structure/spacevine/vine as anything in SSamas.all_vines)
				if(is_station_level(vine.z))
					first = vine
					break
#ifdef AMAS_SOAK_VINE_FROZEN
			// No new mutations as the vines spread, so two soaks with the same mutations face the same vines
			if(first?.master)
				first.master.mutativeness = 0
#endif
			return "vine outbreak at [first ? AREACOORD(first) : "nowhere"]"
		if("lights")
			var/broken = 0
			for(var/obj/machinery/light/light as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/light))
				if(!is_station_level(light.z) || prob(95))
					continue
				light.break_light_tube()
				broken++
			return "broke [broken] lights"
	return "unknown mess [kind]"

#endif

#undef AMAS_SOAK_MINUTES
#undef AMAS_SOAK_SAMPLE
#undef AMAS_SOAK_STUCK_TIME
#undef AMAS_SOAK_GIVE_UP_LIMIT
#undef AMAS_SOAK_VINE_PLAYER_PACE
#endif
