// Cargo packs for the Frontier gear. The colony gear inside is Skyrat's.

/datum/supply_pack/engineering/colony_starter
	crate_type = /obj/structure/closet/crate/frontier

/datum/supply_pack/service/frontier_kitchen
	crate_type = /obj/structure/closet/crate/frontier

/datum/supply_pack/engineering/frontier_essentials
	name = "Frontier Essentials"
	desc = "The everyday kit of a frontier colonist: a radio headset, a mining satchel, a survival knife, a soup pot and a field multitool."
	cost = CARGO_CRATE_VALUE * 2
	contains = list(
		/obj/item/radio/headset/headset_frontier_colonist,
		/obj/item/storage/bag/ore,
		/obj/item/knife/combat/survival,
		/obj/item/reagent_containers/cup/soup_pot,
		/obj/item/multitool/colony,
	)
	crate_name = "frontier essentials crate"
	crate_type = /obj/structure/closet/crate/frontier

/datum/supply_pack/company_import/akh_frontier/basic/field_kit
	item_type = /obj/item/storage/toolbox/frontier/full
	name = "Frontier Field Kit"
	desc = "A field kit with every Akh Frontier colony tool and a cable coil, for a little less than buying the tools one by one."
	cost = PAYCHECK_CREW * 18 // The five tools cost 18 crew paychecks and a command one separately

/datum/supply_pack/company_import/akh_frontier/deployables/solar_kit
	name = "Frontier Solar Kit"
	desc = "Four flat-packed solar panels, a solar tracker, a stationary battery and a cable coil, for a little less than the parts."
	cost = PAYCHECK_CREW * 6 // The parts cost 7 crew paychecks separately
	contains = list(
		/obj/item/flatpacked_machine/solar,
		/obj/item/flatpacked_machine/solar,
		/obj/item/flatpacked_machine/solar,
		/obj/item/flatpacked_machine/solar,
		/obj/item/flatpacked_machine/solar_tracker,
		/obj/item/flatpacked_machine/station_battery,
		/obj/item/stack/cable_coil,
	)

/datum/supply_pack/company_import/akh_frontier/design_disks
	cost = PAYCHECK_COMMAND * 4

/datum/supply_pack/company_import/akh_frontier/design_disks/construction
	item_type = /obj/item/disk/design_disk/frontier/construction

/datum/supply_pack/company_import/akh_frontier/design_disks/kitchen
	item_type = /obj/item/disk/design_disk/frontier/kitchen

/datum/supply_pack/company_import/akh_frontier/design_disks/power
	item_type = /obj/item/disk/design_disk/frontier/power
