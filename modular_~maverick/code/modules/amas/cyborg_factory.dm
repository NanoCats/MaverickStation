/// Every cyborg factory in the world
GLOBAL_LIST_EMPTY(cyborg_factories)
/// Cyborg spawn points outside the AI satellite, used only on a map whose satellite has none
GLOBAL_LIST_EMPTY(cyborg_factory_fallbacks)

/// A map with no cyborg spawn on its AI satellite still gets one factory, at its first other cyborg spawn
/proc/amas_place_fallback_factory()
	if(length(GLOB.cyborg_factories) || !length(GLOB.cyborg_factory_fallbacks))
		return
	new /obj/machinery/cyborg_factory(GLOB.cyborg_factory_fallbacks[1])

/**
 * The cyborg factory.
 *
 * Cyborgs always came out of thin air on the AI satellite. This pad is where they come from now.
 * One is placed in every room with a cyborg spawn point at mapload, so no map edits are needed.
 * Player cyborgs, roundstart and latejoin, are built here. AMAS builds its own units here too.
 *
 * Sprite: the Automatic Robotic Factory 5000 from the malf AI module, which already looks the part.
 */
/obj/machinery/cyborg_factory
	name = "AMAS factory"
	desc = "An Automated Management And Staffing assembly line. Frames, wiring and plating go in one end, finished cyborgs come out the other."
	icon = 'icons/obj/machines/recycling.dmi'
	icon_state = "separator-AO1"
	density = FALSE
	anchored = TRUE
	layer = ABOVE_ALL_MOB_LAYER
	plane = ABOVE_GAME_PLANE
	use_power = IDLE_POWER_USE
	idle_power_usage = BASE_MACHINE_IDLE_CONSUMPTION
	active_power_usage = BASE_MACHINE_ACTIVE_CONSUMPTION * 5
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF

/obj/machinery/cyborg_factory/Initialize(mapload)
	. = ..()
	GLOB.cyborg_factories += src

/obj/machinery/cyborg_factory/Destroy()
	GLOB.cyborg_factories -= src
	return ..()

/obj/machinery/cyborg_factory/update_icon_state()
	icon_state = is_operational ? "separator-AO1" : "separator-AO0"
	return ..()

/// Plays the assembly flourish over a cyborg that was just built here
/obj/machinery/cyborg_factory/proc/show_assembly(mob/living/silicon/robot/new_borg)
	update_use_power(ACTIVE_POWER_USE)
	playsound(src, 'sound/items/tools/rped.ogg', 50, TRUE)
	do_sparks(3, FALSE, src, spark_type = /datum/effect_system/basic/spark_spread/cosmetic)
	visible_message(span_notice("[src] whirs and rolls out a freshly assembled [new_borg]."))
	addtimer(CALLBACK(src, PROC_REF(finish_assembly)), 2 SECONDS)

/obj/machinery/cyborg_factory/proc/finish_assembly()
	update_use_power(IDLE_POWER_USE)

/**
 * Builds an AMAS unit of the given model on this pad and starts its brain.
 *
 * AMAS units are plain cyborgs with no AI link, under the AMAS laws. No player controls them.
 */
/obj/machinery/cyborg_factory/proc/build_amas_unit(model_type, datum/amas_brain/brain_type, datum/amas_watchdog/assignment, turf/spot)
	// A unit staffed at roundstart starts the shift at its post, the way crew do, rather than rolling off the line.
	// The factory is still its home to go back to.
	var/mob/living/silicon/robot/unit = new model_type(spot || loc, amas_lawset(), null, FALSE, FALSE)
	// The inherited chassis starts with an organic MMI. Only replace the factory placeholder, before staffing.
	var/obj/item/brain_processor/old_processor = unit.mmi
	if(istype(old_processor, /obj/item/brain_processor/organic) && !old_processor.brainmob?.mind && !old_processor.brainmob?.key)
		unit.mmi = new /obj/item/brain_processor/positronic(unit, FALSE)
		qdel(old_processor)
	amas_fit_factory_skin(unit)
	// Ion thrusters come built in, off until a route crosses space (Aeri, Dec 31: units on the AI satellite with the tube gone)
	unit.ionpulse = TRUE
	unit.fully_replace_character_name(unit.real_name, "AMAS [amas_unit_tag(unit.model)]-[rand(100, 999)]")
	unit.custom_name = unit.real_name
	new brain_type(unit, src, assignment)
	if(isnull(spot))
		show_assembly(unit)
	log_game("AMAS: [spot ? "started" : "built"] [unit.real_name] at [AREACOORD(unit)].")
	return unit

/// The short tag in an AMAS unit's name, like ENG or MINE. Models not listed take the first three letters of their name.
/proc/amas_unit_tag(obj/item/robot_model/model)
	var/static/list/tags = list(
		/obj/item/robot_model/miner = "MINE",
		/obj/item/robot_model/janitor = "JANI",
		/obj/item/robot_model/service = "SERV",
		/obj/item/robot_model/peacekeeper = "PEACE",
	)
	for(var/model_type in tags)
		if(istype(model, model_type))
			return tags[model_type]
	return uppertext(copytext(model.name, 1, 4))

/// The factory in this area, if one was placed there
/proc/amas_factory_in_area(area/check_area)
	for(var/obj/machinery/cyborg_factory/factory as anything in GLOB.cyborg_factories)
		if(get_area(factory) == check_area)
			return factory
	return null

/// Places a factory in every AI satellite room that has a cyborg spawn point. Maps often put two spawn points
/// side by side in one room, and one factory per room is plenty. Spawn points elsewhere, like a mech bay, get none.
/obj/effect/landmark/start/cyborg/Initialize(mapload)
	. = ..()
	if(!mapload || amas_factory_in_area(get_area(src)))
		return
	if(!istype(get_area(src), /area/station/ai))
		GLOB.cyborg_factory_fallbacks += get_turf(src)
		return
	new /obj/machinery/cyborg_factory(loc)

/// A player cyborg rolls out of the factory in the room it spawned in
/datum/job/cyborg/after_spawn(mob/living/spawned, client/player_client)
	. = ..()
	var/obj/machinery/cyborg_factory/factory = amas_factory_in_area(get_area(spawned))
	if(isnull(factory))
		return
	if(get_turf(spawned) != get_turf(factory))
		spawned.forceMove(get_turf(factory))
	factory.show_assembly(spawned)

// A cyborg's model change plays a few seconds of animation after the cyborg is made. A cyborg that is
// destroyed in that time (a unit scrapped as soon as it is built, or one blown up on the line) finished
// the animation with no model and no tablet, and the last steps ran on nothing. They now stop there.
/mob/living/silicon/robot/updatehealth()
	if(QDELETED(src) || isnull(model))
		return
	return ..()

/mob/living/silicon/robot/update_icons()
	if(QDELETED(src) || isnull(model))
		return
	return ..()

/mob/living/silicon/robot/logevent(string = "")
	if(QDELETED(src))
		return
	return ..()

// A cyborg being deleted drops its model before it drops its tools, so a security cyborg gibbed with its gun out
// asked a missing model which sprite to use. A cyborg with no model has no held item sprites.
/mob/living/silicon/robot/check_held_item_sprites(obj/item/O)
	if(isnull(model))
		return FALSE
	return ..()

// The factory's assembly sparks are for show. Real sparks light plasma, and Delta's AI satellite keeps plasma
// next to its factory, so every new cyborg set the room on fire.
/datum/effect_system/basic/spark_spread/cosmetic
	effect_type = /obj/effect/particle_effect/sparks/cosmetic

/// Sparks that look and sound like sparks but heat and light nothing
/obj/effect/particle_effect/sparks/cosmetic

/obj/effect/particle_effect/sparks/cosmetic/affect_location(turf/location, just_initialized = FALSE)
	return

/obj/effect/particle_effect/sparks/cosmetic/sparks_touched(datum/source, atom/singed)
	return

/// Forced models skip the player skin menu. Use only standard-size cosmetic variants.
/// A factory choice never changes what a player can select at Robotics.
/proc/amas_fit_factory_skin(mob/living/silicon/robot/unit)
	var/obj/item/robot_model/model = unit.model
	var/list/choices
	if(istype(model, /obj/item/robot_model/cargo))
		// The industrial treaded chassis, repainted cargo brown. Keep the Cargo model, equipment and access.
		model.cyborg_icon_override = 'modular_~maverick/icons/mob/silicon/amas_cargo_borg.dmi'
		model.cyborg_base_icon = "cargo-tread"
		model.special_light_key = "engineer"
		unit.update_icons()
		return
	else if(istype(model, /obj/item/robot_model/miner))
		choices = list("Lavaland", "Asteroid")
	else if(istype(model, /obj/item/robot_model/engineering))
		choices = list("Default", "Default - Treads")
	else if(istype(model, /obj/item/robot_model/janitor))
		choices = list("Default", "Zoomba")
	else if(istype(model, /obj/item/robot_model/service))
		// Leadership's picks for the service unit (snapshot 74)
		choices = list("Bootyborg", "Haydee", "Bundee")
	else if(istype(model, /obj/item/robot_model/sci))
		// Bubber's Haydee chassis with the research module
		choices = list("Haydee")
	else
		return
	while(length(choices))
		var/list/skin = model.borg_skins[pick_n_take(choices)]
		if(!skin)
			continue
		var/sheet = skin[SKIN_ICON] || initial(unit.icon)
		var/state = skin[SKIN_ICON_STATE]
		if(!state || !(state in icon_states(sheet)))
			continue
		model.cyborg_icon_override = sheet
		model.cyborg_base_icon = state
		model.special_light_key = skin[SKIN_LIGHT_KEY]
		unit.update_icons()
		return

/// Station-wide miner selection, including player-controlled cyborgs. Filter after Bubber adds its skins.
/obj/item/robot_model/miner/Initialize(mapload)
	. = ..()
	borg_skins -= list("Corrupt", "Corrupt Alt")

/// A cyborg deleted with its thrusters on left its running ion trail in the fast process loop, still holding the cyborg
/mob/living/silicon/robot/Destroy()
	QDEL_NULL(ion_trail)
	return ..()
