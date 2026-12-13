// The Bimbo PDA theme: bright pink with a heart in the background. The styles are in
// tgui/packages/tgui/styles/themes/ntos_bimbo.scss.
// Anyone can pick it in Themeify or the character menu, like Bird. A reality overwrite switches the PDA to it.

/datum/controller/global_vars/InitGlobaldefault_pda_themes()
	..()
	default_pda_themes[PDA_THEME_BIMBO_NAME] = PDA_THEME_BIMBO

/datum/controller/global_vars/InitGlobalpda_name_to_theme()
	..()
	pda_name_to_theme[PDA_THEME_BIMBO_NAME] = PDA_THEME_BIMBO
