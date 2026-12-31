/// Takes every alert banner and going-loud threat down, so tests start clean
/proc/alert_test_reset()
	for(var/id in SSamas.alert_banners.Copy())
		clear_alert_banner(id)
	for(var/preset in SSamas.alert_threats)
		qdel(SSamas.alert_threats[preset])
	SSamas.alert_threats.Cut()
	for(var/id in SSamas.alert_notices.Copy())
		clear_alert_notice(id)

/// Every preset is sound: a real kind, an icon that exists, and music that ships. Every music name has its own loop.
/datum/unit_test/alert_banner_presets

/datum/unit_test/alert_banner_presets/Run()
	var/list/presets = alert_banner_presets()
	var/list/music_names = alert_music_names()
	for(var/preset in presets)
		var/list/entry = presets[preset]
		TEST_ASSERT(length(entry["text"]), "The [preset] alert banner has no words.")
		TEST_ASSERT(alert_banner_kind_rank(entry["kind"]), "The [preset] alert banner has an unknown kind.")
		var/icon_name = entry["icon"] || alert_banner_kind_icon(entry["kind"])
		TEST_ASSERT(icon_exists('modular_~maverick/icons/hud/alert_banner.dmi', "icon_[icon_name]"), "The [preset] alert banner's icon [icon_name] is not in alert_banner.dmi.")
		if(entry["music"])
			TEST_ASSERT(entry["music"] in music_names, "The [preset] alert banner plays [entry["music"]], which ships no loop.")
		var/list/colours = entry["colours"]
		for(var/part in colours)
			TEST_ASSERT(part in list("text", "bar", "trim"), "The [preset] alert banner has a colour for [part], which nothing uses.")
			var/colour = colours[part]
			TEST_ASSERT(length(colour) == 7 && copytext(colour, 1, 2) == "#", "The [preset] alert banner's [part] colour [colour] is not a six digit hex colour.")
	for(var/name in music_names)
		TEST_ASSERT(isfile(alert_music_shipped(name)), "No loop ships for the [name] alert music.")
		if(name != "assault")
			TEST_ASSERT(alert_music_shipped(name) != alert_music_shipped("assault"), "The [name] alert music plays the assault loop instead of its own.")
	// A server can drop in several tracks per name, rolled at random: wizard.ogg, wizard_2.ogg, wizard - boss.mp3
	TEST_ASSERT(amas_music_file_for("wizard.ogg", "wizard"), "wizard.ogg is not read as wizard music.")
	TEST_ASSERT(amas_music_file_for("wizard_2.ogg", "wizard"), "wizard_2.ogg is not read as a second wizard track.")
	TEST_ASSERT(amas_music_file_for("Wizard - boss.mp3", "wizard"), "Wizard - boss.mp3 is not read as a wizard track.")
	TEST_ASSERT(!amas_music_file_for("wizardry.ogg", "wizard"), "wizardry.ogg is read as wizard music.")
	TEST_ASSERT(!amas_music_file_for("wizard_2.txt", "wizard"), "A text file is read as wizard music.")
	var/list/notice_presets = alert_notice_presets()
	for(var/preset in notice_presets)
		var/list/entry = notice_presets[preset]
		TEST_ASSERT(length(entry["title"]) && length(entry["detail"]), "The [preset] station notice is missing its heading or its lines.")
		TEST_ASSERT(icon_exists('modular_~maverick/icons/hud/alert_notice.dmi', "icon_[entry["icon"]]"), "The [preset] station notice's icon is not in alert_notice.dmi.")
	for(var/icon_name in alert_banner_icon_names())
		TEST_ASSERT(icon_exists('modular_~maverick/icons/hud/alert_banner.dmi', "icon_[icon_name]"), "The admin icon list names [icon_name], which is not in alert_banner.dmi.")

/// The highest kind takes the screen, the newest of a kind wins, and clearing a banner hands the screen back
/datum/unit_test/alert_banner_priority

/datum/unit_test/alert_banner_priority/Run()
	alert_test_reset()
	show_alert_banner("test_yellow", "Yellow", ALERT_BANNER_ASSAULT)
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_yellow", "A lone banner did not take the screen.")
	show_alert_banner("test_red", "Red", ALERT_BANNER_ENDLESS)
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_red", "A red banner did not take the screen from a yellow one.")
	show_alert_banner("test_green", "Green", ALERT_BANNER_SURVIVED)
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_red", "A green banner took the screen from a red one.")
	clear_alert_banner("test_red")
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_yellow", "Clearing the red banner did not hand the screen back.")
	var/datum/alert_banner/green = SSamas.alert_banners["test_green"]
	TEST_ASSERT(green.expires_at > world.time, "A green banner does not take itself down.")
	var/datum/alert_banner/yellow = SSamas.alert_banners["test_yellow"]
	TEST_ASSERT_EQUAL(yellow.text, "YELLOW", "Banner words are not upper case.")
	TEST_ASSERT_EQUAL(yellow.get_icon_name(), "warning", "A yellow banner without an icon does not show the warning sign.")
	TEST_ASSERT_EQUAL(yellow.get_colours()[1], alert_banner_kind_colours(ALERT_BANNER_ASSAULT)[1], "A banner without colours of its own does not take its kind's.")
	show_alert_preset("wizard", "test_wizard")
	var/datum/alert_banner/wizard = SSamas.alert_banners["test_wizard"]
	var/list/wizard_colours = wizard.get_colours()
	TEST_ASSERT_EQUAL(wizard_colours[1], "#d8b8ff", "The wizard banner's words are not light purple.")
	TEST_ASSERT_EQUAL(wizard_colours[2], "#1c3a9c", "The wizard banner's bar is not wizard blue.")
	TEST_ASSERT_EQUAL(wizard_colours[3], "#d8b8ff", "The wizard banner's trim does not follow its words.")
	clear_alert_banner("test_wizard")
	show_alert_preset("locked_on", "test_locked", "Kat Blu")
	var/datum/alert_banner/locked = SSamas.alert_banners["test_locked"]
	TEST_ASSERT_EQUAL(locked.text, "KAT BLU LOCKED ON", "The locked on preset did not fill in the name.")
	TEST_ASSERT(locked.pulses(), "A Locked On banner does not pulse.")
	TEST_ASSERT(!yellow.pulses(), "An ordinary assault banner pulses.")
	TEST_ASSERT(!green.pulses(), "A green banner pulses.")
	show_alert_banner("test_steady_red", "Steady", ALERT_BANNER_ENDLESS, pulse = FALSE)
	var/datum/alert_banner/steady = SSamas.alert_banners["test_steady_red"]
	TEST_ASSERT(!steady.pulses(), "A red banner asked to stay steady still pulses.")
	clear_alert_banner("test_steady_red")
	show_alert_preset("nuke_armed", "test_nuke", countdown = 90 SECONDS)
	var/datum/alert_banner/nuke = SSamas.alert_banners["test_nuke"]
	TEST_ASSERT(nuke.countdown_end > world.time, "A countdown banner has no end time.")
	TEST_ASSERT_EQUAL(nuke.get_icon_name(), "radiation", "The armed nuke banner does not show the radiation sign.")
	alert_test_reset()
	TEST_ASSERT_NULL(SSamas.pick_alert_banner(), "A banner stayed after every one was cleared.")

/// A player antagonist's blatant act goes loud only in front of a witness, and the banner turns green when they fall
/datum/unit_test/alert_banner_going_loud

/datum/unit_test/alert_banner_going_loud/Run()
	alert_test_reset()
	var/mob/living/carbon/human/wizard = amas_test_person(run_loc_floor_bottom_left, "Loud Test Wizard")
	allocated += wizard
	var/mob/living/carbon/human/victim = amas_test_person(get_step(run_loc_floor_bottom_left, EAST), "Loud Test Victim")
	allocated += victim

	// Alone with the victim: nobody else saw it
	alert_threat_seen("wizard", wizard, victim)
	TEST_ASSERT_NULL(SSamas.alert_banners["threat_wizard"], "A wizard went loud with nobody but the victim to see it.")

	var/mob/living/carbon/human/onlooker = amas_test_person(get_step(run_loc_floor_bottom_left, NORTH), "Loud Test Onlooker")
	allocated += onlooker
	alert_threat_seen("wizard", wizard, victim)
	var/datum/alert_banner/banner = SSamas.alert_banners["threat_wizard"]
	TEST_ASSERT_NOTNULL(banner, "A wizard did not go loud in front of a witness.")
	TEST_ASSERT_EQUAL(banner.music, "wizard", "The wizard's banner does not play the wizard's music.")
	TEST_ASSERT_EQUAL(SSamas.alert_music?.playing, "wizard", "The wizard's music did not start.")

	wizard.death()
	TEST_ASSERT_NULL(SSamas.alert_banners["threat_wizard"], "The wizard's banner stayed after the wizard died.")
	TEST_ASSERT_NOTNULL(SSamas.alert_banners["threat_neutralized"], "The banner did not turn green when the wizard died.")
	TEST_ASSERT_NULL(SSamas.alert_music?.playing, "The wizard's music kept playing after the wizard died.")
	alert_test_reset()

/// Routine conditions sit under an assault, a critical countdown over it, and clearing one never takes down another
/datum/unit_test/alert_banner_conditions

/datum/unit_test/alert_banner_conditions/Run()
	alert_test_reset()
	show_alert_preset("power_failure")
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "power_failure", "A lone power failure banner did not take the screen.")
	show_alert_preset("evac_eta", countdown = 3 MINUTES)
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "evac_eta", "The evacuation countdown did not cover a power failure.")
	show_alert_preset("wizard", "test_wizard")
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_wizard", "The evacuation countdown covered an assault.")
	show_alert_preset("nuke_armed", "test_nuke", countdown = 90 SECONDS)
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_nuke", "An assault covered an armed nuke.")
	var/datum/alert_banner/power = SSamas.alert_banners["power_failure"]
	TEST_ASSERT(!power.music && !power.pulses(), "A power failure banner plays music or flashes.")
	clear_alert_banner("power_failure")
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_nuke", "Clearing the power failure took down the nuke banner.")
	TEST_ASSERT_NOTNULL(SSamas.alert_banners["test_wizard"], "Clearing the power failure took down the assault.")
	clear_alert_banner("test_nuke")
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_wizard", "Clearing the nuke did not hand the screen back to the assault.")
	alert_test_reset()

/// Station notices take turns, change in place, drop when they stop holding, and sit under a banner that is up
/datum/unit_test/alert_notices

/datum/unit_test/alert_notices/Run()
	alert_test_reset()
	show_alert_preset("nuke_armed", "test_nuke", countdown = 90 SECONDS)
	show_alert_notice("test_supply", "Supply shuttle", "Called by cargo.")
	TEST_ASSERT_EQUAL(SSamas.pick_alert_banner()?.id, "test_nuke", "A station notice took the banner's place.")
	var/datum/alert_notice_display/notices = SSamas.alert_notice_display
	TEST_ASSERT_EQUAL(notices.current?.id, "test_supply", "The supply notice did not show.")
	TEST_ASSERT_EQUAL(notices.panel.screen_loc, ALERT_NOTICE_SCREEN_LOC_BELOW, "A notice did not sit under the nuke countdown.")
	show_alert_notice("test_supply", "Supply shuttle", "Changed in place.")
	TEST_ASSERT_EQUAL(length(SSamas.alert_notices), 1, "Showing a notice again made a second one instead of changing it.")
	TEST_ASSERT_EQUAL(notices.current?.detail, "Changed in place.", "Showing a notice again did not change it in place.")
	var/datum/alert_notice/stale = show_alert_notice("test_stale", "Stale", "No longer holds.", relevant = CALLBACK(src, PROC_REF(never)))
	TEST_ASSERT(!stale.still_holds(), "A notice whose source says it no longer holds still holds.")
	clear_alert_notice("test_supply")
	TEST_ASSERT_NULL(SSamas.next_alert_notice(), "A notice that no longer holds was kept to show next.")
	TEST_ASSERT_NOTNULL(SSamas.alert_banners["test_nuke"], "Clearing a notice took down the nuke banner.")
	alert_test_reset()
	TEST_ASSERT_NULL(SSamas.next_alert_notice(), "A notice stayed after every one was cleared.")

/datum/unit_test/alert_notices/proc/never()
	return FALSE
