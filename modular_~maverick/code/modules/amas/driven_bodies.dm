/**
 * An admin can take over an AMAS unit or an NPC antagonist and hand it back. When the player leaves the body, Bubber
 * turns a keyless human see-through and Skyrat puts the SSD sign over it. Both are meant for a player who logged off.
 * The brain drives the body again from then on, so neither applies. Snapshot 128: the NPC wizard stayed see-through
 * after an admin let go of it.
 */
/mob/living/carbon/human/Logout()
	. = ..()
	if(!amas_drives_body(src))
		return
	alpha = 255
	set_ssd_indicator(FALSE)

/// Whether an AMAS brain, crew or NPC antagonist, runs this body when no player is in it
/proc/amas_drives_body(mob/living/body)
	return !isnull(GLOB.amas_pve_brains[body]) || !isnull(SSamas.brain_of(body))
