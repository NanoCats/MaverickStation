// MaverickStation runs TG's full heretic. Bubberstation's "Acolyte" rework is cut from the build
// (maverick/angle_grinder.txt, veto in maverick/upstream_vetoes.md).
// Bubber left hooks for it in telecomms, the supermatter and a unit test. They still compile
// against the vars and procs below, which keep those hooks switched off.

/// The Acolyte telecomms curse. Nothing turns it on in Maverick.
GLOBAL_VAR_INIT(processors_cursed, FALSE)

/// Called by Bubber's broadcasting edit for every hearer. The curse it applied is cut.
/datum/signal/subspace/vocal/proc/on_heard(atom/movable/hearer)
	return

/obj/machinery/power/supermatter_crystal
	/// The Acolyte supermatter ritual. Nothing sets it in Maverick.
	var/cursed = FALSE

/datum/heretic_knowledge
	/// Bubber's unit test skips knowledge marked unreachable. TG heretic has none.
	var/unreachable = FALSE
