/// A unit someone is hitting up close hits back with the best thing it has, while it is in good shape and the hits are fresh
/datum/unit_test/amas_fight_back

/datum/unit_test/amas_fight_back/Run()
	amas_test_reset_wanted()
	var/datum/job/job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += janitor_body
	var/brain_type = GLOB.amas.job_brains[job.type] || /datum/amas_brain
	var/datum/amas_brain/janitor = new brain_type(janitor_body, run_loc_floor_bottom_left, null, job)
	janitor.paused = TRUE
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, EAST))

	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox, run_loc_floor_bottom_left)
	// A janitor walks about with its trash bag in hand: put it down to take up the toolbox
	janitor.free_a_hand()
	janitor_body.put_in_hands(toolbox)
	TEST_ASSERT_EQUAL(janitor.fight_back_weapon(take = FALSE), toolbox, "The unit did not pick the toolbox in its hand to fight with.")

	janitor.hostile_until[WEAKREF(attacker)] = world.time + 1 MINUTES
	janitor.last_hit_at = world.time
	TEST_ASSERT(janitor.should_fight_back(attacker), "A healthy unit hit just now by someone next to it did not want to fight back.")
	janitor.check_danger()
	TEST_ASSERT(istype(janitor.current_task, /datum/amas_task/defend), "The unit did not fight back, it was [janitor.current_task ? janitor.current_task.describe() : "idle"].")
	TEST_ASSERT_EQUAL(janitor.current_task.target, attacker, "The unit fought back at the wrong person.")
	TEST_ASSERT(janitor.current_task.still_needed(), "The unit gave up fighting back straight away.")

	// Hits that are old news, or someone who moved off, end it
	janitor.last_hit_at = world.time - AMAS_FIGHT_BACK_WINDOW - 1
	TEST_ASSERT(!janitor.should_fight_back(attacker), "The unit wanted to fight back long after the last hit.")
	TEST_ASSERT(!janitor.current_task.still_needed(), "The unit kept fighting long after the last hit.")
	janitor.end_task()

/// AI monkeys count as animals: an angry one gets put down by security, never booked or arrested
/datum/unit_test/amas_angry_monkey

/datum/unit_test/amas_angry_monkey/Run()
	amas_test_reset_wanted()
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, run_loc_floor_bottom_left, null, job)
	officer.paused = TRUE

	var/turf/near = locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/species/monkey/calm = allocate(/mob/living/carbon/human/species/monkey, get_step(near, NORTH))
	TEST_ASSERT(amas_is_wildlife(calm), "An AI monkey did not count as an animal.")
	TEST_ASSERT(!amas_is_dangerous_wildlife(calm), "A calm monkey counted as dangerous.")
	TEST_ASSERT(!amas_is_lawful_subject(calm), "A monkey counted as someone to arrest.")

	var/mob/living/carbon/human/species/monkey/angry/mauler = allocate(/mob/living/carbon/human/species/monkey/angry, near)
	TEST_ASSERT(amas_is_dangerous_wildlife(mauler), "An angry monkey did not count as dangerous.")
	TEST_ASSERT(!SSamas.crime_seen(mauler, "Assault", 3, officer_body), "A monkey's attack went on the record as a crime.")
	TEST_ASSERT_NULL(SSamas.find_wanted(mauler), "A monkey got a wanted entry.")
	officer.check_danger()
	TEST_ASSERT(istype(officer.current_task, /datum/amas_task/cull_wildlife), "Security did not go after the angry monkey, it was [officer.current_task ? officer.current_task.describe() : "idle"].")
	TEST_ASSERT_EQUAL(officer.current_task.target, mauler, "Security went after the wrong monkey.")
	officer.end_task()

// Records for suspects with none are filed by the AMAS core from a camera now: see amas_camera_record in amas_identity.dm

/// A grievance weighs the damage a hit did, and how believably it was meant for someone else
/datum/unit_test/amas_grievance_damage

/datum/unit_test/amas_grievance_damage/Run()
	amas_test_reset_wanted()
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += automaton
	var/datum/amas_brain/generic/brain = new(automaton, run_loc_floor_bottom_left, null, job)
	brain.paused = TRUE
	var/turf/far = locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)

	var/mob/living/carbon/human/light = allocate(/mob/living/carbon/human/consistent, far)
	brain.add_grievance(light, ATTACKER_DAMAGING_ATTACK, 8)
	TEST_ASSERT(brain.grievance_against(light) < 1, "A light hit from across the room counted as a full hit: [brain.grievance_against(light)].")
	TEST_ASSERT(!brain.is_hostile_to(light), "A light hit turned the unit hostile.")
	qdel(light)

	var/mob/living/carbon/human/heavy = allocate(/mob/living/carbon/human/consistent, far)
	brain.add_grievance(heavy, ATTACKER_DAMAGING_ATTACK, 60)
	TEST_ASSERT(brain.is_hostile_to(heavy), "One hit for 60 damage did not turn the unit hostile.")
	qdel(heavy)

	var/mob/living/carbon/human/close = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, EAST))
	brain.add_grievance(close, ATTACKER_DAMAGING_ATTACK, 15)
	TEST_ASSERT(brain.grievance_against(close) > 1.4, "A hit at point blank did not count for more: [brain.grievance_against(close)].")
	qdel(close)

	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, get_step(run_loc_floor_bottom_left, NORTH))
	var/mob/living/carbon/human/aimer = allocate(/mob/living/carbon/human/consistent, far)
	brain.add_grievance(aimer, ATTACKER_DAMAGING_ATTACK, 15)
	TEST_ASSERT(brain.grievance_against(aimer) < 0.6, "A shot with a carp right by the unit was not forgiven as aimed at the carp: [brain.grievance_against(aimer)].")
	qdel(carp)

/// Someone who served their sentence gets a pass out of the brig, and security comes to walk them out
/datum/unit_test/amas_release_escort

/datum/unit_test/amas_release_escort/Run()
	amas_test_reset_wanted()
	var/list/old_public = SSamas.public_areas
	SSamas.public_areas = list()
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, run_loc_floor_bottom_left, null, job)
	officer.paused = TRUE
	var/mob/living/carbon/human/freed = allocate(/mob/living/carbon/human/consistent, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))

	SSamas.grant_release(freed)
	TEST_ASSERT(amas_has_release_pass(freed), "Serving a sentence gave no pass out of the brig.")
	var/datum/amas_task/release_escort/escort = new(officer)
	TEST_ASSERT(escort.needs_job(freed), "Security did not want to walk the freed prisoner out.")
	TEST_ASSERT(freed in escort.get_candidates(), "Security had nobody on its list to walk out.")
	qdel(escort)

	// Reaching a public area spends the pass
	SSamas.public_areas[get_area(freed)] = TRUE
	TEST_ASSERT(!amas_has_release_pass(freed), "The pass outlasted reaching a public area.")
	SSamas.public_areas = old_public

/// The character editor reads a species description as a list of paragraphs, and crashes on a plain string
/datum/unit_test/amas_species_description

/datum/unit_test/amas_species_description/Run()
	var/datum/species/android/amas_automaton/frame = new
	TEST_ASSERT(islist(frame.get_species_description()), "The AMAS Unit description is not a list, so the character editor crashes on it.")
	qdel(frame)

/// A crewmember in the way gets walked around first. Only with no way around does the unit ask them to move.
/datum/unit_test/amas_path_around

/datum/unit_test/amas_path_around/Run()
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += automaton
	var/datum/amas_brain/generic/brain = new(automaton, run_loc_floor_bottom_left, null, job)
	brain.paused = TRUE
	var/turf/next = get_step(run_loc_floor_bottom_left, EAST)
	var/mob/living/carbon/human/blocker = allocate(/mob/living/carbon/human/consistent, next)

	TEST_ASSERT(brain.get_past(blocker, next), "The unit did nothing about someone in its way.")
	TEST_ASSERT_EQUAL(brain.current_avoid_turf(), next, "The unit did not plan its route around the person in its way.")
	TEST_ASSERT_EQUAL(brain.next_excuse_me_at, 0, "The unit asked them to move before trying to go around.")

	// No route around: the detour fails, and next time the unit asks instead
	brain.detour_failed()
	TEST_ASSERT_NULL(brain.current_avoid_turf(), "The unit kept steering around a tile it could not get around.")
	TEST_ASSERT(brain.get_past(blocker, next), "The unit did nothing once it could not go around.")
	TEST_ASSERT(brain.next_excuse_me_at > world.time, "The unit did not ask to get past when there was no way around.")

/// AMAS Units wear underwear like synths. A species that wears none must not have its genitals hidden by the underwear picked in the editor.
/datum/unit_test/amas_bare_breasts

/datum/unit_test/amas_bare_breasts/Run()
	if(CONFIG_GET(flag/disable_erp_preferences) || CONFIG_GET(flag/disable_lewd_items))
		return
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += automaton
	TEST_ASSERT(!HAS_TRAIT(automaton, TRAIT_NO_UNDERWEAR), "AMAS Units cannot wear underwear.")
	automaton.gender = FEMALE
	amas_give_figure(automaton)
	for(var/obj/item/worn in automaton.get_equipped_items())
		qdel(worn)
	var/obj/item/organ/genital/breasts/breasts = automaton.get_organ_slot(ORGAN_SLOT_BREASTS)
	TEST_ASSERT_NOTNULL(breasts, "A female automaton has no breasts.")
	breasts.visibility_preference = GENITAL_HIDDEN_BY_CLOTHES
	var/datum/bodypart_overlay/mutant/genital/overlay = breasts.bodypart_overlay
	var/datum/sprite_accessory/genital/accessory = overlay?.sprite_datum
	TEST_ASSERT_NOTNULL(accessory, "No breast sprite to check.")
	automaton.undershirt = "Nude"
	automaton.underwear = "Nude"
	automaton.bra = "Nude"
	automaton.underwear_visibility = NONE
	TEST_ASSERT(!accessory.is_hidden(automaton), "Bare breasts were hidden.")
	automaton.bra = "Sports Bra"
	TEST_ASSERT(accessory.is_hidden(automaton), "A bra did not cover an AMAS Unit's breasts.")

	// A species that wears no underwear: the picked bra stays on the mob but must not hide anything
	ADD_TRAIT(automaton, TRAIT_NO_UNDERWEAR, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!accessory.is_hidden(automaton), "Underwear the body cannot wear hid its breasts.")
	var/obj/item/clothing/under/color/grey/jumpsuit = allocate(/obj/item/clothing/under/color/grey)
	automaton.equip_to_slot_or_del(jumpsuit, ITEM_SLOT_ICLOTHING)
	TEST_ASSERT(accessory.is_hidden(automaton), "A jumpsuit did not hide the breasts.")
	REMOVE_TRAIT(automaton, TRAIT_NO_UNDERWEAR, TRAIT_SOURCE_UNIT_TESTS)

/// The AMAS Unit head and torso match the advanced robotic limbs, glow included
/datum/unit_test/amas_advanced_frame

/datum/unit_test/amas_advanced_frame/Run()
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += automaton
	for(var/zone in list(BODY_ZONE_HEAD, BODY_ZONE_CHEST))
		var/obj/item/bodypart/part = automaton.get_bodypart(zone)
		TEST_ASSERT_NOTNULL(part, "An AMAS Unit has no [zone].")
		TEST_ASSERT(part.is_emissive, "The AMAS Unit [zone] does not glow like the advanced limbs.")
		var/state = "[part.limb_id]_[zone]"
		TEST_ASSERT(icon_exists(UNLINT(part.icon_static), state), "The AMAS Unit [zone] has no [state] sprite.")
		TEST_ASSERT(icon_exists(UNLINT(part.icon_static), "[state]_e"), "The AMAS Unit [zone] has no glow sprite.")
		TEST_ASSERT(icon_exists(part.icon, initial(part.icon_state)), "The loose AMAS Unit [zone] has no item sprite.")

/// A cable run out in space follows the catwalks already laid, rather than turning bare lattice into new ones
/datum/unit_test/amas_cable_follows_catwalks
	var/list/changed_turfs = list()

/datum/unit_test/amas_cable_follows_catwalks/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/from_spot = origin
	var/turf/to_spot = locate(origin.x + 2, origin.y, origin.z)
	var/turf/lattice_spot = locate(origin.x + 1, origin.y, origin.z)
	var/list/turf/catwalk_spots = list(locate(origin.x, origin.y + 1, origin.z), locate(origin.x + 1, origin.y + 1, origin.z), locate(origin.x + 2, origin.y + 1, origin.z))
	for(var/turf/spot as anything in list(lattice_spot) + catwalk_spots)
		changed_turfs[spot] = spot.type
		spot.ChangeTurf(/turf/open/space)
	allocate(/obj/structure/lattice, lattice_spot)
	for(var/turf/spot as anything in catwalk_spots)
		allocate(/obj/structure/lattice/catwalk, spot)
	var/obj/structure/cable/from_cable = amas_test_cable(from_spot)
	var/obj/structure/cable/to_cable = amas_test_cable(to_spot)
	TEST_ASSERT_NOTEQUAL(from_cable.powernet, to_cable.powernet, "The two ends started on one powernet.")
	var/list/turf/gap = amas_find_cable_gap(from_cable.powernet, list(to_cable.powernet), eva = TRUE)
	TEST_ASSERT_NOTNULL(gap, "No cable run was found along the catwalks.")
	TEST_ASSERT(!(lattice_spot in gap), "The run went over bare lattice when a catwalk ran a tile around it.")
	TEST_ASSERT_EQUAL(length(gap), 3, "The run along the catwalks was [length(gap)] tiles, not 3.")

/datum/unit_test/amas_cable_follows_catwalks/Destroy()
	for(var/turf/spot as anything in changed_turfs)
		spot.ChangeTurf(changed_turfs[spot])
	return ..()

/datum/unit_test/amas_cable_follows_catwalks/proc/amas_test_cable(turf/spot)
	var/obj/structure/cable/cable = allocate(/obj/structure/cable, spot)
	var/datum/powernet/net = new()
	net.add_cable(cable)
	return cable

/// A security cyborg has an energy gun with a disable and a kill mode again, not a disabler alone
/datum/unit_test/amas_secborg_egun

/datum/unit_test/amas_secborg_egun/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot)
	borg.model.transform_to(/obj/item/robot_model/security, forced = TRUE, transform = FALSE)
	var/obj/item/gun/energy/gun = amas_cyborg_gun(borg, TRUE)
	TEST_ASSERT_NOTNULL(gun, "The security cyborg has no gun.")
	TEST_ASSERT(amas_gun_has_mode(gun, TRUE), "The security cyborg's gun has no kill mode.")
	TEST_ASSERT(amas_gun_has_mode(gun, FALSE), "The security cyborg's gun has no disable mode.")
	amas_set_gun_mode(gun, TRUE)
	var/obj/item/ammo_casing/energy/shot = gun.ammo_type[gun.select]
	TEST_ASSERT(shot.harmful, "Setting the security cyborg's gun to kill left it on disable.")

/// Assault wave members wear their own kit with what they cannot use left out, and count as down once they are down
/datum/unit_test/amas_assault_waves

/datum/unit_test/amas_assault_waves/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/suspect = amas_test_person(run_loc_floor_top_right, "Wave Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.stars = AMAS_STARS_REINFORCEMENTS
	entry.active = TRUE
	SSamas.start_wave(entry, AMAS_WAVE_RESPONSE)

	var/mob/living/carbon/human/swat = SSamas.make_team_member(run_loc_floor_bottom_left, entry, /datum/amas_brain/security/enforcer/wave, AMAS_WAVE_SWAT)
	allocated += swat
	var/datum/amas_brain/security/enforcer/wave/brain = SSamas.brain_of(swat)
	brain.paused = TRUE
	TEST_ASSERT(findtext(swat.real_name, "SWAT ") == 1, "The SWAT officer was named [swat.real_name].")
	TEST_ASSERT_NULL(locate(/obj/item/terragov_reporter) in swat.get_all_contents(), "The SWAT officer brought a treason reporter it cannot use.")
	TEST_ASSERT_NULL(locate(/obj/item/beamout_tool) in swat.get_all_contents(), "The SWAT officer brought a beamout tool it cannot use.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/gun/ballistic/automatic/sol_rifle) in swat.get_all_contents(), "The SWAT officer came without a rifle.")
	TEST_ASSERT(HAS_TRAIT(swat, TRAIT_MINDSHIELD), "The wave member had no mindshield for its loyalty pinned guns.")
	TEST_ASSERT(brain.still_wanted(entry), "A response team did not want a five star suspect.")
	TEST_ASSERT(SSamas.wave_standing(entry), "A wave with a member on their feet counted as down.")

	swat.death()
	TEST_ASSERT(!SSamas.wave_standing(entry), "A wave with everyone dead still counted as standing.")
	entry.jailed = TRUE
	TEST_ASSERT(!brain.still_wanted(entry), "A response team still wanted a jailed suspect.")

	// Five star officers come in SWAT gear, and keep their gun
	var/mob/living/carbon/human/officer = SSamas.make_team_member(run_loc_floor_bottom_left, entry, /datum/amas_brain/security/reinforcement)
	allocated += officer
	var/datum/amas_brain/officer_brain = SSamas.brain_of(officer)
	officer_brain.paused = TRUE
	TEST_ASSERT(istype(officer.head, /obj/item/clothing/head/helmet/swat), "The reinforcement officer had no SWAT helmet.")
	TEST_ASSERT(istype(officer.wear_suit, /obj/item/clothing/suit/armor/swat), "The reinforcement officer had no SWAT armor.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/gun/energy) in officer.get_all_contents(), "The reinforcement officer lost its gun to the armor swap.")
	amas_test_reset_wanted()

/// A downed changeling security has seen gets dragged to the crematorium and burned. A broken gibber is passed over.
/datum/unit_test/amas_changeling_disposal

/datum/unit_test/amas_changeling_disposal/Run()
	amas_test_reset_wanted()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/carbon/human/ling = amas_test_person(locate(start.x + 1, start.y, start.z), "Ling Test")
	allocated += ling
	ling.death()
	officer.known_changelings[WEAKREF(ling)] = TRUE
	TEST_ASSERT(SSamas.is_known_changeling(ling), "Security's word that someone is a changeling did not count.")

	// A broken gibber right next to the body is no use
	var/obj/machinery/gibber/gibber = allocate(/obj/machinery/gibber, locate(start.x + 2, start.y, start.z))
	gibber.set_machine_stat(gibber.machine_stat | BROKEN)
	var/datum/amas_task/dispose_changeling/disposal = new(officer)
	officer.current_task = disposal
	// The test floor is off the station level, where picking a target looks, so check the parts that matter
	TEST_ASSERT(ling in disposal.get_candidates(), "Security did not count a downed changeling it had seen.")
	TEST_ASSERT(disposal.needs_job(ling), "Security did not want to dispose of a downed changeling.")
	disposal.ling = ling
	disposal.target = ling
	TEST_ASSERT(!disposal.can_use(gibber, officer.body), "A broken gibber counted as usable.")

	// A crematorium with its igniter a few steps away
	var/obj/structure/bodycontainer/crematorium/oven = allocate(/obj/structure/bodycontainer/crematorium, locate(start.x + 3, start.y + 2, start.z))
	oven.id = "amas_disposal_test"
	oven.setDir(SOUTH)
	var/obj/machinery/button/crematorium/igniter = allocate(/obj/machinery/button/crematorium, locate(start.x + 4, start.y + 2, start.z))
	// Built in the round, a button starts open and empty. Close it up with its controller in, like one mapped in.
	igniter.id = oven.id
	igniter.device = new /obj/item/assembly/control/crematorium(igniter)
	igniter.setup_device()
	igniter.set_panel_open(FALSE)
	igniter.set_machine_stat(igniter.machine_stat & ~NOPOWER)

	disposal.do_job(officer.body)
	TEST_ASSERT_EQUAL(disposal.method, oven, "Security did not pick the working crematorium.")
	TEST_ASSERT_EQUAL(officer.body.pulling, ling, "Security did not drag the changeling.")
	disposal.do_job(officer.body)
	TEST_ASSERT(oven.connected.loc != oven, "Security did not open the crematorium.")
	disposal.do_job(officer.body)
	TEST_ASSERT_EQUAL(get_turf(ling), get_turf(oven.connected), "Security did not lay the changeling on the tray.")
	// The tray slides back in once it has finished sliding out
	sleep(0.6 SECONDS)
	disposal.do_job(officer.body)
	TEST_ASSERT_EQUAL(ling.loc, oven, "The changeling did not end up in the crematorium.")
	TEST_ASSERT_EQUAL(disposal.target, igniter, "Security did not head for the igniter.")
	disposal.do_job(officer.body)
	TEST_ASSERT(QDELETED(ling), "The changeling was not cremated.")
	officer.current_task = null
	qdel(disposal)

/// The macro recorder writes down what the game told the person, how progress bars ended and the game version,
/// counts a repeated message instead of writing it again, and cuts long UI text like inventory icons
/datum/unit_test/amas_macro_recorder_extras

/datum/unit_test/amas_macro_recorder_extras/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/recorder = allocate(/mob/living/carbon/human/consistent, start)
	var/obj/structure/closet/box = allocate(/obj/structure/closet, locate(start.x + 1, start.y, start.z))
	var/datum/amas_macro/macro = new(null, "Test: extras", recorder)
	TEST_ASSERT_EQUAL(GLOB.amas.macros.Find(macro) > 0, TRUE, "A running recording was not listed.")
	macro.note_message("You can't reach that.", MESSAGE_TYPE_WARNING)
	macro.note_message("You can't reach that.", MESSAGE_TYPE_WARNING)
	macro.note_message("You can't reach that.", MESSAGE_TYPE_WARNING)
	macro.note_message("It's a closet.", MESSAGE_TYPE_INFO)
	var/list/flat = macro.flatten(list("icon" = "data:image/png;base64,[jointext(new /list(400), "A")]", "name" = "Shoes"))
	TEST_ASSERT(length(flat["icon"]) < 220, "A long UI value was kept whole.")
	TEST_ASSERT_EQUAL(flat["name"], "Shoes", "A short UI value was changed.")
	TEST_ASSERT(do_after(recorder, 0.5 SECONDS, box), "The test progress bar did not finish.")
	macro.stop(offer_download = FALSE)
	TEST_ASSERT(!(macro in GLOB.amas.macros), "A stopped recording was still listed.")

	var/list/kinds = list()
	var/list/by_kind = list()
	for(var/line in macro.events)
		var/list/event = json_decode(line)
		kinds += event["ev"]
		by_kind[event["ev"]] = event
	TEST_ASSERT_EQUAL(jointext(kinds, ","), "start,msg,msg_repeat,msg,timed,stop", "The events came out in the wrong order.")
	TEST_ASSERT_NOTNULL(by_kind["start"]["version"], "The recording has no game version.")
	TEST_ASSERT_EQUAL(by_kind["msg_repeat"]["times"], 2, "The repeated message was miscounted.")
	TEST_ASSERT_EQUAL(by_kind["timed"]["outcome"], "completed", "The progress bar's outcome is wrong.")
	TEST_ASSERT_EQUAL(by_kind["timed"]["target"]["type"], "[/obj/structure/closet]", "The progress bar's target is wrong.")

/// Outside help gears up before it sets off, so a lock-on does not put a squad on the suspect the same moment
/datum/unit_test/amas_response_muster

/datum/unit_test/amas_response_muster/Run()
	amas_test_reset_wanted()
	SSamas.instant_response = FALSE
	var/mob/living/carbon/human/suspect = amas_test_person(run_loc_floor_bottom_left, "Muster Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.set_stars(6, "unit test")
	TEST_ASSERT(entry.locked_on, "Six stars did not lock the team on.")
	TEST_ASSERT(entry.muster_until > world.time, "The Justice Enforcer Team set off without mustering.")
	TEST_ASSERT(entry.next_team_at >= entry.muster_until + 2 MINUTES, "The next rung could come before the mustering team arrived.")
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/datum/amas_brain/security/enforcer/enforcer = brain
		TEST_ASSERT(!istype(enforcer) || enforcer.get_target_entry() != entry, "An enforcer was already sent while the team was mustering.")
	// Cleared while mustering: nobody comes
	amas_test_reset_wanted()
	SSamas.muster_done(entry, CALLBACK(src, PROC_REF(fail_sent)))
	SSamas.pending_alert_level = null
	SSsecurity_level.set_level(SEC_LEVEL_GREEN)

/datum/unit_test/amas_response_muster/proc/fail_sent()
	TEST_FAIL("A team set off for someone whose stars were cleared while it mustered.")

/// The reviver implant keeps its owner down until they are back to half health and nothing is killing them, and a bigger save costs a longer recharge
/datum/unit_test/amas_reviver_rework

/datum/unit_test/amas_reviver_rework/Run()
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/item/organ/cyberimp/chest/reviver/implant = new
	implant.Insert(person, special = TRUE)
	person.adjust_brute_loss(130)
	person.adjust_fire_stacks(5)
	person.ignite_mob()
	var/datum/wound/slash/flesh/severe/cut = new
	cut.apply_wound(person.get_bodypart(BODY_ZONE_CHEST))
	person.set_blood_volume(300)
	TEST_ASSERT(person.stat >= SOFT_CRIT, "The test person is not in crit.")

	implant.try_heal()
	TEST_ASSERT(implant.reviving, "The reviver did not kick in for someone in crit.")
	var/passes = 0
	while(implant.reviving && passes < 200)
		passes++
		implant.next_patch = 0
		implant.try_heal()
		if(implant.reviving && person.health > HEALTH_THRESHOLD_CRIT)
			TEST_ASSERT(HAS_TRAIT(person, TRAIT_KNOCKEDOUT), "The reviver let its owner wake up out of crit before it was done.")
	TEST_ASSERT(!implant.reviving, "The reviver never finished.")
	TEST_ASSERT(person.health >= person.maxHealth * 0.5, "The reviver stopped at [person.health] health, short of half.")
	TEST_ASSERT(!length(implant.lethal_problems()), "The reviver left something lethal: [jointext(implant.lethal_problems(), ", ")].")
	TEST_ASSERT(!(cut in person.all_wounds), "The reviver left the wound open.")
	TEST_ASSERT(person.get_blood_volume() >= BLOOD_VOLUME_SAFE, "The reviver did not top up blood.")
	var/recharge = implant.reviver_cooldown - world.time
	TEST_ASSERT(recharge > 2 MINUTES, "A big save recharged in only [DisplayTimeText(recharge)].")
	TEST_ASSERT(recharge <= 15 MINUTES, "The recharge ran past its cap at [DisplayTimeText(recharge)].")

	// A small save costs the floor
	person.fully_heal()
	implant.reviver_cooldown = 0
	person.adjust_oxy_loss(110)
	implant.try_heal()
	while(implant.reviving && passes < 400)
		passes++
		implant.next_patch = 0
		implant.try_heal()
	TEST_ASSERT(!implant.reviving, "The small save never finished.")
	TEST_ASSERT_EQUAL(implant.reviver_cooldown - world.time, 2 MINUTES, "A small save did not cost the two minute floor.")

	// It brings someone back from death once a save, not each time they die during it
	person.fully_heal()
	implant.reviver_cooldown = 0
	person.adjust_brute_loss(80)
	person.death()
	implant.try_heal()
	TEST_ASSERT(implant.reviving, "The reviver did not start on a dead owner.")
	implant.defib_cooldown = 0
	implant.next_patch = 0
	implant.try_heal()
	TEST_ASSERT_NOTEQUAL(person.stat, DEAD, "The reviver did not bring its owner back the first time.")
	TEST_ASSERT(implant.reviving, "The save ended before the owner was patched up.")
	person.death()
	implant.defib_cooldown = 0
	implant.next_patch = 0
	implant.try_heal()
	TEST_ASSERT_EQUAL(person.stat, DEAD, "The reviver brought its owner back a second time in one save.")
	TEST_ASSERT(!implant.reviving, "The save went on after its owner died a second time.")
	TEST_ASSERT_EQUAL(implant.reviver_cooldown - world.time, 15 MINUTES, "A save that ended in a second death did not cost the full recharge.")

/// A unit leaves a job another unit has taken, even when that job has walked on to other targets, and calls its own big jobs out on the radio once
/datum/unit_test/amas_job_claims

/datum/unit_test/amas_job_claims/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/engineering/automaton/first = amas_test_responder(start, /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	var/datum/amas_brain/engineering/automaton/second = amas_test_responder(locate(start.x + 2, start.y, start.z), /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += list(first.body, second.body)

	// The engine startup is about one crystal, though each step walks to a pump or an emitter
	var/obj/item/crystal_stand_in = allocate(/obj/item/toy/plush/carpplushie, start)
	var/obj/item/step_stand_in = allocate(/obj/item/wrench, start)
	var/datum/amas_task/start_engine/setup = new(first)
	setup.crystal = crystal_stand_in
	setup.target = step_stand_in
	first.current_task = setup
	var/list/claimed = SSamas.claimed_targets(/datum/amas_task/start_engine, second)
	TEST_ASSERT(claimed[crystal_stand_in], "A second engineer would start the same engine while the first was on a pump.")
	TEST_ASSERT(!claimed[step_stand_in], "The claim followed the step instead of the crystal.")
	TEST_ASSERT(!length(SSamas.claimed_targets(/datum/amas_task/start_engine, first)), "A unit counted its own job as taken.")

	// Solar wiring is about one console's array
	var/obj/machinery/power/solar_control/console = allocate(/obj/machinery/power/solar_control, locate(start.x + 1, start.y + 1, start.z))
	var/datum/amas_task/wire_solars/wiring = new(first)
	wiring.console_ref = WEAKREF(console)
	wiring.target = step_stand_in
	var/datum/amas_task/wire_solars/second_try = new(second)
	TEST_ASSERT(!second_try.console_claimed(console), "A console counted as taken with nobody wiring it.")
	first.end_task()
	first.current_task = wiring
	TEST_ASSERT(second_try.console_claimed(console), "A second engineer would wire the same array.")

	// The callout goes out once, not every time the job is picked back up
	first.took_task(wiring)
	TEST_ASSERT_EQUAL(length(first.called_out), 1, "Taking the solar job was not called out.")
	var/first_until = first.called_out[first.called_out[1]]
	first.took_task(wiring)
	TEST_ASSERT_EQUAL(first.called_out[first.called_out[1]], first_until, "The same job was called out twice in a row.")

	// A job taken from across the station is called out on arrival, not from where the unit happened to be
	var/turf/far_spot = locate(clamp(start.x + AMAS_CALLOUT_RANGE + 6, 1, world.maxx), start.y, start.z)
	var/obj/machinery/power/solar_control/far_console = allocate(/obj/machinery/power/solar_control, far_spot)
	first.called_out.Cut()
	wiring.console_ref = WEAKREF(far_console)
	first.took_task(wiring)
	TEST_ASSERT(!length(first.called_out), "A far job was called out before the unit got there.")
	first.body.forceMove(get_step(far_spot, WEST))
	first.check_pending_callout()
	TEST_ASSERT_EQUAL(length(first.called_out), 1, "A far job was not called out on arrival.")
	qdel(second_try)
	first.end_task()

/// Every AMAS admin verb can be reached from the control panel's Tools tab, so a new verb cannot be left out
/datum/unit_test/amas_panel_has_every_verb

/datum/unit_test/amas_panel_has_every_verb/Run()
	var/datum/amas_panel/panel = new
	var/list/on_panel = panel.panel_verbs()
	for(var/datum/admin_verb/verb_type as anything in subtypesof(/datum/admin_verb))
		var/verb_name = initial(verb_type.name)
		if(!findtext(verb_name, "AMAS") || verb_type == /datum/admin_verb/amas_control_panel)
			continue
		TEST_ASSERT(verb_type in on_panel, "[verb_name] is not on the AMAS control panel's Tools tab.")
	var/list/shown = list()
	for(var/list/group as anything in panel.tool_data(allocate(/mob/living/carbon/human/consistent)))
		for(var/list/tool as anything in group["tools"])
			shown += text2path(tool["verb"])
	for(var/verb_type in on_panel)
		TEST_ASSERT(verb_type in shown, "[verb_type] may be run from the panel but has no button.")
	qdel(panel)

/// AMAS follows an emitter beam off reflectors the way a laser really turns, so it can use every emitter that reaches the crystal
/datum/unit_test/amas_beam_tracing

/datum/unit_test/amas_beam_tracing/Run()
	var/turf/corner = run_loc_floor_bottom_left
	var/turf/bend = locate(corner.x + 2, corner.y, corner.z)
	var/turf/goal = locate(corner.x + 2, corner.y + 2, corner.z)
	var/obj/machinery/power/emitter/emitter = allocate(/obj/machinery/power/emitter, corner)
	emitter.setDir(EAST)
	// Anything standing on the goal tile does for the crystal: the trace only looks where the beam ends up
	var/obj/structure/table/target = allocate(/obj/structure/table, goal)
	TEST_ASSERT(!amas_beam_reaches(emitter, target), "A straight beam east counted as reaching a tile to the north.")

	var/obj/structure/reflector/frame = allocate(/obj/structure/reflector, bend)
	frame.set_angle(135)
	TEST_ASSERT(!amas_beam_reaches(emitter, target), "A bare reflector frame counted as turning the beam.")
	qdel(frame)

	var/obj/structure/reflector/double/double = allocate(/obj/structure/reflector/double, bend)
	double.set_angle(135)
	TEST_ASSERT(amas_beam_reaches(emitter, target), "A double reflector at 135 degrees did not turn an east beam north.")
	qdel(double)

	var/obj/structure/reflector/single/single = allocate(/obj/structure/reflector/single, bend)
	single.finished = TRUE
	single.set_angle(315)
	TEST_ASSERT(amas_beam_reaches(emitter, target), "A single reflector facing the beam did not turn it north.")
	single.set_angle(135)
	TEST_ASSERT(!amas_beam_reaches(emitter, target), "A beam hitting the back of a single reflector counted as reflected.")
	qdel(single)

	var/obj/structure/reflector/box/box = allocate(/obj/structure/reflector/box, bend)
	box.finished = TRUE
	box.set_angle(0)
	TEST_ASSERT(amas_beam_reaches(emitter, target), "A reflector box set north did not send the beam north.")
	box.set_angle(180)
	TEST_ASSERT(!amas_beam_reaches(emitter, target), "A reflector box set south counted as sending the beam north.")

/// After an explosion, engineers put the hull back the way the blueprints have it, floor and walls first, paid for out of the ore silo
/datum/unit_test/amas_hull_repair
	priority = TEST_LONGER

/datum/unit_test/amas_hull_repair/Run()
	SSamas.note_blueprints()
	if(!length(SSamas.blueprint_walls))
		TEST_NOTICE(src, "This map has no station walls to repair.")
		return
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(silo))
		TEST_NOTICE(src, "This map has no ore silo to pay for hull repairs.")
		return
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 50, SSmaterials.get_material(/datum/material/iron))
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 50, SSmaterials.get_material(/datum/material/glass))

	// A plain station wall with clear station floor next to it
	var/turf/closed/wall/wall_spot
	var/turf/open/floor/floor_spot
	for(var/turf/closed/wall/candidate as anything in SSamas.blueprint_walls)
		if(SSamas.blueprint_walls[candidate] != /turf/closed/wall || candidate.type != /turf/closed/wall || !istype(candidate.loc, /area/station/hallway))
			continue
		for(var/turf/open/floor/next in get_adjacent_open_turfs(candidate))
			if(istype(next.loc, /area/station/hallway) && !next.is_blocked_turf())
				floor_spot = next
				break
		if(floor_spot)
			wall_spot = candidate
			break
	if(isnull(wall_spot))
		TEST_NOTICE(src, "No plain hallway wall with clear floor beside it on this map.")
		return
	var/floor_type = floor_spot.type
	var/turf/wall_place = wall_spot

	// The blast: the floor goes out to space and the wall is left as bare plating
	floor_spot.ChangeTurf(/turf/open/space)
	wall_spot.ChangeTurf(/turf/open/floor/plating)
	var/turf/floor_place = floor_spot
	TEST_ASSERT_EQUAL(amas_hull_fault(floor_place), AMAS_HULL_FLOOR, "A station floor blown out to space did not count as a hole in the hull.")
	TEST_ASSERT_EQUAL(amas_hull_fault(wall_place), AMAS_HULL_WALL, "A station wall blown down to plating did not count as a missing wall.")
	SSamas.note_blast_zone(floor_place, 0, 1, 2)

	// An engineer standing nearby
	var/turf/open/floor/start_spot
	for(var/turf/open/floor/spot in RANGE_TURFS(3, floor_place))
		if(spot != wall_place && !spot.is_blocked_turf() && istype(spot.loc, /area/station))
			start_spot = spot
			break
	TEST_ASSERT_NOTNULL(start_spot, "No floor to stand an engineer on near the blast.")
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(start_spot, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, start_spot, null, engineer_job)
	brain.paused = TRUE

	var/iron_before = silo.materials.get_material_amount(SSmaterials.get_material(/datum/material/iron))
	var/datum/amas_task/seal_hull/repair = new(brain)
	var/list/order = list()
	for(var/i in 1 to 6)
		repair.target = null
		if(!repair.pick_target())
			break
		order += repair.fault
		engineer.forceMove(start_spot)
		repair.start_job(engineer)
		repair.do_job(engineer)
	qdel(repair)

	TEST_ASSERT(!isspaceturf(floor_place), "The engineer left the hole in the floor open to space.")
	TEST_ASSERT(iswallturf(wall_place), "The engineer did not put the wall back.")
	TEST_ASSERT(order[1] == AMAS_HULL_FLOOR || order[1] == AMAS_HULL_WALL, "The engineer did not start on the floor and walls, which come first.")
	TEST_ASSERT(silo.materials.get_material_amount(SSmaterials.get_material(/datum/material/iron)) < iron_before, "The repairs took nothing from the ore silo.")
	TEST_ASSERT(!length(SSamas.hull_faults()), "Hull damage was left in the blast zone.")

	// Leave the station as we found it
	wall_place.ChangeTurf(/turf/closed/wall)
	floor_place.ChangeTurf(floor_type)
	SSamas.blast_zones.Cut()

/// A second engineer on a breach does not stand by while a colleague plates the last hole: it puts the windows back (Aeri)
/datum/unit_test/amas_hull_second_engineer
	priority = TEST_LONGER

/datum/unit_test/amas_hull_second_engineer/Run()
	SSamas.note_blueprints()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(silo))
		TEST_NOTICE(src, "This map has no ore silo to pay for hull repairs.")
		return
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 50, SSmaterials.get_material(/datum/material/iron))
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 50, SSmaterials.get_material(/datum/material/glass))
	// A station window with plain station floor near it
	var/turf/open/window_spot
	var/turf/open/floor/floor_spot
	var/turf/open/floor/by_breach
	for(var/turf/open/candidate as anything in SSamas.blueprint_windows)
		if(!istype(candidate.loc, /area/station) || !(locate(/obj/structure/window) in candidate))
			continue
		by_breach = null
		for(var/turf/open/floor/near in get_adjacent_open_turfs(candidate))
			if(istype(near.loc, /area/station) && !near.is_blocked_turf())
				by_breach = near
				break
		if(isnull(by_breach))
			continue
		floor_spot = null
		for(var/turf/open/floor/near in RANGE_TURFS(3, candidate))
			if(near != candidate && near != by_breach && SSamas.blueprint_floors[near] && near.loc == by_breach.loc && !near.is_blocked_turf())
				floor_spot = near
				break
		if(floor_spot)
			window_spot = candidate
			break
	if(isnull(window_spot))
		TEST_NOTICE(src, "No station window with clear floor near it on this map.")
		return
	var/floor_type = floor_spot.type
	var/window_type = SSamas.blueprint_windows[window_spot]
	for(var/obj/structure/window/pane in window_spot)
		qdel(pane)
	floor_spot.ChangeTurf(/turf/open/space)
	var/turf/hole = floor_spot
	SSamas.note_blast_zone(hole, 0, 1, 2)
	TEST_ASSERT_EQUAL(amas_hull_fault(window_spot), AMAS_HULL_WINDOW, "A station window knocked out did not count as hull work.")

	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/turf/stand = run_loc_floor_bottom_left
	var/mob/living/carbon/human/first_body = create_amas_automaton(stand, engineer_job)
	var/mob/living/carbon/human/second_body = create_amas_automaton(stand, engineer_job)
	allocated += first_body
	allocated += second_body
	var/datum/amas_brain/engineering/automaton/first = new(first_body, stand, null, engineer_job)
	var/datum/amas_brain/engineering/automaton/second = new(second_body, stand, null, engineer_job)
	first.paused = TRUE
	second.paused = TRUE
	// Stand them by the breach so it is reachable, off the tiles they will build on
	first_body.forceMove(by_breach)
	second_body.forceMove(by_breach)
	var/datum/amas_task/seal_hull/first_job = new(first)
	TEST_ASSERT(first_job.pick_target(), "The first engineer found no hull work.")
	TEST_ASSERT_EQUAL(first_job.target, hole, "The first engineer did not start on the hole in the floor.")
	first.current_task = first_job
	var/datum/amas_task/seal_hull/second_job = new(second)
	TEST_ASSERT(second_job.pick_target(), "The second engineer found nothing to do while the first plated the only hole.")
	TEST_ASSERT_EQUAL(second_job.target, window_spot, "The second engineer did not go for the missing window.")
	TEST_ASSERT_EQUAL(second_job.fault, AMAS_HULL_WINDOW, "The second engineer did not know the job was a window.")

	first.current_task = null
	qdel(first_job)
	qdel(second_job)
	first_body.forceMove(stand)
	second_body.forceMove(stand)
	hole.ChangeTurf(floor_type)
	if(!(locate(/obj/structure/window) in window_spot))
		new window_type(window_spot)
	SSamas.blast_zones.Cut()

/// An engineer who splices a chewed cable bins the dead mouse lying by it
/datum/unit_test/amas_cable_pests

/datum/unit_test/amas_cable_pests/Run()
	var/mob/living/carbon/human/worker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/turf/next = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/item/food/deadmouse/remains = new(next)
	var/obj/item/food/deadmouse/far_away = allocate(/obj/item/food/deadmouse, locate(next.x + 3, next.y, next.z))
	TEST_ASSERT_EQUAL(amas_bin_dead_pests(worker, next), 1, "The dead mouse by the break was not binned.")
	TEST_ASSERT(QDELETED(remains), "The dead mouse by the break is still there.")
	TEST_ASSERT(!QDELETED(far_away), "A dead mouse well away from the break was binned too.")

/// Puts an alarm on the AMAS Canary for a room, the way the station alarm system would
/proc/amas_test_canary_alarm(alarm_type, area/room)
	SSamas.start_canary()
	var/list/of_type = SSamas.canary.alarms[alarm_type]
	if(!of_type)
		SSamas.canary.alarms[alarm_type] = of_type = list()
	of_type[room.name] = list(room, list(), list())

/// A room the Canary shows losing air gets looked over for a breach, with no explosion needed
/datum/unit_test/amas_canary_leak

/datum/unit_test/amas_canary_leak/Run()
	SSamas.note_blueprints()
	var/turf/open/floor/hole
	for(var/turf/open/floor/candidate as anything in SSamas.blueprint_floors)
		if(istype(candidate.loc, /area/station/hallway) && !candidate.is_blocked_turf())
			hole = candidate
			break
	if(isnull(hole))
		TEST_NOTICE(src, "This map has no station hallway to open a leak in.")
		return
	var/floor_type = hole.type
	var/area/room = hole.loc
	hole.ChangeTurf(/turf/open/space)
	var/turf/hole_place = hole
	SSamas.blast_zones.Cut()
	TEST_ASSERT(!SSamas.hull_faults()[hole_place], "A hole showed up as hull work before any alarm said so.")
	amas_test_canary_alarm(ALARM_ATMOS, room)
	TEST_ASSERT_EQUAL(SSamas.hull_faults()[hole_place], AMAS_HULL_FLOOR, "A hole to space in a room with an air alarm was not found.")
	SSamas.canary.alarms[ALARM_ATMOS] -= room.name
	hole_place.ChangeTurf(floor_type)

/// Once the hull holds air, engineers put the floor tiles back where the blueprints have them
/datum/unit_test/amas_hull_refit
	priority = TEST_LONGER

/datum/unit_test/amas_hull_refit/Run()
	SSamas.note_blueprints()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(silo))
		TEST_NOTICE(src, "This map has no ore silo to pay for floor tiles.")
		return
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 10, SSmaterials.get_material(/datum/material/iron))
	var/turf/open/floor/spot
	for(var/turf/open/floor/candidate as anything in SSamas.blueprint_floors)
		if(istype(candidate.loc, /area/station/hallway) && !candidate.is_blocked_turf() && amas_spot_holds_air(candidate))
			spot = candidate
			break
	TEST_ASSERT_NOTNULL(spot, "No hallway floor with air on the blueprints.")
	var/floor_type = spot.type
	spot.ChangeTurf(/turf/open/floor/plating, flags = CHANGETURF_INHERIT_AIR)
	var/turf/place = spot
	SSamas.note_blast_zone(place, 0, 1, 1)
	TEST_ASSERT(!SSamas.hull_faults()[place], "Bare plating counted as a breach to seal.")
	TEST_ASSERT_EQUAL(SSamas.hull_faults(refit = TRUE)[place], AMAS_HULL_TILE, "Bare plating where the blueprints have tiles was not marked for refit.")

	var/turf/open/floor/start_spot
	for(var/turf/open/floor/next in RANGE_TURFS(2, place))
		if(next != place && !next.is_blocked_turf() && istype(next.loc, /area/station))
			start_spot = next
			break
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(start_spot, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, start_spot, null, engineer_job)
	brain.paused = TRUE
	var/datum/amas_task/refit_hull/refit = new(brain)
	refit.target = place
	TEST_ASSERT(refit.needs_job(place), "The engineer would not put the tile back.")
	refit.do_job(engineer)
	qdel(refit)
	TEST_ASSERT_EQUAL(place.type, floor_type, "The floor tile did not go back the way the blueprints have it.")
	SSamas.blast_zones.Cut()

/// Severe damage gets an Orange alert, which the AMAS core drops again once things are calm, but never over a hand change
/datum/unit_test/amas_damage_alert
	var/obj/machinery/amas_ai_core/old_core
	var/list/rooms = list()

/datum/unit_test/amas_damage_alert/Run()
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.clear_pending_alert()
	SSamas.blast_zones.Cut()
	SSamas.big_blast_at = 0

	for(var/area/station/room in GLOB.areas)
		if(length(rooms) >= AMAS_DAMAGE_ALARM_AREAS)
			break
		if(room.z && is_station_level(room.z))
			rooms += room
	if(length(rooms) < AMAS_DAMAGE_ALARM_AREAS)
		TEST_NOTICE(src, "This map has fewer than [AMAS_DAMAGE_ALARM_AREAS] station rooms to raise alarms in.")
		return
	for(var/area/room as anything in rooms)
		amas_test_canary_alarm(ALARM_FIRE, room)
	SSamas.check_station_damage()
	TEST_ASSERT(SSamas.damage_alert_active, "Fire alarms in [AMAS_DAMAGE_ALARM_AREAS] rooms did not count as severe damage.")
	// No heads aboard to call it, so the core raises it
	if(SSamas.runs_the_station())
		TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_ORANGE, "Severe damage did not raise an Orange alert.")
	else
		SSamas.raise_alert(SEC_LEVEL_ORANGE, "test damage")

	// The alarms clear and the station stays calm
	for(var/area/room as anything in rooms)
		SSamas.canary.alarms[ALARM_FIRE] -= room.name
	SSamas.check_station_damage()
	TEST_ASSERT(SSamas.damage_alert_active, "The damage alert ended the moment the alarms cleared.")
	SSamas.damage_calm_since = world.time - AMAS_DAMAGE_CALM_TIME
	SSamas.check_station_damage()
	TEST_ASSERT(!SSamas.damage_alert_active, "The damage alert did not end after the station stayed calm.")
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_GREEN, "The Orange alert did not go back to green.")

	// Someone sets Orange by hand during the damage: the core leaves it alone
	for(var/area/room as anything in rooms)
		amas_test_canary_alarm(ALARM_FIRE, room)
	SSamas.check_station_damage()
	SSsecurity_level.set_level(SEC_LEVEL_BLUE, FALSE)
	SSsecurity_level.set_level(SEC_LEVEL_ORANGE, FALSE)
	for(var/area/room as anything in rooms)
		SSamas.canary.alarms[ALARM_FIRE] -= room.name
	SSamas.damage_calm_since = world.time - AMAS_DAMAGE_CALM_TIME
	SSamas.check_station_damage()
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_ORANGE, "The core lowered an Orange alert someone set by hand.")

/datum/unit_test/amas_damage_alert/Destroy()
	var/list/fire_alarms = SSamas.canary?.alarms[ALARM_FIRE]
	if(fire_alarms)
		for(var/area/room as anything in rooms)
			fire_alarms -= room.name
	rooms = null
	SSamas.damage_alert_active = FALSE
	SSamas.damage_calm_since = null
	SSamas.clear_pending_alert()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.ai_core = old_core
	old_core = null
	return ..()

/// Engineers work with what the station has researched: hands at first, then a printed RCD with the silo link, and a holofan
/datum/unit_test/amas_engineer_gear
	var/list/added = list()

/datum/unit_test/amas_engineer_gear/Run()
	var/datum/techweb/station_web = locate(/datum/techweb/science) in SSresearch.techwebs
	TEST_ASSERT_NOTNULL(station_web, "No station techweb.")
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(silo))
		TEST_NOTICE(src, "This map has no ore silo to pay for gear.")
		return
	for(var/design_type in list(/datum/design/rcd_loaded, /datum/design/rcd_upgrade/silo_link, /datum/design/holosignatmos))
		if(station_web.researched_designs[design_type])
			continue
		station_web.researched_designs[design_type] = TRUE
		added += design_type
	for(var/mat in list(/datum/material/iron, /datum/material/glass, /datum/material/silver, /datum/material/gold, /datum/material/titanium, /datum/material/bluespace))
		silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 50, SSmaterials.get_material(mat))

	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(run_loc_floor_bottom_left, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, run_loc_floor_bottom_left, null, engineer_job)
	brain.paused = TRUE
	var/iron_before = silo.materials.get_material_amount(/datum/material/iron)
	TEST_ASSERT_EQUAL(brain.gear_up_engineer(), AMAS_TOOLS_SILO_RCD, "The engineer did not gear up to a silo linked RCD.")
	var/obj/item/construction/rcd/rcd = locate() in engineer.get_all_contents()
	TEST_ASSERT_NOTNULL(rcd, "No RCD was printed.")
	TEST_ASSERT(rcd.construction_upgrades & RCD_UPGRADE_SILO_LINK, "The silo link was not fitted.")
	TEST_ASSERT(brain.has_holofan(), "No holofan was printed.")
	TEST_ASSERT(silo.materials.get_material_amount(/datum/material/iron) < iron_before, "The ore silo was not charged for the gear.")
	var/iron_after = silo.materials.get_material_amount(/datum/material/iron)
	brain.gear_up_engineer()
	TEST_ASSERT_EQUAL(silo.materials.get_material_amount(/datum/material/iron), iron_after, "The engineer printed gear it already had.")
	TEST_ASSERT(amas_hull_work_time(AMAS_HULL_WALL, AMAS_TOOLS_SILO_RCD) < amas_hull_work_time(AMAS_HULL_WALL, AMAS_TOOLS_HAND), "The RCD is no faster than hand tools.")

/datum/unit_test/amas_engineer_gear/Destroy()
	var/datum/techweb/station_web = locate(/datum/techweb/science) in SSresearch.techwebs
	for(var/design_type in added)
		station_web?.researched_designs -= design_type
	return ..()

/// Exercise the repair even on the minimal station, which has no material silo.
/datum/unit_test/amas_floor_restoration

/datum/unit_test/amas_floor_restoration/Run()
	var/turf/open/floor/spot = run_loc_floor_bottom_left
	var/old_type = spot.type
	var/old_blueprint = SSamas.blueprint_floors[spot]
	spot.ChangeTurf(/turf/open/floor/plating, flags = CHANGETURF_INHERIT_AIR)
	SSamas.blueprint_floors -= spot
	spot.broken = TRUE
	amas_restore_floor(spot)
	var/bare_ok = isplatingturf(spot) && !spot.broken
	SSamas.blueprint_floors[spot] = /turf/open/floor/iron
	spot.broken = TRUE
	amas_restore_floor(spot)
	var/restored = spot.type == /turf/open/floor/iron
	spot.burnt = TRUE
	amas_restore_floor(spot)
	var/burn_ok = !spot.burnt && !spot.broken && spot.type == /turf/open/floor/iron
	SSamas.blueprint_floors -= spot
	if(old_blueprint)
		SSamas.blueprint_floors[spot] = old_blueprint
	spot.ChangeTurf(old_type, flags = CHANGETURF_INHERIT_AIR)
	TEST_ASSERT(bare_ok, "An intentionally bare floor got an unwanted tile.")
	TEST_ASSERT(restored, "Repair left bare plating on a mapped floor.")
	TEST_ASSERT(burn_ok, "Repair failed to restore a burnt tile.")
