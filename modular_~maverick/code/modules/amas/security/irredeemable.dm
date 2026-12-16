/**
 * Irredeemable: the lowest tier a criminal can sink to.
 *
 * Someone charged with enough murders, or locked on by the Justice Enforcer Team, is marked for the rest of the round.
 * Serving time, a cleared record or an admin clearing their stars does not lift it. AMAS medics leave them dead.
 * The murder count is set by MAVERICK_AMAS_IRREDEEMABLE_KILLS in the config.
 */
/datum/controller/subsystem/amas
	/// Everyone marked irredeemable this round, by name, to why
	var/list/irredeemable_names = list()

/datum/mind
	/// Why AMAS marked this person irredeemable, or null
	var/amas_irredeemable

/// How many murder charges make someone irredeemable. 0 means murders alone never do.
/proc/amas_irredeemable_kills()
	return CONFIG_GET(number/maverick_amas_irredeemable_kills)

/// Whether this person has been marked irredeemable this round
/proc/amas_is_irredeemable(mob/living/person)
	if(isnull(person))
		return FALSE
	if(person.mind?.amas_irredeemable)
		return TRUE
	return !isnull(SSamas.irredeemable_names[person.real_name])

/// Why this person is irredeemable, or null
/proc/amas_irredeemable_reason(mob/living/person)
	return person?.mind?.amas_irredeemable || SSamas.irredeemable_names[person?.real_name]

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

/// Marks the person behind a wanted entry irredeemable for the rest of the round. Returns TRUE if they were not already.
/datum/controller/subsystem/amas/proc/mark_irredeemable(datum/amas_wanted/entry, reason)
	var/mob/living/person = entry.get_person()
	if(amas_is_irredeemable(person) || (entry.name != "Unknown" && irredeemable_names[entry.name]))
		return FALSE
	if(entry.name != "Unknown")
		irredeemable_names[entry.name] = reason
	if(person)
		irredeemable_names[person.real_name] = reason
		if(person.mind)
			person.mind.amas_irredeemable = reason
	log_game("AMAS: [entry.name] marked irredeemable ([reason]).")
	message_admins("AMAS: [entry.name] is now irredeemable ([reason]). AMAS medics will leave them dead for the rest of the round.")
	if(ai_core)
		security_radio(ai_core, "[entry.name] is irredeemable. Do not revive.")
	return TRUE

/// How many murders a wanted entry charges
/proc/amas_count_murders(datum/amas_wanted/entry)
	. = 0
	for(var/charge in entry?.charges)
		// Charges read "hh:mm:ss Crime (reporter)"
		var/crime_start = findtext(charge, " ") + 1
		if(findtext(charge, "Murder", crime_start, crime_start + length("Murder")))
			.++
