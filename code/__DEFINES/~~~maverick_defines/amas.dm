// AMAS: Automated Management And Staffing

#define SPECIES_AMAS_AUTOMATON "amas_automaton"

#define AMAS_AUTOMATON_FLAVOR_TEXT "A synthetic member of staff designed by Micron Control Systems to augment staffing shortages in sectors of space where real crew are hard to come by. Dutiful, enthusiastic and typically able to manage the primary function of their assigned task. A bit dim and inflexible, though..."

/// How far an AMAS unit will path to reach a job, in tiles
#define AMAS_MAX_PATH_LENGTH 250
/// How many times an AMAS unit tries to reach a job before it gives up on it
#define AMAS_MAX_PATH_FAILURES 5
/// How long the function an automaton was sent for must stay healthy before the automaton goes home
#define AMAS_RECALL_DELAY (15 MINUTES)
/// How far away a janitor automaton notices a mess, in tiles
#define AMAS_JANITOR_NOTICE_RANGE 12
/// How many lines a brain keeps in its activity log for the control panel
#define AMAS_ACTIVITY_LOG_LENGTH 40
/// How long a body leaves a target alone after an admin cancels its task there
#define AMAS_CANCEL_SKIP_TIME (5 MINUTES)
/// How long after the round starts AMAS checks for vital jobs nobody took, so the roundstart crew has spawned
#define AMAS_ROUNDSTART_STAFFING_DELAY (1 MINUTES)
/// A cyborg below this cell charge looks for a charger when it picks its next job
#define AMAS_RECHARGE_START 30
/// A cyborg below this cell charge drops its work to go charge
#define AMAS_RECHARGE_URGENT 15
/// A charging cyborg gets up once its cell reaches this
#define AMAS_RECHARGE_STOP 95
/// Brute, burn and toxin damage that sends crew in medbay to the front of a medical automaton's queue
#define AMAS_MEDBAY_TREATMENT_DAMAGE 25
/// Brute and burn a medical automaton heals per treatment. Toxins heal at half this.
#define AMAS_TREATMENT_HEAL 15
/// Suffocation a medical automaton clears per treatment for crew in critical condition
#define AMAS_TREATMENT_OXY_HEAL 40
/// How much a treatment slows each bleeding wound
#define AMAS_TREATMENT_BLEED_REDUCTION 1
/// The most automatons an admin can keep in one job from the control panel
#define AMAS_MAX_HEADCOUNT 10

// Where a crate sent off on a MULEbot stands
#define AMAS_DELIVERY_SENT "Sent"
#define AMAS_DELIVERY_STRANDED "Stranded"
#define AMAS_DELIVERY_LEFT "Left for the crew"
