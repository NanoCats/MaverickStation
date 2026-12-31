/**
 * AMAS crew against space vines. Maverick's own code, built on TG's space vine event (code/modules/events/space_vines).
 *
 * Crew learn about vines the way players do: by seeing them (survey_vines, every few seconds) and from what others say
 * on the radio, which is the shared vine_reports list. Anyone can examine a vine and read its mutations, so the crew go
 * by those too. Nobody swings at an explosive vine: it gets shot or sprayed from a safe distance. Thorns are left to
 * someone with thick gloves or a frame they cannot cut, and radioactive growth to someone the radiation cannot touch.
 *
 * How hard the crew push back follows how bad it looks (vine_alert_level):
 * - Reported: janitors and botanists drop their routine work for it. Officers, engineers and atmos techs help between jobs.
 * - Spreading: anyone else carrying a blade, a welder or weed killer helps between jobs too, and it goes out on the radio.
 * - Overrun: responders and anyone with a tool put the vines ahead of routine work, and crew without one go and get one.
 *
 * Flower buds hatch man-eating plants, so they are cut first. The plants themselves are hostile wildlife for security.
 */

/// How many sighted growths the crew keep track of at once
#define AMAS_VINE_REPORT_CAP 160
/// An explosive vine goes off with a light blast this many tiles wide, so nobody kills one from closer than this
#define AMAS_VINE_BLAST_CLEARANCE 3
/// Share of full health a unit keeps cutting thorny vines down to
#define AMAS_VINE_THORN_HEALTH 0.7
/// How far a crew member shoots at a vine from
#define AMAS_VINE_SHOT_RANGE 6
/// How far the next growth may be for a crew member to carry straight on cutting
#define AMAS_VINE_KEEP_CUTTING_RANGE 8
/// How long after the last new sighting the crew keep checking around for vines they have not seen
#define AMAS_VINE_SWEEP_TIME (5 MINUTES)
/// How many places of recent sightings the crew remember to look around
#define AMAS_VINE_SPOTS_KEPT 40
/// How long after a player last hit a vine the crew keep working alongside them
#define AMAS_VINE_PLAYER_FRONT_TIME (45 SECONDS)
/// How far from a player cutting vines the crew pick up the growth and look for work
#define AMAS_VINE_PLAYER_REACH 7
/// Known growths at which the vines count as spreading
#define AMAS_VINE_SPREADING 12
/// A smaller growth that has been around this long also counts as spreading
#define AMAS_VINE_SPREADING_TIME (3 MINUTES)
/// Known growths at which the vines count as overrunning the station
#define AMAS_VINE_OVERRUN 40

/datum/controller/subsystem/amas
	/// Vines and flower buds the crew have seen and not yet cleared
	var/list/vine_reports = list()
	/// Scythes, hatchets and weed killer sprays, so the crew can find one to pick up
	var/list/vine_tools = list()
	/// world.time the first sighting may be called out on the radio again
	var/next_vine_alert = 0
	var/active_vines = 0
	/// Every vine there is, seen or not. Only the soak and the counts read it: crew go by vine_reports.
	var/list/all_vines = list()
	/// world.time the crew first saw the current outbreak
	var/vines_first_seen = 0
	/// The highest alert the crew have called out on the radio for the current outbreak
	var/vine_alert_called = AMAS_VINES_NONE
	/// The worst the current outbreak has looked
	var/vine_peak_alert = AMAS_VINES_NONE
	/// world.time someone last saw a growth nobody had reported yet
	var/vines_last_seen_at = 0
	/// Where growths were seen lately, for the crew to come back and look around once the patch is cleared
	var/list/vine_spots = list()
	/// Where a player was last seen cutting vines, and when. The crew work the patch alongside them.
	var/turf/player_vine_front
	var/player_vine_front_at = 0
	/// world.time a unit may next say on the radio that it is coming to help the player
	var/next_player_vine_callout = 0

/datum/amas_globals
	/// Fuel tanks, for topping up welders
	var/list/obj/structure/reagent_dispensers/fueltank/fuel_tanks = list()

/obj/structure/reagent_dispensers/fueltank/Initialize(mapload)
	. = ..()
	GLOB.amas?.fuel_tanks += src

/obj/structure/reagent_dispensers/fueltank/Destroy()
	GLOB.amas?.fuel_tanks -= src
	return ..()

/obj/structure/spacevine/Initialize(mapload)
	. = ..()
	if(SSamas)
		SSamas.active_vines++
		SSamas.all_vines += src

/obj/structure/spacevine/Destroy()
	if(SSamas)
		SSamas.active_vines--
		SSamas.all_vines -= src
	SSamas?.vine_reports?.Remove(src)
	return ..()

/obj/structure/alien/resin/flower_bud/Destroy()
	SSamas?.vine_reports?.Remove(src)
	return ..()

/obj/item/scythe/Initialize(mapload)
	. = ..()
	SSamas?.vine_tools |= src

/obj/item/scythe/Destroy()
	SSamas?.vine_tools?.Remove(src)
	return ..()

/obj/item/hatchet/Initialize(mapload)
	. = ..()
	SSamas?.vine_tools |= src

/obj/item/hatchet/Destroy()
	SSamas?.vine_tools?.Remove(src)
	return ..()

/obj/item/reagent_containers/spray/plantbgone/Initialize(mapload, vol)
	. = ..()
	SSamas?.vine_tools |= src

/obj/item/reagent_containers/spray/plantbgone/Destroy()
	SSamas?.vine_tools?.Remove(src)
	return ..()

/datum/controller/subsystem/amas/proc/loose_scythe()
	for(var/obj/item/scythe/tool in vine_tools)
		if(isturf(tool.loc) && is_station_level(tool.z) && istype(get_area(tool), /area/station/service) && !tool.anchored && !tool.pulledby)
			return tool
	return null

/// How bad the vines look from what the crew have seen
/datum/controller/subsystem/amas/proc/vine_alert_level()
	var/known = length(vine_reports)
	if(!known)
		// Every vine anyone has seen is gone, but the patch may have grown where nobody looked. Keep checking a while.
		if(vine_outbreak_live())
			return AMAS_VINES_REPORTED
		vines_first_seen = 0
		vines_last_seen_at = 0
		vine_alert_called = AMAS_VINES_NONE
		vine_peak_alert = AMAS_VINES_NONE
		vine_spots.Cut()
		return AMAS_VINES_NONE
	var/level = AMAS_VINES_REPORTED
	if(known >= AMAS_VINE_OVERRUN)
		level = AMAS_VINES_OVERRUN
	else if(known >= AMAS_VINE_SPREADING || (known >= 5 && vines_first_seen && world.time > vines_first_seen + AMAS_VINE_SPREADING_TIME))
		level = AMAS_VINES_SPREADING
	vine_peak_alert = max(vine_peak_alert, level)
	return level

/**
 * Whether a newly seen growth can go on the reports. A full list makes room by dropping a growth deep inside the patch,
 * which only a gun can reach, for one on the edge. Soak with a fixed outbreak: the list filled with 160 vines from the
 * middle of the patch, only a handful of them on the edge, so new growth at the edge never got reported and the crew
 * stood about with welders while the vines passed 400.
 */
/datum/controller/subsystem/amas/proc/room_for_vine_report(atom/growth)
	if(length(vine_reports) < AMAS_VINE_REPORT_CAP)
		return TRUE
	if(!amas_growth_on_edge(growth) && !istype(growth, /obj/structure/alien/resin/flower_bud))
		return FALSE
	for(var/atom/known as anything in vine_reports)
		if(QDELETED(known) || (istype(known, /obj/structure/spacevine) && !amas_growth_on_edge(known)))
			vine_reports -= known
			return TRUE
	return FALSE

/// Whether the crew saw vines recently enough to keep looking for the rest of them
/datum/controller/subsystem/amas/proc/vine_outbreak_live()
	return vines_last_seen_at && world.time < vines_last_seen_at + AMAS_VINE_SWEEP_TIME

/// Whether a player is cutting vines right now
/datum/controller/subsystem/amas/proc/player_on_vines()
	return player_vine_front && world.time < player_vine_front_at + AMAS_VINE_PLAYER_FRONT_TIME

/**
 * A player is cutting vines here. Anyone working beside them can see what they are working on, so the growth around them
 * goes on the reports, and the crew pick their work near the player: the rest of the edge, not the player's own tile.
 */
/datum/controller/subsystem/amas/proc/player_cut_vines(mob/living/player, atom/growth)
	var/turf/front = get_turf(growth)
	if(!front)
		return
	player_vine_front = front
	player_vine_front_at = world.time
	for(var/obj/structure/spacevine/vine in range(AMAS_VINE_PLAYER_REACH, front))
		if(!(vine in vine_reports) && !room_for_vine_report(vine))
			continue
		if(!(vine in vine_reports))
			vine_reports += vine
			vines_last_seen_at = world.time
			vine_spots |= get_turf(vine)
	if(!vines_first_seen)
		vines_first_seen = world.time

/// Whether someone hitting a vine is a player and not one of our units
/proc/amas_is_vine_player(mob/living/user)
	return isliving(user) && user.client && !SSamas.brain_of(user)

/obj/structure/spacevine/attacked_by(obj/item/item, mob/living/user, list/modifiers, list/attack_modifiers)
	. = ..()
	if(amas_is_vine_player(user))
		SSamas.player_cut_vines(user, src)

/obj/structure/spacevine/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit = FALSE, blocked = 0)
	. = ..()
	var/mob/living/shooter = hitting_projectile.firer
	if(amas_is_vine_player(shooter))
		SSamas.player_cut_vines(shooter, src)

/// The mutations of a vine or a flower bud
/proc/amas_growth_mutations(atom/growth)
	if(istype(growth, /obj/structure/spacevine))
		var/obj/structure/spacevine/vine = growth
		return vine.mutations
	if(istype(growth, /obj/structure/alien/resin/flower_bud))
		var/obj/structure/alien/resin/flower_bud/bud = growth
		return bud.mutations
	return list()

/// Whether a growth has an open tile beside it that is free of vines, for someone to stand on and cut it from
/proc/amas_growth_on_edge(atom/growth)
	for(var/turf/open/spot in orange(1, growth))
		// Space counts as an open tile, but nobody walks out there to cut (soak 5: trips to vines on the hull edge)
		if(is_space_or_openspace(spot) || spot.is_blocked_turf(exclude_mobs = TRUE) || (locate(/obj/structure/spacevine) in spot))
			continue
		if(spot.Adjacent(growth))
			return TRUE
	return FALSE

/// Whether most of the known vine edge is fireproof, so a welder is the wrong tool to go and get
/proc/amas_vine_edge_fireproof()
	var/edge = 0
	var/fireproof = 0
	for(var/obj/structure/spacevine/growth in SSamas.vine_reports)
		if(!amas_growth_on_edge(growth))
			continue
		edge++
		if(amas_growth_has(growth, /datum/spacevine_mutation/fire_proof))
			fireproof++
		if(edge >= 30)
			break
	return edge && fireproof * 2 > edge

/// How many aggressive vines could grow straight into this tile, lashing whoever stands on it
/proc/amas_aggressive_vines_beside(turf/spot)
	. = 0
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(spot, direction)
		var/obj/structure/spacevine/vine = next && (locate(/obj/structure/spacevine) in next)
		if(vine && amas_growth_has(vine, /datum/spacevine_mutation/aggressive_spread))
			.++

/// Whether the known vine edge is mostly hardened or fireproof and not toxic, so weed killer beats blades and welders there
/proc/amas_vine_edge_wants_spray()
	var/edge = 0
	var/tough = 0
	for(var/obj/structure/spacevine/growth in SSamas.vine_reports)
		if(!amas_growth_on_edge(growth))
			continue
		edge++
		if(!amas_growth_has(growth, /datum/spacevine_mutation/toxicity) && (amas_growth_has(growth, /datum/spacevine_mutation/hardened) || amas_growth_has(growth, /datum/spacevine_mutation/fire_proof)))
			tough++
		if(edge >= 30)
			break
	return edge && tough * 2 > edge

/// Whether the crew already have weed killer to pick up or in hand on the station
/datum/controller/subsystem/amas/proc/loose_weed_killer()
	for(var/obj/item/reagent_containers/spray/sprayer in vine_tools)
		// Sprays shut away in a locker are no help: the crew only pick up what lies about or is already in a hand
		if(is_station_level(sprayer.z) && (isturf(sprayer.loc) || ismob(sprayer.loc)) && amas_weed_killer_left(sprayer))
			return TRUE
	return FALSE

/// Whether a conductive vine sits on a bare cable, so a metal tool that hits it carries a shock, the way the vine checks it
/proc/amas_vine_live(atom/growth)
	var/obj/structure/spacevine/vine = growth
	if(!istype(vine) || !amas_growth_has(vine, /datum/spacevine_mutation/conductive))
		return FALSE
	var/turf/spot = get_turf(vine)
	return !spot.overfloor_placed && !isnull(spot.get_cable_node())

/// Whether an explosive vine is close enough to this tile that its blast, or the chain it sets off, would reach it
/proc/amas_near_explosive_vine(turf/spot)
	if(!spot)
		return FALSE
	for(var/obj/structure/spacevine/vine in range(AMAS_VINE_BLAST_CLEARANCE - 1, spot))
		if(amas_growth_has(vine, /datum/spacevine_mutation/explosive))
			return TRUE
	return FALSE

/// Whether a growth has a mutation of this type
/proc/amas_growth_has(atom/growth, mutation_type)
	return !isnull(locate(mutation_type) in amas_growth_mutations(growth))

/// What a crew member would warn about after examining a vine, as a short phrase, or an empty string
/proc/amas_vine_dangers(atom/growth)
	var/list/dangers = list()
	if(amas_growth_has(growth, /datum/spacevine_mutation/explosive))
		dangers += "explosive"
	if(amas_growth_has(growth, /datum/spacevine_mutation/radioactive))
		dangers += "radioactive"
	if(amas_growth_has(growth, /datum/spacevine_mutation/thorns))
		dangers += "thorny"
	if(amas_growth_has(growth, /datum/spacevine_mutation/flowering))
		dangers += "flowering"
	if(amas_growth_has(growth, /datum/spacevine_mutation/fire_proof))
		dangers += "fireproof"
	return jointext(dangers, ", ")

/datum/amas_brain
	var/next_vine_survey = 0
	var/next_vine_response = 0

/// Notes the vines and flower buds in sight, and calls them in on the radio the way a crew member would
/datum/amas_brain/proc/survey_vines()
	AMAS_CREW_ONLY
	if(!isturf(body.loc) || !is_station_level(body.z))
		return
	var/list/seen_turfs = list()
	for(var/turf/spot in view(6, body))
		seen_turfs += spot
	var/atom/first_new = note_growths(seen_turfs)
	if(first_new)
		call_in_vines(first_new)

/// Says on the radio what we just saw, when it is news: the first sighting, or the outbreak getting worse
/datum/amas_brain/proc/call_in_vines(atom/growth)
	var/place = get_area_name(growth, TRUE)
	if(!SSamas.vines_first_seen)
		SSamas.vines_first_seen = world.time
	var/level = SSamas.vine_alert_level()
	if(level > SSamas.vine_alert_called && level >= AMAS_VINES_SPREADING)
		SSamas.vine_alert_called = level
		SSamas.next_vine_alert = world.time + 1 MINUTES
		if(level >= AMAS_VINES_OVERRUN)
			SSamas.dispatch_radio(body, "Vines are overrunning [place]. All hands, grab a blade or a welder and cut them back.", null)
		else
			SSamas.dispatch_radio(body, "The vines are spreading through [place]. Anyone with a blade, a welder or weed killer, give us a hand.", null)
		log_activity("Called the vines in as [level >= AMAS_VINES_OVERRUN ? "overrunning" : "spreading"] at [place].")
		return
	if(SSamas.vine_alert_called || world.time < SSamas.next_vine_alert)
		return
	SSamas.vine_alert_called = AMAS_VINES_REPORTED
	SSamas.next_vine_alert = world.time + 1 MINUTES
	var/dangers = amas_vine_dangers(growth)
	SSamas.dispatch_radio(body, "Space vines in [amas_spoken_place(place)][dangers ? ", [dangers]" : ""]. Requesting vine control.", null)
	log_activity("Called in space vines at [place][dangers ? " ([dangers])" : ""].")

/// Notes vines and flower buds on these turfs. Returns the first one nobody had reported yet.
/datum/amas_brain/proc/note_growths(list/turfs)
	var/atom/first_new
	for(var/turf/spot as anything in turfs)
		for(var/obj/structure/growth in spot)
			if(!istype(growth, /obj/structure/spacevine) && !istype(growth, /obj/structure/alien/resin/flower_bud))
				continue
			if(growth in SSamas.vine_reports)
				continue
			if(!SSamas.room_for_vine_report(growth))
				continue
			SSamas.vine_reports += growth
			SSamas.vines_last_seen_at = world.time
			SSamas.vine_spots |= spot
			if(length(SSamas.vine_spots) > AMAS_VINE_SPOTS_KEPT)
				SSamas.vine_spots.Cut(1, 2)
			first_new ||= growth
	return first_new

/datum/amas_brain/security/warden
	/// world.time we may look for vines on the camera we are watching again
	var/next_camera_vine_look = 0

/// The warden flicking through the cameras calls in vines it sees on them, like anything else it catches on camera
/datum/amas_brain/security/warden/check_urgent()
	. = ..()
	if(!SSamas.active_vines || world.time < next_camera_vine_look)
		return
	var/obj/machinery/camera/camera = current_camera()
	if(isnull(camera))
		return
	next_camera_vine_look = watching_until
	var/atom/first_new = note_growths(camera.can_see())
	if(first_new)
		log_activity("Saw space vines on [camera.c_tag || "a camera"].")
		call_in_vines(first_new)

/// How our job takes to vines: whose work it is, who helps, and who leaves it to them
/datum/amas_brain/proc/vine_role()
	if(istype(src, /datum/amas_brain/janitor) || istype(src, /datum/amas_brain/botany))
		return AMAS_VINE_ROLE_SPECIALIST
	if(type == /datum/amas_brain/security || type == /datum/amas_brain/security/unit || istype(src, /datum/amas_brain/engineering) || istype(src, /datum/amas_brain/atmospherics))
		return AMAS_VINE_ROLE_RESPONDER
	return AMAS_VINE_ROLE_CREW

/// Whether the vines come ahead of our routine work right now
/datum/amas_brain/proc/vines_come_first()
	var/role = vine_role()
	if(role == AMAS_VINE_ROLE_SPECIALIST)
		return TRUE
	var/level = SSamas.vine_alert_level()
	// The soak with the edge rule: engineers only joined after the alert hit overrun, by which time it was too late
	// A player out there cutting vines gets backup straight away, whatever the alert says
	if(role == AMAS_VINE_ROLE_RESPONDER)
		return level >= AMAS_VINES_SPREADING || SSamas.player_on_vines()
	return level >= AMAS_VINES_OVERRUN && length(vine_kit())

/// Picks vine work for us, or null when we leave the vines to others for now
/datum/amas_brain/proc/vine_response()
	AMAS_CREW_ONLY
	if(body.health < body.maxHealth * 0.6 || (iscyborg(body) && get_charge_percent() < AMAS_RECHARGE_URGENT))
		return null
	var/role = vine_role()
	var/level = SSamas.vine_alert_level()
	// A small growth is someone else's job. Now and then a passer-by with a knife in hand helps anyway.
	if(role == AMAS_VINE_ROLE_CREW && level < AMAS_VINES_SPREADING && !prob(20))
		return null
	var/list/kit = vine_kit()
	// A welder running dry gets topped up at a fuel tank first, the way a player keeps theirs going
	if(ishuman(body) && amas_thirsty_welder(body))
		var/datum/amas_task/refuel_welder/refuel = new(src)
		if(refuel.pick_target())
			return refuel
		qdel(refuel)
	if(ishuman(body) && wants_vine_tool(role, level, kit))
		var/datum/amas_task/fetch_vine_tool/fetch = new(src)
		if(fetch.pick_target())
			return fetch
		qdel(fetch)
		// Nothing lying about: a welder from the tool vendor does the job, the way a player would grab one,
		// unless the edge is fireproof, where a kitchen knife does what a welder cannot
		var/datum/amas_task/vend_vine_tool/vend = new(src)
		if(amas_vine_edge_fireproof())
			vend.product = /obj/item/knife/kitchen
		if(vend.pick_target())
			return vend
		qdel(vend)
		if(istype(src, /datum/amas_brain/janitor) && world.time >= next_order_check)
			var/datum/amas_task/order = supply_work()
			if(order)
				return order
	if(!length(kit))
		return null
	var/datum/amas_task/cut_vines/cut = new(src)
	if(cut.pick_target())
		return cut
	qdel(cut)
	// Vines at the edge our tools are no good on, like fireproof ones in front of a welder: pick up a blade or a spray
	if(ishuman(body) && vine_kit_gap(kit))
		var/datum/amas_task/fetch_vine_tool/fetch = new(src)
		if(fetch.pick_target())
			return fetch
		qdel(fetch)
		// Nothing lying about: a kitchen knife from a dinnerware vendor cuts what a welder cannot burn
		var/datum/amas_task/vend_vine_tool/knife = new(src)
		knife.product = /obj/item/knife/kitchen
		if(knife.pick_target())
			return knife
		qdel(knife)
	if(!wants_vine_sweep(role))
		return null
	var/datum/amas_task/sweep_vines/sweep = new(src)
	if(sweep.pick_target())
		return sweep
	qdel(sweep)
	return null

/// Whether we go and look around for vines when there is none we can get at to cut, known or not.
/// The soak with the first sweeps ended with 115 vines left and the janitors mopping: every known vine was out of reach.
/datum/amas_brain/proc/wants_vine_sweep(role)
	if(!length(SSamas.vine_reports) && !SSamas.vine_outbreak_live())
		return FALSE
	if(role == AMAS_VINE_ROLE_SPECIALIST)
		return TRUE
	return role == AMAS_VINE_ROLE_RESPONDER && SSamas.vine_peak_alert >= AMAS_VINES_SPREADING

/**
 * Whether known vines at the edge need a tool we do not carry. The vines pick up mutations as they spread, and a soak
 * with a fixed outbreak showed AMAS engineers with only a welder taking none of the edge while human crew with blades
 * worked it.
 */
/datum/amas_brain/proc/vine_kit_gap(list/kit)
	var/looked = 0
	for(var/obj/structure/spacevine/growth in SSamas.vine_reports)
		if(looked++ >= 30)
			break
		if(!amas_growth_on_edge(growth) || amas_growth_has(growth, /datum/spacevine_mutation/explosive))
			continue
		// A knife would not help with these either, so they are no reason to go and get one
		if(up_close_harmful(growth) || (amas_vine_live(growth) && !shock_safe()))
			continue
		if(isnull(vine_tool_for(growth, kit)))
			return TRUE
	return FALSE

/// Whether we should go and pick up a tool for the vines first
/datum/amas_brain/proc/wants_vine_tool(role, level, list/kit)
	if(role == AMAS_VINE_ROLE_SPECIALIST)
		for(var/obj/item/tool as anything in kit)
			if(istype(tool, /obj/item/scythe) || istype(tool, /obj/item/hatchet) || istype(tool, /obj/item/reagent_containers/spray) || istype(tool, /obj/item/weldingtool))
				return FALSE
		return TRUE
	return !length(kit) && level >= AMAS_VINES_OVERRUN

/// The things we carry that can clear a vine: blades, lit-able welders, weed killer, and an officer's guns
/datum/amas_brain/proc/vine_kit()
	var/list/kit = list()
	var/mob/living/silicon/robot/unit = body
	var/list/carried = iscyborg(body) ? unit.model?.modules : body.get_all_contents()
	var/gunner = istype(src, /datum/amas_brain/security)
	for(var/obj/item/tool in carried)
		if(istype(tool, /obj/item/gun))
			if(!gunner)
				continue
			var/obj/item/gun/energy/laser = tool
			if(istype(laser) && !amas_gun_has_mode(laser, TRUE))
				continue
			var/obj/item/gun/gun = tool
			if(gun.can_shoot())
				kit += gun
		else if(istype(tool, /obj/item/reagent_containers/spray))
			if(amas_weed_killer_left(tool))
				kit += tool
		else if(istype(tool, /obj/item/weldingtool))
			var/obj/item/weldingtool/welder = tool
			if(welder.get_fuel() >= 5)
				kit += welder
		// Skyrat's scythe has no sharp edge set, so scythes and hatchets count whatever their sharpness says
		else if(istype(tool, /obj/item/scythe) || istype(tool, /obj/item/hatchet))
			kit += tool
		// A knife works carried anywhere, the way a player pulls one from a pocket
		else if(tool.get_sharpness() && tool.force >= 8 && (istype(tool, /obj/item/knife) || (tool in body.held_items)))
			kit += tool
	return kit

/// Whether a spray bottle has a spray of weed killer left in it
/proc/amas_weed_killer_left(obj/item/reagent_containers/spray/sprayer)
	return sprayer.reagents?.has_reagent(/datum/reagent/toxin/plantbgone, sprayer.amount_per_transfer_from_this, check_subtypes = TRUE)

/// Whether thorns can cut us: thick gloves keep them off a person, and some frames cannot be cut at all
/datum/amas_brain/proc/thorn_safe()
	if(HAS_TRAIT(body, TRAIT_PIERCEIMMUNE) || HAS_TRAIT(body, TRAIT_PLANT_SAFE))
		return TRUE
	if(!iscarbon(body))
		return FALSE
	var/mob/living/carbon/person = body
	for(var/obj/item/clothing/worn in person.get_equipped_items())
		if((worn.body_parts_covered & HANDS) && (worn.clothing_flags & THICKMATERIAL))
			return TRUE
	return FALSE

/// Whether radioactive growth can hurt us
/**
 * Thorns only cut now and then (one hit in ten, a bit of brute), so a healthy unit, like a player,
 * takes the scratches and keeps cutting, then stops to get patched up once they add up.
 * The same goes for the odd dose off a radioactive vine.
 */
/datum/amas_brain/proc/healthy_for_vines()
	return body.health >= body.maxHealth * AMAS_VINE_THORN_HEALTH

/// Whether touching this growth would hurt us whatever we swing at it
/datum/amas_brain/proc/up_close_harmful(atom/growth)
	if(!istype(growth, /obj/structure/spacevine))
		return FALSE
	if(amas_growth_has(growth, /datum/spacevine_mutation/thorns) && !thorn_safe() && !healthy_for_vines())
		return TRUE
	// Like a player, a healthy unit takes the odd dose cutting a radioactive vine and stops once it has been dosed
	return amas_growth_has(growth, /datum/spacevine_mutation/radioactive) && !radiation_safe() && (HAS_TRAIT(body, TRAIT_IRRADIATED) || !healthy_for_vines())

/// Insulated gloves, or a body that does not take shocks
/datum/amas_brain/proc/shock_safe()
	if(HAS_TRAIT(body, TRAIT_SHOCKIMMUNE) || HAS_TRAIT(body, TRAIT_PLANT_SAFE))
		return TRUE
	return iscarbon(body) && body.get_item_by_slot(ITEM_SLOT_GLOVES)?.siemens_coefficient == 0

/datum/amas_brain/proc/radiation_safe()
	if(!CAN_IRRADIATE(body) || HAS_TRAIT(body, TRAIT_RADIMMUNE))
		return TRUE
	return ishuman(body) && SSradiation.wearing_rad_protected_clothing(body)

/// Whether a tool works from a distance
/proc/amas_vine_tool_is_ranged(obj/item/tool)
	return istype(tool, /obj/item/gun) || istype(tool, /obj/item/reagent_containers/spray)

/**
 * The best tool we have for this growth, or null when nothing we carry is safe to use on it.
 * An explosive growth only ever gets a ranged tool, since it goes off when it dies.
 */
/datum/amas_brain/proc/vine_tool_for(atom/growth, list/kit)
	var/up_close_ok = !amas_growth_has(growth, /datum/spacevine_mutation/explosive) && !up_close_harmful(growth)
	var/live = amas_vine_live(growth) && !shock_safe()
	var/fire_proof = amas_growth_has(growth, /datum/spacevine_mutation/fire_proof)
	var/hardened = amas_growth_has(growth, /datum/spacevine_mutation/hardened)
	var/toxic = amas_growth_has(growth, /datum/spacevine_mutation/toxicity)
	var/obj/item/best
	var/best_rank = 0
	for(var/obj/item/tool as anything in kit)
		var/rank = 0
		if(istype(tool, /obj/item/gun/energy))
			rank = 5
		else if(istype(tool, /obj/item/gun))
			// Bullets are rationed metal: they go on what nobody can safely touch
			if(!up_close_ok)
				rank = 4
		else if(istype(tool, /obj/item/reagent_containers/spray))
			if(!toxic)
				rank = 3
		else if(!up_close_ok)
			continue
		// A metal tool on a live vine shocks whoever swings it
		else if(live && (tool.obj_flags & CONDUCTS_ELECTRICITY))
			continue
		else if(istype(tool, /obj/item/weldingtool))
			if(!fire_proof)
				rank = hardened ? 3 : 2
		else if(istype(tool, /obj/item/scythe))
			// A scythe sweeps the tiles around the one it hits, and an explosive vine among them would go off
			var/obj/item/scythe/blade = tool
			rank = 2
			for(var/obj/structure/spacevine/nearby in range(max(1, blade.hit_range), growth))
				if(amas_growth_has(nearby, /datum/spacevine_mutation/explosive))
					rank = 0
					break
		else
			rank = 1
		if(rank > best_rank)
			best_rank = rank
			best = tool
	return best

/// Picks up a scythe, a hatchet or a weed killer spray for the vines
/datum/amas_task/fetch_vine_tool
	name = "Collecting a tool for the vines"

/datum/amas_task/fetch_vine_tool/get_candidates()
	return SSamas.vine_tools

/datum/amas_task/fetch_vine_tool/needs_job(obj/item/tool)
	if(!length(SSamas.vine_reports) || !isturf(tool.loc) || tool.anchored || tool.pulledby)
		return FALSE
	var/obj/item/reagent_containers/spray/sprayer = tool
	if(istype(sprayer) && !amas_weed_killer_left(sprayer))
		return FALSE
	return istype(get_area(tool), /area/station/service) || (tool in view(6, brain.body))

/datum/amas_task/fetch_vine_tool/do_job(mob/living/worker)
	if(!brain.take_supply(target))
		brain.skip_until[REF(target)] = world.time + 30 SECONDS

/// Gets a welder out of a tool vendor for the vines. It takes one from the vendor's stock, which runs out.
/datum/amas_task/vend_vine_tool
	name = "Getting a welder for the vines"
	/// What we take: a welder from a tool vendor, or a kitchen knife from a dinnerware vendor
	var/product = /obj/item/weldingtool

/datum/amas_task/vend_vine_tool/describe()
	return "getting [ispath(product, /obj/item/knife) ? "a knife" : "a welder"] for the vines at [target ? get_area_name(target, TRUE) : "nowhere"]"

/datum/amas_task/vend_vine_tool/get_candidates()
	var/list/vendors = list()
	var/list/kinds = ispath(product, /obj/item/knife) ? list(/obj/machinery/vending/dinnerware, /obj/machinery/vending/cytopro) : list(/obj/machinery/vending/tool)
	for(var/kind in kinds)
		for(var/obj/machinery/vending/vendor as anything in SSmachines.get_machines_by_type_and_subtypes(kind))
			if(vendor.z == brain.body.z)
				vendors += vendor
	return vendors

/datum/amas_task/vend_vine_tool/needs_job(obj/machinery/vending/vendor)
	return length(SSamas.vine_reports) && vendor.is_operational && !isnull(amas_vendor_stock(vendor, product))

/datum/amas_task/vend_vine_tool/do_job(mob/living/worker)
	var/obj/machinery/vending/vendor = target
	var/datum/data/vending_product/record = amas_vendor_stock(vendor, product)
	if(isnull(record))
		return
	record.amount--
	var/obj/item/tool = new record.product_path(get_turf(vendor))
	playsound(vendor, 'sound/machines/machine_vend.ogg', 50, TRUE)
	if(!brain.take_supply(tool))
		worker.put_in_hands(tool)
	worker.visible_message(span_notice("[worker] gets [tool] out of [vendor]."))
	brain.log_activity("Got [tool] from [vendor] for the vines.")
	log_game("AMAS: [worker.real_name] took [tool] from [vendor] at [AREACOORD(vendor)] for vine control.")

/// A welder we carry that is low on fuel: under a quarter full, or too low to light for a vine
/proc/amas_thirsty_welder(mob/living/carrier)
	for(var/obj/item/weldingtool/welder in carrier.get_all_contents())
		if(welder.get_fuel() < max(5, welder.max_fuel / 4))
			return welder
	return null

/// Tops up a low welder at a fuel tank. Soak with a fixed outbreak: crew got the patch down to 10 vines, then their
/// welders ran dry and they went back to the tool vendor or wandered off, and it grew back past 200.
/datum/amas_task/refuel_welder
	name = "Refilling a welder for the vines"

/datum/amas_task/refuel_welder/get_candidates()
	var/list/tanks = list()
	for(var/obj/structure/reagent_dispensers/fueltank/tank as anything in GLOB.amas.fuel_tanks)
		if(!QDELETED(tank) && tank.z == brain.body.z && isturf(tank.loc))
			tanks += tank
	return tanks

/datum/amas_task/refuel_welder/needs_job(obj/structure/reagent_dispensers/fueltank/tank)
	var/obj/item/weldingtool/welder = amas_thirsty_welder(brain.body)
	return welder && tank.reagents?.get_reagent_amount(/datum/reagent/fuel) >= welder.max_fuel - welder.get_fuel() && !tank.rig

/datum/amas_task/refuel_welder/do_job(mob/living/worker)
	var/obj/item/weldingtool/welder = amas_thirsty_welder(worker)
	if(!welder)
		return
	// A lit welder against a fuel tank is a bomb
	if(welder.isOn())
		welder.switched_off()
	if(welder.isOn() || (!(welder in worker.held_items) && (!brain.free_a_hand() || !worker.put_in_hands(welder))))
		return
	var/obj/structure/reagent_dispensers/fueltank/tank = target
	tank.welder_act(worker, welder)
	brain.log_activity("Refilled [welder] at [tank] for the vines.")

/datum/amas_task/cut_vines
	name = "Clearing space vines"
	continuous = TRUE
	work_time = 1 SECONDS
	/// Strikes at the current target, so a growth our tools barely scratch is left for someone else
	var/attempts = 0
	/// What we can use on vines, gathered once per look at the reports
	var/list/kit
	/// Where we stand to shoot or spray a growth we cannot go near, and the growth it is for
	var/turf/safe_spot
	var/atom/safe_spot_for

/datum/amas_task/cut_vines/Destroy()
	kit = null
	safe_spot = null
	safe_spot_for = null
	return ..()

/datum/amas_task/cut_vines/get_candidates()
	kit = brain.vine_kit()
	return SSamas.vine_reports

/datum/amas_task/cut_vines/still_needed()
	kit = brain.vine_kit()
	if(!length(kit))
		return FALSE
	if(..())
		return TRUE
	// The growth we were on is gone: move on to the next one close by, the way a player keeps cutting along the edge.
	// Ending the task here sent units off to routine work between every vine, and the patch outgrew them (soak 1).
	target = null
	attempts = 0
	if(!pick_target())
		return FALSE
	if(get_dist(brain.body, target) > AMAS_VINE_KEEP_CUTTING_RANGE)
		target = null
		return FALSE
	brain.jobs_done++
	return TRUE

/datum/amas_task/cut_vines/needs_job(atom/growth)
	if(!isturf(growth.loc))
		return FALSE
	var/obj/item/tool = brain.vine_tool_for(growth, kit || brain.vine_kit())
	if(isnull(tool))
		return FALSE
	// A blade or a welder works the edge of a patch. Going for one deep inside it ended in a failed route (the first soak
	// with this code: 82 of those in 14 minutes). Vines in the way to the edge now get cut on the walk there.
	return amas_vine_tool_is_ranged(tool) || amas_growth_on_edge(growth)

/// Flower buds hatch man-eating plants, so they go first
/datum/amas_task/cut_vines/candidate_cost(atom/candidate)
	. = ..()
	if(istype(candidate, /obj/structure/alien/resin/flower_bud))
		. -= 8
	// One shot at an explosive vine sets off the rest of the explosive growth around it, so they are worth going for first
	else if(keep_clear_of(candidate))
		. -= 6
	// Work the patch alongside a player cutting it: near them, but leave them their own bit of the edge
	if(SSamas.player_on_vines() && candidate.z == SSamas.player_vine_front.z)
		var/from_player = get_dist(candidate, SSamas.player_vine_front)
		if(from_player <= 1)
			. += 4
		else if(from_player <= AMAS_VINE_PLAYER_REACH)
			. -= 6

/datum/amas_task/cut_vines/describe()
	// Once the growth is gone it has no area left to name
	var/place = target?.loc ? " at [get_area_name(target, TRUE)]" : ""
	return "[istype(target, /obj/structure/alien/resin/flower_bud) ? "cutting down a flower bud" : "clearing space vines"][place]"

/// Whether this growth has to be dealt with from a distance
/datum/amas_task/cut_vines/proc/keep_clear_of(atom/growth)
	return amas_growth_has(growth, /datum/spacevine_mutation/explosive)

/datum/amas_task/cut_vines/interaction_spot(atom/thing)
	if(safe_spot_for == thing && !QDELETED(safe_spot) && !(locate(/obj/structure/spacevine) in safe_spot))
		return safe_spot
	if(!keep_clear_of(thing))
		return edge_spot(thing)
	var/obj/item/tool = brain.vine_tool_for(thing, kit || brain.vine_kit())
	if(!amas_vine_tool_is_ranged(tool))
		return null
	var/reach = istype(tool, /obj/item/reagent_containers/spray) ? AMAS_VINE_BLAST_CLEARANCE : AMAS_VINE_SHOT_RANGE - 1
	var/best_distance = INFINITY
	safe_spot = null
	safe_spot_for = thing
	for(var/turf/open/spot in range(reach, thing))
		var/distance = get_dist(spot, thing)
		if(distance < AMAS_VINE_BLAST_CLEARANCE || is_space_or_openspace(spot) || spot.is_blocked_turf(exclude_mobs = TRUE) || (locate(/obj/structure/spacevine) in spot))
			continue
		// One explosive vine going off sets off every explosive vine touching it, so stand clear of all of them
		if(amas_near_explosive_vine(spot))
			continue
		if(!clear_line(spot, thing))
			continue
		var/walk = get_dist(brain.body, spot)
		if(walk < best_distance)
			best_distance = walk
			safe_spot = spot
	return safe_spot

/**
 * The free tile beside a growth to stand on and cut it from, nearest to us, straight beside it before diagonal.
 * Walking at the vine itself left the route planner aiming at a tile it will not path onto, and many trips to the edge
 * of a patch ended in a failed route (soak 6: 79 of them).
 */
/datum/amas_task/cut_vines/proc/edge_spot(atom/growth)
	safe_spot = null
	safe_spot_for = growth
	var/best = INFINITY
	for(var/turf/open/spot in orange(1, growth))
		if(is_space_or_openspace(spot) || spot.is_blocked_turf(exclude_mobs = TRUE) || (locate(/obj/structure/spacevine) in spot) || !spot.Adjacent(growth))
			continue
		var/diagonal = (get_dir(spot, growth) in GLOB.diagonals)
		var/score = get_dist(brain.body, spot) + (diagonal ? 2 : 0)
		// Vines only spread straight out, and aggressive ones lash whoever stands where they grow,
		// so a player cutting them stands off the corner of the patch. We do the same.
		score += amas_aggressive_vines_beside(spot) * 20
		if(score < best)
			best = score
			safe_spot = spot
	return safe_spot

/// Whether a shot or a spray from this tile reaches the growth without hitting anything else first
/datum/amas_task/cut_vines/proc/clear_line(turf/from, atom/growth, mob/living/worker)
	for(var/turf/spot as anything in get_line(from, growth))
		if(spot == from)
			continue
		if(spot.density)
			return FALSE
		for(var/mob/living/bystander in spot)
			if(bystander != worker)
				return FALSE
		for(var/obj/obstacle in spot)
			if(obstacle.density && obstacle != growth)
				return FALSE
	return TRUE

/// Whether killing what lies along this line would set off an explosive vine close enough to hurt us
/datum/amas_task/cut_vines/proc/blast_near_line(turf/from, atom/growth)
	for(var/turf/spot as anything in get_line(from, growth))
		if(get_dist(from, spot) >= AMAS_VINE_BLAST_CLEARANCE)
			break
		for(var/obj/structure/spacevine/vine in spot)
			if(amas_growth_has(vine, /datum/spacevine_mutation/explosive))
				return TRUE
	return FALSE

/datum/amas_task/cut_vines/proc/ready_weapon(obj/item/tool)
	if(!tool)
		return null
	if(!(tool in brain.body.held_items))
		if(iscyborg(brain.body))
			if(!amas_hold_module(brain.body, tool))
				return null
		else if(!brain.free_a_hand() || !brain.body.put_in_hands(tool))
			return null
	var/obj/item/weldingtool/welder = tool
	if(istype(welder) && !welder.isOn())
		welder.switched_on(brain.body)
		if(!welder.isOn())
			return null
	var/obj/item/gun/energy/laser = tool
	if(istype(laser))
		amas_set_gun_mode(laser, TRUE)
	var/obj/item/reagent_containers/spray/sprayer = tool
	if(istype(sprayer) && sprayer.stream_mode)
		sprayer.toggle_stream_mode(brain.body)
	return tool

/datum/amas_task/cut_vines/act_from_range(mob/living/worker)
	var/obj/item/tool = brain.vine_tool_for(target, kit || brain.vine_kit())
	if(!amas_vine_tool_is_ranged(tool))
		return FALSE
	var/obj/item/reagent_containers/spray/sprayer = tool
	var/reach = istype(sprayer) ? sprayer.spray_range : AMAS_VINE_SHOT_RANGE
	var/distance = get_dist(worker, target)
	if(distance > reach || (keep_clear_of(target) && (distance < AMAS_VINE_BLAST_CLEARANCE || amas_near_explosive_vine(get_turf(worker)))) || !(target in view(reach, worker)))
		return FALSE
	var/turf/here = get_turf(worker)
	if(!clear_line(here, target, worker))
		// Standing where we meant to shoot from and still blocked: leave it a while rather than stand here forever
		if(here == safe_spot && safe_spot_for == target)
			note_attempt()
		return FALSE
	if(istype(sprayer) && blast_near_line(here, target))
		return FALSE
	if(!ready_weapon(tool))
		return FALSE
	if(istype(sprayer))
		if(!sprayer.try_spray(target, worker))
			return FALSE
	else
		var/obj/item/gun/gun = tool
		var/obj/item/gun/energy/laser = gun
		if(istype(laser))
			var/obj/item/ammo_casing/energy/shot = laser.ammo_type[laser.select]
			if(!shot?.harmful)
				return FALSE
		if(!gun.try_fire_gun(target, worker))
			return FALSE
	brain.stop_moving()
	note_attempt()
	return TRUE

/// Whether we can hack through this vine on the way to our target, close up with a blade or a welder
/datum/amas_task/cut_vines/proc/can_cut_through(obj/structure/spacevine/vine)
	if(keep_clear_of(vine))
		return FALSE
	var/obj/item/tool = brain.vine_tool_for(vine, kit || brain.vine_kit())
	return tool && !amas_vine_tool_is_ranged(tool)

/// Whether a vine on this step of our route is one we cut on the way, so the route through it is still good
/datum/amas_brain/proc/cuts_through(turf/step)
	var/datum/amas_task/cut_vines/cutting = current_task
	if(!istype(cutting))
		return FALSE
	var/obj/structure/spacevine/vine = locate() in step
	return vine && cutting.can_cut_through(vine)

/// A vine stands in our way: cut it from where we stand, then carry on
/datum/amas_task/cut_vines/proc/cut_into(obj/structure/spacevine/vine)
	target = vine
	attempts = 0
	safe_spot = get_turf(brain.body)
	safe_spot_for = vine

/// Some growths need more than one hit. Leave resistant ones for another crew member.
/datum/amas_task/cut_vines/proc/note_attempt()
	if(!QDELETED(target) && ++attempts >= 8)
		brain.skip_until[REF(target)] = world.time + 30 SECONDS
		target = null

/datum/amas_task/cut_vines/do_job(mob/living/worker)
	var/obj/item/tool = brain.vine_tool_for(target, kit || brain.vine_kit())
	// Ranged tools work from act_from_range. Next to an explosive vine, nothing gets used at all.
	if(!tool || amas_vine_tool_is_ranged(tool) || keep_clear_of(target))
		brain.skip_until[REF(target)] = world.time + 10 SECONDS
		target = null
		return
	if(!ready_weapon(tool))
		return
	worker.face_atom(target)
	tool.melee_attack_chain(worker, target)
	note_attempt()

/datum/amas_task/cut_vines/on_end(mob/living/worker)
	// A welder left burning eats its fuel and can set things alight
	var/mob/living/silicon/robot/unit = worker
	var/list/carried = iscyborg(worker) ? unit.model?.modules : worker?.get_all_contents()
	for(var/obj/item/weldingtool/welder in carried)
		if(welder.isOn())
			welder.switched_off()
	return ..()

/**
 * Walks to somewhere near a recent sighting to look around, when there is no vine we can get at to cut.
 * A patch that gets cut back from the hallway keeps growing in the rooms off it, and a player would go and check.
 * The look itself is survey_vines, which every unit does every few seconds.
 */
/datum/amas_task/sweep_vines
	name = "Checking for space vines"

/datum/amas_task/sweep_vines/get_candidates()
	var/list/spots = list()
	// Look where the patch is growing: known vines at its edge and the newest sightings. Looking around every known vine
	// kept the crew circling the middle of the patch while it grew out of sight (soak with a fixed outbreak: 135 known
	// vines, none of them at the edge, and the patch passing 250).
	var/list/places = list()
	for(var/atom/growth as anything in SSamas.vine_reports)
		if(length(places) >= 20)
			break
		if(isturf(growth.loc) && amas_growth_on_edge(growth))
			places |= growth.loc
	var/seen_count = length(SSamas.vine_spots)
	for(var/i in max(1, seen_count - 9) to seen_count)
		if(i >= 1)
			places |= SSamas.vine_spots[i]
	// Nothing at the edge or seen lately: known vines nobody could get to are worth a look from another side
	if(!length(places))
		for(var/atom/growth as anything in SSamas.vine_reports)
			if(length(places) >= AMAS_VINE_SPOTS_KEPT * 2)
				break
			if(isturf(growth.loc))
				places |= growth.loc
	for(var/turf/seen as anything in shuffle(places))
		if(length(spots) >= 6)
			break
		var/list/around = list()
		for(var/turf/open/spot in range(7, seen))
			if(!is_space_or_openspace(spot) && !spot.is_blocked_turf(exclude_mobs = TRUE) && !(locate(/obj/structure/spacevine) in spot) && get_dist(spot, brain.body) > 3)
				around += spot
		if(length(around))
			spots += pick(around)
	return spots

/datum/amas_task/sweep_vines/needs_job(turf/spot)
	return length(SSamas.vine_reports) || SSamas.vine_outbreak_live()

/datum/amas_task/sweep_vines/describe()
	return "checking for space vines around [target ? get_area_name(target, TRUE) : "nowhere"]"

/datum/amas_task/sweep_vines/do_job(mob/living/worker)
	brain.survey_vines()
	brain.skip_until[REF(target)] = world.time + 2 MINUTES

#undef AMAS_VINE_REPORT_CAP
#undef AMAS_VINE_BLAST_CLEARANCE
#undef AMAS_VINE_THORN_HEALTH
#undef AMAS_VINE_SHOT_RANGE
#undef AMAS_VINE_KEEP_CUTTING_RANGE
#undef AMAS_VINE_SWEEP_TIME
#undef AMAS_VINE_SPOTS_KEPT
#undef AMAS_VINE_PLAYER_FRONT_TIME
#undef AMAS_VINE_PLAYER_REACH
#undef AMAS_VINE_SPREADING
#undef AMAS_VINE_SPREADING_TIME
#undef AMAS_VINE_OVERRUN
