// The Emergency Response Roboticist: Central Command's repair specialist for synthetic casualties.

#define JOB_ERT_ROBOTICIST "Robotics Response Officer"

/// The stripe on the roboticist's responsory MODsuit and the colour of its ID trim. Leadership can retune this one value.
#define MAVERICK_COLOR_ROBOTICS_PURPLE "#9c4fd8"

/// The roboticist's role in a relief team and in an assault wave
#define AMAS_RELIEF_ROBOTICIST "ERT Roboticist"

/// What share of the casualties must be synthetic, or organic, for the relief team to bring only roboticists, or only medics
#define AMAS_RELIEF_MAJORITY 0.65
/// How many destroyed AMAS units make a casualty event on their own, and send a dedicated Robotics response
#define AMAS_RELIEF_LOST_UNITS 3
/// How many casualties count as a mass casualty event, which brings both medics and roboticists at full strength
#define AMAS_RELIEF_MASS_CASUALTIES 10
/// Destroyed AMAS units it takes for a five-star ERT to bring a roboticist along
#define AMAS_WAVE_ROBOTICIST_LOSSES 2

/// One pass of field repair: how long it takes, and how much brute or burn it fixes
#define AMAS_ERT_REPAIR_TIME (6 SECONDS)
#define AMAS_ERT_REPAIR_HEAL 15
/// The diagnostic, a wound patched with repair supplies, a cyborg's reboot, and an AMAS controller reflash
#define AMAS_ERT_DIAGNOSE_TIME (3 SECONDS)
#define AMAS_ERT_WOUND_TIME (8 SECONDS)
#define AMAS_ERT_REBOOT_TIME (8 SECONDS)
#define AMAS_ERT_REFLASH_TIME (12 SECONDS)
/// What one weld pass draws from the arc welder's cell, as a share of the cell's capacity
#define AMAS_ERT_WELD_DRAW 0.05
/// Cable used by one wiring pass
#define AMAS_ERT_CABLE_PER_PASS 3
/// Health below which a synthetic is too broken to fix where it lies, and is carried to Robotics or a field bench.
/// A synthetic drops at 0 and is destroyed at HEALTH_THRESHOLD_DEAD, so this is halfway between.
#define AMAS_ERT_SEVERE_HEALTH (HEALTH_THRESHOLD_DEAD / 2)
/// Frame damage at which a working synthetic or cyborg is worth a field repair
#define AMAS_ERT_REPAIR_DAMAGE 40
/// Passes in a row that fix nothing before the roboticist leaves a machine
#define AMAS_ERT_MAX_WASTED 3
/// How long the roboticist leaves a machine it could not finish before trying it again
#define AMAS_ERT_RETRY_TIME (2 MINUTES)
/// How often it may say on the radio that it ran out of a supply
#define AMAS_ERT_SUPPLY_NAG (3 MINUTES)
/// How long after the five-star ERT sets off its roboticist pods in
#define AMAS_WAVE_ROBOTICIST_DELAY (45 SECONDS)

/// How long a casualty event must go on with no fewer down after a relief team was lost before another is sent
#define AMAS_RELIEF_FOLLOWUP (5 MINUTES)
/// Replacement relief teams per casualty event
#define AMAS_RELIEF_MAX_FOLLOWUPS 2

/// Faction colour schemes for response teams' recolourable guns, keys of GLOB.amas_faction_gun_paint
#define AMAS_PAINT_MAXTAC "maxtac"
#define AMAS_PAINT_SOLFED "solfed"
