/// Units of spilled liquid that each unit of drying agent soaks up from a deep spill. A 5u spray takes out 50u.
#define MAVERICK_DRYING_AGENT_LIQUID_PER_UNIT 10

/**
 * Drying agent dries up liquid spills, not just the wet floor overlay.
 *
 * A puddle of anything (blood, juice, milk, oil) is gone in one spray, the same way cellulose clears puddles.
 * Deeper spills lose a set amount per unit of agent, so a flooded room takes a few sprays.
 * Ocean and other immutable liquids are left alone.
 */
/datum/reagent/drying_agent/expose_turf(turf/open/exposed_turf, reac_volume)
	. = ..()
	if(!istype(exposed_turf))
		return
	var/obj/effect/abstract/liquid_turf/spill = exposed_turf.liquids
	if(QDELETED(spill) || spill.immutable)
		return
	if(spill.liquid_state == LIQUID_STATE_PUDDLE)
		exposed_turf.wash(CLEAN_TYPE_LIQUIDS)
		return
	spill.liquid_simple_delete_flat(reac_volume * MAVERICK_DRYING_AGENT_LIQUID_PER_UNIT)

#undef MAVERICK_DRYING_AGENT_LIQUID_PER_UNIT
