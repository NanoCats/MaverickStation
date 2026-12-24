/**
 * Laser sights.
 *
 * Maverick port of leadership's "Operation L.A.Z.R" laser sight (her Bubberstation PR #5840), rebuilt on the hover model
 * she settled on after the first cursor-catcher version: no fullscreen catcher, so clicks, drags, throws and full-auto
 * all stay stock engine behaviour.
 *
 * An item with this component paints a coloured beam from its holder to what they aim at. Everyone can see the beam,
 * which is the point: a laser sight telegraphs where a gun is pointed.
 * - Players aim with the mouse. The beam follows whatever the cursor rests on, read from COMSIG_ATOM_MOUSE_ENTERED.
 *   It shows while the item is in the active hand, the sight is switched on and the holder is not looking down a scope.
 * - AMAS units and other NPCs have no cursor, so their code calls point_at() with the target. The beam holds on that
 *   target for a short while and is refreshed every time they aim again.
 *
 * On a gun, the sight also tightens spread a little and shaves a decisecond off the fire delay.
 */
/datum/component/laser_sight
	dupe_mode = COMPONENT_DUPE_UNIQUE

	/// Beam colour
	var/laser_color = LASER_SIGHT_DEFAULT_COLOR
	/// Whether the beam cycles through the rainbow
	var/rainbow_mode = FALSE
	/// Current hue in rainbow mode, 0 to 359
	var/rainbow_hue = 0
	/// Whether the holder has the sight switched on
	var/laser_active = TRUE
	/// How much spread the sight takes off each shot
	var/accuracy_bonus = LASER_SIGHT_ACCURACY_STANDARD
	/// Black market sights are steadier
	var/is_syndicate = FALSE

	/// The mob holding us whose signals we listen to
	var/datum/weakref/holder_ref
	/// What the player's cursor last rested on
	var/datum/weakref/hovered_ref
	/// What an NPC holder told us to point at
	var/datum/weakref/npc_target_ref
	/// world.time an NPC's aim stops showing unless they aim again
	var/npc_aim_until = 0

	/// Whether the beam showed last tick, for the click sound when it comes on or goes off
	var/beam_was_visible = FALSE
	/// The colour our cursor reticle was baked in, null while we do not own the cursor
	var/reticle_color
	/// The reticle icon we put on the client, so we only take off our own
	var/icon/applied_reticle

	/// Last drawn beam end in world pixels, eased toward the real aim point
	var/last_beam_wx = 0
	var/last_beam_wy = 0
	var/beam_smoothing_primed = FALSE

	/// The gun's fire delay before the rebate, null for items that are not guns
	var/original_fire_delay = null
	/// Our toggle button
	var/datum/action/item_action/toggle_laser_sight/laser_action
	/// Tracer pieces drawn this tick
	var/list/obj/effect/laser_sight_beam/live_tracers = list()

/datum/component/laser_sight/Initialize(start_color = LASER_SIGHT_DEFAULT_COLOR, start_is_syndicate = FALSE, start_rainbow = FALSE)
	if(!isitem(parent))
		return COMPONENT_INCOMPATIBLE
	if(istext(start_color))
		laser_color = start_color
	if(start_is_syndicate)
		is_syndicate = TRUE
		accuracy_bonus = LASER_SIGHT_ACCURACY_SYNDIE
	rainbow_mode = start_rainbow

/datum/component/laser_sight/Destroy(force)
	stop_tracking()
	clear_live_tracers()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/datum/component/laser_sight/RegisterWithParent()
	RegisterSignal(parent, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equipped))
	RegisterSignal(parent, COMSIG_ITEM_DROPPED, PROC_REF(on_dropped))
	RegisterSignal(parent, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(parent, COMSIG_ATOM_ITEM_INTERACTION, PROC_REF(on_item_interaction))
	RegisterSignal(parent, COMSIG_MOVABLE_PRE_THROW, PROC_REF(on_pre_throw))
	RegisterSignal(parent, COMSIG_MOVABLE_PRE_IMPACT, PROC_REF(on_pre_impact))
	if(isgun(parent))
		var/obj/item/gun/gun_parent = parent
		original_fire_delay = gun_parent.fire_delay
		gun_parent.fire_delay = max(0, gun_parent.fire_delay - LASER_SIGHT_FIRE_DELAY_OFFSET)

	var/obj/item/item_parent = parent
	laser_action = item_parent.add_item_action(/datum/action/item_action/toggle_laser_sight)
	if(ismob(item_parent.loc))
		var/mob/holder = item_parent.loc
		if(holder.is_holding(item_parent))
			start_tracking(holder)

/datum/component/laser_sight/UnregisterFromParent()
	UnregisterSignal(parent, list(
		COMSIG_ITEM_EQUIPPED,
		COMSIG_ITEM_DROPPED,
		COMSIG_ATOM_EXAMINE,
		COMSIG_ATOM_ITEM_INTERACTION,
		COMSIG_MOVABLE_PRE_THROW,
		COMSIG_MOVABLE_PRE_IMPACT,
	))
	if(isgun(parent) && !isnull(original_fire_delay))
		var/obj/item/gun/gun_parent = parent
		gun_parent.fire_delay = original_fire_delay
		original_fire_delay = null
	if(laser_action)
		var/obj/item/item_parent = parent
		item_parent.remove_item_action(laser_action)
		laser_action = null

/**
 * Points the beam at a target for a while. For holders without a cursor, like AMAS units.
 *
 * Call it every time the holder aims; the beam stays on the target until duration runs out without a new call.
 * Returns TRUE if the beam will show.
 */
/datum/component/laser_sight/proc/point_at(atom/target, duration = LASER_SIGHT_NPC_HOLD)
	var/mob/living/holder = get_holder()
	if(isnull(holder) || QDELETED(target) || !laser_active)
		return FALSE
	if(holder_ref?.resolve() != holder)
		start_tracking(holder)
	npc_target_ref = WEAKREF(target)
	npc_aim_until = max(npc_aim_until, world.time + duration)
	START_PROCESSING(SSfastprocess, src)
	return TRUE

/// Stops pointing at an NPC target right away
/datum/component/laser_sight/proc/stop_pointing()
	npc_target_ref = null
	npc_aim_until = 0

/// The living mob holding us in a hand, or null
/datum/component/laser_sight/proc/get_holder()
	var/obj/item/item_parent = parent
	if(!isliving(item_parent.loc))
		return null
	var/mob/living/holder = item_parent.loc
	if(!holder.is_holding(item_parent))
		return null
	return holder

/datum/component/laser_sight/proc/on_equipped(obj/item/source, mob/user, slot)
	SIGNAL_HANDLER

	if(slot & ITEM_SLOT_HANDS)
		start_tracking(user)
	else
		stop_tracking()

/datum/component/laser_sight/proc/on_dropped(obj/item/source, mob/user)
	SIGNAL_HANDLER

	stop_tracking()

/// Starts listening to the holder's cursor and shots
/datum/component/laser_sight/proc/start_tracking(mob/user)
	var/mob/old_holder = holder_ref?.resolve()
	if(old_holder == user)
		return
	if(old_holder)
		stop_tracking()
	holder_ref = WEAKREF(user)
	RegisterSignal(user, COMSIG_ATOM_MOUSE_ENTERED, PROC_REF(on_mouse_entered))
	RegisterSignal(user, COMSIG_MOB_FIRED_GUN, PROC_REF(on_fired_gun))
	RegisterSignal(user, COMSIG_MOB_LOGOUT, PROC_REF(on_logout))
	START_PROCESSING(SSfastprocess, src)

/// Stops listening to the holder and takes the beam down
/datum/component/laser_sight/proc/stop_tracking()
	var/mob/user = holder_ref?.resolve()
	if(user)
		UnregisterSignal(user, list(COMSIG_ATOM_MOUSE_ENTERED, COMSIG_MOB_FIRED_GUN, COMSIG_MOB_LOGOUT))
		clear_reticle(user.client)
		if(beam_was_visible)
			playsound(user, 'sound/items/night_vision_on.ogg', 30, TRUE, -3, frequency = -1)
	holder_ref = null
	hovered_ref = null
	stop_pointing()
	beam_was_visible = FALSE
	beam_smoothing_primed = FALSE
	clear_live_tracers()
	STOP_PROCESSING(SSfastprocess, src)

/datum/component/laser_sight/proc/on_logout(mob/source)
	SIGNAL_HANDLER

	hovered_ref = null
	clear_reticle(source.canon_client)

/datum/component/laser_sight/proc/on_mouse_entered(mob/source, atom/hovered)
	SIGNAL_HANDLER

	// Screen elements are not in the world; keep aiming at the last thing on the map
	if(isnull(hovered) || !(isturf(hovered) || isturf(hovered.loc)))
		return
	hovered_ref = WEAKREF(hovered)

/datum/component/laser_sight/proc/on_fired_gun(mob/user, obj/item/gun/gun_fired, target, params, zone_override, list/bonus_spread_values)
	SIGNAL_HANDLER

	if(!laser_active || gun_fired != parent)
		return
	bonus_spread_values[MIN_BONUS_SPREAD_INDEX] -= accuracy_bonus
	bonus_spread_values[MAX_BONUS_SPREAD_INDEX] -= accuracy_bonus

/datum/component/laser_sight/proc/on_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER

	var/obj/item/parent_item = parent
	var/grade = is_syndicate ? "tactical " : ""
	if(rainbow_mode)
		examine_list += span_notice("\The [parent_item] has a [grade]laser sight attached. Its beam keeps changing colour, and you can hear music playing faintly from inside it.")
	else
		examine_list += span_notice("\The [parent_item] has a [grade]laser sight attached. Its beam colour is <font color='[laser_color]'>[laser_color]</font>.")
	examine_list += span_notice("Use a <b>multitool</b> to change the beam colour, or a <b>screwdriver</b> to detach it.")

/datum/component/laser_sight/proc/on_item_interaction(datum/source, mob/living/user, obj/item/tool, list/modifiers)
	SIGNAL_HANDLER

	if(tool.tool_behaviour == TOOL_SCREWDRIVER)
		INVOKE_ASYNC(src, PROC_REF(detach_sight), user)
		return ITEM_INTERACT_SUCCESS
	if(tool.tool_behaviour == TOOL_MULTITOOL)
		INVOKE_ASYNC(src, PROC_REF(change_color), user)
		return ITEM_INTERACT_SUCCESS
	return NONE

/datum/component/laser_sight/process(seconds_per_tick)
	var/mob/living/holder = get_holder()
	if(isnull(holder))
		stop_tracking()
		return PROCESS_KILL

	var/atom/aim = find_aim(holder)
	var/client/holder_client = holder.client
	if(isnull(aim))
		clear_live_tracers()
		beam_smoothing_primed = FALSE
		clear_reticle(holder_client)
		if(beam_was_visible)
			beam_was_visible = FALSE
			playsound(holder, 'sound/items/night_vision_on.ogg', 30, TRUE, -3, frequency = -1)
		// Nobody to aim for: a player may hover again, an NPC calls point_at() when it aims
		if(!holder_client && world.time >= npc_aim_until)
			return PROCESS_KILL
		return

	if(rainbow_mode)
		rainbow_hue = (rainbow_hue + 10) % 360
		laser_color = laser_sight_hue_to_rgb(rainbow_hue)
		laser_action?.build_all_button_icons(force = TRUE)

	if(holder_client && laser_color != reticle_color)
		update_reticle(holder_client)

	if(!beam_was_visible)
		beam_was_visible = TRUE
		playsound(holder, 'sound/items/night_vision_on.ogg', 30, TRUE, -3)

	clear_live_tracers()
	draw_beam(holder, aim)

/// What the beam should point at this tick, or null for no beam
/datum/component/laser_sight/proc/find_aim(mob/living/holder)
	if(!laser_active || holder.stat >= HARD_CRIT || HAS_TRAIT(holder, TRAIT_USER_SCOPED))
		return null
	var/turf/origin = get_turf(holder)
	if(isnull(origin))
		return null

	// An NPC's aim wins while it lasts, so a possessed or admin-ghosted unit still shows what its brain is shooting at
	if(world.time < npc_aim_until)
		var/atom/npc_target = npc_target_ref?.resolve()
		var/turf/target_turf = get_turf(npc_target)
		if(target_turf && target_turf != origin && target_turf.z == origin.z && get_dist(origin, target_turf) <= LASER_SIGHT_RANGE)
			return npc_target

	if(!holder.client || holder.get_active_held_item() != parent)
		return null
	var/atom/hovered = hovered_ref?.resolve()
	var/turf/hovered_turf = get_turf(hovered)
	if(isnull(hovered_turf) || hovered_turf == origin || hovered_turf.z != origin.z)
		return null
	return hovered

/// Draws one tick of beam from the holder toward the aim, stopping at the first wall, opaque object or body in the way
/datum/component/laser_sight/proc/draw_beam(mob/living/holder, atom/aim)
	var/turf/origin = get_turf(holder)
	var/turf/target = get_turf(aim)

	var/turf/clipped = target
	var/steps = 0
	for(var/turf/line_turf as anything in get_line(origin, target))
		if(line_turf == origin)
			continue
		steps++
		if(steps > LASER_SIGHT_RANGE)
			clipped = line_turf
			break
		if(line_turf.density)
			clipped = line_turf
			break
		if(line_turf == target)
			break
		if(laser_sight_blocks(line_turf, holder, aim))
			clipped = line_turf
			break

	// Aim at the object's own sprite offset (dropped items scatter, mobs lie down), unless the beam stops short of it
	var/target_px = 0
	var/target_py = 0
	if(clipped == target && !isturf(aim))
		target_px = aim.pixel_x + aim.pixel_w
		target_py = aim.pixel_y + aim.pixel_z

	var/origin_wx = origin.x * ICON_SIZE_X + holder.pixel_x + holder.pixel_w
	var/origin_wy = origin.y * ICON_SIZE_Y + holder.pixel_y + holder.pixel_z
	var/true_wx = clipped.x * ICON_SIZE_X + target_px
	var/true_wy = clipped.y * ICON_SIZE_Y + target_py

	// Ease the drawn end toward the real one, so short moves sweep the dot onto a target. Long jumps snap, since a slow
	// crawl across the screen reads as lag. Purely cosmetic: shots go where the holder clicks, never to this point.
	var/jump = sqrt((true_wx - last_beam_wx) ** 2 + (true_wy - last_beam_wy) ** 2)
	if(beam_smoothing_primed && jump <= LASER_SIGHT_SNAP_DISTANCE * ICON_SIZE_X)
		last_beam_wx += (true_wx - last_beam_wx) * LASER_SIGHT_BEAM_SMOOTHING
		last_beam_wy += (true_wy - last_beam_wy) * LASER_SIGHT_BEAM_SMOOTHING
	else
		last_beam_wx = true_wx
		last_beam_wy = true_wy
		beam_smoothing_primed = TRUE

	var/delta_x = last_beam_wx - origin_wx
	var/delta_y = last_beam_wy - origin_wy
	var/beam_length = sqrt(delta_x ** 2 + delta_y ** 2)
	if(beam_length < 1)
		return

	// Same convention as get_angle_raw: 0 is north, clockwise
	var/angle
	if(!delta_y)
		angle = (delta_x >= 0) ? 90 : 270
	else
		angle = arctan(delta_x / delta_y)
		if(delta_y < 0)
			angle += 180
		else if(delta_x < 0)
			angle += 360

	var/mid_wx = (origin_wx + last_beam_wx) / 2
	var/mid_wy = (origin_wy + last_beam_wy) / 2
	var/mid_x = round(mid_wx / ICON_SIZE_X, 1)
	var/mid_y = round(mid_wy / ICON_SIZE_Y, 1)
	var/turf/mid_turf = locate(clamp(mid_x, 1, world.maxx), clamp(mid_y, 1, world.maxy), origin.z)
	if(isnull(mid_turf))
		return

	var/matrix/beam_matrix = matrix()
	beam_matrix.Scale(1, beam_length / ICON_SIZE_Y)
	beam_matrix.Turn(angle)

	var/obj/effect/laser_sight_beam/beam = new(mid_turf)
	beam.color = laser_color
	beam.pixel_x = mid_wx - mid_turf.x * ICON_SIZE_X
	beam.pixel_y = mid_wy - mid_turf.y * ICON_SIZE_Y
	beam.transform = beam_matrix
	beam.add_overlay(emissive_appearance(beam.icon, beam.icon_state, beam, effect_type = EMISSIVE_NO_BLOOM))
	QDEL_IN(beam, LASER_SIGHT_TRACER_LIFE)
	live_tracers += beam

/datum/component/laser_sight/proc/clear_live_tracers()
	for(var/obj/effect/laser_sight_beam/tracer as anything in live_tracers)
		if(!QDELETED(tracer))
			qdel(tracer)
	live_tracers.Cut()

/// Bakes the cursor reticle in the beam colour and puts it on the client, unless something else owns the cursor
/datum/component/laser_sight/proc/update_reticle(client/holder_client)
	if(isnull(holder_client))
		return
	if(holder_client.mouse_override_icon && holder_client.mouse_override_icon != applied_reticle)
		return
	var/icon/baked = icon(LASER_SIGHT_RETICLE_ICON)
	baked.Blend(laser_color, ICON_MULTIPLY)
	applied_reticle = baked
	reticle_color = laser_color
	holder_client.mouse_override_icon = baked
	holder_client.mob?.update_mouse_pointer()

/// Takes our reticle off the client, leaving any cursor something else set
/datum/component/laser_sight/proc/clear_reticle(client/holder_client)
	reticle_color = null
	if(isnull(holder_client) || isnull(applied_reticle))
		applied_reticle = null
		return
	if(holder_client.mouse_override_icon == applied_reticle)
		holder_client.mouse_override_icon = null
		holder_client.mob?.update_mouse_pointer()
	applied_reticle = null

/datum/component/laser_sight/proc/change_color(mob/user)
	if(!user.can_perform_action(parent, NEED_DEXTERITY))
		return
	var/new_color = laser_sight_pick_color(user, laser_color, is_syndicate)
	if(isnull(new_color) || QDELETED(src) || QDELETED(parent))
		return
	if(new_color == LASER_SIGHT_RAINBOW_MAGIC)
		rainbow_mode = !rainbow_mode
		if(rainbow_mode)
			to_chat(user, span_warning("RNBW_ENGAGE"))
		else
			laser_color = LASER_SIGHT_DEFAULT_COLOR
	else
		rainbow_mode = FALSE
		laser_color = new_color
		user.balloon_alert(user, "colour set")
	laser_action?.build_all_button_icons(force = TRUE)

/// Pops the sight off into a loose item that remembers its settings
/datum/component/laser_sight/proc/detach_sight(mob/user)
	if(!user.can_perform_action(parent, NEED_DEXTERITY))
		return
	var/loose_type = is_syndicate ? /obj/item/laser_sight/syndicate : /obj/item/laser_sight
	var/obj/item/laser_sight/loose = new loose_type(get_turf(parent))
	loose.saved_color = laser_color
	loose.saved_rainbow = rainbow_mode
	loose.saved_rainbow_hue = rainbow_hue
	if(rainbow_mode)
		START_PROCESSING(SSfastprocess, loose)
	loose.update_appearance()
	user.put_in_hands(loose)
	user.balloon_alert(user, "detached laser sight")
	qdel(src)

/// Laser guided throws: anything but a gun flies twice as far, and drops neatly into a disposal bin it is thrown at
/datum/component/laser_sight/proc/on_pre_throw(atom/movable/source, list/throw_args)
	SIGNAL_HANDLER

	if(isgun(parent))
		return NONE
	var/atom/target = throw_args[1]
	if(istype(target, /obj/machinery/disposal))
		INVOKE_ASYNC(src, PROC_REF(laser_deposit), target)
		return COMPONENT_CANCEL_THROW
	throw_args[2] = round(throw_args[2] * LASER_THROW_RANGE_MULT)
	return NONE

/datum/component/laser_sight/proc/on_pre_impact(atom/movable/source, atom/hit_atom, datum/thrownthing/throwingdatum)
	SIGNAL_HANDLER

	if(!istype(hit_atom, /obj/machinery/disposal))
		return NONE
	INVOKE_ASYNC(src, PROC_REF(laser_deposit), hit_atom)
	return COMPONENT_MOVABLE_IMPACT_NEVERMIND

/datum/component/laser_sight/proc/laser_deposit(obj/machinery/disposal/bin)
	var/obj/item/item_parent = parent
	if(QDELETED(item_parent) || QDELETED(bin))
		return
	item_parent.visible_message(span_notice("The laser sight guides [item_parent] neatly into [bin]."))
	item_parent.forceMove(bin)

/// Whether something on this turf stops the beam: a solid opaque object, or a body standing in the way
/proc/laser_sight_blocks(turf/line_turf, mob/holder, atom/aim)
	for(var/obj/thing in line_turf)
		if(thing.density && thing.opacity && !isitem(thing))
			return TRUE
	for(var/mob/living/body in line_turf)
		if(body != holder && body.density)
			return TRUE
	return FALSE

/// A hue from 0 to 359 at full saturation and value, as a hex colour
/proc/laser_sight_hue_to_rgb(hue)
	var/sector = floor(hue / 60)
	var/fraction = (hue % 60) / 60
	var/rise = round(fraction * 255)
	var/fall = round((1 - fraction) * 255)
	switch(sector)
		if(0)
			return rgb(255, rise, 0)
		if(1)
			return rgb(fall, 255, 0)
		if(2)
			return rgb(0, 255, rise)
		if(3)
			return rgb(0, fall, 255)
		if(4)
			return rgb(rise, 0, 255)
		if(5)
			return rgb(255, 0, fall)
	return rgb(255, 0, 0)

/**
 * Asks a user for a beam colour. Returns a hex colour, LASER_SIGHT_RAINBOW_MAGIC for the rainbow code, or null.
 * Sleeps, so call it async from signal handlers.
 */
/proc/laser_sight_pick_color(mob/user, current_color, hint_secret = FALSE)
	var/mode = tgui_alert(user, "Pick a beam colour method.", "Laser Sight", list("Colour Wheel", "Manual Input", "Cancel"))
	if(isnull(mode) || mode == "Cancel")
		return null
	if(mode == "Colour Wheel")
		return tgui_color_picker(user, "Choose beam colour.", "Laser Sight Colour", current_color)
	var/message = "Enter a hex colour (e.g. #ff0000) for the laser beam."
	if(hint_secret)
		message += " Psst: there may be hidden configuration options."
	var/input = tgui_input_text(user, message, "Laser Sight Colour", default = current_color, max_length = 16)
	if(isnull(input))
		return null
	if(LOWER_TEXT(input) == LASER_SIGHT_RAINBOW_MAGIC)
		return LASER_SIGHT_RAINBOW_MAGIC
	var/hex = sanitize_hexcolor(input, desired_format = 6, include_crunch = TRUE)
	if(!hex)
		user.balloon_alert(user, "invalid colour")
		return null
	return hex

/// One piece of beam, redrawn every tick
/obj/effect/laser_sight_beam
	name = "laser sight beam"
	icon = 'modular_~maverick/icons/obj/weapons/laser_sight_beam.dmi'
	icon_state = "beam"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blend_mode = BLEND_ADD
	plane = ABOVE_LIGHTING_PLANE
	anchored = TRUE

/datum/action/item_action/toggle_laser_sight
	name = "Toggle Laser Sight"
	desc = "Switch the attached laser sight on or off."
	button_icon = 'modular_~maverick/icons/obj/weapons/laser_sight.dmi'
	button_icon_state = "laser_sight"
	check_flags = AB_CHECK_CONSCIOUS
	/// The beam colour overlay on our button
	var/mutable_appearance/button_beam_overlay

/datum/action/item_action/toggle_laser_sight/do_effect(trigger_flags)
	var/datum/component/laser_sight/sight = target?.GetComponent(/datum/component/laser_sight)
	if(isnull(sight))
		return FALSE
	sight.laser_active = !sight.laser_active
	owner.balloon_alert(owner, sight.laser_active ? "laser on" : "laser off")
	return TRUE

/datum/action/item_action/toggle_laser_sight/apply_button_overlay(atom/movable/screen/movable/action_button/current_button, force = FALSE)
	. = ..()
	if(button_beam_overlay)
		current_button.cut_overlay(button_beam_overlay)
		button_beam_overlay = null
	var/datum/component/laser_sight/sight = target?.GetComponent(/datum/component/laser_sight)
	if(isnull(sight))
		return
	button_beam_overlay = mutable_appearance('modular_~maverick/icons/obj/weapons/laser_sight.dmi', "laser_sight_beam")
	button_beam_overlay.color = sight.laser_color
	button_beam_overlay.plane = FLOAT_PLANE
	button_beam_overlay.layer = FLOAT_LAYER
	current_button.add_overlay(button_beam_overlay)
