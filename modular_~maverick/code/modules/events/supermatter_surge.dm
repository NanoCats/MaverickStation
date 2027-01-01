/// Crystal damage added every event tick (2 seconds) during an apocalyptic surge: past the explosion point in about two minutes
#define APOCALYPTIC_SURGE_DAMAGE_PER_TICK 1.75
/// How much bigger the blast is than the crystal's usual one
#define APOCALYPTIC_SURGE_BLAST_SCALE 2

/**
 * Supermatter Surge: Apocalyptic. Admin only, for testing what happens after a delamination (Aeri, Jan 1).
 * A class 4 surge that the crystal does not come back from: its damage climbs past the explosion point whatever the
 * cooling, it keeps to the explosive delamination, and the blast is twice the usual size. The crystal gives the usual
 * warnings and countdown on the way.
 */
/datum/round_event_control/supermatter_surge/apocalyptic
	name = "Supermatter Surge: Apocalyptic"
	typepath = /datum/round_event/supermatter_surge/apocalyptic
	weight = 0
	max_occurrences = 0
	description = "The supermatter surges past saving and delaminates with a large explosion. For testing the aftermath."
	min_wizard_trigger_potency = NEVER_TRIGGERED_BY_WIZARDS
	max_wizard_trigger_potency = NEVER_TRIGGERED_BY_WIZARDS
	admin_setup = null

/datum/round_event/supermatter_surge/apocalyptic
	surge_class = 4
	fakeable = FALSE

/datum/round_event/supermatter_surge/apocalyptic/setup()
	. = ..()
	// Runs until the crystal is gone
	end_when = INFINITY

/datum/round_event/supermatter_surge/apocalyptic/announce(fake)
	priority_announce("The Crystal Integrity Monitoring System has detected a runaway surge in the supermatter crystal. Containment failure is expected. Evacuate the engine area.", "Class A Supermatter Surge Alert", 'sound/machines/engine_alert/engine_alert3.ogg')

/datum/round_event/supermatter_surge/apocalyptic/start()
	if(QDELETED(engine) || isnull(sm_gas))
		kill()
		return
	..()
	engine.explosion_power = initial(engine.explosion_power) * APOCALYPTIC_SURGE_BLAST_SCALE
	engine.set_delam(SM_DELAM_PRIO_IN_GAME + 1, /datum/sm_delam/explosive)
	log_game("Apocalyptic supermatter surge started on [engine] at [AREACOORD(engine)].")

/datum/round_event/supermatter_surge/apocalyptic/tick()
	if(QDELETED(engine))
		end_when = activeFor + 1
		return
	if(engine.damage <= engine.explosion_point)
		engine.damage = min(engine.damage + APOCALYPTIC_SURGE_DAMAGE_PER_TICK, engine.explosion_point + 1)

/datum/round_event/supermatter_surge/apocalyptic/end()
	// The crystal is gone by now; only the shared gas behaviour needs putting back
	if(sm_gas)
		sm_gas.powerloss_inhibition = initial(sm_gas.powerloss_inhibition)
		sm_gas.heat_power_generation = initial(sm_gas.heat_power_generation)
		sm_gas.heat_modifier = initial(sm_gas.heat_modifier)
	engine = null
	sm_gas = null

#undef APOCALYPTIC_SURGE_DAMAGE_PER_TICK
#undef APOCALYPTIC_SURGE_BLAST_SCALE
