/// A missing or blank privacy policy reads as missing, so nobody can agree to a policy they never saw.
/// The test writes its own files, because CI runs without the config folder.
/datum/unit_test/privacy_policy_missing

/datum/unit_test/privacy_policy_missing/Run()
	var/good_path = "data/unit_test_policy.txt"
	fdel(good_path)
	text2file("Policy version %POLICY_VERSION%.", good_path)
	SSage_gate.policy_file = good_path
	var/policy = privacy_policy_text()
	TEST_ASSERT(findtext(policy, "Policy version [CONFIG_GET(number/maverick_privacy_policy_version)]."), "A privacy policy file with text did not load, got: [policy]")

	SSage_gate.policy_file = "data/unit_test_no_such_policy.txt"
	TEST_ASSERT_NULL(privacy_policy_text(), "A missing privacy policy file still gave policy text")

	var/blank_path = "data/unit_test_blank_policy.txt"
	fdel(blank_path)
	text2file("   \n\n", blank_path)
	SSage_gate.policy_file = blank_path
	TEST_ASSERT_NULL(privacy_policy_text(), "A blank privacy policy file still gave policy text")

	// An admin can wave a player through while the policy is missing, and nothing gets recorded for them.
	SSage_gate.wave_through("unittestwaved", "unit test", "testing")
	TEST_ASSERT(SSage_gate.waved_ckeys["unittestwaved"], "Wave through did not let the player past")
	TEST_ASSERT(!SSage_gate.passed_ckeys["unittestwaved"], "Wave through recorded an age pass")
	TEST_ASSERT(!SSage_gate.policy_ckeys["unittestwaved"], "Wave through recorded a policy agreement")
	TEST_ASSERT(!SSage_gate.counts_as_vetted("unittestwaved"), "Wave through made the player vetted")

/datum/unit_test/privacy_policy_missing/Destroy()
	SSage_gate.policy_file = null
	SSage_gate.waved_ckeys -= "unittestwaved"
	fdel("data/unit_test_policy.txt")
	fdel("data/unit_test_blank_policy.txt")
	return ..()
