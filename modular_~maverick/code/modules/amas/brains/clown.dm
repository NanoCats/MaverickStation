/**
 * The clown automaton: a test target for security. It wanders the halls honking, and every few minutes pulls a prank
 * that is a light crime: lubing the floor, dropping a banana peel or drawing graffiti. AMAS witnesses report it like
 * any other crime, so security comes for it, and it can be cuffed and jailed like a person.
 *
 * Nobody cares if it gets roughed up. Hitting it, or even breaking it, is never reported as a crime.
 */
/datum/amas_brain
	/// Whether security treats this body like a person: charges it, chases it and jails it. Only test targets like the clown do.
	var/answers_to_law = FALSE

/// An AMAS body security leaves alone, which is every one but a test target
/proc/amas_above_the_law(mob/living/person)
	var/datum/amas_brain/brain = SSamas.brain_of(person)
	return brain && !brain.answers_to_law

/datum/amas_brain/clown
	name = "Clown automaton"
	department = DEPARTMENT_SERVICE
	answers_to_law = TRUE
	task_types = list(
		/datum/amas_task/prank,
		/datum/amas_task/patrol,
	)
	/// world.time of the next prank
	var/next_prank_at = 0
	/// world.time of the next honk at a passerby
	var/next_honk_at = 0

/datum/amas_brain/clown/New()
	. = ..()
	next_prank_at = world.time + rand(AMAS_CLOWN_PRANK_MIN, AMAS_CLOWN_PRANK_MAX)

/// It brings its own bike horn
/datum/amas_brain/clown/setup_body()
	if(!ishuman(body) || (locate(/obj/item/bikehorn) in body.get_all_contents()))
		return
	var/obj/item/bikehorn/horn = new(body)
	if(!body.equip_to_storage(horn, ITEM_SLOT_BACK, indirect_action = TRUE) && !body.put_in_hands(horn))
		horn.forceMove(body.drop_location())

/// The clown walks the halls and common rooms, where the people are
/datum/amas_brain/clown/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/hallway) || ispath(area_type, /area/station/commons) || ispath(area_type, /area/station/service/bar) || ispath(area_type, /area/station/service/cafeteria))
			patrol_area_types += area_type
	return patrol_area_types

/// Honks at someone walking by, now and then
/datum/amas_brain/clown/check_urgent()
	. = ..()
	if(. || world.time < next_honk_at || !can_work())
		return
	next_honk_at = world.time + rand(30 SECONDS, 90 SECONDS)
	for(var/mob/living/carbon/human/person in oview(3, body))
		if(person.stat != STABLE || SSamas.brain_of(person))
			continue
		honk(person)
		return

/datum/amas_brain/clown/proc/honk(atom/at)
	if(at)
		body.face_atom(at)
	playsound(body, 'sound/items/bikehorn.ogg', 50, TRUE)
	body.say(amas_line("clown_honk"), forced = "AMAS clown")

/// Being hit is part of the job. It honks, and nobody gets in trouble for it.
/datum/amas_brain/clown/report_attack_on_self(mob/living/offender)
	return

/datum/amas_brain/clown/report_own_death()
	return

/datum/amas_brain/clown/friendly_fire_line(mob/living/offender)
	return amas_line("clown_hurt")

/datum/amas_brain/clown/firm_warning_line(mob/living/offender)
	return amas_line("clown_hurt")

/datum/amas_brain/clown/hostile_line(mob/living/offender)
	return amas_line("clown_flee")

/datum/amas_brain/clown/shove_line(mob/living/offender, firm)
	return amas_line("clown_hurt")

/// The prank's crime, called in by whoever saw it. A second prank while it still has a star counts for two.
/datum/amas_brain/clown/proc/commit_prank(crime)
	var/repeat = SSamas.stars_on(body) >= 1
	SSamas.crime_seen(body, repeat ? "[crime] (repeat offense)" : crime, repeat ? 2 : 1)
	next_prank_at = world.time + rand(AMAS_CLOWN_PRANK_MIN, AMAS_CLOWN_PRANK_MAX)

/**
 * A prank: walks to a spot out in a hall or common room and does something silly that is also a light crime.
 */
/datum/amas_task/prank
	name = "Pulling a prank"
	work_time = 2 SECONDS
	/// Which prank: "lube", "peel" or "graffiti"
	var/prank

/datum/amas_task/prank/pick_target()
	var/datum/amas_brain/clown/clown = brain
	if(!istype(clown) || world.time < clown.next_prank_at || SSamas.wanted_frozen)
		return FALSE
	var/list/area_types = clown.get_patrol_area_types()
	var/turf/open/floor/spot
	// Somewhere it is now, if it is out in the halls already, else somewhere nearby
	var/turf/here = get_turf(clown.body)
	if(isfloorturf(here) && (here.loc.type in area_types))
		spot = here
	else if(length(area_types))
		spot = get_safe_random_station_turf(area_types)
	if(!isfloorturf(spot) || spot.z != clown.body.z || !clown.is_reachable(spot))
		return FALSE
	target = spot
	prank = pick("lube", "peel", "graffiti")
	return TRUE

/datum/amas_task/prank/still_needed()
	return isfloorturf(target)

/datum/amas_task/prank/describe()
	switch(prank)
		if("lube")
			return "lubing the floor in [get_area_name(target, TRUE)]"
		if("peel")
			return "leaving a banana peel in [get_area_name(target, TRUE)]"
	return "drawing on the floor in [get_area_name(target, TRUE)]"

/datum/amas_task/prank/brief()
	return "Pranking ([get_area_name(target, TRUE)])"

/datum/amas_task/prank/do_job(mob/living/worker)
	var/datum/amas_brain/clown/clown = brain
	var/turf/open/floor/spot = get_turf(worker)
	if(!istype(clown) || !isfloorturf(spot))
		return
	var/crime
	switch(prank)
		if("lube")
			for(var/turf/open/floor/wet in range(1, spot))
				if(wet != spot)
					wet.MakeSlippery(TURF_WET_LUBE, min_wet_time = AMAS_CLOWN_LUBE_TIME, wet_time_to_add = AMAS_CLOWN_LUBE_TIME)
			worker.visible_message(span_warning("[worker] squirts lube all over the floor!"))
			crime = "Creating a slip hazard"
		if("peel")
			new /obj/item/grown/bananapeel(get_step(spot, worker.dir) || spot)
			worker.visible_message(span_warning("[worker] drops a banana peel and snickers."))
			crime = "Littering"
		else
			var/obj/effect/decal/cleanable/crayon/drawing = new(spot, pick(COLOR_RED, COLOR_BLUE, COLOR_YELLOW, COLOR_GREEN, COLOR_PINK), pick("clown", "heart", "face", "peace"))
			drawing.name = "graffiti"
			worker.visible_message(span_warning("[worker] scribbles on the floor with a crayon."))
			crime = "Vandalism"
	clown.honk()
	clown.log_activity("Pulled a prank ([prank]) in [get_area_name(spot, TRUE)].")
	clown.commit_prank(crime)
