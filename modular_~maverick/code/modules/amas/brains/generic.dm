/**
 * A brain for jobs AMAS has no work for yet. The body walks its department and the halls like crew between jobs.
 *
 * Admins can hire any job from the control panel. Jobs without real tasks get this, so the seat is at least filled.
 */
/datum/amas_brain/generic
	name = "Crew automaton"
	task_types = list(
		/datum/amas_task/patrol,
	)

/// Brains for the jobs AMAS can actually work. Every other job gets the generic brain.
/datum/amas_globals/var/list/job_brains = list(
	/datum/job/atmospheric_technician = /datum/amas_brain/atmospherics/automaton,
	/datum/job/janitor = /datum/amas_brain/janitor,
	/datum/job/cargo_technician = /datum/amas_brain/cargo,
	/datum/job/botanist = /datum/amas_brain/botany,
	/datum/job/captain = /datum/amas_brain/captain,
	/datum/job/clown = /datum/amas_brain/clown,
	/datum/job/doctor = /datum/amas_brain/medical,
	/datum/job/paramedic = /datum/amas_brain/paramedic,
	/datum/job/scientist = /datum/amas_brain/science/automaton,
	/datum/job/roboticist = /datum/amas_brain/robotics,
	/datum/job/security_medic = /datum/amas_brain/paramedic/brig_physician,
	/datum/job/security_officer = /datum/amas_brain/security,
	/datum/job/shaft_miner = /datum/amas_brain/mining,
	/datum/job/station_engineer = /datum/amas_brain/engineering/automaton,
	/datum/job/warden = /datum/amas_brain/security/warden,
)

/// The brain type an automaton for this job runs
/proc/amas_brain_for_job(datum/job/job)
	return GLOB.amas.job_brains[job?.type] || /datum/amas_brain/generic
