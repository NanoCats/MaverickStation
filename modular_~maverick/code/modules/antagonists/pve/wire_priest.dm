/**
 * The NPC Wirepriest: when no ghost takes the Wirepriest role in a Fleshmind outbreak, the game runs one.
 *
 * The Wirepriest, its outfit, its antagonist datum and the Fleshmind it serves are Bubber's code
 * (modular_zubbers/code/game/gamemodes/fleshmind/). This is Maverick's stand-in for the player, built on the PVE brain.
 *
 * It does what a Wirepriest player does with the same powers and cooldowns: it stays near its processor core, plants
 * wireweed at the edge of the growth every 10 seconds, builds a structure on the wireweed every 2 minutes (turrets
 * first once the core is strong enough), and screeches for the Fleshmind's creatures when someone comes for it.
 * It fights anyone who attacks it or comes up on its core, and leaves everyone else to the creatures.
 */
/datum/amas_brain/pve/wire_priest
	name = "Wirepriest"
	pve_faction = FACTION_FLESHMIND
	task_types = list(
		/datum/amas_task/wirepriest_return,
		/datum/amas_task/wirepriest_build,
		/datum/amas_task/wirepriest_plant,
		/datum/amas_task/patrol,
	)
	/// When we can build our next structure
	var/next_build_at = 0
	/// When we can plant our next wireweed
	var/next_plant_at = 0
	/// When we can call the creatures to us again
	var/next_call_at = 0

/// The Fleshmind we serve, through the hive link in our body
/datum/amas_brain/pve/wire_priest/proc/get_controller()
	var/datum/component/human_corruption/link = body.GetComponent(/datum/component/human_corruption)
	var/datum/fleshmind_controller/controller = link?.our_controller
	return QDELETED(controller) ? null : controller

/// Our closest processor core, or null
/datum/amas_brain/pve/wire_priest/proc/closest_core()
	var/datum/fleshmind_controller/controller = get_controller()
	var/obj/structure/fleshmind/structure/core/closest
	for(var/obj/structure/fleshmind/structure/core/core as anything in controller?.cores)
		if(QDELETED(core) || core.z != body.z)
			continue
		if(isnull(closest) || get_dist(body, core) < get_dist(body, closest))
			closest = core
	return closest

/// Everything of the Fleshmind is on our side
/datum/amas_brain/pve/wire_priest/is_ally(mob/living/other)
	return other.has_faction(FACTION_FLESHMIND) || ..()

/// Whoever attacks us is a foe. So is anyone of the crew who comes up on our core.
/datum/amas_brain/pve/wire_priest/is_foe(mob/living/person)
	. = ..()
	if(. || QDELETED(person) || person == body || person.stat == DEAD || is_ally(person))
		return
	if(!ishuman(person) && !iscyborg(person))
		return FALSE
	var/obj/structure/fleshmind/structure/core/core = closest_core()
	return core && get_dist(person, core) <= AMAS_PVE_WIREPRIEST_GUARD_RANGE

/// We walk the growth around our core
/datum/amas_brain/pve/wire_priest/get_patrol_area_types()
	var/obj/structure/fleshmind/structure/core/core = closest_core()
	var/area/core_area = get_area(core)
	if(core_area)
		return list(core_area.type)
	return ..()

/// A fight starts: screech for the creatures, the way the Call Flesh Reinforcements power does
/datum/amas_brain/pve/wire_priest/on_engage(mob/living/foe)
	. = ..()
	if(world.time < next_call_at)
		return
	next_call_at = world.time + AMAS_PVE_WIREPRIEST_CALL_COOLDOWN
	for(var/mob/living/basic/fleshmind/creature in view(DEFAULT_VIEW_RANGE, body))
		if(creature.stat == DEAD || !creature.has_faction(FACTION_FLESHMIND))
			continue
		creature.ai_controller?.set_blackboard_key(BB_BASIC_MOB_REINFORCEMENT_TARGET, body.loc)
	body.visible_message(span_warning("[body] lets out a horrible screech!"))
	playsound(body, 'modular_skyrat/modules/horrorform/sound/horror_scream.ogg', 100, TRUE)
	log_activity("Called the Fleshmind's creatures to fight [foe].")

/**
 * Going back to the core when we wander too far from it.
 */
/datum/amas_task/wirepriest_return
	name = "Returning to the core"

/datum/amas_task/wirepriest_return/pick_target()
	var/datum/amas_brain/pve/wire_priest/priest = brain
	var/obj/structure/fleshmind/structure/core/core = priest.closest_core()
	if(isnull(core) || get_dist(priest.body, core) <= AMAS_PVE_WIREPRIEST_LEASH)
		return FALSE
	target = core
	return TRUE

/datum/amas_task/wirepriest_return/still_needed()
	return !QDELETED(target) && get_dist(brain.body, target) > 3

/datum/amas_task/wirepriest_return/do_job(mob/living/worker)
	return

/**
 * Building a structure on the wireweed. Same rules as the Create Tech Structure power: the tile must have wireweed, the
 * core must be strong enough, and it takes 2 minutes before the next one.
 */
/datum/amas_task/wirepriest_build
	name = "Building for the Fleshmind"
	work_time = 2 SECONDS

/datum/amas_task/wirepriest_build/get_candidates()
	var/datum/amas_brain/pve/wire_priest/priest = brain
	var/datum/fleshmind_controller/controller = priest.get_controller()
	if(world.time < priest.next_build_at || isnull(controller))
		return list()
	. = list()
	for(var/obj/structure/fleshmind/wireweed/weed in view(AMAS_WITNESS_RANGE, priest.body))
		if(weed.our_controller == controller)
			. += weed

/datum/amas_task/wirepriest_build/needs_job(obj/structure/fleshmind/wireweed/weed)
	if(QDELETED(weed) || !isturf(weed.loc))
		return FALSE
	var/turf/spot = get_turf(weed)
	if(spot.is_blocked_turf(exclude_mobs = TRUE))
		return FALSE
	// Spread the structures out, so one grenade does not take them all
	return !(locate(/obj/structure/fleshmind/structure) in range(2, spot))

/datum/amas_task/wirepriest_build/do_job(mob/living/worker)
	var/datum/amas_brain/pve/wire_priest/priest = brain
	var/datum/fleshmind_controller/controller = priest.get_controller()
	if(isnull(controller) || QDELETED(target) || world.time < priest.next_build_at)
		return
	var/obj/structure/fleshmind/structure/structure_type = wirepriest_pick_structure(controller, get_turf(target))
	if(isnull(structure_type))
		return
	controller.spawn_structure(get_turf(target), structure_type)
	priest.next_build_at = world.time + AMAS_PVE_WIREPRIEST_BUILD_COOLDOWN
	priest.log_activity("Built a [initial(structure_type.name)] in [get_area_name(target, TRUE)].")

/// What to build: a turret where none covers the spot, else anything the core is strong enough for
/proc/wirepriest_pick_structure(datum/fleshmind_controller/controller, turf/spot)
	var/static/list/structure_types = list(
		/obj/structure/fleshmind/structure/turret,
		/obj/structure/fleshmind/structure/screamer,
		/obj/structure/fleshmind/structure/whisperer,
		/obj/structure/fleshmind/structure/modulator,
		/obj/structure/fleshmind/structure/babbler,
	)
	var/list/allowed = list()
	for(var/obj/structure/fleshmind/structure/structure_type as anything in structure_types)
		if(initial(structure_type.required_controller_level) <= controller.level)
			allowed += structure_type
	if(!length(allowed))
		return null
	if((/obj/structure/fleshmind/structure/turret in allowed) && !(locate(/obj/structure/fleshmind/structure/turret) in range(5, spot)))
		return /obj/structure/fleshmind/structure/turret
	return pick(allowed)

/datum/amas_task/wirepriest_build/describe()
	return "building for the Fleshmind in [target ? get_area_name(target, TRUE) : "nowhere"]"

/**
 * Planting wireweed on a bare tile at the edge of the growth. Same rules as the Create Wireweed power: one patch, then
 * 10 seconds before the next.
 */
/datum/amas_task/wirepriest_plant
	name = "Planting wireweed"
	work_time = 1 SECONDS

/datum/amas_task/wirepriest_plant/get_candidates()
	var/datum/amas_brain/pve/wire_priest/priest = brain
	var/datum/fleshmind_controller/controller = priest.get_controller()
	if(world.time < priest.next_plant_at || isnull(controller))
		return list()
	. = list()
	for(var/obj/structure/fleshmind/wireweed/weed in view(AMAS_WITNESS_RANGE, priest.body))
		if(weed.our_controller != controller)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/open/spot = get_step(weed, direction)
			if(istype(spot) && !(spot in .))
				. += spot

/datum/amas_task/wirepriest_plant/needs_job(turf/open/spot)
	if(!istype(spot) || (locate(/obj/structure/fleshmind/wireweed) in spot))
		return FALSE
	return wireweed_is_valid_turf(spot)

/datum/amas_task/wirepriest_plant/do_job(mob/living/worker)
	var/datum/amas_brain/pve/wire_priest/priest = brain
	var/datum/fleshmind_controller/controller = priest.get_controller()
	if(isnull(controller) || !needs_job(target) || world.time < priest.next_plant_at)
		return
	var/obj/structure/fleshmind/wireweed/origin = locate() in orange(1, target)
	controller.spawn_wireweed(target, /obj/structure/fleshmind/wireweed, get_turf(origin))
	priest.next_plant_at = world.time + AMAS_PVE_WIREPRIEST_PLANT_COOLDOWN

/datum/amas_task/wirepriest_plant/describe()
	return "planting wireweed in [target ? get_area_name(target, TRUE) : "nowhere"]"

/// Builds an NPC Wirepriest body linked to the closest Fleshmind core. The Fleshmind event wakes one when no ghost takes the role.
/mob/living/carbon/human/pve_wirepriest

/mob/living/carbon/human/pve_wirepriest/Initialize(mapload)
	. = ..()
	INVOKE_ASYNC(src, PROC_REF(join_the_fleshmind))

/// Becomes a Wirepriest of the closest core and takes over the body. Taking over can wait on timers, which Initialize must not.
/mob/living/carbon/human/pve_wirepriest/proc/join_the_fleshmind()
	var/obj/structure/fleshmind/structure/core/core
	for(var/obj/structure/fleshmind/structure/core/candidate as anything in GLOB.fleshmind_cores)
		if(QDELETED(candidate) || candidate.z != z || QDELETED(candidate.our_controller))
			continue
		if(isnull(core) || get_dist(src, candidate) < get_dist(src, core))
			core = candidate
	// Spawned by hand with no core on this level: it stays a plain body
	if(isnull(core))
		return
	mind_initialize()
	var/datum/antagonist/wire_priest/priest_datum = new()
	priest_datum.brain_jack = core.our_controller
	mind.add_antag_datum(priest_datum)
	if(!GetComponent(/datum/component/human_corruption))
		priest_datum.on_gain_physical_state()
	new /datum/amas_brain/pve/wire_priest(src, get_turf(src))
	message_admins("An NPC Wirepriest joined the Fleshmind at [ADMIN_VERBOSEJMP(src)].")
	log_game("An NPC Wirepriest spawned at [AREACOORD(src)].")

/// No ghost took the Wirepriest role: the core spawns on its own, and an NPC Wirepriest wakes next to it
/datum/round_event/fleshmind/fallback_spawn()
	. = ..()
	var/obj/structure/fleshmind/structure/core/core = length(GLOB.fleshmind_cores) ? GLOB.fleshmind_cores[length(GLOB.fleshmind_cores)] : null
	if(isnull(core))
		return
	var/turf/spawn_spot = wirepriest_spawn_spot(core)
	if(spawn_spot)
		new /mob/living/carbon/human/pve_wirepriest(spawn_spot)

/// An open tile next to a core for a Wirepriest to stand on, or null
/proc/wirepriest_spawn_spot(obj/structure/fleshmind/structure/core/core)
	for(var/turf/open/spot in orange(1, core))
		if(!spot.is_blocked_turf(exclude_mobs = TRUE) && !isgroundlessturf(spot))
			return spot
	return null

/datum/round_event/ghost_role/wire_priest
	wild_type = /mob/living/carbon/human/pve_wirepriest

/**
 * The Spawn Wire Priest event asks ghosts first, as before. With no taker, the game runs an NPC Wirepriest next to the
 * newest core and says so to admins, the same way the other ghost role events fall back.
 */
/datum/round_event/ghost_role/wire_priest/spawn_role()
	// A Wirepriest serves a core. With none on the station, do not ask ghosts for a role that cannot spawn.
	if(!length(GLOB.fleshmind_cores))
		return MAP_ERROR
	. = ..()
	if(. != NOT_ENOUGH_PLAYERS)
		return .
	var/obj/structure/fleshmind/structure/core/core = GLOB.fleshmind_cores[length(GLOB.fleshmind_cores)]
	return spawn_wild_instead(wirepriest_spawn_spot(core))

/**
 * The NPC Wirepriest on its own, as the Spawn Wire Priest event runs it when no ghost takes the role. It wakes next to
 * the newest core. With no core on the station, a Fleshmind outbreak starts first and the Wirepriest that wakes with it
 * is the boss.
 */
/datum/boss_rush_entry/wire_priest
	name = "Wirepriest"
	mob_type = /mob/living/carbon/human/pve_wirepriest
	selectable = TRUE
	picks_own_spot = TRUE

/// Next to the newest core. With no core, any station spot will do: the outbreak picks its own.
/datum/boss_rush_entry/wire_priest/usual_spawn_turf()
	if(length(GLOB.fleshmind_cores))
		return wirepriest_spawn_spot(GLOB.fleshmind_cores[length(GLOB.fleshmind_cores)])
	return get_safe_random_station_turf()

/datum/boss_rush_entry/wire_priest/usual_way_text(turf/spot)
	return "a Fleshmind core in [get_area_name(spot, TRUE)]"

/datum/boss_rush_entry/wire_priest/deploy(turf/spot, usual_way)
	if(length(GLOB.fleshmind_cores))
		return new mob_type(spot)
	// No core yet: the outbreak's own fallback wakes a Wirepriest beside the core it places
	var/datum/round_event/fleshmind/outbreak = new(FALSE)
	SSevents.running -= outbreak
	outbreak.fallback_spawn()
	qdel(outbreak)
	if(!length(GLOB.fleshmind_cores))
		return null
	var/obj/structure/fleshmind/structure/core/core = GLOB.fleshmind_cores[length(GLOB.fleshmind_cores)]
	return locate(/mob/living/carbon/human/pve_wirepriest) in orange(1, core)
