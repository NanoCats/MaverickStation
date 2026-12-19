/// Watches how many messes are lying around the station's rooms and halls
/datum/amas_watchdog/cleanliness
	name = "Cleanliness"
	dispatch_job = /datum/job/janitor
	dispatch_automaton_brain = /datum/amas_brain/janitor
	dispatch_unit_model = /mob/living/silicon/robot/model/janitor
	dispatch_brain = /datum/amas_brain/janitor/unit
	// A janitor cyborg suits the job better than a humanoid one
	unit_chance = 100
	/// Messy tiles the station can carry with nobody aboard before it counts as dirty
	var/base_allowed_messes = 20
	/// Extra messy tiles allowed for each living player, since more people make more mess
	var/messes_per_player = 3
	max_bodies = 2

/datum/amas_watchdog/cleanliness/measure()
	var/messy = length(amas_messy_turfs())
	var/allowed = base_allowed_messes + messes_per_player * living_player_count()
	status_text = "[messy] messy tiles, [allowed] allowed"
	// 100% up to the allowance, 50% at twice the allowance
	return allowed / max(messy, allowed)
