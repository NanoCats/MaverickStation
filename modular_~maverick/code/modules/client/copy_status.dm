/**
 * Copy Status: the Status tab redraws every couple of seconds and drops any text you had selected.
 * This verb opens a still copy of it in a window, where it can be selected and copied at leisure.
 */
/client/verb/copy_status()
	set name = "Copy Status"
	set category = "OOC"
	set desc = "Open a copy of the Status tab that you can select and copy."

	var/text = maverick_status_text(src)
	if(!text)
		to_chat(src, span_warning("The Status tab has not loaded yet. Try again in a moment."))
		return
	var/datum/browser/popup = new(mob, "maverick_copy_status", "Status", 460, 520)
	popup.set_content("<textarea readonly onfocus='this.select()' style='width:100%;height:440px;font-family:monospace;'>[html_encode(text)]</textarea><div>Click the box, then copy with Ctrl+C.</div>")
	popup.open()

/// The Status tab as plain text, one line per entry. Links keep their label and drop the action.
/proc/maverick_status_text(client/viewer)
	var/list/entries = list()
	var/use_twelve_hour = SSstatpanels.global_data_twelve_hour && viewer.prefs?.read_preference(/datum/preference/toggle/twelve_hour)
	var/list/global_entries = use_twelve_hour ? SSstatpanels.global_data_twelve_hour : SSstatpanels.global_data
	if(!length(global_entries))
		return null
	entries += global_entries
	var/list/mob_entries = viewer.mob?.get_status_tab_items()
	if(length(mob_entries))
		entries += mob_entries
	return maverick_flatten_status(entries)

/// Turns stat panel entries into text. Links keep their label, and "same_line" parts join the line above.
/proc/maverick_flatten_status(list/entries)
	var/list/lines = list()
	for(var/entry in entries)
		if(!islist(entry))
			lines += "[entry]"
			continue
		var/list/parts = entry
		if(!length(parts))
			continue
		if(parts[1] == "same_line")
			var/label = length(parts) >= 2 ? "[parts[2]]" : ""
			if(length(lines))
				lines[length(lines)] += label
			else
				lines += label
			continue
		lines += "[parts[1]][length(parts) >= 3 ? parts[2] : ""]"
	return jointext(lines, "\n")
