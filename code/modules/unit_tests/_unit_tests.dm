//include unit test files in this module in this ifdef
//Keep this sorted alphabetically

#if defined(UNIT_TESTS) || defined(SPACEMAN_DMM)

/// For advanced cases, fail unconditionally but don't return (so a test can return multiple results)
#define TEST_FAIL(reason) (Fail(reason || "No reason", __FILE__, __LINE__))

/// Asserts that a condition is true
/// If the condition is not true, fails the test
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]", __FILE__, __LINE__) }

/// Asserts that a parameter is not null
#define TEST_ASSERT_NOTNULL(a, reason) if (isnull(a)) { return Fail("Expected non-null value: [reason || "No reason"]", __FILE__, __LINE__) }

/// Asserts that a parameter is null
#define TEST_ASSERT_NULL(a, reason) if (!isnull(a)) { return Fail("Expected null value but received [a]: [reason || "No reason"]", __FILE__, __LINE__) }

/// Asserts that the two parameters passed are equal, fails otherwise
/// Optionally allows an additional message in the case of a failure
#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]", __FILE__, __LINE__); \
	} \
} while (FALSE)

/// Asserts that the two parameters passed are not equal, fails otherwise
/// Optionally allows an additional message in the case of a failure
#define TEST_ASSERT_NOTEQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs == rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to not be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]", __FILE__, __LINE__); \
	} \
} while (FALSE)

/// *Only* run the test provided within the parentheses
/// This is useful for debugging when you want to reduce noise, but should never be pushed
/// Intended to be used in the manner of `TEST_FOCUS(/datum/unit_test/math)`
#define TEST_FOCUS(test_path) ##test_path { test_flags = UNIT_TEST_FOCUS; }

/// Run the test provided within the parentheses run_count times
/// Useful for debugging flaky tests that only fail sometimes
#define TEST_REPEAT(test_path, run_count) ##test_path { times_to_run = ##run_count; }

/// Logs a noticable message on GitHub, but will not mark as an error.
/// Use this when something shouldn't happen and is of note, but shouldn't block CI.
/// Does not mark the test as failed.
#define TEST_NOTICE(source, message) source.log_for_test((##message), "notice", __FILE__, __LINE__)

/// Constants indicating unit test completion status
#define UNIT_TEST_PASSED 0
#define UNIT_TEST_FAILED 1
#define UNIT_TEST_SKIPPED 2

#define TEST_PRE 0
#define TEST_DEFAULT 1
/// After most test steps, used for tests that run long so shorter issues can be noticed faster
#define TEST_LONGER 10
/// This must be the one of last tests to run due to the inherent nature of the test iterating every single tangible atom in the game and qdeleting all of them (while taking long sleeps to make sure the garbage collector fires properly) taking a large amount of time.
#define TEST_CREATE_AND_DESTROY 9001
/**
 * For tests that rely on create and destroy having iterated through every (tangible) atom so they don't have to do something similar.
 * Keep in mind tho that create and destroy will absolutely break the test platform, anything that relies on its shape cannot come after it.
 */
#define TEST_AFTER_CREATE_AND_DESTROY INFINITY

// Unit test bitflags

/// If any unit test has this bitflag, only unit tests with UNIT_TEST_FOCUS will run.
#define UNIT_TEST_FOCUS (1<<0)
/// This unit test only runs on specially designated unit test maps (Should only ever be one).
#define UNIT_TEST_DEBUG_MAP_ONLY (1<<1)

#define UNIT_TEST_BASIC (UNIT_TEST_DEBUG_MAP_ONLY)
#define UNIT_TEST_MAP_TEST (NONE)

/// Change color to red on ANSI terminal output, if enabled with -DANSICOLORS.
#ifdef ANSICOLORS
#define TEST_OUTPUT_RED(text) "\x1B\x5B1;31m[text]\x1B\x5B0m"
#else
#define TEST_OUTPUT_RED(text) (text)
#endif
/// Change color to green on ANSI terminal output, if enabled with -DANSICOLORS.
#ifdef ANSICOLORS
#define TEST_OUTPUT_GREEN(text) "\x1B\x5B1;32m[text]\x1B\x5B0m"
#else
#define TEST_OUTPUT_GREEN(text) (text)
#endif
/// Change color to yellow on ANSI terminal output, if enabled with -DANSICOLORS.
#ifdef ANSICOLORS
#define TEST_OUTPUT_YELLOW(text) "\x1B\x5B1;33m[text]\x1B\x5B0m"
#else
#define TEST_OUTPUT_YELLOW(text) (text)
#endif
/// A trait source when adding traits through unit tests
#define TRAIT_SOURCE_UNIT_TESTS "unit_tests"
/// Helper to allocate a new object with the implied type (the type of the variable it's assigned to) in the corner of the test room
#define EASY_ALLOCATE(arguments...) allocate(__IMPLIED_TYPE__, run_loc_floor_bottom_left, ##arguments)

// BEGIN_INCLUDE
#include "aas_configs.dm"
#include "abductor_baton_spell.dm"
#include "ablative_hud.dm"
#include "achievements.dm"
#include "alerts.dm"
#include "anchored_mobs.dm"
#include "anonymous_themes.dm"
#include "antag_conversion.dm"
#include "antag_moodlets.dm"
#include "area_contents.dm"
#include "armor_verification.dm"
#include "asset_smart_cache.dm"
#include "atmospherics_sanity.dm"
#include "autowiki.dm"
#include "bake_a_cake.dm"
#include "barsigns.dm"
#include "baseturfs.dm"
#include "baton.dm"
#include "bee.dm"
#include "bespoke_id.dm"
#include "binary_insert.dm"
#include "bitrunning.dm"
#include "blindness.dm"
#include "blood_volume_procs.dm"
#include "bloody_footprints.dm"
#include "borg_tools.dm"
#include "bot_access.dm"
#include "boulder_processing.dm"
#include "breath.dm"
#include "buckle.dm"
#include "burning.dm"
#include "cable_powernets.dm"
#include "can_see.dm"
#include "card_mismatch.dm"
#include "cardboard_cutouts.dm"
#include "cargo_crate_sanity.dm"
#include "cargo_crates_and_exclusions.dm"
#include "cargo_dep_order_locations.dm"
#include "cargo_selling.dm"
#include "chain_pull_through_space.dm"
#include "changeling.dm"
#include "chat_filter.dm"
#include "circuit_component_category.dm"
#include "client_colours.dm"
#include "closets.dm"
#include "clothing_drops_items.dm"
#include "clothing_under_armor_subtype_check.dm"
#include "combat.dm"
#include "combat_blocking.dm"
#include "combat_cuffs.dm"
#include "combat_eyestab.dm"
#include "combat_flash.dm"
#include "combat_help.dm"
#include "combat_pistol_whip.dm"
#include "combat_stamina.dm"
#include "combat_welder.dm"
#include "component_tests.dm"
#include "confusion.dm"
#include "connect_loc.dm"
#include "container_sanity.dm"
#include "crafting.dm"
#include "crayons.dm"
#include "create_and_destroy.dm"
#include "damp_rag.dm"
#include "dcs_check_list_arguments.dm"
#include "dcs_get_id_from_elements.dm"
#include "death_moodlets.dm"
#include "designs.dm"
#include "dismemberment.dm"
#include "dna_infusion.dm"
#include "door_access.dm"
#include "dragon_expiration.dm"
#include "drink_icons.dm"
#include "dropper.dm"
#include "dummy_spawn.dm"
#include "dynamic_ruleset_sanity.dm"
#include "egg_glands.dm"
#include "embedding.dm"
#include "emoting.dm"
#include "emp_flashlight.dm"
#include "ethereal_revival.dm"
#include "explosion_action.dm"
#include "firedoor_regions.dm"
#include "fish_unit_tests.dm"
#include "flyperson.dm"
#include "focus_only_tests.dm"
#include "font_awesome_icons.dm"
#include "food_edibility_check.dm"
#include "food_processor.dm"
#include "full_heal.dm"
#include "gas_transfer.dm"
#include "get_turf_pixel.dm"
#include "geyser.dm"
#include "gloves_and_shoes_armor.dm"
#include "greyscale_config.dm"
#include "hallucination_icons.dm"
#include "held_slowdown.dm"
#include "heretic_knowledge.dm"
#include "heretic_rituals.dm"
#include "high_five.dm"
#include "holder_loving.dm"
#include "holidays.dm"
#include "holofan_placement.dm"
#include "huds.dm"
#include "hulk.dm"
#include "human_through_recycler.dm"
#include "hunger_curse.dm"
#include "hydroponics_extractor_storage.dm"
#include "hydroponics_harvest.dm"
#include "hydroponics_self_mutations.dm"
#include "hydroponics_validate_genes.dm"
#include "icon_state.dm"
#include "icon_state_inhand.dm"
#include "icon_state_worn.dm"
#include "icons_missing.dm"
#include "id_access.dm"
#include "id_card.dm"
#include "interaction_door.dm"
#include "interaction_silicon.dm"
#include "interaction_structures.dm"
#include "job_display_order.dm"
#include "job_icons.dm"
#include "json_savefile_importing.dm"
#include "keybinding_init.dm"
#include "kinetic_crusher.dm"
#include "knockoff_component.dm"
#include "language_key_conflicts.dm"
#include "language_transfer.dm"
#include "leash.dm"
#include "lesserform.dm"
#include "light_replacer.dm"
#include "limbsanity.dm"
#include "ling_decap.dm"
#include "liver.dm"
#include "load_map_security.dm"
#include "lootpanel.dm"
#include "lungs.dm"
#include "machine_disassembly.dm"
#include "mafia.dm"
#include "make_vegan_wellington.dm"
#include "map_landmarks.dm"
#include "mapload_space_verification.dm"
#include "mapping.dm"
#include "mapping_nearstation_test.dm"
#include "market.dm"
#include "mecha_build.dm"
#include "mecha_damage.dm"
#include "mecha_equipment.dm"
#include "medical_wounds.dm"
#include "merge_type.dm"
#include "metabolizing.dm"
#include "mindbound_actions.dm"
#include "mob_chains.dm"
#include "mob_damage.dm"
#include "mob_faction.dm"
#include "mob_spawn.dm"
#include "modify_fantasy_variable.dm"
#include "modsuit.dm"
#include "modular_map_loader.dm"
#include "monkey_business.dm"
#include "mouse_bite_cable.dm"
#include "move_pulled.dm"
#include "movement_order_sanity.dm"
#include "mutant_hands_consistency.dm"
#include "mutant_organs.dm"
#include "neurine_trauma_cleanup.dm"
#include "novaflower_burn.dm"
#include "nuke_cinematic.dm"
#include "omnitools.dm"
#include "operating_table.dm"
#include "orderable_items.dm"
#include "organ_bodypart_shuffle.dm"
#include "organs.dm"
#include "orphaned_genturf.dm"
#include "outfit_sanity.dm"
#include "oxyloss_suffocation.dm"
#include "paintings.dm"
#include "pills.dm"
#include "placing_on_space.dm"
#include "plane_double_transform.dm"
#include "plane_dupe_detector.dm"
#include "plane_sanity.dm"
#include "plantgrowth_tests.dm"
#include "preference_species.dm"
#include "preferences.dm"
#include "projectiles.dm"
#include "punpun.dm"
#include "quirks.dm"
#include "range_return.dm"
#include "rcd.dm"
#include "reachable_soup.dm"
#include "reagent_container_defaults.dm"
#include "reagent_mob_expose.dm"
#include "reagent_mod_procs.dm"
#include "reagent_names.dm"
#include "reagent_recipe_collisions.dm"
#include "reagent_transfer.dm"
#include "recycle_recycling.dm"
#include "required_map_items.dm"
#include "resist.dm"
#include "reskin_validation.dm"
#include "reta_system.dm"
#include "say.dm"
#include "screenshot_airlocks.dm"
#include "screenshot_antag_icons.dm"
#include "screenshot_basic.dm"
#include "screenshot_debrain.dm"
#include "screenshot_digi.dm"
#include "screenshot_dynamic_human_icons.dm"
#include "screenshot_hair_gradient.dm"
#include "screenshot_high_luminosity_eyes.dm"
#include "screenshot_humanoids.dm"
#include "screenshot_husk.dm"
#include "screenshot_saturnx.dm"
#include "security_levels.dm"
#include "security_officer_distribution.dm"
#include "serving_tray.dm"
#include "simple_animal_freeze.dm"
#include "siunit.dm"
#include "slapcrafting.dm"
#include "slime_mood.dm"
#include "slips.dm"
#include "spawn_humans.dm"
#include "spawn_mobs.dm"
#include "species_change_clothing.dm"
#include "species_change_organs.dm"
#include "species_config_sanity.dm"
#include "species_unique_id.dm"
#include "species_whitelists.dm"
#include "spell_invocations.dm"
#include "spell_jaunt.dm"
#include "spell_mindswap.dm"
#include "spell_names.dm"
#include "spell_shapeshift.dm"
#include "spell_timestop.dm"
#include "spies.dm"
#include "spraycan.dm"
#include "spritesheets.dm"
#include "stack_singular_name.dm"
#include "stacked_metab.dm"
#include "station_trait_tests.dm"
#include "status_effect_validity.dm"
#include "stomach.dm"
#include "storage.dm"
#include "strange_reagent.dm"
#include "strippable.dm"
#include "stuns.dm"
#include "style_hotswapping.dm"
#include "subsystem_flags.dm"
#include "subsystem_init.dm"
#include "suit_sensor.dm"
#include "suit_storage_icons.dm"
#include "surgeries.dm"
#include "syringe_gun.dm"
#include "tail_wag.dm"
#include "teleporters.dm"
#include "text.dm"
#include "tgui_create_message.dm"
#include "tile_replacement.dm"
#include "timer_sanity.dm"
#include "trait_addition_and_removal.dm"
#include "traitor.dm"
#include "traitor_mail_content_check.dm"
#include "trash_food.dm"
#include "trauma_granting.dm"
#include "turf_icons.dm"
#include "tutorial_sanity.dm"
#include "unequip_defib.dm"
#include "unit_test.dm"
#include "verify_config_tags.dm"
#include "verify_emoji_names.dm"
#include "wallmount.dm"
#include "washing.dm"
#include "weird_food.dm"
#include "wizard_loadout.dm"
// MAVERICK EDIT BEGIN - Maverick unit tests
#include "~maverick\alert_banners.dm"
#include "~maverick\amas_aid_requests.dm"
#include "~maverick\amas_air_loop.dm"
#include "~maverick\amas_armory.dm"
#include "~maverick\amas_assassination_targets.dm"
#include "~maverick\amas_atmospherics.dm"
#include "~maverick\amas_behaviour.dm"
#include "~maverick\amas_blast_cleanup.dm"
#include "~maverick\amas_bomb_soak.dm"
#include "~maverick\amas_borg_crew.dm"
#include "~maverick\amas_bossrush145_notes.dm"
#include "~maverick\amas_botany.dm"
#include "~maverick\amas_breach.dm"
#include "~maverick\amas_brig_medical.dm"
#include "~maverick\amas_captain.dm"
#include "~maverick\amas_cargo.dm"
#include "~maverick\amas_chamber_rebuild.dm"
#include "~maverick\amas_cold_start.dm"
#include "~maverick\amas_commander.dm"
#include "~maverick\amas_competence.dm"
#include "~maverick\amas_cut_off.dm"
#include "~maverick\amas_doors.dm"
#include "~maverick\amas_engine.dm"
#include "~maverick\amas_engine_layout.dm"
#include "~maverick\amas_ert_robo_notes.dm"
#include "~maverick\amas_ert_roboticist.dm"
#include "~maverick\amas_evac.dm"
#include "~maverick\amas_evac_fallback.dm"
#include "~maverick\amas_figure.dm"
#include "~maverick\amas_fleshmind.dm"
#include "~maverick\amas_hazard_tiers.dm"
#include "~maverick\amas_identity.dm"
#include "~maverick\amas_local_searches.dm"
#include "~maverick\amas_maxtac_squad.dm"
#include "~maverick\amas_mining.dm"
#include "~maverick\amas_monsters.dm"
#include "~maverick\amas_ninja.dm"
#include "~maverick\amas_objectives.dm"
#include "~maverick\amas_obstructions.dm"
#include "~maverick\amas_off_duty.dm"
#include "~maverick\amas_opfor_decisions.dm"
#include "~maverick\amas_ore_vents.dm"
#include "~maverick\amas_playtest25.dm"
#include "~maverick\amas_playtest26.dm"
#include "~maverick\amas_playtest27.dm"
#include "~maverick\amas_playtest28.dm"
#include "~maverick\amas_playtest63.dm"
#include "~maverick\amas_power_recovery.dm"
#include "~maverick\amas_power_soak.dm"
#include "~maverick\amas_pve.dm"
#include "~maverick\amas_pve_wizard.dm"
#include "~maverick\amas_rcf.dm"
#include "~maverick\amas_response.dm"
#include "~maverick\amas_review.dm"
#include "~maverick\amas_run5.dm"
#include "~maverick\amas_run5b.dm"
#include "~maverick\amas_run6.dm"
#include "~maverick\amas_run7.dm"
#include "~maverick\amas_security.dm"
#include "~maverick\amas_shield_sats.dm"
#include "~maverick\amas_skill.dm"
#include "~maverick\amas_snapshot128_notes.dm"
#include "~maverick\amas_snapshot189_notes.dm"
#include "~maverick\amas_snapshot191_notes.dm"
#include "~maverick\amas_snapshot38.dm"
#include "~maverick\amas_snapshot70.dm"
#include "~maverick\amas_snapshot74.dm"
#include "~maverick\amas_snapshot80_backup.dm"
#include "~maverick\amas_snapshot81_wave.dm"
#include "~maverick\amas_snapshot93_notes.dm"
#include "~maverick\amas_soak.dm"
#include "~maverick\amas_spoken_names.dm"
#include "~maverick\amas_synth_compat.dm"
#include "~maverick\amas_threats.dm"
#include "~maverick\amas_transit.dm"
#include "~maverick\amas_units.dm"
#include "~maverick\amas_vines.dm"
#include "~maverick\amas_wanted_music.dm"
#include "~maverick\amas_warden.dm"
#include "~maverick\ampcheck_pda.dm"
#include "~maverick\antimagic_rules.dm"
#include "~maverick\bimbo_extras.dm"
#include "~maverick\bimbo_makeover.dm"
#include "~maverick\bimbo_speech.dm"
#include "~maverick\borg_skin_roster.dm"
#include "~maverick\boss_rush.dm"
#include "~maverick\bot_grab_hold.dm"
#include "~maverick\boulder_line.dm"
#include "~maverick\changeling_attrition.dm"
#include "~maverick\cigarette_fueltank.dm"
#include "~maverick\citation_payments.dm"
#include "~maverick\copy_status.dm"
#include "~maverick\declutter_quirk_items.dm"
#include "~maverick\default_language.dm"
#include "~maverick\die_of_fate.dm"
#include "~maverick\drying_agent_spills.dm"
#include "~maverick\elephant_probes.dm"
#include "~maverick\emag_own_implants.dm"
#include "~maverick\emag_vendor_deals.dm"
#include "~maverick\engineering_elwelder.dm"
#include "~maverick\fashion_vest.dm"
#include "~maverick\fleshmind_config.dm"
#include "~maverick\frontier_gear.dm"
#include "~maverick\greyscale_color_ids.dm"
#include "~maverick\guncase_lock.dm"
#include "~maverick\gunset_catalog.dm"
#include "~maverick\heat_pump_emissive.dm"
#include "~maverick\implant_tools_crafting.dm"
#include "~maverick\laser_sight.dm"
#include "~maverick\lazy_template_atmos.dm"
#include "~maverick\loadout_icons.dm"
#include "~maverick\loadout_uniforms.dm"
#include "~maverick\lustwish_reskins.dm"
#include "~maverick\macro_build_version.dm"
#include "~maverick\mail_sorter.dm"
#include "~maverick\marked_cargo_bays.dm"
#include "~maverick\maxtac.dm"
#include "~maverick\mob_rename_case_key.dm"
#include "~maverick\mod_gags.dm"
#include "~maverick\mod_overslot.dm"
#include "~maverick\mule_custom.dm"
#include "~maverick\mule_drop_spots.dm"
#include "~maverick\multilayer_cable_mapload.dm"
#include "~maverick\no_hemophages.dm"
#include "~maverick\object_tf.dm"
#include "~maverick\overlay_lighting_cells.dm"
#include "~maverick\personal_effects.dm"
#include "~maverick\pride_pin_preset.dm"
#include "~maverick\privacy_policy_missing.dm"
#include "~maverick\protean_nukie_suit.dm"
#include "~maverick\railgun_iconoclast.dm"
#include "~maverick\railgun_worn.dm"
#include "~maverick\railgun_xr0.dm"
#include "~maverick\rcd_circuit_fill.dm"
#include "~maverick\relocate_airs_torn_pipenet.dm"
#include "~maverick\robo_wardrobe_mech_suit.dm"
#include "~maverick\robot_model_gc.dm"
#include "~maverick\sign_indestructible_walls.dm"
#include "~maverick\simple_bots.dm"
#include "~maverick\smart_reactive.dm"
#include "~maverick\smart_reactive_counts.dm"
#include "~maverick\sol_ammo_on_cargo.dm"
#include "~maverick\starting_id_in_pda.dm"
#include "~maverick\storyteller_expired_minds.dm"
#include "~maverick\storyteller_untether.dm"
#include "~maverick\succubus_burst.dm"
#include "~maverick\vampire_countermeasures.dm"
// MAVERICK EDIT END
// SKYRAT EDIT START
#include "~skyrat\automapper.dm"
#include "~skyrat\digitigrade_sprites.dm"
#include "~skyrat\nanite_designs.dm"
#include "~skyrat\opposing_force.dm"
#include "~skyrat\proteans.dm"
#include "~zubbers\antag_prompt_timing.dm"
#include "~zubbers\shotgun_shell_boxes.dm"
#include "~zubbers\vitezstvi_turret_flags.dm"
// SKYRAT EDIT END
// END_INCLUDE
#ifdef REFERENCE_TRACKING_DEBUG //Don't try and parse this file if ref tracking isn't turned on. IE: don't parse ref tracking please mr linter
#include "find_reference_sanity.dm"
#endif

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
#undef TEST_ASSERT_NOTEQUAL
//#undef TEST_FOCUS - This define is used by vscode unit test extension to pick specific unit tests to run and appended later so needs to be used out of scope here
#endif
