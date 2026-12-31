// Bubber turns a body see-through (GHOST_ALPHA, 180) when its player disconnects, ghosts, suicides or takes DNR.
// Maverick keeps bodies opaque. All three Bubber paths read this define, so setting it to full alpha turns them off.
#undef GHOST_ALPHA
#define GHOST_ALPHA 255
