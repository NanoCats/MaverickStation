/// Swiping an ID on the mail sorter spits out that person's letters and keeps everyone else's
/datum/unit_test/mail_sorter_id_swipe

/datum/unit_test/mail_sorter_id_swipe/Run()
	var/obj/machinery/mailsorter/sorter = allocate(/obj/machinery/mailsorter, run_loc_floor_bottom_left)
	var/datum/mind/swiper = new("mail_swipe_test_key")
	swiper.name = "Mail Swiper"
	var/datum/mind/other = new("mail_other_test_key")
	other.name = "Someone Else"
	var/obj/item/mail/mine = allocate(/obj/item/mail, sorter)
	mine.recipient_ref = WEAKREF(swiper)
	var/obj/item/mail/theirs = allocate(/obj/item/mail, sorter)
	theirs.recipient_ref = WEAKREF(other)
	sorter.mail_list += mine
	sorter.mail_list += theirs
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced)
	card.registered_name = "Mail Swiper"
	user.put_in_hands(card)
	TEST_ASSERT_EQUAL(sorter.item_interaction(user, card), ITEM_INTERACT_SUCCESS, "Swiping an ID with mail waiting did nothing.")
	sorter.eject_mail_for(user, list(mine))
	TEST_ASSERT(!(mine in sorter.mail_list), "The swiper's letter stayed in the sorter.")
	TEST_ASSERT(isturf(mine.loc), "The swiper's letter did not come out.")
	TEST_ASSERT(theirs in sorter.mail_list, "Someone else's letter came out too.")
	card.registered_name = "Nobody Here"
	TEST_ASSERT_EQUAL(sorter.item_interaction(user, card), ITEM_INTERACT_BLOCKING, "A swipe with no mail waiting was not turned away.")
