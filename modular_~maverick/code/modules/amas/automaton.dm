/// Jobs whose crew get a themed name in place of a normal one, and the name preference that rolls it
/datum/amas_globals/var/list/job_name_preferences = list(
	/datum/job/clown = /datum/preference/name/clown,
	/datum/job/mime = /datum/preference/name/mime,
)

/**
 * Builds an AMAS automaton on the given turf, dressed and carded for the given job.
 *
 * This does not touch job slots. The automaton gets the job's outfit, ID access and a bank account, but SSjob never knows it exists.
 */
/proc/create_amas_automaton(turf/spawn_turf, datum/job/job)
	var/mob/living/carbon/human/automaton = new(spawn_turf)
	automaton.set_species(/datum/species/android/amas_automaton)
	// A HUD before any kit goes on, so every action button is made as its item is equipped. Observers need it to follow the body.
	amas_give_hud(automaton)
	automaton.gender = pick(MALE, FEMALE)
	automaton.physique = automaton.gender
	automaton.voice = SStts.random_tts_voice(automaton.gender)
	// Common names only. Left to itself the name picker sometimes uses an alien language.
	automaton.fully_replace_character_name(automaton.real_name, generate_random_name(automaton.gender, unique = TRUE, language_weights = list(/datum/language/common = 1)))
	amas_give_figure(automaton)
	automaton.dna.features["flavor_text"] = AMAS_AUTOMATON_FLAVOR_TEXT
	automaton.job = job.title
	automaton.on_job_equipping(job, null)

	// Renamed after equipping so the ID card and PDA pick up the new name
	var/name_preference = GLOB.amas.job_name_preferences[job.type]
	if(name_preference)
		automaton.apply_pref_name(name_preference)

	automaton.update_body(is_creating = TRUE)
	// The same starting kit crew get: the ID card inside the PDA, the PDA in the ID slot
	if(CONFIG_GET(flag/maverick_id_in_pda))
		maverick_tuck_id_in_pda(automaton)
	SSamas.register_automaton(automaton)
	if(job.job_flags & JOB_CREW_MANIFEST)
		amas_add_records(automaton)
	return automaton

/**
 * Puts an automaton on the crew manifest, with the crew and locked records a latejoiner gets.
 *
 * The manifest's own inject() needs a mind, and automatons have none, so this builds the same two records by hand.
 */
/proc/amas_add_records(mob/living/carbon/human/automaton)
	if(find_record(automaton.real_name))
		return
	var/obj/item/card/id/id_card = automaton.get_idcard(hand_first = FALSE)
	var/assignment = id_card?.get_trim_assignment() || automaton.job
	var/rank = id_card?.get_job_title() || assignment
	var/mutable_appearance/character_appearance = new(automaton.appearance)
	var/datum/dna/stored/record_dna = new()
	automaton.dna.copy_dna(record_dna)
	var/blood_type = automaton.get_bloodtype()?.name || "UNKNOWN"
	var/datum/record/locked/lockfile = new(
		age = automaton.age,
		chrono_age = automaton.chrono_age,
		blood_type = blood_type,
		character_appearance = character_appearance,
		dna_string = record_dna.unique_enzymes,
		fingerprint = md5(record_dna.unique_identity),
		gender = automaton.gender,
		initial_rank = assignment,
		name = automaton.real_name,
		rank = rank,
		species = record_dna.species.name,
		trim = assignment,
		locked_dna = record_dna,
	)
	// Crew minds are listed from locked records, so this is how antagonist objectives find the automaton
	lockfile.mind_ref = WEAKREF(SSamas.make_objective_mind(automaton))
	new /datum/record/crew(
		age = automaton.age,
		chrono_age = automaton.chrono_age,
		blood_type = blood_type,
		character_appearance = character_appearance,
		dna_string = record_dna.unique_enzymes,
		fingerprint = md5(record_dna.unique_identity),
		gender = automaton.gender == MALE ? "Male" : (automaton.gender == FEMALE ? "Female" : "Other"),
		initial_rank = assignment,
		name = automaton.real_name,
		rank = rank,
		species = record_dna.species.name,
		trim = assignment,
		lock_ref = REF(lockfile),
	)
