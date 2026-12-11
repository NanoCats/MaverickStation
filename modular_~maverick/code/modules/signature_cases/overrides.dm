// Switching the station over to the signature weapon cases.
//
// The upstream build of this deleted the old case types outright. Maverick's house rule is to switch
// things off rather than rip them out, so every old type stays defined and compiled and simply stops
// being spawned. If leadership wants any of them back, uncomment a line.
//
// Replaced here:
//   quartermaster locker  szot_warstory              -> signature/quartermaster
//   blueshield locker     pistol/ntmp5/blueshield    -> signature/blueshield
//   hos locker            hos_primary_case           -> signature/head_of_security
//   warden locker         laser/scatter/shotty       -> signature/warden
//   consultant locker     consultant/weapon_case     -> signature/nanotrasen_consultant
//   warden locker         pistol/hos_glock           -> signature/security_sidearm
//   security lockers      security_voucher/sidearm   -> signature/security_sidearm
//   security medic locker security_voucher/sidearm   -> signature/security_sidearm

// Anything that is a steal objective has to be spawned in populate_contents_immediate(), not
// PopulateContents(). The closet_contents unit test enforces it. Retiring the old case still has to
// happen in PopulateContents(), because that is where upstream spawns it and it runs second.
/obj/structure/closet/secure_closet/quartermaster/populate_contents_immediate()
	. = ..()
	new /obj/item/storage/toolbox/guncase/signature/quartermaster(src)

/obj/structure/closet/secure_closet/quartermaster/PopulateContents()
	. = ..()
	for(var/obj/item/storage/toolbox/guncase/skyrat/szot_warstory/retired in src)
		qdel(retired)

// The blueshield closet fills itself in New() rather than PopulateContents(), so that is where this goes.
/obj/structure/closet/secure_closet/blueshield/New()
	. = ..()
	for(var/obj/item/storage/toolbox/guncase/skyrat/pistol/ntmp5/blueshield/retired in src)
		qdel(retired)
	new /obj/item/storage/toolbox/guncase/signature/blueshield(src)

// The blueshield chooses their weapon out of the case now, so they no longer start wearing one.
/datum/outfit/job/blueshield
	suit_store = null

/obj/structure/closet/secure_closet/hos/populate_contents_immediate()
	. = ..()
	for(var/obj/item/hos_primary_case/retired in src)
		qdel(retired)
	new /obj/item/storage/toolbox/guncase/signature/head_of_security(src)

/obj/structure/closet/secure_closet/warden/populate_contents_immediate()
	. = ..()
	new /obj/item/storage/toolbox/guncase/signature/warden(src)
	new /obj/item/storage/toolbox/guncase/signature/security_sidearm(src)
	// The kaza ruk gloves are a steal target in their own right now that the objective points at them
	// instead of the compact shotgun, so they have to be immediate too. Upstream spawns them in
	// PopulateContents() behind a locate() guard, which will find these and skip.
	if(!locate(/obj/item/clothing/gloves/kaza_ruk/sec/warden) in src)
		new /obj/item/clothing/gloves/kaza_ruk/sec/warden(src)

/obj/structure/closet/secure_closet/warden/PopulateContents()
	. = ..()
	for(var/obj/item/gun/energy/laser/scatter/shotty/retired in src)
		qdel(retired)
	// The flat Murphy case becomes a sidearm case the warden picks from, same as the officers get.
	// It is typed hos_glock despite living in the warden's locker; that is upstream's naming, not ours.
	for(var/obj/item/storage/toolbox/guncase/skyrat/pistol/hos_glock/retired in src)
		qdel(retired)

// The head of security's weapon comes out of a signature case now, and that case carries its own
// objective which tracks the exact gun it issued. This one would target a gun nobody is given.
/datum/objective_item/steal/hoslaser/valid_objective_for(list/potential_thieves, require_owner = FALSE)
	return FALSE

// Upstream already names and hints this objective after the warden's gloves while still targeting the
// compact shotgun by type. The warden's shotgun now comes from a signature case, so the gloves become
// the real target rather than an alternative.
/datum/objective_item/steal/compactshotty
	targetitem = /obj/item/clothing/gloves/kaza_ruk/sec/warden
	altitems = null

// The gloves registered themselves under the compact shotgun's path so that stealing either satisfied
// the objective. Now that the objective targets the gloves, they register under their own path.
/obj/item/clothing/gloves/kaza_ruk/sec/warden/add_stealing_item_objective()
	return add_item_to_steal(src, /obj/item/clothing/gloves/kaza_ruk/sec/warden)

// Nothing targets the compact shotgun by type any more. The warden's and the head of security's both
// come out of signature cases, which track the exact weapon issued. Registering under a path no
// objective uses breaks the handler, so this stops registering at all.
/obj/item/gun/ballistic/shotgun/automatic/combat/compact/add_stealing_item_objective()
	return

// The consultant's four options used to live in a redeemable item in their backpack, with its own
// radial. They come out of a proper case in their locker now, like every other role. The old
// weapon_case item stays defined, it just stops being handed out.
/obj/structure/closet/secure_closet/nanotrasen_consultant/populate_contents_immediate()
	. = ..()
	new /obj/item/storage/toolbox/guncase/signature/nanotrasen_consultant(src)

// Resync this if upstream adds anything to the consultant's bag.
/datum/outfit/job/nanotrasen_consultant
	backpack_contents = list(
		/obj/item/melee/baton/telescopic = 1,
	)

// Security's sidearm. This used to be a voucher in the officer and medic lockers, redeemed at a
// vendor, plus a flat Murphy case in the warden's. All three become the same case, which offers the
// same three sidearms the voucher did. Any security ID opens it, so officers can still share lockers.
/obj/structure/closet/secure_closet/security/sec/populate_contents_immediate()
	. = ..()
	new /obj/item/storage/toolbox/guncase/signature/security_sidearm(src)

/obj/structure/closet/secure_closet/security/sec/PopulateContents()
	. = ..()
	for(var/obj/item/security_voucher/sidearm/retired in src)
		qdel(retired)

/obj/structure/closet/secure_closet/security_medic/populate_contents_immediate()
	. = ..()
	new /obj/item/storage/toolbox/guncase/signature/security_sidearm(src)

/obj/structure/closet/secure_closet/security_medic/PopulateContents()
	. = ..()
	for(var/obj/item/security_voucher/sidearm/retired in src)
		qdel(retired)
