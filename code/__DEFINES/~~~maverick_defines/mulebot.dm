// Blackboard keys and settings for the custom MULEbot (/mob/living/basic/bot/mulebot/custom)

/// List of turfs from the last successful route plan. Handed to the move loop as its first path.
#define BB_MULE_CUSTOM_PLANNED_PATH "mule_custom_planned_path"

// Delivery fallback rungs, tried in order until one works.
/// The delivery beacon picked for the trip (manual destination, or the beacon inside the goal room)
#define MULE_RUNG_BEACON "beacon"
/// Any free floor tile inside the room where the crate unlocks
#define MULE_RUNG_ROOM "room"
/// A public hallway tile in front of a door into the department
#define MULE_RUNG_DOOR "door"
/// The home beacon
#define MULE_RUNG_HOME "home"

// Failure reasons, used in radio lines.
#define MULE_REASON_BLOCKED "blocked path"
#define MULE_REASON_ACCESS "no access"
#define MULE_REASON_NO_DROP "no free drop spot"
#define MULE_REASON_POWER "low power"
#define MULE_REASON_LOST "lost (no route)"
#define MULE_REASON_CRATE "crate missing"

// Dialogue categories. See mule_custom_dialogue.dm
#define MULE_LINE_DISPATCH "dispatch"
#define MULE_LINE_AUTO_DELIVER "auto_deliver"
#define MULE_LINE_ARRIVED "arrived"
#define MULE_LINE_ROOM_DROP "room_drop"
#define MULE_LINE_DOOR_DROP "door_drop"
#define MULE_LINE_STUCK "stuck"
#define MULE_LINE_STILL_STUCK "still_stuck"
#define MULE_LINE_GIVE_UP "give_up"
#define MULE_LINE_HOME "home"
#define MULE_LINE_BUMP "bump"
#define MULE_LINE_BUMP_RARE "bump_rare"
#define MULE_LINE_FREED "freed"
#define MULE_LINE_SENT_HOME "sent_home"
#define MULE_LINE_LOW_POWER "low_power"
#define MULE_LINE_LOW_POWER_HOME "low_power_home"
#define MULE_LINE_HACKED "hacked"

/// Cell percent where the mule warns about its battery
#define MULE_LOW_POWER_WARN 30
/// Cell percent where the mule gives up on a delivery and goes home
#define MULE_LOW_POWER_RETURN 15

// What a MULEbot trip is for
#define MULE_TRIP_DELIVERY "delivery"
#define MULE_TRIP_AUTO_DELIVERY "auto delivery"
#define MULE_TRIP_EMPTY "empty run"
#define MULE_TRIP_HOME "return home"
#define MULE_TRIP_RECALL "recall"

/// How many tiles from where it started a MULEbot has to get before it counts as having left
#define MULE_LEFT_DISTANCE 2
/// How far a stuck MULEbot has to get before it says it is moving again
#define MULE_FREED_DISTANCE 3
/// How many "still stuck" reminders one trip may send
#define MULE_MAX_PINGS 3
/// How many finished trips a MULEbot remembers
#define MULE_TRIP_HISTORY 5
