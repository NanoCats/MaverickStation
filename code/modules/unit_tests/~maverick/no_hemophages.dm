/// Hemophagia stays out of character creation, and a saved character that had it drops it.
/datum/unit_test/no_hemophages

/datum/unit_test/no_hemophages/Run()
	var/datum/quirk/hemophage/quirk_type = /datum/quirk/hemophage
	TEST_ASSERT(initial(quirk_type.hidden_quirk), "Hemophagia can be picked in character creation")
	var/datum/preferences/prefs = new(new /datum/client_interface)
	prefs.all_quirks = list(initial(quirk_type.name))
	prefs.sanitize_quirks()
	TEST_ASSERT(!(initial(quirk_type.name) in prefs.all_quirks), "A saved character kept Hemophagia")
	qdel(prefs)
