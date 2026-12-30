/// A vine with one mutation from the event's own list, the way the event gives them out
/proc/amas_test_mutated_vine(datum/unit_test/test, turf/spot, mutation_type)
	var/obj/structure/spacevine/vine = test.allocate(/obj/structure/spacevine, spot)
	for(var/datum/spacevine_mutation/mutation in GLOB.vine_mutations_list)
		if(istype(mutation, mutation_type))
			mutation.add_mutation_to_vinepiece(vine)
			break
	return vine

/// Takes the mutations off test vines, so cleaning them up sets nothing off
/proc/amas_test_defuse_vines(list/vines)
	for(var/obj/structure/spacevine/vine as anything in vines)
		if(!QDELETED(vine))
			vine.mutations.Cut()

/// Crew pick a tool that is safe for the vine in front of them, by what examining it would tell them
/datum/unit_test/amas_vine_tools

/datum/unit_test/amas_vine_tools/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/janitor/cleaner = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += cleaner.body
	var/obj/item/scythe/blade = allocate(/obj/item/scythe)
	cleaner.body.put_in_hands(blade)
	var/obj/structure/spacevine/plain = allocate(/obj/structure/spacevine, locate(start.x + 4, start.y, start.z))
	var/obj/structure/spacevine/boom = amas_test_mutated_vine(src, locate(start.x + 4, start.y + 4, start.z), /datum/spacevine_mutation/explosive)
	var/obj/structure/spacevine/thorny = amas_test_mutated_vine(src, locate(start.x + 1, start.y + 4, start.z), /datum/spacevine_mutation/thorns)
	var/obj/structure/spacevine/fireproof = amas_test_mutated_vine(src, locate(start.x + 2, start.y + 4, start.z), /datum/spacevine_mutation/fire_proof)
	var/list/vines = list(plain, boom, thorny, fireproof)

	TEST_ASSERT_EQUAL(cleaner.vine_tool_for(plain, cleaner.vine_kit()), blade, "A janitor does not cut an ordinary vine with a scythe.")
	TEST_ASSERT_NULL(cleaner.vine_tool_for(boom, cleaner.vine_kit()), "A janitor would swing a scythe at an explosive vine.")
	// The automaton frame cannot be cut, so thorns do not stop it
	TEST_ASSERT_EQUAL(cleaner.vine_tool_for(thorny, cleaner.vine_kit()), blade, "A janitor whose frame thorns cannot cut leaves thorny vines alone.")

	// A vine boxed in by other vines has nowhere to stand and cut it from, so nobody walks off to try
	var/obj/structure/spacevine/boxed_in = allocate(/obj/structure/spacevine, locate(start.x + 2, start.y + 1, start.z))
	for(var/turf/around as anything in RANGE_TURFS(1, boxed_in))
		if(around != boxed_in.loc && around != get_turf(cleaner.body))
			allocate(/obj/structure/spacevine, around)
	var/datum/amas_task/cut_vines/edge_check = new(cleaner)
	edge_check.kit = cleaner.vine_kit()
	TEST_ASSERT(!edge_check.needs_job(boxed_in), "A janitor with a scythe goes for a vine in the middle of a patch.")
	qdel(edge_check)
	for(var/turf/around as anything in RANGE_TURFS(1, boxed_in))
		for(var/obj/structure/spacevine/vine in around)
			qdel(vine)

	var/obj/item/weldingtool/welder = allocate(/obj/item/weldingtool)
	cleaner.body.dropItemToGround(blade)
	cleaner.body.put_in_hands(welder)
	TEST_ASSERT_NULL(cleaner.vine_tool_for(fireproof, cleaner.vine_kit()), "A welder was picked for a fireproof vine.")
	TEST_ASSERT_EQUAL(cleaner.vine_tool_for(plain, cleaner.vine_kit()), welder, "A welder is not used on an ordinary vine.")

	// Weed killer works from a few tiles off, so it is the tool for an explosive vine when there is no gun
	var/obj/item/reagent_containers/spray/plantbgone/sprayer = allocate(/obj/item/reagent_containers/spray/plantbgone)
	cleaner.body.dropItemToGround(welder)
	cleaner.body.put_in_hands(sprayer)
	TEST_ASSERT_EQUAL(cleaner.vine_tool_for(boom, cleaner.vine_kit()), sprayer, "Weed killer is not used on an explosive vine.")

	// An explosive vine is only ever worked from a safe distance, never from next to it
	var/datum/amas_task/cut_vines/cut = new(cleaner)
	cut.target = boom
	cleaner.body.forceMove(get_step(boom, WEST))
	TEST_ASSERT(!cut.act_from_range(cleaner.body), "A janitor sprayed an explosive vine from right next to it.")
	cut.do_job(cleaner.body)
	TEST_ASSERT(!QDELETED(boom), "A janitor killed an explosive vine from right next to it.")
	cut.target = boom
	var/turf/spot = cut.interaction_spot(boom)
	if(isnull(spot))
		TEST_NOTICE(src, "The test room has no open tile three or more steps from the explosive vine.")
	else
		TEST_ASSERT(get_dist(spot, boom) >= 3, "The spot picked for the explosive vine is inside its blast.")
	qdel(cut)

	amas_test_defuse_vines(vines)
	qdel(cleaner)

/// An officer shoots vines with a laser, and keeps bullets for growth nobody can safely touch
/datum/unit_test/amas_vine_officer

/datum/unit_test/amas_vine_officer/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	for(var/obj/item/gun/carried in officer.body.get_all_contents())
		qdel(carried)
	var/obj/structure/spacevine/plain = allocate(/obj/structure/spacevine, locate(start.x + 4, start.y, start.z))
	var/obj/structure/spacevine/boom = amas_test_mutated_vine(src, locate(start.x + 4, start.y + 4, start.z), /datum/spacevine_mutation/explosive)
	var/obj/item/gun/ballistic/automatic/pistol/pistol = allocate(/obj/item/gun/ballistic/automatic/pistol)
	officer.body.put_in_hands(pistol)
	TEST_ASSERT_NULL(officer.vine_tool_for(plain, officer.vine_kit()), "An officer spends bullets on an ordinary vine.")
	TEST_ASSERT_EQUAL(officer.vine_tool_for(boom, officer.vine_kit()), pistol, "An officer will not shoot an explosive vine with a pistol.")
	var/obj/item/gun/energy/laser/laser = allocate(/obj/item/gun/energy/laser)
	officer.body.dropItemToGround(pistol)
	officer.body.put_in_hands(laser)
	TEST_ASSERT_EQUAL(officer.vine_tool_for(plain, officer.vine_kit()), laser, "An officer does not shoot vines with a laser.")
	amas_test_defuse_vines(list(plain, boom))
	qdel(officer)

/// The crew's push back grows with the outbreak: more of them join in, and the worst of it goes out on the radio
/datum/unit_test/amas_vine_escalation

/datum/unit_test/amas_vine_escalation/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/generic/assistant = amas_test_responder(start, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += assistant.body
	var/list/old_reports = SSamas.vine_reports.Copy()
	SSamas.vine_reports.Cut()
	SSamas.vines_last_seen_at = 0
	TEST_ASSERT_EQUAL(SSamas.vine_alert_level(), AMAS_VINES_NONE, "No vines seen still counts as an outbreak.")
	TEST_ASSERT_EQUAL(assistant.vine_role(), AMAS_VINE_ROLE_CREW, "An assistant counts as vine control.")

	var/obj/structure/spacevine/seen = allocate(/obj/structure/spacevine, locate(start.x + 2, start.y, start.z))
	if(is_station_level(start.z))
		assistant.survey_vines()
		TEST_ASSERT(seen in SSamas.vine_reports, "A vine in plain sight did not get reported.")
	else
		// Crew only look for vines on the station, and the test room is not on it
		SSamas.vine_reports += seen
		assistant.call_in_vines(seen)
	TEST_ASSERT(SSamas.vines_first_seen, "Calling a vine in did not start the outbreak clock.")
	TEST_ASSERT_EQUAL(SSamas.vine_alert_level(), AMAS_VINES_REPORTED, "One vine does not count as a reported outbreak.")

	var/obj/item/hatchet/hatchet = allocate(/obj/item/hatchet)
	assistant.body.put_in_hands(hatchet)
	TEST_ASSERT(!assistant.vines_come_first(), "An assistant drops everything for one vine.")
	var/list/fakes = list()
	for(var/i in 1 to 45)
		var/datum/fake_growth = new
		fakes += fake_growth
		SSamas.vine_reports += fake_growth
	TEST_ASSERT_EQUAL(SSamas.vine_alert_level(), AMAS_VINES_OVERRUN, "Forty-odd known vines do not count as overrunning the station.")
	TEST_ASSERT(assistant.vines_come_first(), "An assistant with a hatchet keeps to routine work while vines overrun the station.")
	assistant.body.dropItemToGround(hatchet)
	TEST_ASSERT(!assistant.vines_come_first(), "An assistant with nothing to cut vines with puts them first anyway.")
	TEST_ASSERT(assistant.wants_vine_tool(AMAS_VINE_ROLE_CREW, AMAS_VINES_OVERRUN, assistant.vine_kit()), "An empty handed assistant does not go for a tool when vines overrun the station.")

	QDEL_LIST(fakes)
	SSamas.vine_reports.Cut()

	// With every known vine gone, the janitor goes back to look around where the vines were, for a while
	var/datum/amas_brain/janitor/cleaner = amas_test_responder(locate(start.x, start.y + 4, start.z), /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += cleaner.body
	SSamas.vines_last_seen_at = world.time
	SSamas.vine_spots = list(locate(start.x + 4, start.y, start.z))
	TEST_ASSERT_EQUAL(SSamas.vine_alert_level(), AMAS_VINES_REPORTED, "The outbreak counted as over the moment the last known vine went.")
	TEST_ASSERT(cleaner.wants_vine_sweep(AMAS_VINE_ROLE_SPECIALIST), "A janitor does not look around for more vines after clearing the known ones.")
	TEST_ASSERT(!assistant.wants_vine_sweep(AMAS_VINE_ROLE_CREW), "An assistant goes looking for vines.")
	var/datum/amas_task/sweep_vines/sweep = new(cleaner)
	TEST_ASSERT(length(sweep.get_candidates()), "There is nowhere to look around a recent sighting.")
	qdel(sweep)
	SSamas.vines_last_seen_at = world.time - 10 MINUTES
	TEST_ASSERT_EQUAL(SSamas.vine_alert_level(), AMAS_VINES_NONE, "The crew keep hunting for vines long after the last one was seen.")
	TEST_ASSERT(!length(SSamas.vine_spots), "Old sightings outlive the outbreak.")

	SSamas.vines_last_seen_at = 0
	SSamas.vine_reports = old_reports
	qdel(cleaner)
	qdel(assistant)

/// A player cutting vines changes how the crew work: the growth around them goes on the reports, responders come to help,
/// and the crew pick work near the player instead of on the far side of the patch
/datum/unit_test/amas_vine_player_backup

/datum/unit_test/amas_vine_player_backup/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/list/old_reports = SSamas.vine_reports.Copy()
	SSamas.vine_reports.Cut()
	SSamas.vines_last_seen_at = 0
	SSamas.player_vine_front = null
	var/datum/amas_brain/engineering/engineer = amas_test_responder(start, /datum/job/station_engineer, /datum/amas_brain/engineering)
	allocated += engineer.body
	var/obj/structure/spacevine/hit = allocate(/obj/structure/spacevine, locate(start.x + 4, start.y + 4, start.z))
	var/obj/structure/spacevine/beside = allocate(/obj/structure/spacevine, locate(start.x + 4, start.y + 2, start.z))
	TEST_ASSERT(!engineer.vines_come_first(), "An engineer drops routine work for vines nobody has reported.")

	SSamas.player_cut_vines(null, hit)
	TEST_ASSERT(SSamas.player_on_vines(), "A player cutting vines did not count as being on the vines.")
	TEST_ASSERT(beside in SSamas.vine_reports, "The vines around a player cutting them did not get reported.")
	TEST_ASSERT(engineer.vines_come_first(), "An engineer does not come to back up a player cutting vines.")

	var/datum/amas_task/cut_vines/cut = new(engineer)
	var/far_cost = get_dist(engineer.body, beside)
	TEST_ASSERT(cut.candidate_cost(beside) < far_cost, "Vines near a player cutting them are not preferred.")
	TEST_ASSERT(cut.candidate_cost(hit) > cut.candidate_cost(beside), "The crew crowd onto the player's own tile instead of the rest of the edge.")
	qdel(cut)

	SSamas.player_vine_front_at = world.time - 5 MINUTES
	TEST_ASSERT(!SSamas.player_on_vines(), "The crew still think a player is on the vines minutes after they stopped.")
	SSamas.player_vine_front = null
	SSamas.vines_last_seen_at = 0
	SSamas.vine_reports = old_reports
	qdel(engineer)

/// Crew with nothing to cut vines with get a welder out of the tool vendor, and it comes off the vendor's stock
/datum/unit_test/amas_vine_vendor

/datum/unit_test/amas_vine_vendor/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/list/old_reports = SSamas.vine_reports.Copy()
	var/datum/amas_brain/generic/assistant = amas_test_responder(start, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += assistant.body
	for(var/obj/item/weldingtool/carried in assistant.body.get_all_contents())
		qdel(carried)
	var/obj/machinery/vending/tool/vendor = allocate(/obj/machinery/vending/tool, locate(start.x + 1, start.y, start.z))
	var/obj/structure/spacevine/vine = allocate(/obj/structure/spacevine, locate(start.x + 4, start.y + 4, start.z))
	SSamas.vine_reports = list(vine)
	var/datum/data/vending_product/stock = amas_vendor_stock(vendor, /obj/item/weldingtool)
	TEST_ASSERT_NOTNULL(stock, "The tool vendor has no welders to test with.")
	var/before = stock.amount
	var/datum/amas_task/vend_vine_tool/vend = new(assistant)
	TEST_ASSERT(vend.needs_job(vendor), "A stocked tool vendor is not a place to get a welder for the vines.")
	vend.target = vendor
	vend.do_job(assistant.body)
	qdel(vend)
	TEST_ASSERT_EQUAL(stock.amount, before - 1, "Getting a welder did not take one off the vendor's stock.")
	var/obj/item/weldingtool/welder = locate() in assistant.body.get_all_contents()
	TEST_ASSERT_NOTNULL(welder, "The assistant did not end up carrying the welder.")
	TEST_ASSERT(welder in assistant.vine_kit(), "A fresh welder does not count as something to cut vines with.")
	SSamas.vine_reports = old_reports
	qdel(assistant)

/// A unit out cutting vines with a blade plans its route through vines it can cut, and cuts the one in its way
/datum/unit_test/amas_vine_cut_through

/datum/unit_test/amas_vine_cut_through/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/janitor/cleaner = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += cleaner.body
	var/obj/item/scythe/blade = allocate(/obj/item/scythe)
	cleaner.body.put_in_hands(blade)
	var/obj/structure/spacevine/in_the_way = allocate(/obj/structure/spacevine, locate(start.x + 1, start.y, start.z))
	var/obj/structure/spacevine/beyond = allocate(/obj/structure/spacevine, locate(start.x + 3, start.y, start.z))
	var/obj/structure/spacevine/boom = amas_test_mutated_vine(src, locate(start.x + 6, start.y + 3, start.z), /datum/spacevine_mutation/explosive)
	var/datum/can_pass_info/pass = new(cleaner.body, cleaner.get_path_access())

	TEST_ASSERT(!in_the_way.CanAStarPass(EAST, pass), "A unit with no vine work plans its route through vines.")

	var/datum/amas_task/cut_vines/cut = new(cleaner)
	cut.kit = cleaner.vine_kit()
	cut.target = beyond
	cleaner.current_task = cut
	TEST_ASSERT(in_the_way.CanAStarPass(EAST, pass), "A unit cutting vines with a scythe cannot plan through a vine it can cut.")
	TEST_ASSERT(!boom.CanAStarPass(NORTH, pass), "A unit cutting vines plans its route through an explosive vine.")
	// A planned route over vines it can cut is a good route, not one through danger
	TEST_ASSERT(cleaner.cuts_through(get_turf(in_the_way)), "A unit cutting vines throws away a route through a vine it can cut.")
	TEST_ASSERT(!cleaner.cuts_through(get_turf(boom)), "A unit cutting vines keeps a route through an explosive vine.")

	TEST_ASSERT(cleaner.avoid_live_vines(cleaner.body, get_turf(in_the_way)) & COMPONENT_MOVABLE_BLOCK_PRE_MOVE, "A unit walked onto a vine.")
	TEST_ASSERT_EQUAL(cut.target, in_the_way, "A unit cutting vines does not cut the vine in its way.")
	TEST_ASSERT_EQUAL(cut.interaction_spot(in_the_way), start, "A unit does not cut the vine in its way from where it stands.")
	cut.target = beyond
	cleaner.avoid_live_vines(cleaner.body, get_turf(boom))
	TEST_ASSERT_EQUAL(cut.target, beyond, "A unit swings a blade at an explosive vine in its way.")

	cleaner.current_task = null
	qdel(cut)
	amas_test_defuse_vines(list(boom))

/// A unit whose welder is running dry tops it up at a fuel tank, with the welder off
/datum/unit_test/amas_vine_refuel

/datum/unit_test/amas_vine_refuel/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/engineering/engineer = amas_test_responder(start, /datum/job/station_engineer, /datum/amas_brain/engineering)
	allocated += engineer.body
	for(var/obj/item/weldingtool/carried in engineer.body.get_all_contents())
		qdel(carried)
	var/obj/item/weldingtool/welder = allocate(/obj/item/weldingtool)
	engineer.body.drop_all_held_items()
	TEST_ASSERT(engineer.body.put_in_hands(welder), "The engineer could not hold the welder.")
	welder.reagents.clear_reagents()
	welder.reagents.add_reagent(/datum/reagent/fuel, 2)
	var/obj/structure/reagent_dispensers/fueltank/tank = allocate(/obj/structure/reagent_dispensers/fueltank, locate(start.x + 1, start.y, start.z))
	TEST_ASSERT_EQUAL(amas_thirsty_welder(engineer.body), welder, "A welder with 2 fuel left does not count as running dry.")
	TEST_ASSERT(tank in GLOB.amas.fuel_tanks, "Fuel tanks are not tracked for refills.")
	var/datum/amas_task/refuel_welder/refuel = new(engineer)
	TEST_ASSERT(refuel.needs_job(tank), "A full fuel tank is no use for a dry welder.")
	refuel.target = tank
	refuel.do_job(engineer.body)
	TEST_ASSERT_EQUAL(welder.get_fuel(), welder.max_fuel, "The welder was not filled up at the fuel tank.")
	TEST_ASSERT(!welder.isOn(), "The welder was lit while being filled.")
	TEST_ASSERT_NULL(amas_thirsty_welder(engineer.body), "A full welder still counts as running dry.")
	qdel(refuel)

/// A full list of known vines makes room for one at the edge by dropping one from deep inside the patch
/datum/unit_test/amas_vine_report_room

/datum/unit_test/amas_vine_report_room/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/list/old_reports = SSamas.vine_reports.Copy()
	var/turf/middle = locate(start.x + 2, start.y + 2, start.z)
	var/obj/structure/spacevine/inside = allocate(/obj/structure/spacevine, middle)
	for(var/turf/around as anything in RANGE_TURFS(1, middle))
		if(around != middle)
			allocate(/obj/structure/spacevine, around)
	var/obj/structure/spacevine/edge = allocate(/obj/structure/spacevine, locate(start.x + 4, start.y + 4, start.z))
	TEST_ASSERT(!amas_growth_on_edge(inside), "A vine with vines all round it counts as on the edge.")
	TEST_ASSERT(amas_growth_on_edge(edge), "A vine with free floor beside it does not count as on the edge.")
	SSamas.vine_reports.Cut()
	for(var/i in 1 to 160)
		SSamas.vine_reports += inside
	var/full = length(SSamas.vine_reports)
	TEST_ASSERT(!SSamas.room_for_vine_report(inside), "A full list takes another vine from deep inside the patch.")
	TEST_ASSERT(SSamas.room_for_vine_report(edge), "A full list of vines deep inside the patch has no room for one at the edge.")
	TEST_ASSERT_EQUAL(length(SSamas.vine_reports), full - 1, "Making room did not drop a vine from deep inside the patch.")
	SSamas.vine_reports = old_reports

/// A unit with only a welder notices that a fireproof vine at the edge needs another tool
/datum/unit_test/amas_vine_kit_gap

/datum/unit_test/amas_vine_kit_gap/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/list/old_reports = SSamas.vine_reports.Copy()
	var/datum/amas_brain/engineering/engineer = amas_test_responder(start, /datum/job/station_engineer, /datum/amas_brain/engineering)
	allocated += engineer.body
	var/obj/structure/spacevine/plain = allocate(/obj/structure/spacevine, locate(start.x + 3, start.y, start.z))
	var/obj/structure/spacevine/fireproof = amas_test_mutated_vine(src, locate(start.x + 3, start.y + 3, start.z), /datum/spacevine_mutation/fire_proof)
	var/list/kit = engineer.vine_kit()
	TEST_ASSERT(length(kit), "The engineer has nothing to cut vines with.")
	SSamas.vine_reports = list(plain)
	TEST_ASSERT(!engineer.vine_kit_gap(kit), "A welder counts as the wrong tool for an ordinary vine.")
	SSamas.vine_reports = list(plain, fireproof)
	if(!engineer.vine_tool_for(fireproof, kit))
		TEST_ASSERT(engineer.vine_kit_gap(kit), "A unit with only a welder does not notice it needs another tool for a fireproof vine.")
	SSamas.vine_reports = old_reports
	amas_test_defuse_vines(list(fireproof))

/// Crew facing fireproof vines with only a welder get a kitchen knife out of a dinnerware vendor, and cut with it
/datum/unit_test/amas_vine_knife

/datum/unit_test/amas_vine_knife/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/list/old_reports = SSamas.vine_reports.Copy()
	var/datum/amas_brain/engineering/engineer = amas_test_responder(start, /datum/job/station_engineer, /datum/amas_brain/engineering)
	allocated += engineer.body
	for(var/obj/item/knife/carried in engineer.body.get_all_contents())
		qdel(carried)
	var/obj/structure/spacevine/fireproof = amas_test_mutated_vine(src, locate(start.x + 3, start.y + 3, start.z), /datum/spacevine_mutation/fire_proof)
	var/obj/machinery/vending/dinnerware/vendor = allocate(/obj/machinery/vending/dinnerware, locate(start.x + 1, start.y, start.z))
	SSamas.vine_reports = list(fireproof)
	var/datum/amas_task/vend_vine_tool/vend = new(engineer)
	vend.product = /obj/item/knife/kitchen
	TEST_ASSERT(vend.needs_job(vendor), "A dinnerware vendor with knives in stock is no use against vines.")
	var/datum/data/vending_product/record = amas_vendor_stock(vendor, /obj/item/knife/kitchen)
	var/stock = record.amount
	vend.target = vendor
	vend.do_job(engineer.body)
	TEST_ASSERT_EQUAL(record.amount, stock - 1, "Taking a knife did not come off the vendor's stock.")
	var/obj/item/knife/kitchen/knife = locate() in engineer.body.get_all_contents()
	TEST_ASSERT_NOTNULL(knife, "The engineer did not end up with the knife.")
	TEST_ASSERT_EQUAL(engineer.vine_tool_for(fireproof, engineer.vine_kit()), knife, "The engineer does not cut a fireproof vine with the knife.")
	qdel(vend)
	SSamas.vine_reports = old_reports
	amas_test_defuse_vines(list(fireproof))

/// An officer shooting an explosive vine stands clear of every explosive vine, since one going off sets off the rest
/datum/unit_test/amas_vine_blast_spot

/datum/unit_test/amas_vine_blast_spot/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	for(var/obj/item/gun/carried in officer.body.get_all_contents())
		qdel(carried)
	var/obj/item/gun/energy/laser/laser = allocate(/obj/item/gun/energy/laser)
	officer.body.drop_all_held_items()
	officer.body.put_in_hands(laser)
	var/obj/structure/spacevine/target = amas_test_mutated_vine(src, locate(start.x + 4, start.y + 4, start.z), /datum/spacevine_mutation/explosive)
	var/obj/structure/spacevine/other = amas_test_mutated_vine(src, locate(start.x + 2, start.y + 4, start.z), /datum/spacevine_mutation/explosive)
	var/datum/amas_task/cut_vines/cut = new(officer)
	cut.kit = officer.vine_kit()
	var/turf/spot = cut.interaction_spot(target)
	TEST_ASSERT_NOTNULL(spot, "An officer finds nowhere to shoot an explosive vine from.")
	TEST_ASSERT(!amas_near_explosive_vine(spot), "An officer picked a spot to shoot from right beside another explosive vine.")
	TEST_ASSERT(cut.candidate_cost(target) < get_dist(officer.body, target), "Explosive vines are not put first for a unit that can shoot them.")
	qdel(cut)
	amas_test_defuse_vines(list(target, other))

/// Thorns cut now and then, so a healthy unit keeps cutting thorny vines, and a hurt one leaves them
/datum/unit_test/amas_vine_thorns

/datum/unit_test/amas_vine_thorns/Run()
	var/turf/start = run_loc_floor_bottom_left
	// Automaton frames shrug off thorns, so this one is a plain human, as a cyborg would be
	var/mob/living/carbon/human/consistent/person = allocate(/mob/living/carbon/human/consistent, start)
	var/datum/amas_brain/generic/assistant = new(person, start, null, SSjob.get_job_type(/datum/job/assistant))
	STOP_PROCESSING(SSprocessing, assistant)
	TEST_ASSERT(!assistant.thorn_safe(), "The test assistant is safe from thorns.")
	var/obj/item/knife/kitchen/knife = allocate(/obj/item/knife/kitchen)
	assistant.body.drop_all_held_items()
	assistant.body.put_in_hands(knife)
	var/obj/structure/spacevine/thorny = amas_test_mutated_vine(src, locate(start.x + 2, start.y, start.z), /datum/spacevine_mutation/thorns)
	TEST_ASSERT_EQUAL(assistant.vine_tool_for(thorny, assistant.vine_kit()), knife, "A healthy assistant will not cut a thorny vine.")
	assistant.body.apply_damage(assistant.body.maxHealth * 0.5, BRUTE, spread_damage = TRUE)
	TEST_ASSERT_NULL(assistant.vine_tool_for(thorny, assistant.vine_kit()), "A badly hurt assistant keeps cutting thorny vines.")
	amas_test_defuse_vines(list(thorny))
	qdel(assistant)

/// A conductive vine on a bare cable shocks whoever hits it with metal, so only crew in insulated gloves take a welder to it
/datum/unit_test/amas_vine_live

/datum/unit_test/amas_vine_live/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/person = allocate(/mob/living/carbon/human/consistent, start)
	var/datum/amas_brain/generic/assistant = new(person, start, null, SSjob.get_job_type(/datum/job/assistant))
	STOP_PROCESSING(SSprocessing, assistant)
	var/obj/item/weldingtool/welder = allocate(/obj/item/weldingtool)
	person.put_in_hands(welder)
	welder.welding = TRUE
	var/turf/open/spot = locate(start.x + 2, start.y, start.z)
	var/turf/original = spot.type
	spot = spot.ChangeTurf(/turf/open/floor/plating)
	var/obj/structure/cable/wire = allocate(/obj/structure/cable, spot)
	var/obj/structure/spacevine/live = amas_test_mutated_vine(src, spot, /datum/spacevine_mutation/conductive)
	TEST_ASSERT(amas_vine_live(live), "A conductive vine on a bare cable does not count as live.")
	TEST_ASSERT_NULL(assistant.vine_tool_for(live, assistant.vine_kit()), "An assistant without insulated gloves takes a welder to a live vine.")
	var/list/old_reports = SSamas.vine_reports.Copy()
	SSamas.vine_reports = list(live)
	var/gap = assistant.vine_kit_gap(assistant.vine_kit())
	SSamas.vine_reports = old_reports
	TEST_ASSERT(!gap, "A live vine sends an assistant for a knife, which would shock them too.")
	var/obj/item/clothing/gloves/color/yellow/insulated = allocate(/obj/item/clothing/gloves/color/yellow)
	person.equip_to_slot_or_del(insulated, ITEM_SLOT_GLOVES)
	TEST_ASSERT_EQUAL(assistant.vine_tool_for(live, assistant.vine_kit()), welder, "An assistant in insulated gloves will not weld a live vine.")
	welder.welding = FALSE
	amas_test_defuse_vines(list(live))
	qdel(wire)
	qdel(assistant)
	spot.ChangeTurf(original)

/// A healthy unit cuts a radioactive vine and stops once dosed, and a fireproof edge sends crew to the knife vendor instead of the welder one
/datum/unit_test/amas_vine_radioactive

/datum/unit_test/amas_vine_radioactive/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/person = allocate(/mob/living/carbon/human/consistent, start)
	var/datum/amas_brain/generic/assistant = new(person, start, null, SSjob.get_job_type(/datum/job/assistant))
	STOP_PROCESSING(SSprocessing, assistant)
	var/obj/item/knife/kitchen/knife = allocate(/obj/item/knife/kitchen)
	person.put_in_hands(knife)
	var/obj/structure/spacevine/glowing = amas_test_mutated_vine(src, locate(start.x + 2, start.y, start.z), /datum/spacevine_mutation/radioactive)
	TEST_ASSERT(!assistant.radiation_safe(), "The test assistant is safe from radiation.")
	TEST_ASSERT_EQUAL(assistant.vine_tool_for(glowing, assistant.vine_kit()), knife, "A healthy assistant will not cut a radioactive vine.")
	ADD_TRAIT(person, TRAIT_IRRADIATED, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT_NULL(assistant.vine_tool_for(glowing, assistant.vine_kit()), "An irradiated assistant keeps cutting radioactive vines.")
	REMOVE_TRAIT(person, TRAIT_IRRADIATED, TRAIT_SOURCE_UNIT_TESTS)

	var/obj/structure/spacevine/fireproof = amas_test_mutated_vine(src, locate(start.x + 4, start.y, start.z), /datum/spacevine_mutation/fire_proof)
	var/list/old_reports = SSamas.vine_reports.Copy()
	SSamas.vine_reports = list(fireproof)
	var/fireproof_edge = amas_vine_edge_fireproof()
	SSamas.vine_reports = old_reports
	TEST_ASSERT(fireproof_edge, "A fireproof edge does not count as fireproof.")
	amas_test_defuse_vines(list(glowing, fireproof))
	qdel(assistant)

/// Aggressive vines lash whoever stands where they grow, and they only grow straight out, so crew cut them from a corner
/datum/unit_test/amas_vine_aggressive_corner

/datum/unit_test/amas_vine_aggressive_corner/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/generic/assistant = amas_test_responder(start, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += assistant.body
	var/obj/item/knife/kitchen/knife = allocate(/obj/item/knife/kitchen)
	assistant.body.drop_all_held_items()
	assistant.body.put_in_hands(knife)
	var/obj/structure/spacevine/plain = allocate(/obj/structure/spacevine, locate(start.x + 3, start.y + 3, start.z))
	var/datum/amas_task/cut_vines/cut = new(assistant)
	cut.kit = assistant.vine_kit()
	var/turf/spot = cut.edge_spot(plain)
	TEST_ASSERT(spot && (get_dir(spot, plain) in GLOB.cardinals), "An assistant cuts an ordinary vine from a corner when a side is closer.")
	qdel(plain)
	var/obj/structure/spacevine/aggressive = amas_test_mutated_vine(src, locate(start.x + 3, start.y + 3, start.z), /datum/spacevine_mutation/aggressive_spread)
	spot = cut.edge_spot(aggressive)
	TEST_ASSERT(spot && (get_dir(spot, aggressive) in GLOB.diagonals), "An assistant stands where an aggressive vine can grow into them.")
	qdel(cut)
	amas_test_defuse_vines(list(aggressive))

/// A hardened or fireproof edge sends for weed killer, which kills them whatever they resist, and a toxic edge does not
/datum/unit_test/amas_vine_weed_killer_order

/datum/unit_test/amas_vine_weed_killer_order/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/obj/structure/spacevine/hard = amas_test_mutated_vine(src, locate(start.x + 2, start.y + 2, start.z), /datum/spacevine_mutation/hardened)
	var/obj/structure/spacevine/toxic = amas_test_mutated_vine(src, locate(start.x + 5, start.y + 2, start.z), /datum/spacevine_mutation/hardened)
	for(var/datum/spacevine_mutation/toxicity/poison in GLOB.vine_mutations_list)
		poison.add_mutation_to_vinepiece(toxic)
	var/list/old_reports = SSamas.vine_reports.Copy()
	SSamas.vine_reports = list(hard)
	var/wants_for_hard = amas_vine_edge_wants_spray()
	SSamas.vine_reports = list(toxic)
	var/wants_for_toxic = amas_vine_edge_wants_spray()
	SSamas.vine_reports = old_reports
	TEST_ASSERT(wants_for_hard, "A hardened vine edge does not send for weed killer.")
	TEST_ASSERT(!wants_for_toxic, "A toxic vine edge sends for weed killer, which does nothing to it.")
	var/obj/item/reagent_containers/spray/plantbgone/sprayer = allocate(/obj/item/reagent_containers/spray/plantbgone, start)
	// Only weed killer on the station counts, and some maps run tests off it
	if(is_station_level(start.z))
		TEST_ASSERT(SSamas.loose_weed_killer(), "Weed killer lying on the floor does not count as loose.")
	qdel(sprayer)
	amas_test_defuse_vines(list(hard, toxic))
