// A voidwalker leaves each window it passes soft and wobbly for a few seconds. The timer that firms it up again belonged
// to the voidwalker's component, so a voidwalker that died or was deleted in those seconds left the window soft and
// wobbling for the rest of the round. A global timer, one per window, firms it up whatever happens to the voidwalker.

/datum/component/glass_passer/blomperize(obj/structure/structure)
	if(structure.density)
		structure.density = FALSE
		apply_wibbly_filters(structure)
	// Passing back through before it firms up starts the wait over, instead of stacking a second timer.
	// The timer is keyed by the window's ref, since unique timers tell their arguments apart by text and every window has the same name.
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(maverick_firm_up_glass_ref), REF(structure)), deform_glass, TIMER_UNIQUE|TIMER_OVERRIDE)

/datum/component/glass_passer/unblomperize(obj/structure/structure)
	maverick_firm_up_glass(structure)

/proc/maverick_firm_up_glass_ref(structure_ref)
	var/obj/structure/structure = locate(structure_ref)
	if(istype(structure, /obj/structure/window) || istype(structure, /obj/structure/grille))
		maverick_firm_up_glass(structure)

/// Makes a window a voidwalker went through solid and still again
/proc/maverick_firm_up_glass(obj/structure/structure)
	if(QDELETED(structure))
		return
	structure.density = initial(structure.density)
	remove_wibbly_filters(structure, 0.5 SECONDS)
