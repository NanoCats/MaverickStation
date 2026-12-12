// Custom MULEbot auto delivery (modular_~maverick/code/modules/mob/living/basic/bots/mulebot)

/// No delivery job.
#define MULE_JOB_NONE 0
/// Driving to an Auto Deliver crate in the cargo bay.
#define MULE_JOB_FETCH 1
/// Carrying the crate down the delivery ladder.
#define MULE_JOB_DELIVER 2
/// Heading back to the cargo bay, with or without the crate.
#define MULE_JOB_RETURN 3

/// How often an idle custom MULE looks for Auto Deliver crates.
#define MULE_JOB_SCAN_COOLDOWN (10 SECONDS)
/// How long a crate is skipped after a MULE fails to reach it.
#define MULE_CRATE_RETRY_DELAY (2 MINUTES)
/// Shortest gap between two radio calls for help from one MULE.
#define MULE_HELP_COOLDOWN (60 SECONDS)
/// Shortest gap between two local flavour lines from one MULE.
#define MULE_CHATTER_COOLDOWN (20 SECONDS)
/// How far around the goal room a MULE looks for a hallway spot.
#define MULE_HALLWAY_SEARCH_RANGE 10
