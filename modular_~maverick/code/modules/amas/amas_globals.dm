/**
 * AMAS keeps its shared lists here, on one datum, instead of a global each. DreamMaker allows only so many global
 * variables, and the codebase sits right at that limit: one more global var or proc static breaks the build with
 * "invalid variable" errors in some unrelated file. Each list here costs nothing toward it.
 * Read them as GLOB.amas.whatever.
 */
/datum/amas_globals

GLOBAL_DATUM_INIT(amas, /datum/amas_globals, new)
