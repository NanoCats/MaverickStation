// The RCD's simple circuits upgrade puts a board or a cell into an APC, an air or fire alarm, or a firelock frame.
// TG's rcd_create() overwrites the result's mode with whatever design is selected, while these rcd_act() procs only
// fill when that mode is the wall frame one (or, for firelock frames, the window one, by a bit mixup). With any other
// design selected the RCD ran its full progress bar and then failed with no message. Here any building mode fills.
// Deconstruct mode is left as it was.

/// Turns any building mode into the one the fill code expects
/proc/rcd_circuit_fill_mode(list/rcd_data, fill_mode)
	if(rcd_data[RCD_DESIGN_MODE] != RCD_DECONSTRUCT)
		rcd_data[RCD_DESIGN_MODE] = fill_mode

/obj/machinery/power/apc/rcd_act(mob/user, obj/item/construction/rcd/the_rcd, list/rcd_data)
	rcd_circuit_fill_mode(rcd_data, RCD_WALLFRAME)
	return ..()

/obj/machinery/airalarm/rcd_act(mob/user, obj/item/construction/rcd/the_rcd, list/rcd_data)
	rcd_circuit_fill_mode(rcd_data, RCD_WALLFRAME)
	return ..()

/obj/machinery/firealarm/rcd_act(mob/user, obj/item/construction/rcd/the_rcd, list/rcd_data)
	rcd_circuit_fill_mode(rcd_data, RCD_WALLFRAME)
	return ..()

/obj/structure/firelock_frame/rcd_act(mob/user, obj/item/construction/rcd/the_rcd, list/rcd_data)
	rcd_circuit_fill_mode(rcd_data, RCD_UPGRADE_SIMPLE_CIRCUITS)
	return ..()
