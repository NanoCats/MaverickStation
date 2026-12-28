/// Partial citation payments keep paid plus owed equal to the original fine, and buy time in proportion to it
/datum/unit_test/citation_payments

/datum/unit_test/citation_payments/Run()
	var/datum/crime/citation/citation = new("Unit test citation", fine = 100)
	var/window = CONFIG_GET(number/maverick_fine_evasion_minutes) MINUTES
	var/start_deadline = world.time + window
	if(window > 0)
		citation.evasion_deadline = start_deadline

	for(var/amount in list(60, 20, 10))
		TEST_ASSERT(citation.pay_fine(amount), "Paying [amount] towards a citation failed")
		TEST_ASSERT_EQUAL(citation.paid + citation.fine, 100, "Paid plus owed drifted from the original fine after paying [amount]")
	TEST_ASSERT_EQUAL(citation.paid, 90, "Three payments of 60, 20 and 10 did not record 90 paid")
	TEST_ASSERT_EQUAL(citation.fine, 10, "Three payments of 60, 20 and 10 did not leave 10 owed")
	if(window > 0)
		TEST_ASSERT_EQUAL(citation.evasion_deadline - start_deadline, window * 0.9, "Paying 90% of the fine did not buy 90% of the window")

	TEST_ASSERT(citation.pay_fine(50), "Overpaying the rest of a citation failed")
	TEST_ASSERT_EQUAL(citation.paid, 100, "Overpaying recorded more than the original fine as paid")
	TEST_ASSERT_EQUAL(citation.fine, 0, "Overpaying did not clear the citation")
	TEST_ASSERT_EQUAL(citation.evasion_deadline, 0, "Paying a citation off did not stop its evasion clock")
	qdel(citation)
