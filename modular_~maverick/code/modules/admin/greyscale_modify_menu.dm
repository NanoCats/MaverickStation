// Lets the GAGS Color Configuration menu recover when its preview image fails to load.
// The tgui Image gives up after a few failed retries, so the menu gets a manual refresh that
// re-sends the preview asset and gives the Image a new key, which remounts it with fresh retries.

/datum/greyscale_modify_menu
	/// How many times the user asked to reload the preview. The tgui side keys the preview image on it.
	var/preview_reloads = 0

/datum/greyscale_modify_menu/ui_data(mob/user)
	. = ..()
	if(length(.))
		.["preview_reloads"] = preview_reloads

/// The component style menu builds its own data without calling the parent, so it needs the field too
/datum/greyscale_modify_menu/component_style/ui_data(mob/user)
	. = ..()
	if(length(.))
		.["preview_reloads"] = preview_reloads

/datum/greyscale_modify_menu/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action != "reload_preview")
		return
	forget_preview_asset()
	preview_reloads++
	queue_refresh()
	return TRUE

/// Returns the client that receives the preview assets.
/// The user var is typed as a client, but the loadout and vending menus store a mob in it.
/datum/greyscale_modify_menu/proc/get_preview_client()
	if(istype(user, /client))
		return user
	if(ismob(user))
		var/mob/user_mob = user
		return user_mob.client
	return null

/// Removes the preview images from the client's sent asset list, so the next refresh sends them again
/datum/greyscale_modify_menu/proc/forget_preview_asset()
	var/client/preview_client = get_preview_client()
	if(!preview_client || !length(sprite_data))
		return
	var/list/preview_urls = list()
	if(sprite_data["finished"])
		preview_urls += sprite_data["finished"]
	var/list/steps = sprite_data["steps"]
	if(islist(steps))
		for(var/list/step in steps)
			if(step["layer"])
				preview_urls += step["layer"]
			if(step["result"])
				preview_urls += step["result"]
	for(var/preview_url in preview_urls)
		preview_client.sent_assets -= url_decode(preview_url)
