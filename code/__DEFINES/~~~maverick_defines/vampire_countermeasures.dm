// Vampire countermeasures: rack evidence, the UV lamp and UV exposure. Tuning lives here.

/// Light colour of a lit UV lamp, and the tint on the lamp item.
#define UV_LAMP_COLOUR "#8f7dff"
/// A lit UV fixture reaches this fraction of its current light range.
#define UV_LAMP_REACH_MULT 0.5

/// Seconds of continuous exposure before Fortitude weakens.
#define UV_FORTITUDE_WEAKEN_TIME 3
/// Seconds of continuous exposure before the burn starts.
#define UV_BURN_START_TIME 5
/// Burn per second when the burn starts.
#define UV_BURN_BASE 1
/// Extra burn per second for each second past UV_BURN_START_TIME.
#define UV_BURN_RAMP 0.5
/// Highest burn per second.
#define UV_BURN_MAX 6
/// Exposure lost per second out of the light.
#define UV_EXPOSURE_DECAY 3
/// Fortitude keeps this fraction of its damage reduction while weakened.
#define UV_FORTITUDE_KEPT 0.5

/// Mesmerize lasts this fraction as long on a mindshielded victim.
#define MESMERIZE_MINDSHIELD_MULT 0.3
