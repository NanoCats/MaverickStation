/**
 * The security cyborg's energy gun, put back.
 *
 * Upstream took the security cyborg's lethal gun away and left it a disabler only. A security cyborg has to deal with
 * things a disabler does nothing to, like a carp, a blob or a changeling who shrugs off stuns, so it gets a
 * two mode energy gun again: disable and kill, drawn from its own cell like the disabler was.
 */
/obj/item/gun/energy/e_gun/cyborg
	name = "cyborg energy gun"
	desc = "An integrated energy gun with two settings, disable and kill, that draws from a cyborg's power cell."
	can_charge = FALSE
	use_cyborg_cell = TRUE

/obj/item/gun/energy/e_gun/cyborg/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/empprotection, EMP_PROTECT_ALL)

/obj/item/robot_model/security/Initialize(mapload)
	basic_modules -= /obj/item/gun/energy/disabler/cyborg
	basic_modules |= /obj/item/gun/energy/e_gun/cyborg
	return ..()
