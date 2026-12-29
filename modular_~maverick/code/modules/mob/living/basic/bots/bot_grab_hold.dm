// Aggressive grabs hold bots.
//
// Bots spawn with status_flags = NONE, so they lack CANPUSH, and /mob/living/proc/grabbedby()
// refuses to upgrade a pull on them ("can't be grabbed more aggressively"). The grab stays
// passive, nothing stops the AI move loop, and the bot walks out of reach, which breaks the pull.
//
// Once the grab really is aggressive, upstream already does the holding: build_incapacitated()
// sets INCAPABLE_GRAB, and /datum/ai_movement/proc/allowed_to_move() refuses AI steps while the
// pawn is incapacitated and pulled. Drag moves from the puller (move_from_pull) do not go through
// the AI move loop, so the puller can still haul the bot around. Bot AI keeps thinking while
// grabbed (CAN_ACT_WHILE_GRABBED is in DEFAULT_AI_FLAGS), it just cannot walk.
//
// So this file only:
// 1. lets a pull on a bot be upgraded without giving bots CANPUSH (CANPUSH would also let
//    anyone shove dense bots like the ED-209 and MULE around by walking into them);
// 2. gives an AI-driven bot that wants to move a periodic resist_grab(), the same roll a player
//    gets by trying to walk, so a grab is a hold and not a permanent lock.
// Player-possessed bots already resist through client movement and are left alone.

/// How often a grabbed, AI-driven bot may try to break an aggressive (or stronger) grab.
/// The first try comes this long after the grab is upgraded. Escape odds per try are the
/// standard resist_grab() ones (60% at aggressive, 30% at neck, 20% at kill).
#define MAVERICK_BOT_GRAB_RESIST_COOLDOWN (8 SECONDS)

/mob/living/basic/bot
	/// Gates how often the AI tries to break an aggressive grab.
	COOLDOWN_DECLARE(maverick_grab_resist_cooldown)

/mob/living/basic/bot/grabbedby(mob/living/user, supress_message = FALSE, grabbed_part)
	// Starting a pull, a bot that can already be pushed, and push immune bots all keep the upstream path.
	if((status_flags & CANPUSH) || HAS_TRAIT(src, TRAIT_PUSHIMMUNE) || user == src || anchored || !isturf(user.loc) || user.pulling != src)
		return ..()

	// Same as upstream from here, minus the CANPUSH check.
	if(user.grab_state >= GRAB_AGGRESSIVE && HAS_TRAIT(user, TRAIT_PACIFISM))
		to_chat(user, span_warning("You don't want to risk hurting [src]!"))
		return FALSE

	if(grippedby(user))
		COOLDOWN_START(src, maverick_grab_resist_cooldown, MAVERICK_BOT_GRAB_RESIST_COOLDOWN)
	update_incapacitated()

/mob/living/basic/bot/Life(seconds_per_tick = SSMOBS_DT)
	. = ..()
	maverick_try_break_hold()

/// Rolls resist_grab() for an AI-driven bot that is held aggressively and wants to go somewhere.
/// Returns TRUE if a resist was attempted.
/mob/living/basic/bot/proc/maverick_try_break_hold()
	if(client || isnull(pulledby) || pulledby.grab_state < GRAB_AGGRESSIVE)
		return FALSE
	if(!(bot_mode_flags & BOT_MODE_ON) || !ai_controller?.able_to_run)
		return FALSE
	// Only struggle while the AI is trying to walk, like a player who only resists by moving.
	if(isnull(ai_controller.blackboard[BB_CURRENT_MOVEMENT_TARGET]))
		return FALSE
	if(!COOLDOWN_FINISHED(src, maverick_grab_resist_cooldown))
		return FALSE
	COOLDOWN_START(src, maverick_grab_resist_cooldown, MAVERICK_BOT_GRAB_RESIST_COOLDOWN)
	resist_grab(TRUE)
	return TRUE

#undef MAVERICK_BOT_GRAB_RESIST_COOLDOWN
