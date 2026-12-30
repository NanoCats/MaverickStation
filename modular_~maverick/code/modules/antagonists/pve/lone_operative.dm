/**
 * The PVE lone operative: when nobody takes the lone operative role, the game runs one.
 *
 * It comes in through maintenance in a syndicate MODsuit, so AMAS security calls it in as a NUKIE on sight. It goes for
 * the nuclear disk, fights whoever has it, and takes it to the station's self-destruct terminal in the vault. There it arms
 * the terminal and guards it. AMAS security treats an armed terminal as the first thing to deal with: officers go
 * for the operative and then disarm the terminal with the station's own codes.
 *
 * It is meant to be rare. The lone operative event only gains weight while the disk is left still (see the captain
 * automaton), and Smart Reactive caps and scales that weight down further.
 */
/datum/amas_brain/pve/lone_operative
	name = "Lone operative"
	pve_faction = "syndicate"
	side_channel = RADIO_CHANNEL_SYNDICATE
	task_types = list(
		/datum/amas_task/lone_op_guard_nuke,
		/datum/amas_task/lone_op_arm_nuke,
		/datum/amas_task/lone_op_seize_disk,
		/datum/amas_task/patrol,
	)

/// It fights whoever has the disk, and security, on sight. Anyone else only once they get in its way.
/datum/amas_brain/pve/lone_operative/is_foe(mob/living/person)
	. = ..()
	if(. || QDELETED(person) || person.stat == DEAD || person == body || is_ally(person))
		return
	if(locate(/obj/item/disk/nuclear) in person.get_all_contents())
		return TRUE
	return amas_is_officer(person)

/// It walks the halls looking for the disk when it has nothing better to do
/datum/amas_brain/pve/lone_operative/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/hallway) || ispath(area_type, /area/station/command))
			patrol_area_types += area_type
	return patrol_area_types

/// The disk we carry, if any
/datum/amas_brain/pve/lone_operative/proc/carried_disk()
	return locate(/obj/item/disk/nuclear) in body.get_all_contents()

/// The station's self-destruct terminal, if there is one on our level. Only the station has one.
/proc/amas_station_self_destruct(z_level)
	for(var/obj/machinery/nuclearbomb/selfdestruct/terminal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/nuclearbomb/selfdestruct))
		if(isnull(z_level) || terminal.z == z_level)
			return terminal
	return null

/// Whether any station self-destruct terminal is counting down
/proc/amas_armed_self_destruct()
	for(var/obj/machinery/nuclearbomb/selfdestruct/terminal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/nuclearbomb/selfdestruct))
		if(terminal.timing)
			return terminal
	return null

/**
 * Goes after the nuclear disk: picks it up if it is lying about, and fights whoever has it.
 */
/datum/amas_task/lone_op_seize_disk
	name = "Going for the nuclear disk"
	continuous = TRUE

/datum/amas_task/lone_op_seize_disk/pick_target()
	var/datum/amas_brain/pve/lone_operative/operative = brain
	if(operative.carried_disk())
		return FALSE
	var/obj/item/disk/nuclear/disk = amas_station_nuke_disk()
	if(isnull(disk) || istype(disk.loc, /obj/machinery/nuclearbomb))
		return FALSE
	target = disk_target(disk)
	return !isnull(target)

/// Whoever has the disk, or the disk itself
/datum/amas_task/lone_op_seize_disk/proc/disk_target(obj/item/disk/nuclear/disk)
	var/mob/living/holder = get(disk, /mob/living)
	if(holder)
		var/datum/amas_brain/pve/operative = brain
		operative.mark_foe(holder)
		return holder
	var/atom/movable/container = disk.loc
	while(container && !isturf(container.loc) && !isturf(container))
		container = container.loc
	return container

/datum/amas_task/lone_op_seize_disk/still_needed()
	var/datum/amas_brain/pve/lone_operative/operative = brain
	if(operative.carried_disk())
		return FALSE
	var/obj/item/disk/nuclear/disk = amas_station_nuke_disk()
	return disk && !istype(disk.loc, /obj/machinery/nuclearbomb)

/// The disk moves around: keep after it
/datum/amas_task/lone_op_seize_disk/act_from_range(mob/living/worker)
	var/obj/item/disk/nuclear/disk = amas_station_nuke_disk()
	var/atom/fresh = disk ? disk_target(disk) : null
	if(fresh && fresh != target)
		target = fresh
	return FALSE

/datum/amas_task/lone_op_seize_disk/do_job(mob/living/worker)
	var/datum/amas_brain/pve/lone_operative/operative = brain
	var/obj/item/disk/nuclear/disk = amas_station_nuke_disk()
	if(isnull(disk))
		return
	var/mob/living/holder = get(disk, /mob/living)
	// Still on their feet: the fight comes first
	if(holder && !IS_UNCONSCIOUS_OR_CRIT(holder) && !HAS_TRAIT(holder, TRAIT_INCAPACITATED))
		operative.attack_foe(holder)
		return
	if(istype(disk.loc, /obj/structure/closet))
		var/obj/structure/closet/locker = disk.loc
		if(!locker.opened)
			locker.locked = FALSE
			locker.open(worker)
	disk.forceMove(worker.drop_location())
	if(operative.take_in_hand(disk))
		worker.visible_message(span_danger("[worker] takes [disk]!"))
		operative.log_activity("Took the nuclear disk.")
		log_game("PVE lone operative [worker.real_name] took the nuclear disk at [AREACOORD(worker)].")

/datum/amas_task/lone_op_seize_disk/describe()
	return "going for the nuclear disk in [get_area_name(target, TRUE)]"

/datum/amas_task/lone_op_seize_disk/brief()
	return "Going for the disk"

/**
 * Takes the disk to the self-destruct terminal and arms it.
 */
/datum/amas_task/lone_op_arm_nuke
	name = "Arming the self-destruct terminal"
	work_time = AMAS_PVE_NUKE_ARM_TIME

/datum/amas_task/lone_op_arm_nuke/pick_target()
	var/datum/amas_brain/pve/lone_operative/operative = brain
	if(isnull(operative.carried_disk()))
		return FALSE
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = amas_station_self_destruct(brain.body.z)
	if(isnull(terminal) || terminal.timing || !brain.is_reachable(terminal))
		return FALSE
	target = terminal
	return TRUE

/datum/amas_task/lone_op_arm_nuke/still_needed()
	var/datum/amas_brain/pve/lone_operative/operative = brain
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = target
	return !QDELETED(terminal) && !terminal.timing && operative.carried_disk()

/datum/amas_task/lone_op_arm_nuke/do_job(mob/living/worker)
	var/datum/amas_brain/pve/lone_operative/operative = brain
	var/obj/item/disk/nuclear/disk = operative.carried_disk()
	amas_pve_arm_self_destruct(target, disk, worker)

/datum/amas_task/lone_op_arm_nuke/describe()
	return "arming the self-destruct terminal in [get_area_name(target, TRUE)]"

/datum/amas_task/lone_op_arm_nuke/brief()
	return "Arming the terminal"

/// Puts the disk in, takes the safety off and starts the countdown, the way an operative would through its panel
/proc/amas_pve_arm_self_destruct(obj/machinery/nuclearbomb/terminal, obj/item/disk/nuclear/disk, mob/living/armer)
	if(QDELETED(terminal) || QDELETED(disk) || terminal.timing)
		return FALSE
	if(isnull(terminal.auth))
		if(isliving(disk.loc))
			var/mob/living/carrier = disk.loc
			carrier.transferItemToLoc(disk, terminal)
		else
			disk.forceMove(terminal)
		terminal.auth = disk
		playsound(terminal, 'sound/machines/terminal/terminal_insert_disc.ogg', 50, FALSE)
	if(!terminal.anchored)
		terminal.set_anchor(armer)
	// Long enough for security to get there and fight for it, short enough that nobody can take their time
	terminal.timer_set = clamp(rand(AMAS_PVE_NUKE_TIMER_MIN, AMAS_PVE_NUKE_TIMER_MAX), terminal.minimum_timer_set, terminal.maximum_timer_set)
	if(terminal.safety)
		terminal.toggle_nuke_safety()
	terminal.timing = TRUE
	terminal.arm_nuke(armer)
	if(istype(terminal, /obj/machinery/nuclearbomb/selfdestruct))
		SSmapping.add_nuke_threat(terminal)
	terminal.update_ui_mode()
	terminal.update_minimap_blip()
	log_game("PVE lone operative [key_name(armer)] armed [terminal] at [AREACOORD(terminal)] with [terminal.timer_set] seconds on the clock.")
	return TRUE

/// Disarms a counting terminal with the station's own codes and takes the disk back out
/proc/amas_disarm_self_destruct(obj/machinery/nuclearbomb/terminal, mob/living/disarmer)
	if(QDELETED(terminal) || !terminal.timing)
		return FALSE
	terminal.timing = FALSE
	terminal.disarm_nuke(disarmer)
	// Turning the safety back on takes the terminal off the threat list
	if(!terminal.safety)
		terminal.toggle_nuke_safety()
	else if(istype(terminal, /obj/machinery/nuclearbomb/selfdestruct))
		SSmapping.remove_nuke_threat(terminal)
	if(terminal.auth)
		terminal.auth.forceMove(terminal.drop_location())
		terminal.auth = null
	terminal.update_ui_mode()
	terminal.update_minimap_blip()
	return TRUE

/**
 * Stands guard by the armed terminal until it goes off. Anyone who comes for it gets the fight.
 */
/datum/amas_task/lone_op_guard_nuke
	name = "Guarding the armed terminal"
	continuous = TRUE

/datum/amas_task/lone_op_guard_nuke/pick_target()
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = amas_armed_self_destruct()
	if(isnull(terminal) || terminal.z != brain.body.z)
		return FALSE
	target = terminal
	return TRUE

/datum/amas_task/lone_op_guard_nuke/still_needed()
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = target
	return !QDELETED(terminal) && terminal.timing

/datum/amas_task/lone_op_guard_nuke/do_job(mob/living/worker)
	return

/datum/amas_task/lone_op_guard_nuke/describe()
	return "guarding the armed terminal in [get_area_name(target, TRUE)]"

/datum/amas_task/lone_op_guard_nuke/brief()
	return "Guarding the terminal"

/// The kit: the full operative loadout, no uplink, no microbomb. Pre-baked, like every PVE antagonist's.
/datum/outfit/syndicate/full/pve
	name = "Syndicate Operative - PVE Lone Operative"
	tc = 0
	uplink_type = null
	implants = list(/obj/item/implant/weapons_auth)

/// No uplink and no nukie base to load: just the radio on the syndicate channel
/datum/outfit/syndicate/full/pve/post_equip(mob/living/carbon/human/nukie, visuals_only = FALSE)
	if(visuals_only)
		return
	var/obj/item/radio/radio = nukie.ears
	if(istype(radio))
		radio.set_frequency(FREQ_SYNDICATE)
		radio.freqlock = RADIO_FREQENCY_LOCKED

/**
 * The PVE lone operative's body. It comes suited up and ready, and its card opens station doors: it came with a sequencer.
 * Admins can spawn one by hand to test the security response.
 */
/mob/living/carbon/human/pve_lone_operative

/mob/living/carbon/human/pve_lone_operative/Initialize(mapload)
	. = ..()
	INVOKE_ASYNC(src, PROC_REF(gear_up))

/// Suits up and takes over the body. Sealing the MODsuit can wait on timers, which Initialize must not.
/mob/living/carbon/human/pve_lone_operative/proc/gear_up()
	randomize_human_appearance(~RANDOMIZE_SPECIES)
	dna.update_dna_identity()
	equipOutfit(/datum/outfit/syndicate/full/pve)
	var/obj/item/card/id/card = get_idcard(hand_first = FALSE)
	if(card)
		card.access |= SSid_access.get_region_access_list(list(REGION_ALL_STATION))
	new /datum/amas_brain/pve/lone_operative(src, get_turf(src))
	var/obj/item/mod/control/suit = back
	if(istype(suit) && !suit.active)
		suit.quick_activation()

/datum/round_event/ghost_role/operative
	wild_type = /mob/living/carbon/human/pve_lone_operative

/// No ghost took it: the game runs one, coming in through maintenance
/datum/round_event/ghost_role/operative/spawn_role()
	. = ..()
	if(. != NOT_ENOUGH_PLAYERS)
		return .
	return spawn_wild_instead(find_maintenance_spawn())

/// A threat that can end the round: rare, big, and a fight
/datum/round_event_control/operative
	tags = list(TAG_COMBAT, TAG_NPC_ANTAG, TAG_OUTSIDER_ANTAG)
	smart_reactive_size = 16
	earliest_start = 40 MINUTES
	// Its weight comes from a neglected disk. Smart Reactive caps it and scales it down so it stays rare.
	smart_reactive_weight_cap = SMART_REACTIVE_LONE_OP_WEIGHT_CAP
	smart_reactive_weight_factor = SMART_REACTIVE_LONE_OP_WEIGHT_FACTOR

/**
 * AMAS security and the armed terminal. Nothing matters more: an officer who is not already in a fight drops what it is
 * doing, goes to the terminal and disarms it with the station's codes.
 */
/datum/amas_task/disarm_self_destruct
	name = "Disarming the self-destruct terminal"
	work_time = AMAS_PVE_NUKE_DISARM_TIME
	shared_target = TRUE

/datum/amas_task/disarm_self_destruct/get_candidates()
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = amas_armed_self_destruct()
	return terminal && terminal.z == brain.body.z ? list(terminal) : list()

/datum/amas_task/disarm_self_destruct/needs_job(obj/machinery/nuclearbomb/selfdestruct/terminal)
	return terminal.timing

/datum/amas_task/disarm_self_destruct/still_needed()
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = target
	return !QDELETED(terminal) && terminal.timing

/datum/amas_task/disarm_self_destruct/do_job(mob/living/worker)
	if(amas_disarm_self_destruct(target, worker))
		worker.say("Self-destruct disarmed!", forced = "AMAS security")
		brain.log_activity("Disarmed the self-destruct terminal.")
		log_game("AMAS: [worker.real_name] disarmed [target] at [AREACOORD(target)].")

/datum/amas_task/disarm_self_destruct/describe()
	return "disarming the self-destruct terminal in [get_area_name(target, TRUE)]"

/datum/amas_task/disarm_self_destruct/brief()
	return "Disarming the terminal"

/datum/amas_brain/security
	/// world.time we next check for an armed self-destruct terminal
	var/next_terminal_check = 0

/datum/amas_brain/security/check_urgent()
	. = ..()
	if(world.time < next_terminal_check || istype(current_task, /datum/amas_task/disarm_self_destruct) || istype(current_task, /datum/amas_task/arrest))
		return
	next_terminal_check = world.time + 5 SECONDS
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = amas_armed_self_destruct()
	if(isnull(terminal) || terminal.z != body.z || !is_reachable(terminal))
		return
	var/datum/amas_task/disarm_self_destruct/disarm = new(src)
	disarm.target = terminal
	log_activity("The self-destruct terminal is armed. Going to disarm it.")
	give_task(disarm)

/// The core lets an officer on its way to disarm the terminal through any door, the vault's included
/obj/machinery/door/amas_route_access_ok(mob/living/worker)
	var/datum/amas_brain/brain = SSamas.brain_of(worker)
	if(istype(brain?.current_task, /datum/amas_task/disarm_self_destruct) && !istype(src, /obj/machinery/door/window/brigdoor))
		return TRUE
	return ..()
