/**
 * Mail, the way Aeri's recording runs it: cargo sets the mail sorter down if the station has none yet, opens the mail
 * crates that come in on the shuttle and loads every letter into the sorter. From there everyone swipes their ID on
 * the sorter for their own mail.
 */

#define MAIL_STAGE_FETCH "fetch"
#define MAIL_STAGE_LOAD "load"
/// How many letters the sorter holds, as its own file has it
#define AMAS_MAIL_SORTER_CAPACITY 100

/datum/controller/subsystem/amas
	/// Mail crates in the round
	var/list/obj/structure/closet/crate/mail/mail_crates = list()
	/// Flat-packed mail sorters in the round
	var/list/obj/item/flatpack/mailsorter/mail_sorter_packs = list()

/obj/structure/closet/crate/mail/Initialize(mapload)
	. = ..()
	SSamas.mail_crates += src

/obj/structure/closet/crate/mail/Destroy()
	SSamas.mail_crates -= src
	return ..()

/obj/item/flatpack/mailsorter/Initialize(mapload)
	. = ..()
	SSamas.mail_sorter_packs += src

/obj/item/flatpack/mailsorter/Destroy()
	SSamas.mail_sorter_packs -= src
	return ..()

/// The mail sorter on the station that letters go into, or null
/proc/amas_mail_sorter(z_level)
	for(var/obj/machinery/mailsorter/sorter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/mailsorter))
		if(sorter.z == z_level && !(sorter.machine_stat & (BROKEN|NOPOWER)) && length(sorter.mail_list) < AMAS_MAIL_SORTER_CAPACITY)
			return sorter
	return null

/// Sets the mail sorter down from its flat pack when the station has none
/datum/amas_task/deploy_mail_sorter
	name = "Setting up the mail sorter"
	work_time = 2 SECONDS

/datum/amas_task/deploy_mail_sorter/get_candidates()
	if(isnull(amas_multitool(brain.body)))
		return list()
	for(var/obj/machinery/mailsorter/sorter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/mailsorter))
		if(is_station_level(sorter.z))
			return list()
	return SSamas.mail_sorter_packs.Copy()

/datum/amas_task/deploy_mail_sorter/needs_job(obj/item/flatpack/mailsorter/candidate)
	if(!istype(candidate) || !isturf(candidate.loc) || isnull(candidate.board))
		return FALSE
	var/turf/spot = candidate.loc
	return isopenturf(spot) && !spot.is_blocked_turf(source_atom = candidate)

/datum/amas_task/deploy_mail_sorter/describe()
	return "setting up the mail sorter in [get_area_name(target, TRUE)]"

/datum/amas_task/deploy_mail_sorter/do_job(mob/living/worker)
	var/obj/item/multitool/tool = amas_multitool(worker)
	if(isnull(tool))
		return
	INVOKE_ASYNC(target, TYPE_PROC_REF(/atom, multitool_act), worker, tool)
	brain.log_activity("Set up the mail sorter in [get_area_name(target, TRUE)].")

/// Opens a mail crate and loads its letters into the mail sorter
/datum/amas_task/sort_mail
	name = "Loading the mail sorter"
	work_time = 2 SECONDS
	var/stage = MAIL_STAGE_FETCH
	/// Letters we carry to the sorter
	var/list/obj/item/mail/carried = list()

/datum/amas_task/sort_mail/Destroy()
	carried = null
	return ..()

/datum/amas_task/sort_mail/get_candidates()
	if(isnull(amas_mail_sorter(brain.body.z)))
		return list()
	return SSamas.mail_crates.Copy()

/datum/amas_task/sort_mail/needs_job(atom/movable/candidate)
	if(!isturf(candidate.loc) || istype(get_area(candidate), /area/shuttle))
		return FALSE
	var/obj/structure/closet/crate/mail/crate = candidate
	if(!istype(crate) || crate.pulledby)
		return FALSE
	if(!crate.opened)
		return !!(locate(/obj/item/mail) in crate)
	return !!(locate(/obj/item/mail) in crate.loc)

/datum/amas_task/sort_mail/pick_target()
	. = ..()
	if(.)
		stage = MAIL_STAGE_FETCH

/datum/amas_task/sort_mail/still_needed()
	if(stage == MAIL_STAGE_LOAD)
		return length(carried) && !QDELETED(target)
	return ..()

/datum/amas_task/sort_mail/action_key()
	return "[stage]|[REF(target)]"

/datum/amas_task/sort_mail/describe()
	return stage == MAIL_STAGE_LOAD ? "loading the mail sorter" : "collecting the mail in [get_area_name(target, TRUE)]"

/datum/amas_task/sort_mail/do_job(mob/living/worker)
	if(stage == MAIL_STAGE_LOAD)
		load(worker)
		return
	var/obj/structure/closet/crate/mail/crate = target
	if(!crate.opened && !crate.open(worker))
		brain.skip_until[REF(crate)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	for(var/obj/item/mail/letter in crate.loc)
		if(length(carried) >= AMAS_MAIL_SORTER_CAPACITY)
			break
		letter.forceMove(worker)
		carried += letter
	var/obj/machinery/mailsorter/sorter = amas_mail_sorter(worker.z)
	if(!length(carried) || isnull(sorter))
		drop_carried(worker)
		target = null
		return
	worker.visible_message(span_notice("[worker] scoops the letters out of [crate]."))
	target = sorter
	stage = MAIL_STAGE_LOAD

/// Puts every carried letter into the sorter
/datum/amas_task/sort_mail/proc/load(mob/living/worker)
	var/obj/machinery/mailsorter/sorter = target
	var/loaded = 0
	for(var/obj/item/mail/letter as anything in carried)
		if(QDELETED(letter) || letter.loc != worker)
			continue
		if(length(sorter.mail_list) >= AMAS_MAIL_SORTER_CAPACITY)
			break
		letter.forceMove(sorter)
		sorter.mail_list += letter
		loaded++
	carried.Cut()
	drop_carried(worker)
	if(loaded)
		playsound(sorter, 'sound/machines/mail_sort.ogg', 20, TRUE)
		worker.visible_message(span_notice("[worker] loads [loaded] letter\s into [sorter]."))
		brain.log_activity("Loaded [loaded] letter\s into the mail sorter.")
	target = null

/// Whatever letters are still on us go on the floor, so no mail is lost inside a unit
/datum/amas_task/sort_mail/proc/drop_carried(mob/living/worker)
	for(var/obj/item/mail/letter in worker)
		letter.forceMove(worker.drop_location())
	carried?.Cut()

/datum/amas_task/sort_mail/on_end(mob/living/worker)
	if(worker)
		drop_carried(worker)

#undef MAIL_STAGE_FETCH
#undef MAIL_STAGE_LOAD
#undef AMAS_MAIL_SORTER_CAPACITY
