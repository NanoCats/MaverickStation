// Security's signature cases. The Head of Security gets a choice of service weapon, the Warden gets a
// choice of shotgun, and every officer gets a sidearm case in place of the old sidearm voucher.

/// Spare magazines or speed loaders packed alongside a ballistic signature weapon
#define SIGNATURE_SPARE_MAGAZINES 2
/// Boxes of shells packed with a signature shotgun, which has no magazine to spare
#define SIGNATURE_SPARE_SHELL_BOXES 2
/// A revolver reloads from speed loaders, so it gets one more of those in place of a magazine
#define PROTECTOR_SPARE_LOADERS 3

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
	// a shotgun has no spare magazine to pack, so it gets shells instead: lethal to use, rubber to answer for
	extras = list(
		/obj/item/ammo_box/advanced/s12gauge/buckshot = SIGNATURE_SPARE_SHELL_BOXES,
		/obj/item/ammo_box/advanced/s12gauge/rubber = 1,
	)

/datum/signature_choice/head_of_security/smart_pistol
	name = "Smart Pistol"
	blurb = "A Murphy-pattern pistol that fires past mindshield-implanted targets."
	item_path = /obj/item/gun/ballistic/automatic/pistol/sec_glock/smart
	extras = list(
		/obj/item/ammo_box/magazine/security = SIGNATURE_SPARE_MAGAZINES,
		/obj/item/ammo_box/c9mm/security = 1,
	)

/datum/signature_choice/head_of_security/the_law
	name = "The Law"
	blurb = "The Law, a modified Detective Special that hits harder than standard models. Comes holstered."
	item_path = /obj/item/storage/belt/holster/detective/full/ert/the_law
	signature_path = /obj/item/gun/ballistic/revolver/c38/the_law
	preview_path = /obj/item/gun/ballistic/revolver/c38/the_law
	// the holster already carries three speed loaders, so this only owes it a box to refill them from
	extras = list(/obj/item/ammo_box/c38 = 1)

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
	extras = list(
		/obj/item/ammo_box/advanced/s12gauge/buckshot = SIGNATURE_SPARE_SHELL_BOXES,
		/obj/item/ammo_box/advanced/s12gauge/rubber = 1,
	)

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

// Every officer's sidearm. This replaces the sidearm voucher and the vendor trip it needed: the same
// three options, in a case that sits in the locker and stays a case afterwards. Painted after the
// voucher it replaces, down to the cream diagonals. No steal objective: those are for the signature
// cases of high value staff, and every officer has one of these.
/obj/item/storage/toolbox/guncase/signature/security_sidearm
	name = "security sidearm case"
	desc = "A standard-issue sidearm case in Nanotrasen navy, striped across the lid in Security cream. The quartermaster's requisition number is still stencilled on the underside."
	icon = 'modular_~maverick/icons/obj/signature_cases.dmi'
	icon_state = "case_sidearm"
	greyscale_config = null
	greyscale_colors = null
	req_access = list(ACCESS_SECURITY)
	req_one_access = null
	required_trim = null
	choices = list(
		/datum/signature_choice/security_sidearm/murphy,
		/datum/signature_choice/security_sidearm/protector,
		/datum/signature_choice/security_sidearm/laser_pistol,
	)
	bonus_contents = null
	extra_holdables = list(/obj/item/ammo_box)
	blackbox_id = "security_sidearm"
	unlocked_flavor = "Pick one. Armory policy is one sidearm per officer, and the Warden counts."
	held_flavor = null

/datum/signature_choice/security_sidearm/murphy
	name = "'Murphy' Service Pistol"
	blurb = "Standard issue, and standard for a reason. Fourteen rounds of 9mm Murphy and a quick-reload system security is still proud of."
	item_path = /obj/item/gun/ballistic/automatic/pistol/sec_glock
	extras = list(
		/obj/item/ammo_box/magazine/security = SIGNATURE_SPARE_MAGAZINES,
		/obj/item/ammo_box/c9mm/security = 1,
	)

/datum/signature_choice/security_sidearm/protector
	name = "Protector Revolver"
	blurb = "A compact backup revolver with a built-in light, chambered in the same 9mm Murphy as everything else in the department. Ships with three speed loaders."
	item_path = /obj/item/gun/ballistic/revolver/protector_revolver
	extras = list(
		/obj/item/ammo_box/speedloader/security = PROTECTOR_SPARE_LOADERS,
		/obj/item/ammo_box/c9mm/security = 1,
	)

/datum/signature_choice/security_sidearm/laser_pistol
	name = "Type 5/C Laser Pistol"
	blurb = "A laser rifle shrunk to fit a holster. Less stopping power and less capacity than the full-scale version, and it charges back faster than you can argue about it."
	item_path = /obj/item/gun/energy/laser/pistol

#undef SIGNATURE_SPARE_MAGAZINES
#undef SIGNATURE_SPARE_SHELL_BOXES
#undef PROTECTOR_SPARE_LOADERS
