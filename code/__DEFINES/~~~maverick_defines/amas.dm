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
/// Health a revived body is left at, halfway between crit and death, the same as a defibrillator
#define AMAS_REVIVE_HEALTH ((HEALTH_THRESHOLD_CRIT + HEALTH_THRESHOLD_DEAD) * 0.5)
/// Ore a mining unit carries before it heads home to deposit it
#define AMAS_MINER_LOAD 30
/// How far from the lavaland mining dock a mining unit digs, in tiles
#define AMAS_MINER_RANGE 20
/// How long a mining unit takes to drill through one rock
#define AMAS_MINER_DIG_TIME (4 SECONDS)
/// A mining unit needs this much cell charge before it sets out for lavaland
#define AMAS_MINER_START_CHARGE 60
/// A mining unit on lavaland heads home once its cell drops below this
#define AMAS_MINER_RETURN_CHARGE 35
/// The longest a mining unit stays on lavaland in one trip
#define AMAS_MINER_TRIP_TIME (15 MINUTES)
/// How far a mining unit watches for fauna that means it harm, in tiles
#define AMAS_MINER_WATCH_RANGE 7
/// How close a threat must be before a mining unit shoots at it. A kinetic blast only travels three tiles.
#define AMAS_MINER_FIRE_RANGE 3
/// A mining unit backs away from a threat this close while its accelerator recharges
#define AMAS_MINER_BACKOFF_RANGE 2
/// How far a mining unit looks for a safer tile to back off to
#define AMAS_MINER_RETREAT_RANGE 5
/// A mining unit leaves rock this close to live fauna alone
#define AMAS_MINER_FAUNA_BUFFER 4
/// How long a mining unit remembers a creature that hit it
#define AMAS_MINER_GRUDGE_TIME (30 SECONDS)
/// A mining unit heads home once its health drops below this share of its maximum
#define AMAS_MINER_RETURN_HEALTH 0.7
/// How far the paramedic automaton can spot someone without its crew monitor
#define AMAS_PARAMEDIC_SIGHT_RANGE 7
/// Percent chance a paramedic automaton's patrol goes anywhere on the station instead of the halls and medbay
#define AMAS_PARAMEDIC_WIDE_PATROL_CHANCE 35
/// Damage a machine needs before the roboticist automaton bothers repairing it
#define AMAS_REPAIR_DAMAGE 10
/// Brute and burn a roboticist automaton repairs per pass, like a welder and a cable coil
#define AMAS_REPAIR_HEAL 20
/// How long one repair pass takes
#define AMAS_REPAIR_TIME (5 SECONDS)
/// How long a botanist automaton takes to water, feed and weed one tray
#define AMAS_BOTANY_TEND_TIME (3 SECONDS)
/// How long a botanist automaton takes to harvest, clear or plant one tray
#define AMAS_BOTANY_WORK_TIME (2 SECONDS)
/// Water below this share of a tray's tank gets the tray watered
#define AMAS_BOTANY_WATER_SHARE 0.4
/// Nutrients below this share of a tray's tank gets the tray fed
#define AMAS_BOTANY_NUTRIENT_SHARE 0.25
/// Weeds or pests at this level or above get pulled or sprayed
#define AMAS_BOTANY_PEST_LEVEL 4
/// How much of a crop one growing tray is counted as bringing in
#define AMAS_BOTANY_EXPECTED_YIELD 3
/// Extra stock of a crop the kitchen asked for by name
#define AMAS_BOTANY_REQUEST_AMOUNT 5
/// How long a request from the kitchen stays on the botanist's list
#define AMAS_BOTANY_REQUEST_TIME (20 MINUTES)
/// Seeds of each crop a botanist automaton keeps back from its harvests for replanting
#define AMAS_BOTANY_KEEP_SEEDS 2
/// Produce a botanist automaton carries before it takes it to the kitchen even with trays still to see to
#define AMAS_BOTANY_FULL_BAG 15
