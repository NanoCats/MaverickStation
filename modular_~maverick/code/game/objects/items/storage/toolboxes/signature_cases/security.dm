// Security's two signature cases. The Head of Security gets a choice of service weapon, the Warden gets a choice of shotgun.

/obj/item/storage/toolbox/guncase/signature/head_of_security
	name = "head of security's service weapon case"
	desc = "A compact, official-issue weapon case in Nanotrasen navy, with a silver \"N\" on the lid and red security latches. Somebody has polished the latches."
	icon = 'modular_~maverick/icons/obj/signature_cases.dmi'
	icon_state = "case_hos"
	greyscale_config = null
	greyscale_colors = null
	req_access = list(ACCESS_HOS)
	req_one_access = null
	required_trim = null
	choices = list(
		/datum/signature_choice/head_of_security/x01,
		/datum/signature_choice/head_of_security/compact_shotgun,
		/datum/signature_choice/head_of_security/smart_pistol,
		/datum/signature_choice/head_of_security/the_law,
	)
	bonus_contents = null
	extra_holdables = list(/obj/item/ammo_box)
	blackbox_id = "head_of_security"
	objective_item_type = /datum/objective_item/steal/signature_weapon/head_of_security
	unlocked_flavor = "One of these is your service weapon. The rest go back to the armory."
	held_flavor = null

/datum/signature_choice/head_of_security/x01
	name = "X-01 MultiPhase Energy Gun"
	blurb = "The Head of Security's unique three-mode energy gun."
	item_path = /obj/item/gun/energy/e_gun/hos/hos_primary

/datum/signature_choice/head_of_security/compact_shotgun
	name = "Compact Shotgun"
	blurb = "A miniaturized combat shotgun."
	item_path = /obj/item/gun/ballistic/shotgun/automatic/combat/compact/hos_primary

/datum/signature_choice/head_of_security/smart_pistol
	name = "Smart Pistol"
	blurb = "A Murphy-pattern pistol that fires past mindshield-implanted targets."
	item_path = /obj/item/gun/ballistic/automatic/pistol/sec_glock/smart

/datum/signature_choice/head_of_security/the_law
	name = "The Law"
	blurb = "The Law, a modified Detective Special that hits harder than standard models. Comes holstered."
	item_path = /obj/item/storage/belt/holster/detective/full/ert/the_law
	signature_path = /obj/item/gun/ballistic/revolver/c38/the_law
	preview_path = /obj/item/gun/ballistic/revolver/c38/the_law

/datum/objective_item/steal/signature_weapon/head_of_security
	name = "the head of security's service weapon case"
	targetitem = /obj/item/storage/toolbox/guncase/signature/head_of_security
	owner_title = "the head of security's"
	excludefromjob = list(JOB_HEAD_OF_SECURITY)
	item_owner = list(JOB_HEAD_OF_SECURITY)
	difficulty = 4
	steal_hint = "A navy gun case found in the Head of Security's locker. Once opened, the service weapon they chose from it, which is usually on their person."

/obj/item/storage/toolbox/guncase/signature/warden
	name = "warden's shotgun case"
	desc = "A heavy weapon case in armory crimson, with a silver \"N\" on the lid. It smells faintly of gun oil and confiscated contraband."
	icon = 'modular_~maverick/icons/obj/signature_cases.dmi'
	icon_state = "case_warden"
	greyscale_config = null
	greyscale_colors = null
	req_access = list(ACCESS_ARMORY)
	req_one_access = null
	required_trim = null
	choices = list(
		/datum/signature_choice/warden/compact_shotgun,
		/datum/signature_choice/warden/disabler_shotgun,
	)
	bonus_contents = null
	extra_holdables = list(/obj/item/ammo_box)
	blackbox_id = "warden"
	objective_item_type = /datum/objective_item/steal/signature_weapon/warden
	unlocked_flavor = "The armory keeps the good stuff. You keep the better stuff."
	held_flavor = null

/datum/signature_choice/warden/compact_shotgun
	name = "Compact Combat Shotgun"
	blurb = "A miniaturized combat shotgun, back where it belongs. Small enough for a belt, loud enough for a riot."
	item_path = /obj/item/gun/ballistic/shotgun/automatic/combat/compact

/datum/signature_choice/warden/disabler_shotgun
	name = "Warden's Disabler Shotgun"
	blurb = "A combat shotgun gutted and refitted with an internal disabler. It never needs shells, and it never quite feels like enough."
	item_path = /obj/item/gun/energy/laser/scatter/shotty/warden

/datum/objective_item/steal/signature_weapon/warden
	name = "the warden's signature weapon case"
	targetitem = /obj/item/storage/toolbox/guncase/signature/warden
	owner_title = "the warden's"
	excludefromjob = list(JOB_WARDEN)
	item_owner = list(JOB_WARDEN)
	difficulty = 4
	steal_hint = "A crimson gun case found in the Warden's locker. Once opened, the shotgun they chose from it."
