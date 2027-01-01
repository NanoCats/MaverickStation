/**
 * The Emergency Response Roboticist (Aeri, Dec 31): a role that would be out of place on TG or Bubber.
 *
 * A normal responsory MODsuit with its stripe in Robotics purple, a Robotics Response Officer ID, and a kit for putting
 * synthetics, cyborgs and AMAS units back on their feet. It rides with the responsory ERTs (TG's Code Blue, Amber and
 * Red templates and AMAS's five-star response team) and with AMAS relief squads. MaxTac never brings one.
 *
 * The responsory MODsuit, its insignia module, the ERT outfit, ID card, trim, job and antagonist types are TG's. The
 * roboticist subtypes of each are Maverick's. The arc welding tool and the premium robotic repair kit are Skyrat's.
 */

/obj/item/mod/module/insignia/roboticist
	color = MAVERICK_COLOR_ROBOTICS_PURPLE

/obj/item/mod/control/pre_equipped/responsory/roboticist
	insignia_type = /obj/item/mod/module/insignia/roboticist
	// Hauling a casualty to Robotics, like the medic's suit, plus a health analyzer and a surgical processor for the
	// repair surgeries. These fill the suit to its complexity limit.
	additional_modules = list(/obj/item/mod/module/quick_carry, /obj/item/mod/module/health_analyzer, /obj/item/mod/module/surgical_processor)

/datum/id_trim/centcom/ert/roboticist
	assignment = JOB_ERT_ROBOTICIST
	trim_state = "trim_roboticist"
	subdepartment_color = MAVERICK_COLOR_ROBOTICS_PURPLE
	sechud_icon_state = SECHUD_ROBOTICIST
	big_pointer = FALSE

/datum/id_trim/centcom/ert/roboticist/New()
	. = ..()
	access = list(ACCESS_CENT_GENERAL, ACCESS_CENT_SPECOPS, ACCESS_CENT_LIVING) | (SSid_access.get_region_access_list(list(REGION_ALL_STATION)) - ACCESS_CHANGE_IDS)

/obj/item/card/id/advanced/centcom/ert/roboticist
	registered_name = JOB_ERT_ROBOTICIST
	trim = /datum/id_trim/centcom/ert/roboticist

/datum/job/ert/roboticist
	title = JOB_ERT_ROBOTICIST
	tgui_icon = /datum/job/roboticist::tgui_icon

/**
 * The kit Aeri listed, reworked after she played one (Dec 31): a rapid part exchange device (the bluespace RPED,
 * stocked with glass, plasteel and cable), a black toolbelt with power tools, an electrical welder, an RCD with every
 * upgrade and a field multitool, cable, replacement cells (the BRPED carries ten), synthetic repair supplies (the premium robotic repair kit),
 * cyborg upgrade modules (the emergency reboot board and a self-repair module), a defensive sidearm (a Wespe in
 * Nanotrasen colours, with three spare magazines), a crew monitor, and the purple MODsuit with a health analyzer and a
 * surgical processor. The folded field repair bench is for when Robotics is gone.
 */
/datum/outfit/centcom/ert/roboticist
	name = "ERT Roboticist"

	id = /obj/item/card/id/advanced/centcom/ert/roboticist
	back = /obj/item/mod/control/pre_equipped/responsory/roboticist
	box = /obj/item/storage/box/survival/centcom
	backpack_contents = list(
		/obj/item/storage/part_replacer/bluespace/tier3/ert_roboticist = 1,
		/obj/item/storage/medkit/robotic_repair/preemo/stocked = 1,
		/obj/item/gun/ballistic/automatic/pistol/sol/nanotrasen_ert = 1,
		/obj/item/ammo_box/magazine/c35sol_pistol = 2,
		/obj/item/borg_restart_board = 1,
		/obj/item/borg/upgrade/selfrepair = 1,
		/obj/item/flatpacked_machine/field_repair_bench = 1,
		/obj/item/extinguisher/mini = 1,
	)
	belt = /obj/item/storage/belt/utility/ert_roboticist
	// Diagnostic HUD sunglasses: machine health and cell charge at a glance, which is the job, plus flash protection
	glasses = /obj/item/clothing/glasses/hud/diagnostic/sunglasses
	l_pocket = /obj/item/sensor_device
	r_pocket = /obj/item/ammo_box/magazine/c35sol_pistol
	additional_radio = /obj/item/encryptionkey/headset_sci

/// Robotics purple on charcoal, for the roboticist's tools. The colours are suggestions: Aeri tweaks freely.
#define ERT_ROBOTICIST_RCD_COLORS "#5E6273#9C4FD8#4A4D5C#C9A6FF"
#define ERT_ROBOTICIST_MULTITOOL_COLORS "#9C4FD8#4A4D5C#C9A6FF"

/// TG's toolbelt in black (toolbelt_colours.dm), with tools for rebuilding as well as repairing
/obj/item/storage/belt/utility/ert_roboticist
	name = "response toolbelt"
	desc = "A toolbelt for Nanotrasen emergency response staff, loaded for rebuilding what the emergency broke."
	icon = 'modular_~maverick/icons/obj/clothing/toolbelts.dmi'
	worn_icon = 'modular_~maverick/icons/mob/clothing/toolbelts.dmi'
	lefthand_file = 'modular_~maverick/icons/mob/inhands/toolbelts_lefthand.dmi'
	righthand_file = 'modular_~maverick/icons/mob/inhands/toolbelts_righthand.dmi'
	icon_state = "utility_black"
	inhand_icon_state = "utility_black"
	worn_icon_state = "utility_black"
	toolbelt_colour = "Black"
	preload = FALSE

/obj/item/storage/belt/utility/ert_roboticist/PopulateContents()
	new /obj/item/screwdriver/power(src)
	new /obj/item/crowbar/power(src)
	// Engineering's black and yellow electric welder, not the science purple one (Aeri, Jan 1). It comes from PR #224,
	// looked up by name so this belt still builds before that PR merges. Use the path directly once it does.
	var/welder_type = text2path("/obj/item/weldingtool/electric/engineering") || /obj/item/weldingtool/electric
	new welder_type(src)
	new /obj/item/multitool/colony/ert_roboticist(src)
	new /obj/item/construction/rcd/loaded/upgraded/ert_roboticist(src)
	new /obj/item/stack/cable_coil(src)
	new /obj/item/holosign_creator/atmos(src)

/obj/item/construction/rcd/loaded/upgraded/ert_roboticist
	greyscale_colors = ERT_ROBOTICIST_RCD_COLORS

/obj/item/multitool/colony/ert_roboticist
	greyscale_colors = ERT_ROBOTICIST_MULTITOOL_COLORS

#undef ERT_ROBOTICIST_RCD_COLORS
#undef ERT_ROBOTICIST_MULTITOOL_COLORS

/// The bluespace RPED, with the stacks it can carry for machine work: glass, plasteel and cable
/obj/item/storage/part_replacer/bluespace/tier3/ert_roboticist

/obj/item/storage/part_replacer/bluespace/tier3/ert_roboticist/PopulateContents()
	. = ..()
	new /obj/item/stack/sheet/glass(src, 30)
	new /obj/item/stack/sheet/plasteel(src, 30)
	new /obj/item/stack/cable_coil(src, 30)

/// The red alert version comes with the SWAT mask the other high alert responders wear
/datum/outfit/centcom/ert/roboticist/alert
	name = "ERT Roboticist - High Alert"
	mask = /obj/item/clothing/mask/gas/sechailer/swat

/datum/antagonist/ert/roboticist
	role = "Roboticist"
	outfit = /datum/outfit/centcom/ert/roboticist
	ert_job_path = /datum/job/ert/roboticist

/datum/antagonist/ert/roboticist/red
	outfit = /datum/outfit/centcom/ert/roboticist/alert

// The responsory ERT templates can send a roboticist. Roles are handed out in list order, so a squad of five gets one.
/datum/ert/blue/New()
	. = ..()
	roles = roles + /datum/antagonist/ert/roboticist

/datum/ert/amber/New()
	. = ..()
	roles = roles + /datum/antagonist/ert/roboticist

/datum/ert/red/New()
	. = ..()
	roles = roles + /datum/antagonist/ert/roboticist/red

/// A squad of roboticists under an ERT commander, for when the casualties are machines
/datum/ert/robotics
	opendoors = FALSE
	teamsize = 4
	enforce_human = FALSE
	roles = list(/datum/antagonist/ert/roboticist)
	rename_team = "Robotics Response Team"
	code = "Violet"
	mission = "Repair the station's synthetic crew, cyborgs and AMAS units, and get Robotics working again."
	polldesc = "a Nanotrasen robotics response team"
