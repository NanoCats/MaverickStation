/**
 * Whose side a brain decides for.
 *
 * Every AMAS brain, crew or NPC antagonist, runs on one body layer: pathing and doors its own access opens, aim and
 * combat skill, putting out a fire on itself, picking its own gear back up, talking on a radio it carries, boarding a
 * shuttle. Those are skills. Anyone with the body can use them, whichever side they are on.
 *
 * Decisions that depend on whose side a unit is on are not shared:
 * - Crew only: reporting crimes and hazards, calling departments on the radio, asking Robotics for repairs or the AI
 *   core to open a door, heads' orders, department work and recalls. AMAS_CREW_ONLY guards these.
 * - Each side has its own answer: who to ask for help, which channel to talk on, where to go when the shuttle docks,
 *   what to do on being attacked or killed. The crew's answer stays on /datum/amas_brain and the opposing force's
 *   answer is on /datum/amas_brain/pve.
 *
 * A nuclear operative may get treated by its squad's medic or radio its own team. It never radios Medbay for a
 * paramedic. maverick/notes/opfor-decisions.md has the full sorting of what a brain does.
 *
 * The base type is also the crew's root, because every crew brain is a direct subtype of it. So a new crew habit
 * either sits behind AMAS_CREW_ONLY, or runs from check_crew_urgent() or a crew step in think(). The
 * amas_opfor_decisions unit test fails when an NPC antagonist reaches one.
 */
/datum/amas_brain
	/// Whose side we decide for: AMAS_SIDE_CREW or AMAS_SIDE_OPFOR
	var/allegiance = AMAS_SIDE_CREW

/datum/amas_brain/pve
	allegiance = AMAS_SIDE_OPFOR

/datum/amas_brain/proc/is_crew()
	return allegiance == AMAS_SIDE_CREW

/// Whether this person is on our side, so we do not resist them or count their hits as an attack
/datum/amas_brain/proc/on_our_side(mob/living/other)
	return !isnull(SSamas.brain_of(other))

/datum/amas_brain/pve/on_our_side(mob/living/other)
	return is_ally(other)

/**
 * The crew's urgent checks, run every tick after the threat scan for crew brains only. A crew habit that has to cut
 * in on other work, like going to Robotics for repairs, overrides this instead of check_urgent().
 */
/datum/amas_brain/proc/check_crew_urgent()
	AMAS_CREW_ONLY
	check_repairs()

/**
 * A brain on another side reached a crew-only decision. It gets nothing, and the call is kept for the unit test and
 * the game log, once per brain type and proc.
 */
/datum/amas_brain/proc/note_crew_leak(what)
	var/key = "[type] [what]"
	if(SSamas.crew_leaks[key])
		SSamas.crew_leaks[key]++
		return
	SSamas.crew_leaks[key] = 1
	log_game("AMAS: [name] ([body?.real_name]) reached the crew-only decision [what]. Refused.")

/datum/controller/subsystem/amas
	/// Crew-only decisions an NPC antagonist reached, as "brain type proc" to how many times
	var/list/crew_leaks = list()
