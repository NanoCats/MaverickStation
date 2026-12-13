// The Bimbo PDA theme: bright pink with a heart in the background. The styles are in
// tgui/packages/tgui/styles/themes/ntos_bimbo.scss.
// Anyone can pick it in Themeify or the character menu, like Bird. A reality overwrite switches the PDA to it.

// The theme lists are plain globals, so the theme is added once they have all been built. Overriding
// their InitGlobal procs does not work: the controller calls each one by its exact path.
/datum/controller/global_vars/Initialize()
	. = ..()
	default_pda_themes[PDA_THEME_BIMBO_NAME] = PDA_THEME_BIMBO
	pda_name_to_theme[PDA_THEME_BIMBO_NAME] = PDA_THEME_BIMBO
