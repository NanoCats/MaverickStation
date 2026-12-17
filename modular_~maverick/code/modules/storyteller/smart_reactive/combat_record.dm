/**
 * A light combat record per player, kept between rounds, so Smart Reactive has a rough idea who can hold their own.
 *
 * It counts two things only: kills (someone the player hit last died) and deaths. Each round the old numbers fade a
 * little, so the record follows how someone plays now. The proficiency it gives is a gentle multiplier, from about
 * 0.75 for someone who mostly dies to about 1.3 for someone who mostly wins, and a new player starts at 1.
 */
GLOBAL_DATUM(combat_record, /datum/combat_record)

/// The combat record, made the first time something asks for it
/proc/get_combat_record() as /datum/combat_record
	if(!GLOB.combat_record)
		GLOB.combat_record = new
	return GLOB.combat_record

/datum/combat_record
	/// ckey -> list("kills" = number, "deaths" = number)
	var/list/records
	/// ckeys whose record already faded this round
	var/list/faded_this_round = list()
	/// Set when something changed that is not on disk yet
	var/dirty = FALSE

/datum/combat_record/New()
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH, PROC_REF(on_mob_death))

/datum/combat_record/proc/load()
	if(records)
		return
	records = list()
	#ifndef UNIT_TESTS
	if(!fexists(SMART_REACTIVE_RECORD_FILE))
		return
	var/list/contents = json_decode(rustg_file_read(SMART_REACTIVE_RECORD_FILE))
	if(islist(contents))
		records = contents
	#endif

/// Writes the record if it changed. Called by the director now and then, not on every death.
/datum/combat_record/proc/save()
	if(!dirty)
		return
	dirty = FALSE
	#ifndef UNIT_TESTS
	rustg_file_write(json_encode(records), SMART_REACTIVE_RECORD_FILE)
	#endif

/// The record for a ckey, faded once for this round the first time it is touched
/datum/combat_record/proc/entry(ckey)
	load()
	var/list/found = records[ckey]
	if(!islist(found))
		found = list("kills" = 0, "deaths" = 0)
		records[ckey] = found
	if(!faded_this_round[ckey])
		faded_this_round[ckey] = TRUE
		found["kills"] = round(found["kills"] * SMART_REACTIVE_RECORD_DECAY, 0.01)
		found["deaths"] = round(found["deaths"] * SMART_REACTIVE_RECORD_DECAY, 0.01)
		dirty = TRUE
	return found

/datum/combat_record/proc/add_kill(ckey)
	var/list/found = entry(ckey)
	found["kills"] += 1
	dirty = TRUE

/datum/combat_record/proc/add_death(ckey)
	var/list/found = entry(ckey)
	found["deaths"] += 1
	dirty = TRUE

/// About 0.75 to 1.3. One for someone with no record.
/datum/combat_record/proc/proficiency(ckey)
	if(!ckey)
		return 1
	load()
	var/list/found = records[ckey]
	if(!islist(found))
		return 1
	var/ratio = (found["kills"] + 2) / (found["deaths"] + 2)
	return clamp(0.75 + 0.25 * ratio, 0.75, 1.3)

/datum/combat_record/proc/on_mob_death(datum/source, mob/living/died, gibbed)
	SIGNAL_HANDLER
	if(!isliving(died))
		return
	if(died.ckey)
		add_death(died.ckey)
	var/killer = died.lastattackerckey
	if(killer && killer != died.ckey)
		add_kill(killer)
