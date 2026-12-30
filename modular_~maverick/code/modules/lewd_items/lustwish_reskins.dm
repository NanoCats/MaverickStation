// Skyrat's LustWish items each built their own alt-click colour picker. Every picker kept its icons in a
// static list filled by whichever instance spawned first, so a subtype with other sprites (the donator
// headphones, the signal egg, the double dildo) could fill it for everyone and blank the radial icons.
// They also never reached the loadout, which only knows about the reskinable_item component.
// This moves the pickers onto that component. Each item keeps building its own icon_state from its
// colour var, so on and off states (and any other state) keep working for every skin.

/datum/atom_skin/lustwish
	abstract_type = /datum/atom_skin/lustwish
	// The items set their own worn and inhand states from their colour var
	change_worn_icon_state = FALSE
	/// The colour or design key the item builds its icon_state from
	var/skin_key

/datum/atom_skin/lustwish/apply(atom/apply_to, mob/user)
	. = ..()
	set_skin_key(apply_to, skin_key)

/datum/atom_skin/lustwish/clear_skin(atom/clear_from)
	. = ..()
	set_skin_key(clear_from, null)

/// Writes the key into the item's own colour var, or puts the default back when the key is null.
/// Also marks the item's old picker as used, so the item's own alt-click moves on to its next option.
/datum/atom_skin/lustwish/proc/set_skin_key(atom/target, key)
	return

// Kinky headphones

/obj/item/clothing/ears/kinky_headphones/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/kinkphones)

/datum/atom_skin/lustwish/kinkphones
	abstract_type = /datum/atom_skin/lustwish/kinkphones
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_clothing/lewd_ears.dmi'

/datum/atom_skin/lustwish/kinkphones/set_skin_key(atom/target, key)
	var/obj/item/clothing/ears/kinky_headphones/phones = target
	phones.current_kinkphones_color = key || initial(phones.current_kinkphones_color)
	phones.color_changed = !isnull(key)

/datum/atom_skin/lustwish/kinkphones/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "kinkphones_pink_off"

/datum/atom_skin/lustwish/kinkphones/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "kinkphones_teal_off"

// Kinky blindfold

/obj/item/clothing/glasses/blindfold/kinky/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/kinkfold)

/datum/atom_skin/lustwish/kinkfold
	abstract_type = /datum/atom_skin/lustwish/kinkfold
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_clothing/lewd_eyes.dmi'

/datum/atom_skin/lustwish/kinkfold/set_skin_key(atom/target, key)
	var/obj/item/clothing/glasses/blindfold/kinky/blindfold = target
	blindfold.current_kinkfold_color = key || initial(blindfold.current_kinkfold_color)
	blindfold.color_changed = !isnull(key)

/datum/atom_skin/lustwish/kinkfold/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "kblindfold_pink"

/datum/atom_skin/lustwish/kinkfold/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "kblindfold_teal"

// Hypnotic goggles

/obj/item/clothing/glasses/hypno/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/hypnogoggles)

/datum/atom_skin/lustwish/hypnogoggles
	abstract_type = /datum/atom_skin/lustwish/hypnogoggles
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_clothing/lewd_eyes.dmi'

/datum/atom_skin/lustwish/hypnogoggles/set_skin_key(atom/target, key)
	var/obj/item/clothing/glasses/hypno/goggles = target
	goggles.current_hypnogoggles_color = key || initial(goggles.current_hypnogoggles_color)
	goggles.color_changed = !isnull(key)

/datum/atom_skin/lustwish/hypnogoggles/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "hypnogoggles_pink"

/datum/atom_skin/lustwish/hypnogoggles/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "hypnogoggles_teal"

// Shiny maid apron

/obj/item/clothing/accessory/lewdapron/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/lewdapron)

/datum/atom_skin/lustwish/lewdapron
	abstract_type = /datum/atom_skin/lustwish/lewdapron
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/lewdapron/set_skin_key(atom/target, key)
	var/obj/item/clothing/accessory/lewdapron/apron = target
	apron.current_color = key || initial(apron.current_color)
	apron.color_changed = !isnull(key)

/datum/atom_skin/lustwish/lewdapron/red
	preview_name = "Red"
	skin_key = "red"
	new_icon_state = "lewdapron_red"

/datum/atom_skin/lustwish/lewdapron/green
	preview_name = "Green"
	skin_key = "green"
	new_icon_state = "lewdapron_green"

/datum/atom_skin/lustwish/lewdapron/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "lewdapron_pink"

/datum/atom_skin/lustwish/lewdapron/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "lewdapron_teal"

/datum/atom_skin/lustwish/lewdapron/yellow
	preview_name = "Yellow"
	skin_key = "yellow"
	new_icon_state = "lewdapron_yellow"

// Shackles

/obj/item/clothing/suit/straight_jacket/shackles/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/shackles)

/datum/atom_skin/lustwish/shackles
	abstract_type = /datum/atom_skin/lustwish/shackles
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_clothing/lewd_suits.dmi'

/datum/atom_skin/lustwish/shackles/set_skin_key(atom/target, key)
	var/obj/item/clothing/suit/straight_jacket/shackles/shackles = target
	shackles.current_color = key || initial(shackles.current_color)
	shackles.color_changed = !isnull(key)

/datum/atom_skin/lustwish/shackles/metal
	preview_name = "Metal"
	skin_key = "metal"
	new_icon_state = "shackles_metal"

/datum/atom_skin/lustwish/shackles/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "shackles_pink"

/datum/atom_skin/lustwish/shackles/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "shackles_teal"

// Deprivation helmet

/obj/item/clothing/head/deprivation_helmet/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/dephelmet)

/datum/atom_skin/lustwish/dephelmet
	abstract_type = /datum/atom_skin/lustwish/dephelmet
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_clothing/lewd_hats.dmi'

/datum/atom_skin/lustwish/dephelmet/set_skin_key(atom/target, key)
	var/obj/item/clothing/head/deprivation_helmet/helmet = target
	helmet.current_helmet_color = key || initial(helmet.current_helmet_color)
	helmet.color_changed = !isnull(key)
	helmet.update_mob_action_buttonss()

/datum/atom_skin/lustwish/dephelmet/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "dephelmet_pink"

/datum/atom_skin/lustwish/dephelmet/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "dephelmet_teal"

/datum/atom_skin/lustwish/dephelmet/pink_no_ears
	preview_name = "Pink, No Ears"
	skin_key = "pinkn"
	new_icon_state = "dephelmet_pinkn"

/datum/atom_skin/lustwish/dephelmet/teal_no_ears
	preview_name = "Teal, No Ears"
	skin_key = "tealn"
	new_icon_state = "dephelmet_tealn"

// Latex gasmask

/obj/item/clothing/mask/gas/bdsm_mask/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/bdsm_mask)

/datum/atom_skin/lustwish/bdsm_mask
	abstract_type = /datum/atom_skin/lustwish/bdsm_mask
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_clothing/lewd_masks.dmi'

/datum/atom_skin/lustwish/bdsm_mask/set_skin_key(atom/target, key)
	var/obj/item/clothing/mask/gas/bdsm_mask/mask = target
	mask.current_mask_color = key || initial(mask.current_mask_color)
	mask.color_changed = !isnull(key)
	// The filter pocket only opens on alt-click once the colour is picked
	mask.atom_storage?.click_alt_open = mask.color_changed
	mask.update_mob_action_buttonss()

/datum/atom_skin/lustwish/bdsm_mask/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "mask_pink_off"

/datum/atom_skin/lustwish/bdsm_mask/cyan
	preview_name = "Cyan"
	skin_key = "cyan"
	new_icon_state = "mask_cyan_off"

// Latex sleeping bag

/obj/item/clothing/suit/straight_jacket/kinky_sleepbag/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/sleepbag)

/datum/atom_skin/lustwish/sleepbag
	abstract_type = /datum/atom_skin/lustwish/sleepbag
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_clothing/lewd_suits.dmi'

/datum/atom_skin/lustwish/sleepbag/set_skin_key(atom/target, key)
	var/obj/item/clothing/suit/straight_jacket/kinky_sleepbag/bag = target
	bag.bag_color = key || initial(bag.bag_color)
	bag.color_changed = !isnull(key)

/datum/atom_skin/lustwish/sleepbag/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "sleepbag_pink_deflated_folded"

/datum/atom_skin/lustwish/sleepbag/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "sleepbag_teal_deflated_folded"

// Strapon

/obj/item/clothing/strapon/setup_reskins()
	if(type_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/strapon)

/datum/atom_skin/lustwish/strapon
	abstract_type = /datum/atom_skin/lustwish/strapon
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/strapon/set_skin_key(atom/target, key)
	var/obj/item/clothing/strapon/strapon = target
	strapon.strapon_type = key || initial(strapon.strapon_type)
	strapon.type_changed = !isnull(key)
	strapon.update_mob_action_buttonss()

/datum/atom_skin/lustwish/strapon/avian
	preview_name = "Avian"
	skin_key = "avian"
	new_icon_state = "strapon_avian"

/datum/atom_skin/lustwish/strapon/canine
	preview_name = "Canine"
	skin_key = "canine"
	new_icon_state = "strapon_canine"

/datum/atom_skin/lustwish/strapon/dragon
	preview_name = "Dragon"
	skin_key = "dragon"
	new_icon_state = "strapon_dragon"

/datum/atom_skin/lustwish/strapon/equine
	preview_name = "Equine"
	skin_key = "equine"
	new_icon_state = "strapon_equine"

/datum/atom_skin/lustwish/strapon/human
	preview_name = "Human"
	skin_key = "human"
	new_icon_state = "strapon_human"

// Vibrating egg. The signal egg has its own sprites, so it gets its own set.

/obj/item/clothing/sextoy/eggvib/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/eggvib)

/datum/atom_skin/lustwish/eggvib
	abstract_type = /datum/atom_skin/lustwish/eggvib
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/eggvib/set_skin_key(atom/target, key)
	var/obj/item/clothing/sextoy/eggvib/egg = target
	egg.current_color = key || initial(egg.current_color)
	egg.color_changed = !isnull(key)

/datum/atom_skin/lustwish/eggvib/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "eggvib_pink_off"

/datum/atom_skin/lustwish/eggvib/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "eggvib_teal_off"

/obj/item/clothing/sextoy/eggvib/signalvib/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/signalvib)

/datum/atom_skin/lustwish/signalvib
	abstract_type = /datum/atom_skin/lustwish/signalvib
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/signalvib/set_skin_key(atom/target, key)
	var/obj/item/clothing/sextoy/eggvib/signalvib/egg = target
	egg.current_color = key || initial(egg.current_color)
	egg.color_changed = !isnull(key)

/datum/atom_skin/lustwish/signalvib/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "signalvib_pink_low_off"

/datum/atom_skin/lustwish/signalvib/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "signalvib_teal_low_off"

// Buttplug

/obj/item/clothing/sextoy/buttplug/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/buttplug)

/datum/atom_skin/lustwish/buttplug
	abstract_type = /datum/atom_skin/lustwish/buttplug
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/buttplug/set_skin_key(atom/target, key)
	var/obj/item/clothing/sextoy/buttplug/plug = target
	plug.current_color = key || initial(plug.current_color)
	plug.color_changed = !isnull(key)
	// The green one glows faintly
	plug.set_light(plug.current_color == "green" ? 0.25 : 0)

/datum/atom_skin/lustwish/buttplug/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "buttplug_pink_small"

/datum/atom_skin/lustwish/buttplug/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "buttplug_teal_small"

/datum/atom_skin/lustwish/buttplug/tail
	preview_name = "Tail"
	skin_key = "tail"
	new_icon_state = "buttplug_tail_small"

/datum/atom_skin/lustwish/buttplug/yellow
	preview_name = "Yellow"
	skin_key = "yellow"
	new_icon_state = "buttplug_yellow_small"

/datum/atom_skin/lustwish/buttplug/metal
	preview_name = "Metal"
	skin_key = "metal"
	new_icon_state = "buttplug_metal_small"

/datum/atom_skin/lustwish/buttplug/green
	preview_name = "Green"
	skin_key = "green"
	new_icon_state = "buttplug_green_small"

// Dildo. The custom, double and double end dildos have their own sprites and are left alone.

/obj/item/clothing/sextoy/dildo/setup_reskins()
	if(color_changed || !change_sprite || side_double)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/dildo)

/obj/item/clothing/sextoy/dildo/custom_dildo/setup_reskins()
	return

/datum/atom_skin/lustwish/dildo
	abstract_type = /datum/atom_skin/lustwish/dildo
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/dildo/set_skin_key(atom/target, key)
	var/obj/item/clothing/sextoy/dildo/dildo = target
	dildo.current_type = key || initial(dildo.current_type)
	dildo.color_changed = !isnull(key)

/datum/atom_skin/lustwish/dildo/avian
	preview_name = "Avian"
	skin_key = "avian"
	new_icon_state = "dildo_avian"

/datum/atom_skin/lustwish/dildo/canine
	preview_name = "Canine"
	skin_key = "canine"
	new_icon_state = "dildo_canine"

/datum/atom_skin/lustwish/dildo/equine
	preview_name = "Equine"
	skin_key = "equine"
	new_icon_state = "dildo_equine"

/datum/atom_skin/lustwish/dildo/dragon
	preview_name = "Dragon"
	skin_key = "dragon"
	new_icon_state = "dildo_dragon"

/datum/atom_skin/lustwish/dildo/human
	preview_name = "Human"
	skin_key = "human"
	new_icon_state = "dildo_human"

/datum/atom_skin/lustwish/dildo/tentacle
	preview_name = "Tentacle"
	skin_key = "tentacle"
	new_icon_state = "dildo_tentacle"

// Vibrator

/obj/item/clothing/sextoy/vibrator/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/vibrator)

/datum/atom_skin/lustwish/vibrator
	abstract_type = /datum/atom_skin/lustwish/vibrator
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/vibrator/set_skin_key(atom/target, key)
	var/obj/item/clothing/sextoy/vibrator/vibrator = target
	vibrator.current_color = key || initial(vibrator.current_color)
	vibrator.color_changed = !isnull(key)

/datum/atom_skin/lustwish/vibrator/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "vibrator_pink_off"

/datum/atom_skin/lustwish/vibrator/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "vibrator_teal_off"

/datum/atom_skin/lustwish/vibrator/red
	preview_name = "Red"
	skin_key = "red"
	new_icon_state = "vibrator_red_off"

/datum/atom_skin/lustwish/vibrator/yellow
	preview_name = "Yellow"
	skin_key = "yellow"
	new_icon_state = "vibrator_yellow_off"

/datum/atom_skin/lustwish/vibrator/green
	preview_name = "Green"
	skin_key = "green"
	new_icon_state = "vibrator_green_off"

// Vibrating ring

/obj/item/clothing/sextoy/vibroring/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/vibroring)

/datum/atom_skin/lustwish/vibroring
	abstract_type = /datum/atom_skin/lustwish/vibroring
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/vibroring/set_skin_key(atom/target, key)
	var/obj/item/clothing/sextoy/vibroring/ring = target
	ring.current_color = key || initial(ring.current_color)
	ring.color_changed = !isnull(key)

/datum/atom_skin/lustwish/vibroring/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "vibroring_pink_off"

/datum/atom_skin/lustwish/vibroring/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "vibroring_teal_off"

// Fleshlight. The bluespace one comes fixed as teal.

/obj/item/clothing/sextoy/fleshlight/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/fleshlight)

/datum/atom_skin/lustwish/fleshlight
	abstract_type = /datum/atom_skin/lustwish/fleshlight
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/fleshlight/set_skin_key(atom/target, key)
	var/obj/item/clothing/sextoy/fleshlight/fleshlight = target
	fleshlight.current_color = key || initial(fleshlight.current_color)
	fleshlight.color_changed = !isnull(key)

/datum/atom_skin/lustwish/fleshlight/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "fleshlight_pink"

/datum/atom_skin/lustwish/fleshlight/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "fleshlight_teal"

/datum/atom_skin/lustwish/fleshlight/green
	preview_name = "Green"
	skin_key = "green"
	new_icon_state = "fleshlight_green"

/datum/atom_skin/lustwish/fleshlight/red
	preview_name = "Red"
	skin_key = "red"
	new_icon_state = "fleshlight_red"

/datum/atom_skin/lustwish/fleshlight/yellow
	preview_name = "Yellow"
	skin_key = "yellow"
	new_icon_state = "fleshlight_yellow"

// Spanking pad

/obj/item/spanking_pad/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/spankpad)

/datum/atom_skin/lustwish/spankpad
	abstract_type = /datum/atom_skin/lustwish/spankpad
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/spankpad/set_skin_key(atom/target, key)
	var/obj/item/spanking_pad/pad = target
	pad.current_color = key || initial(pad.current_color)
	pad.color_changed = !isnull(key)

/datum/atom_skin/lustwish/spankpad/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "spankpad_pink"

/datum/atom_skin/lustwish/spankpad/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "spankpad_teal"

// Leather whip. Its form (whip or crotch rope) is still picked on the alt-click after the colour.

/obj/item/clothing/mask/leatherwhip/setup_reskins()
	if(color_changed)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/lustwish/leatherwhip)

/datum/atom_skin/lustwish/leatherwhip
	abstract_type = /datum/atom_skin/lustwish/leatherwhip
	new_icon = 'modular_skyrat/modules/modular_items/lewd_items/icons/obj/lewd_items/lewd_items.dmi'

/datum/atom_skin/lustwish/leatherwhip/set_skin_key(atom/target, key)
	var/obj/item/clothing/mask/leatherwhip/whip = target
	whip.current_whip_color = key || initial(whip.current_whip_color)
	whip.color_changed = !isnull(key)

/datum/atom_skin/lustwish/leatherwhip/pink
	preview_name = "Pink"
	skin_key = "pink"
	new_icon_state = "leather_whip_pink_hard"

/datum/atom_skin/lustwish/leatherwhip/teal
	preview_name = "Teal"
	skin_key = "teal"
	new_icon_state = "leather_whip_teal_hard"
