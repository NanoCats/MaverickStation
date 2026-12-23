// The Bimbo PDA theme: bright pink with a heart in the background. The styles are in
// tgui/packages/tgui/styles/themes/ntos_bimbo.scss.
// Anyone can pick it in Themeify or the character menu, like Bird. A reality overwrite switches the PDA to it.

// The theme lists are plain globals, so the theme is added once they have all been built. Overriding
// their InitGlobal procs does not work: the controller calls each one by its exact path.
/datum/controller/global_vars/Initialize()
	. = ..()
	default_pda_themes[PDA_THEME_BIMBO_NAME] = PDA_THEME_BIMBO
	pda_name_to_theme[PDA_THEME_BIMBO_NAME] = PDA_THEME_BIMBO

// While a reality overwrite holds, the owner's PDA stays on the Bimbo theme. Themeify refuses to change it,
// and character prefs applied later put it back. The lock lifts when the bimbo component goes away.

/// Whether this PDA belongs to someone whose reality has been overwritten
/obj/item/modular_computer/pda/proc/bimbo_theme_locked()
	if(!saved_identification)
		return FALSE
	for(var/mob/living/carbon/human/owner as anything in GLOB.human_list)
		if(owner.real_name != saved_identification)
			continue
		var/datum/component/bimbo/bimbo = owner.GetComponent(/datum/component/bimbo)
		if(bimbo && (bimbo.overwrites || bimbo.hardcore))
			return TRUE
	return FALSE

/obj/item/modular_computer/pda/update_pda_prefs(client/owner_client)
	. = ..()
	if(bimbo_theme_locked())
		device_theme = PDA_THEME_BIMBO

/datum/computer_file/program/themeify/ui_act(action, params, datum/tgui/ui, datum/ui_state/state)
	var/obj/item/modular_computer/pda/pda = computer
	if(action == "PRG_change_theme" && istype(pda) && pda.bimbo_theme_locked())
		pda.device_theme = PDA_THEME_BIMBO
		to_chat(usr, span_userlove("Like, why would you ever want it any other color?"))
		return TRUE
	return ..()
