// Bot diagnostics on examine.
//
// A bot standing still told nobody why. Now anyone with a diagnostic HUD, any silicon and any
// ghost sees a short status when they examine a bot: what it is doing, its current target, and
// the last thing that happened to it ("No path to the floor", "No eligible patients").
// Nothing is announced; the status only shows on examine.

/mob/living/basic/bot
	/// Short, player-readable note on what the bot last did or why it is idle.
	var/maverick_status = null
	/// world.time when maverick_status was last set.
	var/maverick_status_time = 0

/// Records a diagnostic note. Cheap: one string and a timestamp, no announcement.
/mob/living/basic/bot/proc/maverick_set_status(text)
	if(text == maverick_status)
		return
	maverick_status = text
	maverick_status_time = world.time

/mob/living/basic/bot/proc/maverick_can_read_diagnostics(mob/user)
	return HAS_TRAIT(user, TRAIT_DIAGNOSTIC_HUD) || issilicon(user) || isobserver(user)

/// Standing notes that come from settings rather than events, such as stationary mode.
/mob/living/basic/bot/proc/maverick_standing_notes()
	. = list()
	if(!(bot_mode_flags & BOT_MODE_ON))
		return
	if(!(bot_mode_flags & BOT_MODE_AUTOPATROL))
		. += "Stationary post"

/mob/living/basic/bot/medbot/maverick_standing_notes()
	. = ..()
	if(medical_mode_flags & MEDBOT_STATIONARY_MODE)
		. += "Stationary mode"

/mob/living/basic/bot/examine(mob/user)
	. = ..()
	if(!maverick_can_read_diagnostics(user) || client)
		return
	var/list/notes = list("Diagnostics: [get_mode_ui()]")
	var/atom/target = ai_controller?.blackboard[BB_CURRENT_TARGET]
	if(!QDELETED(target))
		notes += "target [target]"
	notes += maverick_standing_notes()
	if(maverick_status)
		notes += "[maverick_status] ([DisplayTimeText(world.time - maverick_status_time, 1)] ago)"
	. += span_notice(jointext(notes, ". ") + ".")

/datum/ai_controller/basic_controller/bot/note_unreachable_target(atom/target)
	. = ..()
	var/mob/living/basic/bot/bot_pawn = pawn
	if(istype(bot_pawn) && !QDELETED(target))
		bot_pawn.maverick_set_status("No path to [target]")
