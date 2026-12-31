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

/// Soft electric hum while a railgun is in someone's hand. Made to sit in the background for a long time without
/// grating: quiet low rumble (mostly 80 to 250 Hz) with a faint 100 Hz core, nothing in the bright range where hearing
/// is sharpest, and a slow drift over an eight second seamless loop instead of a fixed tone.
/datum/looping_sound/railgun_hum
	mid_sounds = list('modular_~maverick/sound/weapons/railgun_hum.ogg' = 1)
	mid_length = 8 SECONDS
	volume = 12
	extra_range = -12 // only the wielder and people right next to them hear it
	falloff_exponent = 10
	ignore_walls = FALSE
	// A sound token cuts the hum the moment the loop stops (holstered, put down, stowed), instead of letting the last
	// eight second sample play out.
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

/// How long the electric arc lasts when a railgun fires.
#define RAILGUN_ARC_TIME (0.2 SECONDS)
/// Lightning blue, as red, green and blue from 0 to 1, for the arc on the coils.
#define RAILGUN_ARC_RED 0.72
#define RAILGUN_ARC_GREEN 0.9
#define RAILGUN_ARC_BLUE 1

/// A moment of pale blue light around a railgun as it fires. It has no sprite: only the light.
/obj/effect/temp_visual/railgun_arc
	name = "electric arc"
	icon = null
	icon_state = null
	duration = RAILGUN_ARC_TIME
	light_range = 2
	light_power = 2
	light_color = "#b8e6ff"

/**
 * The electric arc as a railgun fires: a flash of blue light where it is, and end_arc called once it is over.
 *
 * The gun sets its own arc flag before calling this and clears it in end_arc, so its coils draw blue in between.
 */
/proc/start_railgun_arc(obj/item/gun/railgun, datum/callback/end_arc)
	var/turf/spot = get_turf(railgun)
	if(spot)
		new /obj/effect/temp_visual/railgun_arc(spot)
	addtimer(end_arc, RAILGUN_ARC_TIME, TIMER_UNIQUE | TIMER_OVERRIDE)

/// The coil lights redrawn in bright lightning blue for the arc: the shape of light_state in icon_file, glowing at full strength.
/proc/railgun_arc_overlays(icon_file, light_state, atom/source)
	var/mutable_appearance/arc = mutable_appearance(icon_file, light_state)
	arc.color = list(0, 0, 0, 0, 0, 0, 0, 0, 0, RAILGUN_ARC_RED, RAILGUN_ARC_GREEN, RAILGUN_ARC_BLUE)
	return list(arc, emissive_appearance(icon_file, light_state, source, alpha = source.alpha, effect_type = EMISSIVE_NO_BLOOM))

#undef RAILGUN_ARC_TIME
#undef RAILGUN_ARC_RED
#undef RAILGUN_ARC_GREEN
#undef RAILGUN_ARC_BLUE
