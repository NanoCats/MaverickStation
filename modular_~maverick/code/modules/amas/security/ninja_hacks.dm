/**
 * Security and the space ninja's hacking.
 *
 * Before this, AMAS only booked a ninja for hurting someone or for walking past in its suit. Doorjacking, draining APCs and
 * hacking consoles went unnoticed, so a ninja could work through its whole list in front of the crew (Aeri, Dec 31).
 * - An AMAS body that sees a ninja hack something books it, like any other crime it witnesses.
 * - A hack that raises the station's network alert, like the security records or the research servers, sends free officers
 *   to that room to look, the way an anomaly alert does. Nobody needs to see it happen.
 */
/obj/item/mod/module/hacker/hack(mob/living/carbon/human/source, atom/target, proximity, modifiers)
	. = ..()
	// Carbon touches are shoves and hits, which security already books as assault
	if(!(. & COMPONENT_CANCEL_ATTACK_CHAIN) || iscarbon(target))
		return
	INVOKE_ASYNC(SSamas, TYPE_PROC_REF(/datum/controller/subsystem/amas, ninja_hack_seen), source, target)

/obj/machinery/AI_notify_hack()
	. = ..()
	SSamas.hack_alert(src)

/datum/controller/subsystem/amas
	/// world.time each hacker may next be booked for hacking, by weakref, so thirty doors make one charge and not thirty
	var/list/hack_charge_cooldowns = list()
	/// Machines that raised a network alert, by weakref, with the world.time of the alert
	var/list/hack_alerts = list()

/// Someone hacked something with a ninja suit. Any AMAS body that saw it books them.
/datum/controller/subsystem/amas/proc/ninja_hack_seen(mob/living/hacker, atom/target)
	if(QDELETED(hacker))
		return FALSE
	var/datum/weakref/hacker_ref = WEAKREF(hacker)
	if(world.time < hack_charge_cooldowns[hacker_ref])
		return FALSE
	if(!crime_seen(hacker, "Hacking station equipment", AMAS_HACK_STARS, target))
		return FALSE
	hack_charge_cooldowns[hacker_ref] = world.time + AMAS_HACK_CHARGE_COOLDOWN
	return TRUE

/// A machine on the station raised a network alert: free officers will go and look
/datum/controller/subsystem/amas/proc/hack_alert(obj/machinery/machine)
	if(!is_station_level(machine.z))
		return
	hack_alerts[WEAKREF(machine)] = world.time
	log_game("AMAS: network alert from [machine] at [AREACOORD(machine)]. Free officers will go and look.")

/// Machines still under a network alert, dropping the old ones
/datum/controller/subsystem/amas/proc/open_hack_alerts()
	var/list/open = list()
	for(var/datum/weakref/machine_ref as anything in hack_alerts.Copy())
		var/obj/machinery/machine = machine_ref.resolve()
		if(QDELETED(machine) || world.time - hack_alerts[machine_ref] > AMAS_HACK_ALERT_TIME)
			hack_alerts -= machine_ref
			continue
		open += machine
	return open

/// How many AMAS officers are on their way to this machine, or there already
/datum/controller/subsystem/amas/proc/hack_alert_responders(obj/machinery/machine)
	. = 0
	for(var/datum/amas_brain/security/officer in all_brains())
		var/datum/amas_task/investigate_anomaly/hack/answer = officer.current_task
		if(istype(answer) && answer.target == machine)
			.++

/datum/amas_brain/security
	/// world.time we next look for a network alert to answer
	var/next_hack_alert_check = 0

/datum/amas_brain/security/check_urgent()
	. = ..()
	if(world.time < next_hack_alert_check || !free_for_anomaly())
		return
	next_hack_alert_check = world.time + 5 SECONDS
	for(var/obj/machinery/machine as anything in SSamas.open_hack_alerts())
		if(machine.z != body.z || !is_reachable(machine) || SSamas.hack_alert_responders(machine) >= AMAS_HACK_RESPONDERS)
			continue
		var/datum/amas_task/investigate_anomaly/hack/answer = new(src)
		answer.target = machine
		give_task(answer)
		SSamas.dispatch_radio(body, amas_line("hack_alert", list("%place%" = get_area_name(machine, TRUE))), RADIO_CHANNEL_SECURITY)
		log_activity("Answering the network alert from [machine] in [get_area_name(machine, TRUE)].")
		return

/// Going to a machine that raised a network alert and looking around. Whatever the officer sees there, it deals with as usual.
/datum/amas_task/investigate_anomaly/hack
	name = "Answering a network alert"

/datum/amas_task/investigate_anomaly/hack/do_job(mob/living/worker)
	if(isnull(arrived_at))
		arrived_at = world.time
		brain.log_activity("At the network alert in [get_area_name(target, TRUE)]. Looking around.")

/datum/amas_task/investigate_anomaly/hack/describe()
	return "answering the network alert in [get_area_name(target, TRUE)]"

/datum/amas_task/investigate_anomaly/hack/brief()
	return "Answering a network alert"
