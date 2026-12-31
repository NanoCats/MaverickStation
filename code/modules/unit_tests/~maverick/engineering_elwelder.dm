/// Engineering prints the black and yellow electrical welder, science keeps the experimental one,
/// and the electrical welder comes with its power cell.
/datum/unit_test/engineering_elwelder

/datum/unit_test/engineering_elwelder/Run()
	var/datum/design/elwelder = SSresearch.techweb_designs[/datum/design/elwelder_engineering]
	TEST_ASSERT(elwelder.departmental_flags & DEPARTMENT_BITFLAG_ENGINEERING, "The electrical welder is not printable at the engineering lathe")
	var/datum/design/exwelder = SSresearch.techweb_designs[/datum/design/exwelder]
	TEST_ASSERT_EQUAL(exwelder.departmental_flags, DEPARTMENT_BITFLAG_SCIENCE, "The experimental welder should be science only")
	var/datum/techweb_node/exp_tools = SSresearch.techweb_nodes[/datum/techweb_node/exp_tools]
	TEST_ASSERT(exp_tools.unlocked_designs[/datum/design/elwelder_engineering], "Experimental Tools does not unlock the electrical welder")

	var/obj/item/weldingtool/electric/engineering/welder = allocate(/obj/item/weldingtool/electric/engineering)
	TEST_ASSERT(!welder.welding, "The electrical welder spawned switched on")
	var/datum/component/cell/power = welder.GetComponent(/datum/component/cell)
	TEST_ASSERT(power?.inserted_cell, "The electrical welder spawned without a power cell")
