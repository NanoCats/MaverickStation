// The auto-wash action keeps one shared callback that points at whichever action made it first.
// That callback kept the first action alive forever once its janitor borg was gone.
// Let it go with the action, and the next action makes a fresh one.
/datum/action/toggle_buffer/Destroy()
	if(allow_buffer_activate?.object == src)
		allow_buffer_activate = null
	return ..()
