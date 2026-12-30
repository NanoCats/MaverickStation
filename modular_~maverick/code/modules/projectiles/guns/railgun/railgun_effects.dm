// Look and sound shared by both FLUX railguns, after the GTA V railgun: a soft hum while held, a loud
// explosive report, and a thin pale bolt that flashes from muzzle to target and fades.

/// The bolt's thin pale line. Drawn crisp and bright, then fades out over the tracer's life.
/obj/effect/projectile/tracer/railgun
	name = "railgun bolt"
	icon = 'modular_~maverick/icons/obj/weapons/guns/railgun_tracer.dmi'
	icon_state = "railgun_bolt"

/obj/effect/projectile/tracer/railgun/Initialize(mapload)
	. = ..()
	animate(src, alpha = 0, time = PROJECTILE_TRACER_DURATION, easing = CUBIC_EASING | EASE_IN)

/// A small white flash at the muzzle.
/obj/effect/projectile/muzzle/railgun
	name = "railgun flash"
	icon = 'modular_~maverick/icons/obj/weapons/guns/railgun_tracer.dmi'
	icon_state = "railgun_muzzle"

/// Soft electric hum while a railgun is in someone's hand.
/datum/looping_sound/railgun_hum
	mid_sounds = list('modular_~maverick/sound/weapons/railgun_hum.ogg' = 1)
	mid_length = 2 SECONDS
	volume = 12
	extra_range = -12 // only the wielder and people right next to them hear it
	falloff_exponent = 10
	ignore_walls = FALSE
	// A sound token cuts the hum the moment the loop stops (holstered, put down, stowed), instead of letting the last
	// two second sample play out.
	use_sound_tokens = TRUE

/**
 * Starts or stops a railgun's hum to match where it is.
 *
 * Call it from equipped() and dropped(). The hum plays only while the gun is held in a hand.
 */
/proc/update_railgun_hum(obj/item/gun/railgun, datum/looping_sound/railgun_hum/hum)
	if(!hum)
		return
	var/mob/living/holder = railgun.loc
	if(!istype(holder) || !holder.is_holding(railgun))
		hum.stop()
		return
	// The hum plays from the wielder, not the gun. A held gun never moves by itself, so a hum played from it
	// would stay where it started while the wielder walks off.
	if(hum.is_active() && hum.parent != holder)
		hum.stop()
	if(!hum.is_active())
		hum.start(holder)

/// The report's explosive boom, layered on top of the gun's own fire sound. Heard well across the station.
/proc/play_railgun_report(atom/source)
	playsound(source, 'sound/effects/explosion/explosion2.ogg', 70, TRUE, extrarange = 6, falloff_exponent = 3)
