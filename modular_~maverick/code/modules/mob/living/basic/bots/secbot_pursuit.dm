// Securitron chases that plan a route when stepping straight at the suspect stops working,
// and give up when there is no route at all.
//
// secbot.bt.json chases with basic_avoidance: step toward the suspect, side-step small obstacles.
// That is quick and stays as the first choice. But it cannot get around a counter or a U-shaped
// wall, and nothing ever checked whether the suspect was reachable, so a suspect behind glass
// kept the bot bumping the glass for as long as they stayed in view.
//
// Now, when the step-toward chase stalls, the next leg of the chase uses the bot's normal route
// planner. If that also finds no way through, the bot drops the suspect and ignores them for its
// usual cooldown (one minute for securitrons). Arrest rules, ranges and speeds are untouched.

/datum/ai_controller/basic_controller/bot/secbot/TryPossessPawn(atom/new_pawn)
	. = ..()
	if(. & AI_CONTROLLER_INCOMPATIBLE)
		return
	RegisterSignal(new_pawn, COMSIG_MOB_AI_MOVEMENT_FAILED, PROC_REF(maverick_on_chase_stalled))

/datum/ai_controller/basic_controller/bot/secbot/UnpossessPawn(destroy)
	if(pawn)
		UnregisterSignal(pawn, COMSIG_MOB_AI_MOVEMENT_FAILED)
	return ..()

/// The chase leg asks for basic_avoidance every time it starts. Hand it the route planner
/// instead once step-toward has already stalled on this same suspect.
/datum/ai_controller/basic_controller/bot/secbot/change_ai_movement_type(datum/ai_movement/new_movement)
	if(new_movement == /datum/ai_movement/basic_avoidance)
		var/atom/suspect = blackboard[BB_CURRENT_TARGET]
		if(!isnull(suspect) && blackboard[BB_MAVERICK_PURSUIT_PLANNED] == suspect)
			new_movement = initial(ai_movement)
	return ..()

/datum/ai_controller/basic_controller/bot/secbot/proc/maverick_on_chase_stalled(datum/source, atom/movement_target)
	SIGNAL_HANDLER
	var/atom/suspect = blackboard[BB_CURRENT_TARGET]
	if(QDELETED(suspect))
		return
	// Standing next to the suspect counts as a failed step for the movement code. That is an arrest, not a stall.
	if(get_dist(pawn, suspect) <= 1)
		return
	var/mob/living/basic/bot/bot_pawn = pawn
	if(blackboard[BB_MAVERICK_PURSUIT_PLANNED] != suspect)
		set_blackboard_key(BB_MAVERICK_PURSUIT_PLANNED, suspect)
		bot_pawn.maverick_set_status("Planning a route to [suspect]")
		return
	// The planned route failed too, so there is no way to reach them from here.
	clear_blackboard_key(BB_MAVERICK_PURSUIT_PLANNED)
	add_to_blacklist(suspect)
	bot_pawn.maverick_set_status("No path to [suspect]")
	clear_blackboard_key(BB_CURRENT_TARGET)

/datum/ai_controller/basic_controller/bot/secbot/on_clear_target()
	. = ..()
	clear_blackboard_key(BB_MAVERICK_PURSUIT_PLANNED)
