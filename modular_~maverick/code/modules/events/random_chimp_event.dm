/**
 * Random Chimp Event, first cut. (Aeri's design)
 *
 * Several monkeys and one gorilla turn up somewhere on the station, and Central Command says only that a random chimp
 * event is in progress. Nobody explains what that means, ever.
 *
 * This is the mildest tier (Chimpcon 5). The other tiers come later. For now nothing schedules it on its own: a roll
 * of 5 on a die of fate starts it, and admins can run it from the event panel.
 */
/datum/round_event_control/random_chimp_event
	name = "Random Chimp Event"
	typepath = /datum/round_event/random_chimp_event
	category = EVENT_CATEGORY_ENTITIES
	description = "Several monkeys and a gorilla appear somewhere on the station. Started by a roll of 5 on a die of fate."
	weight = 0
	max_occurrences = 100
	earliest_start = 0
	alert_observers = TRUE
	track = EVENT_TRACK_MUNDANE
	tags = list(TAG_COMBAT, TAG_CHAOTIC)

/datum/round_event/random_chimp_event
	announce_when = 1
	start_when = 1
	announce_chance = 100
	end_when = 2
	/// Where the apes turn up
	var/turf/landing
	/// How many monkeys come along with the gorilla
	var/monkey_count = 5
	/// The monkeys to pick from, by weight
	var/static/list/monkey_types = list(
		/mob/living/carbon/human/species/monkey/angry = 3,
		/mob/living/carbon/human/species/monkey = 2,
	)
	/// What a monkey might bring to the fight
	var/static/list/monkey_weapons = list(
		/obj/item/crowbar,
		/obj/item/knife/kitchen,
		/obj/item/storage/toolbox/mechanical,
		/obj/item/food/grown/banana,
	)

/datum/round_event/random_chimp_event/setup()
	monkey_count = rand(4, 6)
	landing = get_safe_random_station_turf()

/datum/round_event/random_chimp_event/start()
	if(!landing)
		return
	var/list/spots = list()
	for(var/turf/open/spot in range(2, landing))
		if(!spot.is_blocked_turf(exclude_mobs = TRUE))
			spots += spot
	if(!length(spots))
		spots += landing
	for(var/i in 1 to monkey_count)
		var/turf/spot = pick(spots)
		var/monkey_type = pick_weight(monkey_types)
		var/mob/living/carbon/human/monkey = new monkey_type(spot)
		if(prob(40))
			var/weapon_type = pick(monkey_weapons)
			monkey.put_in_hands(new weapon_type(spot))
		do_smoke(0, null, spot)
	new /mob/living/basic/gorilla(pick(spots))
	playsound(landing, 'sound/music/antag/monkey.ogg', 60, FALSE)
	announce_to_ghosts(landing)

/datum/round_event/random_chimp_event/announce(fake)
	priority_announce("RANDOM CHIMP EVENT IN PROGRESS.", "Chimpcon 5", 'sound/music/antag/monkey.ogg')

/datum/round_event/random_chimp_event/Destroy()
	landing = null
	return ..()
