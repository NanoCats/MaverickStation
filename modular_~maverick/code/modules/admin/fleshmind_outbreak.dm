/**
 * Start Fleshmind Outbreak: a Debug verb that drops a wireweed core so admins can test the Fleshmind without waiting
 * for its event, and without a ghost to take the Wirepriest role.
 *
 * The core and everything it grows are Bubber's code (modular_zubbers/code/game/gamemodes/fleshmind/). This verb only
 * places a core, either where the event's own fallback would put it or under the admin, and hands admins a jump link.
 * For the full event, with the Wirepriest ghost poll and the delayed announcement, use Trigger Event instead.
 */
ADMIN_VERB(start_fleshmind_outbreak, R_DEBUG, "Start Fleshmind Outbreak", "Spawns a wireweed core at a spot the Fleshmind event could pick, or under you, and posts a jump link for admins. No Wirepriest.", ADMIN_CATEGORY_DEBUG)
	var/where = tgui_alert(user, "Where should the wireweed core go?", "Start Fleshmind Outbreak", list("Event spot", "Under me", "Cancel"))
	if(isnull(where) || where == "Cancel")
		return
	var/turf/spawn_turf = maverick_fleshmind_outbreak_turf(where == "Under me" ? get_turf(user.mob) : null)
	if(isnull(spawn_turf))
		to_chat(user, span_warning("No valid spot for a wireweed core. It needs a clear, solid floor[where == "Under me" ? "" : " on the station, away from players"]."))
		return
	var/announce = tgui_alert(user, "Announce the outbreak to the crew, the way the event does?", "Start Fleshmind Outbreak", list("Announce", "Silent"))
	var/obj/structure/fleshmind/structure/core/new_core = new(spawn_turf)
	if(announce == "Announce")
		priority_announce("Confirmed outbreak of level CLASSIFIED biohazard aboard [station_name()]. Station quarantine subroutines activated.", "Critical Biohazard Alert", ANNOUNCER_MUTANTS)
	message_admins("[key_name_admin(user)] started a Fleshmind outbreak ([new_core.name]) at [ADMIN_VERBOSEJMP(new_core)].")
	log_admin("[key_name(user)] started a Fleshmind outbreak at [AREACOORD(new_core)].")
	BLACKBOX_LOG_ADMIN_VERB("Start Fleshmind Outbreak")

/**
 * Where an admin-started outbreak goes. With a requested turf it checks that turf. Without one it asks the Fleshmind
 * event's own spot picker, which prefers maintenance and quiet rooms away from players. Returns null if nothing fits.
 */
/proc/maverick_fleshmind_outbreak_turf(turf/requested)
	if(requested)
		if(requested.density || isgroundlessturf(requested) || (locate(/obj/structure/fleshmind/structure/core) in requested))
			return null
		return requested
	return wireweed_get_valid_loc()
