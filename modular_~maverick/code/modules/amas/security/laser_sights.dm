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

/**
 * Outside teams and five-star reinforcements come with laser sights on every gun they carry: SolGov Marshals and SWAT,
 * Central Command ERTs, MaxTac and the death squad, and the station officers sent in SWAT gear at five stars.
 */
/datum/controller/subsystem/amas/make_team_member(turf/spot, datum/amas_wanted/entry, brain_type, role = AMAS_MAXTAC_ASSAULT)
	var/mob/living/carbon/human/member = ..()
	if(!QDELETED(member))
		amas_fit_laser_sights(member)
	return member

/// Puts a standard laser sight on every gun this mob carries that does not have one yet
/proc/amas_fit_laser_sights(mob/living/carrier)
	for(var/obj/item/gun/gun in carrier.get_all_contents())
		gun.AddComponent(/datum/component/laser_sight)
