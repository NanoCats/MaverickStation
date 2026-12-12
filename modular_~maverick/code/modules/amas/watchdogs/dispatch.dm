/**
 * Watches whether anyone directs the AMAS officers and medics on duty. With AMAS responders aboard and no player
 * warden, AMAS sends a warden automaton to sit at the crew monitor and dispatch them.
 */
/datum/amas_watchdog/dispatch
	name = "Dispatch"
	dispatch_job = /datum/job/warden
	dispatch_automaton_brain = /datum/amas_brain/security/warden
	grace_period = 2 MINUTES
	warmup = 10 MINUTES

/datum/amas_watchdog/dispatch/measure()
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat != DEAD && !(player in SSamas.automatons) && istype(player.mind?.assigned_role, /datum/job/warden))
			status_text = "A warden is on duty"
			return 1
	var/responders = 0
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.leaving || brain.body.stat == DEAD || istype(brain, /datum/amas_brain/security/warden))
			continue
		if(istype(brain, /datum/amas_brain/medical) || istype(brain, /datum/amas_brain/paramedic) || istype(brain, /datum/amas_brain/security))
			responders++
	if(!responders)
		status_text = "No AMAS officers or medics to direct"
		return 1
	status_text = "[responders] AMAS [responders == 1 ? "responder" : "responders"] and nobody at the warden's desk"
	return 0
