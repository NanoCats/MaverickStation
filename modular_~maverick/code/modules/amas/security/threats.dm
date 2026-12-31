/**
 * Threat sightings: some sights put someone on the wanted list at once, several stars deep, with a callout on the radio.
 *
 * A nuclear operative walking down the hall in a red syndicate MODsuit gets "NUKIE in the Bar!" and five stars, without
 * waiting to see them commit a crime. It only counts what an AMAS body actually sees: worn suits and hats, and what is in
 * their hands, belt, back and suit storage. Nothing in bags. Costumes and toy copies do not count.
 *
 * The sighting goes through the same witness rules as any crime: an AMAS officer who sees it calls it at once, anyone else
 * grabs the radio and can be stopped. A sighting only ever raises the stars to its level. It never adds on top.
 *
 * The table is in amas_threat subtypes below, most dangerous first. Change the stars or the callout there.
 */
/datum/amas_threat
	/// What goes on the charge sheet, before " sighted"
	var/name = "Threat"
	/// What gets shouted on the radio, before " in <place>!"
	var/callout = "THREAT"
	/// The wanted level a sighting raises someone to
	var/stars = 3
	/// Worn suits and hats that give it away
	var/list/worn = list()
	/// Weapons and tools that give it away when seen in hand, on the belt, on the back or in suit storage
	var/list/carried = list()
	/// MODsuit themes that give it away when the suit is deployed
	var/list/mod_themes = list()
	/// Look-alikes that do not count: costumes, toys, stealth gear
	var/list/not_these = list()
	/// The alert level the AMAS core calls when this goes out on the radio, if it is running the station. Null for none.
	var/raises_alert
	/// Whether a station ID on the crew manifest explains the MODsuit away: crew can get these suits too (Aeri)
	var/crew_badge_clears_suit = FALSE
	/// Whether the gear alone only reads as contraband: someone in it is called in as this threat only when something else
	/// backs it up, like a weapon out or a hidden face. Boss Rush 145: Aeri looted a syndicate suit, walked about peacefully
	/// and got five stars as a NUKIE.
	var/gear_alone_is_contraband = FALSE

/datum/amas_threat/New()
	worn = typecacheof(worn)
	carried = typecacheof(carried)
	not_these = typecacheof(not_these)

/// What gives this person away as this threat, or null if nothing visible does
/datum/amas_threat/proc/spot(mob/living/carbon/human/person)
	for(var/obj/item/clothing in list(person.wear_suit, person.head))
		if(is_type_in_typecache(clothing, worn) && !is_type_in_typecache(clothing, not_these))
			return clothing
	for(var/obj/item/item as anything in amas_visible_gear(person))
		if(is_type_in_typecache(item, carried) && !is_type_in_typecache(item, not_these) && looks_dangerous(item))
			return item
		var/obj/item/mod/control/suit = item
		if(istype(suit) && is_type_in_list(suit.theme, mod_themes) && amas_mod_on_show(suit, person))
			if(crew_badge_clears_suit && amas_shows_crew_badge(person))
				continue
			return suit
	return null

/**
 * Whether someone wears a station crew ID whose name is on the crew manifest, the way a SecHUD shows it. A red suit with
 * a Security Officer badge and a manifest record reads as crew in odd gear, not a nuclear operative. Their weapons and
 * anything they do still count as usual.
 */
/proc/amas_shows_crew_badge(mob/living/carbon/human/person)
	var/obj/item/card/id/card = person.wear_id?.GetID()
	if(isnull(card) || !length(card.registered_name))
		return FALSE
	var/datum/job/job = amas_card_job(card)
	if(isnull(job) || !(job.job_flags & JOB_CREW_MEMBER))
		return FALSE
	return !isnull(find_record(card.registered_name))

/// The job an ID card's trim is for, whatever title is printed on it, or null for a card with no station job behind it
/proc/amas_card_job(obj/item/card/id/card)
	var/datum/id_trim/job/trim = card?.trim
	if(istype(trim) && istype(trim.job))
		return trim.job
	return SSjob.get_job(card?.get_trim_assignment())

/**
 * Whether a MODsuit shows on its wearer: switched on, or with any piece out. A protean wears their suit as part of
 * their body and often never switches it on, but the syndicate plates still show.
 */
/proc/amas_mod_on_show(obj/item/mod/control/suit, mob/living/carbon/human/person)
	if(suit.active)
		return TRUE
	for(var/obj/item/part as anything in suit.get_parts())
		if(part.loc == person)
			return TRUE
	return FALSE

/// Whether a carried item is out and dangerous: a switched off energy sword looks like a pen-light
/datum/amas_threat/proc/looks_dangerous(obj/item/item)
	if(istype(item, /obj/item/melee/energy))
		return HAS_TRAIT(item, TRAIT_TRANSFORM_ACTIVE)
	return TRUE

/datum/amas_threat/nuclear_operative
	name = "Nuclear operative"
	callout = "NUKIE"
	stars = 5
	raises_alert = SEC_LEVEL_RED
	mod_themes = list(/datum/mod_theme/syndicate, /datum/mod_theme/elite)
	crew_badge_clears_suit = TRUE
	gear_alone_is_contraband = TRUE

/datum/amas_threat/wizard
	name = "Wizard"
	callout = "WIZARD"
	stars = 5
	worn = list(/obj/item/clothing/suit/wizrobe, /obj/item/clothing/head/wizard)
	mod_themes = list(/datum/mod_theme/enchanted)
	not_these = list(/obj/item/clothing/suit/wizrobe/fake, /obj/item/clothing/head/wizard/fake)

/datum/amas_threat/ninja
	name = "Space ninja"
	callout = "NINJA"
	stars = 5
	carried = list(/obj/item/energy_katana)
	mod_themes = list(/datum/mod_theme/ninja)

/datum/amas_threat/cultist
	name = "Cultist"
	callout = "CULTIST"
	stars = 4
	worn = list(/obj/item/clothing/suit/hooded/cultrobes)
	carried = list(/obj/item/melee/cultblade)
	// Heretic robes are cult robes in the code, and the void cloak is meant to go unseen
	not_these = list(/obj/item/clothing/suit/hooded/cultrobes/eldritch, /obj/item/clothing/suit/hooded/cultrobes/void)

/datum/amas_threat/changeling
	name = "Changeling"
	callout = "CHANGELING"
	stars = 4
	worn = list(/obj/item/clothing/suit/armor/changeling, /obj/item/clothing/suit/space/changeling)
	carried = list(/obj/item/melee/arm_blade, /obj/item/gun/magic/tentacle, /obj/item/shield/changeling)
	not_these = list(/obj/item/melee/arm_blade/false, /obj/item/melee/arm_blade/slime)

/datum/amas_threat/nightmare
	name = "Nightmare"
	callout = "NIGHTMARE"
	stars = 4
	carried = list(/obj/item/light_eater)

/datum/amas_threat/abductor
	name = "Abductor"
	callout = "ABDUCTOR"
	stars = 4
	worn = list(/obj/item/clothing/suit/armor/abductor/vest)
	carried = list(/obj/item/melee/baton/abductor)

/datum/amas_threat/heretic
	name = "Heretic"
	callout = "HERETIC"
	stars = 3
	worn = list(/obj/item/clothing/suit/hooded/cultrobes/eldritch)
	carried = list(/obj/item/melee/sickly_blade)
	not_these = list(/obj/item/clothing/suit/hooded/cultrobes/void)

/datum/amas_threat/syndicate
	name = "Syndicate agent"
	callout = "SYNDIE"
	stars = 3
	worn = list(/obj/item/clothing/suit/space/syndicate)
	carried = list(
		/obj/item/gun/ballistic/automatic/c20r,
		/obj/item/gun/ballistic/shotgun/bulldog,
		/obj/item/gun/ballistic/automatic/l6_saw,
		/obj/item/melee/energy/sword/saber,
	)

/// Every kind of threat sighting, most dangerous first
/datum/amas_globals/var/list/threats

/proc/init_amas_threats()
	var/list/threats = list()
	for(var/threat_type in subtypesof(/datum/amas_threat))
		threats += new threat_type
	return sortTim(threats, GLOBAL_PROC_REF(cmp_amas_threat))

/proc/cmp_amas_threat(datum/amas_threat/a, datum/amas_threat/b)
	return b.stars - a.stars

/// The most dangerous threat this person visibly is, or null
/proc/amas_threat_on(mob/living/carbon/human/person)
	if(!istype(person))
		return null
	for(var/datum/amas_threat/threat as anything in GLOB.amas.threats)
		if(threat.spot(person))
			return threat
	return null

/datum/controller/subsystem/amas
	/// world.time of the next look around for threats
	var/next_threat_scan = 0
	/// "person ref|threat name" with the world.time that person may be called in for that threat again
	var/list/threat_callouts = list()
	/// "person ref|threat name" for threats a person was already booked for, so a disarmed prisoner is not called in again
	var/list/threat_pardons = list()
	/// "person ref|threat name" with the world.time someone watching will have taken the threat in
	var/list/threat_noticing = list()
	/// "person ref|threat name" with the world.time it was last looked at, to forget sightings nobody is still looking at
	var/list/threat_noticing_checked = list()
	/// Admin switch for combat tests: sightings register at once and outside help comes without mustering first
	var/instant_response = FALSE

/**
 * Looks for anyone in plain sight of an AMAS body who is obviously a threat. Cheap when nobody is: it only checks
 * gear first, and only looks for witnesses around people whose gear gives them away.
 */
/datum/controller/subsystem/amas/proc/scan_for_threats()
	if(world.time < next_threat_scan)
		return
	next_threat_scan = world.time + AMAS_THREAT_SCAN_INTERVAL
	if(wanted_frozen)
		return
	for(var/key in threat_callouts)
		if(world.time >= threat_callouts[key])
			threat_callouts -= key
	var/scan_started = world.time
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person.stat == DEAD || brain_of(person) || !amas_is_lawful_subject(person) || HAS_TRAIT(person, TRAIT_RESTRAINED))
			continue
		var/datum/amas_threat/threat = amas_threat_on(person)
		if(threat)
			threat_seen(person, threat)
	// A sighting that did not come up this time round was lost from view or the gear came off: it starts over
	for(var/key in threat_noticing_checked)
		if(threat_noticing_checked[key] < scan_started)
			threat_noticing -= key
			threat_noticing_checked -= key

/// Someone in threat gear might have been seen. Raises their stars to the threat's level, with a callout, if a body saw it.
/datum/controller/subsystem/amas/proc/threat_seen(mob/living/carbon/human/person, datum/amas_threat/threat)
	var/key = "[REF(person)]|[threat.name]"
	if(world.time < threat_callouts[key] || threat_pardons[key])
		return FALSE
	var/datum/amas_wanted/entry = find_wanted(person)
	var/crime = "[threat.name] sighted"
	var/crime_stars = threat.stars
	var/callout = threat.callout
	if(threat.gear_alone_is_contraband && !amas_threat_backed_up(person, entry))
		crime = "Carrying syndicate gear"
		crime_stars = AMAS_THREAT_GEAR_ONLY_STARS
		callout = null
	if(entry && (entry.jailed || (entry.active && entry.stars >= crime_stars)))
		return FALSE
	if(!noticed_long_enough(person, key))
		return FALSE
	if(!crime_seen(person, crime, crime_stars, null, callout))
		return FALSE
	threat_callouts[key] = world.time + AMAS_THREAT_CALLOUT_COOLDOWN
	return TRUE

/**
 * Whether someone watching has had a threat in view long enough to take it in. Nobody calls in a nukie the instant a red
 * suit crosses the edge of their sight. The quickest watcher needs its reaction time and a double take, and a warden
 * watching a small camera feed takes longer. Losing sight of them starts it over.
 */
/datum/controller/subsystem/amas/proc/noticed_long_enough(mob/living/person, key)
	var/notice_time = time_to_notice(person)
	if(isnull(notice_time))
		threat_noticing -= key
		threat_noticing_checked -= key
		return FALSE
	if(instant_response)
		threat_noticing -= key
		threat_noticing_checked -= key
		return TRUE
	threat_noticing_checked[key] = world.time
	if(isnull(threat_noticing[key]))
		threat_noticing[key] = world.time + notice_time
		return FALSE
	if(world.time < threat_noticing[key])
		return FALSE
	threat_noticing -= key
	threat_noticing_checked -= key
	return TRUE

/// How long the quickest AMAS body watching someone, in person or on camera, needs to take in what it sees, or null if nobody is watching
/datum/controller/subsystem/amas/proc/time_to_notice(mob/living/person)
	var/quickest
	for(var/datum/amas_brain/brain as anything in witnesses_of(person))
		if(brain.emag_master_ref)
			continue
		var/needed = brain.reaction_time() + AMAS_THREAT_DOUBLE_TAKE
		if(isnull(quickest) || needed < quickest)
			quickest = needed
	var/datum/amas_brain/security/warden/watcher = camera_watcher_of(person)
	if(watcher)
		var/needed = (watcher.reaction_time() + AMAS_THREAT_DOUBLE_TAKE) * AMAS_CAMERA_NOTICE_FACTOR
		if(isnull(quickest) || needed < quickest)
			quickest = needed
	return quickest

/**
 * Whether this person really is what the gear says, or someone who picked it up. Leadership allows officers a little
 * hidden knowledge here (Aeri, Dec 31): someone with no antagonist role at all in a syndicate suit most likely found it in
 * space, so officers pull their punches and book it as contraband. Stars they already earned still count. Whatever they
 * do in it is charged on its own as usual.
 */
/proc/amas_threat_backed_up(mob/living/carbon/human/person, datum/amas_wanted/entry)
	if(entry?.active && entry.stars > 0)
		return TRUE
	return length(person.mind?.antag_datums) > 0

/// Whatever threat someone still shows after booking was dealt with, until they commit a new crime
/datum/controller/subsystem/amas/proc/pardon_threats(mob/living/carbon/human/person)
	for(var/datum/amas_threat/threat as anything in GLOB.amas.threats)
		if(istype(person) && threat.spot(person))
			threat_pardons["[REF(person)]|[threat.name]"] = TRUE

/// A new crime by someone ends any pardon on what they wear
/datum/controller/subsystem/amas/proc/end_threat_pardons(mob/living/person)
	var/prefix = "[REF(person)]|"
	for(var/key in threat_pardons.Copy())
		if(findtext(key, prefix) == 1)
			threat_pardons -= key

/**
 * A threat callout just went out on the security channel. When the threat calls for a higher alert, the AMAS core raises
 * it at once, unless someone changed the alert by hand a moment ago: see request_alert().
 */
/datum/controller/subsystem/amas/proc/threat_called_in(callout, atom/where)
	for(var/datum/amas_threat/threat as anything in GLOB.amas.threats)
		if(threat.callout != callout || isnull(threat.raises_alert))
			continue
		// A sighting is the whole station's problem: the AMAS core raises it now instead of waiting on the heads
		return request_alert(threat.raises_alert, "[LOWER_TEXT(threat.name)] sighted at [AREACOORD(where)]", at_once = TRUE)
	return FALSE

/datum/amas_globals/New()
	. = ..()
	threats = init_amas_threats()
