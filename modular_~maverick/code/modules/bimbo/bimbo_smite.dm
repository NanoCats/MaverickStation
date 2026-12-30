/**
 * Admin smite: a full bimbofication. It still respects the target's Bimbofication pref.
 * The reality overwrite plays out over the same twelve stage onset as a hardcore quirk spawn, about a minute, then blacks them out.
 * Max Intensity Only is still instant.
 */
/datum/smite/bimbofication
	name = "Bimbofication"
	smite_flags = SMITE_DIVINE
	/// TRUE for the full reality overwrite (clothes, ID, blackout). FALSE only maxes out the bimbo intensity.
	var/full_overwrite = TRUE

/datum/smite/bimbofication/configure(client/user)
	var/choice = tgui_alert(user, "How far should it go?", "Bimbofication", list("Reality Overwrite", "Max Intensity Only"))
	if(!choice)
		return FALSE
	full_overwrite = (choice == "Reality Overwrite")

/datum/smite/bimbofication/effect(client/user, mob/living/target)
	var/mob/living/carbon/human/victim = target
	if(!istype(victim))
		to_chat(user, span_warning("Only humans can be bimbofied."), confidential = TRUE)
		return
	if(!victim.mob_consents(/datum/preference/toggle/erp/bimbofication))
		to_chat(user, span_warning("[key_name_admin(victim)] has the Bimbofication pref turned off. Nothing happened."), confidential = TRUE)
		return
	var/datum/component/bimbo/bimbo = victim.GetComponent(/datum/component/bimbo) || victim.AddComponent(/datum/component/bimbo)
	if(!bimbo)
		return
	. = ..()
	bimbo.adjust_bonus(BIMBO_MAX_INTENSITY)
	if(full_overwrite)
		bimbo.start_smite_onset()
	else
		// Each step checks its own pref: hair, figure, then breasts
		for(var/i in 1 to 3)
			if(!bimbo.makeover_step(BIMBO_RAY_BLONDE_COLOR))
				break
		bimbo.enforce_size_floor(instant = TRUE)
		bimbo_heart_burst(get_turf(victim))
		to_chat(victim, span_userlove(span_big("A wave of pink washes through your head, and every thought you had floats right out of it!")))

/// Runs the hardcore onset, then the reality overwrite. Does nothing if an onset is already running.
/datum/component/bimbo/proc/start_smite_onset()
	if(transforming || hardcore)
		return FALSE
	// The onset grows the body on cue, so hold the gradual growth until it is done
	transforming = TRUE
	refresh()
	hardcore_onset_step(1)
	return TRUE
