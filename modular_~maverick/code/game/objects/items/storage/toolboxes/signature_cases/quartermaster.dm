// The QM's mystery war trophy. Swipe vault access, pick one Szot weapon, live with your choice.

/// Odds that the Aniolek's second ammo box is armour piercing rather than plain lethal
#define ANIOLEK_ARMOR_PIERCING_CHANCE 15
/// How many spare magazines the Jastrzab comes packed with
#define JASTRZAB_SPARE_MAGAZINES 2
/// How many spare speed loaders the Aniolek comes packed with
#define ANIOLEK_SPARE_LOADERS 2
/// Extra mines beyond the one the case already handed over, for four in total
#define STRAZNIK_SPARE_MINES 3

/obj/item/storage/toolbox/guncase/signature/quartermaster
	name = "\improper Szot Dynamica gun case"
	desc = "A battered weapon case the quartermaster insists is from \"the war\", while refusing to elaborate on exactly which war. Inexplicably, security does not bother them about possession of this weapon."
	icon = 'modular_zubbers/icons/obj/szot_case.dmi'
	icon_state = "case_szot"
	greyscale_config = null
	greyscale_colors = null
	req_access = list(ACCESS_VAULT)
	req_one_access = null
	required_trim = null
	choices = list(
		/datum/signature_choice/szot/jastrzab,
		/datum/signature_choice/szot/aniolek,
		/datum/signature_choice/szot/opor,
		/datum/signature_choice/szot/straznik,
	)
	// it comes with the case, whatever you pick
	bonus_contents = list(/obj/item/clothing/head/beret/szot_surplus)
	extra_holdables = list(
		/obj/item/ammo_box,
		/obj/item/stock_parts/capacitor,
		/obj/item/stock_parts/power_store/cell,
	)
	blackbox_id = "quartermaster"
	objective_item_type = /datum/objective_item/steal/signature_weapon/quartermaster
	unlocked_flavor = "The time to raise arms has come again... What kind of gun did you squirrel away in this thing anyway?"
	held_flavor = null

/datum/signature_choice/szot/jastrzab
	name = "Jastrząb Marksman Rifle"
	blurb = "A prototype Lanca fitted with something called \"Smart Drift Control.\" You'll still miss your ex-wife, BUT YOUR AIM IS GETTING BETTER!"
	item_path = /obj/item/gun/ballistic/automatic/lanca/jastrzab
	// the Lanca has no box of its own, but it feeds on .310 Strilka, so the Aniolek's box fits it
	extras = list(
		/obj/item/ammo_box/magazine/lanca/extended = JASTRZAB_SPARE_MAGAZINES,
		/obj/item/ammo_box/c310_cargo_box = 1,
	)

/datum/signature_choice/szot/aniolek
	name = "Aniołek .310 Revolver"
	blurb = "A monstrous five-round officer's revolver chambered in .310. Failure is not an option; nor, apparently, is subtlety. WARNING: YOU MUST WEIGH AT LEAST 20KG TO FIRE THIS WEAPON SAFELY"
	item_path = /obj/item/gun/ballistic/revolver/aniolek
	// five rounds at a time is no way to live, so it gets loaders to go with its boxes
	extras = list(/obj/item/ammo_box/speedloader/strilka310 = ANIOLEK_SPARE_LOADERS)

/// The Aniolek ships with two boxes of .310, one of which is occasionally the good stuff
/datum/signature_choice/szot/aniolek/unpack(obj/item/storage/toolbox/guncase/signature/case)
	. = ..()
	new /obj/item/ammo_box/c310_cargo_box(case)
	if(prob(ANIOLEK_ARMOR_PIERCING_CHANCE))
		new /obj/item/ammo_box/c310_cargo_box/piercing(case)
	else
		new /obj/item/ammo_box/c310_cargo_box(case)

/datum/signature_choice/szot/opor
	name = "Opór Energy Sword"
	blurb = "A near-mint-condition CIN energy sword from the days before anyone had figured out how to make one run indefinitely. Powered by a replaceable cell, and every bit as defiant as the people it was made for."
	item_path = /obj/item/melee/energy/sword/opor

/datum/signature_choice/szot/straznik
	name = "Strażnik Energy Mine Pack"
	blurb = "Four reusable energy mines expertly engineered to deliver \"electrothermal discouragement\" to unauthorized personnel... or anyone else you forgot to warn about them."
	item_path = /obj/item/minespawner/straznik
	// a mine on its own is no use, so the case hands over a working set of four
	extras = list(/obj/item/minespawner/straznik = STRAZNIK_SPARE_MINES)

/// A planted mine becomes a different object and comes back as a new one when picked up, so no single
/// mine can be tracked for the steal objective. The case they live in is the signature item instead.
/datum/signature_choice/szot/straznik/unpack(obj/item/storage/toolbox/guncase/signature/case)
	..()
	return case

/datum/objective_item/steal/signature_weapon/quartermaster
	name = "the quartermaster's signature weapon case"
	targetitem = /obj/item/storage/toolbox/guncase/signature/quartermaster
	owner_title = "the quartermaster's"
	excludefromjob = list(JOB_QUARTERMASTER)
	item_owner = list(JOB_QUARTERMASTER)
	steal_hint = "A battered Szot Dynamica gun case kept in the Quartermaster's locker. Once opened, whatever they chose from it."

#undef ANIOLEK_ARMOR_PIERCING_CHANCE
#undef JASTRZAB_SPARE_MAGAZINES
#undef ANIOLEK_SPARE_LOADERS
#undef STRAZNIK_SPARE_MINES
