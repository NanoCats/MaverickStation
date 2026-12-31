/**
 * The Alert Banner HD Lab: an admin test that puts the same banner up drawn several ways at once, so a real game
 * client shows which way looks sharpest. Nothing in a round uses it.
 *
 * Rows from the top of the screen, all on the right edge:
 * 1. Today's banner (the normal alert banner system, in game pixels).
 * 2. HD sprite: the banner drawn at 3x in alert_hd_lab.dmi and shrunk to a third, without PIXEL_SCALE.
 * 3. Maptext at 3x size on that sprite, shrunk with it: does the client draw maptext before or after the shrink?
 * 4. Maptext at game size in Barlow Condensed, over the HD sprite bar.
 * 5. The row 2 sprite with PIXEL_SCALE on, to show what the setting costs.
 * 6 to 9. A see-through browser over the map (the same kind of control as the escape menu), sized to the map's zoom,
 *    drawing the banner with real fonts at the screen's own resolution: Grand9K, Barlow, Roboto and Oswald.
 */

/// The browser control's id. It is made at runtime as a child of the map's window.
#define HD_LAB_CONTROL "maverick_hd_lab"
/// The browser rows' size, in game pixels: a 40 pixel label column, then the 143 pixel banner, then four 22 pixel rows
#define HD_LAB_BROWSER_WIDTH 183
#define HD_LAB_BROWSER_HEIGHT 103
/// Where each row's top edge sits, in game pixels below the top of the map
#define HD_LAB_ROW_TOPS list(50, 77, 104, 131)
#define HD_LAB_BROWSER_TOP 158
/// How often the lab reads the map's size and zoom, to keep the browser rows lined up with the game pixels
#define HD_LAB_SYNC_TIME (2 SECONDS)
/// The scrolling speed of the browser rows, in game pixels a second
#define HD_LAB_SPEED 30
/// The banner's words
#define HD_LAB_WORDS "/// WIZARD FEDERATION ASSAULT"
#define HD_LAB_TEXT_COLOUR "#d8b8ff"

/client/var/datum/alert_hd_lab/alert_hd_lab

ADMIN_VERB(alert_hd_lab, R_DEBUG, "Alert Banner HD Lab", "Show the wizard banner drawn several ways at once (game pixels, HD sprites, maptext and a see-through browser), to compare how sharp each looks on this client. Run it again to close it.", ADMIN_CATEGORY_DEBUG)
	if(user.alert_hd_lab)
		QDEL_NULL(user.alert_hd_lab)
		to_chat(user, span_notice("Alert Banner HD Lab closed."))
		return
	var/mode = tgui_alert(user, "Normal, or with the browser rows set to ignore the mouse? Use the second to test whether clicks pass through them to the map.", "Alert Banner HD Lab", list("Normal", "Click-through test"))
	if(isnull(mode) || user.alert_hd_lab)
		return
	user.alert_hd_lab = new /datum/alert_hd_lab(user, mode == "Click-through test")
	to_chat(user, boxed_message(jointext(list(
		span_boldnotice("Alert Banner HD Lab is up. Rows from the top:"),
		"1. Today's banner, in game pixels.",
		"2. HD sprite: drawn at 3x and shrunk to a third, smoothing on.",
		"3. Maptext drawn at 3x and shrunk with the sprite.",
		"4. Maptext at game size, in Barlow.",
		"5. The row 2 sprite with pixel scaling on.",
		"6 to 9. See-through browser rows: real fonts at your screen's resolution.",
		"Change your zoom or window size: the browser rows should follow within 2 seconds. The browser rows need BYOND 516.1680 or newer.",
		"Run the verb again to close it.",
	), "<br>")))
	log_admin("[key_name(user)] opened the Alert Banner HD Lab.")
	BLACKBOX_LOG_ADMIN_VERB("Alert Banner HD Lab")

/// One admin's lab: the screen rows, the browser rows, and the timer that keeps the browser lined up
/datum/alert_hd_lab
	var/client/viewer
	var/click_through = FALSE
	var/list/atom/movable/screen/rows = list()
	var/sync_timer
	/// The last position and size sent to the browser, so it is only moved when the map changes
	var/last_geometry

/datum/alert_hd_lab/New(client/viewer, click_through)
	src.viewer = viewer
	src.click_through = click_through
	show_alert_banner("hd_lab", "WIZARD FEDERATION ASSAULT", ALERT_BANNER_ASSAULT, "wizard", colours = list("text" = HD_LAB_TEXT_COLOUR, "bar" = "#1c3a9c"), pulse = TRUE, priority = ALERT_PRIORITY_ENDLESS + 1)
	build_rows()
	INVOKE_ASYNC(src, PROC_REF(open_browser))

/datum/alert_hd_lab/Destroy()
	deltimer(sync_timer)
	clear_alert_banner("hd_lab")
	if(viewer)
		viewer.screen -= rows
		winset(viewer, HD_LAB_CONTROL, "parent=none")
	QDEL_LIST(rows)
	viewer = null
	return ..()

/// The screen_loc that puts a row's bottom left corner at the right edge of the map, its top this many game pixels
/// below the top of the map. The rows are 22 pixels tall; from_right is how far the row starts from the right edge.
/datum/alert_hd_lab/proc/row_loc(top, from_right)
	var/icon_size = world.icon_size
	var/y = icon_size - top - 22 // from the bottom of the top row of tiles
	var/y_tiles = FLOOR(y / icon_size, 1)
	var/y_pixels = y - y_tiles * icon_size
	var/x = icon_size - from_right // from the left of the rightmost column of tiles
	var/x_tiles = FLOOR(x / icon_size, 1)
	var/x_pixels = x - x_tiles * icon_size
	return "EAST[x_tiles ? "[x_tiles > 0 ? "+" : ""][x_tiles]" : ""]:[x_pixels],NORTH[y_tiles ? "[y_tiles > 0 ? "+" : ""][y_tiles]" : ""]:[y_pixels]"

/datum/alert_hd_lab/proc/build_rows()
	var/list/tops = HD_LAB_ROW_TOPS
	var/banner_from_right = 144
	var/words = html_encode(HD_LAB_WORDS)
	// 2: the HD sprite, smoothing on
	var/atom/movable/screen/alert_hd_lab/sprite = new
	sprite.screen_loc = row_loc(tops[1], banner_from_right)
	rows += sprite
	// 3: maptext drawn at 3x on the HD sprite, shrunk with it
	var/atom/movable/screen/alert_hd_lab/big_maptext = new
	big_maptext.icon_state = "sprite_bar"
	big_maptext.screen_loc = row_loc(tops[2], banner_from_right)
	big_maptext.maptext_x = 12
	big_maptext.maptext_width = 336
	big_maptext.maptext_height = 58
	big_maptext.maptext = "<span style='font-family: \"Banner Barlow Condensed\"; font-size: 39px; color: [HD_LAB_TEXT_COLOUR];'>[words]</span>"
	rows += big_maptext
	// 4: maptext at game size, over the HD sprite bar
	var/atom/movable/screen/alert_hd_lab/bar = new
	bar.icon_state = "sprite_bar"
	bar.screen_loc = row_loc(tops[3], banner_from_right)
	rows += bar
	var/atom/movable/screen/alert_hd_lab/small_maptext = new
	small_maptext.icon = null
	small_maptext.transform = null
	small_maptext.layer = 2
	small_maptext.screen_loc = row_loc(tops[3], banner_from_right)
	small_maptext.maptext_x = 4
	small_maptext.maptext_width = 112
	small_maptext.maptext_height = 19
	small_maptext.maptext = "<span style='font-family: \"Banner Barlow Condensed\"; font-size: 13px; color: [HD_LAB_TEXT_COLOUR];'>[words]</span>"
	rows += small_maptext
	// 5: the HD sprite with PIXEL_SCALE on
	var/atom/movable/screen/alert_hd_lab/pixel_scaled = new
	pixel_scaled.appearance_flags = APPEARANCE_UI
	pixel_scaled.screen_loc = row_loc(tops[4], banner_from_right)
	rows += pixel_scaled
	// labels, in game pixels to the left of each row
	var/list/labels = list("1 today", "2 HD sprite", "3 maptext 3x", "4 maptext 1x", "5 pixel scale")
	var/list/label_tops = list(20) + tops
	for(var/i in 1 to length(labels))
		var/atom/movable/screen/alert_hd_lab/label = new
		label.icon = null
		label.transform = null
		label.screen_loc = row_loc(label_tops[i], banner_from_right + 64)
		label.maptext_width = 60
		label.maptext_height = 16
		label.maptext_y = 3
		label.maptext = MAPTEXT("<span style='text-align: right;'>[labels[i]]</span>")
		rows += label
	viewer.screen += rows

/// Makes the see-through browser over the map, sends it the fonts, and starts keeping it lined up
/datum/alert_hd_lab/proc/open_browser()
	if(!viewer)
		return
	winset(viewer, HD_LAB_CONTROL, "parent=mapwindow;type=browser;pos=0,0;size=1x1;anchor1=none;anchor2=none;background-color=none;inner-background-color=transparent;auto-format=false;is-visible=false;is-disabled=[click_through ? "true" : "false"]")
	var/list/files = list(
		"Grand9K_Pixel.ttf" = 'interface/fonts/Grand9K_Pixel.ttf',
		"MaverickBannerBarlow.ttf" = 'modular_~maverick/interface/fonts/MaverickBannerBarlow.ttf',
		"MaverickBannerRoboto.ttf" = 'modular_~maverick/interface/fonts/MaverickBannerRoboto.ttf',
		"MaverickBannerOswald.ttf" = 'modular_~maverick/interface/fonts/MaverickBannerOswald.ttf',
	)
	for(var/file_name in files)
		viewer << browse(files[file_name], "file=[file_name];display=0")
	viewer.browse_queue_flush()
	if(!viewer || QDELETED(src))
		return
	var/html = file2text('modular_~maverick/html/alert_hd_lab/alert_hd_lab.html')
	html = replacetext(html, "%PULSE%", alert_banner_allows_pulse(viewer) ? "true" : "false")
	html = replacetext(html, "%SPEED%", "[HD_LAB_SPEED]")
	sync_browser()
	viewer << browse(html, "window=[HD_LAB_CONTROL]")
	winset(viewer, HD_LAB_CONTROL, "is-visible=true")
	if(viewer.byond_build < 1680)
		to_chat(viewer, span_warning("Your BYOND build is [viewer.byond_build]. The browser rows need 516.1680 or newer to be see-through."))
	sync_timer = addtimer(CALLBACK(src, PROC_REF(sync_browser)), HD_LAB_SYNC_TIME, TIMER_LOOP | TIMER_STOPPABLE)

/// Sizes and places the browser so one of its game pixels covers one of the map's, at the map's top right
/datum/alert_hd_lab/proc/sync_browser()
	if(!viewer)
		qdel(src)
		return
	var/list/tiles = getviewsize(viewer.view)
	var/list/map = params2list(winget(viewer, "mapwindow.map", "size;view-size;zoom;icon-size"))
	if(!viewer || QDELETED(src))
		return
	var/list/size = alert_hd_lab_pair(map["size"])
	if(!size)
		return
	var/list/view_size = alert_hd_lab_pair(map["view-size"])
	var/view_width
	var/view_height
	if(view_size)
		view_width = view_size[1]
		view_height = view_size[2]
	else
		// older clients: work the drawn area out from the zoom, with 0 meaning stretch to fit
		var/scale = text2num(map["icon-size"]) / world.icon_size
		if(!scale)
			scale = text2num(map["zoom"])
		if(!scale)
			scale = min(size[1] / (tiles[1] * world.icon_size), size[2] / (tiles[2] * world.icon_size))
		view_width = tiles[1] * world.icon_size * scale
		view_height = tiles[2] * world.icon_size * scale
	var/scale = view_width / (tiles[1] * world.icon_size)
	var/width = round(HD_LAB_BROWSER_WIDTH * scale)
	var/height = round(HD_LAB_BROWSER_HEIGHT * scale)
	var/x = round((size[1] - view_width) / 2 + view_width - width)
	var/y = round((size[2] - view_height) / 2 + HD_LAB_BROWSER_TOP * scale)
	var/geometry = "pos=[x],[y];size=[width]x[height]"
	if(geometry == last_geometry)
		return
	last_geometry = geometry
	winset(viewer, HD_LAB_CONTROL, geometry)

/// Turns a skin size like "640x480" into list(640, 480), or null
/proc/alert_hd_lab_pair(text)
	if(!text)
		return null
	var/list/parts = splittext(text, "x")
	if(length(parts) != 2)
		return null
	var/first = text2num(parts[1])
	var/second = text2num(parts[2])
	if(!first || !second)
		return null
	return list(first, second)

/// A lab row: the HD sprite banner, shrunk to a third without PIXEL_SCALE so the client smooths it
/atom/movable/screen/alert_hd_lab
	name = "alert banner test"
	icon = 'modular_~maverick/icons/hud/alert_hd_lab.dmi'
	icon_state = "sprite_banner"
	plane = ABOVE_HUD_PLANE
	layer = 1
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = APPEARANCE_UI & ~PIXEL_SCALE

/atom/movable/screen/alert_hd_lab/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	// A third of the size, shrunk about the icon's centre (216, 33) and moved back so it starts at its screen_loc
	transform = matrix(1/3, 0, -144, 0, 1/3, -22)

#undef HD_LAB_CONTROL
#undef HD_LAB_BROWSER_WIDTH
#undef HD_LAB_BROWSER_HEIGHT
#undef HD_LAB_ROW_TOPS
#undef HD_LAB_BROWSER_TOP
#undef HD_LAB_SYNC_TIME
#undef HD_LAB_SPEED
#undef HD_LAB_WORDS
#undef HD_LAB_TEXT_COLOUR
