/// Issue each accessory once per suit. Removing one at a workbench is a deliberate choice.
/obj/item/mod/control
	var/list/lustwish_issued

/obj/item/mod/control/proc/fit_lustwish_modules(mob/living/carbon/human/holder)
	if(!holder || wearer != holder || holder.back != src || !holder.mob_consents(/datum/preference/toggle/erp) || !holder.mob_consents(/datum/preference/toggle/erp/sex_toy))
		return 0
	var/added = 0
	for(var/module_path in list(/obj/item/mod/module/lustwish_accessory/plug, /obj/item/mod/module/lustwish_accessory/gag, /obj/item/mod/module/lustwish_accessory/vibrator))
		if(LAZYFIND(lustwish_issued, module_path) || (locate(module_path) in modules))
			continue
		var/obj/item/mod/module/lustwish_accessory/accessory = new module_path(src)
		if(!install(accessory, holder, silent = TRUE))
			qdel(accessory)
			continue
		LAZYADD(lustwish_issued, module_path)
		added++
	if(added)
		to_chat(holder, span_notice("Your MODsuit has new LustWish accessories. Use the MOD panel to extend or retract them."))
		SStgui.update_uis(src)
	return added

/// The wearer controls each accessory with its normal MOD toggle.
/obj/item/mod/module/lustwish_accessory
	abstract_type = /obj/item/mod/module/lustwish_accessory
	module_type = MODULE_TOGGLE
	complexity = 0
	idle_power_cost = 0
	active_power_cost = 0
	use_energy_cost = 0
	required_slots = list(ITEM_SLOT_OCLOTHING)
	var/extend_text
	var/retract_text
	var/arousal_limit = 0
	var/arousal_rate = 0
	var/pleasure_rate = 0

/obj/item/mod/module/lustwish_accessory/Initialize(mapload)
	. = ..()
	incompatible_modules = list(type)

/obj/item/mod/module/lustwish_accessory/proc/wearer_ready()
	var/mob/living/carbon/human/holder = mod?.wearer
	return holder?.client && holder.stat != DEAD && holder.mob_consents(/datum/preference/toggle/erp) && holder.mob_consents(/datum/preference/toggle/erp/sex_toy) && has_required_parts(mod.mod_parts, need_active = TRUE)

/obj/item/mod/module/lustwish_accessory/activate(mob/activator)
	if(active || activator != mod?.wearer || !wearer_ready())
		return FALSE
	return ..()

/obj/item/mod/module/lustwish_accessory/on_activation(mob/activator)
	to_chat(mod.wearer, span_userlove(extend_text))

/obj/item/mod/module/lustwish_accessory/on_deactivation(mob/activator, display_message = TRUE, deleting = FALSE)
	if(mod?.wearer && !deleting)
		to_chat(mod.wearer, span_notice(retract_text))

/obj/item/mod/module/lustwish_accessory/on_unequip()
	if(active)
		deactivate()

/obj/item/mod/module/lustwish_accessory/on_part_deactivation(deleting = FALSE)
	if(active)
		deactivate(deleting = deleting)

/obj/item/mod/module/lustwish_accessory/on_active_process(seconds_per_tick)
	if(!wearer_ready())
		deactivate()
		return
	var/mob/living/carbon/human/holder = mod.wearer
	if(holder.arousal < arousal_limit)
		holder.adjust_arousal(arousal_rate * seconds_per_tick)
		holder.adjust_pleasure(pleasure_rate * seconds_per_tick)

/obj/item/mod/module/lustwish_accessory/plug
	name = "\improper MOD LustWish plug module"
	desc = "A retractable plug built into the suit lining. Requires a sealed chestpiece."
	icon = /obj/item/clothing/sextoy/buttplug::icon
	icon_state = /obj/item/clothing/sextoy/buttplug::icon_state
	extend_text = "A soft click at the small of your back. The plug slides into place."
	retract_text = "The plug draws back into the lining with a quiet click."
	arousal_limit = 30
	arousal_rate = 0.6
	pleasure_rate = 0.7

/obj/item/mod/module/lustwish_accessory/vibrator
	name = "\improper MOD LustWish vibrator module"
	desc = "A discreet vibrator tucked into the suit lining. Requires a sealed chestpiece."
	icon = /obj/item/clothing/sextoy/vibrator::icon
	icon_state = /obj/item/clothing/sextoy/vibrator::icon_state
	extend_text = "You feel a faint buzz against your hips. It settles into a steady hum."
	retract_text = "The hum winds down and stops."
	arousal_limit = 40
	arousal_rate = 0.7
	pleasure_rate = 0.7

/obj/item/mod/module/lustwish_accessory/gag
	name = "\improper MOD LustWish gag module"
	desc = "A retractable gag that muffles speech while the helmet is sealed."
	icon = /obj/item/clothing/mask/ballgag::icon
	icon_state = /obj/item/clothing/mask/ballgag::icon_state
	required_slots = list(ITEM_SLOT_HEAD)
	extend_text = "Something clicks inside your helmet. The gag presses past your lips, cutting you off with a muffled mmph."
	retract_text = "The gag folds back into the chin guard. You can speak freely again."

/obj/item/mod/module/lustwish_accessory/gag/on_activation(mob/activator)
	. = ..()
	RegisterSignal(mod.wearer, COMSIG_MOB_SAY, PROC_REF(muffle))

/obj/item/mod/module/lustwish_accessory/gag/on_deactivation(mob/activator, display_message = TRUE, deleting = FALSE)
	if(mod?.wearer)
		UnregisterSignal(mod.wearer, COMSIG_MOB_SAY)
	return ..()

/obj/item/mod/module/lustwish_accessory/gag/proc/muffle(mob/source, list/speech_args)
	SIGNAL_HANDLER
	if(active && source == mod?.wearer && wearer_ready())
		speech_args[SPEECH_MESSAGE] = pick("Mmph!", "Mm-mm.", "Mmm?")

// What a Bimbonium overdose turns your clothes and ID into.

/obj/item/clothing/under/stripper_outfit/bimbo
	desc = "Glossy latex and very little of it. It used to be a much more sensible piece of clothing."

/obj/item/clothing/under/stripper_outfit/bimbo/Initialize(mapload)
	. = ..()
	// The Latex skin is already in LustWish colors
	for(var/datum/component/reskinable_item/reskin as anything in GetComponents(/datum/component/reskinable_item))
		reskin.set_skin_by_name(BIMBO_STRIPPER_SKIN)

/// The collar the overwrite locks on. Indestructible, and it won't come off.
/obj/item/clothing/neck/human_petcollar/bimbo
	name = "collar"
	desc = "A glossy black collar with a purple heart-shaped tag. It doesn't seem to have a clasp anymore."
	greyscale_colors = BIMBO_COLLAR_COLORS
	// Only spawned by the makeover, never mapped, so it needs no map preview icon.
	flags_1 = parent_type::flags_1 | NO_NEW_GAGS_PREVIEW_1
	tagname = BIMBO_ID_ASSIGNMENT
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF

/obj/item/clothing/neck/human_petcollar/bimbo/Initialize(mapload)
	. = ..()
	name = "[initial(name)] - [tagname]"

/obj/item/clothing/neck/human_petcollar/bimbo/equipped(mob/user, slot)
	. = ..()
	if(slot & ITEM_SLOT_NECK)
		ADD_TRAIT(src, TRAIT_NODROP, BIMBO_TRAIT_SOURCE)

/obj/item/clothing/shoes/high_heels/bimbo
	name = "pink high heels"
	desc = "Tall, glossy and pink. They used to be a much more sensible pair of shoes."
	greyscale_colors = BIMBO_LUSTWISH_PINK
	flags_1 = parent_type::flags_1 | NO_NEW_GAGS_PREVIEW_1

/// Cosmetic trim for the makeover. Applied as an override, so the card keeps its real trim and access underneath.
/datum/id_trim/maverick_bimbo
	assignment = BIMBO_ID_ASSIGNMENT
	trim_icon = 'modular_~maverick/icons/obj/card/bimbo_trim.dmi'
	trim_state = "trim_slut"
	department_color = BIMBO_MAKEOVER_PINK
	subdepartment_color = BIMBO_MAKEOVER_PINK
	department_state = "department"
	sechud_icon = 'modular_~maverick/icons/obj/card/bimbo_hud.dmi'
	sechud_icon_state = "hudslut"

// Trim overrides only carry the sechud icon state, not the file. Point at our file while the makeover state is showing.
/obj/item/card/id/advanced/get_trim_sechud_icon()
	if(sechud_icon_state_override == "hudslut")
		return 'modular_~maverick/icons/obj/card/bimbo_hud.dmi'
	return ..()
