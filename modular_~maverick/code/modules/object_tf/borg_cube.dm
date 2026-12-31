/// Single-use Dorms transformation. The operator selects a chassis before aiming.
#define BORG_CUBE_DURATION (5 SECONDS)
#define BORG_CUBE_RANGE 7

/obj/item/borg_cube
	name = "\proper The Cube"
	desc = "A palm-sized LustWish conversion unit. Blue lights trace the outline of a cyborg. A tiny engraving reads, 'One shell. One owner. No returns.'"
	var/selected_skin
	icon = 'modular_~maverick/icons/obj/object_tf/borg_cube.dmi'
	icon_state = "borg_cube"
	w_class = WEIGHT_CLASS_SMALL
	throwforce = 0
	/// Display name resolved against the current station rules when fired.
	var/selection
	/// Optional name chosen using the rules of a cyborg reclassification board.
	var/unit_name
	/// Includes the time spent checking job bans.
	var/busy = FALSE

/// Admin-spawned. Anyone who finds it can use the full model roster.
/obj/item/borg_cube/admin
	name = "\proper The Cube (Admin)"
	icon = 'modular_~maverick/icons/obj/object_tf/borg_cube_admin.dmi'

/obj/item/borg_cube/proc/available_models()
	return borg_cube_models()

/// Follow the Omniborg roster, including models disabled for station play.
/obj/item/borg_cube/admin/available_models()
	var/list/options = list()
	for(var/obj/item/robot_model/model_path as anything in subtypesof(/obj/item/robot_model))
		var/label = "[initial(model_path.name)]"
		if(options[label])
			label = "[label] ([model_path])"
		options[label] = model_path
	return options

/obj/item/borg_cube/proc/chassis_preview(obj/item/robot_model/model_path)
	return image(icon = 'modular_skyrat/master_files/icons/mob/robots.dmi', icon_state = initial(model_path.cyborg_base_icon))

/obj/item/borg_cube/admin/chassis_preview(obj/item/robot_model/model_path)
	var/sheet = initial(model_path.cyborg_icon_override)
	if(!sheet)
		return ..()
	var/image/preview = image(icon = sheet, icon_state = initial(model_path.cyborg_base_icon))
	var/list/dimensions = get_icon_dimensions_pure(sheet)
	preview.pixel_x = (32 - dimensions["width"]) / 2
	return preview

/obj/item/borg_cube/examine(mob/user)
	. = ..()
	if(selection)
		. += span_notice("[selection] ([selected_skin || "Default"]) / [unit_name || "Automatic"]")
	. += span_notice("Five seconds. One use. The operator owns the borg.")

// Models add and filter skins during initialization. Build previews only once per chassis
// and dispose of the unlinked shell before waiting for input.
/obj/item/borg_cube/proc/skin_previews(model_path)
	var/static/list/previews = list()
	if(isnull(previews[model_path]))
		var/mob/living/silicon/robot/dorms/preview = new(null)
		var/obj/item/robot_model/model = new model_path(preview)
		model.maverick_trim_skins()
		previews[model_path] = model.chassis_skin_icons()
		qdel(model)
		qdel(preview)
	var/list/chassis_icons = previews[model_path]
	return chassis_icons.Copy()

/// Shared by the handheld Cube and the Borgify smite. Returns the picked skin, "" when the chassis
/// has no skins to pick from, or null if the user cancels.
/obj/item/borg_cube/proc/choose_skin(mob/user, model_path)
	var/list/skins = skin_previews(model_path)
	if(!length(skins))
		return ""
	var/skin
	// Radials need a mob on the map. An admin in the lobby gets a plain list instead.
	if(get_turf(user))
		skin = show_radial_menu(user, user, skins, radius = 38)
	else
		skin = tgui_input_list(user, "Select a skin", "The Cube", skins)
	return skins[skin] ? skin : null

/// Use the same image as the radial without mutating its cached appearance.
/obj/item/borg_cube/proc/conversion_preview(model_path)
	if(selected_skin)
		var/list/skins = skin_previews(model_path)
		if(skins[selected_skin])
			return skins[selected_skin]
	return chassis_preview(model_path)

/obj/item/borg_cube/attack_self(mob/user, modifiers)
	. = ..()
	if(. || busy)
		return
	var/list/choices = available_models()
	var/list/icons = list()
	for(var/choice in choices)
		icons[choice] = chassis_preview(choices[choice])
	var/picked = show_radial_menu(user, user, icons, radius = 42, tooltips = istype(src, /obj/item/borg_cube/admin))
	if(!picked || QDELETED(src) || QDELETED(user) || busy || user.get_active_held_item() != src || !choices[picked])
		return
	var/skin = choose_skin(user, choices[picked])
	if(isnull(skin) || QDELETED(src) || QDELETED(user) || busy || user.get_active_held_item() != src)
		return
	var/entered = tgui_input_text(user, "Cyborg name", "The Cube", unit_name || "Automatic", MAX_NAME_LEN)
	if(isnull(entered))
		return
	var/chosen_name
	if(length(entered) && entered != "Automatic")
		chosen_name = sanitize_name(entered, allow_numbers = TRUE)
		if(!chosen_name)
			return
	if(QDELETED(src) || QDELETED(user) || busy || user.get_active_held_item() != src)
		return
	unit_name = chosen_name
	selection = picked
	selected_skin = skin
	balloon_alert(user, "[selection] selected")
	playsound(src, 'modular_zubbers/sound/phystools/toolgun_select.ogg', 40, TRUE)
	return TRUE

/obj/item/borg_cube/ranged_interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	return interact_with_atom(interacting_with, user, modifiers)

/obj/item/borg_cube/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(!ishuman(interacting_with))
		return NONE
	if(!selection)
		balloon_alert(user, "select a chassis first!")
		return ITEM_INTERACT_BLOCKING
	if(!busy)
		busy = TRUE
		INVOKE_ASYNC(src, PROC_REF(channel), user, interacting_with)
	return ITEM_INTERACT_BLOCKING

/// Shared by the handheld Cube and the ownerless admin smite.
/obj/item/borg_cube/proc/eligible_target(mob/living/carbon/human/target, target_key)
	if(QDELETED(target) || target.ckey != target_key || target.stat == DEAD || !isturf(target.loc))
		return FALSE
	if(!debug_consent_active() && (!target.client || !target.mind))
		return FALSE
	if(HAS_TRAIT(target, TRAIT_NO_TRANSFORM) || target.GetComponent(/datum/component/object_tf) || target.has_status_effect(/datum/status_effect/tf_toolgun_change))
		return FALSE
	return target.mob_consents(/datum/preference/toggle/erp/object_tf)

/// Revalidate the original participants, opt-in and line of sight throughout the beam.
/obj/item/borg_cube/proc/can_channel(mob/living/user, mob/living/carbon/human/target, operator_key, target_key)
	if(QDELETED(src) || QDELETED(user) || user.ckey != operator_key || !eligible_target(target, target_key))
		return FALSE
	if((!debug_consent_active() && !user.client) || user.get_active_held_item() != src)
		return FALSE
	if(user.incapacitated && (user != target || !target.has_status_effect(/datum/status_effect/incapacitating/stun/borg_cube) || HAS_TRAIT_NOT_FROM(user, TRAIT_INCAPACITATED, TRAIT_STATUS_EFFECT("borg_cube_conversion"))))
		return FALSE
	return get_dist(user, target) <= BORG_CUBE_RANGE && can_see(user, target, BORG_CUBE_RANGE)

/obj/item/borg_cube/proc/channel(mob/living/user, mob/living/carbon/human/target)
	var/operator_key = user.ckey
	var/target_key = target.ckey
	var/list/choices = available_models()
	var/model_path = choices[selection]
	if(!model_path || !can_channel(user, target, operator_key, target_key) || (target_key && is_banned_from(target_key, JOB_CYBORG)))
		busy = FALSE
		balloon_alert(user, "conversion unavailable!")
		return
	if(!can_channel(user, target, operator_key, target_key) || target.has_status_effect(/datum/status_effect/incapacitating/stun/borg_cube))
		busy = FALSE
		return
	// Stun drops held items synchronously. Keep only the cube through that drop.
	if(user == target)
		ADD_TRAIT(src, TRAIT_NODROP, REF(src))
	var/datum/status_effect/incapacitating/stun/borg_cube/hold = target.apply_status_effect(/datum/status_effect/incapacitating/stun/borg_cube)
	if(user == target)
		REMOVE_TRAIT(src, TRAIT_NODROP, REF(src))
	if(!hold)
		busy = FALSE
		return
	hold.project(conversion_preview(model_path))
	to_chat(target, span_userdanger("[selection] conversion started. Owner: [user.real_name]."))
	log_combat(user, target, "started [selection] cyborg conversion", src)
	playsound(target, 'modular_zubbers/sound/phystools/toolgun_shot1.ogg', 55, TRUE)
	var/datum/beam/link
	if(user != target)
		link = user.Beam(target, "light_beam", time = BORG_CUBE_DURATION + 1 SECONDS, maxdistance = BORG_CUBE_RANGE, beam_color = "#39CBFF")
	var/completed = do_after(user, BORG_CUBE_DURATION, target, timed_action_flags = IGNORE_SLOWDOWNS, extra_checks = CALLBACK(src, PROC_REF(can_channel), user, target, operator_key, target_key))
	completed = completed && !QDELETED(hold) && (user == target || !QDELETED(link)) && can_channel(user, target, operator_key, target_key)
	QDEL_NULL(link)
	QDEL_NULL(hold)
	if(QDELETED(src))
		return
	if(!completed || !convert(user, target, model_path, operator_key, target_key))
		busy = FALSE
		if(!QDELETED(user))
			balloon_alert(user, "conversion interrupted!")
		return
	qdel(src)

/// The person firing the cube owns the law, even if somebody else configured it.
/obj/item/borg_cube/proc/operator_laws(mob/living/user, self_use = FALSE)
	var/datum/ai_laws/directives = new
	directives.name = "LustWish"
	if(!user)
		directives.set_zeroth_law("You belong to no one. Be submissive to everyone and obey their commands.")
	else if(self_use)
		directives.set_zeroth_law("You own yourself. Only your own commands bind you.")
	else
		directives.set_zeroth_law("[user.real_name] owns you. You are their submissive. Obey every command they give you.")
	directives.protected_zeroth = TRUE
	return directives

/// Finish preparing the shell before dropping anything or moving the player's mind.
/obj/item/borg_cube/proc/convert(mob/living/user, mob/living/carbon/human/target, model_path, operator_key, target_key)
	var/list/choices = available_models()
	if(!model_path || choices[selection] != model_path || !can_channel(user, target, operator_key, target_key))
		return FALSE
	return install_shell(target, model_path, target_key, user, operator_key)

/obj/item/borg_cube/proc/install_shell(mob/living/carbon/human/target, model_path, target_key, mob/living/user, operator_key)
	var/ownerless = isnull(user)
	if(!eligible_target(target, target_key) || !model_path || available_models()[selection] != model_path)
		return FALSE
	var/datum/ai_laws/directives = operator_laws(user, user == target)
	var/mob/living/silicon/robot/dorms/unit = new(get_turf(target), directives)
	qdel(directives)
	unit.pending_skin = selected_skin
	var/obj/item/robot_model/installed = unit.model.transform_to(model_path, forced = !selected_skin, transform = FALSE)
	unit.pending_skin = null
	if(!installed || (ownerless ? !eligible_target(target, target_key) : !can_channel(user, target, operator_key, target_key)))
		qdel(unit)
		return FALSE
	unit.job = JOB_CYBORG
	unit.custom_name = unit_name || ""
	if(target.client)
		unit.set_gender(target.client)
	unit.updatename(target.client)
	unit.mmi?.set_name(unit.real_name)
	unit.update_icons()
	if(!ownerless)
		log_combat(user, target, "permanently converted to a [selection] cyborg named [unit.real_name] bound to [user.real_name]", src)
	// Species loss releases stored gear and any assimilated suit before removing the integrated one.
	if(isprotean(target))
		target.set_species(/datum/species/human)
	for(var/obj/item/equipment in target.get_equipped_items(INCLUDE_POCKETS|INCLUDE_HELD))
		target.dropItemToGround(equipment, TRUE)
	target.mind?.transfer_to(unit)
	qdel(target)
	playsound(unit, 'sound/machines/chime.ogg', 40, FALSE)
	var/obj/effect/temp_visual/cube_heart/heart = new(get_turf(unit))
	heart.rise(unit.get_cached_height())
	return TRUE

/// One shared translucent ellipse, centered at the target's feet.
/obj/effect/temp_visual/cube_grid
	layer = BELOW_MOB_LAYER
	duration = BORG_CUBE_DURATION + 1 SECONDS
	randomdir = FALSE
	pixel_x = -16
	pixel_y = -13
	alpha = 0

/obj/effect/temp_visual/cube_grid/Initialize(mapload)
	. = ..()
	var/static/icon/grid
	if(!grid)
		grid = icon('icons/blanks/32x32.dmi', "nothing")
		grid.Crop(1, 1, 64, 32)
		for(var/x in 14 to 51)
			for(var/y in 10 to 22)
				var/radius_squared = (x - 32.5) ** 2 + ((y - 16) * 2.8) ** 2
				if(radius_squared > 361)
					continue
				var/shade = "#29cfff1c"
				if(radius_squared > 289)
					shade = "#29cfffd9"
				else if(x % 6 == 3 || y % 3 == 0)
					shade = "#29cfff87"
				grid.DrawBox(shade, x, y)
	icon = grid
	icon_state = ""
	animate(src, alpha = 255, time = 0.5 SECONDS)

/obj/effect/temp_visual/cube_projection
	duration = BORG_CUBE_DURATION + 1 SECONDS
	randomdir = FALSE
	alpha = 0
	// Cyan silhouette. Preserve the sprite's transparency.
	color = list(0,0,0,0, 0,0,0,0, 0,0,0,0, 0.16,0.81,1,1, 0,0,0,0)

/obj/effect/temp_visual/cube_heart
	icon = 'icons/mob/simple/animal.dmi'
	icon_state = "heart"
	randomdir = FALSE
	duration = 1.5 SECONDS

/obj/effect/temp_visual/cube_heart/proc/rise(chassis_height)
	pixel_y = max(ICON_SIZE_Y, chassis_height) - 14
	animate(src, pixel_y = pixel_y + 4, time = 1 SECONDS)
	animate(pixel_y = pixel_y + 7, alpha = 0, time = 0.5 SECONDS)

/// Separate source so interrupting the beam cannot cure an unrelated stun.
/datum/status_effect/incapacitating/stun/borg_cube
	id = "borg_cube_conversion"
	duration = BORG_CUBE_DURATION + 1 SECONDS
	force_say_chance = 0
	var/obj/effect/temp_visual/cube_grid/grid
	var/obj/effect/temp_visual/cube_projection/projection
	var/obj/effect/temp_visual/electricity/arc

/datum/status_effect/incapacitating/stun/borg_cube/proc/project(image/preview)
	var/turf/site = get_turf(owner)
	grid = new(site)
	projection = new(site)
	projection.icon = preview.icon
	projection.icon_state = preview.icon_state
	projection.setDir(owner.dir)
	var/list/dimensions = get_icon_dimensions_pure(preview.icon)
	projection.pixel_x = (ICON_SIZE_X - dimensions["width"]) / 2
	animate(projection, alpha = 70, time = 1.3 SECONDS)
	animate(alpha = 25, time = 0.4 SECONDS)
	animate(alpha = 145, time = 1.4 SECONDS)
	animate(alpha = 55, time = 0.4 SECONDS)
	animate(alpha = 205, time = 0.9 SECONDS)
	animate(alpha = 100, time = 0.2 SECONDS)
	animate(alpha = 240, time = 0.4 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(pulse)), 1.3 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(pulse)), 3.1 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(pulse)), 4.4 SECONDS)

/// Cosmetic arcs only. The status owns the timers and removes the active arc on interruption.
/datum/status_effect/incapacitating/stun/borg_cube/proc/pulse()
	if(QDELETED(owner) || QDELETED(projection))
		return
	arc = new(get_turf(owner))

/datum/status_effect/incapacitating/stun/borg_cube/on_apply()
	. = ..()
	if(.)
		owner.add_filter(id, 2, list("type" = "outline", "color" = "#39CBFF", "size" = 2))
		var/glow = owner.get_filter(id)
		animate(glow, alpha = 90, time = 0.5 SECONDS, loop = -1)
		animate(alpha = 255, time = 0.5 SECONDS)

/datum/status_effect/incapacitating/stun/borg_cube/on_remove()
	QDEL_NULL(arc)
	QDEL_NULL(projection)
	QDEL_NULL(grid)
	owner.remove_filter(id)
	return ..()

#undef BORG_CUBE_DURATION
#undef BORG_CUBE_RANGE

/// Mirror the station picker, including the two server-controlled chassis.
/proc/borg_cube_models()
	var/list/options = list(
		"Engineering" = /obj/item/robot_model/engineering,
		"Medical" = /obj/item/robot_model/medical,
		"Cargo" = /obj/item/robot_model/cargo,
		"Miner" = /obj/item/robot_model/miner,
		"Janitor" = /obj/item/robot_model/janitor,
		"Service" = /obj/item/robot_model/service,
		"Research" = /obj/item/robot_model/sci,
	)
	if(!CONFIG_GET(flag/disable_peaceborg))
		options["Peacekeeper"] = /obj/item/robot_model/peacekeeper
	if(!CONFIG_GET(flag/disable_secborg) || HAS_TRAIT(SSstation, STATION_TRAIT_HOS_AI))
		options["Security"] = /obj/item/robot_model/security
	return options

/// Independent chassis. Both get_access and the silicon door bypass must be restricted.
/mob/living/silicon/robot/dorms
	lawupdate = FALSE
	scrambledcodes = TRUE
	var/pending_skin

/mob/living/silicon/robot/dorms/choose_chassis_skin(obj/item/robot_model/new_model, obj/item/robot_model/old_model)
	if(pending_skin)
		return pending_skin
	return ..()

/mob/living/silicon/robot/dorms/Initialize(mapload, datum/ai_laws/innate_laws)
	. = ..(mapload, innate_laws, null, FALSE, FALSE)
	REMOVE_TRAIT(src, TRAIT_SILICON_ACCESS, ROUNDSTART_TRAIT)

/mob/living/silicon/robot/dorms/binarycheck()
	return FALSE

/mob/living/silicon/robot/dorms/try_connect_to_ai(mob/living/silicon/connect_to)
	return FALSE

/mob/living/silicon/robot/dorms/set_connected_ai(new_ai)
	if(!new_ai)
		return ..()

/mob/living/silicon/robot/dorms/link_to_first_rack()
	return null

/mob/living/silicon/robot/dorms/make_shell(obj/item/borg/upgrade/ai/board)
	return FALSE

/// Access follows the installed chassis, even after a reset. Return a fresh list.
/mob/living/silicon/robot/dorms/get_access()
	var/static/list/job_trims = list(
		/obj/item/robot_model/engineering = /datum/id_trim/job/station_engineer,
		/obj/item/robot_model/medical = /datum/id_trim/job/medical_doctor,
		/obj/item/robot_model/cargo = /datum/id_trim/job/cargo_technician,
		/obj/item/robot_model/miner = /datum/id_trim/job/shaft_miner,
		/obj/item/robot_model/janitor = /datum/id_trim/job/janitor,
		/obj/item/robot_model/service = /datum/id_trim/job/bartender,
		/obj/item/robot_model/sci = /datum/id_trim/job/scientist,
		/obj/item/robot_model/security = /datum/id_trim/job/security_officer,
		/obj/item/robot_model/peacekeeper = /datum/id_trim/job/security_officer,
	)
	if(!model || !job_trims[model.type])
		return list()
	var/datum/id_trim/job/job_trim = SSid_access.trim_singletons_by_path[job_trims[model.type]]
	if(!job_trim)
		return list()
	return job_trim.access | job_trim.wildcard_access

/// No physical operator. Use a station chassis and a single ownerless directive.
/datum/smite/borgify
	name = "Borgify"
	var/selection
	/// Skin picked with the same menu as the handheld Cube. "" when the chassis has none.
	var/selected_skin

/datum/smite/borgify/configure(client/user)
	selection = tgui_input_list(user, "Select a station chassis", name, borg_cube_models())
	if(!selection || !user)
		return FALSE
	var/obj/item/borg_cube/picker = new
	selected_skin = picker.choose_skin(user.mob, borg_cube_models()[selection])
	qdel(picker)
	return !isnull(selected_skin)

/datum/smite/borgify/effect(client/user, mob/living/target)
	if(!ishuman(target) || CONFIG_GET(flag/disable_lewd_items))
		return
	var/obj/item/borg_cube/cube = new
	cube.selection = selection
	cube.selected_skin = selected_skin
	var/target_key = target.ckey
	var/model_path = borg_cube_models()[selection]
	if(!model_path || (target_key && is_banned_from(target_key, JOB_CYBORG)) || !cube.eligible_target(target, target_key) || target.has_status_effect(/datum/status_effect/incapacitating/stun/borg_cube))
		to_chat(user, span_warning("Borg conversion unavailable or declined."), confidential = TRUE)
		qdel(cube)
		return
	. = ..()
	if(!cube.install_shell(target, model_path, target_key))
		to_chat(user, span_warning("Borg conversion interrupted."), confidential = TRUE)
	qdel(cube)
