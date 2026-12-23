/// Medibots must not pick synthetic patients (they refuse to heal them and would wait forever),
/// but still pick organic patients, including organics with prosthetic limbs.
/datum/unit_test/medibot_skips_synthetic_patients

/datum/unit_test/medibot_skips_synthetic_patients/Run()
	var/mob/living/basic/bot/medbot/medibot = allocate(/mob/living/basic/bot/medbot)
	var/mob/living/carbon/human/consistent/organic = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/consistent/synth = allocate(/mob/living/carbon/human/consistent)
	synth.set_species(/datum/species/synthetic)
	TEST_ASSERT(synth.mob_biotypes & MOB_ROBOTIC, "Synthetic test human is not MOB_ROBOTIC")

	organic.apply_damage(30, BRUTE, BODY_ZONE_CHEST)
	synth.apply_damage(30, BRUTE, BODY_ZONE_CHEST)

	var/datum/targeting_strategy/strategy = GET_TARGETING_STRATEGY(/datum/targeting_strategy/treatable_patient)
	TEST_ASSERT(strategy.is_valid_target(medibot, organic, 7, medibot.ai_controller), "Medibot refused a damaged organic patient")
	TEST_ASSERT(!strategy.is_valid_target(medibot, synth, 7, medibot.ai_controller), "Medibot picked a synthetic patient it cannot treat")

/// Stray shots fly over small bots and hit them only when aimed at them. Big bots still block shots.
/datum/unit_test/projectiles_pass_over_small_bots

/datum/unit_test/projectiles_pass_over_small_bots/Run()
	var/mob/living/basic/bot/secbot/securitron = allocate(/mob/living/basic/bot/secbot)
	var/mob/living/basic/bot/secbot/ed209/big_bot = allocate(/mob/living/basic/bot/secbot/ed209)
	var/mob/living/carbon/human/consistent/aimed_at = allocate(/mob/living/carbon/human/consistent)
	var/obj/projectile/beam/laser/shot = allocate(/obj/projectile/beam/laser)

	shot.original = aimed_at
	TEST_ASSERT(securitron.CanAllowThrough(shot, NORTH), "A shot aimed past a securitron was blocked by it")
	TEST_ASSERT(!shot.can_hit_target(securitron, direct_target = FALSE, ignore_loc = TRUE), "A shot aimed past a securitron could hit it")
	TEST_ASSERT(shot.can_hit_target(big_bot, direct_target = FALSE, ignore_loc = TRUE), "An ED-209 no longer blocks shots")

	shot.original = securitron
	TEST_ASSERT(shot.can_hit_target(securitron, direct_target = TRUE, ignore_loc = TRUE), "A shot aimed at a securitron could not hit it")

/// The bot search's reachability map follows walls: a boxed-in bot reaches nothing, a free one reaches the same tile.
/datum/unit_test/bot_search_reachability

/datum/unit_test/bot_search_reachability/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/target_turf = locate(start.x + 2, start.y, start.z)
	var/list/wall_turfs = list(
		locate(start.x + 1, start.y, start.z),
		locate(start.x, start.y + 1, start.z),
		locate(start.x + 1, start.y + 1, start.z),
	)
	var/mob/living/basic/bot/repairbot/fixer = allocate(/mob/living/basic/bot/repairbot, start)
	var/datum/bt_node/ai_behavior/bot_search/search = new /datum/bt_node/ai_behavior/bot_search/valid_girder()
	search.minimum_distance = 1

	TEST_ASSERT(search.maverick_path_budget(fixer.ai_controller) > search.pathing_distance, "Bot search path budget did not grow past the old limit")

	var/datum/path_map/open_map = get_sssp(fixer, 10, fixer.ai_controller.get_access(), TRUE)
	TEST_ASSERT_NOTNULL(open_map, "Could not build a reachability map")
	TEST_ASSERT(search.maverick_can_reach(open_map, start, target_turf), "Open floor two tiles away counted as unreachable")

	var/list/old_types = list()
	for(var/turf/wall_turf as anything in wall_turfs)
		old_types[wall_turf] = wall_turf.type
		wall_turf.ChangeTurf(/turf/closed/wall)

	var/datum/path_map/boxed_map = get_sssp(fixer, 10, fixer.ai_controller.get_access(), TRUE)
	TEST_ASSERT_NOTNULL(boxed_map, "Could not build a reachability map")
	TEST_ASSERT(!search.maverick_can_reach(boxed_map, start, target_turf), "A boxed-in bot counted a tile behind walls as reachable")

	for(var/turf/wall_turf as anything in old_types)
		wall_turf.ChangeTurf(old_types[wall_turf])
	qdel(search)
