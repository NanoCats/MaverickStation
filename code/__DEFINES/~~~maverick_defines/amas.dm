// AMAS: Automated Management And Staffing

#define SPECIES_AMAS_AUTOMATON "amas_automaton"

#define AMAS_AUTOMATON_FLAVOR_TEXT "A synthetic member of staff designed by Micron Control Systems to augment staffing shortages in sectors of space where real crew are hard to come by. Dutiful, enthusiastic and typically able to manage the primary function of their assigned task. A bit dim and inflexible, though..."

/// How far an AMAS unit will path to reach a job, in tiles
#define AMAS_MAX_PATH_LENGTH 250
/// Longest path, in steps, a unit plans to reach the evacuation shuttle, which can be across the whole station
#define AMAS_EVAC_PATH_LENGTH 600
/// While the evacuation shuttle waits, a unit cut off from every route tries again this soon
#define AMAS_EVAC_STRANDED_RETRY (5 SECONDS)
/// How long before the evacuation shuttle lands that the crew start making their way to departures
#define AMAS_EVAC_GATHER_TIME (90 SECONDS)
/// How many times an AMAS unit tries to reach a job before it gives up on it
#define AMAS_MAX_PATH_FAILURES 5
/// How long a unit leaves a target alone after giving up on it the first time. Each give up on the same target doubles it.
#define AMAS_GIVE_UP_BACKOFF (30 SECONDS)
/// The longest a unit leaves a target alone before trying again
#define AMAS_GIVE_UP_BACKOFF_MAX (10 MINUTES)
/// Give ups in a row, with nothing finished between, before a unit counts itself cut off and waits
#define AMAS_STRANDED_GIVE_UPS 4
/// The same job finished on the same target this many times within AMAS_REPEAT_JOB_WINDOW counts as doing nothing
#define AMAS_REPEAT_JOB_LIMIT 3
#define AMAS_REPEAT_JOB_WINDOW (1 MINUTES)
/// Shots and blows a unit spends on one creature before deciding its weapons cannot put it down
#define AMAS_CULL_ATTACK_BUDGET 40
/// How long a unit leaves such a creature alone
#define AMAS_CULL_GIVE_UP_TIME (5 MINUTES)
/// The same activity line again within this long is counted, not written again
#define AMAS_LOG_REPEAT_WINDOW (1 MINUTES)
/// How long the function an automaton was sent for must stay healthy before the automaton goes home
#define AMAS_RECALL_DELAY (15 MINUTES)
/// How far away a janitor automaton notices a mess, in tiles
#define AMAS_JANITOR_NOTICE_RANGE 12
/// How far away an engineer spots a cable a mouse chewed through, in tiles
#define AMAS_CHEWED_CABLE_SIGHT 7
/// Loose cable this short by a splice is a chewed off scrap, not someone's coil
#define AMAS_CABLE_SCRAP_LENGTH 3
/// How far a janitor sees litter and messes outside the room it is cleaning
#define AMAS_JANITOR_SIGHT 7
/// How long a room cleaned by a janitor waits before it is due another visit
#define AMAS_JANITOR_ROOM_REST (10 MINUTES)
/// A bottle or can with no more than this much left in it is litter
#define AMAS_LITTER_DREGS 10
/// How many lines a brain keeps in its activity log for the control panel
#define AMAS_ACTIVITY_LOG_LENGTH 40
/// How long a body leaves a target alone after an admin cancels its task there
#define AMAS_CANCEL_SKIP_TIME (5 MINUTES)
/// How long after the round starts AMAS checks for vital jobs nobody took. The crew has spawned by then, so this is just a moment.
#define AMAS_ROUNDSTART_STAFFING_DELAY (1 SECONDS)
/// How long AMAS stays out of a department that has players in it at the start of the round, so they get the first go at the work
#define AMAS_PLAYER_HEAD_START (10 MINUTES)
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
/// Stopping a patient's bleeding before moving them: how long each go takes, how much it closes, and how many goes
#define AMAS_STAUNCH_TIME (3 SECONDS)
#define AMAS_STAUNCH_AMOUNT 2
#define AMAS_STAUNCH_TRIES 4
/// Triage: how many tiles of extra walk a patient near death, or bleeding, is worth
#define AMAS_TRIAGE_GRAVE_BONUS 20
#define AMAS_TRIAGE_BLEEDING_BONUS 10
/// The most automatons an admin can keep in one job from the control panel
#define AMAS_MAX_HEADCOUNT 10

// Where a crate sent off on a MULEbot stands
#define AMAS_DELIVERY_SENT "Sent"
#define AMAS_DELIVERY_STRANDED "Stranded"
#define AMAS_DELIVERY_LEFT "Left for the crew"
/// The most cyborgs of one model an admin can have AMAS keep
#define AMAS_MAX_UNIT_HEADCOUNT 20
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
/// How close lavaland fauna has to come before a mining unit goes after it, in tiles
#define AMAS_MINER_HUNT_RANGE 6
/// A mining unit leaves rock this close to another miner, or to the rock that miner is on, so two never share a tunnel
#define AMAS_MINER_SPACING 3
/// Percent chance that drilling plain rock turns up some ore anyway (Aeri: strip mining pays a little as it goes)
#define AMAS_MINER_ORE_CHANCE 10
/// A mining unit that came home hurt or found nothing to dig waits this long before it sets out again
#define AMAS_MINER_TRIP_COOLDOWN (5 MINUTES)
/// How long a mining unit remembers a creature that hit it
#define AMAS_MINER_GRUDGE_TIME (30 SECONDS)
/// A mining unit heads home once its health drops below this share of its maximum
#define AMAS_MINER_RETURN_HEALTH 0.7
/// How many steps from the outpost dock the mining frontier reaches. Keeps the walk home short enough for a damaged or drained miner.
#define AMAS_MINER_FRONTIER_STEPS 60
/// The most floor tiles the mining frontier keeps track of, so the spread over open plains stays cheap
#define AMAS_MINER_FRONTIER_TILES 6000
/// How often the mining frontier is worked out from scratch, to catch rock dug or floor built by anyone else
#define AMAS_MINER_FRONTIER_REFRESH (10 MINUTES)
/// How many steps further a miner walks for rock with ore showing over plain rock
#define AMAS_MINER_ORE_PREFERENCE 8
/// How long fitting a new refactory into a downed protean's suit takes
#define AMAS_RECORE_TIME (10 SECONDS)
/// How long AMAS waits before looking for a refactory again after finding none
#define AMAS_RECORE_RETRY_TIME (2 MINUTES)
/// A security body below this share of its health goes to the brig infirmary while a brig physician is on duty
#define AMAS_SEC_REPORT_HEALTH 0.6
/// A security body waiting in the brig infirmary goes back to work once it is back to this share of its health
#define AMAS_SEC_REPAIRED_HEALTH 0.95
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
/// How long a roboticist's diagnostic takes before the repairs start
#define AMAS_REPAIR_DIAGNOSE_TIME (3 SECONDS)
/// How long a roboticist takes to reboot a repaired machine
#define AMAS_REPAIR_REBOOT_TIME (4 SECONDS)
/// Reboots a roboticist tries on one machine before leaving it for crew
#define AMAS_REPAIR_MAX_REBOOTS 2
/// Welds or rewires in a row that fix nothing before a roboticist leaves a machine as fixed as it gets
#define AMAS_REPAIR_MAX_WASTED 2
/// How long a burning AMAS unit waits before trying to stop, drop and roll again after a roll fails or ends
#define AMAS_FIRE_ROLL_RETRY (3 SECONDS)
/// How far a roboticist looks for a loose defibrillator
#define AMAS_REPAIR_DEFIB_SEARCH_RANGE 30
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
/// Free room a plant bag needs before a ripe tray gets picked, so a whole harvest fits
#define AMAS_BOTANY_HARVEST_ROOM 10

// AMAS wanted system and security units

/// The most stars anyone can have
#define AMAS_STARS_MAX 6
/// Repeated assaults on top of a violent record climb no higher than this. Only kills take someone past it.
#define AMAS_ASSAULT_STARS_MAX 4
/// Killings it takes for five stars and the SWAT pair
#define AMAS_KILLS_FOR_FIVE_STARS 3
/// Killings it takes for six stars. MaxTac still waits for a response team to be lost.
#define AMAS_KILLS_FOR_SIX_STARS 6
/// Stars at which AMAS security may use lethal force
#define AMAS_STARS_LETHAL 4
/// Stars at which AMAS calls in outside help
#define AMAS_STARS_REINFORCEMENTS 5
/// Stars at which the Justice Enforcer Team locks on
#define AMAS_STARS_LOCK_ON 6
/// Stars at which leaving the station only puts you on the run
#define AMAS_STARS_ON_THE_RUN 4
/// How far AMAS bodies see a crime from
#define AMAS_WITNESS_RANGE 7
/// How long a witness takes to radio in a crime
#define AMAS_WITNESS_CALL_TIME (6 SECONDS)
/// How many frames the witness call icon has, past the empty one
#define AMAS_WITNESS_CALL_FRAMES 8
/// Someone seen by security this recently is in pursuit. Past that, units are searching.
#define AMAS_PURSUIT_MEMORY (5 SECONDS)
/// How long units search for someone they lost, per star
#define AMAS_SEARCH_TIME_PER_STAR (40 SECONDS)
/// The stars flash for this long before units give up a search
#define AMAS_SEARCH_WARNING_TIME (15 SECONDS)
/// Hits on the same person within this window count as an attack, not an accident
#define AMAS_ASSAULT_WINDOW (20 SECONDS)
/// Someone hit by their victim this recently was defending themselves
#define AMAS_SELF_DEFENSE_WINDOW (30 SECONDS)
/// A weapon with at least this much force makes one hit severe
#define AMAS_SEVERE_FORCE 18
/// Grievance points at which a unit warns firmly
#define AMAS_GRIEVANCE_FIRM 1.5
/// Grievance points at which a unit turns hostile
#define AMAS_GRIEVANCE_HOSTILE 3
/// How long a unit's route steers around a tile someone was blocking
#define AMAS_AVOID_TIME (8 SECONDS)
/// Damage in one hit that counts as one grievance point
#define AMAS_GRIEVANCE_DAMAGE_PER_POINT 15
/// How much more a hit counts when the attacker was right next to us and plainly meant it
#define AMAS_GRIEVANCE_POINT_BLANK 1.5
/// Damage taken this long before a hit is reported counts as that hit's damage
#define AMAS_HIT_DAMAGE_WINDOW (0.5 SECONDS)
/// How long it takes one grievance point to fade during peace
#define AMAS_GRIEVANCE_DECAY (45 SECONDS)
/// How long a unit stays hostile after the last hit
#define AMAS_HOSTILE_TIME (2 MINUTES)
/// Below this share of its health a unit goes to Robotics once the fight is over
#define AMAS_SEEK_REPAIR_HEALTH 0.5
/// A humanoid unit, which cannot weld its own frame, goes for repairs below this fraction of its health
#define AMAS_SEEK_REPAIR_HEALTH_HUMANOID 0.75
/// A unit waiting in Robotics goes back to work at this share of its health
#define AMAS_REPAIRED_HEALTH 0.95
/// How often a unit looks at its own damage
#define AMAS_REPAIR_CHECK_TIME (10 SECONDS)
/// Below this share of its health, a unit pulls out of a fight to get fixed
#define AMAS_RETREAT_HEALTH 0.3
/// A unit that is not security stands its ground against someone hitting it up close while above this share of its health
#define AMAS_FIGHT_BACK_HEALTH 0.5
/// How recently someone must have hit a unit for it to fight back instead of getting away
#define AMAS_FIGHT_BACK_WINDOW (6 SECONDS)
/// The least force an item needs for a unit to grab it as a weapon
#define AMAS_FIGHT_BACK_MIN_FORCE 5
/// How long a unit waits in Robotics for a repair that never comes
#define AMAS_REPAIR_WAIT_LIMIT (5 MINUTES)
/// How long a walking body stays on one turf before it works out what is in its way
#define AMAS_STUCK_TIME (3 SECONDS)
/// How long an AMAS factory takes between one automatic build and the next, so units roll out one at a time
#define AMAS_FACTORY_BUILD_GAP (30 SECONDS)
/// How often a body looks at its department's order console
#define AMAS_ORDER_CHECK_TIME (1 MINUTES)
/// How long a body remembers something knocked out of its hands, to go back for it
#define AMAS_KNOCKED_LOOSE_MEMORY (30 SECONDS)
/// How far a body goes to pick up something knocked out of its hands
#define AMAS_KNOCKED_LOOSE_RANGE 4
/// How far a unit looks for clothes and gear taken off it, to put them back on
#define AMAS_REGEAR_RANGE 5
/// How long after the last thing was taken off a unit it waits before dressing again, so it does not grab clothes mid-job
#define AMAS_REGEAR_DELAY (5 SECONDS)
/// How long someone has to put an unpermitted weapon away after a warning
#define AMAS_WEAPON_WARN_TIME (10 SECONDS)
/// How long before the same unit warns the same person about a weapon again
#define AMAS_WEAPON_WARN_COOLDOWN (3 MINUTES)
/// Brig time per star for a cell sentence
#define AMAS_BRIG_TIME_PER_STAR (2 MINUTES)
/// How long an emagged AMAS cyborg serves whoever emagged it before it shuts down
#define AMAS_EMAG_LOYALTY_TIME (5 MINUTES)
/// How long the green ALL CLEAR banner stays up
#define AMAS_ALL_CLEAR_TIME (30 SECONDS)
/// Default for how long someone on the run may stay in one place before the law tracks them down
#define AMAS_TRACK_DOWN_TIME (10 MINUTES)
/// How far someone on the run has to move to reset the track-down clock
#define AMAS_ON_THE_RUN_MOVE_RANGE 15
/// Justice Enforcers sent when someone gets six stars
#define AMAS_ENFORCER_TEAM_SIZE 4
/// Justice Enforcers sent to track down someone on the run
#define AMAS_KILL_SQUAD_SIZE 2
/// Officers sent as outside help at five stars
#define AMAS_REINFORCEMENT_COUNT 2
/// The access a strike team carries for the doors of its own strike shuttle, and nothing else
#define AMAS_STRIKE_SHUTTLE_ACCESS "amas_strike_shuttle"

/// MaxTac squad roles for AMAS enforcers. Each picks its kit and how it fights, and starts its name: "Mantis Ramirez".
#define AMAS_MAXTAC_COMMANDER "Commander"
#define AMAS_MAXTAC_MANTIS "Mantis"
#define AMAS_MAXTAC_HEAVY "Heavy"
#define AMAS_MAXTAC_MEDIC "Medic"
#define AMAS_MAXTAC_SNIPER "Sniper"
#define AMAS_MAXTAC_ASSAULT "Assault"
/// The roles of a six star squad, handed out in order and repeated if the squad is bigger
#define AMAS_MAXTAC_SQUAD_ROLES list(AMAS_MAXTAC_COMMANDER, AMAS_MAXTAC_MANTIS, AMAS_MAXTAC_HEAVY, AMAS_MAXTAC_MEDIC, AMAS_MAXTAC_SNIPER, AMAS_MAXTAC_ASSAULT)

/// Assault waves: which rung of the escalation ladder a wanted person has reached
#define AMAS_WAVE_NONE 0
/// Two station officer automatons in SWAT gear, at five stars
#define AMAS_WAVE_OFFICERS 1
/// A Central Command Emergency Response Team, once the officers are down
#define AMAS_WAVE_RESPONSE 2
/// Terran Government Marshals and SWAT, answering the distress call once the ERT is down
#define AMAS_WAVE_SOLGOV 3
/// The Justice Enforcer Team, MaxTac, at six stars
#define AMAS_WAVE_MAXTAC 4
/// The Deathsquad, once a MaxTac team is down, if the round still allows one
#define AMAS_WAVE_DEATHSQUAD 5

/// Roles in the assault waves. Each has a kit in GLOB.amas.wave_kits.
#define AMAS_WAVE_ERT_LEAD "ERT Commander"
#define AMAS_WAVE_ERT_OFFICER "ERT Officer"
#define AMAS_WAVE_MARSHAL "Marshal"
#define AMAS_WAVE_SWAT "SWAT"
#define AMAS_WAVE_COMMANDO "Commando"
/// How many come in a response team or a Deathsquad
#define AMAS_WAVE_TEAM_SIZE 4
/// How long a wave gets on the ground before fresh violence can send the next rung past it
#define AMAS_WAVE_RESPONSE_WINDOW (2 MINUTES)
/// How hurt a squadmate has to be, as a share of their health, before the medic patches them up
#define AMAS_MAXTAC_HEAL_BELOW 0.6
/// How long a dismissed squad waits for its extraction pod before slipping away when nobody is looking
#define AMAS_EXTRACTION_TIMEOUT (1 MINUTES)

/// The key of the stars observers see over a wanted person's head
#define AMAS_OBSERVER_MARKER_KEY "amas_wanted_marker"
/// How many tiles wide the security banner is, from the right edge of the screen
#define AMAS_BANNER_TILES 8
/// How many characters of the banner's scrolling words fit on it at once
#define AMAS_BANNER_CHARACTERS 44
/// How often the banner's words move one character along
#define AMAS_BANNER_SCROLL_DELAY (0.2 SECONDS)

/// Public safety banners
#define AMAS_BANNER_NONE null
#define AMAS_BANNER_ASSAULT "assault"
#define AMAS_BANNER_LOCKED_ON "locked_on"
#define AMAS_BANNER_ALL_CLEAR "all_clear"
#define AMAS_BANNER_TARGET_LOST "target_lost"
/// How long nobody has seen the target before the banner reads TARGET LOST
#define AMAS_BANNER_LOST_AFTER (20 SECONDS)
/// How long nobody has seen the target before the banner goes away altogether. Seen again, it comes back.
#define AMAS_BANNER_GONE_AFTER (2 MINUTES)

/// From /mob/living/silicon/robot/emag_act() when an emag subverts the unit: (mob/user)
#define COMSIG_AMAS_UNIT_EMAGGED "amas_unit_emagged"

/// How often a warden at its post reads the crew monitor
#define AMAS_WARDEN_SCAN_INTERVAL (5 SECONDS)
/// How long the warden keeps trying to send someone to an incident before it drops it
#define AMAS_INCIDENT_TIME (3 MINUTES)
/// How long before the warden takes another radio call from the same person
#define AMAS_WARDEN_CALLER_COOLDOWN (20 SECONDS)
/// How many spots an officer checks around a reported incident
#define AMAS_RESPOND_SWEEPS 3
/// How far a medic looks for a hurt caller once it reaches the spot they reported
#define AMAS_RESPOND_LOOK_RANGE 5

/// What a crew monitor shows of someone's vitals
#define AMAS_SENSOR_ALIVE "alive"
#define AMAS_SENSOR_CRITICAL "critical"
#define AMAS_SENSOR_DEAD "dead"

/// Kinds of incident dispatch sends people to: the warden for officers, medics for each other
#define AMAS_INCIDENT_MEDICAL "medical"
#define AMAS_INCIDENT_BODY "body"
#define AMAS_INCIDENT_VIOLENCE "violence"
#define AMAS_INCIDENT_CALL_FOR_MEDIC "call for a medic"

/// Wanted music tiers, quietest first: one or two stars, three or four, five, and locked on at six
#define AMAS_MUSIC_LOW "low"
#define AMAS_MUSIC_MID "mid"
#define AMAS_MUSIC_HIGH "high"
#define AMAS_MUSIC_LOCKON "lockon"
/// A server's own wanted music goes here, named for its tier (low.ogg, mid_2.ogg, a high/ folder and so on), in place of the shipped loops
#define AMAS_WANTED_MUSIC_FOLDER "config/maverick/wanted_music/"
/// How loud the wanted music plays, as a percentage of the player's alert music volume. Matches ALERT_MUSIC_VOLUME.
#define AMAS_WANTED_MUSIC_VOLUME 35
/// How long the old tier's music takes to fade out when the tier changes
#define AMAS_MUSIC_FADE_TIME (0.5 SECONDS)
/// How many volume steps that fade takes
#define AMAS_MUSIC_FADE_STEPS 5

/// How often AMAS bodies look around for obvious threats, like a nuclear operative in full gear
#define AMAS_THREAT_SCAN_INTERVAL (3 SECONDS)
/// How long before the same person is called in again for the same kind of threat
#define AMAS_THREAT_CALLOUT_COOLDOWN (2 MINUTES)
/// How long before the same monster is called in on the radio again
#define AMAS_MONSTER_CALLOUT_COOLDOWN (1 MINUTES)
/// How long before a body screams at a monster again
#define AMAS_MONSTER_SCREAM_COOLDOWN (20 SECONDS)
/// The double take on top of a unit's reaction time before an obvious threat in view sinks in
/// How long before a unit calls out the same job on its radio again
#define AMAS_CALLOUT_REPEAT (5 MINUTES)
#define AMAS_THREAT_DOUBLE_TAKE (2 SECONDS)
/// How many times longer it takes to take in a threat on a camera feed than in person
#define AMAS_CAMERA_NOTICE_FACTOR 2
/// Shortest and longest time outside help takes to gear up and set off after it is called, five star officers
#define AMAS_MUSTER_REINFORCEMENTS_MIN (40 SECONDS)
#define AMAS_MUSTER_REINFORCEMENTS_MAX (80 SECONDS)
/// The same for a six star Justice Enforcer Team
#define AMAS_MUSTER_ENFORCERS_MIN (60 SECONDS)
#define AMAS_MUSTER_ENFORCERS_MAX (2 MINUTES)

/// Armory shelf categories the warden sorts into
#define AMAS_ARMORY_WEAPONS "weapons"
#define AMAS_ARMORY_AMMO "ammo"
#define AMAS_ARMORY_ARMOR "armor"
#define AMAS_ARMORY_TACTICAL "tactical gear"
/// How many items the warden puts on one rack or table before using the next
#define AMAS_ARMORY_SHELF_SPACE 6
/// How often the warden looks over the armory for things out of place
#define AMAS_ARMORY_CHECK_INTERVAL (1 MINUTES)
/// The alert level at which the warden opens the armory shutters
#define AMAS_ARMORY_OPEN_LEVEL SEC_LEVEL_AMBER
/// The lowest alert level at which security may ask the warden for a weapon
#define AMAS_ARMORY_REQUEST_LEVEL SEC_LEVEL_BLUE
/// How long before the warden hands the same person another weapon
#define AMAS_ARMORY_REQUEST_COOLDOWN (10 MINUTES)
/// How long a weapon the warden left on the desk waits for its owner before it goes back on the rack
#define AMAS_ARMORY_ISSUE_HOLD (5 MINUTES)
/// Default for how long AMAS officers keep working once player security is on duty. Admins can change it.
#define AMAS_SECURITY_HANDOFF_DELAY (1 MINUTES)
/// How often the warden flicks to a security camera from its desk
#define AMAS_WARDEN_CAMERA_INTERVAL (30 SECONDS)
/// How long the warden watches each camera it flicks to
#define AMAS_WARDEN_CAMERA_WATCH (10 SECONDS)
/// How close a camera console has to be to the warden's post for it to use it
#define AMAS_WARDEN_CAMERA_CONSOLE_RANGE 4

/// How close a security member must come to a wanted person to count as answering them
#define AMAS_ANSWER_RANGE 7
/// How long a wanted person can go without security coming near before they count as unanswered
#define AMAS_UNANSWERED_TIME (4 MINUTES)
/// How long the heads get to raise the alert themselves after a threat that calls for it, before the AMAS core does
#define AMAS_ALERT_HEADS_GRACE (3 MINUTES)
/// How long a manual alert change holds before the AMAS core may raise the alert again
#define AMAS_ALERT_OVERRIDE_TIME (10 MINUTES)
/// From this alert level up, anyone may carry weapons and AMAS security ignores contraband
#define AMAS_WEAPONS_FREE_LEVEL SEC_LEVEL_RED
/// How close someone must stand to an item for it to count as theirs, not left lying around
#define AMAS_UNATTENDED_RANGE 2
/// The fine an AMAS officer writes for carrying a weapon without a permit, once it is put away
#define AMAS_PERMIT_FINE 100
/// How long someone told to leave a restricted room has to walk out, before a fine and then an arrest
#define AMAS_TRESPASS_LEAVE_TIME (20 SECONDS)
/// How long officers remember asking someone to leave. Coming back within it means a fine on sight.
#define AMAS_TRESPASS_MEMORY (10 MINUTES)
/// The fine for staying in, or coming back to, a room someone has no access to
#define AMAS_TRESPASS_FINE 50
/// How far off an officer tells a trespasser to leave, rather than walking right up to them (or into a room it cannot open)
#define AMAS_TRESPASS_ASK_RANGE 4
/// How many tiles further an exit into maintenance counts as, next to one into a hallway
#define AMAS_TRESPASS_MAINT_EXIT 6

// Combat skill. Each unit rolls how good a fighter it is, from a sluggish newbie up to a very robust human player.
/// A target we have not gone for in this long is noticed afresh, and we have to react to it again
#define AMAS_SKILL_FORGET_TIME (5 SECONDS)
/// How often a brain thinks. An attack due before the next think is timed to the moment instead.
#define AMAS_SKILL_THINK_TIME (1 SECONDS)
/// A target that is down or pinned is this many times easier to hit
#define AMAS_SKILL_EASY_TARGET_FACTOR 3
/// How much better than average the Justice Enforcer Team rolls, as a fraction of the whole range. Still capped at the best.
#define AMAS_SKILL_ENFORCER_BIAS 0.25
/// How much better than average an NPC antagonist rolls. People who take antagonist roles tend to be the stronger players.
#define AMAS_SKILL_NPC_ANTAG_BIAS 0.1
/// Combat telemetry: a summary of everyone's numbers goes into the log this often
#define AMAS_TELEMETRY_SUMMARY_TIME (5 MINUTES)
/// Combat telemetry ignores a "reaction" longer than this. Past it, the person chose to wait.
#define AMAS_TELEMETRY_MAX_REACTION (10 SECONDS)
/// How often a patrolling AMAS body looks for real work to drop the patrol for
#define AMAS_BETTER_TASK_CHECK_TIME (3 SECONDS)

/// How long the AMAS core waits before answering the same kind of alarm in the same room again
#define AMAS_ALARM_COOLDOWN (2 MINUTES)
/// A second explosion on the station within this long of the last one raises the alert to amber
#define AMAS_EXPLOSION_WINDOW (5 MINUTES)

/// The longest tube line, in tiles, AMAS follows when it works out where a transit tube goes
#define AMAS_TUBE_MAX_LENGTH 500
/// Tube trips an AMAS body takes toward one target before it gives up on reaching it
#define AMAS_MAX_TUBE_TRIPS 2
/// Past this long in a transit tube pod, an AMAS body gets off at the next stop and plans again
#define AMAS_TUBE_RIDE_LIMIT (3 MINUTES)
/// How much floor the island search looks at before it calls an island too big to tell apart
#define AMAS_ISLAND_SEARCH_TILES 40000
/// How long a unit let out of a room keeps trying to walk through the door before it goes back to work
#define AMAS_WALK_OUT_TIME (30 SECONDS)

// The supermatter, run by AMAS engineers when engineering has no players
/// How long after roundstart AMAS waits before ordering an engine, so a player can still pick one
#define AMAS_ENGINE_ORDER_GRACE (2 MINUTES)
/// How long keying in the engine order takes
#define AMAS_ENGINE_ORDER_TIME (6 SECONDS)
/// How long each step of setting up the engine takes
#define AMAS_ENGINE_STEP_TIME (3 SECONDS)
/// How long laying each length of cable to the emitter takes
#define AMAS_ENGINE_WIRE_TIME (1.5 SECONDS)
/// How far from the crystal the engine's machines are looked for
#define AMAS_ENGINE_RANGE 14
/// How far out from the crystal an emitter's firing spot is looked for
#define AMAS_ENGINE_FIRING_RANGE 8
/// The most tiles the engine's emitter room can have. A bigger space is open floor, not a room, and AMAS puts emitters anywhere in the engine.
#define AMAS_EMITTER_ROOM_MAX 150
/// What AMAS found out about where the map keeps the engine's emitters, see /datum/amas_emitter_room
#define AMAS_EMITTER_ROOM_IDENTIFIED "identified"
#define AMAS_EMITTER_ROOM_SEVERAL "several"
#define AMAS_EMITTER_ROOM_OPEN "open"
#define AMAS_EMITTER_ROOM_FAILED "failed"
/// How often a failed emitter room is looked at again, to see whether emitters were set up since
#define AMAS_EMITTER_ROOM_RECHECK (2 MINUTES)
/// What each tile of cable to lay counts for when AMAS weighs up where an emitter goes, against tiles hauled and beam length
#define AMAS_LAYOUT_WIRE_COST 3
/// Extra weight for a firing spot fed through a reflector set right, and one that must be turned first
#define AMAS_LAYOUT_BOUNCE_COST 3
#define AMAS_LAYOUT_TURN_COST 6
/// How many tiles AMAS follows an emitter beam, reflectors and all, looking for the crystal
#define AMAS_ENGINE_BEAM_REACH 30
/// How often AMAS traces live emitter beams to keep units out of them
#define AMAS_BEAM_WATCH_TIME (2 SECONDS)
/// How often the AMAS core looks at the rooms its turrets guard
#define AMAS_TURRET_WATCH_TIME (5 SECONDS)
/// How long those rooms stay clear before the turrets go back to stun
#define AMAS_TURRET_CALM_TIME (1 MINUTES)
/// Layout cost of each walkable tile outside the chamber a planned beam would cross
#define AMAS_LAYOUT_WALKWAY_COST 2
/// Layout cost of each tile of the engine rooms a planned beam would cut off from the way in
#define AMAS_LAYOUT_CUTOFF_COST 3
/// How many reflectors AMAS follows a beam off before it gives up on it
#define AMAS_ENGINE_MAX_BOUNCES 4
/// How close to the crystal AMAS will set a reflector down, so it stays out of the chamber walls
#define AMAS_ENGINE_REFLECTOR_MIN_RANGE 2
/// How long the engine settles after one emitter goes on before AMAS adds another
#define AMAS_ENGINE_RAMP_DELAY (1 MINUTES)
/// AMAS adds emitters only while the crystal's power is under this share of where power starts doing harm
#define AMAS_ENGINE_RAMP_POWER_SHARE 0.5
/// AMAS adds emitters only while the chamber gas is at least this many kelvin under where the crystal takes damage
#define AMAS_ENGINE_RAMP_HEAT_MARGIN 60
/// How many tiles of cable AMAS lays at most to wire an emitter in
#define AMAS_ENGINE_CABLE_REACH 16
/// The chamber needs at least this much gas on the crystal's tile before the emitter goes on
#define AMAS_ENGINE_MIN_MOLES 50
/// The chamber has to be at least this share nitrogen before the emitter goes on
#define AMAS_ENGINE_MIN_NITROGEN 0.85
/// The chamber has to be cooler than this, in kelvin, before the emitter goes on
#define AMAS_ENGINE_MAX_START_TEMP (T0C + 60)
/// Crystal damage at which AMAS shuts the emitters off
#define AMAS_ENGINE_TRIP_DAMAGE 1
/// How long AMAS waits after shutting the engine off before it may start it again
#define AMAS_ENGINE_RESTART_DELAY (10 MINUTES)
/// After shutting the engine off this many times in a round, AMAS leaves it to people
#define AMAS_ENGINE_MAX_TRIPS 2

/// How long since anything hit a security body before it puts its weapons away
#define AMAS_HOLSTER_CALM_TIME (15 SECONDS)
/// How far a body looks for somewhere to run from a threat
#define AMAS_FLEE_RANGE 9

/// Shortest and longest wait between a clown automaton's pranks
#define AMAS_CLOWN_PRANK_MIN (3 MINUTES)
#define AMAS_CLOWN_PRANK_MAX (6 MINUTES)
/// How long a clown automaton's lube stays on the floor
#define AMAS_CLOWN_LUBE_TIME (30 SECONDS)

/// How close a player or ghost has to be to keep an AMAS unit awake
#define AMAS_DOZE_RANGE 10
/// How long a unit with no real work has to be alone before it settles into standby
#define AMAS_DOZE_AFTER (30 SECONDS)
/// How often a unit on standby looks for real work, by default
#define AMAS_DOZE_SEARCH_TIME (15 SECONDS)
/// How often security and medical units on standby look for work, since their calls cannot wait as long
#define AMAS_DOZE_SEARCH_TIME_FAST (5 SECONDS)

/// The station dock AMAS strike shuttles use: the one the CentCom ferry uses, while the ferry itself is away
#define AMAS_STRIKE_SHUTTLE_DOCK "ferry_home"
/// Once its team is done, how long the strike shuttle waits for stragglers before it leaves without them
#define AMAS_STRIKE_SHUTTLE_STRAGGLER_WAIT (3 MINUTES)
/// How long a strike shuttle may take to reach the station before the team gives up on it and pods in
#define AMAS_STRIKE_SHUTTLE_ARRIVAL_LIMIT (2 MINUTES)
/// How long a unit waits between telling the same rider to get off
#define AMAS_STRIKE_SHUTTLE_WARN_COOLDOWN (5 SECONDS)
/// Strike shuttle states
#define AMAS_STRIKE_INBOUND "inbound"
#define AMAS_STRIKE_DOCKED "docked"
#define AMAS_STRIKE_OUTBOUND "outbound"

/// Where the macro REC light sits: the top right corner, clear of the action buttons
#define AMAS_REC_SCREEN_LOC "EAST-1:-4,NORTH:-6"
/// Where it moves while wanted stars or the security banner fill the top right corner
#define AMAS_REC_SCREEN_LOC_LOW "EAST-1:-4,NORTH-1:-6"

/// How long a security unit may lose sight of someone and still know them through a change of face or clothes
#define AMAS_EYES_ON_GAP (4 SECONDS)

/// Hull repair: a tile blown out to space that needs plating
#define AMAS_HULL_FLOOR "floor"
/// Hull repair: a tile where a wall stood
#define AMAS_HULL_WALL "wall"
/// Hull repair: a tile where a window stood over its grille
#define AMAS_HULL_WINDOW "window"
/// Hull repair: a fire alarm to reset once its room holds air again
#define AMAS_HULL_ALARM "alarm"
/// How far from an explosion units look for hull damage, at most
#define AMAS_HULL_MAX_REACH 12
/// How far round a meteor strike the engineers check for damage
#define AMAS_METEOR_DAMAGE_REACH 1
/// How long a damage zone with nothing found in it is kept, so the damage behind it has time to land
#define AMAS_BLAST_ZONE_GRACE (15 SECONDS)
/// The most hull jobs a unit looks through to say why its known work is on hold
#define AMAS_HOLDUP_SCAN_LIMIT 300
/// How often a unit on standby works out again why its known work is on hold
#define AMAS_HOLD_RECHECK_TIME (10 SECONDS)
/// The air pressure a room needs before a unit clears its fire alarm
#define AMAS_HULL_SAFE_PRESSURE (ONE_ATMOSPHERE * 0.8)
/// Hull fault: plating where the blueprints had a tiled floor. Refit work, done once the room is sealed.
#define AMAS_HULL_TILE "tile"
/// How long a janitor leaves a room alone after it could not reach a mess there
#define AMAS_JANITOR_ROOM_BREAK (5 MINUTES)
/// Below this many sheets of a material in the ore silo, engineers bring the station's spare stacks of it to the silo
#define AMAS_SILO_LOW_SHEETS 20
/// How far an engineer looks for more stock to carry before it takes its load to the silo
#define AMAS_STOCK_NEAR 7
/// How many vents a pipe net needs to count as the station's air supply
#define AMAS_DISTRO_MIN_VENTS 20
/// Pressure in kPa that marks a pipe as coming straight from a full tank
#define AMAS_DISTRO_TANK_PRESSURE 1000
/// What an atmos tech sets the station's air supply pump to: enough to fill the vents, not so much that the pipes hold the whole air tank
#define AMAS_DISTRO_PRESSURE (ONE_ATMOSPHERE * 3)
/// Below this pressure a sealed room with no working vent gets an air canister wheeled in
#define AMAS_ROOM_THIN_AIR (ONE_ATMOSPHERE * 0.7)
/// An air canister needs this much pressure to be worth wheeling to a room
#define AMAS_CANISTER_MIN_PRESSURE (ONE_ATMOSPHERE * 5)
/// A port needs air at this pressure to be worth filling a portable pump at
#define AMAS_PUMP_FILL_PRESSURE (ONE_ATMOSPHERE * 10)
/// The oxygen, in kPa, an atmos tech mixes into a room before filling the rest with nitrogen, as in station air
#define AMAS_ROOM_OXYGEN_KPA 21
/// How long an atmos unit waits between canister requests to cargo
#define AMAS_CANISTER_REQUEST_COOLDOWN (10 MINUTES)
/// The most of anything but oxygen and nitrogen, as a fraction, that clean air may hold
#define AMAS_AIR_MAX_OTHER_GAS 0.005
/// A canister holds one gas when it is at least this pure
#define AMAS_PURE_GAS_FRACTION 0.99
/// An air supply pump that feeds the station's vents
#define AMAS_PUMP_SUPPLY "supply"
/// An air supply pump that fills the supply pump's intake from a full tank
#define AMAS_PUMP_FEED "feed"
/// How long after a blast the air supply waits at one atmosphere for its broken supply pipes, at most
#define AMAS_DISTRO_HOLD_TIME (10 MINUTES)
/// Below this many atmospheres a sealed room's air alarm goes to Refill
#define AMAS_ALARM_REFILL_BELOW 0.9
/// At this many atmospheres Refill goes back to Filtering
#define AMAS_ALARM_REFILL_DONE 0.95
/// How long a tech waits at an alarm it set to Refill before giving up on the room filling
#define AMAS_ALARM_REFILL_STAY (3 MINUTES)
/// How long after a blast the core reports it even if the Canary shows nothing there
#define AMAS_BLAST_REPORT_WAIT (20 SECONDS)
/// A sealed room whose air is more than this fraction of gas a portable scrubber takes out gets a scrubber
#define AMAS_ROOM_FOUL_FRACTION 0.01
/// How long a room has to read sealed before atmos turns its vents back on or refills it
#define AMAS_ROOM_SEAL_SETTLE (30 SECONDS)
/// A portable scrubber holding this much has filled up and goes to a waste port. It stops scrubbing at 100 atmospheres.
#define AMAS_SCRUBBER_FULL_PRESSURE (ONE_ATMOSPHERE * 50)
/// A portable scrubber on a waste port is drained below this
#define AMAS_SCRUBBER_DRAINED_PRESSURE (ONE_ATMOSPHERE * 2)
/// Hull fault: a directional window the blueprints have on a tile, missing
#define AMAS_HULL_DIR_WINDOW "dir_window"
/// Engineer tools: hand tools, sheets and floor tiles
#define AMAS_TOOLS_HAND 0
/// Engineer tools: an RCD, once science researched it
#define AMAS_TOOLS_RCD 1
/// Engineer tools: an RCD with the silo link upgrade
#define AMAS_TOOLS_SILO_RCD 2
/// Station rooms with an air or fire alarm at once that count as severe damage, worth an Orange alert
#define AMAS_DAMAGE_ALARM_AREAS 5
/// A blast with at least this heavy impact range counts as severe damage on its own
#define AMAS_DAMAGE_BIG_BLAST_HEAVY 3
/// Rooms with an air or fire alarm still going that count as calm again
#define AMAS_DAMAGE_CALM_AREAS 1
/// How long the station has to stay calm before AMAS drops the damage alert
#define AMAS_DAMAGE_CALM_TIME (2 MINUTES)

/// How far from where it arrived a leaving automaton looks for a seat to wait in
#define AMAS_DEPARTURE_SEAT_RANGE 8
/// How close a unit has to be to a big job before it calls the job out on the radio
#define AMAS_CALLOUT_RANGE 9
/// How far a unit stranded outside will climb along catwalks to get back inside
#define AMAS_WAY_IN_MAX 60
/// How far from the boulder retrieval matrix a miner looks for the switch of its conveyor
#define AMAS_BOULDER_SWITCH_RANGE 6
/// How many floor tiles a station room has to reach without crossing space to count as part of the station proper
#define AMAS_MAINLAND_SIZE 300

/// What a unit may do about things in its way
#define AMAS_CLEAR_SHOVE (1<<0)
#define AMAS_CLEAR_DECONSTRUCT (1<<1)
#define AMAS_CLEAR_BREACH (1<<2)
/// How far a unit looks for a way past a blockage
#define AMAS_OBSTRUCTION_SEARCH 40
/// What a blocked tile costs in that search against a clear one, so the way goes round a blockage when it reasonably can
#define AMAS_OBSTRUCTION_COST 12
/// How long a unit keeps at a blockage it cannot get to
#define AMAS_OBSTRUCTION_TIMEOUT (1 MINUTES)
/// How long climbing over a table or rack in the way takes
#define AMAS_CLIMB_TIME (2 SECONDS)
/// How long taking a blocker apart takes
#define AMAS_OBSTRUCTION_WORK_TIME (4 SECONDS)
/// How long before a unit tries a blockage it failed on again, or asks for help with it again
#define AMAS_OBSTRUCTION_RETRY (3 MINUTES)
/// The stars someone needs before security may blow a barricade to reach them
#define AMAS_BREACH_STARS 3
/// Breaching charges each security unit carries
#define AMAS_BREACH_CHARGES 2
/// The service pistol a station officer automaton carries as its lethal gun: Trappiste's Wespe, a down to earth cop's sidearm
#define AMAS_OFFICER_SIDEARM /obj/item/gun/ballistic/automatic/pistol/sol
/// Spare magazines for the service pistol
#define AMAS_OFFICER_SIDEARM_MAGAZINE /obj/item/ammo_box/magazine/c35sol_pistol
#define AMAS_OFFICER_SPARE_MAGAZINES 2
/// The box of loose rounds that goes with them
#define AMAS_OFFICER_AMMO_BOX /obj/item/ammo_box/c35sol
/// What an officer automaton spends each of its security vouchers on
#define AMAS_OFFICER_VOUCHER_SETS list(\
	/obj/item/security_voucher/primary = /datum/voucher_set/security/primary/advanced_taser,\
	/obj/item/security_voucher/utility = /datum/voucher_set/security/utility/sec_projector,\
)
/// What going through a wall or window costs in the search for a way past, against one clear step, so a unit blows a hole only when the way round is much longer
#define AMAS_BREACH_COST 30
/// The stars for being seen overriding the emergency shuttle console
#define AMAS_HIJACK_STARS 5
/// How often the core checks on a bolted door it opened for someone
#define AMAS_DOOR_ESCORT_CHECK (2 SECONDS)
/// How long the core holds a bolted door open for someone who has not gone through yet
#define AMAS_DOOR_ESCORT_WAIT (30 SECONDS)
/// Percent chance the AMAS core opens a maintenance or EVA door for someone whose ID lacks the access
#define AMAS_DOOR_FAVOR_MAINT 75
/// Percent chance the AMAS core opens an ordinary department door for someone whose ID lacks the access
#define AMAS_DOOR_FAVOR_DEPARTMENT 40
/// The chance above is divided by this when players are working in the department behind the door. They can let people in themselves.
#define AMAS_DOOR_FAVOR_STAFFED_DIVISOR 4
/// How long the core sticks to its answer for one person at one door, so asking again does not roll again
#define AMAS_DOOR_FAVOR_MEMORY (5 MINUTES)

/// A long text value in UI data, like an inventory icon sent as base64, is cut down to this many characters
#define AMAS_MACRO_TEXT_CAP 160
/// Most characters kept of one incoming chat message
#define AMAS_MACRO_MESSAGE_CAP 300

/// Evacuation roles: where a unit goes when the emergency shuttle docks
/// Any free seat aboard
#define AMAS_EVAC_SEAT "seat"
/// Beside the beds of the shuttle infirmary, treating the injured who come aboard
#define AMAS_EVAC_INFIRMARY "infirmary"
/// Holding the shuttle brig and stopping fights
#define AMAS_EVAC_BRIG "brig"

/// The stages of an AMAS arrest
/// Bringing the suspect down
#define ARREST_SUBDUE 1
/// Putting the cuffs on
#define ARREST_CUFF 2
/// Taking them to a cell
#define ARREST_ESCORT 3
/// Walking out of a timed cell before its timer shuts the door
#define ARREST_LEAVE 4
/// Tries an officer gets to walk a prisoner into a cell, or to walk out of one, before AMAS moves them there
#define AMAS_CELL_PLACE_TRIES 12
/// How long a prisoner stays down after the cuffs come off in the cell, so they cannot follow the officer out
#define AMAS_CELL_PIN_TIME (4 SECONDS)
/// How long a booked prisoner's cell timer may sit unstarted before the core starts it. The officer starts it on the way out.
#define AMAS_SENTENCE_START_WINDOW (1 MINUTES)
/// How far from the suspect, or from us, an officer picks up what the suspect dropped during the arrest
#define AMAS_EVIDENCE_RANGE 3
/// How many tiles the trapped check walks before deciding the space is too big to be a trap
#define AMAS_TRAPPED_SEARCH_TILES 600
/// How long a unit shut in a room waits before it looks again, and asks again
#define AMAS_TRAPPED_RETRY (30 SECONDS)
/// How long an officer waits before giving the same kind of status report on the radio again
#define AMAS_STATUS_RADIO_COOLDOWN (1 MINUTES)
/// The longest queue of crates on a cargo belt still counted as moving. Any longer and the line is stuck.
#define AMAS_FREIGHT_QUEUE_LIMIT 30

// Monsters the game runs when no ghost takes the role

/// How many turfs a wild monster looks through when it plans a path
#define AMAS_WILD_SEARCH_LIMIT 2500
/// How far a wild voidwalker looks for someone to take. It sees people through walls.
#define AMAS_VOIDWALKER_HUNT_RANGE 14
/// How far from space someone can be for a wild voidwalker to bother dragging them out
#define AMAS_VOIDWALKER_EXIT_RANGE 7
/// How often a wild voidwalker with nobody in mind looks around
#define AMAS_VOIDWALKER_SCAN_INTERVAL (3 SECONDS)
/// How long a wild voidwalker keeps after one person before it gives up on them for a while
#define AMAS_VOIDWALKER_HUNT_TIME (2 MINUTES)
/// Below this share of its health, a wild voidwalker goes back to space to heal
#define AMAS_VOIDWALKER_RETREAT_HEALTH 0.4
/// At this share of its health, a healing wild voidwalker hunts again
#define AMAS_VOIDWALKER_HEALED_HEALTH 0.9
/// Deciseconds between a wild voidwalker's steps while it drifts with nobody in mind
#define AMAS_VOIDWALKER_PROWL_STEP 2.5
/// Deciseconds between a wild voidwalker's steps once it is after someone. Faster than a person walks.
#define AMAS_VOIDWALKER_HUNT_STEP 1.3
/// Deciseconds between a wild voidwalker's steps while it gets away hurt
#define AMAS_VOIDWALKER_FLEE_STEP 1.1
/// How close to someone a wall must be for a wild voidwalker to turn it into glass to get at them
#define AMAS_VOIDWALKER_BREACH_RANGE 3
/// Extra tiles a hunt that needs a wall turned into glass counts for, so someone already by a window comes first
#define AMAS_VOIDWALKER_BREACH_COST 3
/// How far a hurt wild voidwalker gets from where it started fleeing
#define AMAS_VOIDWALKER_HIDE_DIST 12
/// Tiles of nothing but space all round the spot a hurt wild voidwalker heals in
#define AMAS_VOIDWALKER_HIDE_CLEARANCE 4
/// How far a hurt wild voidwalker looks for somewhere to heal
#define AMAS_VOIDWALKER_HIDE_RANGE 30
/// A retreating voidwalker holds still to heal only this many tiles or more from anything that is not space
#define AMAS_VOIDWALKER_HEAL_CLEARANCE 3
/// A voidwalker holding still to heal moves on when its health has not gone up for this long
#define AMAS_VOIDWALKER_HEAL_STALL (15 SECONDS)
/// How many of its last tiles a retreating voidwalker remembers
#define AMAS_VOIDWALKER_TRAIL_LENGTH 16
/// Standing on one of those tiles this many times means the route goes round in circles
#define AMAS_VOIDWALKER_LOOP_VISITS 3
/// How many of the closest people a prowling wild voidwalker checks for a window or hull wall to hunt them through
#define AMAS_VOIDWALKER_GROUND_TRIES 5

/// How far apart engineers put up meteor shield satellites, in tiles. A satellite guards 14 tiles around it, so this keeps them from overlapping much.
#define AMAS_SHIELD_SAT_SPACING 15
/// A satellite at most this far from the supermatter, the cargo dock or the armory still counts as guarding it
#define AMAS_SHIELD_SAT_STRATEGIC_REACH 20
/// After severe meteors, how many working shield satellites the engineers keep putting up
#define AMAS_SHIELD_SAT_EMERGENCY_COUNT 6
/// A launch airlock farther than this from its strategic place tows the satellite along the hull instead
#define AMAS_SHIELD_SAT_TOW_MIN 7
/// Space tiles searched for a tow spot
#define AMAS_SHIELD_SAT_TOW_SEARCH 6000
/// How many space tiles around an airlock are weighed for the spot that covers the most hull
#define AMAS_SHIELD_SAT_COVER_SEARCH 400
/// How far a satellite stays from an airlock, in tiles, so it is never in the way of the door
#define AMAS_SHIELD_SAT_DOOR_CLEARANCE 3
/// A tow spot stays within this many tiles of the hull
#define AMAS_SHIELD_SAT_HULL_GAP 2
/// Time per tile of a tow
#define AMAS_SHIELD_SAT_TOW_TILE_TIME (0.5 SECONDS)
/// The longest a tow takes
#define AMAS_SHIELD_SAT_TOW_MAX_TIME (40 SECONDS)
/// How many crates of shield satellites engineers request in one shift
#define AMAS_SHIELD_SAT_REQUESTS 2
/// How often engineers rebuild their list of airlocks that open onto space
#define AMAS_SHIELD_SAT_AIRLOCK_REFRESH (10 MINUTES)
/// How many steps the launch at an airlock may fail before the engineer gives up on that satellite for a while
#define AMAS_SHIELD_SAT_TRIES 8

/// How long a unit may hold a job with nothing to show for it before it counts as stuck
#define AMAS_STALL_TIME (3 MINUTES)
/// How long a unit leaves a job alone after getting stuck on it, four times that the second time
#define AMAS_STALL_SKIP_TIME (2 MINUTES)
/// How long without getting stuck before a unit's step back wears off
#define AMAS_STALL_FORGIVE_TIME (10 MINUTES)
/// The step back at which a stuck unit heads to its post and tells the admins
#define AMAS_STALL_REPORT 3
/// A gap this long between two looks at a unit's progress means it was not thinking (stunned, carried off), and the gap does not count against it
#define AMAS_STALL_GAP (10 SECONDS)

// Unit status, one set shared by examine, the diagnostic HUD and the control panel.
// The state is the colour of the light over the unit. The reason says why, in a few words a player can read.
#define AMAS_STATUS_WORKING "working"
#define AMAS_STATUS_TRAVELLING "travelling"
#define AMAS_STATUS_STANDBY "standby"
#define AMAS_STATUS_WAITING "waiting"
#define AMAS_STATUS_BLOCKED "blocked"
#define AMAS_STATUS_DANGER "danger"
#define AMAS_STATUS_DISABLED "disabled"
/// A person is driving the unit, a Central Command technician by its lore
#define AMAS_STATUS_REMOTE "remote"

// Navigation
#define AMAS_REASON_NO_ROUTE "No Route"
#define AMAS_REASON_UNREACHABLE "Temporarily Unreachable"
#define AMAS_REASON_OBSTRUCTED "Path Obstructed"
// Environment
#define AMAS_REASON_TOO_DANGEROUS "Too Dangerous"
#define AMAS_REASON_FIRE "Fire Present"
#define AMAS_REASON_HEAT "Extreme Temperature"
#define AMAS_REASON_STORM "Storm Ongoing"
// Materials
#define AMAS_REASON_NO_MATERIALS "No Materials"
// Coordination
#define AMAS_REASON_CLAIMED "Claimed by Another Unit"
#define AMAS_REASON_TRANSPORT "Waiting for Transport"
#define AMAS_REASON_EVACUATING "Evacuating"
#define AMAS_REASON_NO_BOARDING "Cannot Board Shuttle"
// Planning and recovery
#define AMAS_REASON_NO_PROGRESS "No Progress"
#define AMAS_REASON_ON_HOLD "Work on Hold"
#define AMAS_REASON_WORKSPACE_UNIDENTIFIED "Workspace Unidentified"
// Unit condition and control
#define AMAS_REASON_PAUSED "Administratively Paused"
#define AMAS_REASON_PLAYER "Central Command Remote Control"
#define AMAS_REASON_INCAPACITATED "Incapacitated"
#define AMAS_REASON_NO_CHARGE "Insufficient Charge"
#define AMAS_REASON_DESTROYED "Destroyed"

/// The diagnostic HUD image over an AMAS unit that shows its status light
#define AMAS_STATUS_HUD "amas_status"
/// The icon file of the status light, with one state per status, named amas_<status>
#define AMAS_STATUS_HUD_DMI 'modular_~maverick/icons/mob/huds/amas_status.dmi'
/// How long a status light holds after a stuck unit stepped back from its job
#define AMAS_STATUS_STALL_SHOW (30 SECONDS)

// Hazards a unit can put up with at work. Anything it cannot, near the work, makes it leave the work for later.
/// Wildlife that could do real harm but is not after anyone yet
#define AMAS_HAZARD_WILDLIFE (1<<0)
#define AMAS_HAZARD_FIRE (1<<1)
#define AMAS_HAZARD_HEAT (1<<2)
/// Creatures out for blood
#define AMAS_HAZARD_HOSTILES (1<<3)
#define AMAS_HAZARD_CREATURES (AMAS_HAZARD_WILDLIFE|AMAS_HAZARD_HOSTILES)
/// How often a unit near its work looks the place over for hazards
#define AMAS_HAZARD_CHECK_TIME (2 SECONDS)
/// How close to its work a unit must be to see what is going on there
#define AMAS_HAZARD_SIGHT 7
/// How close to the work a hazard must be to make it unsafe
#define AMAS_HAZARD_RADIUS 4
/// How long a unit leaves unsafe work before it looks again, doubled each time the same work turns it away
#define AMAS_HAZARD_DEFER_TIME (30 SECONDS)
/// The longest a unit leaves unsafe work before it looks again
#define AMAS_HAZARD_DEFER_MAX (2 MINUTES)
/// How long a unit remembers being driven off a piece of work
#define AMAS_HAZARD_MEMORY (5 MINUTES)
/// The least time between two things a unit says about danger at work
#define AMAS_HAZARD_SAY_COOLDOWN (30 SECONDS)
/// How long the same hazard, seen again, keeps a unit quiet about it
#define AMAS_HAZARD_QUIET_TIME (3 MINUTES)
/// How close and how recent another unit's call about the same kind of trouble must be to keep a unit quiet
#define AMAS_HAZARD_CHORUS_RANGE 7
#define AMAS_HAZARD_CHORUS_TIME (20 SECONDS)

// How much a medic's patient is worth risking
#define AMAS_URGENCY_ROUTINE 0
/// A body that can still be brought back
#define AMAS_URGENCY_REVIVABLE 1
/// Someone alive and in critical condition
#define AMAS_URGENCY_CRITICAL 2
/// A medic hurt below this share of its health takes no extra risk
#define AMAS_MEDIC_SELF_HEALTH 0.5
/// A medic driven off the same patient this many times lately takes no extra risk for them
#define AMAS_MEDIC_RISK_TRIES 2
/// How close dangerous wildlife may come before a unit gets away from it
#define AMAS_DANGER_FLEE_RANGE 5
/// The same, for a medic with someone dying in front of it
#define AMAS_URGENT_FLEE_RANGE 2
/// Air hotter than this, in kelvin, is too hot for an automaton to stand in. Cyborgs do not mind.
#define AMAS_HAZARD_HEAT_LIMIT (BODYTEMP_HEAT_DAMAGE_LIMIT + 20)
/// A creature that hits for less than this is not worth leaving work over
#define AMAS_HAZARD_MIN_BITE 10
/// How far from the dock's footprint a miner looks for floor to step off the docked shuttle onto
#define AMAS_MINER_EXIT_RANGE 6
/// How many steps of real route a miner searches to find its way on or off the docked mining shuttle
#define AMAS_MINER_ROUTE_STEPS 30
/// Giving up on this many targets in one room within AMAS_AREA_GIVE_UP_WINDOW leaves the whole room for a while
#define AMAS_AREA_GIVE_UPS 2
#define AMAS_AREA_GIVE_UP_WINDOW (2 MINUTES)
/// How long a fenced-off part of the room we are in, like a stage, is left alone at least
#define AMAS_FENCED_SKIP (5 MINUTES)
/// The most tiles a fenced-off part of a room can have before it counts as the room itself
#define AMAS_FENCED_PART_TILES 150
/// How often a unit looks again at a room it left because every way in was shut
#define AMAS_SHUT_ROOM_RECHECK (15 SECONDS)
// What became of a report of a dangerous creature at work
#define AMAS_HAZARD_REPORT_UNASSIGNED "Unassigned"
#define AMAS_HAZARD_REPORT_ACKNOWLEDGED "Acknowledged"
#define AMAS_HAZARD_REPORT_INVESTIGATING "Investigating"
#define AMAS_HAZARD_REPORT_UNRESOLVED "Unresolved"
#define AMAS_HAZARD_REPORT_CLEARED "Cleared"
/// A report nobody has seen the creature for this long lapses
#define AMAS_HAZARD_REPORT_LAPSE (8 MINUTES)
/// How long a closed report stays on the panel
#define AMAS_HAZARD_REPORT_KEEP (2 MINUTES)
/// How long after a look that found nothing an officer looks again
#define AMAS_HAZARD_REPORT_RELOOK (1 MINUTES)
/// How often a free officer looks at the open reports
#define AMAS_HAZARD_REPORT_POLL (5 SECONDS)
/// How long after printing a piece of gear a unit waits before printing another to replace it
#define AMAS_GEAR_REPRINT_WAIT (10 MINUTES)
/// How long the combat indicator stays up after a unit's last fight
#define AMAS_COMBAT_INDICATOR_LINGER (20 SECONDS)
/// Dents a cyborg welds itself once it has this much brute damage
#define AMAS_SELF_WELD_BRUTE 20
/// How long an emitter or reflector picked up for the engine may sit out of place before it counts as left behind
#define AMAS_ENGINE_HAUL_GRACE (1 MINUTES)
/// How long a reflector put back for want of use is left alone before it may be tried in the layout again
#define AMAS_ENGINE_PUT_BACK_WAIT (10 MINUTES)
/// A miner stands its ground against ordinary fauna until its health drops below this fraction
#define AMAS_MINER_STAND_HEALTH 0.5
/// Fauna that hits at least this hard in melee gets kited while the accelerator charges, like a goliath
#define AMAS_MINER_HEAVY_HITTER 20
/// How far from the lavaland outpost a mining unit goes to destroy a tendril
#define AMAS_MINER_TENDRIL_RANGE 25
/// A mining unit only goes after a tendril with at least this fraction of its health
#define AMAS_MINER_TENDRIL_HEALTH 0.8
/// A box reflector in the engineers' emitter room plan
#define AMAS_ENGINE_SLOT_BOX "box"
/// An emitter in the engineers' emitter room plan
#define AMAS_ENGINE_SLOT_EMITTER "emitter"
/// The most emitters the engineers plan a room for
#define AMAS_ENGINE_PLAN_MAX 10
/// The most tiles set aside against the walls for spare reflectors and emitters
#define AMAS_ENGINE_STORAGE_MAX 16
/// How long after printing an emitter for the engine the engineers wait before printing another
#define AMAS_ENGINE_PRINT_WAIT (5 MINUTES)
/// How often the engineers hold their emitter room plan up against what the silo can now pay for
#define AMAS_ENGINE_REPLAN_WAIT (30 SECONDS)
/// A machine counts as workable when someone can walk this many tiles from a side of it
#define AMAS_OPEN_SIDE_TILES 40
/// How long a unit trusts what it worked out about a machine's open sides
#define AMAS_OPEN_SIDE_RECHECK (5 MINUTES)
/// How long a miner aboard holds the mining shuttle for another miner on the way to it
#define AMAS_MINER_HOLD_SHUTTLE (90 SECONDS)

// What an atmos tech reads off an air alarm
#define AMAS_AIR_THIN (1<<0)
#define AMAS_AIR_THICK (1<<1)
#define AMAS_AIR_COLD (1<<2)
#define AMAS_AIR_HOT (1<<3)
#define AMAS_AIR_BAD_GAS (1<<4)

// The steps an atmos tech takes at an air alarm
#define AMAS_AIR_STEP_RESTORE "restore"
#define AMAS_AIR_STEP_SCRUB "scrub"
#define AMAS_AIR_STEP_REFILL "refill"
#define AMAS_AIR_STEP_HEAT_PUMP_ON "heat pump on"
#define AMAS_AIR_STEP_MOUNT "mount heat pump"
#define AMAS_AIR_STEP_PRINT "print heat pump"

// The orders a head of staff gives their units from the AMAS Commander app
#define AMAS_HEAD_ORDER_DIRECTIVE "directive"
#define AMAS_HEAD_ORDER_RESERVE "reserve"

// Where a directive stands, as the AMAS Commander shows it
#define AMAS_DIRECTIVE_ACKNOWLEDGED "Acknowledged"
#define AMAS_DIRECTIVE_IN_PROGRESS "In progress"
#define AMAS_DIRECTIVE_WAITING_EQUIPMENT "Waiting for equipment"
#define AMAS_DIRECTIVE_WAITING_UNIT "Waiting for another unit"
#define AMAS_DIRECTIVE_UNSAFE "Unsafe conditions"
#define AMAS_DIRECTIVE_NO_PATH "No path"
#define AMAS_DIRECTIVE_RESERVED "Reserved by crew"
#define AMAS_DIRECTIVE_COMPLETED "Completed"
#define AMAS_DIRECTIVE_CANCELLED "Cancelled"

/// Crew call in a sighting of a fugitive wanted on at least this many stars
#define AMAS_SIGHTING_STARS 3
/// Security has to have lost sight of them for this long before crew call them in
#define AMAS_SIGHTING_STALE (20 SECONDS)
/// At most one crew sighting of the same fugitive this often
#define AMAS_SIGHTING_COOLDOWN (90 SECONDS)
/// A held item this forceful counts as a weapon on show
#define AMAS_SIGHTING_WEAPON_FORCE 10
/// How close a peacekeeper stays to a wanted person it is watching
#define AMAS_PEACEKEEPER_FOLLOW_RANGE 4
/// A fire alarm that trips again this soon after a unit reset it is still in trouble
#define AMAS_FIRE_ALARM_RETRIP_WINDOW (3 MINUTES)
/// The longest a unit waits before resetting a fire alarm that keeps tripping
#define AMAS_FIRE_ALARM_BACKOFF_MAX (20 MINUTES)
/// How far from where they step off the shuttle units look for somewhere to stand at CentCom
#define AMAS_CENTCOM_WANDER_RANGE 10
/// Meeting the same unit in the way again within this long counts as the same blockage
#define AMAS_GO_AROUND_MEMORY (30 SECONDS)
/// After going round the same unit this many times, it is asked to step aside instead
#define AMAS_GO_AROUND_LIMIT 2
/// How often a unit looks at whether it needs a light
#define AMAS_LIGHT_CHECK_TIME (3 SECONDS)
/// Darker than this, a unit switches on a light
#define AMAS_DARK_LUMCOUNT 0.2
/// How long a unit stays in a lit place before it switches its light off again
#define AMAS_LIGHT_OFF_DELAY (20 SECONDS)

/// How often an AMAS body off the station wakes the sleeping mob AI around it, like a client in range would
#define AMAS_WILDLIFE_WAKE_TIME (3 SECONDS)

/// A miner holding its ground this long against a creature that neither gets hurt nor hits back gives up on it
#define AMAS_MINER_STANDOFF_TIME (45 SECONDS)
/// How long a miner leaves a creature alone after a standoff that went nowhere
#define AMAS_MINER_STANDOFF_IGNORE (2 MINUTES)
/// How far from the supply console cargo builds the express supply console
#define AMAS_EXPRESS_BUILD_RANGE 3
/// How long after building one before cargo builds another, if it is lost
#define AMAS_EXPRESS_REBUILD_TIME (20 MINUTES)
/// How many random spots a patrol tries before giving up this time
#define AMAS_PATROL_PICK_TRIES 5
/// How long a unit trusts what it found out about whether its ID gets it into a room
#define AMAS_AREA_ENTRY_RECHECK (10 MINUTES)
/// How close a hostile creature gets before security turns on it, even in the middle of a chase
#define AMAS_SEC_CREATURE_CLOSE_RANGE 3
/// Relief teams: their roles
#define AMAS_RELIEF_MEDIC "ERT Medic"
#define AMAS_RELIEF_ENGINEER "ERT Engineer"
/// How many crew down at once, with no killer loose, make a casualty event
#define AMAS_RELIEF_CASUALTIES 5
/// How long a casualty event lasts before Central Command sends help, how long the team takes to come, and how long
/// between teams
#define AMAS_RELIEF_GRACE (2 MINUTES)
#define AMAS_RELIEF_MUSTER (1 MINUTES)
#define AMAS_RELIEF_COOLDOWN (20 MINUTES)
/// How long things stay under control before the relief team goes home
#define AMAS_RELIEF_STAND_DOWN (5 MINUTES)
/// A disaster, all at once: less than this share of the station's rooms on mains power
#define AMAS_DISASTER_POWERED 0.5
/// ...at least this many tiles of hull blown open
#define AMAS_DISASTER_HULL 60
/// How long a disaster lasts before the relief squad is called: a station that bad needs no long look
#define AMAS_DISASTER_GRACE (30 SECONDS)
/// How much worse a repair spot is for each side of it that is walled in
#define AMAS_REPAIR_NOOK_PENALTY 4
/// Ore vents: how often the miners on a level look at the vents again
#define AMAS_VENT_PLAN_INTERVAL (1 MINUTES)
/// The odds a vent tap needs before the miners go in
#define AMAS_VENT_ODDS_NEEDED 0.9
/// How much a vent must help the silo, from 0 to 1, to be worth tapping
#define AMAS_VENT_MIN_NEED 0.15
/// The most miners on one vent tap
#define AMAS_VENT_TEAM_MAX 4
/// A miner on a vent tap leaves below this share of its health, or this much charge
#define AMAS_VENT_RETURN_HEALTH 0.4
#define AMAS_VENT_RETURN_CHARGE 20
/// A miner joins a tap or scans a vent only above this share of its health, and this much charge
#define AMAS_VENT_JOIN_HEALTH 0.9
#define AMAS_VENT_JOIN_CHARGE 50
/// How much of the node drone's health counts toward what the team can take
#define AMAS_VENT_DRONE_SHARE 0.5
/// The health a fresh miner from the core brings
#define AMAS_VENT_FRESH_HEALTH 100
/// The share of kinetic shots that land
#define AMAS_VENT_HIT_RATE 0.6
/// The damage a defender is counted for when its claws are softer, since some shoot or blast instead
#define AMAS_VENT_DEFAULT_DAMAGE 10
/// How long the team has to gather at a vent
#define AMAS_VENT_GATHER_TIME (3 MINUTES)
/// How far from the vent the team stands
#define AMAS_VENT_STAND_RANGE 3
/// How long the drill takes to bring up its node drone after the scan
#define AMAS_VENT_DRILL_WINDUP (10 SECONDS)
/// How long before a failed vent is tried again
#define AMAS_VENT_RETRY_TIME (15 MINUTES)
/// How long the miners' ask for more miners stands, and how often the core sends one while it does
#define AMAS_VENT_PETITION_TIME (10 MINUTES)
#define AMAS_VENT_PETITION_GRACE (1 MINUTES)
/// Stages of a vent tap
#define AMAS_VENT_GATHER 1
#define AMAS_VENT_DEFEND 2
/// A miner's part in vent work this tick
#define AMAS_VENT_ROLE_SCAN "scan"
#define AMAS_VENT_ROLE_START "start"
#define AMAS_VENT_ROLE_STAND "stand"

/// While someone violent is at large, how soon security asks for another officer, and how many it may have
#define AMAS_SECURITY_VIOLENT_GRACE (30 SECONDS)
#define AMAS_SECURITY_VIOLENT_MAX 5

/// How often the rooms behind the station's fire alarms are worked out again
#define AMAS_FIRE_FAULT_REFRESH (5 SECONDS)

// Captain automaton
/// How often the captain automaton looks for a real captain aboard
#define AMAS_CAPTAIN_CHECK_INTERVAL (10 SECONDS)
/// The captain automaton sits down for a while every so often, and the nuclear disk goes still while it does
#define AMAS_CAPTAIN_REST_GAP_MIN (6 MINUTES)
#define AMAS_CAPTAIN_REST_GAP_MAX (14 MINUTES)
#define AMAS_CAPTAIN_REST_MIN (45 SECONDS)
#define AMAS_CAPTAIN_REST_MAX (3 MINUTES)
/// Living players and AMAS units needed before the nuclear disk can count as unsecured
#define MAVERICK_NUKE_DISK_MIN_POP 10

/// Stars at which a medic keeps its care from someone until they are secured
#define AMAS_CARE_WITHHELD_STARS 3

// Allegiance: whose side a brain decides for. See amas/allegiance.dm.
/// The station's crew: AMAS staff, relief teams and MaxTac
#define AMAS_SIDE_CREW "crew"
/// The opposing force: NPC antagonists
#define AMAS_SIDE_OPFOR "opfor"
/// First line of a crew-only decision proc. A brain on another side gets nothing back, and the call is noted as a leak.
#define AMAS_CREW_ONLY if(!is_crew()) { note_crew_leak(__PROC__); return; }

// PVE antagonists: AI-run stand-ins for antagonist roles nobody took
/// The lone operative's weight grows while the disk sits still. Smart Reactive counts at most this much of it.
#define SMART_REACTIVE_LONE_OP_WEIGHT_CAP 30
/// And scales what it counts by this, so even a long neglected disk brings an operative only now and then
#define SMART_REACTIVE_LONE_OP_WEIGHT_FACTOR 0.05
/// How long a PVE antagonist holds a grudge against someone who attacked it
#define AMAS_PVE_GRUDGE_TIME (2 MINUTES)
/// How often a PVE antagonist looks around for a foe
#define AMAS_PVE_SCAN_INTERVAL (1 SECONDS)
/// How long a PVE antagonist keeps hunting a foe it lost sight of
#define AMAS_PVE_LOSE_TRACK_TIME (20 SECONDS)
/// Past this many tiles, a PVE antagonist with a ranged attack keeps closing in while it shoots, instead of standing still
#define AMAS_PVE_STANDOFF_RANGE 4
/// How long the PVE lone operative takes at the terminal to arm it
#define AMAS_PVE_NUKE_ARM_TIME (8 SECONDS)
/// How long an AMAS officer takes at the terminal to disarm it
#define AMAS_PVE_NUKE_DISARM_TIME (12 SECONDS)
/// The countdown the PVE lone operative sets, in seconds: long enough for security to get there and fight for it
#define AMAS_PVE_NUKE_TIMER_MIN 180
#define AMAS_PVE_NUKE_TIMER_MAX 300
/// How often the PVE changeling checks whether it needs a power: fleshmend, adrenaline, biodegrade or the shriek
#define AMAS_PVE_CHANGELING_POWER_INTERVAL (2 SECONDS)
/// The PVE changeling mends its flesh below this share of its health
#define AMAS_PVE_CHANGELING_MEND_HEALTH 0.6
/// The PVE changeling shrieks when this many foes are on top of it
#define AMAS_PVE_CHANGELING_SHRIEK_CROWD 2
/// How long the PVE changeling takes to absorb someone
#define AMAS_PVE_CHANGELING_ABSORB_TIME (15 SECONDS)
/// Husk source for a body with no genes drained by the PVE changeling, which Bubber's zombie hook cannot infect
#define AMAS_PVE_CHANGELING_DRAIN "pve_changeling_drain"
/// Chemicals the PVE changeling spends to change into a face it has stored
#define AMAS_PVE_CHANGELING_TRANSFORM_COST 5
/// Chemicals a DNA extraction sting costs, the same as a player's
#define AMAS_PVE_CHANGELING_STING_COST 25
/// Chemicals Reviving Stasis costs, the same as a player's
#define AMAS_PVE_CHANGELING_STASIS_COST 15
/// How often the PVE changeling looks at whether to enter or leave Reviving Stasis
#define AMAS_PVE_CHANGELING_STASIS_INTERVAL (1 SECONDS)
/// How long a PVE changeling ready to revive waits for a foe standing over it to leave before it gets up anyway
#define AMAS_PVE_CHANGELING_REVIVE_PATIENCE (30 SECONDS)
/// How long a loud PVE changeling waits after a new face before it slips away for another
#define AMAS_PVE_CHANGELING_SLIP_AWAY_COOLDOWN (4 MINUTES)
/// How long a loud PVE changeling waits to look for a maintenance tunnel again when it found none, or was seen
#define AMAS_PVE_CHANGELING_SLIP_AWAY_RETRY (30 SECONDS)
/// How far a loud PVE changeling looks for a maintenance tunnel to change faces in
#define AMAS_PVE_CHANGELING_SLIP_AWAY_RANGE 15
/// How long a PVE changeling takes to change faces in a maintenance tunnel
#define AMAS_PVE_CHANGELING_SLIP_AWAY_WORK (3 SECONDS)
/// How close someone in the dark has to come before the PVE nightmare goes for them
#define AMAS_PVE_NIGHTMARE_AMBUSH_RANGE 4
/// How far the PVE nightmare looks for lights to put out
#define AMAS_PVE_NIGHTMARE_LIGHT_RANGE 7
/// Below this share of its health, a PVE nightmare in the light falls back into the dark
#define AMAS_PVE_NIGHTMARE_RETREAT_HEALTH 0.6
/// It comes out of the dark again once it is back above this share
#define AMAS_PVE_NIGHTMARE_HEALED_HEALTH 0.9
/// How close someone has to come to the core before an NPC Wirepriest treats them as a foe
#define AMAS_PVE_WIREPRIEST_GUARD_RANGE 4
/// How far an NPC Wirepriest wanders from its core before it walks back
#define AMAS_PVE_WIREPRIEST_LEASH 12
/// Same cooldown as the Create Tech Structure power
#define AMAS_PVE_WIREPRIEST_BUILD_COOLDOWN (2 MINUTES)
/// Same cooldown as the Create Wireweed power
#define AMAS_PVE_WIREPRIEST_PLANT_COOLDOWN (10 SECONDS)
/// Same cooldown as the Call Flesh Reinforcements power
#define AMAS_PVE_WIREPRIEST_CALL_COOLDOWN (2 MINUTES)
/// A live fleshmind creature this close to a wireweed tile keeps engineers off it. Further off, the cutting goes on and security deals with it.
#define AMAS_WIREWEED_CREATURE_RANGE 3
/// What a wireweed tile deep in the growth costs over one at the edge, in tiles of walking, when an engineer picks what to cut
#define AMAS_WIREWEED_DEEP_COST 6
/// How long the fleshmind mob holding an AMAS unit waits between the unit's lines, at least and at most
#define AMAS_FLESHMIND_LINE_GAP_MIN (40 SECONDS)
#define AMAS_FLESHMIND_LINE_GAP_MAX (90 SECONDS)

/// How many times a call an officer could not reach is passed to the next officer
#define AMAS_RESPOND_HANDOFFS 2
/// How long an officer under attack waits before calling for backup again
#define AMAS_BACKUP_CALL_COOLDOWN (1 MINUTES)
/// How often a give-up away from where we stand makes us look at whether we are shut in
#define AMAS_TRAPPED_LOOK_INTERVAL (30 SECONDS)

// PVE wizard: the AI-run Space Wizard
/// How long the PVE wizard looks around the den before it reads its scroll, a range so no two wizards leave at once
#define AMAS_PVE_WIZARD_DEN_TIME_MIN (30 SECONDS)
#define AMAS_PVE_WIZARD_DEN_TIME_MAX (90 SECONDS)
/// How often the PVE wizard looks at its health and the crowd for a defensive spell
#define AMAS_PVE_WIZARD_SPELL_CHECK (1 SECONDS)
/// The PVE wizard gets away below a share of its health between these two, rolled once per wizard
#define AMAS_PVE_WIZARD_FLEE_HEALTH_MIN 0.3
#define AMAS_PVE_WIZARD_FLEE_HEALTH_MAX 0.55
/// Anyone closer to the PVE wizard than a range between these two is fair game, rolled once per wizard
#define AMAS_PVE_WIZARD_PREY_RANGE_MIN 3
#define AMAS_PVE_WIZARD_PREY_RANGE_MAX 6
/// How long the PVE wizard keeps its head down after getting away, before it goes back to its rituals
#define AMAS_PVE_WIZARD_LIE_LOW_TIME (45 SECONDS)
/// Anyone this close to the PVE wizard's rune is getting in its way
#define AMAS_PVE_WIZARD_RUNE_GUARD_RANGE 3
/// Farther than this from a ritual area, the PVE wizard teleports there when it can
#define AMAS_PVE_WIZARD_TELEPORT_DISTANCE 40
/// How many spots in a ritual area the PVE wizard looks at before it picks where to draw
#define AMAS_PVE_WIZARD_SPOT_SAMPLES 80
/// The PVE wizard keeps at least this far from a foe it throws a fireball at, so the blast does not catch it too
#define AMAS_PVE_WIZARD_FIREBALL_SAFE_RANGE 3
/// How far the PVE wizard looks for its hat or robe when it lost them
#define AMAS_PVE_WIZARD_REGEAR_RANGE 6
/// Weight of the space wizard event in the ghost track
#define AMAS_PVE_WIZARD_EVENT_WEIGHT 3
/// Weight of the roundstart space wizard among the roundstart events
#define AMAS_PVE_WIZARD_ROUNDSTART_WEIGHT 2
/// After a Blink, the PVE wizard waits a random time in this range before it blinks again, unless it is lost in space
#define AMAS_PVE_WIZARD_BLINK_GAP_MIN (8 SECONDS)
#define AMAS_PVE_WIZARD_BLINK_GAP_MAX (15 SECONDS)
/// A Blink away from a foe only goes somewhere at least this far from them
#define AMAS_PVE_WIZARD_BLINK_CLEARANCE 3
/// How often the PVE wizard tries to get back aboard when it is out in space
#define AMAS_PVE_WIZARD_RESCUE_CHECK (2 SECONDS)
/// How far the PVE wizard looks for solid ground to drift to in a jaunt
#define AMAS_PVE_WIZARD_SAFE_GROUND_RANGE 7
/// The PVE wizard says at most one battle cry or taunt this often
#define AMAS_PVE_WIZARD_BARK_GAP (20 SECONDS)
/// After coming aboard, the PVE wizard casts the Ritual it saved points for after a random time in this range
#define AMAS_PVE_WIZARD_RITUAL_DELAY_MIN (2 MINUTES)
#define AMAS_PVE_WIZARD_RITUAL_DELAY_MAX (6 MINUTES)
/// A melee weapon at least this strong (Mjolnir, a blade) is worth closing in with, rather than backing off
#define AMAS_PVE_WIZARD_GOOD_WEAPON_FORCE 15
/// The Wizard Federation announces the PVE wizard this long before it leaves the den
#define AMAS_PVE_WIZARD_ANNOUNCE_LEAD (20 SECONDS)
/// Chance the PVE wizard shouts as it casts an attack spell
#define AMAS_PVE_WIZARD_CAST_BARK_CHANCE 45
/// Chance, and the least time between, the PVE wizard yelping when hit
#define AMAS_PVE_WIZARD_HURT_BARK_CHANCE 50
#define AMAS_PVE_WIZARD_HURT_GAP (8 SECONDS)
/// The PVE wizard taunts whoever is around after a random time in this range
#define AMAS_PVE_WIZARD_TAUNT_GAP_MIN (90 SECONDS)
#define AMAS_PVE_WIZARD_TAUNT_GAP_MAX (4 MINUTES)
/// How close an officer comes before the PVE wizard mocks them
#define AMAS_PVE_WIZARD_OFFICER_RANGE 5
/// Below this share of its health, the PVE wizard says its last words
#define AMAS_PVE_WIZARD_LAST_WORDS_HEALTH 0.1
/// How long the space wizard event waits for a ghost before the AI wizard comes instead
#define AMAS_PVE_WIZARD_SIGNUP_TIME (30 SECONDS)
/// How long the PVE wizard leaves alone someone its magic cannot touch
#define AMAS_PVE_WIZARD_AVOID_TIME (1 MINUTES)
/// Offscreen recovery (antagonists/pve/offscreen_recovery.dm): how long after the last damage an unseen NPC antagonist starts to heal
#define AMAS_PVE_RECOVERY_DELAY (45 SECONDS)
/// Share of its health it heals each second while recovering
#define AMAS_PVE_RECOVERY_RATE 0.01
/// How long it has to stay unseen and out of the fight before wounds start closing
#define AMAS_PVE_RECOVERY_INJURY_DELAY (90 SECONDS)
/// Time between closing one wound and the next
#define AMAS_PVE_RECOVERY_WOUND_GAP (10 SECONDS)
/// Blood it gets back each second once wounds start closing
#define AMAS_PVE_RECOVERY_BLOOD 2
/// How long the AI wizard waits before trying to back off again after a try
#define AMAS_PVE_WIZARD_DISENGAGE_GAP (3 SECONDS)

/// An NPC antagonist off the station proper that found no way aboard looks again after this long
#define AMAS_PVE_FOOTHOLD_RETRY (30 SECONDS)

/// The PVE wizard heads for its next rune only once the Grand Ritual is ready, or will be within this long
#define AMAS_PVE_WIZARD_RITUAL_LEAD (15 SECONDS)

/// Force at which an item counts as a real weapon for AMAS melee picks, whatever it is
#define AMAS_REAL_WEAPON_FORCE 15

/// After wrecking something for fun, the PVE wizard waits a random time in this range before the next
#define AMAS_PVE_WIZARD_VANDAL_GAP_MIN (2 MINUTES)
#define AMAS_PVE_WIZARD_VANDAL_GAP_MAX (5 MINUTES)
/// With nothing worth wrecking in sight, the PVE wizard looks again after this long
#define AMAS_PVE_WIZARD_VANDAL_RETRY (30 SECONDS)
/// Damage of the PVE wizard's kick, when it vandalises with no weapon
#define AMAS_PVE_WIZARD_KICK_DAMAGE 20

// Security and the station's anomaly alerts
/// How long an anomaly alert at a grand rune keeps officers coming
#define AMAS_ANOMALY_ALERT_TIME (4 MINUTES)
/// How many officers go to one anomaly alert at once
#define AMAS_ANOMALY_RESPONDERS 3
/// How long an officer stays and looks once it reaches an anomaly alert
#define AMAS_ANOMALY_LOOK_TIME (20 SECONDS)

/// How many miners over the usual crew AMAS sends while miners are out of action on lavaland
#define AMAS_MINER_REINFORCEMENTS 2

/// How long the core holds a door open for a unit it opened it for
#define AMAS_DOOR_HOLD_TIME (20 SECONDS)
/// How often a held door checks whether the unit is through
#define AMAS_DOOR_HOLD_CHECK (1 SECONDS)
/// How long a unit that lost its clothes waits before looking for a vendor again when it found none
#define AMAS_REDRESS_RETRY (2 MINUTES)

// How bad a vine outbreak looks to the crew. See modular_~maverick/code/modules/amas/vines.dm.
#define AMAS_VINES_NONE 0
#define AMAS_VINES_REPORTED 1
#define AMAS_VINES_SPREADING 2
#define AMAS_VINES_OVERRUN 3
// How a job takes to vines: leaves them to others, helps, or makes them its work
#define AMAS_VINE_ROLE_CREW 0
#define AMAS_VINE_ROLE_RESPONDER 1
#define AMAS_VINE_ROLE_SPECIALIST 2
/// How many tiles further a morgue outside medbay counts as, so the paramedic uses medbay's morgue unless it is far away
#define AMAS_MORGUE_NOT_MEDICAL 60
/// How close a creature that only bites may come before an officer with a working gun backs away from it while shooting
#define AMAS_CULL_KEEP_AWAY 2
/// Shots an officer spends on a creature nest before it leaves the nest for a while
#define AMAS_NEST_SHOT_BUDGET 30

/// How long a unit keeps its built-in suit out after the last reason to wear it, so it does not fold at every doorway
#define AMAS_SUIT_FOLD_DELAY (10 SECONDS)
/// How long a unit keeps its built-in suit out after a job asked for it, like a flight outside
#define AMAS_SUIT_WANTED_FOR (30 SECONDS)
/// How long an officer leaves a cuffed prisoner on a bed or stasis unit to be treated before trying to move them again
#define AMAS_PRISONER_TREATMENT_WAIT (1 MINUTES)
/// Stars for walking about in syndicate gear with nothing else to say it is a real operative: booked like contraband
#define AMAS_THREAT_GEAR_ONLY_STARS 2
/// Damage a janitor's kick does to a rat nest. Nests have 100 integrity.
#define AMAS_RAT_NEST_DAMAGE 25
/// How far into maintenance a janitor goes after a rat it sees, from where it stands
#define AMAS_JANITOR_MAINT_REACH 4
/// How long an officer has someone in view, face showing and another name on their ID, before the card stops passing as a permit
#define AMAS_STOLEN_ID_NOTICE_TIME (45 SECONDS)
/// How often engineers look again for players patching the hull, and how close to a hole a player counts as on it
#define AMAS_HULL_PLAYER_LOOK (10 SECONDS)
#define AMAS_HULL_PLAYER_RANGE 3
/// How long before a unit drags the same thing out of its way again
#define AMAS_SHOVE_AGAIN (30 SECONDS)
/// The wanted level for hacking station equipment in front of an AMAS body, like a ninja doorjacking
#define AMAS_HACK_STARS 3
/// How long a network alert from a hacked machine stays open for officers to answer
#define AMAS_HACK_ALERT_TIME (4 MINUTES)
/// How many free officers answer one network alert
#define AMAS_HACK_RESPONDERS 2
/// The wanted level for emagging a machine or door in front of an AMAS body
#define AMAS_EMAG_STARS 3
/// The wanted level for stealing in front of an AMAS body, like a spy beaming loot away
#define AMAS_THEFT_STARS 2
/// Percent chance an AMAS officer who could see an obvious crime, like hacking or emagging, notices it (Aeri: very high)
#define AMAS_NOTICE_CHANCE_SECURITY 95
/// Percent chance any other AMAS body who could see an obvious crime notices it (Aeri: fair-ish)
#define AMAS_NOTICE_CHANCE_CREW 50
/// How long before the same person is booked for the same obvious crime again, so a hallway of hacked doors is one charge
#define AMAS_OBVIOUS_CRIME_COOLDOWN (1 MINUTES)
/// How many times a recalled unit gives up on the way back home before it leaves from where it stands
#define AMAS_LEAVE_GIVE_UPS 2
/// How long a unit holds still after someone last worked on it, so the gap between two welds does not send it off
#define AMAS_HOLD_STILL_TIME (6 SECONDS)
/// How much a shove from someone in charge counts toward a grudge, against one from anyone else
#define AMAS_AUTHORITY_SHOVE_FACTOR 0.25
/// How long miners leave a tendril alone after it sent one of them home damaged
#define AMAS_MINER_TENDRIL_LOSS_SKIP (10 MINUTES)
/// Damage per second one miner's kinetic accelerator puts out against a tendril, for sizing one up
#define AMAS_MINER_KA_DPS 15
/// The longest a fight with a tendril should take before miners call it too tough for them
#define AMAS_MINER_TENDRIL_FIGHT_TIME (60 SECONDS)
/// How far back a department's setbacks count toward stepping up
#define AMAS_SETBACK_WINDOW (15 MINUTES)
/// Setbacks within the window that make a department step up: squad mode and one more standing unit
#define AMAS_SETBACK_THRESHOLD 3
/// How long a department works as a squad after it steps up
#define AMAS_SQUAD_MODE_TIME (20 MINUTES)
/// The most extra standing units a department may call for, where it sets no cap of its own
#define AMAS_STANDING_BOOST_CAP 2
/// How long a department must go without stepping up before one extra unit drops off
#define AMAS_SETBACK_RELAX_TIME (30 MINUTES)
/// How far a squadmate's fight can be for a miner to join it
#define AMAS_SQUAD_RANGE 12

// Interlink shuttle arrivals and departures (interlink.dm)
/// The station dock of the Interlink arrivals shuttle
#define AMAS_STATION_ARRIVALS_DOCK "arrivals_stationary"
/// The Interlink dock of the arrivals shuttle
#define AMAS_INTERLINK_DOCK "arrivals_shuttle"
/// Least time between two calls of the Interlink shuttle
#define AMAS_INTERLINK_CALL_GAP (10 SECONDS)
/// With the shuttle's own return switched off, how long leavers aboard wait for others before sending it off
#define AMAS_INTERLINK_BOARD_TIME (20 SECONDS)
/// How long a leaver waits at arrivals for the shuttle before leaving the old way
#define AMAS_INTERLINK_WAIT_LIMIT (3 MINUTES)
/// How often a unit checks whether it still carries a crowbar for prying dark doors (pry_doors.dm)
#define AMAS_PRY_TOOL_RECHECK (30 SECONDS)
/// How close to a failing supermatter crystal work counts as too dangerous, for anyone not running the engine
#define AMAS_FAILING_CRYSTAL_RANGE 8
/// Below this integrity, in percent, a crystal counts as failing
#define AMAS_FAILING_CRYSTAL_INTEGRITY 80
/// Share of a room's air, as gas a scrubber takes out, that makes it bad air for holofans (atmospherics_holofans.dm)
#define AMAS_BAD_AIR_FOUL 0.2
/// The most doorway holofans atmos keeps up at once
#define AMAS_DOORWAY_FANS_MAX 6
/// How far from boxed-in work a unit may stand to reach it, while nobody watches (boxed_in.dm)
#define AMAS_BOXED_REACH 3

/// How long after a grey tide ends the AMAS core shuts and unbolts the doors it left open, like an AI getting to it
#define AMAS_GREY_TIDE_FIX_DELAY (20 SECONDS)
/// How long a unit with a crowbar takes to pry the planks off a wooden barricade, the same as a player
#define AMAS_BARRICADE_PRY_TIME (2 SECONDS)
/// How long between swings for a unit beating down a wooden barricade without a crowbar
#define AMAS_BARRICADE_SWING_TIME (1.5 SECONDS)
/// The least a swing at a wooden barricade does, bare hands included
#define AMAS_BARRICADE_FIST_DAMAGE 8
/// How far a unit blocked by planks looks for a loose crowbar to pick up
#define AMAS_BARRICADE_TOOL_RANGE 4
