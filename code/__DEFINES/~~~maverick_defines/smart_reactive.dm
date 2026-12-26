// Smart Reactive, Maverick's event director. See modular_~maverick/code/modules/storyteller/smart_reactive/

// Answers to the "How much do you like fighting?" preference, as stored
#define COMBAT_PREF_DISLIKE "Actively dislike"
#define COMBAT_PREF_AVOID "Prefer to avoid"
#define COMBAT_PREF_NEUTRAL "Neutral"
#define COMBAT_PREF_ENGAGE "Prefer to engage"
#define COMBAT_PREF_CRAVE "I CRAVE BLOOD"

/// How much chaos each answer asks for. Neutral is 1, the plain baseline. A crowd that all dislike fighting asks for none.
#define COMBAT_PREF_APPETITES list(\
	COMBAT_PREF_DISLIKE = 0,\
	COMBAT_PREF_AVOID = 0.4,\
	COMBAT_PREF_NEUTRAL = 1,\
	COMBAT_PREF_ENGAGE = 1.4,\
	COMBAT_PREF_CRAVE = 1.8,\
)

/// Chaos per head of the square root of the headcount. Twenty five people at Neutral with ordinary readiness want about 15.
#define SMART_REACTIVE_TARGET_PER_ROOT_HEAD 3
/// Target kept up while at least one player wants fights, so small threats keep turning up for security even in a peaceful crowd
#define SMART_REACTIVE_FIGHTER_FLOOR 4
/// Largest event the fighter floor is allowed to buy. Moderate sized threats that security can deal with.
#define SMART_REACTIVE_SMALL_THREAT_MAX 5.5
/// Below this appetite the crowd counts as peaceful: only small threats and no antagonists
#define SMART_REACTIVE_PEACEFUL_APPETITE 0.5
/// Share of the target that roundstart antagonists may take
#define SMART_REACTIVE_ROUNDSTART_SHARE 0.7
/// Most roundstart events Smart Reactive buys
#define SMART_REACTIVE_ROUNDSTART_MAX 2
/// Smallest gap worth spending on
#define SMART_REACTIVE_MIN_GAP 2
/// An event fits the wanted size if it is between these shares of it
#define SMART_REACTIVE_WINDOW_LOW 0.6
#define SMART_REACTIVE_WINDOW_HIGH 1.25
/// After an event family (all meteor waves, all anomalies...) is picked, no other event of that family for this long
#define SMART_REACTIVE_FAMILY_COOLDOWN (20 MINUTES)
/// Meteor waves are used sparingly: a longer cooldown and a lower weight
#define SMART_REACTIVE_METEOR_COOLDOWN (45 MINUTES)
#define SMART_REACTIVE_METEOR_WEIGHT 0.4
/// Each pick of a family within this time halves the family's weight
#define SMART_REACTIVE_FAMILY_MEMORY (60 MINUTES)
/// Time between a pick and the event firing, so admins can see and cancel it
#define SMART_REACTIVE_FIRE_DELAY (30 SECONDS)
/// How long after an antagonist event fires before we check whether anyone took it
#define SMART_REACTIVE_ANTAG_CHECK_DELAY (3 MINUTES)
/// How long an antagonist event nobody took is left out of the picks
#define SMART_REACTIVE_DECLINED_TIME (10 MINUTES)
/// Half life of the chaos a fired event is still assumed to cause, before its effects show up in the measurements
#define SMART_REACTIVE_RESIDUAL_HALF_LIFE (10 MINUTES)
/// How long a death keeps counting as chaos
#define SMART_REACTIVE_DEATH_MEMORY (15 MINUTES)
/// Lines kept in the decision log
#define SMART_REACTIVE_LOG_LENGTH 30

// Chaos sizes of one event, by track, before tags
#define SMART_REACTIVE_SIZE_MUNDANE 1
#define SMART_REACTIVE_SIZE_MODERATE 4
#define SMART_REACTIVE_SIZE_MAJOR 10
#define SMART_REACTIVE_SIZE_CREWSET 7
#define SMART_REACTIVE_SIZE_GHOSTSET 8

// What one thing on the station counts for in the chaos meter
#define SMART_REACTIVE_CHAOS_DEATH 3
#define SMART_REACTIVE_CHAOS_CRIT 1.5
#define SMART_REACTIVE_CHAOS_HURT 0.4
#define SMART_REACTIVE_CHAOS_ANTAG 3
#define SMART_REACTIVE_CHAOS_HOSTILE 0.5
#define SMART_REACTIVE_CHAOS_HOSTILE_MAX 8
#define SMART_REACTIVE_CHAOS_BREACH 1
#define SMART_REACTIVE_CHAOS_BREACH_MAX 8
/// Fire counts as one point for this many burning tiles
#define SMART_REACTIVE_FIRE_TILES_PER_POINT 15
#define SMART_REACTIVE_CHAOS_FIRE_MAX 6

/// Weapons with at least this much force count as armed
#define SMART_REACTIVE_ARMED_FORCE 15
/// Armor with at least this melee or bullet rating counts as armored
#define SMART_REACTIVE_ARMORED_RATING 20

/// Where the combat record lives between rounds
#define SMART_REACTIVE_RECORD_FILE "data/maverick/combat_record.json"
/// Each round, older kills and deaths count for this much less
#define SMART_REACTIVE_RECORD_DECAY 0.9
/// The lone operative's weight grows while the disk sits still. Smart Reactive counts at most this much of it.
#define SMART_REACTIVE_LONE_OP_WEIGHT_CAP 30
/// And scales what it counts by this, so even a long neglected disk brings an operative only now and then
#define SMART_REACTIVE_LONE_OP_WEIGHT_FACTOR 0.05
