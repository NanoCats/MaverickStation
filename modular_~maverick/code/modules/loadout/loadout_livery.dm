// One colour choice in the loadout paints the whole kit. Leadership asked to be
// able to say "make this gun pink and green" once and have the case match.
//
// The loadout parent already paints the equipped item itself from
// INFO_GREYSCALE. All this adds is pushing the same choice down into whatever
// is packed inside it, so a gun case comes out matching the gun it holds.

/**
 * Paints one atom to a livery, if it is colourable at all.
 *
 * Takes already-parsed colours so a caller painting a container full of items
 * parses once rather than once per item. An item whose config wants more
 * channels than were picked repeats the last colour, and one wanting fewer
 * takes the first few, so a two colour choice still lands on a three channel
 * case.
 *
 * Arguments:
 * * thing - the atom to paint.
 * * picked - list of colour strings, already parsed.
 *
 * Returns TRUE if it painted something.
 */
/proc/paint_livery(atom/thing, list/picked)
	if(isnull(thing?.greyscale_config) || !length(picked))
		return FALSE
	// Only repaint what a player is allowed to repaint. Anything with a fixed
	// livery, such as the evil-variant Carwo guns, is left alone on purpose.
	if(!(thing.flags_1 & IS_PLAYER_COLORABLE_1))
		return FALSE
	var/datum/greyscale_config/config = SSgreyscale.configurations["[thing.greyscale_config]"]
	if(isnull(config) || config.expected_colors <= 0)
		return FALSE
	var/list/applied = list()
	for(var/i in 1 to config.expected_colors)
		applied += picked[min(i, length(picked))]
	thing.set_greyscale(applied)
	return TRUE

/datum/loadout_item/weaponry/on_equip_item(obj/item/equipped_item, list/item_details, mob/living/carbon/human/equipper, datum/outfit/outfit, visuals_only = FALSE)
	. = ..()
	// The preference preview dummy calls this without a real item
	if(isnull(equipped_item))
		return
	// A custom name or description belongs to the gun. The case keeps its own label, so it still says what
	// it was packed to hold, and only takes the gun's name in quotes so the owner can tell it apart.
	if(istype(equipped_item, /obj/item/storage/toolbox/guncase))
		var/obj/item/gun/packed_gun = locate() in equipped_item
		if(packed_gun)
			if(item_details?[INFO_NAMED])
				packed_gun.name = equipped_item.name
				equipped_item.name = "\"[packed_gun.name]\" gunset"
			if(item_details?[INFO_DESCRIBED])
				packed_gun.desc = equipped_item.desc
				equipped_item.desc = initial(equipped_item.desc)
			if(item_details?[INFO_NAMED] || item_details?[INFO_DESCRIBED])
				ADD_TRAIT(packed_gun, TRAIT_WAS_RENAMED, TRAIT_SOURCE_LOADOUT)
				packed_gun.AddElement(/datum/element/examined_when_worn)
				SEND_SIGNAL(packed_gun, COMSIG_NAME_CHANGED)
	// Stamp a locking case to whoever it was issued to, the way a claimed personal locker is. Applies to
	// any gun case with a lock, so a Carwo gunset picked in the loadout belongs to its owner rather than
	// staying on the public setting it ships with. Skipped for the loadout preview dummy, which has no
	// real name worth keying to.
	if(!visuals_only && !istype(equipper, /mob/living/carbon/human/dummy) && istype(equipped_item, /obj/item/storage/toolbox/guncase))
		var/obj/item/storage/toolbox/guncase/issued_case = equipped_item
		if(issued_case.case_lock)
			issued_case.keyed_to = equipper?.real_name

	var/colors = item_details?[INFO_GREYSCALE]
	// Unchanged from the item's own default means nothing was picked, so leave everything inside at its
	// stock colours. Painting the case's colours over a gun with different channels looked wrong.
	if(!colors || colors == initial(equipped_item.greyscale_colors))
		return
	var/list/picked = SSgreyscale.ParseColorString(colors)
	if(!length(picked))
		return
	for(var/atom/thing as anything in equipped_item.get_all_contents())
		if(thing == equipped_item)
			continue
		paint_livery(thing, picked)
