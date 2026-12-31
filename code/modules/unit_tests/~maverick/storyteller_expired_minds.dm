/// The storyteller's candidate check skips a manifest record whose mind is gone, instead of a runtime that cancels the
/// event it was picking. Snapshot 145: a wizard's Grand Rune hit this on a low population round.
/datum/unit_test/storyteller_expired_minds

/datum/unit_test/storyteller_expired_minds/Run()
	var/mob/living/carbon/human/consistent/person = allocate(/mob/living/carbon/human/consistent)
	var/datum/record/locked/record = new(name = "Expired Mind", locked_dna = person.dna)
	var/datum/stand_in = new
	record.mind_ref = WEAKREF(stand_in)
	qdel(stand_in)

	var/list/candidates = SSgamemode.get_candidates(ROLE_TRAITOR)
	TEST_ASSERT(islist(candidates), "The candidate check gave no list with an expired mind on the manifest")
	qdel(record)
