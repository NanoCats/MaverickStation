// The Blueshield's choice of sidearm. One or the other, not both.

/obj/item/storage/toolbox/guncase/signature/blueshield
	name = "blueshield's weapon case"
	desc = "A thick gun case in Blueshield blue, with a silver plaque on the lid emblazoned with a shield and the letters D.A.P. in bold."
	icon = 'modular_~maverick/icons/obj/signature_cases.dmi'
	icon_state = "case_blueshield"
	greyscale_config = null
	greyscale_colors = null
	req_access = list(ACCESS_CAPTAIN)
	req_one_access = null
	required_trim = null
	choices = list(
		/datum/signature_choice/blueshield/x02,
		/datum/signature_choice/blueshield/lancer,
	)
	bonus_contents = null
	extra_holdables = list(/obj/item/ammo_box)
	blackbox_id = "blueshield"
	objective_item_type = /datum/objective_item/steal/signature_weapon/blueshield
	unlocked_flavor = "Asset Protection would like a word about which tool suits the job."
	held_flavor = null

/datum/signature_choice/blueshield/x02
	name = "X-02 Energy Revolver"
	blurb = "A self-charging energy revolver with a disabler and a hellfire laser. Heavy enough to crack a skull when the cell runs dry."
	item_path = /obj/item/gun/energy/e_gun/blueshield

/datum/signature_choice/blueshield/lancer
	name = "NT22-HCS-MP 'Lancer'"
	blurb = "A battery-fed .22HL submachine gun, with a less-than-lethal magazine, a lethal one, a suppressor, and a note from a friend."
	item_path = /obj/item/gun/ballistic/automatic/ntmp5
	extras = list(
		/obj/item/ammo_box/magazine/recharge/ntmp5 = 1,
		/obj/item/ammo_box/magazine/recharge/ntmp5/laser = 1,
		/obj/item/suppressor = 1,
		/obj/item/paper/fluff/ntmp5_message = 1,
	)

/datum/objective_item/steal/signature_weapon/blueshield
	name = "the blueshield's signature weapon case"
	targetitem = /obj/item/storage/toolbox/guncase/signature/blueshield
	owner_title = "the blueshield's"
	excludefromjob = list(JOB_BLUESHIELD)
	item_owner = list(JOB_BLUESHIELD)
	difficulty = 4
	steal_hint = "A blue gun case found in the Blueshield's locker. Once opened, the weapon they chose from it, which rarely leaves their side."
