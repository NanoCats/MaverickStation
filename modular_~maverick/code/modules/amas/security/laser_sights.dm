/**
 * Laser sights on AMAS guns.
 *
 * A unit holding a gun with a laser sight shows what it is aiming at from the moment it locks on: through its reaction
 * time before the first shot, and between shots for as long as it keeps shooting. That is the telegraph. A player sees a
 * red line land on them before the bullets do.
 *
 * shoot_with() runs every think while a unit is engaged, so each call refreshes the beam. Once the unit stops aiming at
 * the target (it is down, out of sight, or the unit moved on) the beam fades after LASER_SIGHT_NPC_HOLD.
 */
/datum/amas_brain/shoot_with(obj/item/gun/gun, mob/living/target, reason)
	. = ..()
	if(!. || isnull(gun) || QDELETED(target))
		return
	var/datum/component/laser_sight/sight = gun.GetComponent(/datum/component/laser_sight)
	sight?.point_at(target)
