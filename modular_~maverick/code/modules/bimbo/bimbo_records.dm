// Keeps the crew and security records in step with the makeover: gender and a fresh photo.
// The job title is set by overwrite_job() through GLOB.manifest.modify().

/// How long to wait between tries when the holder is still lying down.
#define BIMBO_RECORD_PHOTO_RETRY (5 SECONDS)
/// Tries before we give up waiting and take the photo anyway.
#define BIMBO_RECORD_PHOTO_TRIES 12

/datum/component/bimbo
	/// TRUE while a record photo is waiting to be taken, so steps close together share one photo.
	var/record_update_queued = FALSE

/// Asks for a record update. The photo waits until the holder is on their feet, so it isn't taken sideways.
/datum/component/bimbo/proc/queue_record_update()
	if(record_update_queued)
		return
	record_update_queued = TRUE
	addtimer(CALLBACK(src, PROC_REF(update_records), 1), BIMBO_RECORD_PHOTO_RETRY)

/datum/component/bimbo/proc/update_records(tries)
	var/mob/living/carbon/human/holder = parent
	if(QDELETED(holder))
		return
	if(holder.body_position != STANDING_UP && tries < BIMBO_RECORD_PHOTO_TRIES)
		addtimer(CALLBACK(src, PROC_REF(update_records), tries + 1), BIMBO_RECORD_PHOTO_RETRY)
		return
	record_update_queued = FALSE
	var/datum/record/crew/record = find_record(holder.real_name)
	if(!record)
		return
	if(hardcore && !transforming)
		update_contract(record)
	switch(holder.gender)
		if(FEMALE)
			record.gender = "Female"
		if(MALE)
			record.gender = "Male"
		else
			record.gender = "Other"
	GLOB.manifest.change_pictures(holder.real_name, holder)

/datum/component/bimbo/makeover_step(hair_color)
	. = ..()
	if(.)
		queue_record_update()

/datum/component/bimbo/wake_from_overwrite()
	. = ..()
	queue_record_update()

#undef BIMBO_RECORD_PHOTO_RETRY
#undef BIMBO_RECORD_PHOTO_TRIES

/// Leave medical and security history alone. Append a single employment line to the existing file.
/datum/component/bimbo/proc/update_contract(datum/record/crew/record)
	var/entry = "LustWish talent contract on file. Concurrent departmental employment approved."
	if(!findtext(record.past_general_records, entry))
		record.past_general_records = record.past_general_records ? "[record.past_general_records]\n[entry]" : entry
