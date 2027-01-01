/**
 * Science defuses anomalies before they go off. Snapshot 191: "part of science's job is trying to defuse anomalies
 * before they go off and cause problems."
 *
 * The unit walks up to the anomaly, reads its frequency and code with an analyzer, and pulses it with a signaller the
 * way a scientist does. The core drops to the floor for research. Stabilized anomalies are experiments, so they are
 * left alone.
 */
/datum/controller/subsystem/amas
	/// Anomalies loose on the station, for science to defuse
	var/list/obj/effect/anomaly/anomalies = list()

/obj/effect/anomaly/Initialize(mapload, new_lifespan, drops_core = TRUE)
	. = ..()
	SSamas.anomalies += src

/obj/effect/anomaly/Destroy()
	SSamas.anomalies -= src
	return ..()

/datum/amas_task/defuse_anomaly
	name = "Defusing an anomaly"
	work_time = 3 SECONDS

/datum/amas_task/defuse_anomaly/get_candidates()
	return SSamas.anomalies

/datum/amas_task/defuse_anomaly/needs_job(obj/effect/anomaly/anomaly)
	return istype(anomaly) && !QDELETED(anomaly) && !isnull(anomaly.anomaly_core) && !anomaly.immortal && isturf(anomaly.loc)

/datum/amas_task/defuse_anomaly/describe()
	return "defusing [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/defuse_anomaly/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] scans [target] with an analyzer and tunes a signaller to its field."))

/datum/amas_task/defuse_anomaly/do_job(mob/living/worker)
	var/obj/effect/anomaly/anomaly = target
	if(!needs_job(anomaly))
		return
	var/obj/item/assembly/signaler/anomaly/core = anomaly.anomaly_core
	worker.visible_message(span_notice("[worker] sends a pulse on [format_frequency(core.frequency)], code [core.code]."))
	playsound(worker, 'sound/machines/beep/triple_beep.ogg', 40, TRUE)
	log_game("AMAS: [worker.real_name] defused [anomaly] at [AREACOORD(anomaly)].")
	brain.log_activity("Defused [anomaly] in [get_area_name(anomaly, TRUE)].")
	anomaly.anomalyNeutralize()
