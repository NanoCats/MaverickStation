// The generic belt sprite every magazine and ammo box falls back to was pure red, which read as a
// sprite error on anyone carrying a spare magazine. Same art in a neutral gunmetal grey, kept in our
// own file so upstream's belt.dmi stays untouched. Anything that sets its own belt sprite keeps it.
/obj/item/ammo_box/Initialize(mapload)
	. = ..()
	if(worn_icon_state == "ammobox" && isnull(worn_icon))
		worn_icon = 'modular_~maverick/icons/mob/clothing/ammo_box_belt.dmi'
