/// Lazylist of the last few navbeacons a patrolling bot reached, oldest first
#define BB_BOT_RECENT_BEACONS "bot_recent_beacons"
/// How many reached beacons a patrolling bot remembers. Nearest-beacon fallback skips these,
/// so a bot at the end of a broken patrol chain can't bounce between the same two beacons forever.
#define BOT_RECENT_BEACON_MEMORY 3

/// Steps of path budget a bot search allows per tile of search radius. A target four tiles away
/// behind a counter or a U-shaped wall can need a walk of four times that to reach.
#define MAVERICK_BOT_PATH_PER_TILE 4
/// Set to the current suspect once a securitron's step-toward chase has stalled on them.
/// While it matches BB_CURRENT_TARGET, the chase plans a real route instead.
#define BB_MAVERICK_PURSUIT_PLANNED "maverick_pursuit_planned"
