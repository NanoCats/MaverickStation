// The consultant's case. Same four options it has always had, now in a case that stays a case.

/// How many spare speed loaders The Verdict comes packed with
#define VERDICT_SPARE_LOADERS 2

/obj/item/storage/toolbox/guncase/signature/nanotrasen_consultant
	name = "consultant's weapon case"
	desc = "A large weapon case in Central Command green, with gold latches and a gold \"N\" on the lid. It looks like it has never once been carried by its owner."
	icon = 'modular_~maverick/icons/obj/signature_cases.dmi'
	icon_state = "case_consultant"
	greyscale_config = null
	greyscale_colors = null
	req_access = list(ACCESS_CENT_GENERAL)
	req_one_access = null
	required_trim = null
	choices = list(
		/datum/signature_choice/nanotrasen_consultant/commander_sabre,
		/datum/signature_choice/nanotrasen_consultant/admiral_sabre,
		/datum/signature_choice/nanotrasen_consultant/mini_egun,
		/datum/signature_choice/nanotrasen_consultant/verdict,
	)
	bonus_contents = null
	extra_holdables = list(/obj/item/ammo_box)
	blackbox_id = "nanotrasen_consultant"
	objective_item_type = /datum/objective_item/steal/signature_weapon/nanotrasen_consultant
	unlocked_flavor = "Every option in here is a statement. Choose the one you want to make."
	held_flavor = null

/datum/signature_choice/nanotrasen_consultant/commander_sabre
	name = "Commander's Sabre Replica"
	blurb = "A beautiful sabre, coming with a green leather sheath, fashioned after those granted to the Centcom Commanders. A status symbol for the true bureaucrat. For when the sword is mightier than the pen."
	item_path = /obj/item/storage/belt/sheath/sabre/ntc_commander
	signature_path = /obj/item/melee/sabre/ntc

/datum/signature_choice/nanotrasen_consultant/admiral_sabre
	name = "Admiral's Sabre Replica"
	blurb = "A beautiful sabre, coming with a black leather sheath, fashioned after those granted to Nanotrasen Admirals. A status symbol for the true bureaucrat. For when the sword is mightier than the pen."
	item_path = /obj/item/storage/belt/sheath/sabre/ntc_admiral
	signature_path = /obj/item/melee/sabre/ntc

/datum/signature_choice/nanotrasen_consultant/mini_egun
	name = "Miniature Energy Gun"
	blurb = "The classic, the mini e-gun. Fits in your pocket, has a disabler and a lethal mode, and includes a flashlight. Perfect for the consultant who doesn't want to draw too much attention to themselves, but still wants to be prepared for anything."
	item_path = /obj/item/gun/energy/e_gun/mini

/datum/signature_choice/nanotrasen_consultant/verdict
	name = "The Verdict"
	blurb = "The Verdict, a weapon reminiscent of the other Nanotrasen Armories revolvers. It's similar to the all-slavic Unica, but with a lovely nickel polish. It is, however, much weaker and lighter than one, and uses a unique .32 caliber. Comes with a holster. Now all you're missing is a fat cigar."
	item_path = /obj/item/storage/belt/holster/consultant
	signature_path = /obj/item/gun/ballistic/revolver/consultant
	preview_path = /obj/item/gun/ballistic/revolver/consultant
	// .32 is a calibre nobody else on the station stocks, so the case has to carry its own supply
	extras = list(
		/obj/item/ammo_box/speedloader/c38/c32 = VERDICT_SPARE_LOADERS,
		/obj/item/ammo_box/c38/c32 = 1,
	)

/datum/objective_item/steal/signature_weapon/nanotrasen_consultant
	name = "the consultant's signature weapon case"
	targetitem = /obj/item/storage/toolbox/guncase/signature/nanotrasen_consultant
	owner_title = "the Nanotrasen consultant's"
	excludefromjob = list(JOB_NT_REP)
	item_owner = list(JOB_NT_REP)
	steal_hint = "A green gun case found in the Nanotrasen Consultant's locker. Once opened, whatever they chose from it."

#undef VERDICT_SPARE_LOADERS
