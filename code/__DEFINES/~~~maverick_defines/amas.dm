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
