/**
 * Makeover: one press gives everything you carry a cute new look, no spray can and no color menu.
 *
 * You pick a color scheme, then every GAGS item on you gets it: worn, held, in your pockets and inside your bags.
 * A worn armor vest turns into a fashion armor vest first, so it takes the colors too.
 * A GAGS MODsuit gets painted too. Anything without greyscale colors just won't take the color.
 * The overwrite outfit's own "makeover" lives in bimbo_makeover.dm; this is the one you do yourself.
 */
/datum/action/cooldown/bimbo_restyle
	name = "Makeover"
	desc = "Pick a color scheme and give everything you're carrying a cute new look."
	button_icon = 'icons/obj/cosmetic.dmi'
	button_icon_state = "dyespray"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_INCAPACITATED | AB_CHECK_HANDS_BLOCKED
	cooldown_time = 5 SECONDS

/// The Makeover color schemes, by the name shown in the menu. Each palette cycles over an item's colors.
GLOBAL_LIST_INIT(bimbo_makeover_schemes, list(
	"Barbie" = BIMBO_MAKEOVER_PALETTE,
	"LustWish" = BIMBO_LUSTWISH_SUIT_PALETTE,
	"LustWish (blue)" = BIMBO_LUSTWISH_BLUE_PALETTE,
	"Pink and Black" = list("#1C1B20", "#ff1493", "#ff69b4", "#2C2B32", "#ffb6d9"),
	"Pastel" = list("#ffc8e4", "#c9e7ff", "#ffffff", "#e6d3ff", "#fff3b8"),
))

/datum/action/cooldown/bimbo_restyle/Activate(atom/target)
	var/mob/living/carbon/human/stylist = owner
	if(!istype(stylist))
		return FALSE
	var/scheme = tgui_input_list(stylist, "Which look are we going for?", "Makeover", GLOB.bimbo_makeover_schemes)
	if(!scheme || QDELETED(src) || owner != stylist || !IsAvailable())
		return FALSE
	var/restyled = bimbo_fashion_vest_swap(stylist) ? 1 : 0
	restyled += bimbo_makeover_inventory(stylist, GLOB.bimbo_makeover_schemes[scheme])
	if(!restyled)
		stylist.balloon_alert(stylist, "nothing takes the color!")
		to_chat(stylist, span_purple("You try really hard to make your stuff cuter, but none of it, like, wants to change color. Rude."))
		return FALSE
	playsound(stylist, 'sound/effects/spray.ogg', 15, TRUE, -4)
	stylist.visible_message(
		span_notice("[stylist] gives [stylist.p_their()] things a quick makeover."),
		span_purple(pick("So much cuter!", "Perfect. You're, like, a genius at this.", "Ooh, it's totally you now.")),
	)
	StartCooldown()
	return TRUE

/**
 * Recolors every GAGS item [holder] carries with [palette], cycling through it for items with more colors.
 * Body parts, organs, implants and anything carried by another mob (like a pet in a holder) are left alone.
 * Returns how many things changed.
 */
/proc/bimbo_makeover_inventory(mob/living/carbon/human/holder, list/palette)
	. = 0
	var/list/carried = holder.get_all_contents()
	// MODsuit parts follow their suit's paint, so they are only painted through the suit
	var/list/suit_parts = list()
	var/obj/item/mod/control/suit = holder.back
	if(istype(suit))
		. += suit.fit_lustwish_modules(holder)
		if(suit.bimbo_paint(palette))
			.++
	for(var/obj/item/mod/control/carried_suit in carried)
		suit_parts |= carried_suit.get_parts(all = TRUE)
	for(var/obj/item/item in carried)
		if(item.item_flags & ABSTRACT)
			continue
		if(isbodypart(item) || isorgan(item) || istype(item, /obj/item/implant) || istype(item, /obj/item/mod) || (item in suit_parts))
			continue
		if(get(item.loc, /mob) != holder)
			continue
		if(!item.greyscale_config || !item.greyscale_colors)
			continue
		var/color_count = length(SSgreyscale.ParseColorString(item.greyscale_colors))
		if(!color_count)
			continue
		var/colors = ""
		for(var/i in 1 to color_count)
			colors += palette[(i - 1) % length(palette) + 1]
		if(colors == item.greyscale_colors)
			continue
		item.set_greyscale(colors)
		item.update_slot_icon()
		.++

/// Paints a GAGS MODsuit with [palette]. Returns TRUE if the suit takes GAGS paint.
/obj/item/mod/control/proc/bimbo_paint(list/palette)
	var/datum/mod_gags_skin/entry = get_gags_skin()
	if(!entry)
		return FALSE
	var/config_type = entry.config_for(get_source_icon())
	var/datum/greyscale_config/config = SSgreyscale.configurations["[config_type]"]
	if(!config)
		return FALSE
	var/colors = ""
	for(var/i in 1 to config.expected_colors)
		colors += palette[(i - 1) % length(palette) + 1]
	if(colors != greyscale_colors)
		set_gags_colors(colors)
	return TRUE
