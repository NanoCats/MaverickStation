/**
 * Ghost role events that the game runs itself when no ghost takes the role.
 *
 * On a quiet server the ghost poll for a midround monster often finds nobody, and the event used to just fizzle. Now the
 * monster comes anyway, run by its own AI, so random events still happen with one player or none.
 */
/datum/round_event/ghost_role
	/// The AI-run mob to spawn when no ghost takes the role. Null leaves the event to fizzle as before.
	var/wild_type

/// Spawns the AI-run version of the role at a turf. Returns the spawn result for spawn_role().
/datum/round_event/ghost_role/proc/spawn_wild_instead(turf/spawn_location)
	if(isnull(wild_type))
		return NOT_ENOUGH_PLAYERS
	if(isnull(spawn_location))
		return MAP_ERROR
	var/mob/living/wild = new wild_type(spawn_location)
	message_admins("No ghost took the [role_name] role, so the game runs one: [ADMIN_LOOKUPFLW(wild)].")
	log_game("No ghost took the [role_name] role, so an AI-run one spawned at [AREACOORD(wild)].")
	spawned_mobs += wild
	return SUCCESSFUL_SPAWN

/datum/round_event/ghost_role/void_walker
	wild_type = /mob/living/basic/voidwalker/wild

/datum/round_event/ghost_role/void_walker/spawn_role()
	. = ..()
	if(. != NOT_ENOUGH_PLAYERS)
		return .
	var/turf/spawn_location = find_space_spawn()
	. = spawn_wild_instead(spawn_location)
	if(. == SUCCESSFUL_SPAWN)
		playsound(spawn_location, 'sound/effects/magic/ethereal_exit.ogg', 50, TRUE, -1)
