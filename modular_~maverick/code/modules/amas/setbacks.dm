/**
 * Departments that keep losing call for more help and work as a squad.
 *
 * Aeri, Dec 31: "Lavaland is kicking our ass today, miner squad, form up and stick together. Headcount of mining borgs
 * upped to four." A department notes a setback each time something beats one of its units, like a miner sent home
 * damaged. Enough setbacks close together and the department steps up: one more standing unit for it, up to its cap,
 * and squad mode, where its units stick together and back each other up. A quiet spell brings the headcount back down.
 * Any department can note setbacks. What squad mode means is up to each one: miners join each other's fights.
 */
/datum/amas_dept_setbacks
	/// world.time of each recent setback
	var/list/times = list()
	/// Extra standing units called for
	var/boost = 0
	/// world.time squad mode ends
	var/squad_until = 0
	/// world.time of the last step up or down
	var/changed_at = 0
	/// The most extra standing units this department may call for
	var/cap = AMAS_STANDING_BOOST_CAP

/datum/controller/subsystem/amas
	/// Department key with its setback record
	var/list/dept_setbacks = list()

/// The setback record for a department, made on first use. Aeri: mining goes up to four cyborgs.
/datum/controller/subsystem/amas/proc/setbacks_for(key)
	var/datum/amas_dept_setbacks/record = dept_setbacks[key]
	if(isnull(record))
		record = new
		if(key == "mining")
			record.cap = 3
		dept_setbacks[key] = record
	return record

/// Something beat one of this department's units. Enough of these close together and the department steps up.
/datum/controller/subsystem/amas/proc/note_setback(key, what)
	var/datum/amas_dept_setbacks/record = setbacks_for(key)
	for(var/when in record.times.Copy())
		if(world.time - when > AMAS_SETBACK_WINDOW)
			record.times -= when
	record.times += world.time
	log_game("AMAS: setback for [key]: [what] ([length(record.times)] in the last [DisplayTimeText(AMAS_SETBACK_WINDOW)]).")
	if(length(record.times) < AMAS_SETBACK_THRESHOLD)
		return FALSE
	record.times.Cut()
	record.squad_until = world.time + AMAS_SQUAD_MODE_TIME
	record.changed_at = world.time
	record.boost = min(record.boost + 1, record.cap)
	log_game("AMAS: [key] keeps losing. Squad mode on, [record.boost] extra standing units called for.")
	return TRUE

/// Whether this department's units are working as a squad
/datum/controller/subsystem/amas/proc/squad_mode(key)
	var/datum/amas_dept_setbacks/record = dept_setbacks[key]
	return record && world.time < record.squad_until

/// Extra standing units this department called for
/datum/controller/subsystem/amas/proc/standing_boost(key)
	var/datum/amas_dept_setbacks/record = dept_setbacks[key]
	return record ? record.boost : 0

/// Extra units a department called for drop off one at a time after a long quiet spell
/datum/controller/subsystem/amas/proc/relax_setbacks()
	for(var/key in dept_setbacks)
		var/datum/amas_dept_setbacks/record = dept_setbacks[key]
		if(record.boost > 0 && world.time - record.changed_at > AMAS_SETBACK_RELAX_TIME && world.time >= record.squad_until)
			record.boost -= 1
			record.changed_at = world.time
			log_game("AMAS: [key] has been quiet. One fewer extra standing unit.")

/// The setback key a crew job's work counts under. Shaft miners share mining's with the mining cyborgs.
/proc/amas_setback_key(datum/job/job)
	if(istype(job, /datum/job/shaft_miner))
		return "mining"
	return job ? LOWER_TEXT(job.title) : null

/**
 * Why units working under this key should not be sent home now, or null when they may go. Nobody leaves in an
 * emergency or while their department keeps losing (Aeri, Dec 31).
 */
/datum/controller/subsystem/amas/proc/recall_held(key)
	if(SSsecurity_level.get_current_level_as_number() >= SEC_LEVEL_RED)
		return "the station is on [SSsecurity_level.get_current_level_as_text()] alert"
	if(key && squad_mode(key))
		return "[key] is still struggling"
	return null
