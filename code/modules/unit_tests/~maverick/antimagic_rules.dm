// Shared antimagic rules (modular_~maverick/code/modules/antimagic/).

/// Inhibition stops magical spells but not mime routines or schoolless abilities, and lifts when every source is gone.
/datum/unit_test/antimagic_spell_inhibition

/datum/unit_test/antimagic_spell_inhibition/Run()
	var/mob/living/carbon/human/consistent/caster = allocate(/mob/living/carbon/human/consistent)
	var/datum/action/cooldown/spell/pointed/blind/eldritch/heretic_spell = new(caster)
	heretic_spell.Grant(caster)
	TEST_ASSERT(heretic_spell.can_cast_spell(feedback = FALSE), "Test heretic spell cannot be cast at all")

	ADD_TRAIT(caster, TRAIT_MANSUS_INHIBITION, "unit_test_collar")
	ADD_TRAIT(caster, TRAIT_MANSUS_INHIBITION, "unit_test_slug")
	TEST_ASSERT(!heretic_spell.can_cast_spell(feedback = FALSE), "An inhibited heretic can still cast")
	REMOVE_TRAIT(caster, TRAIT_MANSUS_INHIBITION, "unit_test_slug")
	TEST_ASSERT(!heretic_spell.can_cast_spell(feedback = FALSE), "Removing one inhibition source lifted both")
	REMOVE_TRAIT(caster, TRAIT_MANSUS_INHIBITION, "unit_test_collar")
	TEST_ASSERT(heretic_spell.can_cast_spell(feedback = FALSE), "Inhibition stayed after every source was gone")
	qdel(heretic_spell)

	var/datum/action/cooldown/spell/conjure/invisible_wall/mime_wall = new
	TEST_ASSERT(!mime_wall.is_visible_magic(), "Mime routines count as magic")
	qdel(mime_wall)
	var/datum/action/cooldown/spell/return_back/cafe_return = new
	TEST_ASSERT(!cafe_return.is_visible_magic(), "The ghost cafe return button counts as magic")
	qdel(cafe_return)

/// Heretic spells and star marks fail on someone protected from magic.
/datum/unit_test/antimagic_heretic_victims

/datum/unit_test/antimagic_heretic_victims/Run()
	var/mob/living/carbon/human/consistent/caster = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/datum/action/cooldown/spell/pointed/blind/eldritch/heretic_spell = new(caster)
	heretic_spell.Grant(caster)
	TEST_ASSERT(!(heretic_spell.before_cast(victim) & SPELL_CANCEL_CAST), "Heretic spell refused an unprotected victim")
	ADD_TRAIT(victim, TRAIT_ANTIMAGIC, "unit_test")
	TEST_ASSERT(heretic_spell.before_cast(victim) & SPELL_CANCEL_CAST, "Heretic spell went through antimagic")
	qdel(heretic_spell)

	victim.apply_status_effect(/datum/status_effect/star_mark, caster)
	TEST_ASSERT_NULL(victim.has_status_effect(/datum/status_effect/star_mark), "A star mark landed through antimagic")
	REMOVE_TRAIT(victim, TRAIT_ANTIMAGIC, "unit_test")
	victim.apply_status_effect(/datum/status_effect/star_mark, caster)
	TEST_ASSERT_NOTNULL(victim.has_status_effect(/datum/status_effect/star_mark), "A star mark failed on an unprotected victim")

/// Magical vampire powers stop under inhibition; bodily ones do not count as magic.
/datum/unit_test/antimagic_vampire_powers

/datum/unit_test/antimagic_vampire_powers/Run()
	var/mob/living/carbon/human/consistent/vampire = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	vampire.mind_initialize()
	var/datum/antagonist/bloodsucker/vampire_datum = vampire.mind.add_antag_datum(/datum/antagonist/bloodsucker)
	var/datum/action/cooldown/bloodsucker/veil/veil = locate() in vampire_datum.powers
	veil ||= vampire_datum.BuyPower(/datum/action/cooldown/bloodsucker/veil)
	TEST_ASSERT_NOTNULL(veil, "Test vampire has no Veil")
	TEST_ASSERT(veil.can_use(vampire), "Test vampire cannot use Veil at all")
	ADD_TRAIT(vampire, TRAIT_MANSUS_INHIBITION, "unit_test")
	TEST_ASSERT(!veil.can_use(vampire), "An inhibited vampire can use Veil")
	TEST_ASSERT(!veil.ContinueActive(vampire), "Veil keeps running under inhibition")
	REMOVE_TRAIT(vampire, TRAIT_MANSUS_INHIBITION, "unit_test")
	TEST_ASSERT(veil.can_use(vampire), "Veil stayed blocked after inhibition ended")

	for(var/power_type in list(/datum/action/cooldown/bloodsucker/feed, /datum/action/cooldown/bloodsucker/fortitude, /datum/action/cooldown/bloodsucker/targeted/brawn))
		var/datum/action/cooldown/bloodsucker/power = power_type
		TEST_ASSERT(!initial(power.visible_magic), "[power_type] counts as magic")
	for(var/power_type in list(/datum/action/cooldown/bloodsucker/targeted/mesmerize, /datum/action/cooldown/bloodsucker/targeted/mesmerize/dominate, /datum/action/cooldown/bloodsucker/cloak, /datum/action/cooldown/bloodsucker/targeted/trespass))
		var/datum/action/cooldown/bloodsucker/power = power_type
		TEST_ASSERT(initial(power.visible_magic), "[power_type] does not count as magic")
	vampire.mind.remove_antag_datum(/datum/antagonist/bloodsucker)

/// An inhibited cultist does not count toward invoking a rune.
/datum/unit_test/antimagic_cult_runes

/datum/unit_test/antimagic_cult_runes/Run()
	var/mob/living/carbon/human/consistent/cultist = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/effect/rune/empower/rune = allocate(/obj/effect/rune/empower, run_loc_floor_bottom_left)
	TEST_ASSERT(cultist in rune.can_invoke(cultist), "The invoker was not counted")
	ADD_TRAIT(cultist, TRAIT_MANSUS_INHIBITION, "unit_test")
	TEST_ASSERT(!(cultist in rune.can_invoke(cultist)), "An inhibited invoker was counted")

/// Heretic blades lose their magic on hit for an inhibited wielder or against a protected victim.
/datum/unit_test/antimagic_heretic_blades

/datum/unit_test/antimagic_heretic_blades/Run()
	var/mob/living/carbon/human/consistent/wielder = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/item/melee/sickly_blade/blade = allocate(/obj/item/melee/sickly_blade)

	TEST_ASSERT(!blade.magic_fails_against(wielder, victim), "Blade magic failed on an unprotected victim")
	ADD_TRAIT(victim, TRAIT_ANTIMAGIC, "unit_test")
	TEST_ASSERT(blade.magic_fails_against(wielder, victim), "Blade magic went through antimagic")
	REMOVE_TRAIT(victim, TRAIT_ANTIMAGIC, "unit_test")
	ADD_TRAIT(wielder, TRAIT_MANSUS_INHIBITION, "unit_test")
	TEST_ASSERT(blade.magic_fails_against(wielder, victim), "An inhibited heretic's blade still used magic")

/// An inhibited heretic cannot summon.
/datum/unit_test/antimagic_heretic_summons

/datum/unit_test/antimagic_heretic_summons/Run()
	var/mob/living/carbon/human/consistent/heretic = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	ADD_TRAIT(heretic, TRAIT_MANSUS_INHIBITION, "unit_test")
	var/datum/heretic_knowledge/knowledge = new /datum/heretic_knowledge/summon/fire_shark()
	var/mobs_before = length(GLOB.mob_living_list)
	TEST_ASSERT(!knowledge.summon_ritual_mob(heretic, run_loc_floor_bottom_left, /mob/living/basic/heretic_summon/fire_shark), "An inhibited heretic summoned a monster")
	TEST_ASSERT_EQUAL(length(GLOB.mob_living_list), mobs_before, "A summon was spawned for an inhibited heretic")
	qdel(knowledge)
