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
	// For hauling a casualty to Robotics, like the medic's suit
	additional_modules = /obj/item/mod/module/quick_carry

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
 * The kit Aeri listed: a rapid part exchange device (the bluespace RPED), the arc welding tool, cable, replacement cells,
 * a high-capacity engineering toolset (the power tools belt), synthetic repair supplies (the premium robotic repair kit,
 * which carries thirty lengths of cable), cyborg upgrade modules (the emergency reboot board and a self-repair module),
 * a defensive sidearm (a Wespe, Maverick security's own pistol) and the purple MODsuit. The folded field repair bench
 * is for when Robotics is gone.
 */
/datum/outfit/centcom/ert/roboticist
	name = "ERT Roboticist"

	id = /obj/item/card/id/advanced/centcom/ert/roboticist
	back = /obj/item/mod/control/pre_equipped/responsory/roboticist
	box = /obj/item/storage/box/survival/centcom
	backpack_contents = list(
		/obj/item/storage/part_replacer/bluespace/tier3 = 1,
		/obj/item/storage/medkit/robotic_repair/preemo/stocked = 1,
		/obj/item/gun/ballistic/automatic/pistol/sol = 1,
		/obj/item/stock_parts/power_store/cell/hyper = 2,
		/obj/item/borg_restart_board = 1,
		/obj/item/borg/upgrade/selfrepair = 1,
		/obj/item/flatpacked_machine/field_repair_bench = 1,
	)
	belt = /obj/item/storage/belt/utility/full/powertools
	// Diagnostic HUD sunglasses: machine health and cell charge at a glance, which is the job, plus flash protection
	glasses = /obj/item/clothing/glasses/hud/diagnostic/sunglasses
	l_pocket = /obj/item/weldingtool/electric/arc_welder
	r_pocket = /obj/item/ammo_box/magazine/c35sol_pistol
	additional_radio = /obj/item/encryptionkey/headset_sci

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
