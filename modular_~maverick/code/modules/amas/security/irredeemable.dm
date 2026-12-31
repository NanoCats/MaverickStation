/**
 * Irredeemable: the lowest tier a criminal can sink to.
 *
 * Someone charged with enough murders, or locked on by the Justice Enforcer Team, is marked for the rest of the round.
 * Serving time, a cleared record or an admin clearing their stars does not lift it. AMAS medics leave them dead.
 * The murder count is set by MAVERICK_AMAS_IRREDEEMABLE_KILLS in the config.
 */
/datum/controller/subsystem/amas
	/// People without a mind marked irredeemable this round, by their real name, to why. Anyone with a mind is marked on the mind.
	var/list/irredeemable_names = list()

/datum/mind
	/// Why AMAS marked this person irredeemable, or null
	var/amas_irredeemable

/// How many murder charges make someone irredeemable. 0 means murders alone never do.
/proc/amas_irredeemable_kills()
	return CONFIG_GET(number/maverick_amas_irredeemable_kills)

/**
 * Whether this person has been marked irredeemable this round.
 * The mark sits on the character's mind, so someone wearing a killer's ID or face is not mistaken for the killer.
 * Only people with no mind at all are known by name.
 */
/proc/amas_is_irredeemable(mob/living/person)
	return !isnull(amas_irredeemable_reason(person))

/// Why this person is irredeemable, or null
/proc/amas_irredeemable_reason(mob/living/person)
	if(isnull(person))
		return null
	if(person.mind)
		return person.mind.amas_irredeemable
	return SSamas.irredeemable_names[person.real_name]

/// Marks someone irredeemable if their charges now call for it
/datum/controller/subsystem/amas/proc/check_irredeemable(datum/amas_wanted/entry)
	if(isnull(entry))
		return
	if(entry.locked_on)
		mark_irredeemable(entry, "locked on by the Justice Enforcer Team")
		return
	var/kills = amas_irredeemable_kills()
	var/murders = amas_count_murders(entry)
	if(kills > 0 && murders >= kills)
		mark_irredeemable(entry, "charged with [murders] murders")

/**
 * Marks the person behind a wanted entry irredeemable for the rest of the round. Returns TRUE if they were not already.
 *
 * The entry's name is only who AMAS thinks it saw, and an ID or a disguise can put an innocent face to it. So the mark
 * goes on whoever actually committed the last charged crime, and failing that on the person AMAS last saw. Never on a name.
 */
/datum/controller/subsystem/amas/proc/mark_irredeemable(datum/amas_wanted/entry, reason)
	var/mob/living/person = entry.get_culprit()
	if(isnull(person) || amas_is_irredeemable(person))
		return FALSE
	if(person.mind)
		person.mind.amas_irredeemable = reason
	else
		irredeemable_names[person.real_name] = reason
	log_game("AMAS: [key_name(person)], known to AMAS as [entry.name], marked irredeemable ([reason]).")
	message_admins("AMAS: [ADMIN_LOOKUPFLW(person)], known to AMAS as [entry.name], is now irredeemable ([reason]). AMAS medics will leave them dead for the rest of the round. Lift it with AMAS Lift Irredeemable.")
	if(ai_core)
		security_radio(ai_core, "[capitalize(entry.spoken_name())] is irredeemable. Do not revive.")
	return TRUE

/// Lifts the irredeemable mark, for admins putting right a mistake. Returns TRUE if there was one.
/datum/controller/subsystem/amas/proc/lift_irredeemable(mob/living/person)
	if(!amas_is_irredeemable(person))
		return FALSE
	if(person.mind)
		person.mind.amas_irredeemable = null
	irredeemable_names -= person.real_name
	return TRUE

/// How many murders a wanted entry charges
/proc/amas_count_murders(datum/amas_wanted/entry)
	. = 0
	for(var/charge in entry?.charges)
		// Charges read "hh:mm:ss Crime (reporter)"
		var/crime_start = findtext(charge, " ") + 1
		if(findtext(charge, "Murder", crime_start, crime_start + length("Murder")))
			.++
