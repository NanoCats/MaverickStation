/**
 * Outside teams, from the ghosts' side and the kit's side.
 *
 * When CentCom, SolGov or MaxTac sends a team after someone, ghosts get a notice with a link to follow it:
 * "SolGov police squad dispatched to kill Lila Bell. Take a look?" (Aeri).
 *
 * A team member who had to put a gun down because it would not fit anywhere, or had it knocked away and lost track of
 * it, picks it back up before going home. Nobody leaves a loaded rifle lying on the strike shuttle's floor (Aeri).
 */

/// How far a responder goes to fetch a gun it put down, on its way home
#define AMAS_DROPPED_KIT_RANGE 7

/// What ghosts are told a team is: a squad name from the roles it brings
/proc/amas_squad_name(list/roles)
	if(AMAS_WAVE_COMMANDO in roles)
		return "Deathsquad"
	if((AMAS_WAVE_MARSHAL in roles) || (AMAS_WAVE_SWAT in roles))
		return "SolGov police squad"
	if((AMAS_WAVE_ERT_LEAD in roles) || (AMAS_WAVE_ERT_OFFICER in roles))
		return "Emergency Response Team"
	return "MaxTac squad"

/**
 * Tells ghosts a team is on its way, with a link to follow its first member. Officers sent as backup come to bring the
 * person in, and everyone else comes to kill them.
 */
/datum/controller/subsystem/amas/proc/tell_ghosts_team_sent(datum/amas_wanted/entry, list/team, brain_type, list/roles)
	if(!length(team) || isnull(entry))
		return
	var/mob/living/lead = team[1]
	var/kill = ispath(brain_type, /datum/amas_brain/security/enforcer)
	var/squad = ispath(brain_type, /datum/amas_brain/security/reinforcement) ? "Security backup" : amas_squad_name(roles)
	notify_ghosts(
		"[squad] dispatched to [kill ? "kill" : "bring in"] [entry.spoken_name()]. Take a look?",
		source = lead,
		header = "[squad] sent",
		notify_flags = NOTIFY_CATEGORY_NOFLASH,
	)

/datum/amas_brain/security
	/// Guns of ours that ended up on the floor, as weakrefs, to fetch before we go home
	var/list/dropped_kit = list()

/datum/amas_brain/security/on_item_left(obj/item/item, atom/newloc)
	. = ..()
	if(isgun(item) && isturf(newloc))
		dropped_kit[WEAKREF(item)] = TRUE

/// The closest gun of ours on the floor near us, forgetting ones someone took or that are out of reach
/datum/amas_brain/security/proc/dropped_kit_item()
	var/obj/item/closest
	for(var/datum/weakref/item_ref as anything in dropped_kit)
		var/obj/item/item = item_ref.resolve()
		if(QDELETED(item) || !isturf(item.loc))
			dropped_kit -= item_ref
			continue
		if(item.z != body.z || get_dist(body, item) > AMAS_DROPPED_KIT_RANGE || !is_reachable(get_turf(item)))
			continue
		if(isnull(closest) || get_dist(body, item) < get_dist(body, closest))
			closest = item
	return closest

/**
 * On the way home: walks to any gun of ours lying close by and puts it away. Returns TRUE while we are on it.
 * A gun that will not fit anywhere is carried in hand.
 */
/datum/amas_brain/security/proc/fetch_dropped_kit()
	var/obj/item/item = dropped_kit_item()
	if(isnull(item))
		return FALSE
	if(get_dist(body, item) > 1)
		set_doing("Picking [item] back up before leaving")
		head_to(get_turf(item))
		return TRUE
	stop_moving()
	dropped_kit -= WEAKREF(item)
	if(!free_a_hand() || !body.put_in_hands(item))
		return FALSE
	var/mob/living/carbon/human/person = body
	if(istype(person) && !person.equip_to_appropriate_slot(item, indirect_action = TRUE))
		person.back?.atom_storage?.attempt_insert(item, person, messages = FALSE)
	log_activity("Picked [item] back up before leaving.")
	return TRUE

#undef AMAS_DROPPED_KIT_RANGE
