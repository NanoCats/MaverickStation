/**
 * Local database host support (Local MicroDB).
 *
 * TG's ezdb tool (tools/ezdb) sets up a portable MariaDB in db/ and writes config/ezdb.txt,
 * which sets DB_DAEMON. The database subsystem (TG) then starts that daemon on the first
 * connection and stops it in Shutdown(). This file changes three things for a server
 * hosted from a home PC:
 *
 * - The daemon path is quoted, so a repo folder with a space in its path works.
 * - The game waits for a daemon it just started before it asks for a round ID, so the
 *   first round after a cold start gets one.
 * - The daemon keeps running between rounds. Shutdown() runs on every round reboot, and
 *   stopping it there made each new round race the restart. HOST_SERVER.cmd stops it when
 *   Dream Daemon closes; otherwise it stops with tools/microdb/stop_database.bat.
 *
 * Nothing here runs unless DB_DAEMON is set, so a real SQL server behaves as before.
 */

/// Seconds to wait at boot for a local database (DB_DAEMON) to accept connections before giving up.
/datum/config_entry/number/maverick_db_daemon_wait
	default = 30
	integer = TRUE
	min_val = 0

/datum/controller/subsystem/dbcore/InitializeRound()
	if(CONFIG_GET(flag/sql_enabled) && CONFIG_GET(string/db_daemon))
		wait_for_db_daemon()
	return ..()

/// Starts the local database if needed and waits until it accepts connections. Returns TRUE when it does.
/datum/controller/subsystem/dbcore/proc/wait_for_db_daemon()
	start_db_daemon()
	var/deadline = REALTIMEOFDAY + CONFIG_GET(number/maverick_db_daemon_wait) * 1 SECONDS
	while(!db_daemon_reachable())
		if(REALTIMEOFDAY >= deadline)
			log_world("Local database did not accept connections within [CONFIG_GET(number/maverick_db_daemon_wait)] seconds.")
			return FALSE
		sleep(0.5 SECONDS)
	return TRUE

/// Opens and closes a throwaway connection with the configured login. Logs nothing, so polling does not fill sql.log.
/datum/controller/subsystem/dbcore/proc/db_daemon_reachable()
	if(IsAdminAdvancedProcCall())
		return FALSE
	var/list/result = json_decode(rustg_sql_connect_pool(json_encode(list(
		"host" = CONFIG_GET(string/address),
		"port" = CONFIG_GET(number/port),
		"user" = CONFIG_GET(string/feedback_login),
		"pass" = CONFIG_GET(string/feedback_password),
		"db_name" = CONFIG_GET(string/feedback_database),
		"read_timeout" = 5,
		"write_timeout" = 5,
		"min_threads" = 1,
		"max_threads" = 1,
	))))
	if(result?["status"] != "ok")
		return FALSE
	rustg_sql_disconnect_pool(result["handle"])
	return TRUE

// Replaces TG's proc instead of calling it, because TG's version passes the daemon path to the shell unquoted.
/datum/controller/subsystem/dbcore/start_db_daemon()
	set waitfor = FALSE

	if(db_daemon_started)
		return
	var/daemon = CONFIG_GET(string/db_daemon)
	if(!daemon)
		return
	db_daemon_started = TRUE

	// Still running from an earlier round, or started by HOST_SERVER.cmd.
	if(db_daemon_reachable())
		return

	if(!fexists(daemon))
		log_world("Configured DB_DAEMON does not exist: [daemon]. Run tools/ezdb/ezdb.bat again.")
		return

	log_world("Starting the local database.")
	var/list/result = world.shelleo("echo Local database for the game server. Do not close this window. && \"[daemon]\" --port=[CONFIG_GET(number/port)] --bind-address=127.0.0.1")
	// The shell returns when the daemon exits. 0 and 1 are normal stops.
	var/result_code = result[1]
	if(result_code && result_code != 1)
		log_world("Local database exited with code [result_code]: [result[3]]")

// Keeps the local database running between rounds. See the header of this file.
/datum/controller/subsystem/dbcore/stop_db_daemon()
	return
