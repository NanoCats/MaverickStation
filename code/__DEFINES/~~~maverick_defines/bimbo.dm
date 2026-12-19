// Bimbo quirk and ray. See modular_~maverick/code/modules/bimbo/

/// Trait source for everything the bimbo component adds
#define BIMBO_TRAIT_SOURCE "bimbo_component"

/// Highest intensity anyone can reach
#define BIMBO_MAX_INTENSITY 100
/// Lowest intensity the quirk slider allows, so the quirk is never free points
#define BIMBO_QUIRK_MIN_INTENSITY 25
/// Intensity added by one ray hit or one hexacrocin overdose roll
#define BIMBO_HIT_INTENSITY 10
/// Ray intensity removed per life tick while pentacamphor is in the system
#define BIMBO_CURE_PER_TICK 2

/// Pink used for the lipstick when nothing else is set
#define BIMBO_DEFAULT_LIPSTICK_COLOR "#ff69b4"

// Tiers. A tier starts at the listed intensity.
#define BIMBO_TIER_NONE 0
#define BIMBO_TIER_DITZY 1
#define BIMBO_TIER_AIRHEAD 2
#define BIMBO_TIER_BIMBO 3
#define BIMBO_TIER_BUBBLEHEADED 4

#define BIMBO_AIRHEAD_INTENSITY 25
#define BIMBO_BIMBO_INTENSITY 50
#define BIMBO_BUBBLEHEADED_INTENSITY 75

/// Effects act this much stronger at full arousal. Scales up from AROUSAL_LOW.
#define BIMBO_AROUSAL_MAX_MULTIPLIER 1.25
/// Effects act this much weaker during the clarity window after climax
#define BIMBO_CLARITY_MULTIPLIER 0.75
/// How long the clarity window lasts
#define BIMBO_CLARITY_DURATION (3 MINUTES)
/// How long climax keeps the arousal floor off
#define BIMBO_SATIETY_DURATION (10 MINUTES)
/// While satiated, a met need keeps the satiety going for at least this long
#define BIMBO_SATIETY_SUSTAIN (3 MINUTES)

/// Arousal floor at full intensity. Scales down with intensity.
#define BIMBO_AROUSAL_FLOOR_MAX 40
/// Arousal gained when someone examines you while you are exposed
#define BIMBO_EXAMINE_AROUSAL 8
/// Arousal gained when you examine something lewd
#define BIMBO_EXAMINING_AROUSAL 5
/// Stamina lost per lewd interaction on you at full intensity
#define BIMBO_LEWD_STAMINA_MAX 30
/// How long hypnosis lasts on a mindshielded bimbo before the implant clears it
#define BIMBO_MINDSHIELD_SHAKE_OFF (2 MINUTES)
/// Alert category for the heat icon
#define ALERT_BIMBO_HEAT "bimbo_heat"

/// Breast size floor at full intensity. 16 is a P cup (leadership's pick). The sizes past P take much bigger leaps.
/// The floor scales with intensity, so 25% is a D, 50% an H and 75% an L. Bigger is up to the player.
#define BIMBO_BREAST_FLOOR_MAX 16
/// Butt size floor at full intensity. 5 is one step past "hefty".
#define BIMBO_BUTT_FLOOR_MAX 5

/// Long actions shorter than this never get interrupted by the short attention span
#define BIMBO_ATTENTION_SPAN (10 SECONDS)
/// An invasive lewd thought pops up at most this often
#define BIMBO_INVASIVE_THOUGHT_COOLDOWN (1 MINUTES)
/// The short attention span drops an action at most this often
#define BIMBO_LOSE_FOCUS_COOLDOWN (1 MINUTES)
/// How far away shiny things can distract you
#define BIMBO_SHINY_RANGE 2

/// Share of negative mood that blissful ignorance cancels at full intensity
#define BIMBO_BLISS_MAX 0.5
/// Relief while an overwrite is active, then once it becomes permanent.
#define BIMBO_BLISS_OVERWRITE 0.8
#define BIMBO_BLISS_PERMANENT 0.95
/// Extra mood for a bimbo wearing her Seamless Heels, on top of the cute outfit mood
#define BIMBO_SEAMLESS_HEELS_MOOD 3
/// Do-after slowdown at full intensity
#define BIMBO_MAX_ACTION_SLOWDOWN 0.2
/// Bubbleheaded only: chance that she stumbles over a word longer than the length cap (she still says it)
#define BIMBO_FORGET_WORD_CHANCE 20

// Moods a bimbo line can be in, which pick its mannerisms
#define BIMBO_MOOD_NEUTRAL "neutral"
#define BIMBO_MOOD_HAPPY "happy"
#define BIMBO_MOOD_SAD "sad"
#define BIMBO_MOOD_QUESTION "question"
#define BIMBO_MOOD_EMERGENCY "emergency"

/// From /datum/interaction/act() on the target of a lewd interaction: (mob/living/carbon/human/user, datum/interaction/interaction)
#define COMSIG_HUMAN_LEWD_INTERACTION_RECEIVED "human_lewd_interaction_received"

// THOT Accelerator (the bimbo pulse rifle)
/// Label shown when examining the rifle
#define COMPANY_LUSTWISH "It has a glossy <b>[span_purple("LustWish")]</b> label on it."
/// Shots per full pulse rifle cell
#define BIMBO_RIFLE_SHOTS 100
/// Bimbonium injected by one brain-melt pulse
#define BIMBO_PULSE_DOSE 5
/// Arousal gained the moment a pulse hits
#define BIMBO_PULSE_AROUSAL 8
/// Chance that a pulse makes the target giggle, moan or similar
#define BIMBO_PULSE_EMOTE_CHANCE 60

/// Pink for the makeover outfit, heels and ID trim
#define BIMBO_MAKEOVER_PINK "#ff69b4"
/// Stripper outfit skin the overwrite picks
#define BIMBO_STRIPPER_SKIN "Latex"
/// The Makeover button's palette, in the order GAGS channels get it: hot pink, white, LustWish pink, bright violet, soft pink
#define BIMBO_MAKEOVER_PALETTE list("#ff69b4", "#ffffff", "#E590B9", "#AD66BE", "#ffb6d9")
/// LustWish palette pink (leadership's palette board)
#define BIMBO_LUSTWISH_PINK "#E590B9"
/// Slut collar colors: collar, tag
#define BIMBO_COLLAR_COLORS "#2C2B32#7B48A6"
/// The LustWish palette, in the order GAGS channels get it: main charcoal, main purple, pink glow, cool grey, bright violet, deep shadow
#define BIMBO_LUSTWISH_SUIT_PALETTE list("#2C2B32", "#7B48A6", "#E590B9", "#353D46", "#AD66BE", "#1C1B20")
/// The LustWish blue palette, matched slot for slot to the black-teal stripper outfit: main charcoal, main teal, cyan glow, cool grey, bright teal, deep shadow
#define BIMBO_LUSTWISH_BLUE_PALETTE list("#2C2B32", "#1B88AD", "#00D6C5", "#353D46", "#15B1BF", "#1C1B20")
/// What an ID card says after the overwrite. Plain cards also turn LustWish black.
#define BIMBO_ID_DESC "A glossy black card with SLUT stamped across it in hot pink foil, LustWish style. It opens the same doors as before. It just tells everyone what you're for."
/// What a gold card says after the overwrite. Gold cards stay gold.
#define BIMBO_ID_GOLD_DESC "A golden card with SLUT engraved across it in looping script. Proof that you can sleep your way to any position at this company."
/// The job title the makeover puts on your ID
#define BIMBO_ID_ASSIGNMENT "Slut"

// Bimbonium, the reagent the pulses inject
/// Intensity added per life tick while Bimbonium is in your system. About 3 per pulse, so roughly 30 pulses to max.
#define BIMBONIUM_INTENSITY_PER_TICK 0.3
/// Arousal added per life tick while Bimbonium is in your system
#define BIMBONIUM_AROUSAL_PER_TICK 2
/// Chance per life tick to take the next makeover step (hair, figure, breasts)
#define BIMBONIUM_MAKEOVER_STEP_CHANCE 25
/// Stamina lost per tick while overdosed on Bimbonium
#define BIMBONIUM_OVERDOSE_STAMINA 2
/// How long the reality overwrite knocks you out
#define BIMBO_OVERWRITE_KNOCKOUT (4 SECONDS)
/// PDA colors after the reality overwrite
#define BIMBO_PDA_COLORS "#ff69b4#ffffff"
/// Overdose amount: ten pulses in a short time (leadership, 2026-11-29)
#define BIMBONIUM_OVERDOSE 50

// Bimbo ray hair settings
#define BIMBO_RAY_HAIR_KEEP "Leave it alone"
#define BIMBO_RAY_HAIR_BLONDE "Platinum blonde"
#define BIMBO_RAY_HAIR_CUSTOM "Custom color"
/// The ray's blonde
#define BIMBO_RAY_BLONDE_COLOR "#f3e3b5"

// Full bimbo cripples (Bubbleheaded tier unless noted)
/// Butterfingers drops something at most this often
#define BIMBO_BUTTERFINGERS_COOLDOWN (1 MINUTES)
/// A compulsion pulls you somewhere at most this often
#define BIMBO_COMPULSION_COOLDOWN (90 SECONDS)
/// Steps a compulsion toward someone cute takes you. A mirror pulls you all the way to it.
#define BIMBO_COMPULSION_STEPS 2
/// How long you stand admiring yourself once a mirror has pulled you in
#define BIMBO_MIRROR_ADMIRE_TIME (4 SECONDS)
/// How far a mirror or a cute person can lure you from
#define BIMBO_COMPULSION_RANGE 5
/// Longest walk a mirror can pull you on, so one in view through a window but far around the walls doesn't
#define BIMBO_MIRROR_PATH_LIMIT (BIMBO_COMPULSION_RANGE * 3)
/// Bimbo tier and up: after a passed console roll, no new roll for this long
#define BIMBO_BUTTONS_OK_TIME (10 SECONDS)
/// After a failed console roll, consoles refuse to work for this long
#define BIMBO_BUTTONS_CONFUSED_TIME (3 SECONDS)

// Brainmelted: several pulses in a row
/// Pulses needed inside the window
#define BIMBO_BRAINMELT_HITS 3
/// Window the pulses have to land in
#define BIMBO_BRAINMELT_WINDOW (6 SECONDS)
/// How long brainmelted lasts, refreshed by more pulses
#define BIMBO_BRAINMELT_DURATION (30 SECONDS)

// Taking damage pauses the bimbo effects
/// Brute or burn needed in one hit
#define BIMBO_SUSPEND_MIN_DAMAGE 5
/// How long the pause lasts
#define BIMBO_COMBAT_SUSPEND (20 SECONDS)

// Hardcore
/// The second overwrite warns you
#define BIMBO_HARDCORE_WARNING_OVERWRITES 2
/// The third one is permanent
#define BIMBO_HARDCORE_OVERWRITES 3
/// Time between the lines of the hardcore onset. Twelve stages, then the overwrite.
#define BIMBO_HARDCORE_ONSET_STEP (4.5 SECONDS)
/// Bimbonium in one LustWish pill. Two pills is an overdose.
#define BIMBONIUM_PILL_DOSE 25
/// Hardcore quirk: seconds into the round before the change starts. With the onset, the blackout lands at one minute.
#define BIMBO_HARDCORE_QUIRK_DELAY (6 SECONDS)

// Pink attacks: hardcore holders get episodes, like an asthma attack but pinker
/// Average time between attacks
#define BIMBO_ATTACK_AVERAGE_GAP (20 MINUTES)
/// Shortest time between attacks
#define BIMBO_ATTACK_MIN_GAP (8 MINUTES)
/// How long an attack lasts
#define BIMBO_ATTACK_DURATION (25 SECONDS)

/// LustWish pays every overwritten account this much on top of each paycheck. They were hired for their body.
#define BIMBO_RETAINER (PAYCHECK_CREW * 5)
/// The pink HUD hardcore holders get
#define BIMBO_UI_STYLE 'modular_~maverick/icons/hud/screen_bimbo.dmi'
/// Arousal added by the lewd stages of the hardcore onset
#define BIMBO_ONSET_AROUSAL 25

/// Bimbo PDA theme. The value must match the tgui theme class (tgui/packages/tgui/styles/themes/ntos_bimbo.scss).
#define PDA_THEME_BIMBO "ntos_bimbo"
#define PDA_THEME_BIMBO_NAME "Bimbo"

/// Shown gender classes the bimbo compulsion sorts people into, checked against the attraction pref
#define BIMBO_GENDER_MAN "man"
#define BIMBO_GENDER_WOMAN "woman"
#define BIMBO_GENDER_NONBINARY "nonbinary"
