/// Checks that an aggressive grab holds a basic bot in place, a passive one does not,
/// and the puller can still drag a held bot.
/datum/unit_test/bot_grab_hold

/datum/unit_test/bot_grab_hold/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/basic/bot/cleanbot/bot = allocate(/mob/living/basic/bot/cleanbot, start)
	var/mob/living/carbon/human/consistent/grabber = allocate(/mob/living/carbon/human/consistent, get_step(start, EAST))
	var/datum/ai_controller/controller = bot.ai_controller
	TEST_ASSERT_NOTNULL(controller, "The cleanbot has no AI controller.")

	// A plain move loop stands in for the AI's path, so allowed_to_move() can be asked directly.
	var/datum/move_loop/loop = GLOB.move_manager.move(bot, NORTH, 1 SECONDS, subsystem = SSai_movement, extra_info = controller)
	TEST_ASSERT_NOTNULL(loop, "Could not make a move loop for the cleanbot.")

	// Passive grab: the bot may still walk off, same as before.
	bot.grabbedby(grabber)
	TEST_ASSERT_EQUAL(bot.pulledby, grabber, "The first grab did not start a pull on the bot.")
	TEST_ASSERT_EQUAL(grabber.grab_state, GRAB_PASSIVE, "The first grab was not passive.")
	TEST_ASSERT(controller.ai_movement.allowed_to_move(loop), "A passive grab stopped the bot's AI from moving.")

	// Aggressive grab: the AI may not walk away.
	bot.grabbedby(grabber)
	TEST_ASSERT_EQUAL(grabber.grab_state, GRAB_AGGRESSIVE, "The second grab did not upgrade to aggressive on the bot.")
	TEST_ASSERT(bot.incapacitated & INCAPABLE_GRAB, "An aggressive grab did not mark the bot as held.")
	TEST_ASSERT(!controller.ai_movement.allowed_to_move(loop), "The bot's AI may still move while grabbed aggressively.")

	// Right after the upgrade the resist cooldown is running, so the bot stays held even if it wants to go.
	controller.set_blackboard_key(BB_CURRENT_MOVEMENT_TARGET, get_step(start, NORTH))
	TEST_ASSERT(!bot.maverick_try_break_hold(), "The bot tried to break the grab before its resist cooldown ran out.")
	TEST_ASSERT_EQUAL(bot.pulledby, grabber, "The bot slipped the grab right after it was upgraded.")
	controller.clear_blackboard_key(BB_CURRENT_MOVEMENT_TARGET)

	// The puller can still drag the held bot.
	var/turf/grabber_turf = get_turf(grabber)
	grabber.Move(get_step(grabber, EAST), EAST)
	TEST_ASSERT_EQUAL(get_turf(bot), grabber_turf, "The puller could not drag the aggressively grabbed bot.")
	TEST_ASSERT_EQUAL(bot.pulledby, grabber, "Dragging the bot broke the grab.")

	grabber.stop_pulling()
	TEST_ASSERT(!(bot.incapacitated & INCAPABLE_GRAB), "The bot stayed held after the grab ended.")
	qdel(loop)
