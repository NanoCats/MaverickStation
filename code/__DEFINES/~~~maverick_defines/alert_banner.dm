// Alert banners: the Payday style strip in the top right of everyone's screen. See modular_~maverick/code/modules/alert_banner/.

/// The four kinds of banner. The kind sets the colour and the icon. Higher kinds win the screen over lower ones.
/// Yellow, with a warning sign: something is going on. An antagonist went loud, or security is on the attack.
#define ALERT_BANNER_ASSAULT "assault"
/// Green, with a warning sign: it is over. Shown for a moment, then it closes by itself.
#define ALERT_BANNER_SURVIVED "survived"
/// Blue, with a running figure and a timer: a countdown.
#define ALERT_BANNER_COUNTDOWN "countdown"
/// Red, with a padlock: no way back.
#define ALERT_BANNER_ENDLESS "endless"

/// Every kind, quietest first. A banner of a later kind takes the screen from one of an earlier kind.
#define ALERT_BANNER_KINDS list(ALERT_BANNER_SURVIVED, ALERT_BANNER_ASSAULT, ALERT_BANNER_COUNTDOWN, ALERT_BANNER_ENDLESS)

/// How long a green banner stays up before it closes by itself
#define ALERT_BANNER_SURVIVED_TIME (8 SECONDS)

/// How long the icon box takes to fade in, before the bar opens out of it
#define ALERT_BANNER_BOX_TIME (0.2 SECONDS)
/// How long the bar takes to slide open, or shut
#define ALERT_BANNER_OPEN_TIME (0.35 SECONDS)
/// How long the words take to fade in or out
#define ALERT_BANNER_TEXT_FADE (0.15 SECONDS)
/// The whole closing animation, after which the next banner may open
#define ALERT_BANNER_CLOSE_TIME (ALERT_BANNER_TEXT_FADE + ALERT_BANNER_OPEN_TIME + ALERT_BANNER_BOX_TIME)
/// One pulse of an Endless banner's fill: brighter over the first half, darker over the second
#define ALERT_BANNER_PULSE_TIME (1 SECONDS)
/// How far the glow fades in at the top of a pulse, out of 255
#define ALERT_BANNER_PULSE_ALPHA 230
/// How often the scrolling words move on by one letter
#define ALERT_BANNER_SCROLL_DELAY (0.12 SECONDS)

/// Where the banner sits: tucked into the top right corner, with the bar's top edge 3 pixels under the wanted stars and
/// the icon box 1 pixel in from the right edge. The icon is ALERT_BANNER_ICON_WIDTH pixels wide.
#define ALERT_BANNER_SCREEN_LOC "EAST-3,NORTH-1:17"
/// The width of the banner's icon canvas, in pixels
#define ALERT_BANNER_ICON_WIDTH 128
/// The bar's width and height in pixels, and where its bottom edge sits on the canvas
#define ALERT_BANNER_BAR_WIDTH 112
#define ALERT_BANNER_BAR_HEIGHT 22
#define ALERT_BANNER_BAR_Y 5
/// How many letters fit in the bar at once, and how many fit beside a timer
#define ALERT_BANNER_CHARACTERS 19
#define ALERT_BANNER_CHARACTERS_TIMED 13
/// What goes between repeats of the words as they scroll
#define ALERT_BANNER_SEPARATOR " /// "

/// A going-loud threat that does nothing for this long drops its banner without a green one: it went quiet, not down
#define ALERT_THREAT_QUIET_TIME (3 MINUTES)

/// Where a server keeps its own going-loud music. Not committed, so music that cannot be hosted in the repository stays on the server.
#define ALERT_MUSIC_FOLDER "config/maverick/loud_music/"
/// How loud going-loud music plays, as a percentage of the player's alert music volume. Matches AMAS_WANTED_MUSIC_VOLUME, so
/// the swap from wanted music to a banner's music does not jump in level. Both sets of shipped loops are levelled to the
/// same loudness, and a server's own tracks should be too (see config/maverick/loud_music/README.md).
#define ALERT_MUSIC_VOLUME 35
/// How long going-loud music takes to fade out when its banner closes
#define ALERT_MUSIC_FADE_TIME (2 SECONDS)
#define ALERT_MUSIC_FADE_STEPS 8
