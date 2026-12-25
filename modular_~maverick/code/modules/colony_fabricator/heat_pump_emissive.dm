// The colony fabricator heat pump art has no emissive states, but the space heater code asks for
// "heat_pump-<mode>-emissive" whenever the machine is on. This copy of the art adds them: masks of the
// lit coils and power button, derived from the existing frames by tools/maverick_icons/heat_pump_emissive.py.
// The heat frames are recoloured from red to orange in this copy, since an emissive glows in the sprite's own colour.
// Rerun that script if the upstream heat pump art changes.

/obj/machinery/space_heater/heat_pump
	icon = 'modular_~maverick/icons/obj/machines/heat_pump.dmi'

/obj/item/wallframe/heat_pump
	icon = 'modular_~maverick/icons/obj/machines/heat_pump.dmi'
