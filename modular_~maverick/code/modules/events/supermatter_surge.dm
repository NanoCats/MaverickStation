/**
 * Supermatter Surge: Apocalyptic. Admin only, for testing what happens after a delamination (Aeri, Jan 1).
 *
 * The strongest surge, run on the crystal's own physics rather than forcing its integrity down. For its length every
 * gas in the chamber stops the crystal shedding energy, turns its heat into more energy and doubles its waste heat. An
 * ordinary setup runs hot, takes heat and power damage and delaminates. A very well cooled one can hold the damage
 * even until the surge passes (Aeri: "something you could theoretically beat if the SM was set up very well").
 * If it does delaminate, it is the explosive kind, and the blast is large because the gas makes the most of the heat.
 */
/datum/round_event_control/supermatter_surge/apocalyptic
	name = "Supermatter Surge: Apocalyptic"
	typepath = /datum/round_event/supermatter_surge/apocalyptic
	weight = 0
	max_occurrences = 0
	description = "The strongest surge. Only a very well cooled supermatter survives it; otherwise it delaminates with a large explosion."
	min_wizard_trigger_potency = NEVER_TRIGGERED_BY_WIZARDS
	max_wizard_trigger_potency = NEVER_TRIGGERED_BY_WIZARDS
	admin_setup = null

/datum/round_event/supermatter_surge/apocalyptic
	surge_class = 5
	fakeable = FALSE
	/// What each gas did before the surge, as gas path = list(heat power generation, powerloss inhibition, heat modifier)
	var/list/saved_behaviour = list()

/datum/round_event/supermatter_surge/apocalyptic/announce(fake)
	priority_announce("The Crystal Integrity Monitoring System has detected a runaway resonance in the supermatter crystal, energy output is climbing with no natural limit. Maximum cooling is required to prevent delamination.", "Class 5 Supermatter Surge Alert", 'sound/machines/engine_alert/engine_alert3.ogg')

/datum/round_event/supermatter_surge/apocalyptic/start()
	if(QDELETED(engine))
		kill()
		return
	engine.bullet_energy = surge_class + SUPERMATTER_DEFAULT_BULLET_ENERGY
	for(var/gas_path in engine.current_gas_behavior)
		var/datum/sm_gas/behaviour = engine.current_gas_behavior[gas_path]
		saved_behaviour[gas_path] = list(behaviour.heat_power_generation, behaviour.powerloss_inhibition, behaviour.heat_modifier)
		behaviour.heat_power_generation = max(behaviour.heat_power_generation, 1)
		behaviour.powerloss_inhibition = max(behaviour.powerloss_inhibition, 1)
		behaviour.heat_modifier = max(behaviour.heat_modifier, 1)
	engine.set_delam(SM_DELAM_PRIO_IN_GAME + 1, /datum/sm_delam/explosive)
	log_game("Class 5 supermatter surge started on [engine] at [AREACOORD(engine)].")

/datum/round_event/supermatter_surge/apocalyptic/end()
	restore_behaviour()
	if(!QDELETED(engine))
		engine.bullet_energy = initial(engine.bullet_energy)
		engine.set_delam(SM_DELAM_PRIO_NONE, SM_DELAM_STRATEGY_PURGE)
		priority_announce("The supermatter surge has dissipated, crystal output readings have normalized.", "Anomaly Cleared")
	engine = null
	sm_gas = null

/// Puts each of the crystal's gases back the way the surge found it, if the crystal is still there
/datum/round_event/supermatter_surge/apocalyptic/proc/restore_behaviour()
	if(!QDELETED(engine))
		for(var/gas_path in saved_behaviour)
			var/datum/sm_gas/behaviour = engine.current_gas_behavior[gas_path]
			if(isnull(behaviour))
				continue
			var/list/old = saved_behaviour[gas_path]
			behaviour.heat_power_generation = old[1]
			behaviour.powerloss_inhibition = old[2]
			behaviour.heat_modifier = old[3]
	saved_behaviour.Cut()
