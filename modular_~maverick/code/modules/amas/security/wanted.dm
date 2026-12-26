/**
 * The AMAS wanted system: stars from 0 to 6 for people AMAS security knows broke the law.
 *
 * There are no magic cops. AMAS only knows what was actually seen: by an AMAS officer, by a witness whose radio call
 * got through, or by player security setting a warrant in the records. It knows people by the name their face shows,
 * and by their outfit when the face is hidden. An ID card is only a claim, so it never names a masked suspect.
 *
 * Criminal status and heat are kept apart. Charges go in the security records, so every unit and every player officer
 * sees the same thing. Heat is whether units are chasing someone right now, searching for them, or have lost them.
 * Losing the heat does not drop the charges: the next officer who recognises you arrests you.
 */
/datum/amas_wanted
	/// The name AMAS knows this person by. "Unknown" for someone whose face and ID showed no name.
	var/name
	/// What they wore when last seen, for telling apart people AMAS only knows as Unknown
	var/description
	/// From 0 to 6
	var/stars = 0
	/// Killings charged to this person, which set how high the stars climb
	var/kills = 0
	/// Every charge AMAS laid, newest last
	var/list/charges = list()
	/// The person, once AMAS has laid eyes on them. Whoever AMAS last saw under this name, so it can be the wrong person.
	var/datum/weakref/person_ref
	/// Whoever actually committed the last crime charged here, as seen when it was charged
	var/datum/weakref/culprit_ref
	/// Who carries the stars observers see over their head
	var/datum/weakref/observer_marked_ref
	/// What the observer marker shows now, so it is only rebuilt when that changes
	var/observer_marker_key
	/// The stars observers see over their head
	var/image/observer_marker_image
	/// Where AMAS security last saw them
	var/turf/last_seen_turf
	/// world.time AMAS security last saw them
	var/last_seen_at = 0
	/// Whether units are after them right now. Off once a search runs out.
	var/active = FALSE
	/// Set at six stars: the Justice Enforcer Team is hunting them and nothing calls it off but death or an admin
	var/locked_on = FALSE
	/// Set when a kill squad is sent after them off the station
	var/hunted = FALSE
	/// Set once outside help was called for them, so it is called once
	var/reinforcements_sent = FALSE
	/// Set while they serve a sentence
	var/jailed = FALSE
	/// The brig timer of their cell, if they are in one
	var/datum/weakref/cell_timer_ref
	/// When they were booked into the cell
	var/jailed_at
	/// Set once their cell timer has started. The officer starts it on the way out of the cell, so a stopped timer
	/// before that is a sentence not begun, not one served.
	var/sentence_started = FALSE
	/// When they left the station's levels with stars on, or null while they are aboard
	var/off_station_since
	/// Where they were when the track-down clock last started
	var/turf/off_station_turf
	/// The star icons on their screen
	var/list/atom/movable/screen/amas_wanted_star/star_icons
	/// The client those icons are on
	var/client/shown_to

/datum/amas_wanted/New(new_name, mob/living/person)
	name = new_name
	if(person)
		person_ref = WEAKREF(person)
		description = amas_outfit_description(person)
		if(name == "Unknown")
			id_shown = amas_id_shown(person)

/datum/amas_wanted/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	deltimer(muster_timer)
	muster_timer = null
	hide_stars()
	update_observer_marker(null)
	person_ref = null
	culprit_ref = null
	last_seen_turf = null
	off_station_turf = null
	cell_timer_ref = null
	return ..()

/// The person, or null if AMAS never saw them or they are gone
/datum/amas_wanted/proc/get_person()
	return person_ref?.resolve()

/// Whoever committed the last charged crime, or the person AMAS last saw if no charge named anyone
/datum/amas_wanted/proc/get_culprit()
	return culprit_ref?.resolve() || get_person()

/// The crew record that goes with this name, or null for Unknowns and people without one
/datum/amas_wanted/proc/get_record()
	if(name == "Unknown")
		return null
	return find_record(name)

/**
 * Lays a charge. Stars go up to the crime's level, and violence on top of violence climbs from there.
 * Someone already at three stars or more gets a star for each kill, but more assaults only take them as far as four.
 * The offender is whoever was seen doing it, when anyone was.
 */
/datum/amas_wanted/proc/add_charge(crime, crime_stars, reported_by, mob/living/offender)
	if(SSamas.wanted_frozen)
		return
	if(offender)
		culprit_ref = WEAKREF(offender)
	var/old_stars = stars
	if(crime_stars >= 2 && amas_is_killing_charge(crime))
		// Killings climb by count, not one star each: a handful of murders is not yet a MaxTac job
		kills++
		crime_stars = max(crime_stars, amas_stars_for_kills(kills))
	else if(crime_stars >= 2 && stars >= 3 && active && stars < AMAS_ASSAULT_STARS_MAX)
		stars++
	stars = clamp(max(stars, crime_stars), 0, AMAS_STARS_MAX)
	charges += "[round_timestamp()] [crime] ([reported_by])"
	// Only a record under a name AMAS put a face to. The core files a new one when a camera sees them.
	var/datum/record/crew/record = get_record()
	if(record)
		record.crimes += new /datum/crime(name = crime, details = "Reported by [reported_by].", author = "AMAS")
	// Someone already serving time stays a prisoner on the record. A new charge used to read as security setting them free.
	if(record && !jailed)
		if(stars >= 2)
			set_wanted_status(record, WANTED_ARREST, "AMAS")
		else if(record.wanted_status == WANTED_NONE)
			set_wanted_status(record, WANTED_SUSPECT, "AMAS")
	log_game("AMAS: [name] charged with [crime] by [reported_by], [old_stars] to [stars] stars.")
	SSamas.check_irredeemable(src)
	activate()
	SSamas.on_stars_changed(src, old_stars, from_crime = TRUE)
	if(offender && offender == get_person())
		SSamas.check_stalled_wave(src, crime)
	SSamas.core_paperwork(src, force = TRUE)

/// Sets the stars by hand, for admins. 0 clears them.
/datum/amas_wanted/proc/set_stars(new_stars, reason)
	var/old_stars = stars
	stars = clamp(new_stars, 0, AMAS_STARS_MAX)
	if(!stars)
		clear(reason)
		return
	var/datum/record/crew/record = get_record()
	if(record)
		set_wanted_status(record, stars >= 2 ? WANTED_ARREST : WANTED_SUSPECT, "AMAS")
	charges += "[round_timestamp()] [reason]"
	activate()
	SSamas.on_stars_changed(src, old_stars)

/// Puts units back on the case: from a new charge, or an officer recognising someone with charges
/datum/amas_wanted/proc/activate()
	if(!stars || jailed)
		return
	if(!active)
		active_since = world.time
	active = TRUE
	if(!last_seen_turf)
		var/mob/living/person = get_person()
		if(person)
			last_seen_turf = get_turf(person)
		last_seen_at = world.time
	START_PROCESSING(SSprocessing, src)
	update_stars()
	SSamas.update_banner()

/// An AMAS officer has eyes on them
/datum/amas_wanted/proc/seen(mob/living/person)
	if(person)
		person_ref = WEAKREF(person)
		last_seen_turf = get_turf(person)
		var/new_description = amas_outfit_description(person)
		if(new_description)
			description = new_description
		if(name == "Unknown")
			id_shown = amas_id_shown(person)
	last_seen_at = world.time
	if(!active)
		activate()
		return
	update_stars()

/// Whether units saw them a moment ago, or lost them and are searching
/datum/amas_wanted/proc/in_pursuit()
	return active && world.time - last_seen_at <= AMAS_PURSUIT_MEMORY

/// How long units search before the heat dies down
/datum/amas_wanted/proc/search_time()
	return stars * AMAS_SEARCH_TIME_PER_STAR

/// Whether a person in front of a unit is this one: by name, or by outfit for someone AMAS only knows as Unknown
/datum/amas_wanted/proc/matches(mob/living/person, seen_name)
	// Security booked this body, so it knows who is in that cell whatever they look like now
	if(jailed && person && get_person() == person)
		return TRUE
	// Units who have eyes on them, or a team locked on, keep track of the body in front of them through a change of clothes or name
	if(person && get_person() == person && (in_pursuit() || locked_on || hunted))
		return TRUE
	// The core reads every camera feed, so a suspect it is still looking for is connected to their crimes on camera whatever they wear now
	if(person && active && get_person() == person && !QDELETED(SSamas.ai_core) && amas_camera_on(person))
		return TRUE
	if(seen_name != "Unknown")
		return seen_name == name
	if(name != "Unknown")
		// A hidden face, but we know who wears that outfit
		return get_person() == person && description == amas_outfit_description(person)
	return description && description == amas_outfit_description(person)

/datum/amas_wanted/process(seconds_per_tick)
	var/mob/living/person = get_person()
	if(locked_on || hunted)
		// A target that died, was deleted or a protean beaten back into its suit ends the hunt, so the team goes home
		if(person_ref && QDELETED(person))
			clear("[name] is gone")
			return
		if(person && amas_is_neutralized(person))
			clear("[name] was taken down")
			return
	if(jailed)
		check_sentence()
		return
	// The banner turns to TARGET LOST, then goes away, as the trail goes cold. A lock-on ends with it.
	escape_lock_on()
	SSamas.update_banner()
	check_record()
	if(QDELETED(src) || !stars)
		return
	SSamas.core_paperwork(src)
	check_on_the_run(person)
	if(active && !locked_on && !hunted && world.time - last_seen_at > search_time())
		active = FALSE
		log_game("AMAS: lost [name] ([stars] stars). The search is over, the charges stand.")
		SSamas.update_banner()
	update_stars()
	if(!active && !off_station_since)
		STOP_PROCESSING(SSprocessing, src)

/// Player security clearing the record, or setting them free on parole, ends it
/datum/amas_wanted/proc/check_record()
	var/datum/record/crew/record = get_record()
	if(isnull(record))
		return
	switch(record.wanted_status)
		if(WANTED_NONE, WANTED_DISCHARGED, WANTED_PAROLE)
			clear("security set [name]'s record to [LOWER_TEXT(record.wanted_status)]")

/// A cell sentence ends when the cell timer runs out
/datum/amas_wanted/proc/check_sentence()
	var/obj/machinery/status_display/door_timer/timer = cell_timer_ref?.resolve()
	if(timer?.timing)
		sentence_started = TRUE
		return
	if(timer && !sentence_started)
		if(world.time < jailed_at + AMAS_SENTENCE_START_WINDOW)
			return
		// The officer never got to start it, say it was called away or killed in the cell: start it from the brig controls
		log_game("AMAS: nobody started [timer.name] for [name]. Starting it now.")
		timer.timer_start()
		if(timer.timing)
			sentence_started = TRUE
			return
	if(isnull(timer) && !cell_timer_ref)
		// A permanent sentence only ends when security changes the record
		var/datum/record/crew/record = get_record()
		if(record && record.wanted_status != WANTED_PRISONER)
			release_belongings()
			jailed = FALSE
			clear("security released [name]")
		return
	var/datum/record/crew/record = get_record()
	if(record)
		set_wanted_status(record, WANTED_DISCHARGED, "AMAS")
	release_belongings()
	jailed = FALSE
	SSamas.grant_release(get_person())
	clear("[name] served their sentence")

/**
 * Leaving the station with four stars or more stops the chase, but you are on the run.
 * Stay in one place long enough and the law tracks you down with a kill squad in pods.
 */
/datum/amas_wanted/proc/check_on_the_run(mob/living/person)
	if(isnull(person) || person.stat == DEAD || stars < AMAS_STARS_ON_THE_RUN || hunted)
		off_station_since = null
		return
	var/turf/here = get_turf(person)
	if(isnull(here) || is_station_level(here.z))
		off_station_since = null
		return
	if(isnull(off_station_since) || isnull(off_station_turf) || off_station_turf.z != here.z || get_dist(here, off_station_turf) > AMAS_ON_THE_RUN_MOVE_RANGE)
		off_station_since = world.time
		off_station_turf = here
		return
	if(world.time - off_station_since < SSamas.track_down_time)
		return
	SSamas.send_kill_squad(src, person)

/**
 * Booking puts a face to the charges: an Unknown in a mask gets their real name, and whatever they look like now is what
 * security knows them by. Any other entry under that name is folded into this one.
 */
/datum/amas_wanted/proc/identify(mob/living/person)
	var/seen_name = amas_seen_name(person)
	person_ref = WEAKREF(person)
	description = amas_outfit_description(person) || description
	if(seen_name == "Unknown" || seen_name == name)
		return
	// Only our unfiled charges belong here. A second entry under the visible name already filed its own.
	var/datum/record/crew/record = find_record(seen_name)
	if(name == "Unknown" && record && length(charges))
		for(var/charge in charges)
			record.crimes += new /datum/crime(name = amas_charge_crime(charge), details = "Reported before identification. [charge]", author = "AMAS")
	for(var/datum/amas_wanted/other as anything in SSamas.wanted.Copy())
		if(other == src || other.name != seen_name)
			continue
		stars = max(stars, other.stars)
		charges += other.charges
		culprit_ref ||= other.culprit_ref
		other.clear("folded into [name]'s booking")
	log_game("AMAS: [name] identified as [seen_name].")
	// Clearing the old named entry also cleared its warrant, so restore status after the merge.
	if(name == "Unknown" && record && length(charges))
		set_wanted_status(record, jailed ? WANTED_PRISONER : (stars >= 2 ? WANTED_ARREST : WANTED_SUSPECT), "AMAS")
	name = seen_name
	id_shown = null
	SSamas.core_paperwork(src, force = TRUE)
	if(locked_on)
		SSamas.file_death_warrant(src)

/// Drops every star and the heat, and takes the stars off their screen
/datum/amas_wanted/proc/clear(reason)
	var/old_stars = stars
	stars = 0
	active = FALSE
	hunted = FALSE
	jailed = FALSE
	off_station_since = null
	STOP_PROCESSING(SSprocessing, src)
	hide_stars()
	update_observer_marker(null)
	// The warrant goes with the charges, or the record would put them straight back on the wanted list
	var/datum/record/crew/record = get_record()
	if(record && (record.wanted_status == WANTED_ARREST || record.wanted_status == WANTED_SUSPECT))
		set_wanted_status(record, WANTED_NONE, "AMAS")
	if(reason)
		log_game("AMAS: [name] cleared ([reason]).")
	if(locked_on)
		SSamas.end_lock_on(src, reason)
	SSamas.wanted -= src
	SSamas.on_stars_changed(src, old_stars)
	SSamas.update_banner()
	qdel(src)

/// Puts the right stars on the person's screen: white while security sees them, grey while it searches, flashing as the search runs out, red at six. The wanted music follows them.
/datum/amas_wanted/proc/update_stars()
	var/mob/living/person = get_person()
	update_observer_marker(person)
	var/client/viewer = person?.client
	if(!active || !stars || isnull(viewer) || (amas_in_cuffs(person) && amas_custodian(person)))
		hide_stars()
		return
	if(shown_to != viewer)
		hide_stars()
		shown_to = viewer
		star_icons = list()
		for(var/position in 1 to AMAS_STARS_MAX)
			star_icons += new /atom/movable/screen/amas_wanted_star(null, null, position)
		viewer.screen += star_icons
	var/state = "white"
	var/flashing = FALSE
	if(locked_on)
		state = "red"
	else if(!in_pursuit())
		state = "grey"
		flashing = search_ending()
	for(var/atom/movable/screen/amas_wanted_star/star as anything in star_icons)
		star.show(star.position <= stars ? state : "empty", flashing)
	update_music(viewer)

/// Whether units are about to give up the search, so the stars flash as a warning
/datum/amas_wanted/proc/search_ending()
	if(locked_on || hunted || in_pursuit())
		return FALSE
	return world.time - last_seen_at > search_time() - AMAS_SEARCH_WARNING_TIME

/**
 * Shows observers the stars over the wanted person's head, so ghosts can follow a chase.
 * Only rebuilt when the stars, their colour or the person change.
 */
/datum/amas_wanted/proc/update_observer_marker(mob/living/person)
	var/state = locked_on ? "red" : (active && in_pursuit() ? "white" : "grey")
	var/height = person ? amas_marker_height(person) : 0
	var/new_key = (person && active && stars) ? "[REF(person)]-[stars]-[state]-[height]" : null
	if(new_key == observer_marker_key)
		return
	var/mob/living/old_person = observer_marked_ref?.resolve()
	old_person?.remove_alt_appearance(AMAS_OBSERVER_MARKER_KEY)
	observer_marked_ref = null
	observer_marker_image = null
	observer_marker_key = new_key
	if(isnull(new_key))
		return
	var/image/marker = image(loc = person)
	for(var/position in 1 to stars)
		var/mutable_appearance/star = mutable_appearance('modular_~maverick/icons/hud/amas_wanted.dmi', "star_small_[state]")
		// Half size, in a tight row, so they read as a tag over the name and not a crown on the head
		star.transform = matrix(0.5, 0, 0, 0, 0.5, 0)
		// Each star is 7 pixels wide once halved, so 6 apart leaves them just touching (Aeri: they were spread too far)
		star.pixel_w = (position - 1) * 6 - (stars - 1) * 3
		star.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		marker.add_overlay(star)
	// The star sits in the top half of its icon, so halving it leaves its middle 20 pixels up the icon. This puts the row just over
	// the head and the health bar, not a tile above it (Aeri).
	marker.pixel_z = height
	marker.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | KEEP_APART
	// Never part of what you click on: the stars sit over the person, and must not catch a click meant for them
	marker.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	SET_PLANE_EXPLICIT(marker, ABOVE_GAME_PLANE, person)
	// NONE, so the wanted person does not see the stars over their own head. They have their own on the screen.
	person.add_alt_appearance(/datum/atom_hud/alternate_appearance/basic/observers, AMAS_OBSERVER_MARKER_KEY, marker, NONE)
	observer_marked_ref = WEAKREF(person)
	observer_marker_image = marker

/**
 * How far up the person's tile the stars go, so they sit over the head whatever the body looks like. The stars ignore
 * the person's own scaling, so a tall or short body, or one lying down, needs its own height. Snapshot 74: the stars
 * sat across a tall unit's chest.
 */
/proc/amas_marker_height(mob/living/person)
	var/matrix/shape = person.transform
	// The height a body is drawn at, from its transform: a scaled body scales it, a body lying on its side is short
	var/scale = shape ? sqrt(shape.b ** 2 + shape.e ** 2) : 1
	if(person.body_position == LYING_DOWN)
		return round(4 * scale)
	return round(20 + 32 * (scale - 1))

/datum/amas_wanted/proc/hide_stars()
	stop_music()
	if(shown_to && length(star_icons))
		shown_to.screen -= star_icons
	QDEL_LIST(star_icons)
	star_icons = null
	shown_to = null

/// What someone is wearing, as AMAS describes them when it cannot see a face: "a blue jumpsuit and an armor vest"
/proc/amas_outfit_description(mob/living/person)
	if(!ishuman(person))
		return person?.name
	var/mob/living/carbon/human/human_person = person
	var/list/clothes = list()
	if(human_person.wear_suit)
		clothes += human_person.wear_suit.name
	if(human_person.w_uniform)
		clothes += human_person.w_uniform.name
	if(human_person.head)
		clothes += human_person.head.name
	return length(clothes) ? english_list(clothes) : "no clothes"

/**
 * The name AMAS sees on someone: their face, or Unknown when the face is hidden.
 * Not their ID card, which anyone can take off a body, so a killer wearing the warden's card is not taken for the warden.
 */
/proc/amas_seen_name(mob/living/person)
	if(ishuman(person))
		var/mob/living/carbon/human/human_person = person
		return human_person.get_face_name("Unknown")
	return person.real_name || person.name

/// Whether a person is someone the wanted system deals with at all: a crew member, a player, or an AMAS body
/proc/amas_is_lawful_subject(mob/living/person)
	if(!isliving(person) || amas_is_creature(person))
		return FALSE
	return ishuman(person) || iscyborg(person) || !isnull(person.mind)

/datum/controller/subsystem/amas
	/// Everyone AMAS security has charges on
	var/list/datum/amas_wanted/wanted = list()
	/// Set by an admin: no new charges, and units stop chasing anyone. For combat tests.
	var/wanted_frozen = FALSE
	/// How long someone on the run may stay put before a kill squad comes. Admins can change it.
	var/track_down_time = AMAS_TRACK_DOWN_TIME

/// The wanted entry for a person in front of a unit, or null if AMAS has nothing on them
/datum/controller/subsystem/amas/proc/find_wanted(mob/living/person, seen_name)
	seen_name ||= amas_seen_name(person)
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry.matches(person, seen_name))
			// Tracked by body while their face was hidden: now the face shows, the charges get a name
			if(entry.name == "Unknown" && seen_name != "Unknown" && entry.stars && entry.get_culprit() == person)
				entry.identify(person)
			return entry
	if(seen_name == "Unknown")
		return null
	// The face of someone AMAS has only known by their outfit: the charges get a name
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry.name == "Unknown" && entry.stars && !QDELETED(person) && entry.get_culprit() == person)
			entry.identify(person)
			return entry
	// Player security can set a warrant by hand
	var/datum/record/crew/record = find_record(seen_name)
	if(record?.wanted_status != WANTED_ARREST)
		return null
	var/datum/amas_wanted/entry = new(seen_name, person)
	entry.stars = 2
	entry.charges += "[round_timestamp()] Warrant in the security records"
	wanted += entry
	return entry

/// The wanted entry for a person, made if there is none yet
/datum/controller/subsystem/amas/proc/get_or_make_wanted(mob/living/person)
	var/seen_name = amas_seen_name(person)
	var/datum/amas_wanted/entry = find_wanted(person, seen_name)
	if(entry)
		return entry
	entry = new(seen_name, person)
	wanted += entry
	return entry

/// How many stars AMAS has on someone right now, as far as a unit looking at them can tell
/datum/controller/subsystem/amas/proc/stars_on(mob/living/person)
	var/datum/amas_wanted/entry = find_wanted(person)
	return entry ? entry.stars : 0

/// Called whenever someone's stars change. Sets off outside help and the six-star lock-on.
/datum/controller/subsystem/amas/proc/on_stars_changed(datum/amas_wanted/entry, old_stars, from_crime = FALSE)
	if(QDELETED(entry))
		return
	// Crimes alone never bring MaxTac: it locks on once a response team is lost, when a standing Terran Government team gets fresh violence after its window, or when an admin sets six stars
	if(entry.stars >= AMAS_STARS_LOCK_ON && !entry.locked_on && (!from_crime || entry.response_team_lost))
		lock_on(entry)
	else if(entry.stars >= AMAS_STARS_REINFORCEMENTS && !entry.reinforcements_sent)
		send_reinforcements(entry)
	update_banner()

/// Whether someone is out of the fight for good: dead, or a protean whose mass is spent and who is stuck in its suit
/proc/amas_is_neutralized(mob/living/person)
	if(QDELETED(person) || person.stat == DEAD)
		return TRUE
	if(!iscarbon(person))
		return FALSE
	var/mob/living/carbon/carbon_person = person
	var/obj/item/organ/brain/protean/core = carbon_person.get_organ_slot(ORGAN_SLOT_BRAIN)
	return istype(core) && core.dead

/// The stars a run of killings is worth: four for the first, five from the third, six from the sixth
/proc/amas_stars_for_kills(kills)
	if(kills >= AMAS_KILLS_FOR_SIX_STARS)
		return AMAS_STARS_LOCK_ON
	if(kills >= AMAS_KILLS_FOR_FIVE_STARS)
		return AMAS_STARS_REINFORCEMENTS
	return AMAS_ASSAULT_STARS_MAX

/// Whether a charge is for a killing: a murder, or destroying an AMAS unit
/proc/amas_is_killing_charge(crime)
	return findtext(crime, "Murder") == 1 || findtext(crime, "Destroying") == 1
