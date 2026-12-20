/// A six star squad member gets its role's MaxTac kit and a real name, fights with that kit, and goes home when its target is gone.
/datum/unit_test/amas_maxtac_squad

/datum/unit_test/amas_maxtac_squad/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(target)

	var/mob/living/carbon/human/mantis = SSamas.make_team_member(run_loc_floor_bottom_left, entry, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_MANTIS)
	var/datum/amas_brain/security/enforcer/mantis_brain = SSamas.brain_of(mantis)
	mantis_brain.paused = TRUE
	TEST_ASSERT(findtext(mantis.real_name, "Mantis ") == 1, "The mantis was named [mantis.real_name].")
	var/obj/item/card/id/card = mantis.get_idcard(hand_first = FALSE)
	TEST_ASSERT_NOTNULL(card, "The squad member had no ID.")
	TEST_ASSERT_EQUAL(card.registered_name, mantis.real_name, "The ID still read [card.registered_name].")
	var/obj/item/mod/control/suit = mantis.back
	TEST_ASSERT(istype(suit), "The squad member was not wearing a MODsuit.")
	TEST_ASSERT(suit.active, "The squad member's MODsuit was not switched on.")
	TEST_ASSERT_EQUAL(mantis_brain.role, AMAS_MAXTAC_MANTIS, "The brain did not know its role.")
	TEST_ASSERT_NULL(mantis_brain.get_gun(TRUE), "The mantis reached for a gun.")
	var/obj/item/blade = mantis_brain.get_blade()
	TEST_ASSERT_NOTNULL(blade, "The mantis did not draw its blade.")
	TEST_ASSERT(blade in mantis.held_items, "The mantis blade was not in hand.")

	var/mob/living/carbon/human/assault = SSamas.make_team_member(run_loc_floor_bottom_left, entry, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_ASSAULT)
	var/datum/amas_brain/security/enforcer/assault_brain = SSamas.brain_of(assault)
	assault_brain.paused = TRUE
	var/obj/item/gun/ballistic/rifle = assault_brain.get_gun(TRUE)
	TEST_ASSERT(istype(rifle, /obj/item/gun/ballistic/automatic/sol_rifle), "The assault operative drew [rifle || "nothing"] instead of the rifle.")
	TEST_ASSERT_EQUAL(assault.get_active_held_item(), rifle, "The rifle was not in the active hand.")
	TEST_ASSERT_NULL(assault.get_inactive_held_item(), "The other hand was not free to steady the rifle.")
	// Run the rifle dry: the operative swaps in a magazine from its kit
	rifle.magazine.stored_ammo.Cut()
	QDEL_NULL(rifle.chambered)
	TEST_ASSERT(!rifle.can_shoot(), "The emptied rifle could still fire.")
	TEST_ASSERT(assault_brain.reload(rifle), "The operative did not reload the rifle from its kit.")

	// The pod home only takes AMAS units
	var/obj/structure/closet/supplypod/amas_extraction/pod = allocate(/obj/structure/closet/supplypod/amas_extraction, run_loc_floor_top_right)
	TEST_ASSERT(!pod.insertion_allowed(target), "The extraction pod would have taken a bystander.")
	TEST_ASSERT(pod.insertion_allowed(assault), "The extraction pod would not take a squad member.")

	// Deleting the target ends the hunt and sends the squad home
	entry.locked_on = TRUE
	entry.person_ref = WEAKREF(target)
	qdel(target)
	entry.process(1)
	TEST_ASSERT(mantis_brain.leaving, "The squad kept hunting a target that was deleted.")
	TEST_ASSERT(assault_brain.leaving, "The squad kept hunting a target that was deleted.")

	qdel(mantis)
	qdel(assault)
