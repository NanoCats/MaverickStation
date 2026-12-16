/// Key stored in the privacy_policy_acceptances table when a player passes the age gate.
#define AGE_GATE_POLICY_KEY "maverick_age_gate_18"
/// Prefix of the key stored when a player agrees to the privacy policy. The policy version goes after it.
#define AGE_GATE_PRIVACY_KEY_PREFIX "maverick_privacy_v"
/// Where results are kept when the database is not available.
#define AGE_GATE_DATA_FILE "data/age_gate.json"
/// Admin ckey written on bans placed by the age gate.
#define AGE_GATE_BAN_ADMIN "age_gate"

/**
 * The welcome window every player sees before they can play: the privacy policy and the age gate.
 *
 * The age check is asked once. The privacy policy is asked again whenever MAVERICK_PRIVACY_POLICY_VERSION goes up.
 * Players under the minimum age, or over the plausible maximum, are banned.
 *
 * Only results are kept. The date of birth itself is never sent to the server,
 * the window works out the age and sends that.
 *
 * Results go to the database when it is connected and to AGE_GATE_DATA_FILE when it is not.
 */
SUBSYSTEM_DEF(age_gate)
	name = "Age Gate"
	ss_flags = SS_NO_FIRE
	/// ckeys known to have passed the age check. Checked before anything else so we only hit storage once.
	var/list/passed_ckeys = list()
	/// ckeys known to have agreed to the current privacy policy version.
	var/list/policy_ckeys = list()
	/// ckeys that passed the age check while the database was off.
	var/list/file_passed_ckeys
	/// ckey -> highest privacy policy version agreed to while the database was off.
	var/list/file_policy_versions
	/// ckeys banned while the database was off. Enforced by /world/IsBanned.
	var/list/file_underage_ckeys
	/// Open welcome windows, ckey -> /datum/age_gate_prompt
	var/list/open_prompts = list()
	/// ckeys of admins who failed the age check while testing. They may play this round, but it is not a real pass.
	var/list/test_pass_ckeys = list()
	/// Path of the privacy policy, if not the one in the config folder. Only unit tests set this.
	var/policy_file
	/// Set once admins have been told the privacy policy is missing, so they are told once per round
	var/policy_missing_reported = FALSE
	/// ckeys an admin waved past the welcome window by hand, this round only. Nothing is stored for them,
	/// so they still get the window on their next connect.
	var/list/waved_ckeys = list()

/datum/controller/subsystem/age_gate/Initialize()
	if(!CONFIG_GET(flag/maverick_age_gate))
		return SS_INIT_NO_NEED
	load_data_file()
	RegisterSignal(SSdcs, COMSIG_GLOB_PRE_JOBS_ASSIGNED, PROC_REF(unready_unchecked_players))
	if(!privacy_policy_text())
		report_missing_policy()
	return SS_INIT_SUCCESS

/// Logs that the privacy policy is missing and tells the admins online. Once per round.
/datum/controller/subsystem/age_gate/proc/report_missing_policy()
	if(policy_missing_reported)
		return
	policy_missing_reported = TRUE
	log_config("Privacy policy: [global.config.directory]/maverick/privacy_policy.txt is missing or blank. Agreements will not be recorded until it is restored.")
	message_admins("The privacy policy file is missing or blank, so players cannot agree to it. Restore config/maverick/privacy_policy.txt, or let a player in for this round with Wave Through Age Gate (Debug tab).")

/// Returns TRUE if this client still has to finish the welcome window. Only reads the cache, so it never sleeps.
/datum/controller/subsystem/age_gate/proc/needs_check(client/player)
	if(!CONFIG_GET(flag/maverick_age_gate))
		return FALSE
	if(!player)
		return FALSE
	if(waved_ckeys[player.ckey])
		return FALSE
	return needs_age(player) || needs_policy(player)

/// Returns TRUE if this client has not passed the age check yet.
/datum/controller/subsystem/age_gate/proc/needs_age(client/player)
	return !passed_ckeys[player.ckey]

/// Returns TRUE if this client has not agreed to the current privacy policy yet.
/datum/controller/subsystem/age_gate/proc/needs_policy(client/player)
	return !policy_ckeys[player.ckey]

/// Admins and the host can fail the age gate without being banned, so they can test it and cannot lock themselves out.
/datum/controller/subsystem/age_gate/proc/is_immune(client/player)
	return player.holder || GLOB.deadmins[player.ckey] || player.is_localhost()

/// Database key for the current privacy policy version.
/datum/controller/subsystem/age_gate/proc/policy_key()
	return "[AGE_GATE_PRIVACY_KEY_PREFIX][CONFIG_GET(number/maverick_privacy_policy_version)]"

/// Looks for a stored age pass and policy agreement for this ckey and caches them. Can sleep on the database.
/// Returns TRUE if nothing more is needed from this player.
/datum/controller/subsystem/age_gate/proc/lookup(ckey)
	load_data_file()
	if(file_passed_ckeys[ckey])
		passed_ckeys[ckey] = TRUE
	if(file_policy_versions[ckey] >= CONFIG_GET(number/maverick_privacy_policy_version))
		policy_ckeys[ckey] = TRUE
	sync_vetted(ckey)
	if(passed_ckeys[ckey] && policy_ckeys[ckey])
		return TRUE
	if(!SSdbcore.IsConnected())
		return FALSE

	var/datum/db_query/query = SSdbcore.NewQuery(
		"SELECT policy_key FROM [format_table_name("privacy_policy_acceptances")] WHERE ckey = :ckey AND policy_key IN (:age_key, :privacy_key)",
		list("ckey" = ckey, "age_key" = AGE_GATE_POLICY_KEY, "privacy_key" = policy_key())
	)
	if(!query.warn_execute())
		qdel(query)
		return FALSE
	while(query.NextRow())
		if(query.item[1] == AGE_GATE_POLICY_KEY)
			passed_ckeys[ckey] = TRUE
		else
			policy_ckeys[ckey] = TRUE
	qdel(query)
	sync_vetted(ckey)
	return passed_ckeys[ckey] && policy_ckeys[ckey]

/// Handles an answer from the welcome window that included an age.
// No local vars in here on purpose: adding them sets off a false unused_var warning in BYOND 516.1659 elsewhere in the codebase.
/datum/controller/subsystem/age_gate/proc/handle_answer(client/player, age)
	if(age >= CONFIG_GET(number/maverick_age_gate_minimum_age) && age <= CONFIG_GET(number/maverick_age_gate_maximum_age))
		record_pass(player)
		if(record_policy(player))
			to_chat(player, span_notice("Thanks. Welcome aboard."))
		return
	if(is_immune(player))
		// Kept for this round only, so the next real answer still counts.
		passed_ckeys[player.ckey] = TRUE
		policy_ckeys[player.ckey] = TRUE
		test_pass_ckeys[player.ckey] = TRUE
		to_chat(player, span_notice("Age verification check failed, but you're an admin, so I'll assume you're testing. Nothing was stored."))
		log_admin("Age gate: [key_name(player)] gave [describe_failed_age(age)] but is an admin or the host, so was not banned.")
		return
	ban_player(player, describe_failed_age(age))

/// Short description of a failed answer for logs and the ban reason.
/datum/controller/subsystem/age_gate/proc/describe_failed_age(age)
	if(age < CONFIG_GET(number/maverick_age_gate_minimum_age))
		return "an age under [CONFIG_GET(number/maverick_age_gate_minimum_age)]"
	return "an implausible age over [CONFIG_GET(number/maverick_age_gate_maximum_age)]"

/// Opens the welcome window for this client, or brings the open one back up.
/// test_age asks for a date of birth even if they already passed, for the Test Age Gate verb.
/datum/controller/subsystem/age_gate/proc/open_prompt(client/player, test_age = FALSE)
	if(!player?.mob)
		return
	var/datum/age_gate_prompt/prompt = open_prompts[player.ckey]
	if(QDELETED(prompt))
		prompt = new(player)
		open_prompts[player.ckey] = prompt
	if(test_age)
		prompt.ask_age = TRUE
	prompt.ui_interact(player.mob)

/// Called when a player gives an age in the allowed range.
/datum/controller/subsystem/age_gate/proc/record_pass(client/player)
	passed_ckeys[player.ckey] = TRUE
	test_pass_ckeys -= player.ckey
	log_access("Age gate: [key_name(player)] passed.")
	INVOKE_ASYNC(src, PROC_REF(store_result), player.ckey, AGE_GATE_POLICY_KEY)
	sync_vetted(player.ckey)
	INVOKE_ASYNC(src, PROC_REF(store_vetted), player.ckey)

/// Called when a player agrees to the current privacy policy. Returns FALSE and stores nothing if the policy is missing,
/// since they cannot have read it. Admins and the host may play anyway this round, so they can fix it.
/datum/controller/subsystem/age_gate/proc/record_policy(client/player)
	if(!privacy_policy_text())
		report_missing_policy()
		if(is_immune(player))
			policy_ckeys[player.ckey] = TRUE
			to_chat(player, span_warning("The privacy policy file is missing, so nothing was recorded. You may play this round as an admin. Restore config/maverick/privacy_policy.txt."))
		else
			to_chat(player, span_warning("The privacy policy could not be shown, so your agreement was not recorded. An admin has been told. You can try again once it is back."))
		return FALSE
	policy_ckeys[player.ckey] = TRUE
	log_access("Privacy policy: [key_name(player)] agreed to version [CONFIG_GET(number/maverick_privacy_policy_version)].")
	INVOKE_ASYNC(src, PROC_REF(store_result), player.ckey, policy_key())
	return TRUE

/// Stores an age pass or a policy agreement. Falls back to the data file if the database is off or fails.
/datum/controller/subsystem/age_gate/proc/store_result(ckey, result_key)
	if(SSdbcore.IsConnected())
		var/datum/db_query/query = SSdbcore.NewQuery(
			"INSERT IGNORE INTO [format_table_name("privacy_policy_acceptances")] (ckey, policy_key) VALUES (:ckey, :policy_key)",
			list("ckey" = ckey, "policy_key" = result_key)
		)
		var/stored = query.warn_execute()
		qdel(query)
		if(stored)
			return
	load_data_file()
	if(result_key == AGE_GATE_POLICY_KEY)
		file_passed_ckeys[ckey] = TRUE
	else
		file_policy_versions[ckey] = CONFIG_GET(number/maverick_privacy_policy_version)
	save_data_file()

/// Bans and kicks a player who failed the age gate. Reason is a short description of the age they gave.
/datum/controller/subsystem/age_gate/proc/ban_player(client/player, reason)
	var/ckey = player.ckey
	var/player_key = player.key
	var/player_cid = player.computer_id

	message_admins("Age gate: [key_name_admin(player)] gave [reason] and was banned automatically.")
	log_admin_private("Age gate: [key_name(player)] gave [reason] and was banned automatically.")

	to_chat_immediate(player, span_boldannounce("Age verification failed. This server is for adults only. You have been banned."))
	qdel(player)

	INVOKE_ASYNC(src, PROC_REF(store_ban), ckey, player_key, player_cid, reason)

/datum/controller/subsystem/age_gate/proc/store_ban(ckey, player_key, player_cid, reason)
	if(SSdbcore.IsConnected() && insert_db_ban(ckey, player_cid, reason))
		return
	load_data_file()
	file_underage_ckeys[ckey] = TRUE
	save_data_file()
	log_admin_private("Age gate: database unavailable, ban for [player_key] kept in [AGE_GATE_DATA_FILE].")

/// Writes a permanent server ban on the ckey and computer ID. IP is left out so housemates are not caught.
/datum/controller/subsystem/age_gate/proc/insert_db_ban(ckey, player_cid, reason)
	var/list/clients_online = GLOB.clients.Copy()
	var/list/admins_online = list()
	for(var/client/online as anything in clients_online)
		if(online.holder)
			admins_online += online

	var/list/special_columns = list(
		"bantime" = "NOW()",
		"server_ip" = "INET_ATON(?)",
		"a_ip" = "INET_ATON(?)",
	)
	var/list/ban_row = list(list(
		"server_name" = CONFIG_GET(string/serversqlname),
		"server_ip" = world.internet_address || 0,
		"server_port" = world.port,
		"round_id" = GLOB.round_id,
		"role" = "Server",
		"global_ban" = TRUE,
		"applies_to_admins" = FALSE,
		"reason" = "Automatic ban: gave [reason] at the age gate.",
		"ckey" = ckey,
		"computerid" = player_cid || null,
		"a_ckey" = AGE_GATE_BAN_ADMIN,
		"a_ip" = world.internet_address || 0,
		"a_computerid" = "",
		"who" = clients_online.Join(", "),
		"adminwho" = admins_online.Join(", "),
	))
	return SSdbcore.MassInsert(format_table_name("ban"), ban_row, warn = TRUE, special_columns = special_columns)

/// Returns TRUE if this ckey was banned by the age gate while the database was off.
/datum/controller/subsystem/age_gate/proc/is_file_banned(ckey)
	load_data_file()
	return !!file_underage_ckeys[ckey]

/datum/controller/subsystem/age_gate/proc/load_data_file()
	if(file_passed_ckeys)
		return
	file_passed_ckeys = list()
	file_policy_versions = list()
	file_underage_ckeys = list()
	if(!fexists(AGE_GATE_DATA_FILE))
		return
	var/list/contents = json_decode(rustg_file_read(AGE_GATE_DATA_FILE))
	if(!islist(contents))
		return
	for(var/ckey in contents["passed"])
		file_passed_ckeys[ckey] = TRUE
	for(var/ckey in contents["underage"])
		file_underage_ckeys[ckey] = TRUE
	var/list/policy_versions = contents["policy"]
	if(islist(policy_versions))
		file_policy_versions = policy_versions

/// Sorts an assoc list (ckey -> value) into a new list in ckey order, so it writes out alphabetically.
/datum/controller/subsystem/age_gate/proc/sort_by_ckey(list/assoc)
	. = list()
	for(var/sorted_ckey in sort_list(assoc_to_keys(assoc)))
		.[sorted_ckey] = assoc[sorted_ckey]

/// Written sorted and pretty-printed, one ckey per line, so finding and deleting a single name
/// out of a long list by hand is just scrolling to it rather than hunting through one giant line.
/datum/controller/subsystem/age_gate/proc/save_data_file()
	var/list/contents = list(
		"passed" = sort_list(assoc_to_keys(file_passed_ckeys)),
		"policy" = sort_by_ckey(file_policy_versions),
		"underage" = sort_list(assoc_to_keys(file_underage_ckeys)),
	)
	rustg_file_write(json_encode(contents, JSON_PRETTY_PRINT), AGE_GATE_DATA_FILE)

/// Safety net for lobby paths we do not gate directly. Nobody spawns at roundstart without finishing the welcome window.
/datum/controller/subsystem/age_gate/proc/unready_unchecked_players(datum/source)
	SIGNAL_HANDLER
	for(var/mob/dead/new_player/player as anything in GLOB.new_player_list)
		if(player.ready != PLAYER_READY_TO_PLAY)
			continue
		if(!needs_check(player.client))
			continue
		player.ready = PLAYER_NOT_READY
		to_chat(player, span_warning("You need to finish the welcome window before you can join a round."))

/// Clears a ckey's stored age gate pass and privacy policy agreement, from the cache, the file and the database,
/// so they are asked again on their next connect. Does not touch the vetted list, that is a separate system.
/datum/controller/subsystem/age_gate/proc/reset_ckey(ckey)
	ckey = ckey(ckey)
	passed_ckeys -= ckey
	policy_ckeys -= ckey
	test_pass_ckeys -= ckey
	waved_ckeys -= ckey
	load_data_file()
	file_passed_ckeys -= ckey
	file_policy_versions -= ckey
	save_data_file()
	if(SSdbcore.IsConnected())
		var/datum/db_query/query = SSdbcore.NewQuery(
			"DELETE FROM [format_table_name("privacy_policy_acceptances")] WHERE ckey = :ckey",
			list("ckey" = ckey),
		)
		query.warn_execute()
		qdel(query)
	var/client/player = GLOB.directory[ckey]
	if(player)
		player.is_vetted = null // re-derive on next check, in case it was ever set from this pass

ADMIN_VERB(reset_age_gate, R_ADMIN, "Reset Age Gate (one ckey)", "Clears the stored age gate pass and privacy policy agreement for ONE ckey you name, so just that player goes through the welcome window again next connect. Everyone else's records are untouched. Does not touch the vetted list.", ADMIN_CATEGORY_DEBUG)
	var/target_ckey = tgui_input_text(usr, "ckey to reset (this player only, nobody else is affected)", "Reset Age Gate")
	if(!length(target_ckey))
		return
	target_ckey = ckey(target_ckey)
	SSage_gate.reset_ckey(target_ckey)
	message_admins("[usr] reset the age gate pass for ckey [target_ckey] only.")
	log_admin("[key_name(usr)] reset the age gate pass for ckey [target_ckey] only.")

/// Lets one player past the welcome window for this round only, on an admin's word. Stores no age pass, no policy
/// agreement and no vetting, so they get the window again on their next connect.
/datum/controller/subsystem/age_gate/proc/wave_through(ckey, admin_name, reason)
	waved_ckeys[ckey] = TRUE
	var/datum/age_gate_prompt/prompt = open_prompts[ckey]
	if(!QDELETED(prompt))
		prompt.answered = TRUE // so closing it does not reopen it
		SStgui.close_uis(prompt)
		qdel(prompt)
	log_admin("Age gate: [admin_name] waved [ckey] past the welcome window for this round. Reason: [reason]")
	message_admins("Age gate: [admin_name] waved [ckey] past the welcome window for this round. Reason: [reason]")
	var/client/player = GLOB.directory[ckey]
	if(player)
		to_chat(player, span_notice("An admin let you past the welcome window for this round. Nothing was recorded, so you will see it again next time you connect."))

ADMIN_VERB(wave_through_age_gate, R_ADMIN, "Wave Through Age Gate", "Lets ONE connected player past the age check and privacy policy window for this round only, for example while the policy file is missing. Logs who and why. Stores nothing, so they see the window again next connect.", ADMIN_CATEGORY_DEBUG)
	var/list/waiting = list()
	for(var/client/player as anything in GLOB.clients)
		if(SSage_gate.needs_check(player))
			waiting[player.key] = player.ckey
	if(!length(waiting))
		to_chat(user, span_notice("Nobody online is waiting on the welcome window."))
		return
	var/picked = tgui_input_list(user, "Who should skip the welcome window this round?", "Wave Through", waiting)
	if(!picked)
		return
	var/reason = tgui_input_text(user, "Why? This goes in the admin log.", "Wave Through Age Gate")
	if(!length(reason))
		return
	SSage_gate.wave_through(waiting[picked], key_name(user), reason)
	BLACKBOX_LOG_ADMIN_VERB("Wave Through Age Gate")

#undef AGE_GATE_POLICY_KEY
#undef AGE_GATE_PRIVACY_KEY_PREFIX
#undef AGE_GATE_DATA_FILE
#undef AGE_GATE_BAN_ADMIN
