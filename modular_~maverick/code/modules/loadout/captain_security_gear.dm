// The Captain has every Security access, so they can take loadout gear that is locked to Security.
// Only items open to regular officers count, so gear locked to one role (like the Detective) stays locked.

/datum/loadout_item/New(category)
	. = ..()
	if((JOB_SECURITY_OFFICER in restricted_roles) && !(JOB_CAPTAIN in restricted_roles))
		restricted_roles += JOB_CAPTAIN
