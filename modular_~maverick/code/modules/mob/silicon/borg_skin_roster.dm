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

// Haydee for the models Bubber left without one, reusing Bubber's existing Haydee sheets as they are.
// Security and ninja take the red sheet, drawn as the security one ("HaydeeSecClassic") and so far only on syndicate models.

/obj/item/robot_model/proc/maverick_add_haydee(sheet, state)
	borg_skins |= list(
		"Haydee" = list(
			SKIN_ICON_STATE = state,
			SKIN_ICON = sheet,
		),
	)

/obj/item/robot_model/security/Initialize(mapload)
	. = ..()
	maverick_add_haydee(CYBORG_ICON_SYNDIE_HAYDEE_BUBBER, "HaydeeSecClassic")

/obj/item/robot_model/cargo/Initialize(mapload)
	. = ..()
	maverick_add_haydee(CYBORG_ICON_MINING_HAYDEE_BUBBER, "HaydeeMinerClassic")

/obj/item/robot_model/standard/Initialize(mapload)
	. = ..()
	maverick_add_haydee(CYBORG_ICON_PEACEKEEPER_HAYDEE_BUBBER, "HaydeePeaceClassic")

/obj/item/robot_model/ninja/Initialize(mapload)
	. = ..()
	maverick_add_haydee(CYBORG_ICON_SYNDIE_HAYDEE_BUBBER, "HaydeeSecClassic")

/obj/item/robot_model/ninja_saboteur/Initialize(mapload)
	. = ..()
	maverick_add_haydee(CYBORG_ICON_SYNDIE_HAYDEE_BUBBER, "HaydeeSecClassic")

// Playtest helper: on a local test server, the host's cyborg gets a button to reset its own model and try other chassis skins.
// Same localhost test as the local debug switch, so remote players never get it.

/mob/living/silicon/robot/Login()
	. = ..()
	if(!client || !CONFIG_GET(flag/maverick_local_debug))
		return
	if(!CONFIG_GET(flag/enable_localhost_rank) || !client.is_localhost())
		return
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
	if(!istype(cyborg) || !cyborg.client?.is_localhost())
		return
	if(tgui_alert(cyborg, "Reset your model? Held and stored items drop to the floor.", name, list("Reset", "Cancel")) != "Reset")
		return
	if(QDELETED(cyborg) || !cyborg.model)
		return
	cyborg.ResetModel()
	to_chat(cyborg, span_notice("Model reset. Use the model button to pick a model and skin."))
