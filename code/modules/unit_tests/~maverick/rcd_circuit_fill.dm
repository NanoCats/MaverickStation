/// An RCD with the simple circuits upgrade fills an APC whatever design is selected, not only the APC frame.
/datum/unit_test/rcd_circuit_fill

/datum/unit_test/rcd_circuit_fill/Run()
	var/mob/living/carbon/human/consistent/engineer = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/construction/rcd/rcd = allocate(/obj/item/construction/rcd/loaded/upgraded)
	TEST_ASSERT(rcd.construction_upgrades & RCD_UPGRADE_SIMPLE_CIRCUITS, "The upgraded RCD has no simple circuits upgrade.")
	var/obj/machinery/power/apc/apc = allocate(/obj/machinery/power/apc/auto_name/directional/north)
	apc.has_electronics = APC_ELECTRONICS_MISSING
	QDEL_NULL(apc.cell)

	TEST_ASSERT(apc.rcd_act(engineer, rcd, list("[RCD_DESIGN_MODE]" = RCD_TURF)), "The RCD did not place an APC board with the floor design selected.")
	TEST_ASSERT_EQUAL(apc.has_electronics, APC_ELECTRONICS_INSTALLED, "The APC has no board after the RCD placed one.")
	// A cell needs the board screwed down first, as by hand. That clears the maintenance state a new APC starts in.
	apc.has_electronics = APC_ELECTRONICS_SECURED
	apc.set_machine_stat(apc.machine_stat & ~MAINT)
	TEST_ASSERT(apc.rcd_act(engineer, rcd, list("[RCD_DESIGN_MODE]" = RCD_AIRLOCK)), "The RCD did not place an APC cell with the airlock design selected.")
	TEST_ASSERT_NOTNULL(apc.cell, "The APC has no cell after the RCD placed one.")
	TEST_ASSERT(!apc.rcd_act(engineer, rcd, list("[RCD_DESIGN_MODE]" = RCD_DECONSTRUCT)), "Deconstruct mode did something to a full APC.")
