// Laser sights, see modular_~maverick/code/datums/components/laser_sight.dm

/// Beam colour a new sight starts with
#define LASER_SIGHT_DEFAULT_COLOR "#CB0000"
/// Spread a standard sight takes off each shot
#define LASER_SIGHT_ACCURACY_STANDARD 5
/// Spread a black market sight takes off each shot
#define LASER_SIGHT_ACCURACY_SYNDIE 12
/// Typed as the beam colour, this toggles rainbow mode
#define LASER_SIGHT_RAINBOW_MAGIC "fabulousputin"
/// Deciseconds each beam piece lasts. The beam is redrawn every fastprocess tick, so this only covers the gap.
#define LASER_SIGHT_TRACER_LIFE 3
/// Furthest the beam reaches, in tiles
#define LASER_SIGHT_RANGE 20
/// Throw range multiplier for laser guided items that are not guns
#define LASER_THROW_RANGE_MULT 2
/// Deciseconds a sight shaves off its gun's fire delay
#define LASER_SIGHT_FIRE_DELAY_OFFSET 1
/// How far the drawn beam end moves toward the aim point each tick. 1 always snaps; lower sweeps slower.
#define LASER_SIGHT_BEAM_SMOOTHING 0.6
/// Aim jumps longer than this many tiles snap instead of sweeping. 0 always snaps.
#define LASER_SIGHT_SNAP_DISTANCE 5
/// Deciseconds an NPC's aim keeps showing after its last point_at() call
#define LASER_SIGHT_NPC_HOLD (1.5 SECONDS)
/// The cursor reticle, white so it can be tinted to the beam colour
#define LASER_SIGHT_RETICLE_ICON 'modular_~maverick/icons/effects/mouse_pointers/laser_reticle.dmi'
