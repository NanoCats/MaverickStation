/datum/quirk/latexified
	name = "Latexified"
	desc = "Gmph?! You got covered in some kind of weird bio-latex at some point, this is your life now."
	icon = FA_ICON_FILL_DRIP
	value = 0
	medical_record_text = "Patient is sealed in a layer of black bio-latex. Does not require air."
	erp_quirk = TRUE

/// Taking the quirk is the opt-in, so it skips the Object transformation pref. The size prefs still apply.
/datum/quirk/latexified/add_unique(client/client_source)
	if(CONFIG_GET(flag/disable_lewd_items))
		return
	var/datum/component/rubberization/coating = quirk_holder.AddComponent(/datum/component/rubberization)
	coating.start_sealed()

/datum/quirk/latexified/remove()
	qdel(quirk_holder.GetComponent(/datum/component/rubberization))
