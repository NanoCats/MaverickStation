/// The full field kit holds every colony tool and the cable coil, and the empty one takes each tool back
/datum/unit_test/frontier_field_kit

/datum/unit_test/frontier_field_kit/Run()
	var/static/list/kit_contents = list(
		/obj/item/screwdriver/omni_drill,
		/obj/item/crowbar/large/colony_prybar,
		/obj/item/weldingtool/electric/arc_welder,
		/obj/item/pickaxe/drill/compact,
		/obj/item/multitool/colony,
		/obj/item/stack/cable_coil,
	)
	var/obj/item/storage/toolbox/frontier/full/full_kit = allocate(/obj/item/storage/toolbox/frontier/full)
	for(var/tool_type in kit_contents)
		TEST_ASSERT(locate(tool_type) in full_kit, "The full frontier field kit is missing [tool_type].")

	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/storage/toolbox/frontier/empty_kit = allocate(/obj/item/storage/toolbox/frontier)
	for(var/tool_type in kit_contents)
		var/obj/item/tool = allocate(tool_type)
		TEST_ASSERT(empty_kit.atom_storage.attempt_insert(tool, user, messages = FALSE), "An empty frontier field kit refused [tool_type].")
	TEST_ASSERT_EQUAL(length(empty_kit.contents), length(kit_contents), "The empty field kit did not end up holding every colony tool.")

	var/datum/design/kit_design = SSresearch.techweb_designs[/datum/design/frontier_field_kit]
	TEST_ASSERT(kit_design, "The RCF has no field kit design.")
	TEST_ASSERT(kit_design.build_type & COLONY_FABRICATOR, "The field kit design is not printable on the RCF.")

/// Every frontier crate and field kit icon state that code asks for exists
/datum/unit_test/frontier_gear_icons

/datum/unit_test/frontier_gear_icons/Run()
	for(var/state in list("frontier_crate", "frontier_crateopen", "securecrater", "securecrateg", "securecrateemag", "securecratesparks", "manifest", "welded"))
		TEST_ASSERT(icon_exists(/obj/structure/closet/crate/frontier::icon, state), "The frontier crate icon has no [state] state.")
	for(var/state in list("frontier_toolbox", "frontier_toolbox_open"))
		TEST_ASSERT(icon_exists(/obj/item/storage/toolbox/frontier::icon, state), "The field kit icon has no [state] state.")
	TEST_ASSERT(icon_exists(/obj/item/storage/toolbox/frontier::lefthand_file, "frontier_toolbox"), "The field kit has no left hand sprite.")
	TEST_ASSERT(icon_exists(/obj/item/storage/toolbox/frontier::righthand_file, "frontier_toolbox"), "The field kit has no right hand sprite.")
	TEST_ASSERT_EQUAL(/datum/supply_pack/engineering/colony_starter::crate_type, /obj/structure/closet/crate/frontier, "The colonization kit does not ship in a frontier crate.")
	for(var/datum/supply_pack/pack_type as anything in list(
		/datum/supply_pack/service/frontier_kitchen,
		/datum/supply_pack/engineering/frontier_essentials,
		/datum/supply_pack/engineering/frontier_field_kit,
		/datum/supply_pack/engineering/frontier_solar_kit,
		/datum/supply_pack/engineering/frontier_design_disks,
	))
		TEST_ASSERT_EQUAL(pack_type::crate_type, /obj/structure/closet/crate/frontier, "[pack_type] does not ship in a frontier crate.")

/// The Frontier crate packs show on the engineering order console, which only lists crates in engineering's cargo groups
/datum/unit_test/frontier_department_orders

/datum/unit_test/frontier_department_orders/Run()
	var/datum/job_department/engineering = SSjob.get_department_type(/datum/job_department/engineering)
	TEST_ASSERT(engineering, "No engineering department to check against.")
	for(var/pack_type in list(
		/datum/supply_pack/engineering/colony_starter,
		/datum/supply_pack/engineering/frontier_essentials,
		/datum/supply_pack/engineering/frontier_field_kit,
		/datum/supply_pack/engineering/frontier_solar_kit,
		/datum/supply_pack/engineering/frontier_design_disks,
	))
		var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_type]
		TEST_ASSERT(pack, "[pack_type] is not a live supply pack.")
		TEST_ASSERT(pack.group in engineering.associated_cargo_groups, "[pack_type] is in the [pack.group] group, which the engineering order console does not show.")
		TEST_ASSERT(!(pack.order_flags & (ORDER_INVISIBLE | ORDER_GOODY | ORDER_NOT_DEPARTMENTAL)), "[pack_type] is hidden from department ordering.")

/// The first ID swiped claims the field kit, a stranger's ID cannot open it, and an emag fries the lock
/datum/unit_test/frontier_field_kit_lock

/datum/unit_test/frontier_field_kit_lock/Run()
	var/mob/living/carbon/human/consistent/owner = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/storage/toolbox/frontier/kit = allocate(/obj/item/storage/toolbox/frontier)
	var/obj/item/card/id/advanced/owner_card = allocate(/obj/item/card/id/advanced)
	owner_card.registered_name = "Kat Blu"
	var/obj/item/card/id/advanced/stranger_card = allocate(/obj/item/card/id/advanced)
	stranger_card.registered_name = "Someone Else"

	TEST_ASSERT(!kit.atom_storage.locked, "A fresh field kit starts locked.")
	owner_card.melee_attack_chain(owner, kit)
	TEST_ASSERT_EQUAL(kit.owner_name, "Kat Blu", "The first ID swiped did not claim the field kit.")
	TEST_ASSERT(kit.atom_storage.locked, "Claiming the field kit did not lock it.")

	stranger_card.melee_attack_chain(owner, kit)
	TEST_ASSERT(kit.atom_storage.locked, "A stranger's ID unlocked a claimed field kit.")
	TEST_ASSERT_EQUAL(kit.owner_name, "Kat Blu", "A stranger's ID took over a claimed field kit.")

	owner_card.melee_attack_chain(owner, kit)
	TEST_ASSERT(!kit.atom_storage.locked, "The owner's ID did not unlock the field kit.")
	owner_card.melee_attack_chain(owner, kit)
	TEST_ASSERT(kit.atom_storage.locked, "The owner's ID did not lock the field kit again.")

	var/obj/item/card/emag/emag = allocate(/obj/item/card/emag)
	TEST_ASSERT(kit.emag_act(owner, emag), "Emagging a locked field kit did nothing.")
	TEST_ASSERT(!kit.atom_storage.locked, "An emagged field kit is still locked.")
	owner_card.melee_attack_chain(owner, kit)
	TEST_ASSERT(!kit.atom_storage.locked, "The owner relocked a field kit with a fried lock.")

/// Each frontier disk carries lathe-printable designs for its department and keeps the heat pump off
/datum/unit_test/frontier_design_disks

/datum/unit_test/frontier_design_disks/Run()
	var/list/disk_departments = list(
		/obj/item/disk/design_disk/frontier/construction = DEPARTMENT_BITFLAG_ENGINEERING,
		/obj/item/disk/design_disk/frontier/kitchen = DEPARTMENT_BITFLAG_SERVICE,
		/obj/item/disk/design_disk/frontier/power = DEPARTMENT_BITFLAG_ENGINEERING,
	)
	for(var/disk_type in disk_departments)
		var/obj/item/disk/design_disk/frontier/disk = allocate(disk_type)
		TEST_ASSERT(length(disk.blueprints), "[disk_type] has no designs.")
		TEST_ASSERT(icon_exists(disk.icon, disk.icon_state), "[disk_type] has no [disk.icon_state] sprite.")
		TEST_ASSERT_NULL(disk.sticker_icon_state, "[disk_type] asks for a floppy sticker its icon does not have.")
		TEST_ASSERT(!(/datum/design/heat_pump in disk.blueprints), "[disk_type] carries the heat pump.")
		for(var/design_path in disk.blueprints)
			var/datum/design/design = SSresearch.techweb_designs[design_path]
			TEST_ASSERT(design, "[disk_type] lists [design_path], which is not a design.")
			TEST_ASSERT(design.build_type & PROTOLATHE, "[design_path] on [disk_type] cannot be printed on a lathe.")
			TEST_ASSERT(design.build_type & COLONY_FABRICATOR, "[design_path] on [disk_type] fell off the RCF.")
			TEST_ASSERT(design.departmental_flags & disk_departments[disk_type], "[design_path] on [disk_type] does not show in its department's lathe.")

/// A frontier crate's lock light is red while a department delivery lock holds it shut, and green otherwise
/datum/unit_test/frontier_crate_lock_light

/datum/unit_test/frontier_crate_lock_light/Run()
	var/obj/structure/closet/crate/frontier/crate = allocate(/obj/structure/closet/crate/frontier)
	TEST_ASSERT(("securecrateg" in crate.closet_update_overlays(list())), "A plain frontier crate does not show a green light.")
	var/area/here = get_area(crate)
	var/goal = here.type == /area/station/engineering/main ? /area/station/engineering/lobby : /area/station/engineering/main
	crate.AddElement(/datum/element/deliver_first, goal, 0)
	var/list/locked_overlays = crate.closet_update_overlays(list())
	TEST_ASSERT(("securecrater" in locked_overlays), "A delivery locked frontier crate does not show a red light.")
	TEST_ASSERT(!("securecrateg" in locked_overlays), "A delivery locked frontier crate still shows a green light.")
	crate.RemoveElement(/datum/element/deliver_first, goal, 0)

/// The colonization kit comes with a full field kit
/datum/unit_test/frontier_colony_starter_tools

/datum/unit_test/frontier_colony_starter_tools/Run()
	var/datum/supply_pack/engineering/colony_starter/pack = new
	TEST_ASSERT((/obj/item/storage/toolbox/frontier/full in pack.contains), "The colonization kit has no field kit.")
	qdel(pack)
