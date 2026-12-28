// When the holodeck console goes away it gives the holodeck area list(AREA_USAGE_LEN) for power use.
// That makes a list holding the number 7, not seven empty slots, so the next light or machine in the
// holodeck that adds or removes static power runtimes with "list index out of bounds" in areas.dm.
// Give the area a proper power list instead.

/obj/machinery/computer/holodeck/Destroy()
	var/area/station/holodeck/holodeck_area = linked
	. = ..()
	if(holodeck_area && length(holodeck_area.energy_usage) < AREA_USAGE_LEN)
		holodeck_area.energy_usage = new /list(AREA_USAGE_LEN)
