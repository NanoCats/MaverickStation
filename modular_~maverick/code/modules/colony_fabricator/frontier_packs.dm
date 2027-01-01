// Cargo packs for the Frontier gear. The colony gear inside is Skyrat's.

/datum/supply_pack/engineering/colony_starter
	crate_type = /obj/structure/closet/crate/frontier
	cost = CARGO_CRATE_VALUE * 39 // Skyrat's 35, plus the field kit at its own crate's price less the crate

// A full field kit rides along, so the colonists have the tools to build what the kit unpacks
/datum/supply_pack/engineering/colony_starter/New()
	contains += /obj/item/storage/toolbox/frontier/full
	return ..()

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

/datum/supply_pack/company_import/akh_frontier/design_disks
	cost = PAYCHECK_COMMAND * 4

/datum/supply_pack/company_import/akh_frontier/design_disks/construction
	item_type = /obj/item/disk/design_disk/frontier/construction

/datum/supply_pack/company_import/akh_frontier/design_disks/kitchen
	item_type = /obj/item/disk/design_disk/frontier/kitchen

/datum/supply_pack/company_import/akh_frontier/design_disks/power
	item_type = /obj/item/disk/design_disk/frontier/power

// Crate versions, so the engineering order console and department budgets can buy them.
// The imports above stay for private buyers.

/datum/supply_pack/engineering/frontier_field_kit
	name = "Frontier Field Kit Crate"
	desc = "One Frontier field kit with every Akh Frontier colony tool and a cable coil."
	cost = CARGO_CRATE_VALUE * 5
	contains = list(/obj/item/storage/toolbox/frontier/full)
	crate_name = "frontier field kit crate"
	crate_type = /obj/structure/closet/crate/frontier

/datum/supply_pack/engineering/frontier_solar_kit
	name = "Frontier Solar Kit"
	desc = "Twenty one flat-packed solar panels, a flat-packed tracker, a solar control circuit board and cable, enough for a moderate solar array. The panels unfold ready to wire, no glass or assembly needed."
	cost = CARGO_CRATE_VALUE * 10 // The DIY solar crate is 8 crate values, and these panels skip the glass and the building
	contains = list(
		/obj/item/flatpacked_machine/solar = 21,
		/obj/item/flatpacked_machine/solar_tracker,
		/obj/item/circuitboard/computer/solar_control,
		/obj/item/stack/cable_coil = 2,
		/obj/item/paper/guides/jobs/engi/solars,
	)
	crate_name = "frontier solar kit crate"
	crate_type = /obj/structure/closet/crate/frontier

/datum/supply_pack/engineering/frontier_design_disks
	name = "Frontier Design Disk Crate"
	desc = "The Construction, Kitchen and Power frontier design disks. Upload them at an R&D console to add their colony designs to the department lathes."
	cost = PAYCHECK_COMMAND * 12
	contains = list(
		/obj/item/disk/design_disk/frontier/construction,
		/obj/item/disk/design_disk/frontier/kitchen,
		/obj/item/disk/design_disk/frontier/power,
	)
	crate_name = "frontier design disk crate"
	crate_type = /obj/structure/closet/crate/frontier
