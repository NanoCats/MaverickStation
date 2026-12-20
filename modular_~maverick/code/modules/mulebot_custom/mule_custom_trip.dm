/**
 * One trip a MULEbot makes: what it is for, where it set off from, where it is going, what it carries, when it left
 * and how far it got. Its lines and its status display go by this, so it never reports a trip it did not make: no
 * "back at home base" when it never left, and no failed delivery when nobody gave it one.
 */
/datum/mule_trip
	/// What the trip is for: a MULE_TRIP_ define
	var/purpose
	/// Where it set off from, by name, and the tile
	var/origin
	var/turf/start_turf
	/// Where it is going, by name
	var/destination
	/// What it carries, by name, or null for an empty trip
	var/cargo
	/// When it set off
	var/departed_at
	/// Tiles driven
	var/tiles = 0
	/// Whether it got clear of where it started
	var/left_origin = FALSE
	/// Whether it has told the radio it is stuck on this trip, and where it was then
	var/stuck_announced = FALSE
	var/turf/stuck_turf
	/// "Still stuck" reminders sent
	var/pings = 0

/datum/mule_trip/Destroy()
	start_turf = null
	stuck_turf = null
	return ..()

/// The trip in a few words
/datum/mule_trip/proc/describe()
	var/what = cargo ? "carrying [cargo]" : "empty"
	return "[purpose], [what], from [origin] to [destination || "nowhere set"], [tiles] tiles in [DisplayTimeText(world.time - departed_at)]"

/// Whether the trip had something to do: a load, or a destination someone set
/datum/mule_trip/proc/assigned()
	return !isnull(cargo) || length(destination)

/mob/living/basic/bot/mulebot/custom
	/// The trip under way, or null when idle
	var/datum/mule_trip/trip
	/// The last few trips, as lines, newest last
	var/list/trip_history = list()
	/// Set when someone presses Return Home, so the trip back counts as a recall
	var/recalled = FALSE

/mob/living/basic/bot/mulebot/custom/Destroy()
	QDEL_NULL(trip)
	return ..()

/// Starts the record of a trip
/mob/living/basic/bot/mulebot/custom/proc/begin_trip(purpose, destination)
	QDEL_NULL(trip)
	trip = new
	trip.purpose = purpose
	trip.origin = get_area_name(src, TRUE)
	trip.start_turf = get_turf(src)
	trip.destination = destination
	trip.cargo = load ? "[load]" : null
	trip.departed_at = world.time
	log_transport("[id]: trip started: [trip.describe()]")

/// Ends the record of a trip, with how it went
/mob/living/basic/bot/mulebot/custom/proc/end_trip(outcome)
	if(isnull(trip))
		return
	var/line = "[round_timestamp()] [capitalize(trip.describe())]: [outcome]"
	trip_history += line
	if(length(trip_history) > MULE_TRIP_HISTORY)
		trip_history.Cut(1, 2)
	log_transport("[id]: trip ended: [line]")
	QDEL_NULL(trip)

/// Notes a tile driven
/mob/living/basic/bot/mulebot/custom/proc/note_trip_step()
	if(isnull(trip))
		return
	trip.tiles++
	if(!trip.left_origin && get_dist(src, trip.start_turf) >= MULE_LEFT_DISTANCE)
		trip.left_origin = TRUE

/// Whether a stuck mule has got far enough to say it is moving again
/mob/living/basic/bot/mulebot/custom/proc/trip_freed()
	return trip?.stuck_announced && trip.stuck_turf && get_dist(src, trip.stuck_turf) >= MULE_FREED_DISTANCE

/// A cancelled trip leaves no destination behind, so a later Go never drives an old route
/mob/living/basic/bot/mulebot/custom/proc/clear_stale_destination()
	ai_controller?.set_blackboard_key(BB_MULEBOT_DESTINATION_BEACON, null)

/mob/living/basic/bot/mulebot/custom/turn_off()
	if(trip)
		end_trip("switched off")
		clear_stale_destination()
	return ..()

