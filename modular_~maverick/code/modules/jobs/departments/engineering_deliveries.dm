// Engineering's deliveries go to its foyer first. TG lists the main room first, and on Delta that sent crates
// through the delivery window in maintenance, where engineers could not reach them. Maps without a lobby
// (Meta, Box, Tram, Moonstation) still use the main room.
/datum/job_department/engineering
	department_delivery_areas = list(
		/area/station/engineering/lobby,
		/area/station/engineering/main,
	)
