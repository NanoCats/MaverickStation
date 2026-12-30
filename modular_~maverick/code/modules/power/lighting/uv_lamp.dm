// The UV lamp: one item that fits any bulb or tube socket. A lit UV fixture hurts vampires in its light.
// The fixture keeps the lamp's identity in uv_lamp, separate from which socket type it has (light_type).
// The burn itself lives in modular_~maverick/code/modules/antagonists/bloodsucker/uv_exposure.dm.

/// Lit, intact UV fixtures. Vampires check this short list, so nothing scans every light on the station.
GLOBAL_LIST_EMPTY(uv_lit_lamps)

/obj/item/light/uv
	name = "UV lamp"
	desc = "A violet replacement lamp that fits any bulb or tube socket."
	icon_state = "lbulb"
	base_state = "lbulb"
	icon_angle = -90
	worn_icon = "lbulb"
	inhand_icon_state = "contvapour"
	lefthand_file = 'icons/mob/inhands/equipment/medical_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/medical_righthand.dmi'
	color = UV_LAMP_COLOUR
	brightness = 4
	custom_materials = list(
		/datum/material/glass = SMALL_MATERIAL_AMOUNT * 2,
		/datum/material/iron = SMALL_MATERIAL_AMOUNT,
	)

/obj/item/light/uv/examine(mob/user)
	. = ..()
	. += span_notice("It is an ultraviolet lamp. Vampires burn in its light.")

/obj/machinery/light
	/// TRUE while a UV lamp sits in this socket, lit or not.
	var/uv_lamp = FALSE
	/// Set only while a UV lamp is being inserted: the socket's own lamp type.
	var/uv_socket_type

/// TRUE for ordinary bulb and tube sockets.
/obj/machinery/light/proc/accepts_uv_lamp()
	return ispath(light_type, /obj/item/light/tube) || ispath(light_type, /obj/item/light/bulb)

/// TRUE while this fixture is a lit, intact UV lamp on main power.
/obj/machinery/light/proc/uv_active()
	return uv_lamp && on && status == LIGHT_OK

/// How far this fixture's UV reaches right now, in tiles.
/obj/machinery/light/proc/uv_reach()
	return max(1, round(light_range * UV_LAMP_REACH_MULT))

/obj/machinery/light/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/light/uv) || !accepts_uv_lamp())
		return ..()
	// Let the normal insertion code run with the UV lamp as this socket's lamp type.
	uv_socket_type = light_type
	light_type = tool.type
	. = ..()
	light_type = uv_socket_type
	uv_socket_type = null
	if(. != ITEM_INTERACT_SUCCESS)
		return
	uv_lamp = TRUE
	brightness = initial(brightness)
	update(trigger = FALSE, play_sound = FALSE)

/// Hand back a UV lamp as a UV lamp, burned or broken ones too, and the socket's own lamp otherwise.
/obj/machinery/light/drop_light_tube(mob/user)
	var/entry_type = light_type
	if(uv_lamp)
		light_type = /obj/item/light/uv
	else if(uv_socket_type)
		light_type = uv_socket_type
	uv_lamp = FALSE
	. = ..()
	light_type = entry_type

/obj/machinery/light/update(trigger = TRUE, play_sound = TRUE)
	// An empty socket holds no lamp. Covers light replacers, which empty the socket without dropping anything.
	if(status == LIGHT_EMPTY)
		uv_lamp = FALSE
	if(!uv_lamp)
		. = ..()
		update_uv_registration()
		return
	var/old_colour = bulb_colour
	var/old_nightshift_colour = nightshift_light_color
	bulb_colour = UV_LAMP_COLOUR
	nightshift_light_color = UV_LAMP_COLOUR
	. = ..()
	bulb_colour = old_colour
	nightshift_light_color = old_nightshift_colour
	update_uv_registration()

/obj/machinery/light/proc/update_uv_registration()
	if(uv_active())
		GLOB.uv_lit_lamps |= src
	else
		GLOB.uv_lit_lamps -= src

/obj/machinery/light/update_overlays()
	. = ..()
	if(!uv_active() || flickering || low_power_mode || major_emergency)
		return
	var/area/local_area = get_room_area()
	if(local_area?.fire)
		return
	var/mutable_appearance/uv_glow = mutable_appearance(overlay_icon, base_state)
	uv_glow.color = UV_LAMP_COLOUR
	. += uv_glow

/obj/machinery/light/examine(mob/user)
	. = ..()
	if(uv_lamp)
		. += span_notice("It holds an ultraviolet lamp.")

/obj/machinery/light/Destroy()
	GLOB.uv_lit_lamps -= src
	return ..()

/// TRUE if a lit UV fixture can shine on this turf.
/proc/uv_light_reaches(turf/target_turf)
	if(!target_turf)
		return FALSE
	for(var/obj/machinery/light/lamp as anything in GLOB.uv_lit_lamps)
		if(!lamp.uv_active())
			continue
		var/turf/lamp_turf = get_turf(lamp)
		if(!lamp_turf || lamp_turf.z != target_turf.z)
			continue
		if(get_dist(lamp_turf, target_turf) > lamp.uv_reach())
			continue
		if(maverick_has_sightline(lamp_turf, target_turf))
			return TRUE
	return FALSE
