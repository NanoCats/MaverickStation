/**
 * Dice of fate, the Maverick way. (Aeri)
 *
 * Every die of fate rolls on one table, and no face destroys the roller's body. Whatever happens leaves something
 * medical or a revival can work with.
 *
 * The table is TG's twenty faces (code/game/objects/items/dice.dm), with four changes:
 * - 1: TG turned you to dust. Here you get Bubber's smite roulette instead, which the wizardly die of fate already used.
 * - 4: TG deleted everything you held and wore. Here it all gets locked in a clown crate at your feet.
 * - 5: TG turned you into a monkey for good. Here it starts a Random Chimp Event somewhere on the station.
 * - 6: TG slowed you down forever. Here the slowness wears off after ten minutes.
 *
 * This file is the one place the table lives. TG's die (/obj/item/dice/d20/fate) and Bubber's wizardly die of fate
 * (/obj/item/dice/d20/teleporting_die_of_fate, modular_zubbers/code/modules/wizard_dize/) both roll on it. Bubber's die
 * keeps its own 20: it still makes you a wizard and goes away.
 */

/// How long the slowness from a roll of 6 lasts
#define FATE_SLOWNESS_DURATION (10 MINUTES)

/// Rolls the face on the shared table. The die is src, and things the face makes appear around it.
/obj/item/dice/d20/proc/fate_effect(mob/living/carbon/human/user, roll)
	var/turf/selected_turf = get_turf(src)
	switch(roll)
		if(1)
			// Maverick: smite roulette, not dust
			selected_turf.visible_message(span_userdanger("[src] lashes out at [user]!"))
			user.investigate_log("has been smited by a die of fate.", INVESTIGATE_DEATHS)
			fate_smite(user)
		if(2)
			// TG: death
			selected_turf.visible_message(span_userdanger("[user] suddenly dies!"))
			user.investigate_log("has been killed by a die of fate.", INVESTIGATE_DEATHS)
			user.death()
		if(3)
			// TG: swarm of creatures
			selected_turf.visible_message(span_userdanger("A swarm of creatures surrounds [user]!"))
			for(var/direction in GLOB.alldirs)
				var/turf/stepped_turf = get_step(get_turf(user), direction)
				do_sparks(3, FALSE, stepped_turf)
				new /mob/living/basic/creature(stepped_turf)
		if(4)
			// Maverick: gear goes into a clown crate, not into the void
			selected_turf.visible_message(span_userdanger("Everything [user] is holding and wearing vanishes into a clown crate!"))
			fate_crate_gear(user)
		if(5)
			// Maverick: a Random Chimp Event, not a permanent monkey
			selected_turf.visible_message(span_userdanger("[user] hears distant chimpanzee screeching..."))
			force_event_async(/datum/round_event_control/random_chimp_event, "a die of fate")
		if(6)
			// TG's slowness, but it wears off
			selected_turf.visible_message(span_userdanger("[user] starts moving slower!"))
			user.add_movespeed_modifier(/datum/movespeed_modifier/die_of_fate)
			addtimer(CALLBACK(user, TYPE_PROC_REF(/mob, remove_movespeed_modifier), /datum/movespeed_modifier/die_of_fate), FATE_SLOWNESS_DURATION, TIMER_UNIQUE | TIMER_OVERRIDE)
		if(7)
			// TG: thrown by unseen forces
			selected_turf.visible_message(span_userdanger("Unseen forces throw [user]!"))
			user.Stun(6 SECONDS)
			user.adjust_brute_loss(50)
			var/throw_dir = pick(GLOB.cardinals)
			var/atom/throw_target = get_edge_target_turf(user, throw_dir)
			user.throw_at(throw_target, 200, 4)
		if(8)
			// TG: fuel tank explosion. No devastation, so nobody is gibbed.
			selected_turf.visible_message(span_userdanger("An explosion bursts into existence around [user]!"))
			explosion(get_turf(user), devastation_range = -1, light_impact_range = 2, flame_range = 2, explosion_cause = src)
		if(9)
			// TG: a cold
			var/datum/disease/cold = new /datum/disease/cold()
			selected_turf.visible_message(span_userdanger("[user] looks a little under the weather!"))
			user.ForceContractDisease(cold, FALSE, TRUE)
		if(10)
			// TG: nothing
			selected_turf.visible_message(span_userdanger("Nothing seems to happen."))
		if(11)
			// TG: cookie
			selected_turf.visible_message(span_userdanger("A cookie appears out of thin air!"))
			var/obj/item/food/cookie/ooh_a_cookie = new(drop_location())
			do_smoke(0, src, drop_location())
			ooh_a_cookie.name = "Cookie of Fate"
		if(12)
			// TG: full heal
			selected_turf.visible_message(span_userdanger("[user] looks very healthy!"))
			user.revive(ADMIN_HEAL_ALL)
		if(13)
			// TG: mad dosh
			selected_turf.visible_message(span_userdanger("Mad dosh shoots out of [src]!"))
			for(var/direction in GLOB.alldirs)
				var/turf/dirturf = get_step(selected_turf, direction)
				if(prob(50))
					new /obj/item/stack/spacecash/c1000(dirturf)
					continue
				var/obj/item/storage/bag/money/bag_money = new(dirturf)
				for(var/i in 1 to rand(5, 50))
					new /obj/item/coin/gold(bag_money)
		if(14)
			// TG: free gun
			selected_turf.visible_message(span_userdanger("An impressive gun appears!"))
			do_smoke(0, src, drop_location())
			new /obj/item/gun/ballistic/revolver/mateba(drop_location())
		if(15)
			// TG: random one-use spellbook
			selected_turf.visible_message(span_userdanger("A magical looking book drops to the floor!"))
			do_smoke(0, src, drop_location())
			new /obj/item/book/granter/action/spell/random(drop_location())
		if(16)
			// TG: servant and the spell to summon it
			selected_turf.visible_message(span_userdanger("[user] ripples with newfound magical power!"))
			var/datum/action/cooldown/spell/summon_mob/dice/summon_servant = new(user.mind || user)
			summon_servant.Grant(user)
		if(17)
			// TG: traitor kit
			selected_turf.visible_message(span_userdanger("A suspicious box appears!"))
			new /obj/item/storage/box/syndicate/bundle_a(drop_location())
			do_smoke(0, src, drop_location())
		if(18)
			// TG: Captain's spare ID
			selected_turf.visible_message(span_userdanger("A golden identification card appears!"))
			new /obj/item/card/id/advanced/gold/captains_spare(drop_location())
			do_smoke(0, src, drop_location())
		if(19)
			// TG: intrinsic resistance
			selected_turf.visible_message(span_userdanger("[user] looks very robust!"))
			MODIFY_PHYSIOLOGY(user, BRUTE, 0.5)
			MODIFY_PHYSIOLOGY(user, BURN, 0.5)
		if(20)
			// TG: free wizard
			selected_turf.visible_message(span_userdanger("Magic flows out of [src] and into [user]!"))
			user.mind?.make_wizard()

/// Roll of 4: everything the roller holds and wears is locked in a clown crate at their feet. Things that cannot come off stay on.
/obj/item/dice/d20/proc/fate_crate_gear(mob/living/carbon/human/user)
	var/turf/user_turf = get_turf(user)
	var/obj/structure/closet/crate/clown/crate = new(user_turf)
	do_smoke(0, src, user_turf)
	playsound(user_turf, 'sound/items/bikehorn.ogg', 50, TRUE)
	for(var/obj/item/gear as anything in user.drop_everything(del_on_drop = FALSE, force = FALSE, del_if_nodrop = FALSE))
		if(QDELETED(gear) || gear.loc != user_turf)
			continue
		gear.forceMove(crate)
	return crate

/**
 * Roll of 1: Bubber's smite roulette, moved here so every die of fate uses it.
 *
 * Each roll takes the next smite in the list, starting from a random one, so the same smite does not land twice in a row.
 * None of them destroys the body. No kink smites go in this list. (Aeri)
 */
/obj/item/dice/d20/proc/fate_smite(mob/living/carbon/human/target)
	var/static/smite_index = 0
	if(!smite_index)
		smite_index = rand(1, 9)
	var/smite = (smite_index % 9)
	smite_index++
	switch(smite)
		if(0)
			// Bad luck
			target.AddComponent(/datum/component/omen, incidents_left = 7, bless_fixable = TRUE)
			to_chat(target, span_warning("You get a bad feeling about this..."))
		if(1)
			// Brain damage, one point short of death
			target.adjust_organ_loss(ORGAN_SLOT_BRAIN, BRAIN_DAMAGE_DEATH - 1, BRAIN_DAMAGE_DEATH - 1)
			to_chat(target, span_warning("You feel <b>stupid</b> for rolling [src]..."))
		if(2)
			// Forced to speak a random language
			target.apply_status_effect(/datum/status_effect/tower_of_babel, 5 MINUTES)
			to_chat(target, span_warning("Come, let us go down and confuse their language there, so that they will not understand one another's speech. It'd be fucking hilarious!"))
		if(3)
			// A fireball falls on you
			target.Immobilize(3 SECONDS)
			new /obj/effect/temp_visual/target(get_turf(target))
			to_chat(target, span_warning("I CAST FIREBALL!"))
		if(4)
			// Lightning bolt
			var/turf/lightning_source = get_turf(src)
			lightning_source.Beam(target, icon_state = "lightning[rand(1, 12)]", time = 5)
			target.adjust_fire_loss(LIGHTNING_BOLT_DAMAGE)
			playsound(get_turf(target), 'sound/effects/magic/lightningbolt.ogg', 50, TRUE)
			target.electrocution_animation(LIGHTNING_BOLT_ELECTROCUTION_ANIMATION_LENGTH)
			to_chat(target, span_warning("LIGHTNING BOLT!!"))
		if(5)
			// Phobia of the coders
			target.gain_trauma(/datum/brain_trauma/mild/phobia/ocky_icky, TRAUMA_RESILIENCE_SURGERY)
			to_chat(target, span_warning("Those damn coders are out to get us!!!"))
		if(6)
			// An immovable rod comes for you. It hurts badly and can take limbs, but leaves a body.
			var/turf/target_turf = get_turf(target)
			var/startside = pick(GLOB.cardinals)
			var/turf/start_turf = spaceDebrisStartLoc(startside, target_turf.z)
			var/turf/end_turf = spaceDebrisFinishLoc(startside, target_turf.z)
			if(start_turf && end_turf)
				new /obj/effect/immovablerod(start_turf, end_turf, target, FALSE)
			to_chat(target, span_warning("Huh. Nothing seems to have happened. I guess I am unstoppable..."))
		if(7)
			// A supply pod lands on you
			target.Immobilize(3 SECONDS)
			podspawn(list(
				"target" = get_turf(target),
				"path" = /obj/structure/closet/supplypod/centcompod,
				"style" = /datum/pod_style/centcom,
				"spawn" = /obj/item/toy/plush/lizard_plushie,
				"damage" = 50,
				"explosionSize" = list(0, 0, 2, 4),
				"effectStun" = TRUE
			))
			to_chat(target, span_warning("SPECIAL DELIVERY!"))
		if(8)
			// You turn into a lizard. If you are one already, you become scared of lizards.
			if(target.dna && !istype(target.dna.species, /datum/species/lizard))
				target.set_species(/datum/species/lizard)
				to_chat(target, span_warning("You're a lizard, Harry."))
			else
				target.gain_trauma(/datum/brain_trauma/mild/phobia/lizards, TRAUMA_RESILIENCE_SURGERY)
				to_chat(target, span_warning("Wait a minute, I've been a LIZARD THIS WHOLE TIME?"))

// TG's die of fate rolls on the shared table
/obj/item/dice/d20/fate/effect(mob/living/carbon/human/user, roll)
	return fate_effect(user, roll)

// Bubber's wizardly die of fate rolls on the shared table too. A 20 still makes you a wizard the Bubber way.
/obj/item/dice/d20/teleporting_die_of_fate/effect(mob/living/carbon/human/user, roll)
	if(roll == 20)
		return ..()
	var/turf/current_turf = get_turf(src)
	new /obj/effect/temp_visual/emp/pulse(current_turf) // Does not cause an EMP
	playsound(current_turf, 'sound/effects/magic/magic_missile.ogg', 50, 8, FALSE)
	if(roll == 1)
		user.emote("scream")
		notify_ghosts(
			"[user] got a 1 while rolling [src]! Point and laugh at them!",
			source = user,
		)
	fate_effect(user, roll)
	if(do_teleport)
		relocate()

// Bubber's own smite proc now hands off to the shared roulette
/obj/item/dice/d20/teleporting_die_of_fate/apply_random_smite(mob/living/carbon/human/target)
	fate_smite(target)

/obj/item/dice/d20/teleporting_die_of_fate/examine(mob/user)
	. = ..()
	. += span_notice("Anything in between could happen too.")

/datum/round_event_control/wizard_dice
	description = "A magical d20 is teleported to station and hops between crewmembers. Every face does something: a 20 makes the roller a wizard, a 1 smites them."

#undef FATE_SLOWNESS_DURATION
