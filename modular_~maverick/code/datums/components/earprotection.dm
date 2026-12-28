// Upstream changed the ear protection component to take a protection amount instead of a list of slots.
// About ten Skyrat and Bubber items still pass the old slot list, which then ended up added to a number
// and runtimed every time a flashbang checked their wearer. Treat a slot list as normal ear protection.
/datum/component/wearertargeting/earprotection/Initialize(protection_amount = EAR_PROTECTION_NORMAL)
	if(islist(protection_amount))
		protection_amount = EAR_PROTECTION_NORMAL
	return ..(protection_amount)
