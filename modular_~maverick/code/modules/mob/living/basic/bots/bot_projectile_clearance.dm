// Shots pass over small bots unless someone aims at the bot itself.
//
// A securitron or medibot stands about a foot tall. A turret shooting a stoat across the AI
// satellite antechamber hit Officer Pingsky 252 times because Pingsky stood in the line of fire.
// Now a projectile only hits a small bot when the bot is what it was fired at, the same way shots
// already pass over people lying on the floor. Big bots (ED-209, MULEbots) still block shots.

/// TRUE if stray projectiles fly over this bot. Big bots return FALSE.
/mob/living/basic/bot/proc/maverick_projectiles_pass_over()
	return TRUE

/mob/living/basic/bot/secbot/ed209/maverick_projectiles_pass_over()
	return FALSE

/mob/living/basic/bot/mulebot/maverick_projectiles_pass_over()
	return FALSE

/// TRUE if projectile should fly over target instead of hitting it.
/proc/maverick_projectile_passes_over(obj/projectile/projectile, atom/target)
	if(!istype(target, /mob/living/basic/bot) || projectile.original == target)
		return FALSE
	var/mob/living/basic/bot/small_bot = target
	return small_bot.maverick_projectiles_pass_over()

/mob/living/basic/bot/CanAllowThrough(atom/movable/mover, border_dir)
	if(isprojectile(mover) && maverick_projectile_passes_over(mover, src))
		return TRUE
	return ..()

/obj/projectile/can_hit_target(atom/target, direct_target = FALSE, ignore_loc = FALSE, cross_failed = FALSE)
	if(!direct_target && maverick_projectile_passes_over(src, target))
		return FALSE
	return ..()
