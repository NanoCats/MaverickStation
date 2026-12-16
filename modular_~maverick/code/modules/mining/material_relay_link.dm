/**
 * The bluespace material relay as a general silo link: any machine in the same room as a working relay can be linked to
 * the station's ore silo with a multitool, the same way as on the station, even off the station's levels. A rapid
 * construction fabricator built in the Lavaland production wing can then draw on station materials.
 * If the relay goes down, linked machines in that room are cut off until it comes back.
 */
/datum/remote_materials/check_z_level(obj/silo_to_check = silo)
	. = ..()
	if(. || isnull(silo_to_check))
		return
	return !isnull(material_relay_for(silo_to_check))

/datum/remote_materials/on_hold()
	if(isnull(silo))
		return FALSE
	if(!is_valid_z_level(get_turf(silo), get_turf(parent)))
		return isnull(material_relay_for(silo)) || silo.holds[src]
	return ..()

/// The working relay in our machine's room that reaches this silo, or null. A relay never counts as its own link.
/datum/remote_materials/proc/material_relay_for(obj/silo_to_check)
	var/atom/movable/machine = parent
	if(!istype(machine) || !isturf(machine.loc) || istype(machine, /obj/machinery/bluespace_material_relay))
		return null
	for(var/obj/machinery/bluespace_material_relay/relay as anything in boulder_line_equipment(machine, /obj/machinery/bluespace_material_relay))
		if(relay.online() && relay.link.silo == silo_to_check)
			return relay
	return null
