/// Engineering's advanced welder: Skyrat's electrical welding tool in black and yellow, printable at the engineering lathe.
/// The CE belt and borg versions keep Skyrat's speed. This one matches the experimental welder, which science keeps.
/obj/item/weldingtool/electric/engineering
	desc = "An electrical welding tool in Engineering colours. It welds with an electric arc instead of fuel, so it runs off its power cell. The flame seems almost cold."
	// Painted at the default colours so spawn menus show the real welder without a generated map icon.
	// NO_NEW_GAGS_PREVIEW_1 below keeps it out of icons/map_icons, like the colony arc welder.
	icon = 'modular_~maverick/icons/obj/tools/elwelder_preview.dmi'
	icon_state = "elwelder"
	post_init_icon_state = "elwelder"
	greyscale_config = /datum/greyscale_config/elwelder
	greyscale_colors = "#F2C12E#3A3A3A#45B6FE"
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1
	toolspeed = 0.5
	has_cell_overlays = FALSE
	custom_materials = list(
		/datum/material/iron = HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT * 5,
		/datum/material/plasma = HALF_SHEET_MATERIAL_AMOUNT * 1.5,
		/datum/material/uranium = SMALL_MATERIAL_AMOUNT * 2,
	)

/obj/item/weldingtool/electric/engineering/Initialize(mapload)
	. = ..()
	// The cell overlay is drawn from the current icon, so it survives a recolour
	AddElement(/datum/element/cell_overlay, "elwelder_cell")
	AddElement(/datum/element/gags_recolorable)

/obj/item/weldingtool/electric/engineering/update_greyscale()
	. = ..()
	update_appearance(UPDATE_OVERLAYS)

/datum/greyscale_config/elwelder
	name = "Electrical Welding Tool"
	icon_file = 'modular_~maverick/icons/obj/tools/elwelder_gags.dmi'
	json_config = 'modular_~maverick/code/datums/greyscale/json_configs/elwelder_gags.json'

/datum/design/elwelder_engineering
	name = "Electrical Welding Tool"
	desc = "An electrical welding tool in Engineering colours. It runs off a power cell instead of fuel."
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(
		/datum/material/iron = HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT * 5,
		/datum/material/plasma = HALF_SHEET_MATERIAL_AMOUNT * 1.5,
		/datum/material/uranium = SMALL_MATERIAL_AMOUNT * 2,
	)
	build_path = /obj/item/weldingtool/electric/engineering
	category = list(
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_ENGINEERING_ADVANCED
	)
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

// Science keeps the experimental welder. Engineering prints the electrical one instead.
/datum/design/exwelder
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/techweb_node/exp_tools/New()
	unlocked_designs += /datum/design/elwelder_engineering
	. = ..()
