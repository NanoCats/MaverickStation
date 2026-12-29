/**
 * Flat-packed machines for engineering. Several maps leave a flatpacker in a flatpack, often in a science lab, and
 * nobody ever sets it up. An engineer fetches one, carries it to a tidy spot in engineering and deploys it with a
 * multitool, as a person would. Snapshot 81: engineering never got its flatpacker.
 */

#define FLATPACK_STAGE_FETCH "fetch"
#define FLATPACK_STAGE_PLACE "place"

/datum/controller/subsystem/amas
	/// Every flatpack in the round, so nobody has to search every item for one
	var/list/obj/item/flatpack/flatpacks = list()

/obj/item/flatpack/Initialize(mapload, obj/item/circuitboard/machine/new_board)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL)
		SSamas.flatpacks += src

/obj/item/flatpack/Destroy()
	SSamas.flatpacks -= src
	return ..()

/// The machines engineering sets up from a flatpack when it has none of its own
/proc/amas_engineering_flatpack_machines()
	var/static/list/machines = list(/obj/machinery/flatpacker, /obj/machinery/autolathe)
	return machines

/// Whether engineering on this level already has one of this machine
/proc/amas_engineering_has_machine(machine_type, z_level)
	for(var/obj/machinery/existing as anything in SSmachines.get_machines_by_type_and_subtypes(machine_type))
		if(existing.z == z_level && amas_in_engineering(existing))
			return TRUE
	return FALSE

/// The machine a flatpack deploys into
/proc/amas_flatpack_machine(obj/item/flatpack/pack)
	return pack.board ? initial(pack.board.build_path) : null

/// Deploys a flatpack where it lies, the way a multitool does, for a unit that has spent the time on it already
/proc/amas_deploy_flatpack(obj/item/flatpack/pack, mob/living/worker)
	var/turf/location = pack.loc
	if(isnull(pack.board) || !isopenturf(location) || location.is_blocked_turf(source_atom = pack))
		return null
	new /obj/effect/temp_visual/mook_dust(location)
	var/obj/item/circuitboard/machine/leaving_circuit = pack.board
	pack.board = null
	var/obj/machinery/new_machine = new leaving_circuit.build_path(location, leaving_circuit)
	new_machine.on_construction(worker)
	location.visible_message(span_warning("[pack] deploys!"))
	playsound(location, 'sound/machines/terminal/terminal_eject.ogg', 70, TRUE)
	qdel(pack)
	return new_machine

/datum/amas_task/deploy_flatpack
	name = "Setting up a flat-packed machine"
	continuous = TRUE
	steps_count_as_progress = TRUE
	work_time = 2 SECONDS
	tool_type = /obj/item/multitool
	var/stage = FLATPACK_STAGE_FETCH
	/// The flatpack we carry
	var/obj/item/flatpack/pack

/datum/amas_task/deploy_flatpack/Destroy()
	pack = null
	return ..()

/datum/amas_task/deploy_flatpack/get_candidates()
	. = list()
	for(var/obj/item/flatpack/candidate as anything in SSamas.flatpacks)
		if(isturf(candidate.loc) && is_station_level(candidate.z))
			. += candidate

/datum/amas_task/deploy_flatpack/needs_job(obj/item/flatpack/candidate)
	if(!isturf(candidate.loc) || candidate.anchored || candidate.pulledby || candidate.z != brain.body.z)
		return FALSE
	var/machine = amas_flatpack_machine(candidate)
	if(!(machine in amas_engineering_flatpack_machines()))
		return FALSE
	if(amas_engineering_has_machine(machine, candidate.z))
		return FALSE
	// Another flatpack of the same machine already on its way into engineering counts as engineering having one
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		var/datum/amas_task/deploy_flatpack/other_task = other.current_task
		if(other != brain && istype(other_task) && other_task.pack && amas_flatpack_machine(other_task.pack) == machine)
			return FALSE
	return TRUE

/datum/amas_task/deploy_flatpack/pick_target()
	. = ..()
	if(.)
		stage = FLATPACK_STAGE_FETCH

/datum/amas_task/deploy_flatpack/still_needed()
	if(stage == FLATPACK_STAGE_PLACE)
		var/turf/spot = target
		return !QDELETED(pack) && pack.loc == brain.body && isturf(spot) && !spot.is_blocked_turf(TRUE)
	return ..()

/datum/amas_task/deploy_flatpack/claim_key()
	return pack || target

/datum/amas_task/deploy_flatpack/action_key()
	return "[stage]|[REF(target)]"

/datum/amas_task/deploy_flatpack/describe()
	if(stage == FLATPACK_STAGE_PLACE)
		return "setting up [pack || "a flat-packed machine"] in [get_area_name(target, TRUE)]"
	return "fetching [target || "a flatpack"] for engineering"

/datum/amas_task/deploy_flatpack/do_job(mob/living/worker)
	if(stage == FLATPACK_STAGE_PLACE)
		place(worker)
		return
	var/obj/item/flatpack/candidate = target
	var/turf/spot = amas_tidy_machine_spot(get_turf(worker), brain, 25, shared_only = TRUE)
	if(isnull(spot))
		// Engineering may be a long walk from where the flatpack lies: look around its middle instead
		var/area/engineering_main = GLOB.areas_by_type[/area/station/engineering/main] || GLOB.areas_by_type[/area/station/engineering/lobby]
		var/turf/middle = engineering_main ? amas_area_middle(engineering_main.type, worker.z) : null
		spot = middle ? amas_tidy_machine_spot(middle, brain, 12, shared_only = TRUE) : null
	if(isnull(spot))
		brain.log_activity("No clear wall space in main Engineering, the lobby or shared storage for [candidate].")
		brain.skip_until[REF(candidate)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	if(!brain.take_supply(candidate))
		brain.skip_until[REF(candidate)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	pack = candidate
	target = spot
	stage = FLATPACK_STAGE_PLACE
	work_time = 4 SECONDS

/datum/amas_task/deploy_flatpack/proc/place(mob/living/worker)
	var/turf/spot = target
	if(get_turf(worker) == spot)
		// Deploying on our own tile would bury us in the machine. Step off first.
		target = null
		return
	if(iscyborg(worker))
		pack.forceMove(spot)
	else if(!worker.transferItemToLoc(pack, spot))
		target = null
		return
	var/obj/machinery/machine = amas_deploy_flatpack(pack, worker)
	if(machine)
		worker.visible_message(span_notice("[worker] sets [machine] up against the wall."))
		brain.log_activity("Set up [machine] in [get_area_name(spot, TRUE)].")
		log_game("AMAS: [worker.real_name] deployed [machine] at [AREACOORD(spot)].")
	pack = null
	target = null

/datum/amas_task/deploy_flatpack/on_end(mob/living/worker)
	if(worker && pack && pack.loc == worker)
		if(iscyborg(worker))
			pack.forceMove(get_turf(worker))
		else
			worker.dropItemToGround(pack)
	pack = null

#undef FLATPACK_STAGE_FETCH
#undef FLATPACK_STAGE_PLACE
