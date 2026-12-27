// Which cyborg skins MaverickStation offers. Leadership's cull list, Dec 22 2026, plus Haydee additions.
// Skins come off the menu when a model is picked, so the upstream skin lists stay untouched.

/// Skins removed from every cyborg model. Second round (Otie to C9-T7O) added Dec 27 2026.
GLOBAL_LIST_INIT(maverick_culled_borg_skins, list(
	"Blade",
	"Borgi",
	"C9-T7O",
	"DarkHound",
	"Darkhound",
	"Dragon",
	"Drake",
	"F3-LINE",
	"Hound",
	"K1-T7Y",
	"Myomer",
	"Otie",
	"Partyhound",
	"Pup Dozer",
	"Pupdozer",
	"Scrubpuppy",
	"Vale",
	"ValeDark",
	"Xenoborg",
))

/// Sprite families removed from every model, with every paintjob and renamed copy of them.
/// Matched against each skin's name, icon state and icon file. Third round, Dec 27 2026.
GLOBAL_LIST_INIT(maverick_culled_borg_skin_families, list(
	"alina",
	"raptor",
	"skiff",
	"wyvern",
))

/// Skins kept only on the models listed against them
GLOBAL_LIST_INIT(maverick_model_only_borg_skins, list(
	"Zoomba" = list(/obj/item/robot_model/janitor),
))

/// Removes the skins MaverickStation does not offer on this model
/obj/item/robot_model/proc/maverick_trim_skins()
	if(!islist(borg_skins))
		return
	borg_skins -= GLOB.maverick_culled_borg_skins
	for(var/skin in borg_skins.Copy())
		var/list/details = borg_skins[skin]
		var/search_text = LOWER_TEXT("[skin] [details?[SKIN_ICON_STATE]] [details?[SKIN_ICON]]")
		for(var/family in GLOB.maverick_culled_borg_skin_families)
			if(findtext(search_text, family))
				borg_skins -= skin
				break
	for(var/skin in GLOB.maverick_model_only_borg_skins)
		if(!(skin in borg_skins))
			continue
		var/allowed = FALSE
		for(var/model_type in GLOB.maverick_model_only_borg_skins[skin])
			if(istype(src, model_type))
				allowed = TRUE
				break
		if(!allowed)
			borg_skins -= skin

/obj/item/robot_model/be_transformed_to(obj/item/robot_model/old_model, forced = FALSE)
	maverick_trim_skins()
	. = ..()
	if(. && istype(old_model, /obj/item/robot_model/syndicate/kiltborg) && !istype(src, /obj/item/robot_model/syndicate/kiltborg))
		maverick_undo_highlander()

/// The Highlander model breaks the third module slot, drops max health to 50 and glues on its beret. Leaving it undoes all three.
/obj/item/robot_model/proc/maverick_undo_highlander()
	if(!istype(robot))
		return
	robot.repair_cyborg_slot(3)
	robot.maxHealth = initial(robot.maxHealth)
	robot.updatehealth()
	if(robot.hat)
		REMOVE_TRAIT(robot.hat, TRAIT_NODROP, HIGHLANDER_TRAIT)

/obj/item/borg_shapeshifter/set_disguise_vars(obj/item/robot_model/disguise_model, mob/living/silicon/robot/cyborg)
	disguise_model?.maverick_trim_skins()
	return ..()

// Each role uses a separate sheet with the source sprite's state and maintenance overlays.
/obj/item/robot_model/proc/maverick_add_haydee(sheet, skin_name = "Haydee")
	borg_skins[skin_name] = list(
		SKIN_ICON_STATE = "HaydeeSecClassic",
		SKIN_ICON = sheet,
	)

/obj/item/robot_model/security/Initialize(mapload)
	. = ..()
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_security.dmi')
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_bluesec.dmi', "Haydee - Bluesec")

/obj/item/robot_model/cargo/Initialize(mapload)
	. = ..()
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_cargo.dmi')

/obj/item/robot_model/ninja/Initialize(mapload)
	. = ..()
	if(istype(src, /obj/item/robot_model/ninja/ninja_medical))
		maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_ninja_support.dmi')
	else
		maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_ninja.dmi')

/obj/item/robot_model/ninja_saboteur/Initialize(mapload)
	. = ..()
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_ninja_support.dmi')

/obj/item/robot_model/syndicate/Initialize(mapload)
	. = ..()
	if(type == /obj/item/robot_model/syndicate)
		maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_syndicate.dmi')

/obj/item/robot_model/centcom/Initialize(mapload)
	. = ..()
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_centcom.dmi')
	// The hardlight paper plane is the crossbow's ammunition. Held as a module it can only unfold, so the emag list drops it.
	for(var/obj/item/paperplane/plane in emag_modules)
		emag_modules -= plane
		qdel(plane)

/obj/item/robot_model/clown/Initialize(mapload)
	. = ..()
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_clown.dmi')

/obj/item/robot_model/tarkon/Initialize(mapload)
	. = ..()
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_tarkon.dmi')
