/**
 * Getting out through a door that will not open. Boss Rush 145: a MaxTac team sat on its strike shuttle behind doors with
 * no power, and the search clock ran out before any of them set foot on the station.
 *
 * Any officer shut in behind an airlock with no power pries it open with a crowbar, the way a person does. A team that
 * flies in carries crowbars, and the tactical teams also carry one breaching charge each, for a door that is bolted,
 * welded or shut to them. A charge is never set on a door with vacuum or a guarded room on the far side.
 */

/// A small shaped charge for doors. It blows the door and little else.
/obj/item/grenade/c4/amas_breach
	name = "S-4 breaching charge"
	desc = "A small shaped charge for opening doors. It puts the blast into the door and little around it."
	directional = TRUE
	directional_arc = 60
	boom_sizes = list(0, 0, 1)
	det_time = 5
	minimum_timer = 5

/// The crowbars and charges a team takes on a strike shuttle
/proc/amas_give_breach_kit(mob/living/carbon/human/member, charges = 0)
	if(!ishuman(member))
		return
	if(isnull(amas_crowbar(member)))
		member.equip_to_appropriate_slot(new /obj/item/crowbar/red(member), qdel_on_fail = TRUE)
	for(var/count in 1 to charges)
		member.equip_to_appropriate_slot(new /obj/item/grenade/c4/amas_breach(member), qdel_on_fail = TRUE)

/// A crowbar someone carries, or null
/proc/amas_crowbar(mob/living/someone)
	for(var/obj/item/thing in someone.get_all_contents())
		if(thing.tool_behaviour == TOOL_CROWBAR)
			return thing
	return null

/datum/amas_brain/security/get_out_own_way(list/exits)
	if(..())
		return TRUE
	if(!ishuman(body) || body.stat != STABLE || HAS_TRAIT(body, TRAIT_INCAPACITATED))
		return FALSE
	var/obj/item/crowbar = amas_crowbar(body)
	var/obj/item/grenade/c4/amas_breach/charge = locate() in body.get_all_contents()
	var/obj/machinery/door/airlock/best
	var/best_pry = FALSE
	for(var/obj/machinery/door/airlock/door in exits)
		if(QDELETED(door) || !door.density || door.z != body.z)
			continue
		var/pry = crowbar && amas_door_pries_open(door)
		if(!pry && (isnull(charge) || !may_breach(door)))
			continue
		if(isnull(best) || (pry && !best_pry) || (pry == best_pry && get_dist(body, door) < get_dist(body, best)))
			best = door
			best_pry = pry
	if(isnull(best))
		return FALSE
	if(!body.Adjacent(best))
		set_doing("Shut in, heading for [best] to get out")
		path_to(best)
		return TRUE
	stop_moving()
	if(best_pry)
		if(!(crowbar in body.held_items) && (!free_a_hand() || !body.put_in_hands(crowbar)))
			return FALSE
		log_activity("Shut in behind [best], which has no power. Prying it open.")
		best.try_to_crowbar(crowbar, body)
		return TRUE
	return set_breach(best, charge)

/// Whether a crowbar opens this airlock: no power, and nothing else holding it shut
/proc/amas_door_pries_open(obj/machinery/door/airlock/door)
	return !door.hasPower() && !door.locked && !door.welded && !door.seal && !door.operating

/// Whether we may blow this door open. Only teams with breaching charges do, and never into vacuum or a guarded room.
/datum/amas_brain/security/proc/may_breach(obj/machinery/door/airlock/door)
	if(door.resistance_flags & INDESTRUCTIBLE)
		return FALSE
	if(amas_door_guards_room(door))
		return FALSE
	return amas_breach_opens_nothing(amas_far_side_of(door, body))

/// Sets a charge on the door and backs off from it. Returns TRUE if the charge is going on.
/datum/amas_brain/security/proc/set_breach(obj/machinery/door/airlock/door, obj/item/grenade/c4/amas_breach/charge)
	if(!(charge in body.held_items) && (!free_a_hand() || !body.put_in_hands(charge)))
		return FALSE
	charge.aim_dir = get_dir(body, door)
	log_activity("Shut in behind [door] ([amas_door_shut_reason(door)]). Setting a breaching charge.")
	body.say(amas_line("breach"), forced = "AMAS security")
	INVOKE_ASYNC(src, PROC_REF(plant_and_back_off), door, charge)
	return TRUE

/datum/amas_brain/security/proc/plant_and_back_off(obj/machinery/door/airlock/door, obj/item/grenade/c4/amas_breach/charge)
	if(!charge.plant_c4(door, body))
		return
	// Back off from the blast, to the farthest tile we can reach close by
	var/turf/away = get_turf(body)
	for(var/turf/spot as anything in RANGE_TURFS(3, body))
		if(spot.is_blocked_turf(exclude_mobs = TRUE) || get_dist(spot, door) <= get_dist(away, door))
			continue
		if(!is_reachable(spot))
			continue
		away = spot
	if(away != get_turf(body))
		path_to(away)
	hold_until = world.time + charge.det_time * 1 SECONDS
