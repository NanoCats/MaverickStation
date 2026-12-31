// Frontier design disks. Cargo buys one, science uploads it at an R&D console,
// and its colony designs (Skyrat's) show up in the engineering or service lathes.
// The heat pump stays off these disks on purpose.

/obj/item/disk/design_disk/frontier
	name = "frontier design disk"
	desc = "An orange Akh Frontier design disk. Upload it at an R&D console to add its colony designs to the department lathes."
	icon = 'modular_~maverick/icons/obj/devices/frontier_disk.dmi'
	icon_state = "frontier_disk"
	sticker_icon_state = null

// The orange disk has its own label, so the floppy colour skins and stickers do not apply.
/obj/item/disk/design_disk/frontier/setup_reskins()
	return

/obj/item/disk/design_disk/frontier/construction
	name = "frontier construction design disk"
	desc = "An orange Akh Frontier design disk with prefab airlocks, shutters, floors and paneling. Upload it at an R&D console to add them to the engineering lathes."
	icon_state = "frontier_disk_construction"
	blueprints = list(
		/datum/design/prefab_airlock_kit,
		/datum/design/prefab_manual_airlock_kit,
		/datum/design/prefab_shutters_kit,
		/datum/design/prefab_floor_tile,
		/datum/design/prefab_cat_floor_tile,
		/datum/design/colony_fab_plastic_wall_panel,
	)

/obj/item/disk/design_disk/frontier/kitchen
	name = "frontier kitchen design disk"
	desc = "An orange Akh Frontier design disk with the frontier range, griddle, microwave and soup pot. Upload it at an R&D console to add them to the service lathes."
	icon_state = "frontier_disk_kitchen"
	blueprints = list(
		/datum/design/frontier_range,
		/datum/design/tabletop_griddle,
		/datum/design/macrowave,
		/datum/design/colony_soup_pot,
	)

/obj/item/disk/design_disk/frontier/power
	name = "frontier power design disk"
	desc = "An orange Akh Frontier design disk with solar panels, a tracker, batteries, the wind turbine and the Stirling generator. Upload it at an R&D console to add them to the engineering lathes."
	icon_state = "frontier_disk_power"
	blueprints = list(
		/datum/design/flatpack_solar_panel,
		/datum/design/flatpack_solar_tracker,
		/datum/design/flatpack_power_storage,
		/datum/design/flatpack_power_storage_large,
		/datum/design/flatpack_turbine_team_fortress_two,
		/datum/design/flatpack_bootleg_teg,
	)

// Bubber's frontier tools disk gets the orange disk too.
/obj/item/disk/design_disk/frontier_tools_disk
	icon = 'modular_~maverick/icons/obj/devices/frontier_disk.dmi'
	icon_state = "frontier_disk"
	sticker_icon_state = null

/obj/item/disk/design_disk/frontier_tools_disk/setup_reskins()
	return

// These designs were RCF only. A protolathe build type lets a department lathe print them
// once a disk puts them in the station's research. They stay off the lathes until then.

/datum/design/prefab_airlock_kit
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/prefab_manual_airlock_kit
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/prefab_shutters_kit
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/prefab_floor_tile
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/prefab_cat_floor_tile
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/colony_fab_plastic_wall_panel
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/frontier_range
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_SERVICE

/datum/design/tabletop_griddle
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_SERVICE

/datum/design/macrowave
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_SERVICE

/datum/design/colony_soup_pot
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_SERVICE

/datum/design/flatpack_solar_panel
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/flatpack_solar_tracker
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/flatpack_power_storage
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/flatpack_power_storage_large
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/flatpack_turbine_team_fortress_two
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/datum/design/flatpack_bootleg_teg
	build_type = COLONY_FABRICATOR | PROTOLATHE
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING
