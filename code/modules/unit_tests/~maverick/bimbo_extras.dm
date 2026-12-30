/// A suit must have room for all three at any complexity, and fitting one must not turn it on.
/datum/unit_test/bimbo_mod_accessories/Run()
	var/obj/item/mod/control/suit = allocate(/obj/item/mod/control/pre_equipped/atmospheric)
	var/original_complexity = suit.complexity
	for(var/module_path in list(/obj/item/mod/module/lustwish_accessory/plug, /obj/item/mod/module/lustwish_accessory/gag, /obj/item/mod/module/lustwish_accessory/vibrator))
		var/obj/item/mod/module/accessory = allocate(module_path)
		TEST_ASSERT(suit.install(accessory, silent = TRUE), "[module_path] failed to install.")
		TEST_ASSERT_EQUAL(accessory.module_type, MODULE_TOGGLE, "[module_path] lacks a toggle.")
		TEST_ASSERT(!accessory.active, "[module_path] started on.")
		TEST_ASSERT_EQUAL(suit.complexity, original_complexity, "[module_path] consumed complexity.")
		TEST_ASSERT(!accessory.active_power_cost && !accessory.idle_power_cost && !accessory.use_energy_cost, "[module_path] uses charge.")
		var/obj/item/mod/module/duplicate = allocate(module_path)
		TEST_ASSERT(!suit.install(duplicate, silent = TRUE), "Installed [module_path] twice.")

/// Every bimbo gets the Makeover button, and it goes away with the component.
/datum/unit_test/bimbo_restyle_action

/datum/unit_test/bimbo_restyle_action/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 50)
	TEST_ASSERT(locate(/datum/action/cooldown/bimbo_restyle) in target.actions, "A bimbo has no Makeover button")
	qdel(bimbo)
	TEST_ASSERT(!(locate(/datum/action/cooldown/bimbo_restyle) in target.actions), "The Makeover button stayed after the component went")

/// The Bimbo PDA theme is pickable, and the hardcore onset glow turns off when it ends.
/datum/unit_test/bimbo_theme_and_glow

/datum/unit_test/bimbo_theme_and_glow/Run()
	TEST_ASSERT_EQUAL(GLOB.default_pda_themes[PDA_THEME_BIMBO_NAME], PDA_THEME_BIMBO, "The Bimbo theme is not in the default theme list")
	TEST_ASSERT_EQUAL(GLOB.pda_name_to_theme[PDA_THEME_BIMBO_NAME], PDA_THEME_BIMBO, "The Bimbo theme has no name lookup")

	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 50)
	bimbo.update_onset_glow(6)
	TEST_ASSERT_NOTNULL(target.get_filter("bimbo_onset_glow"), "The onset glow did not light")
	TEST_ASSERT(!QDELETED(bimbo.onset_light), "The onset glow cast no light")
	bimbo.stop_onset_glow()
	TEST_ASSERT_NULL(target.get_filter("bimbo_onset_glow"), "The onset glow stayed on")
	TEST_ASSERT_NULL(bimbo.onset_light, "The onset light stayed on")

/// A reality overwrite locks the owner's PDA to the Bimbo theme until the bimbo component goes
/datum/unit_test/bimbo_theme_lock

/datum/unit_test/bimbo_theme_lock/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/modular_computer/pda/pda = allocate(/obj/item/modular_computer/pda)
	pda.saved_identification = target.real_name
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 50)
	TEST_ASSERT(!pda.bimbo_theme_locked(), "The theme locked before any reality overwrite")
	bimbo.overwrites = 1
	TEST_ASSERT(pda.bimbo_theme_locked(), "A reality overwrite did not lock the theme")
	qdel(bimbo)
	TEST_ASSERT(!pda.bimbo_theme_locked(), "The theme stayed locked after the component went")

/// One press of Makeover recolors everything GAGS you carry, pockets included, with no color menu
/datum/unit_test/bimbo_makeover_inventory

/datum/unit_test/bimbo_makeover_inventory/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/under/color/grey/jumpsuit = allocate(/obj/item/clothing/under/color/grey)
	var/obj/item/modular_computer/pda/pda = allocate(/obj/item/modular_computer/pda)
	TEST_ASSERT(target.equip_to_slot_if_possible(jumpsuit, ITEM_SLOT_ICLOTHING, disable_warning = TRUE), "Could not dress the test bimbo")
	TEST_ASSERT(target.equip_to_slot_if_possible(pda, ITEM_SLOT_RPOCKET, disable_warning = TRUE), "Could not put the PDA in a pocket")

	var/restyled = bimbo_makeover_inventory(target, BIMBO_MAKEOVER_PALETTE)
	TEST_ASSERT(restyled >= 2, "Makeover changed [restyled] things, expected the jumpsuit and the PDA")
	var/list/palette = BIMBO_MAKEOVER_PALETTE
	TEST_ASSERT_EQUAL(copytext(jumpsuit.greyscale_colors, 1, 8), palette[1], "The worn jumpsuit did not get the makeover colors")
	TEST_ASSERT_EQUAL(copytext(pda.greyscale_colors, 1, 8), palette[1], "The PDA in the pocket did not get the makeover colors")

/// Every Makeover scheme is a list of valid colors, so no pick can break an item's greyscale
/datum/unit_test/bimbo_makeover_schemes

/datum/unit_test/bimbo_makeover_schemes/Run()
	TEST_ASSERT(length(GLOB.bimbo_makeover_schemes) >= 3, "The Makeover menu has too few schemes")
	var/regex/hex_color = new(@"^#[0-9a-fA-F]{6}$")
	for(var/scheme in GLOB.bimbo_makeover_schemes)
		var/list/palette = GLOB.bimbo_makeover_schemes[scheme]
		TEST_ASSERT(islist(palette) && length(palette), "The [scheme] scheme has no colors")
		for(var/color in palette)
			TEST_ASSERT(hex_color.Find(color), "The [scheme] scheme has a bad color: [color]")

/// The compulsion follows the attraction pref and never walks a bimbo toward a monkey
/datum/unit_test/bimbo_attraction

/datum/unit_test/bimbo_attraction/Run()
	TEST_ASSERT(bimbo_attracted_to("Straight", BIMBO_GENDER_WOMAN, BIMBO_GENDER_MAN), "Straight woman not drawn to a man")
	TEST_ASSERT(!bimbo_attracted_to("Straight", BIMBO_GENDER_WOMAN, BIMBO_GENDER_WOMAN), "Straight woman drawn to a woman")
	TEST_ASSERT(bimbo_attracted_to("Gay", BIMBO_GENDER_MAN, BIMBO_GENDER_MAN), "Gay man not drawn to a man")
	TEST_ASSERT(!bimbo_attracted_to("Gay", BIMBO_GENDER_MAN, BIMBO_GENDER_WOMAN), "Gay man drawn to a woman")
	TEST_ASSERT(bimbo_attracted_to("Lesbian", BIMBO_GENDER_WOMAN, BIMBO_GENDER_WOMAN), "Lesbian not drawn to a woman")
	TEST_ASSERT(!bimbo_attracted_to("Lesbian", BIMBO_GENDER_WOMAN, BIMBO_GENDER_MAN), "Lesbian drawn to a man")
	TEST_ASSERT(!bimbo_attracted_to("Asexual", BIMBO_GENDER_WOMAN, BIMBO_GENDER_MAN), "Asexual drawn to anyone")
	TEST_ASSERT(bimbo_attracted_to("Unset", BIMBO_GENDER_WOMAN, BIMBO_GENDER_NONBINARY), "Unset pref ruled someone out")

	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/consistent/monkey = allocate(/mob/living/carbon/human/consistent)
	monkey.set_species(/datum/species/monkey)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 50)
	for(var/i in 1 to 10)
		TEST_ASSERT_NULL(bimbo.find_lure(), "The compulsion picked a monkey")

/// Bimbo speech goes through treat_message, so announcements come out bimbo too, like slurring
/datum/unit_test/bimbo_announcement_speech

/datum/unit_test/bimbo_announcement_speech/Run()
	var/mob/living/carbon/human/consistent/speaker = allocate(/mob/living/carbon/human/consistent)
	speaker.AddComponent(/datum/component/bimbo, BIMBO_MAX_INTENSITY)
	var/original = "Yes yes yes yes yes yes yes yes yes yes yes yes."
	var/changed = FALSE
	for(var/i in 1 to 10)
		if(speaker.treat_message(original)["message"] != original)
			changed = TRUE
			break
	TEST_ASSERT(changed, "treat_message never ran the bimbo accent, so announcements would skip it")

/// A worn armor vest turns into a fashion armor vest with the same protection, and the suit storage item stays put
/datum/unit_test/bimbo_fashion_vest_swap

/datum/unit_test/bimbo_fashion_vest_swap/Run()
	var/mob/living/carbon/human/consistent/wearer = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/suit/armor/vest/old_vest = allocate(/obj/item/clothing/suit/armor/vest)
	var/old_bullet = old_vest.get_armor_rating(BULLET)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(old_vest, ITEM_SLOT_OCLOTHING, disable_warning = TRUE, bypass_equip_delay_self = TRUE), "Could not put the stock vest on")
	var/obj/item/flashlight/seclite/light = allocate(/obj/item/flashlight/seclite)
	wearer.equip_to_slot_if_possible(light, ITEM_SLOT_SUITSTORE, disable_warning = TRUE, bypass_equip_delay_self = TRUE)
	var/had_light = wearer.s_store == light

	var/obj/item/clothing/suit/armor/vest/fashion/new_vest = bimbo_fashion_vest_swap(wearer)
	TEST_ASSERT_NOTNULL(new_vest, "The swap did nothing")
	TEST_ASSERT_EQUAL(wearer.wear_suit, new_vest, "The fashion vest is not being worn")
	TEST_ASSERT_EQUAL(new_vest.get_armor_rating(BULLET), old_bullet, "The fashion vest lost the old vest's protection")
	TEST_ASSERT(QDELETED(old_vest), "The old vest was left behind")
	if(had_light)
		TEST_ASSERT_EQUAL(wearer.s_store, light, "The suit storage item fell off")
	TEST_ASSERT_NULL(bimbo_fashion_vest_swap(wearer), "A fashion vest got swapped again")

/// A LustWish collar and LustWish gloves stay on through the reality overwrite
/datum/unit_test/bimbo_keeps_lustwish_wear

/datum/unit_test/bimbo_keeps_lustwish_wear/Run()
	var/obj/item/clothing/gloves/cat/paws = allocate(/obj/item/clothing/gloves/cat)
	TEST_ASSERT(is_thematic_piece(paws), "Cat Gloves must survive the reality overwrite.")
	for(var/path in list(/obj/item/clothing/neck/kink_collar, /obj/item/clothing/neck/human_petcollar/choker, /obj/item/clothing/gloves/ball_mittens, /obj/item/clothing/neck/flower_collar))
		var/obj/item/piece = allocate(path)
		TEST_ASSERT(is_thematic_piece(piece), "[path] from the LustWish is not kept by the Bimbo overwrite")
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/neck/kink_collar/collar = new(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(collar, ITEM_SLOT_NECK, disable_warning = TRUE), "Could not put on the kink collar")
	var/obj/item/clothing/gloves/ball_mittens/mittens = new(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(mittens, ITEM_SLOT_GLOVES, disable_warning = TRUE), "Could not put on the mittens")
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.reality_overwrite()
	TEST_ASSERT_EQUAL(target.wear_neck, collar, "The LustWish collar was replaced")
	TEST_ASSERT_EQUAL(target.gloves, mittens, "The LustWish mittens were replaced")

/// The smite's reality overwrite plays out over the onset, not on the spot
/datum/unit_test/bimbo_smite_onset

/datum/unit_test/bimbo_smite_onset/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.equipOutfit(/datum/outfit/job/assistant/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.onset_step = 1
	TEST_ASSERT(bimbo.start_smite_onset(), "The smite onset did not start")
	TEST_ASSERT(bimbo.transforming, "The smite onset is not running")
	var/obj/item/card/id/card = target.get_idcard(hand_first = FALSE)
	TEST_ASSERT_NOTEQUAL(card?.assignment, BIMBO_ID_ASSIGNMENT, "The smite overwrote reality on the spot")
	TEST_ASSERT(!bimbo.start_smite_onset(), "A second smite started a second onset")
	sleep(3 SECONDS)
	TEST_ASSERT(!bimbo.transforming, "The smite onset never finished")
	card = target.get_idcard(hand_first = FALSE)
	TEST_ASSERT_EQUAL(card?.assignment, BIMBO_ID_ASSIGNMENT, "The smite onset did not end in a reality overwrite")

/// Brain-melt pulses go through windows like a laser, and the LustWish blue look uses the black-teal outfit's colors
/datum/unit_test/bimbo_ray_and_blue

/datum/unit_test/bimbo_ray_and_blue/Run()
	var/obj/projectile/energy/bimbo_ray/pulse = allocate(/obj/projectile/energy/bimbo_ray)
	TEST_ASSERT(pulse.pass_flags & PASSGLASS, "The brain-melt pulse stops at glass")
	TEST_ASSERT(pulse.pass_flags & PASSGRILLE, "The brain-melt pulse stops at grilles")
	var/list/blue = GLOB.bimbo_makeover_schemes["LustWish (blue)"]
	TEST_ASSERT(blue ~= BIMBO_LUSTWISH_BLUE_PALETTE, "The LustWish blue Makeover does not use the LustWish blue palette")

/// Enough Bimbonium overdoses and does the reality overwrite
/datum/unit_test/bimbonium_overdose_overwrite

/datum/unit_test/bimbonium_overdose_overwrite/Run()
	var/old_consent = GLOB.maverick_debug_consent
	var/old_debugging = GLOB.debugging_enabled
	GLOB.maverick_debug_consent = TRUE
	GLOB.debugging_enabled = TRUE
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.equipOutfit(/datum/outfit/job/assistant/consistent)
	target.reagents.add_reagent(/datum/reagent/drug/aphrodisiac/bimbonium, BIMBONIUM_OVERDOSE + 10)
	for(var/i in 1 to 5)
		target.reagents.metabolize(target, SSMOBS_DT, can_overdose = TRUE)
	GLOB.maverick_debug_consent = old_consent
	GLOB.debugging_enabled = old_debugging
	var/obj/item/card/id/card = target.get_idcard(hand_first = FALSE)
	TEST_ASSERT_EQUAL(card?.assignment, BIMBO_ID_ASSIGNMENT, "A Bimbonium overdose did not do the reality overwrite")

/// The mirror walk aims for the tile you look into a mirror from, and steps off it when something is in the way
/datum/unit_test/bimbo_mirror_spot

/datum/unit_test/bimbo_mirror_spot/Run()
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/structure/mirror/mirror = allocate(/obj/structure/mirror, middle)
	mirror.setDir(NORTH)
	TEST_ASSERT_EQUAL(bimbo_mirror_spot(mirror), middle, "A clear wall mirror should be looked into from its own tile")
	allocate(/obj/structure/table, middle)
	var/turf/spot = bimbo_mirror_spot(mirror)
	TEST_ASSERT_NOTNULL(spot, "A blocked mirror tile left nowhere to stand")
	TEST_ASSERT(spot != middle, "The walk aims for a blocked tile")
	TEST_ASSERT(spot != get_step(middle, NORTH), "The walk aims for the wall side of the mirror")
	TEST_ASSERT_EQUAL(get_dist(spot, middle), 1, "The fallback spot is not next to the mirror")

/// The blue LustWish Makeover keeps each part of a LustWish item in its role: dark stays dark, purple trim turns teal
/datum/unit_test/bimbo_makeover_blue_roles

/datum/unit_test/bimbo_makeover_blue_roles/Run()
	var/list/roles = GLOB.bimbo_makeover_roles["LustWish (blue)"]
	TEST_ASSERT_EQUAL(bimbo_role_color("#242329", roles), "#242329", "The blue Makeover recolored a LustWish item's dark body.")
	TEST_ASSERT_EQUAL(bimbo_role_color("#7B48A6", roles), "#1B88AD", "The blue Makeover did not turn the purple trim into the real teal trim.")
	TEST_ASSERT_EQUAL(bimbo_role_color("#15B1BF", roles), "#15B1BF", "A teal part did not stay teal.")
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/gloves/latex_gloves = allocate(/obj/item/clothing/gloves/ball_mittens/loadout_paw, get_turf(target))
	target.put_in_hands(latex_gloves)
	if(latex_gloves.greyscale_config && latex_gloves.greyscale_colors)
		bimbo_makeover_inventory(target, GLOB.bimbo_makeover_schemes["LustWish (blue)"], roles)
		var/list/after = SSgreyscale.ParseColorString(latex_gloves.greyscale_colors)
		TEST_ASSERT_EQUAL(LOWER_TEXT(after[1]), "#242329", "The mittens' dark body did not stay dark after the blue Makeover.")
		TEST_ASSERT_EQUAL(LOWER_TEXT(after[2]), "#1b88ad", "The mittens' purple trim did not turn teal after the blue Makeover.")
		TEST_ASSERT_EQUAL(LOWER_TEXT(after[3]), "#15b1bf", "The mittens' teal accent did not stay teal after the blue Makeover.")
