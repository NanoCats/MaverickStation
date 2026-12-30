/**
 * Both shrieks run off the organic capacitor (changeling_attrition.dm): a shriek needs a full capacitor and empties it.
 * Owning either shriek also grants EMP protection.
 *
 * A refused shriek returns FALSE from can_sting, so try_to_sting returns FALSE without side effects. The AMAS changeling
 * calls try_to_sting directly and treats FALSE as "did not work".
 */
/datum/action/changeling/resonant_shriek/can_sting(mob/living/user, mob/living/target)
	. = ..()
	if(!.)
		return
	var/datum/antagonist/changeling/ling = IS_CHANGELING(user)
	return ling?.check_organic_capacitor(user)

/datum/action/changeling/resonant_shriek/try_to_sting(mob/living/user, mob/living/target)
	. = ..()
	if(.)
		var/datum/antagonist/changeling/ling = IS_CHANGELING(user)
		ling?.drain_organic_capacitor()

/datum/action/changeling/resonant_shriek/on_purchase(mob/user, is_respec)
	. = ..()
	update_changeling_emp_shield(user)

/datum/action/changeling/resonant_shriek/Remove(mob/remove_from)
	. = ..()
	update_changeling_emp_shield(remove_from)

/datum/action/changeling/dissonant_shriek/can_sting(mob/living/user, mob/living/target)
	. = ..()
	if(!.)
		return
	var/datum/antagonist/changeling/ling = IS_CHANGELING(user)
	return ling?.check_organic_capacitor(user)

/datum/action/changeling/dissonant_shriek/try_to_sting(mob/living/user, mob/living/target)
	. = ..()
	if(.)
		var/datum/antagonist/changeling/ling = IS_CHANGELING(user)
		ling?.drain_organic_capacitor()

/datum/action/changeling/dissonant_shriek/on_purchase(mob/user, is_respec)
	. = ..()
	update_changeling_emp_shield(user)

/datum/action/changeling/dissonant_shriek/Remove(mob/remove_from)
	. = ..()
	update_changeling_emp_shield(remove_from)
