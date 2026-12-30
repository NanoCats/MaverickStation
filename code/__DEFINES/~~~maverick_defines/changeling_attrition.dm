// Changeling attrition rebalance. This is the only place to tune these numbers.
// Code: modular_~maverick/code/modules/antagonists/changeling/

// Revival fatigue (Reviving Stasis)
/// How long Reviving Stasis takes with no fatigue.
#define LING_STASIS_BASE_DURATION (35 SECONDS)
/// Each stack of revival fatigue multiplies the next stasis length by this. Stacks have no cap.
#define LING_REVIVAL_FATIGUE_MULTIPLIER 1.5
/// Seconds the changeling must spend alive (not dead, not in stasis) to shed one stack of fatigue.
#define LING_REVIVAL_FATIGUE_DECAY_SECONDS 300

// Organic capacitor (both shrieks)
/// Seconds of being alive it takes the capacitor to charge from empty to full.
#define LING_CAPACITOR_CHARGE_SECONDS 60

// Adrenal Surge (after a self revive)
/// How long the surge lasts.
#define LING_ADRENAL_SURGE_DURATION (30 SECONDS)
/// Multiplier on incoming brute and burn damage while the surge lasts. 0.9 is 10% less damage.
#define LING_ADRENAL_SURGE_DAMAGE_MOD 0.9

// Chemicals
/// Chemicals regained per second while alive. TG default is 1.
#define LING_CHEM_RECHARGE_RATE 1.2

// Noxious Cloud
/// Chemical cost of Noxious Cloud. The power desc in noxious_cloud.dm states it too.
#define LING_NOXIOUS_CLOUD_COST 20
/// How far the cloud spreads, in tiles. The wizard smoke spell uses 4.
#define LING_NOXIOUS_CLOUD_RANGE 4
