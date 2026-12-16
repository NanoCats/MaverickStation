/// A missing or blank privacy policy reads as missing, so nobody can agree to a policy they never saw
/datum/unit_test/privacy_policy_missing

/datum/unit_test/privacy_policy_missing/Run()
	TEST_ASSERT(length(privacy_policy_text()), "The privacy policy in the config folder did not load")

	SSage_gate.policy_file = "data/unit_test_no_such_policy.txt"
	TEST_ASSERT_NULL(privacy_policy_text(), "A missing privacy policy file still gave policy text")

	var/blank_path = "data/unit_test_blank_policy.txt"
	fdel(blank_path)
	text2file("   \n\n", blank_path)
	SSage_gate.policy_file = blank_path
	TEST_ASSERT_NULL(privacy_policy_text(), "A blank privacy policy file still gave policy text")

/datum/unit_test/privacy_policy_missing/Destroy()
	SSage_gate.policy_file = null
	fdel("data/unit_test_blank_policy.txt")
	return ..()
