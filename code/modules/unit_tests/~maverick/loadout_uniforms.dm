/// The engineer's hazard jumpsuit is in the loadout and open to every job
/datum/unit_test/loadout_hazard_jumpsuit

/datum/unit_test/loadout_hazard_jumpsuit/Run()
	var/datum/loadout_item/entry = GLOB.all_loadout_datums[/obj/item/clothing/under/rank/engineering/engineer/hazard]
	TEST_ASSERT(istype(entry, /datum/loadout_item/uniform), "The engineer's hazard jumpsuit is not a loadout uniform")
	TEST_ASSERT(!length(entry.restricted_roles), "The engineer's hazard jumpsuit is locked to some jobs")
