// Which cyborg skins MaverickStation offers. Leadership's cull list, Dec 22 2026, plus Haydee additions.
// Skins come off the menu when a model is picked, so the upstream skin lists stay untouched.

/// Skins removed from every cyborg model. Second round (Otie to C9-T7O) added Dec 27 2026.
GLOBAL_LIST_INIT(maverick_culled_borg_skins, list(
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

/// Skins kept only on the models listed against them
GLOBAL_LIST_INIT(maverick_model_only_borg_skins, list(
	"Zoomba" = list(/obj/item/robot_model/janitor),
))

/// Removes the skins MaverickStation does not offer on this model
/obj/item/robot_model/proc/maverick_trim_skins()
	if(!islist(borg_skins))
		return
	borg_skins -= GLOB.maverick_culled_borg_skins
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
	return ..()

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

/obj/item/robot_model/clown/Initialize(mapload)
	. = ..()
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_clown.dmi')

/obj/item/robot_model/tarkon/Initialize(mapload)
	. = ..()
	maverick_add_haydee('modular_~maverick/code/modules/silicons/borgs/sprites/haydee_tarkon.dmi')

// Playtest helper: on a local test server, a cyborg played by an admin or from localhost gets a button to reset its own model
// and try other chassis skins. Needs MAVERICK_LOCAL_DEBUG, so live servers never offer it.

/mob/living/silicon/robot/Login()
	. = ..()
	if(!client || !CONFIG_GET(flag/maverick_local_debug))
		return
	if(!check_rights_for(client, R_ADMIN) && !(CONFIG_GET(flag/enable_localhost_rank) && client.is_localhost()))
		return
	maverick_grant_reset_chassis()

/// Gives this cyborg the playtest button that resets its model
/mob/living/silicon/robot/proc/maverick_grant_reset_chassis()
	if(locate(/datum/action/innate/maverick_playtest_reset_chassis) in actions)
		return
	var/datum/action/innate/maverick_playtest_reset_chassis/reset_button = new(src)
	reset_button.Grant(src)

/datum/action/innate/maverick_playtest_reset_chassis
	name = "Playtest: Reset Chassis"
	desc = "Local test servers only. Resets your model so you can pick a model and skin again."
	button_icon = 'icons/mob/actions/actions_silicon.dmi'
	button_icon_state = "pai_chassis"

/datum/action/innate/maverick_playtest_reset_chassis/Activate()
	var/mob/living/silicon/robot/cyborg = owner
	if(!istype(cyborg) || !cyborg.client)
		return
	if(tgui_alert(cyborg, "Reset your model? Held and stored items drop to the floor.", name, list("Reset", "Cancel")) != "Reset")
		return
	if(QDELETED(cyborg) || !cyborg.model)
		return
	cyborg.ResetModel()
	to_chat(cyborg, span_notice("Model reset. Use the model button to pick a model and skin."))
