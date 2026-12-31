// The UV lamp, sold as a full-spectrum "health" LED: a tube and a bulb that fit the normal sockets and floodlights.
// A lit UV fixture hurts vampires in its light. Fixtures keep the lamp's identity in uv_lamp, since they do not keep
// the item itself. The burn lives in modular_~maverick/code/modules/antagonists/bloodsucker/uv_exposure.dm.

#define UV_LAMP_ICON 'modular_~maverick/icons/obj/lighting/uv_lamp.dmi'
#define LED_LAMP_PITCH(sun) "This modern full-spectrum LED light combines phosphor-converted white diodes with targeted monochromatic red diodes to [sun] for a variety of health benefits in terrestrial organisms."
/// Floodlight off setting. The floodlight's own define is undefined at the end of its file.
#define UV_FLOODLIGHT_OFF 1

/// Lit, intact UV light sources. Vampires check this short list, so nothing scans every light on the station.
GLOBAL_LIST_EMPTY(uv_lit_lamps)

/obj/item/light
	/// TRUE for the full-spectrum LED lamps. They are plastic: they do not break underfoot, and break into scraps.
	var/led_lamp = FALSE

/obj/item/light/tube/uv
	name = "full-spectrum LED tube"
	icon = UV_LAMP_ICON
	led_lamp = TRUE
	custom_materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2)

/obj/item/light/bulb/uv
	name = "full-spectrum LED bulb"
	icon = UV_LAMP_ICON
	led_lamp = TRUE
	custom_materials = list(/datum/material/plastic = SMALL_MATERIAL_AMOUNT * 2)

/obj/item/light/Initialize(mapload)
	. = ..()
	if(led_lamp)
		qdel(GetComponent(/datum/component/caltrop))

/obj/item/light/on_entered(datum/source, atom/movable/moving_atom)
	if(led_lamp)
		return
	return ..()

/// Plastic snaps instead of shattering, and leaves blunt scraps.
/obj/item/light/shatter(target)
	if(!led_lamp)
		return ..()
	if(status != LIGHT_OK && status != LIGHT_BURNED)
		return
	visible_message(span_danger("[src] snaps apart."), span_hear("You hear plastic snap."))
	status = LIGHT_BROKEN
	playsound(loc, 'sound/effects/snap.ogg', 50, TRUE)
	if(length(reagents?.reagent_list))
		reagents.expose(target, TOUCH)
	update_appearance(UPDATE_DESC | UPDATE_ICON)

/obj/item/light/update_desc()
	. = ..()
	if(!led_lamp)
		return
	switch(status)
		if(LIGHT_OK)
			desc = LED_LAMP_PITCH("mimic sunlight")
		if(LIGHT_BROKEN)
			desc = "Plastic scraps from a broken [name]."

/obj/item/light/examine(mob/user)
	. = ..()
	if(!led_lamp || status != LIGHT_OK)
		return
	var/list/lines = .
	var/line_index = lines.Find("<i>[desc]</i>")
	if(line_index)
		lines[line_index] = "<i>[LED_LAMP_PITCH("<span style='color:[UV_LAMP_COLOUR]'>mimic sunlight</span>")]</i>"

/obj/machinery
	/// TRUE while this holds a UV lamp, lit or not. Used by light fixtures and floodlights.
	var/uv_lamp = FALSE

/// TRUE while this is a lit, intact UV light source.
/obj/machinery/proc/uv_active()
	return FALSE

/// How far this source's UV reaches right now, in tiles.
/obj/machinery/proc/uv_reach()
	return 0

/obj/machinery/proc/update_uv_registration()
	if(uv_active())
		GLOB.uv_lit_lamps |= src
	else
		GLOB.uv_lit_lamps -= src

/obj/machinery/light/uv_active()
	return uv_lamp && on && status == LIGHT_OK

/obj/machinery/light/uv_reach()
	return max(1, round(light_range * UV_LAMP_REACH_MULT))

/// The LED lamp that matches this socket.
/obj/machinery/light/proc/led_lamp_type()
	if(ispath(light_type, /obj/item/light/tube))
		return /obj/item/light/tube/uv
	if(ispath(light_type, /obj/item/light/bulb))
		return /obj/item/light/bulb/uv
	return light_type

/obj/machinery/light/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	var/obj/item/light/lamp = tool
	var/inserting_led = istype(lamp) && lamp.led_lamp && istype(lamp, light_type)
	. = ..()
	if(!inserting_led || !QDELETED(lamp))
		return
	uv_lamp = TRUE
	update(trigger = FALSE, play_sound = FALSE)

/// Hand back an LED lamp as an LED lamp, burned or broken ones too.
/obj/machinery/light/drop_light_tube(mob/user)
	var/socket_type = light_type
	if(uv_lamp)
		light_type = led_lamp_type()
	uv_lamp = FALSE
	. = ..()
	light_type = socket_type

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

/// Violet glass in the socket, lit or not, so a UV fixture is easy to spot. The glow goes violet while lit.
/obj/machinery/light/update_overlays()
	. = ..()
	if(!uv_lamp || status != LIGHT_OK)
		return
	var/list/overlay_list = .
	if(base_state in list("tube", "bulb"))
		overlay_list.Insert(1, mutable_appearance(UV_LAMP_ICON, "uv_glass_[base_state]"))
	if(!uv_active() || flickering || low_power_mode || major_emergency)
		return
	var/area/local_area = get_room_area()
	if(local_area?.fire)
		return
	if(base_state in list("tube", "bulb", "floor"))
		overlay_list += mutable_appearance(UV_LAMP_ICON, "uv_glow_[base_state]")

/obj/machinery/light/examine(mob/user)
	. = ..()
	if(uv_lamp)
		. += span_notice("It holds a full-spectrum LED lamp.")

/obj/machinery/light/Destroy()
	GLOB.uv_lit_lamps -= src
	return ..()

// Floodlights take tubes, so the LED tube fits them too. Two one-line edits in code/modules/power/floodlight.dm hand
// back the right tube through new_floodlight_tube().

/// Makes the tube this floodlight holds, an LED tube if it has one.
/obj/machinery/power/floodlight/proc/new_floodlight_tube(atom/drop_loc)
	var/tube_type = uv_lamp ? /obj/item/light/tube/uv : /obj/item/light/tube
	return new tube_type(drop_loc)

/obj/machinery/power/floodlight/uv_active()
	return uv_lamp && setting > UV_FLOODLIGHT_OFF && !(machine_stat & BROKEN)

/obj/machinery/power/floodlight/uv_reach()
	return max(1, round(light_setting_list[setting] * UV_LAMP_REACH_MULT))

/obj/machinery/power/floodlight/update_light_state()
	if(!uv_lamp)
		return ..()
	set_light(light_setting_list[setting], light_power, UV_LAMP_COLOUR)

/obj/machinery/power/floodlight/change_setting(newval, mob/user)
	. = ..()
	update_uv_registration()
	update_appearance(UPDATE_OVERLAYS)

/obj/machinery/power/floodlight/update_overlays()
	. = ..()
	if(uv_lamp)
		. += mutable_appearance(UV_LAMP_ICON, setting > UV_FLOODLIGHT_OFF ? "uv_floodlight_on" : "uv_floodlight")

/obj/machinery/power/floodlight/examine(mob/user)
	. = ..()
	if(uv_lamp)
		. += span_notice("It holds a full-spectrum LED tube.")

/obj/machinery/power/floodlight/Destroy()
	GLOB.uv_lit_lamps -= src
	return ..()

/obj/structure/floodlight_frame/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	var/obj/item/light/tube/uv/led_tube = tool
	if(!istype(led_tube) || state != FLOODLIGHT_NEEDS_LIGHTS || led_tube.status == LIGHT_BROKEN)
		return ..()
	var/obj/machinery/power/floodlight/floodlight = new(loc)
	floodlight.uv_lamp = TRUE
	floodlight.update_appearance(UPDATE_OVERLAYS)
	qdel(src)
	qdel(led_tube)
	return ITEM_INTERACT_SUCCESS

/// TRUE if a lit UV source can shine on this turf.
/proc/uv_light_reaches(turf/target_turf)
	if(!target_turf)
		return FALSE
	for(var/obj/machinery/lamp as anything in GLOB.uv_lit_lamps)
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

#undef UV_LAMP_ICON
#undef LED_LAMP_PITCH
#undef UV_FLOODLIGHT_OFF
