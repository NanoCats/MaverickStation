/**
 * TEMPORARY DEBUG TOOL. Remove once the AMAS paramedic has learned from leadership's recorded run.
 *
 * Debug-Paramedic spreads downed crew around the station, so leadership can play paramedic, record how it is done,
 * and the AMAS paramedic can learn from it. Each body wears a jumpsuit with suit sensors on full tracking and an ID,
 * so the crew monitor shows them like real crew. Spots are picked from hallways, maintenance and rooms next to space.
 */

/// How many bodies one use of the verb spreads out
#define DEBUG_PARAMEDIC_COUNT 12

/// The states a body can be found in, picked in turn so every batch has a spread
GLOBAL_LIST_INIT(debug_paramedic_states, list(
	"soft crit",
	"hard crit",
	"bleeding",
	"broken leg",
	"burned",
	"dead, fresh",
	"dead a while",
	"suffocating",
	"poisoned",
	"automaton down",
))

ADMIN_VERB(debug_paramedic, R_DEBUG, "Debug-Paramedic", "TEMPORARY. Spreads downed crew around the station in different states, for paramedic practice.", ADMIN_CATEGORY_DEBUG)
	var/answer = tgui_alert(user, "This spreads [DEBUG_PARAMEDIC_COUNT] downed crew around the station: crit, bleeding, broken bones, burns, dead and more, some in maintenance and next to space. Local testing only.", "Debug-Paramedic", list("Spread them", "Cancel"))
	if(answer != "Spread them")
		return
	var/list/spots = debug_paramedic_spots()
	if(!length(spots))
		to_chat(user, span_warning("No station floor to put anyone on."))
		return
	var/list/report = list()
	for(var/i in 1 to DEBUG_PARAMEDIC_COUNT)
		var/turf/spot = pick_n_take(spots)
		if(isnull(spot))
			break
		var/state = GLOB.debug_paramedic_states[((i - 1) % length(GLOB.debug_paramedic_states)) + 1]
		var/mob/living/carbon/human/patient = debug_paramedic_spawn(spot, state)
		report += "[patient.real_name]: [state] at [get_area_name(spot, TRUE)] ([spot.x], [spot.y])"
	to_chat(user, boxed_message(span_notice("<b>Debug-Paramedic</b><br>[jointext(report, "<br>")]")))
	message_admins("[key_name_admin(user)] spread [length(report)] downed crew around the station with Debug-Paramedic.")
	log_admin("[key_name(user)] used Debug-Paramedic.")
	BLACKBOX_LOG_ADMIN_VERB("Debug Paramedic")

/// Floor spots for the bodies: a third each from hallways, maintenance and rooms next to space, where there are any
/proc/debug_paramedic_spots()
	var/list/halls = list()
	var/list/maint = list()
	var/list/edges = list()
	for(var/z_level in SSmapping.levels_by_trait(ZTRAIT_STATION))
		for(var/turf/open/floor/spot in Z_TURFS(z_level))
			if(spot.is_blocked_turf() || !istype(spot.loc, /area/station))
				continue
			if(istype(spot.loc, /area/station/hallway))
				halls += spot
			else if(istype(spot.loc, /area/station/maintenance))
				maint += spot
			else
				for(var/turf/near as anything in RANGE_TURFS(2, spot))
					if(isspaceturf(near))
						edges += spot
						break
		CHECK_TICK
	. = list()
	for(var/list/group as anything in list(halls, maint, edges))
		for(var/i in 1 to CEILING(DEBUG_PARAMEDIC_COUNT / 3, 1))
			if(length(group))
				. += pick_n_take(group)

/// Makes one downed crew member in the given state
/proc/debug_paramedic_spawn(turf/spot, state)
	var/mob/living/carbon/human/patient
	if(state == "automaton down")
		patient = create_amas_automaton(spot, SSjob.get_job_type(/datum/job/assistant))
		// A machine does not breathe, so it is knocked down with damage alone, spread over its limbs
		for(var/i in 1 to 12)
			if(patient.health <= HEALTH_THRESHOLD_CRIT - 15)
				break
			patient.take_overall_damage(brute = 20, burn = 10)
			patient.updatehealth()
		return patient
	patient = new /mob/living/carbon/human(spot)
	patient.equipOutfit(/datum/outfit/job/assistant)
	var/obj/item/clothing/under/uniform = patient.w_uniform
	if(istype(uniform))
		uniform.set_sensor_mode(SENSOR_COORDS)
	switch(state)
		if("soft crit")
			patient.adjust_brute_loss(80)
			debug_paramedic_settle(patient, HEALTH_THRESHOLD_CRIT - 10)
		if("hard crit")
			patient.adjust_brute_loss(70)
			patient.adjust_fire_loss(40)
			debug_paramedic_settle(patient, HEALTH_THRESHOLD_FULLCRIT - 10)
		if("bleeding")
			patient.adjust_brute_loss(60)
			var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
			chest?.force_wound_upwards(/datum/wound/slash/flesh/severe, wound_source = "Debug-Paramedic")
		if("broken leg")
			patient.adjust_brute_loss(80)
			var/obj/item/bodypart/leg = patient.get_bodypart(BODY_ZONE_L_LEG)
			leg?.force_wound_upwards(/datum/wound/blunt/bone/severe, wound_source = "Debug-Paramedic")
		if("burned")
			patient.adjust_fire_loss(90)
			debug_paramedic_settle(patient, HEALTH_THRESHOLD_CRIT - 5)
		if("dead, fresh")
			patient.adjust_brute_loss(120)
			patient.adjust_oxy_loss(100)
			patient.death()
		if("dead a while")
			patient.adjust_brute_loss(120)
			patient.adjust_oxy_loss(100)
			patient.death()
			patient.timeofdeath = world.time - 8 MINUTES
		if("suffocating")
			debug_paramedic_settle(patient, HEALTH_THRESHOLD_CRIT - 15)
		if("poisoned")
			patient.adjust_tox_loss(90)
			debug_paramedic_settle(patient, HEALTH_THRESHOLD_CRIT - 5)
	return patient

/// Tops a patient's damage up with lack of air until their health reaches the target, since limbs cap the damage they take
/proc/debug_paramedic_settle(mob/living/carbon/human/patient, target_health)
	patient.updatehealth()
	if(patient.health > target_health)
		patient.adjust_oxy_loss(patient.health - target_health)
	patient.updatehealth()

#undef DEBUG_PARAMEDIC_COUNT
