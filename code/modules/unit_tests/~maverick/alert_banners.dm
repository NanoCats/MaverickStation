/// Takes every alert banner and going-loud threat down, so tests start clean
/proc/alert_test_reset()
	for(var/id in SSamas.alert_banners.Copy())
		clear_alert_banner(id)
	for(var/preset in SSamas.alert_threats)
		qdel(SSamas.alert_threats[preset])
	SSamas.alert_threats.Cut()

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
	for(var/name in music_names)
		TEST_ASSERT(isfile(alert_music_shipped(name)), "No loop ships for the [name] alert music.")
		if(name != "assault")
			TEST_ASSERT(alert_music_shipped(name) != alert_music_shipped("assault"), "The [name] alert music plays the assault loop instead of its own.")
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
	show_alert_preset("locked_on", "test_locked", "Kat Blu")
	var/datum/alert_banner/locked = SSamas.alert_banners["test_locked"]
	TEST_ASSERT_EQUAL(locked.text, "KAT BLU LOCKED ON", "The locked on preset did not fill in the name.")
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
