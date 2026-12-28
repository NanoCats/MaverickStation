/**
 * Respawn on a timer.
 *
 * Upstream already has the Respawn verb (OOC tab), the RESPAWN_DELAY wait and the
 * "only as a new character" mode. Maverick turns them on by default and adds:
 * - a countdown in the Status tab while you are dead
 * - a chat notice when the wait is over
 * - an admin verb to change the wait mid-round
 *
 * The values live in config/maverick/maverick_config.txt. The defaults below only
 * apply if that file leaves them out.
 */

/datum/config_entry/flag/allow_respawn
	default = RESPAWN_FLAG_NEW_CHARACTER

/datum/config_entry/number/respawn_delay
	default = 15 MINUTES

/// Most minutes the admin verb accepts
#define MAVERICK_RESPAWN_MAX_MINUTES 120

/datum/persistent_client
	/// Timer for the "you can respawn now" notice
	var/maverick_respawn_notice_timer

/**
 * Deciseconds left before this mob may use the Respawn verb.
 * Matches the checks in check_respawn_delay(), Bubber's round start grace period included.
 * Returns 0 when the wait is over, or null when respawn does not apply to this mob.
 */
/mob/proc/maverick_respawn_time_left()
	if(CONFIG_GET(flag/allow_respawn) == RESPAWN_FLAG_DISABLED)
		return null
	if(stat != DEAD || isnewplayer(src) || !persistent_client)
		return null
	if(isobserver(src))
		// A ghost whose body is still alive (an admin ghost, or someone who stepped out of their body) is not dead
		var/mob/dead/observer/ghost = src
		if(ghost.can_reenter_corpse && ghost.mind?.current && ghost.mind.current.stat != DEAD)
			return null
	var/required_delay = CONFIG_GET(number/respawn_delay)
	if(!required_delay || world.time < CONFIG_GET(number/respawn_grace_period))
		return 0
	return max(0, required_delay - (world.time - persistent_client.time_of_death))

/mob/get_status_tab_items()
	. = ..()
	var/time_left = maverick_respawn_time_left()
	if(isnull(time_left))
		return
	if(time_left > 0)
		. += "Respawn in: [DisplayTimeText(time_left, 1)]"
	else
		. += "Respawn: ready (OOC tab, Respawn)"

/// Starts or restarts the timer for the "you can respawn now" notice
/datum/persistent_client/proc/maverick_schedule_respawn_notice()
	if(maverick_respawn_notice_timer)
		deltimer(maverick_respawn_notice_timer)
		maverick_respawn_notice_timer = null
	var/time_left = mob?.maverick_respawn_time_left()
	if(isnull(time_left))
		return
	// A short wait even at zero, so the notice comes after the death messages
	maverick_respawn_notice_timer = addtimer(CALLBACK(src, PROC_REF(maverick_respawn_notice)), max(time_left, 2 SECONDS), TIMER_STOPPABLE)

/datum/persistent_client/proc/maverick_respawn_notice()
	maverick_respawn_notice_timer = null
	var/time_left = mob?.maverick_respawn_time_left()
	if(isnull(time_left))
		return // Revived, already respawned, or respawn was turned off
	if(time_left > 0)
		// The wait went up while we were counting. Count again.
		maverick_schedule_respawn_notice()
		return
	if(!client)
		return
	to_chat(mob, span_boldnotice("You can respawn now. Use Respawn in the OOC tab to go back to the lobby and join as someone new."))
	SEND_SOUND(mob, sound('sound/misc/bloop.ogg', volume = 50))

/mob/living/death(gibbed)
	. = ..()
	if(.)
		persistent_client?.maverick_schedule_respawn_notice()

/mob/living/ghostize(can_reenter_corpse = TRUE, forced = FALSE)
	. = ..()
	var/mob/dead/observer/ghost = .
	if(istype(ghost))
		ghost.persistent_client?.maverick_schedule_respawn_notice()

ADMIN_VERB(set_respawn_delay, R_SERVER, "Set Respawn Delay", "Set how many minutes a player must be dead before they can respawn.", ADMIN_CATEGORY_SERVER)
	var/current_minutes = round(CONFIG_GET(number/respawn_delay) / (1 MINUTES), 0.1)
	var/new_minutes = tgui_input_number(user, "Minutes a player must be dead before Respawn works. 0 means no wait.", "Set Respawn Delay", current_minutes, MAVERICK_RESPAWN_MAX_MINUTES, 0, round_value = FALSE)
	if(isnull(new_minutes))
		return
	new_minutes = clamp(new_minutes, 0, MAVERICK_RESPAWN_MAX_MINUTES)
	CONFIG_SET(number/respawn_delay, round(new_minutes MINUTES))

	message_admins(span_adminnotice("[key_name_admin(user)] set the respawn delay to [new_minutes] minute\s."))
	log_admin("[key_name(user)] set the respawn delay to [new_minutes] minute\s.")
	SSblackbox.record_feedback("nested tally", "admin_toggle", 1, list("Set Respawn Delay", "[new_minutes]"))

	// Dead players waiting on the old value get their notice at the right time
	for(var/datum/persistent_client/player as anything in GLOB.persistent_clients)
		if(player.maverick_respawn_notice_timer)
			player.maverick_schedule_respawn_notice()

#undef MAVERICK_RESPAWN_MAX_MINUTES
