/**
 * One way for automatic systems to change a crew record's wanted status: a lapsed fine, AMAS security, a served sentence.
 *
 * Some statuses can only be lifted by someone with the authority to, like a death warrant, which only death warrant
 * authority may rescind. Automatic changes leave those alone, so a fine running out or a cell timer ending never quietly
 * turns a death warrant into an arrest or a discharge. People setting a status by hand at a console or a HUD go through
 * that console's own authority checks instead.
 */

/// Statuses automatic systems never replace
GLOBAL_LIST_INIT(wanted_statuses_held, held_wanted_statuses())

/proc/held_wanted_statuses()
	. = list()
#ifdef WANTED_EXECUTE
	. += WANTED_EXECUTE
#endif

/// Whether automatic systems may change this record's status at all
/proc/wanted_status_changeable(datum/record/crew/record)
	return !isnull(record) && !(record.wanted_status in GLOB.wanted_statuses_held)

/**
 * Sets a record's wanted status for an automatic system and updates the security HUDs.
 * Leaves a held status alone. Source names what asked, for the logs. Returns TRUE if the status changed.
 */
/proc/set_wanted_status(datum/record/crew/record, new_status, source)
	if(isnull(record) || record.wanted_status == new_status)
		return FALSE
	if(!wanted_status_changeable(record))
		log_game("[source || "Something automatic"] tried to set [record.name] from [record.wanted_status] to [new_status], and was refused.")
		return FALSE
	record.wanted_status = new_status
	update_matching_security_huds(record.name)
	return TRUE
