/// Light fixtures that went dark during the round: broken, burned out or emptied. Lights that started dark are left out,
/// because maps leave some rooms dark on purpose.
GLOBAL_LIST_EMPTY(amas_dark_lights)

/// Notes a light that just went dark, once the round is running
/obj/machinery/light/proc/amas_note_dark(old_status)
	if(old_status != LIGHT_OK || status == LIGHT_OK || !SSticker.HasRoundStarted())
		return
	GLOB.amas_dark_lights |= src

/obj/machinery/light/break_light_tube(skip_sound_and_sparks = FALSE)
	var/old_status = status
	. = ..()
	amas_note_dark(old_status)

/obj/machinery/light/burn_out()
	var/old_status = status
	. = ..()
	amas_note_dark(old_status)

/obj/machinery/light/drop_light_tube(mob/user)
	var/old_status = status
	. = ..()
	amas_note_dark(old_status)

/obj/machinery/light/Destroy()
	GLOB.amas_dark_lights -= src
	return ..()
