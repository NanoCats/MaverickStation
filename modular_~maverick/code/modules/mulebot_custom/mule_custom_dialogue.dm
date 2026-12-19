/**
 * What the custom MULEbot says. Each category is a list of lines, one picked at random.
 * {dest} is where it's headed, {reason} why it stopped, {cargo} what it carries, {area} where it is.
 */
GLOBAL_LIST_INIT(mule_custom_lines, list(
	MULE_LINE_DISPATCH = list(
		"Delivery accepted. Heading to {dest}.",
		"On my way to {dest}.",
		"Route locked in. {dest}, here I come.",
	),
	MULE_LINE_AUTO_DELIVER = list(
		"Taking {cargo} to {dest}.",
		"{cargo} belongs in {dest}. Delivering.",
		"Manifest read. Off to {dest} with {cargo}.",
	),
	MULE_LINE_ARRIVED = list(
		"Delivered {cargo} to {dest}.",
		"Drop off complete at {dest}.",
		"{cargo} is waiting for you at {dest}.",
	),
	MULE_LINE_ROOM_DROP = list(
		"Couldn't reach the drop beacon. Left {cargo} inside {dest} instead.",
		"Beacon was blocked, so {cargo} is somewhere inside {dest}.",
	),
	MULE_LINE_DOOR_DROP = list(
		"Couldn't get inside {dest}. {cargo} is waiting outside the door.",
		"Left {cargo} in the hallway by {dest}. Someone please bring it in.",
	),
	MULE_LINE_STUCK = list(
		"Stuck near {area} on the way to {dest}: {reason}. Requesting assistance.",
		"Need a hand near {area}. Can't get to {dest} ({reason}).",
		"MULE unit stalled near {area}, {reason}. Help appreciated.",
	),
	MULE_LINE_STILL_STUCK = list(
		"Still stuck near {area}.",
		"Reminder: still waiting for help near {area}.",
		"Hello? Still stuck near {area}.",
	),
	MULE_LINE_GIVE_UP = list(
		"Giving up on {dest}: {reason}. Heading home.",
		"Couldn't deliver to {dest} ({reason}). Returning.",
	),
	MULE_LINE_HOME = list(
		"Back at home base.",
		"Home. Ready for the next job.",
		"Parked and ready.",
	),
	MULE_LINE_BUMP = list(
		"Excuse me.",
		"Pardon me.",
		"Coming through.",
		"Beep beep.",
		"Mind the cargo.",
	),
	MULE_LINE_BUMP_RARE = list(
		"Do you mind? I'm working here.",
		"I have places to be.",
		"Some of us have deliveries to make.",
	),
	MULE_LINE_FREED = list(
		"Moving again. Thanks!",
		"I'm free! Resuming delivery.",
	),
	MULE_LINE_SENT_HOME = list(
		"Understood. Returning home.",
		"Recalled. Heading back.",
	),
	MULE_LINE_LOW_POWER = list(
		"Battery getting low.",
		"Power is running low. Someone may want to check my cell.",
	),
	MULE_LINE_LOW_POWER_HOME = list(
		"Battery critical. Abandoning delivery and heading home.",
	),
	MULE_LINE_HACKED = list(
		"SAFETY PROTOCOLS: OPTIONAL.",
		"Everything is a speed bump.",
		"GET OUT OF MY LANE.",
		"I AM THE ROAD NOW.",
	),
))

/// Lines that go out over the supply channel. Everything else is said out loud only.
GLOBAL_LIST_INIT(mule_custom_radio_lines, list(
	MULE_LINE_DISPATCH,
	MULE_LINE_AUTO_DELIVER,
	MULE_LINE_ARRIVED,
	MULE_LINE_ROOM_DROP,
	MULE_LINE_DOOR_DROP,
	MULE_LINE_STUCK,
	MULE_LINE_STILL_STUCK,
	MULE_LINE_GIVE_UP,
	MULE_LINE_LOW_POWER_HOME,
))

/// Says a random line from a category. Radio lines only go out if delivery reports are on.
/mob/living/basic/bot/mulebot/custom/proc/mule_say(category, dest, reason)
	var/list/options = GLOB.mule_custom_lines[category]
	if(!length(options))
		return
	var/line = pick(options)
	line = replacetext(line, "{dest}", dest || get_destination_name() || "destination")
	line = replacetext(line, "{reason}", reason || "unknown")
	line = replacetext(line, "{cargo}", load ? "[load]" : "the cargo")
	line = replacetext(line, "{area}", get_area_name(src) || "somewhere")
	var/channel = null
	if((category in GLOB.mule_custom_radio_lines) && (mulebot_delivery_flags & MULEBOT_REPORT_DELIVERY_MODE))
		channel = RADIO_CHANNEL_SUPPLY
	speak(line, channel)
