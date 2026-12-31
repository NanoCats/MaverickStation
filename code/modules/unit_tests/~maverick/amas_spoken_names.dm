/**
 * Snapshot 145: radio calls said "I'll take care of Killer Tomato" and "Killer Tomato spotted in the bar". A creature's
 * kind gets "the" and lower case, a person's name stays bare, and an article that is already there is not doubled.
 */
/datum/unit_test/amas_spoken_names

/datum/unit_test/amas_spoken_names/Run()
	var/mob/living/basic/killer_tomato/tomato = allocate(/mob/living/basic/killer_tomato)
	TEST_ASSERT_EQUAL(amas_spoken_name(tomato), "the killer tomato", "A killer tomato is not spoken of as \"the killer tomato\".")
	TEST_ASSERT_EQUAL(amas_spoken_name(tomato, capital = TRUE), "The killer tomato", "A killer tomato at the start of a line is not \"The killer tomato\".")
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp)
	TEST_ASSERT_EQUAL(amas_spoken_name(carp), "the [carp.name]", "A space carp does not get \"the\".")
	var/mob/living/basic/pet/dog/corgi/ian/ian = allocate(/mob/living/basic/pet/dog/corgi/ian)
	TEST_ASSERT_EQUAL(amas_spoken_name(ian), "Ian", "Ian got an article like a common noun.")
	tomato.name = "Fluffy"
	TEST_ASSERT_EQUAL(amas_spoken_name(tomato), "Fluffy", "A creature someone named got an article.")
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent)
	person.real_name = "Alyssia Whirlow"
	person.name = person.real_name
	TEST_ASSERT_EQUAL(amas_spoken_name(person), "Alyssia Whirlow", "A person's name got an article.")
	TEST_ASSERT_EQUAL(amas_spoken_name("the unidentified suspect", capital = TRUE), "The unidentified suspect", "A name that starts with \"the\" got a second one.")
	TEST_ASSERT_EQUAL(amas_spoken_name("a giant spider"), "a giant spider", "A name that starts with \"a\" got \"the\" as well.")
	TEST_ASSERT_EQUAL(amas_spoken_name("giant spiders"), "the giant spiders", "Several creatures do not get \"the\".")
	TEST_ASSERT_EQUAL(amas_lower_title_case("SolFed Marine"), "SolFed Marine", "A name with a capital inside a word was lowered.")
	TEST_ASSERT_EQUAL(amas_status_name(carp), "the [carp.name]", "A security status report does not name a creature with \"the\".")
	var/datum/amas_hazard_report/report = new(carp, get_turf(carp), person)
	TEST_ASSERT_EQUAL(report.what, "the [carp.name]", "A hazard report does not name its creature with \"the\".")
	qdel(report)
	// Rooms get "the" where English wants it
	TEST_ASSERT_EQUAL(amas_spoken_place("Science Break Room"), "the Science Break Room", "A room did not get \"the\".")
	TEST_ASSERT_EQUAL(amas_spoken_place("Bar"), "the Bar", "The bar did not get \"the\".")
	TEST_ASSERT_EQUAL(amas_spoken_place("Captain's Quarters"), "the Captain's Quarters", "Someone's room did not get \"the\".")
	TEST_ASSERT_EQUAL(amas_spoken_place("Medbay"), "Medbay", "A department name got \"the\".")
	TEST_ASSERT_EQUAL(amas_spoken_place("Space"), "Space", "Space got \"the\".")
	TEST_ASSERT_EQUAL(amas_spoken_place("Lavaland"), "Lavaland", "Lavaland got \"the\".")
	TEST_ASSERT_EQUAL(amas_spoken_place("Port Maintenance"), "Port Maintenance", "Maintenance got \"the\".")
	TEST_ASSERT_EQUAL(amas_spoken_place("Escape Shuttle (Docked)"), "the Escape Shuttle (Docked)", "A room with a tag after its noun did not get \"the\".")
	TEST_ASSERT_EQUAL(amas_spoken_place("The Bar"), "the Bar", "A room that already has \"the\" got a second one.")
	TEST_ASSERT_EQUAL(amas_spoken_place("Bar", capital = TRUE), "The Bar", "A room at the start of a sentence does not start with a capital.")
	// Filled in lines capitalize what starts a sentence
	TEST_ASSERT_EQUAL(amas_fill_line("%place% is clear. %what% is down.", list("%place%" = "Bar", "%what%" = "the carp")), "The Bar is clear. The carp is down.", "A filled line did not capitalize the start of its sentences.")
	TEST_ASSERT_EQUAL(amas_fill_line("Heading to %place%. I'll take care of %what%.", list("%place%" = "Science Break Room", "%what%" = "the killer tomato")), "Heading to the Science Break Room. I'll take care of the killer tomato.", "A filled line did not read right.")
