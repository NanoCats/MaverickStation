// Respawn mode 2 (ALLOW_RESPAWN 2) stops anyone from late joining as a character they already played this round.
// Admins can choose to skip that rule, the same way they can skip the respawn wait.

/mob/dead/new_player/AttemptLateSpawn(rank)
	if(CONFIG_GET(flag/allow_respawn) != RESPAWN_FLAG_NEW_CHARACTER || !client || !persistent_client)
		return ..()
	var/slot = "[client.prefs.default_slot]"
	if(!(slot in persistent_client.joined_as_slots) || !check_rights_for(client, R_ADMIN))
		return ..()
	if(tgui_alert(src, "You already played this character this round. Do you want to use your permissions to join as them again?", "Late Join", list("Yes", "No")) != "Yes")
		return FALSE
	// Take the slot off the played list for the upstream check. A successful join adds it back.
	var/datum/persistent_client/player = persistent_client
	var/admin_name = key_name(src)
	LAZYREMOVE(player.joined_as_slots, slot)
	. = ..()
	if(slot in player.joined_as_slots)
		log_admin("[admin_name] used admin permissions to late join again as a character they already played this round.")
		return
	LAZYADD(player.joined_as_slots, slot)
