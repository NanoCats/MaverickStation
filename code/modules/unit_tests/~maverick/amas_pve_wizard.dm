/// The PVE wizard comes robed, with a full loadout bought from its own spellbook, its Grand Ritual, and off the AMAS rosters
/datum/unit_test/amas_pve_wizard_spawns

/datum/unit_test/amas_pve_wizard_spawns/Run()
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	TEST_ASSERT(istype(brain), "The wizard did not get its brain.")
	brain.paused = TRUE
	TEST_ASSERT_NULL(SSamas.brain_of(wizard), "The wizard is on the AMAS rosters, so AMAS would treat it as staff.")
	TEST_ASSERT(IS_WIZARD(wizard), "The PVE wizard is not a wizard.")
	TEST_ASSERT(brain.departed, "A wizard spawned on the station waits to leave a den it is not in.")
	TEST_ASSERT(brain.wears_garb(), "The wizard does not wear its hat and robe, so its robed spells would not work.")
	TEST_ASSERT_NOTNULL(brain.ritual(), "The wizard has no Grand Ritual.")
	TEST_ASSERT_NOTNULL(brain.known_spell(/datum/action/cooldown/spell/aoe/knock), "The wizard did not learn Knock, so it cannot open doors.")
	var/obj/item/spellbook/book = locate() in wizard.get_all_contents()
	TEST_ASSERT_NOTNULL(book, "The wizard has no spellbook.")
	var/saved = 0
	for(var/ritual_type in brain.pending_rituals)
		var/datum/spellbook_entry/ritual_entry = amas_spellbook_entry(book, ritual_type)
		saved += ritual_entry.cost
	TEST_ASSERT(book.uses <= saved + 1, "The wizard left [book.uses - saved] points unspent on [brain.loadout].")
	TEST_ASSERT(brain.spell_ready(/datum/action/cooldown/spell/aoe/knock), "Knock does not pass its own checks on a robed wizard.")

	// AMAS security knows it on sight
	var/datum/amas_threat/wizard/threat = new
	TEST_ASSERT_NOTNULL(threat.spot(wizard), "AMAS does not recognise the PVE wizard by its robes.")
	qdel(threat)

	// Without the robe, the robed spells stop and the wizard goes back for it
	var/obj/item/clothing/suit/wizrobe/robe = wizard.wear_suit
	wizard.dropItemToGround(robe)
	TEST_ASSERT(!brain.wears_garb(), "The wizard still counts as robed with its robe on the floor.")
	var/datum/amas_task/wizard_regear/regear = new(brain)
	TEST_ASSERT(regear.pick_target(), "The wizard does not go back for its robe.")
	TEST_ASSERT_EQUAL(regear.target, robe, "The wizard went for the wrong thing.")
	regear.do_job(wizard)
	TEST_ASSERT_EQUAL(wizard.wear_suit, robe, "The wizard did not put its robe back on.")
	qdel(regear)

/// Every entry in the AI wizard's pool is a real spellbook entry, and rolled loadouts vary and always fight
/datum/unit_test/amas_pve_wizard_loadouts

/datum/unit_test/amas_pve_wizard_loadouts/Run()
	var/list/pool = amas_pve_wizard_spell_pool()
	var/list/seen = list()
	for(var/i in 1 to 8)
		// Deleted wizards, here or in earlier tests, drop what they held as their hands go. Clear it so this wizard is not blamed for it.
		clear_dropped_gear()
		var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_bottom_left)
		var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
		brain.paused = TRUE
		var/obj/item/spellbook/book = locate() in wizard.get_all_contents()
		for(var/entry_type in pool)
			TEST_ASSERT_NOTNULL(amas_spellbook_entry(book, entry_type), "[entry_type] in the AI wizard's pool is not in the spellbook.")
		TEST_ASSERT_NOTNULL(brain.known_spell(/datum/action/cooldown/spell/aoe/knock), "A rolled loadout has no Knock: [brain.loadout].")
		var/has_attack = FALSE
		for(var/datum/action/cooldown/spell/known in wizard.actions)
			seen[known.type] = TRUE
		for(var/obj/item/thing in wizard.get_all_contents())
			if(isgun(thing) || brain.weapon_force(thing) >= AMAS_PVE_WIZARD_GOOD_WEAPON_FORCE)
				has_attack = TRUE
		for(var/entry_type in pool)
			var/list/info = pool[entry_type]
			var/datum/spellbook_entry/entry = amas_spellbook_entry(book, entry_type)
			if(info[1] == "attack" && entry.times)
				has_attack = TRUE
		TEST_ASSERT(has_attack, "A rolled loadout has no way to hurt anyone: [brain.loadout].")
		for(var/obj/item/thing in get_turf(wizard))
			TEST_ASSERT(!istype(thing, /obj/item/gun/magic) && !istype(thing, /obj/item/mjollnir), "The wizard left [thing] on the floor after buying it.")
		qdel(wizard)
	clear_dropped_gear()
	// Eight wizards with at most five spells each from dozens: they should not all have learned the same few
	TEST_ASSERT(length(seen) >= 8, "Eight rolled loadouts only ever learned [length(seen)] spells.")

/datum/unit_test/amas_pve_wizard_loadouts/proc/clear_dropped_gear()
	for(var/obj/item/dropped in run_loc_floor_bottom_left)
		qdel(dropped)

/// Bystanders are left alone. Officers, attackers and anyone at the rune are in the way.
/datum/unit_test/amas_pve_wizard_foes

/datum/unit_test/amas_pve_wizard_foes/Run()
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/mob/living/carbon/human/consistent/bystander = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	TEST_ASSERT(brain.prey_range >= AMAS_PVE_WIZARD_PREY_RANGE_MIN && brain.prey_range <= AMAS_PVE_WIZARD_PREY_RANGE_MAX, "The wizard's prey range is outside its roll: [brain.prey_range].")
	brain.prey_range = get_dist(wizard, bystander) - 1
	TEST_ASSERT(!brain.is_foe(bystander), "The wizard counts a bystander out of its reach as a foe.")

	var/obj/effect/grand_rune/rune = allocate(/obj/effect/grand_rune, get_turf(bystander))
	var/datum/action/cooldown/grand_ritual/ritual = brain.ritual()
	ritual.rune = WEAKREF(rune)
	TEST_ASSERT_EQUAL(brain.current_rune(), rune, "The wizard does not know its own rune.")
	TEST_ASSERT(brain.is_foe(bystander), "The wizard ignores someone standing at its rune.")
	ritual.rune = null
	TEST_ASSERT(!brain.is_foe(bystander), "The wizard still minds a rune that is not its own.")

	var/datum/amas_task/wizard_invoke_rune/invoke = new(brain)
	ritual.rune = WEAKREF(rune)
	TEST_ASSERT(invoke.pick_target(), "The wizard does not go to invoke its rune.")
	ritual.rune = null
	qdel(invoke)

	brain.mark_foe(bystander)
	TEST_ASSERT(brain.is_foe(bystander), "The wizard forgets someone who attacked it.")
	TEST_ASSERT(brain.attacked_us(bystander), "The wizard does not remember being attacked.")

	// A chaos agent: anyone close enough is fair game, but whoever attacked it goes first even when farther off
	var/mob/living/carbon/human/consistent/passerby = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, NORTH))
	brain.prey_range = AMAS_PVE_WIZARD_PREY_RANGE_MAX
	TEST_ASSERT(brain.is_foe(passerby), "The wizard leaves alone someone right next to it.")
	TEST_ASSERT_EQUAL(brain.pick_foe(), bystander, "The wizard went for a passerby before the one attacking it.")

/// A rune cannot go right next to another one, and a spot two tiles from space would vent the room
/datum/unit_test/amas_pve_wizard_rune_spots

/datum/unit_test/amas_pve_wizard_rune_spots/Run()
	var/turf/spot = run_loc_floor_bottom_left
	var/turf/neighbour = get_step(spot, NORTH)
	allocate(/obj/effect/grand_rune, spot)
	TEST_ASSERT(!amas_rune_spot_ok(neighbour), "A rune spot right next to another rune counts as good.")

/// The seventh rune's finale is picked in code, and never Armageddon
/datum/unit_test/amas_pve_wizard_finale

/datum/unit_test/amas_pve_wizard_finale/Run()
	for(var/i in 1 to 10)
		var/obj/effect/grand_rune/finale/rune = allocate(/obj/effect/grand_rune/finale, run_loc_floor_bottom_left)
		var/datum/grand_finale/picked = amas_pve_pick_finale(rune)
		TEST_ASSERT(rune.chosen_effect, "Picking a finale did not settle the rune's choice.")
		TEST_ASSERT(!istype(picked, /datum/grand_finale/armageddon), "The wizard picked Armageddon.")
		TEST_ASSERT_EQUAL(rune.finale_effect, picked, "The picked finale is not the rune's.")
		qdel(rune)

/// The scroll of teleportation takes an AI wizard to the area it names, and uses up a charge doing it
/datum/unit_test/amas_pve_wizard_scroll

/datum/unit_test/amas_pve_wizard_scroll/Run()
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/area_name
	for(var/name in GLOB.teleportlocs)
		var/area/place = GLOB.teleportlocs[name]
		if(place != get_area(wizard) && is_station_level(place.z) && length(get_area_turfs(place.type, place.z)))
			area_name = name
			break
	if(isnull(area_name))
		return // No other station area on this map to go to
	var/obj/item/teleportation_scroll/scroll = locate() in wizard.get_all_contents()
	TEST_ASSERT_NOTNULL(scroll, "The wizard has no scroll of teleportation.")
	var/uses_before = scroll.uses
	TEST_ASSERT(brain.read_scroll(area_name), "Reading the scroll did not move the wizard.")
	TEST_ASSERT_EQUAL(get_area(wizard), GLOB.teleportlocs[area_name], "The scroll took the wizard somewhere other than [area_name].")
	TEST_ASSERT_EQUAL(scroll.uses, uses_before - 1, "Reading the scroll did not use a charge.")

/// The station's anomaly alert at a grand rune sends a free AMAS officer to look
/datum/unit_test/amas_security_answers_anomaly

/datum/unit_test/amas_security_answers_anomaly/Run()
	var/obj/effect/grand_rune/rune = allocate(/obj/effect/grand_rune, run_loc_floor_top_right, GRAND_RITUAL_RUNES_WARNING_POTENCY)
	TEST_ASSERT(rune in SSamas.open_anomaly_alerts(), "The anomaly alert at a fourth rune did not reach AMAS.")

	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = SSamas.hire_automaton(officer_job, run_loc_floor_bottom_left)
	TEST_ASSERT_NOTNULL(officer, "No officer automaton was hired.")
	var/datum/amas_brain/security/brain = SSamas.brain_of(officer)
	brain.paused = TRUE
	brain.end_task()
	brain.next_anomaly_check = 0
	brain.check_urgent()
	TEST_ASSERT(istype(brain.current_task, /datum/amas_task/investigate_anomaly), "The officer did not answer the anomaly alert (task: [brain.current_task?.type]).")
	TEST_ASSERT_EQUAL(brain.current_task.target, rune, "The officer went to the wrong place.")
	TEST_ASSERT_EQUAL(SSamas.anomaly_responders(rune), 1, "The officer is not counted as answering.")
	qdel(officer)
	qdel(rune)
	TEST_ASSERT(!length(SSamas.open_anomaly_alerts()), "The alert outlived its rune.")

/// The AI wizard only blinks or teleports onto safe ground, and gets back aboard when it ends up in space anyway
/datum/unit_test/amas_pve_wizard_safe_landing

/datum/unit_test/amas_pve_wizard_safe_landing/Run()
	var/turf/open/floor = run_loc_floor_bottom_left
	var/turf/void = locate(floor.x + 1, floor.y + 1, floor.z)
	var/old_type = void.type
	// A test room without gravity or air (some test maps) has no safe ground to check against
	if(!floor.has_gravity() || !amas_spot_holds_air(floor))
		return
	TEST_ASSERT(amas_safe_landing_spot(floor), "A plain floor with air does not count as a safe landing.")
	void.ChangeTurf(/turf/open/space)
	TEST_ASSERT(!amas_safe_landing_spot(void), "Space counts as a safe landing.")

	var/datum/action/cooldown/spell/teleport/radius_turf/blink/spell = new
	var/list/picks = list(floor, void)
	TEST_ASSERT_EQUAL(length(spell.amas_landings(picks)), 2, "A player's Blink lost its landings in space.")
	spell.amas_safe_landing = TRUE
	var/list/safe = spell.amas_landings(picks)
	TEST_ASSERT(length(safe) == 1 && (floor in safe), "An AI Blink can still land in space.")
	TEST_ASSERT_EQUAL(length(spell.amas_landings(list(void))), 1, "An AI Blink with no safe spot has nowhere to go and would error.")
	qdel(spell)

	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, void)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	if(!brain.known_spell(/datum/action/cooldown/spell/teleport/radius_turf/blink))
		var/datum/action/cooldown/spell/teleport/radius_turf/blink/blink = new(wizard.mind || wizard)
		blink.Grant(wizard)
	TEST_ASSERT(brain.stranded(), "The wizard does not notice it is out in space.")
	brain.get_back_aboard()
	TEST_ASSERT(!brain.stranded(), "The wizard stayed out in space.")
	TEST_ASSERT(amas_safe_landing_spot(get_turf(wizard)), "The wizard got back onto ground that is not safe: [get_turf(wizard)].")

	// Blinking away from a foe waits between casts, so it is not the wizard's way of getting around
	brain.next_blink_at = world.time + 10 SECONDS
	TEST_ASSERT(!brain.blink_away(), "The wizard blinked again before its gap was up.")
	void.ChangeTurf(old_type)

/// The AI wizard talks like a wizard, never like the crew, and does not go to Robotics for repairs
/datum/unit_test/amas_pve_wizard_talks

/datum/unit_test/amas_pve_wizard_talks/Run()
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	TEST_ASSERT_EQUAL(brain.amas_line("repairs"), "", "The wizard has a crew line about Robotics.")
	TEST_ASSERT_EQUAL(brain.amas_line("retreat"), "", "The wizard has a crew line about repairs.")
	TEST_ASSERT(brain.amas_line("excuse_me") in GLOB.amas_pve_wizard_lines["excuse_me"], "The wizard asks to get past like the crew.")
	for(var/key in list("announce", "announce_centcom", "arrival", "cast", "cast_fireball", "cast_lightning", "taunt", "officer", "hurt", "last_words", "flee", "rune", "ritual", "lost"))
		TEST_ASSERT(length(GLOB.amas_pve_wizard_lines[key]), "The wizard has no [key] lines.")
		TEST_ASSERT(brain.amas_line(key) in GLOB.amas_pve_wizard_lines[key], "The wizard does not use its own [key] lines.")
	TEST_ASSERT(brain.bark("taunt", force = TRUE), "The wizard could not taunt anyone.")
	TEST_ASSERT(brain.announced, "A wizard put down on the station was not announced by the Federation.")

	wizard.apply_damage(wizard.maxHealth * 0.8, BRUTE)
	brain.next_repair_check = 0
	brain.check_urgent()
	TEST_ASSERT(!istype(brain.current_task, /datum/amas_task/seek_repair), "The badly hurt wizard went to Robotics for repairs.")

/// AI antagonists, the wizard with its mind included, are listed in the observe menu
/datum/unit_test/amas_pve_wizard_orbit

/datum/unit_test/amas_pve_wizard_orbit/Run()
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/list/data = GLOB.orbit_menu.ui_static_data(null)
	var/list/found
	for(var/list/entry as anything in data["antagonists"])
		if(entry["ref"] == REF(wizard))
			found = entry
	TEST_ASSERT_NOTNULL(found, "The AI wizard is not in the observe menu's antagonists.")
	TEST_ASSERT_EQUAL(found["antag_group"], "NPC antagonists", "The AI wizard is not with the other NPC antagonists.")
	for(var/tab in list("alive", "npcs", "misc", "amas"))
		for(var/list/entry as anything in data[tab])
			TEST_ASSERT(entry["ref"] != REF(wizard), "The AI wizard shows twice, also under [tab].")

/// Raging Mages: AI wizards fight rival wizards before anyone else, and are never on each other's side
/datum/unit_test/amas_pve_wizard_rivals

/datum/unit_test/amas_pve_wizard_rivals/Run()
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/mob/living/carbon/human/consistent/bystander = allocate(/mob/living/carbon/human/consistent, locate(wizard.x + 1, wizard.y, wizard.z))
	var/mob/living/carbon/human/pve_wizard/rival = allocate(/mob/living/carbon/human/pve_wizard, locate(wizard.x + 4, wizard.y, wizard.z))
	var/datum/amas_brain/pve/wizard/rival_brain = GLOB.amas_pve_brains[rival]
	rival_brain.paused = TRUE
	brain.prey_range = AMAS_PVE_WIZARD_PREY_RANGE_MAX
	TEST_ASSERT(!brain.is_ally(rival), "Two AI wizards are on the same side.")
	TEST_ASSERT(brain.is_foe(rival), "An AI wizard leaves a rival wizard alone.")
	TEST_ASSERT(brain.is_foe(bystander), "The bystander next to the wizard is not fair game, so this test proves nothing.")
	TEST_ASSERT_EQUAL(brain.pick_foe(), rival, "The wizard went for a bystander before the rival wizard.")
	brain.run_mouth()
	TEST_ASSERT(WEAKREF(rival) in brain.called_out_rivals, "The wizard did not call out its rival.")

/// Against antimagic, a wizard with nothing but spells backs off and picks on someone else
/datum/unit_test/amas_pve_wizard_antimagic

/datum/unit_test/amas_pve_wizard_antimagic/Run()
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	// Count the pause as handled, or the subsystem's first tick of it ends the escape the test watches
	brain.was_paused = TRUE
	// Take away anything it could fight with besides magic
	for(var/obj/item/thing in wizard.get_all_contents())
		if(isgun(thing) || brain.weapon_force(thing) >= AMAS_PVE_WIZARD_GOOD_WEAPON_FORCE)
			qdel(thing)
	TEST_ASSERT(!brain.can_fight_without_magic(), "The wizard still has a weapon after the test took them away.")
	var/mob/living/carbon/human/consistent/chaplain = allocate(/mob/living/carbon/human/consistent, locate(wizard.x + 2, wizard.y, wizard.z))
	var/obj/item/nullrod/rod = allocate(/obj/item/nullrod)
	chaplain.put_in_active_hand(rod)
	TEST_ASSERT(brain.blocks_magic(chaplain), "A null rod does not count as antimagic.")
	brain.mark_foe(chaplain)
	TEST_ASSERT_NULL(brain.pick_foe(), "The wizard picks a fight with a null rod and nothing but spells.")
	// On foot, so the test can watch it go: no blink
	brain.next_blink_at = world.time + 10 MINUTES
	brain.attack_foe(chaplain)
	TEST_ASSERT(brain.avoiding(chaplain), "The wizard did not back off from the null rod.")
	TEST_ASSERT(!brain.has_ranged_attack(chaplain), "The wizard thinks its spells reach through a null rod.")

	// Snapshot 128: the escape ended the tick it started and began again 43 times, with a line each time
	var/datum/amas_task/flee/flee = brain.current_task
	TEST_ASSERT(istype(flee), "The wizard backing off is not running away (task: [brain.current_task?.type]).")
	TEST_ASSERT(flee.still_needed(), "The wizard's escape from the null rod ends as soon as it starts.")
	TEST_ASSERT(!isspaceturf(flee.target), "The wizard is running out into space to hide behind the wall.")
	var/spoke_until = brain.next_bark_at
	TEST_ASSERT(brain.disengage(chaplain), "Asked again, the wizard does not keep running.")
	TEST_ASSERT_EQUAL(brain.current_task, flee, "Asked again, the wizard started a new escape instead of keeping the one it had.")
	var/start_distance = get_dist(wizard, chaplain)
	var/waited = 0
	while(get_dist(wizard, chaplain) <= start_distance && waited++ < 50)
		if(brain.current_task == flee)
			brain.think()
		sleep(2)
	if(get_dist(wizard, chaplain) <= start_distance)
		var/list/recent = brain.activity_log.Copy(max(1, length(brain.activity_log) - 5))
		TEST_FAIL("The wizard got no further from the null rod (still [get_dist(wizard, chaplain)] tiles, task [brain.current_task?.type], doing \"[brain.doing_text]\", target [flee.target ? AREACOORD(flee.target) : "none"], can work [brain.can_work()]). Recent activity: [jointext(recent, " | ")]")
		return
	TEST_ASSERT_EQUAL(brain.next_bark_at, spoke_until, "The wizard spoke again while it kept backing off.")

/// With nobody to hurt, the wizard wrecks something for fun
/datum/unit_test/amas_pve_wizard_vandalism

/datum/unit_test/amas_pve_wizard_vandalism/Run()
	// The middle of the room, away from the space outside it: the wizard never wrecks anything that close to space
	var/turf/middle = locate(round((run_loc_floor_bottom_left.x + run_loc_floor_top_right.x) / 2), round((run_loc_floor_bottom_left.y + run_loc_floor_top_right.y) / 2), run_loc_floor_bottom_left.z)
	var/turf/beside = locate(middle.x + 1, middle.y, middle.z)
	if(amas_rune_spot_vents(beside))
		return
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, middle)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/obj/machinery/vending/snack/machine = allocate(/obj/machinery/vending/snack, beside)
	brain.next_vandal_at = 0
	var/datum/amas_task/wizard_vandalize/vandalize = new(brain)
	TEST_ASSERT(vandalize.pick_target(), "The wizard found nothing to wreck next to a vending machine.")
	TEST_ASSERT_EQUAL(vandalize.target, machine, "The wizard went to wreck something else.")
	var/integrity_before = machine.get_integrity()
	vandalize.do_job(wizard)
	TEST_ASSERT(QDELETED(machine) || machine.get_integrity() < integrity_before, "The wizard did not damage the vending machine.")
	TEST_ASSERT(brain.next_vandal_at > world.time, "The wizard keeps no gap between bouts of vandalism.")
	qdel(vandalize)
