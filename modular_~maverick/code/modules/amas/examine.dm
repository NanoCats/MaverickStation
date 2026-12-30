/**
 * Nobody on the station controls an AMAS body, so the game would call an automaton catatonic and a cyborg in stand-by.
 * Both are wrong: a program is running it. The brain adds its own line saying so, and these take the wrong one out.
 * A body whose player left after taking it over gets Bubber's "absent-minded stare" line too; that goes as well.
 */
/mob/living/carbon/human/examine(mob/user)
	. = ..()
	// NPC antagonists too, and a body an admin took over and left: the brain runs it again, so it is neither catatonic
	// nor a player who logged off. Round two of snapshot 128 had both lines on bodies the brain was running.
	if(!client && amas_drives_body(src))
		amas_drop_examine_line(., "totally catatonic")
		amas_drop_examine_line(., "absent-minded stare")

/mob/living/silicon/robot/examine(mob/user)
	. = ..()
	if(SSamas.brain_of(src))
		amas_drop_examine_line(., "stand-by mode")

/// Takes the first examine line holding this text out of the list
/proc/amas_drop_examine_line(list/lines, text)
	for(var/line in lines)
		if(findtext(line, text))
			lines -= line
			return
