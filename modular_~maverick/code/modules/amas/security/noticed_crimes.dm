/**
 * Obvious crimes done in plain sight: hacking a door, emagging a machine, a spy beaming loot away with their PDA.
 *
 * Leadership's rule (Aeri, Dec 31): someone watching should be able to notice these. Security almost always does. Anyone
 * else only sometimes does, since a crewmember busy with their own job may not see what the person beside them is doing.
 * Each AMAS body in view rolls once per crime. Fights and killings are not this: everyone notices those.
 * The chances are on SSamas, so an admin can change them for a test.
 */
/datum/controller/subsystem/amas
	/// Percent chance an AMAS officer or warden who could see an obvious crime notices it
	var/notice_chance_security = AMAS_NOTICE_CHANCE_SECURITY
	/// Percent chance any other AMAS body who could see an obvious crime notices it
	var/notice_chance_crew = AMAS_NOTICE_CHANCE_CREW
	/// "offender ref|crime" with the world.time it may be booked again, so a hallway of hacked doors is one charge
	var/list/obvious_crime_cooldowns = list()

/**
 * An obvious crime happened. Each AMAS body that could see it rolls to notice, and whoever noticed handles it like any other
 * crime: an officer books it, anyone else radios it in. Returns whether anyone noticed.
 */
/datum/controller/subsystem/amas/proc/obvious_crime_seen(mob/living/offender, crime, crime_stars, atom/victim)
	if(QDELETED(offender))
		return FALSE
	var/key = "[REF(offender)]|[crime]"
	if(world.time < obvious_crime_cooldowns[key])
		return FALSE
	var/list/unnoticed = list()
	for(var/datum/amas_brain/brain as anything in witnesses_of(offender, list(victim)))
		if(!prob(notice_chance_of(brain)))
			unnoticed += brain.body
	var/datum/amas_brain/security/warden/watcher = camera_watcher_of(offender)
	if(watcher && !prob(notice_chance_security))
		unnoticed += watcher.body
	if(!crime_seen(offender, crime, crime_stars, victim, null, unnoticed))
		return FALSE
	obvious_crime_cooldowns[key] = world.time + AMAS_OBVIOUS_CRIME_COOLDOWN
	return TRUE

/// The percent chance this body notices an obvious crime in front of it
/datum/controller/subsystem/amas/proc/notice_chance_of(datum/amas_brain/brain)
	return istype(brain, /datum/amas_brain/security) ? notice_chance_security : notice_chance_crew

/// Emagging a machine or door. Cyborgs have their own charge in emag.dm.
/obj/item/card/emag/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. != ITEM_INTERACT_SUCCESS || !isliving(user) || ismob(interacting_with))
		return
	INVOKE_ASYNC(SSamas, TYPE_PROC_REF(/datum/controller/subsystem/amas, obvious_crime_seen), user, "Emagging station equipment", AMAS_EMAG_STARS, interacting_with)

/// A spy finishing a bounty: the item vanishes in a beam from their PDA, in front of whoever is there
/datum/component/spy_uplink/steal_process(atom/movable/stealing, mob/living/spy, datum/spy_bounty/bounty)
	. = ..()
	if(.)
		SSamas.obvious_crime_seen(spy, "Theft", AMAS_THEFT_STARS)
