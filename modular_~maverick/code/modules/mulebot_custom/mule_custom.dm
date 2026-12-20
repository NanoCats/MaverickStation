/**
 * Custom MULEbot
 *
 * Drop-in replacement for the stock MULEbot. Every stock mule that spawns gets swapped for one
 * of these by SSmule_custom (see mule_custom_swap.dm), so players never see the difference
 * except that this one actually finishes its deliveries.
 *
 * What it adds over the stock mule:
 * - Long routes. The stock mule gives up past 150 tiles of path and then loops forever.
 * - A fallback ladder when the drop spot can't be reached (room, then department door, then home).
 * - Radio help calls when it gets stuck, and giving up and going home when nobody comes.
 * - Departmental crates and sealed cargo crates: reads where the crate belongs and carries a route-scoped access pass to that room.
 * - Emag means full hack. Motor speed fix for possessed mules.
 */
/mob/living/basic/bot/mulebot/custom
	ai_controller = /datum/ai_controller/basic_controller/bot/mulebot/custom

	/// Speed set by the motor wires. Reapplied whenever something else touches our speed.
	var/motor_speed = 3
	/// Temporary access granted for the current trip. Revoked when we go idle.
	var/list/trip_pass = list()
	/// Access borrowed from whoever sent us home. Only used for the trip home.
	var/list/borrowed_access = list()
	/// TRUE when we're delivering a crate to the room it belongs in
	var/auto_deliver = FALSE
	/// Area type the loaded crate belongs in, if it's a departmental order or a sealed cargo crate
	var/area/auto_goal_area
	/// Short status text for the UI ("Stuck", "Planning route", etc)
	var/job_status = ""
	/// TRUE once we've warned about low power this trip
	var/low_power_warned = FALSE
	COOLDOWN_DECLARE(bump_line_cooldown)
	COOLDOWN_DECLARE(hacked_line_cooldown)

/mob/living/basic/bot/mulebot/custom/Initialize(mapload)
	// Custom mules are already the replacement, so they never roll the paranormal swap
	replacement_chance = 0
	. = ..()
	motor_speed = speed
	RegisterSignals(src, list(COMSIG_ATOM_BULLET_ACT, COMSIG_LIVING_HEALTH_UPDATE), PROC_REF(reapply_motor_speed))
	RegisterSignal(wires, COMSIG_CUT_WIRE(WIRE_AVOIDANCE), PROC_REF(on_safety_cut))

/mob/living/basic/bot/mulebot/custom/Destroy()
	auto_goal_area = null
	return ..()

// ---- Speed fix ----
// The motor wires call set_varspeed(). Possession, damage and friends can leave the
// real movement speed out of sync with that, so we remember the motor setting and put it back.

/mob/living/basic/bot/mulebot/custom/set_varspeed(var_value)
	motor_speed = var_value
	return ..()

/mob/living/basic/bot/mulebot/custom/proc/reapply_motor_speed()
	SIGNAL_HANDLER
	if(speed == motor_speed)
		return
	speed = motor_speed
	update_basic_mob_varspeed()

// Bots already listen for attacks with after_attacked, so hook that instead of a second listener
/mob/living/basic/bot/mulebot/custom/after_attacked(datum/source, atom/attacker, attack_flags)
	. = ..()
	reapply_motor_speed()

/mob/living/basic/bot/mulebot/custom/Login()
	. = ..()
	reapply_motor_speed()
	// The trip pass is for the autopilot. A player taking over doesn't inherit it.
	revoke_trip_access()
	auto_deliver = FALSE

/mob/living/basic/bot/mulebot/custom/Logout()
	. = ..()
	reapply_motor_speed()

// ---- Emag: full hack ----

/mob/living/basic/bot/mulebot/custom/emag_act(mob/user, obj/item/card/emag/emag_card)
	. = ..()
	if(!(bot_access_flags & BOT_COVER_EMAGGED))
		return
	// Cut whatever isn't cut yet. Motor 1 alone is the fast setting, so leave motor 2 intact.
	if(wires.is_cut(WIRE_MOTOR2))
		wires.cut(WIRE_MOTOR2, user)
	for(var/wire in list(WIRE_MOTOR1, WIRE_AVOIDANCE, WIRE_LOADCHECK))
		if(!wires.is_cut(wire))
			wires.cut(wire, user)
	return TRUE

/mob/living/basic/bot/mulebot/custom/proc/on_safety_cut(datum/source, wire)
	SIGNAL_HANDLER
	hacked_chatter(force = TRUE)

/// TRUE if the safeties are off and the mule is allowed to run people over
/mob/living/basic/bot/mulebot/custom/proc/is_unhinged()
	return (bot_access_flags & BOT_COVER_EMAGGED) || wires.is_cut(WIRE_AVOIDANCE)

/mob/living/basic/bot/mulebot/custom/proc/hacked_chatter(force = FALSE)
	if(!force && !COOLDOWN_FINISHED(src, hacked_line_cooldown))
		return
	COOLDOWN_START(src, hacked_line_cooldown, 20 SECONDS)
	INVOKE_ASYNC(src, PROC_REF(mule_say), MULE_LINE_HACKED)

// ---- Bumping and running people over ----

/mob/living/basic/bot/mulebot/custom/MobBump(mob/bumped_mob)
	if(!mind && isliving(bumped_mob) && (mode == BOT_DELIVER || mode == BOT_GO_HOME))
		if(is_unhinged())
			if(prob(15))
				hacked_chatter()
		else if(COOLDOWN_FINISHED(src, bump_line_cooldown))
			COOLDOWN_START(src, bump_line_cooldown, 8 SECONDS)
			INVOKE_ASYNC(src, PROC_REF(mule_say), prob(5) ? MULE_LINE_BUMP_RARE : MULE_LINE_BUMP)
	return ..()

/mob/living/basic/bot/mulebot/custom/run_over(mob/living/carbon/human/crushed)
	. = ..()
	if(is_unhinged() && prob(50))
		hacked_chatter()

// ---- Trip pass ----

/// Sets the access card to base access plus whatever this trip needs
/mob/living/basic/bot/mulebot/custom/proc/apply_trip_access()
	access_card.set_access(initial_access | trip_pass | borrowed_access)

/mob/living/basic/bot/mulebot/custom/proc/revoke_trip_access()
	trip_pass = list()
	borrowed_access = list()
	access_card.set_access(initial_access)

/mob/living/basic/bot/mulebot/custom/update_bot_mode(new_mode, update_hud = TRUE)
	. = ..()
	// Idle means the job is over or someone interrupted us. Either way the pass goes.
	if(new_mode == BOT_IDLE)
		revoke_trip_access()
		job_status = ""

/mob/living/basic/bot/mulebot/custom/bot_reset(bypass_ai_reset = FALSE)
	trip_pass = list()
	borrowed_access = list()
	job_status = ""
	return ..()

// ---- Departmental crates ----

/// Returns the area type a departmental crate unlocks in, or null if it's a normal crate.
/// Reads the goal straight off the crate's delivery lock, so no TG code has to change.
/proc/mule_custom_get_crate_goal(atom/movable/crate)
	if(!istype(crate, /obj/structure/closet))
		return null
	var/list/lookup = crate._listen_lookup
	if(!lookup)
		return null
	var/listeners = lookup[COMSIG_ATOM_EXAMINE]
	if(!islist(listeners))
		listeners = list(listeners)
	for(var/datum/element/deliver_first/lock in listeners)
		return lock.goal_area_type
	return null

/// Same as mule_custom_get_crate_goal, but also accepts sealed cargo crates.
/// A crate whose shipping manifest is still attached has never been opened, so it can't hold a stowaway.
/// We read the pack off the manifest and send it to the department that owns that cargo group.
/proc/mule_custom_get_delivery_goal(atom/movable/crate)
	var/goal = mule_custom_get_crate_goal(crate)
	if(goal)
		return goal
	if(!istype(crate, /obj/structure/closet/crate))
		return null
	var/obj/structure/closet/crate/cargo_crate = crate
	var/obj/item/paper/fluff/jobs/cargo/manifest/paper = cargo_crate.manifest?.resolve()
	if(QDELETED(paper))
		return null
	var/datum/supply_pack/pack = mule_custom_pack_from_manifest(paper)
	if(!pack?.group)
		return null
	// A group that belongs to more than one department (Livestock, Canisters) has no single home
	var/datum/job_department/owner
	for(var/datum/job_department/dept as anything in SSjob.joinable_departments)
		if(!(pack.group in dept.associated_cargo_groups))
			continue
		if(owner)
			return null
		owner = dept
	if(!owner)
		return null
	for(var/area_type in owner.department_delivery_areas)
		if(GLOB.areas_by_type[area_type])
			return area_type
	return null

/// Manifest names look like "shipping manifest - #12 (Pack Name)", maybe with " - Purchased by X" after. Finds the pack by that name.
/proc/mule_custom_pack_from_manifest(obj/item/paper/fluff/jobs/cargo/manifest/paper)
	var/static/regex/pack_name_regex = regex(@"#\d+ \((.+)\)(?: - Purchased by .*)?$")
	if(!pack_name_regex.Find(paper.name))
		return null
	var/pack_name = pack_name_regex.group[1]
	var/static/list/packs_by_name
	if(!packs_by_name)
		packs_by_name = list()
		for(var/pack_type in SSshuttle.supply_packs)
			var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_type]
			if(!packs_by_name[pack.name])
				packs_by_name[pack.name] = pack
	return packs_by_name[pack_name]

/mob/living/basic/bot/mulebot/custom/load(atom/movable/atom_to_load)
	var/had_load = !!load
	. = ..()
	if(had_load || load != atom_to_load)
		return // nothing new got loaded
	auto_deliver = FALSE
	auto_goal_area = mule_custom_get_delivery_goal(load)

/mob/living/basic/bot/mulebot/custom/unload(dirn)
	auto_deliver = FALSE
	auto_goal_area = null
	return ..()

/mob/living/basic/bot/mulebot/custom/set_destination(new_destination)
	auto_deliver = FALSE
	return ..()

/// Human readable name of where we're headed
/mob/living/basic/bot/mulebot/custom/proc/get_destination_name()
	if(auto_deliver && auto_goal_area)
		var/area/goal = GLOB.areas_by_type[auto_goal_area]
		return goal ? goal.name : "registered destination"
	return ai_controller.blackboard[BB_MULEBOT_DESTINATION_BEACON]

// ---- Controls ----

/mob/living/basic/bot/mulebot/custom/bot_control(command, mob/user, list/params = list(), pda = FALSE)
	if(pda && wires.is_cut(WIRE_RX))
		return
	switch(command)
		if("go")
			if(mode == BOT_IDLE && ai_controller.blackboard[BB_MULEBOT_DESTINATION_BEACON])
				start()
				if(mode == BOT_DELIVER)
					INVOKE_ASYNC(src, PROC_REF(mule_say), MULE_LINE_DISPATCH)
			return
		if("auto_deliver")
			if(mode != BOT_IDLE || !auto_goal_area || !load || client)
				return
			ai_controller.set_blackboard_key(BB_MULEBOT_DESTINATION_BEACON, null)
			auto_deliver = TRUE
			update_bot_mode(new_mode = BOT_DELIVER)
			INVOKE_ASYNC(src, PROC_REF(mule_say), MULE_LINE_AUTO_DELIVER)
			return
		if("home")
			if(mode == BOT_IDLE || mode == BOT_DELIVER)
				var/was_on_job = (mode == BOT_DELIVER)
				// Someone with an ID sent us home: borrow their access for the trip back
				var/mob/living/living_user = isliving(user) ? user : null
				var/obj/item/card/id/user_id = living_user?.get_idcard(TRUE)
				var/list/user_access = user_id ? user_id.GetAccess() : list()
				var/list/kept_pass = trip_pass.Copy()
				// A recall cancels the delivery: its destination goes, and the trip home is a new trip
				if(was_on_job)
					end_trip("recalled")
					clear_stale_destination()
				recalled = TRUE
				start_home()
				// With an ID we swap our trip pass for theirs. Without one we keep the trip pass,
				// otherwise a mule sent home from inside a department could be locked in.
				trip_pass = length(user_access) ? list() : kept_pass
				borrowed_access = user_access.Copy()
				apply_trip_access()
				if(was_on_job || length(user_access))
					INVOKE_ASYNC(src, PROC_REF(mule_say), MULE_LINE_SENT_HOME)
			return
		if("autored") // the stock UI sends this typo, accept it too
			command = "autoret"
	return ..(command, user, params, pda)

// ---- UI ----

/mob/living/basic/bot/mulebot/custom/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MuleCustom", name)
		ui.open()

/mob/living/basic/bot/mulebot/custom/ui_data(mob/user)
	var/list/data = ..()
	data["destination"] = get_destination_name()
	data["autoDeliverAvailable"] = !!(auto_goal_area && load && mode == BOT_IDLE && !client)
	data["autoDelivering"] = auto_deliver
	data["jobStatus"] = trip ? "[job_status ? "[job_status]: " : ""][trip.describe()]" : job_status
	return data

/mob/living/basic/bot/mulebot/custom/examine(mob/user)
	. = ..()
	if(trip)
		. += span_notice("Its status display reads: [job_status ? "[job_status]. " : ""][capitalize(trip.describe())].")
	else if(job_status)
		. += span_notice("Its status display reads: [job_status].")
