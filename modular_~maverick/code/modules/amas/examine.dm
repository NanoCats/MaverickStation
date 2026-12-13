/**
 * Nobody on the station controls an AMAS body, so the game would call an automaton catatonic and a cyborg in stand-by.
 * Both are wrong: a program is running it. The brain adds its own line saying so, and these take the wrong one out.
 */
/mob/living/carbon/human/examine(mob/user)
	. = ..()
	if(SSamas.brain_of(src))
		amas_drop_examine_line(., "totally catatonic")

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
