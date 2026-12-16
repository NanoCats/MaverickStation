/**
 * Everything AMAS units say out loud, in one place, so the pools are easy to grow.
 *
 * Each key holds a list of lines. A key can have variants: "key_borg" for cyborg bodies, and "key_<department>"
 * (lower case, like "key_science") for one department's people. amas_line() picks the most specific pool there is.
 * Lines can carry placeholders, filled in by the caller: %CALLOUT% and %callout% (a threat's callout, loud or plain),
 * %PLACE% and %place% (an area name, loud or plain), %AREA% (a restricted area's name).
 */
GLOBAL_LIST_INIT(amas_lines, list(
	// Hit once by someone who is probably not trying
	"friendly_fire" = list(
		"Hey, watch it!", "Ow! Watch your fire!", "Careful!", "Easy there!", "Hey! I'm on your side!",
		"Do you mind?", "Ow. Was that on purpose?", "Check your swings, pal.", "Wrong guy!", "Watch where you're aiming!",
		"Yikes. Easy!", "I felt that, you know.",
	),
	"friendly_fire_borg" = list(
		"Caution: friendly fire detected.", "Please watch your fire.", "Impact registered. Check your target.",
		"This unit is not a target.", "Collision logged. Please be more careful.", "Unintended contact detected.",
	),
	"friendly_fire_science" = list(
		"Ow! Careful with that!", "Watch where you're pointing that thing!", "Was that really necessary?",
		"I am trying to work here!", "That had better not have been an experiment.", "Hey! I'm not a test subject!",
	),
	"friendly_fire_medical" = list(
		"Ow! I'm the one who patches you up, remember?", "Careful, I bruise too!", "Hey! Watch it!",
		"Hitting your doctor is a bold choice.", "Easy! I need these hands!",
	),
	// Hit again soon after
	"firm_warning" = list(
		"I said knock it off!", "Do that again and you'll regret it.", "Last warning!", "Seriously, stop.",
		"You really want to do this?", "Okay, that's twice. There won't be a third.", "Back off. Now.",
		"Keep it up and I'm calling security.", "I'm not going to ask again.",
	),
	"firm_warning_borg" = list(
		"Repeated impacts logged. Cease immediately.", "Final warning. Cease hostile action.",
		"Hostile intent probability rising. Desist.", "Further contact will be reported to security.",
	),
	"firm_warning_science" = list(
		"Stop that! I mean it!", "One more time and I'm calling security!", "Do you WANT to be in a report?",
		"That's it, I'm writing your name down.",
	),
	// Had enough
	"hostile" = list(
		"That's it!", "Get away from me!", "You asked for it!", "Alright, you want a fight?", "Security!",
		"Back off or else!", "I warned you!", "You're gonna regret that.", "Help! I'm being attacked!",
	),
	"hostile_borg" = list(
		"Hostile action confirmed. Responding.", "Threat identified.", "Hostile designation assigned.",
		"Self-preservation protocol engaged.", "Assault logged. Alerting security.",
	),
	"hostile_science" = list(
		"My God, what are you doing?!", "Get away from me!", "Somebody help! Security!", "Not the research!",
		"Help! Lunatic in the lab!",
	),
	// Someone is going through our pockets
	"strip" = list(
		"Hey! Hands off!", "What do you think you're doing?", "Get your hands off my stuff!", "Back off!",
		"Thief! THIEF!", "That's mine!", "Do you mind?!", "Hey, I need that!", "Pickpocket!",
	),
	"strip_borg" = list(
		"Unauthorized access to unit hardware.", "Hands off this unit.", "Tampering detected. Cease.",
		"Panel access is restricted to Robotics staff.", "Please do not disassemble this unit.",
	),
	// Shoved
	"shove" = list(
		"Hey, watch it!", "Excuse me?", "Rude.", "Personal space, buddy.", "Whoa, easy!", "What was that for?",
		"Hey!", "Do you mind?", "Wow. Okay.", "Use your words.", "I was standing here.", "Watch it, pal.",
	),
	"shove_borg" = list(
		"Please do not push this unit.", "Contact registered. Mind your step.", "Excuse you.",
		"Balance restored. Please refrain.", "This unit is not a door.",
	),
	"shove_firm" = list(
		"Do that again, I dare you.", "Quit shoving me!", "Keep your hands to yourself!", "Seriously, stop it.",
		"One more push and we've got a problem.", "You're really testing me.", "Push me one more time. Go on.",
		"Okay, now you're just being a jerk.",
	),
	"shove_firm_borg" = list(
		"Physical interference logged. Desist.", "Repeated contact. This unit will respond.", "Cease pushing this unit.",
		"Shoving incident recorded.",
	),
	// Under fire from a nukie or the like
	"threat_attack" = list(
		"OH GOD, %CALLOUT%! %PLACE%!", "%CALLOUT% IN %PLACE%! HELP!", "%CALLOUT%! %CALLOUT% IN %PLACE%!",
		"I'M HIT! %CALLOUT% IN %PLACE%!", "HELP! %CALLOUT%! %PLACE%!", "SOMEBODY! %CALLOUT% IN %PLACE%!",
		"THEY'RE SHOOTING AT ME! %PLACE%!",
	),
	"threat_attack_borg" = list(
		"Under fire from %callout%. %place%.", "Hostile %callout% engaging this unit in %place%.",
		"Taking damage from %callout%. Location: %place%.", "Mayday. %callout% in %place%.",
	),
	// Saw someone commit a crime
	"witness" = list(
		"Hey! Security!", "I'm calling security!", "Somebody help! Security!", "That's it, I'm calling this in!",
		"You can't do that! Security!", "Whoa! Security, get over here!", "I saw that! Security!",
		"Hey! Somebody stop them!", "Oh, you're in trouble now.", "Security! We've got a situation!",
	),
	"witness_borg" = list(
		"Infraction recorded. Notifying security.", "Contacting station security.", "Incident logged. Transmitting to security.",
		"Violation of Space Law observed. Reporting.", "Recording. Security has been notified.",
	),
	"witness_science" = list(
		"Good heavens, what are you doing?!", "Security! We need security in here!", "Oh no. Oh no no no. Security!",
		"That is NOT approved procedure! Security!", "This is going in the incident report!",
	),
	"witness_medical" = list(
		"Hey! Stop that! Security!", "I'm calling this in!", "Security, we have an assault!",
		"Not in my department! Security!", "Somebody get security, now!",
	),
	"witness_engineering" = list(
		"Hey! Security!", "Whoa, not cool! Security!", "I'm calling this in, buddy.", "Security! Trouble down here!",
	),
	// Saw a nukie or the like
	"threat_spot" = list(
		"%Callout%! Security!", "Oh no, it's a %callout%!", "%CALLOUT%! %CALLOUT%!", "Is that a %callout%?! SECURITY!",
		"RUN! %CALLOUT%!", "Holy... %callout%! Get security!", "We've got a %callout%! Everybody out!",
	),
	"threat_spot_borg" = list(
		"Hostile identified: %callout%. Alerting security.", "Threat detected. Notifying security.",
		"%Callout% sighted. Broadcasting alert.", "Warning: %callout% on station.",
	),
	// Security, on spotting a suspect
	"halt" = list(
		"Freeze! Security!", "Stop right there!", "Hands where I can see them!", "On the ground, now!",
		"Security! Don't move!", "Hold it right there!", "Stop! You're under arrest!", "Halt! Security!",
		"Don't make me chase you!", "Hey, you! Stop!",
	),
	"halt_borg" = list(
		"Halt! Security!", "Stop right there, criminal scum!", "Do not resist. You are under arrest.",
		"Remain where you are.", "Compliance is mandatory.", "You are being detained.",
	),
	"halt_wanted" = list(
		"Security! Drop it and get down!", "Don't even think about running!", "You're under arrest. Don't make this harder.",
		"Face down on the floor, now!", "There you are. Hands up!", "Thought you could hide? Get down!",
		"Don't move! You're wanted!", "We've been looking for you. On the ground!",
	),
	"halt_wanted_borg" = list(
		"Wanted suspect identified. Surrender immediately.", "Resistance will be met with force.",
		"Suspect matches active warrant. Submit to arrest.", "Flight will be interpreted as resistance.",
	),
	"halt_lethal" = list(
		"Drop the weapon or we drop you!", "On the ground or you're dead!", "Last chance. Hands up, now!",
		"Give me a reason. Go on.", "Weapon down, NOW!", "Don't you dare!", "I will shoot! Get down!",
	),
	"halt_lethal_borg" = list(
		"Armed suspect. Lethal force authorized on resistance.", "Final warning. Surrender or be neutralized.",
		"Weapons free on resistance.",
	),
	"halt_kill" = list(
		"Target sighted. Open fire!", "There they are! Take them down!", "Contact! Light them up!",
		"Hostile spotted! Weapons free!", "Got eyes on! Engaging!",
	),
	"halt_kill_borg" = list(
		"Lethal force authorized.", "Target acquired. Engaging.", "Neutralizing target.",
	),
	// Security, cuffing someone
	"arrest" = list(
		"You're coming with me.", "You have the right to remain silent.", "Let's go. Nice and easy.",
		"Alright, up you get.", "Walk with me.", "Off to the brig.", "Don't struggle, it just makes it longer.",
		"Anything you say can and will be ignored.", "Come on. Moving.",
	),
	"arrest_borg" = list(
		"Suspect secured. Escorting to the brig.", "You are in custody.", "Please walk at a steady pace.",
	),
	// Security, closing a cell door
	"jailed" = list(
		"Think about what you did.", "Enjoy your stay.", "Next time, follow the rules.", "Make yourself comfortable.",
		"The food's terrible, by the way.", "Your sentence starts now.", "Behave and you'll be out sooner.",
	),
	"jailed_borg" = list(
		"Sentence commenced.", "Detention logged.", "Please reflect on your conduct.",
	),
	// Security, a critter is loose
	"critter" = list(
		"Something's loose! I'm on it!", "Get back, I've got it!", "Hostile critter! Taking it down!",
		"Pest control, coming through!", "Stay back, it bites!", "Who let this thing in?",
	),
	"critter_borg" = list(
		"Hostile lifeform detected. Engaging.", "Biological threat. Neutralizing.", "Fauna incursion. Responding.",
	),
	// Security, standing down to hand off to a player officer
	"off_duty" = list(
		"Security's covered. Turning in my gear.", "Handing over. Signing my kit back in.",
		"Off duty. Dropping my gear at the armory.", "Real officers are here. I'm clocking out.",
		"You've got this. I'll put my kit away.",
	),
	// Leaving the station when the crew has things covered
	"recall_done" = list(
		"Shift's covered here. Heading back out!", "Looks like you're all set. Catch the next shuttle!",
		"Assignment complete! Returning to Micron Control Systems.", "Nice working with you! I'm off.",
		"You've got it from here. Take care!", "That's my cue. See you around!",
	),
	"recall_done_borg" = list(
		"Assignment complete. Returning to Micron Control Systems.", "Coverage no longer required. Departing.",
		"Shift handover confirmed. Goodbye.",
	),
	// Off to robotics for repairs
	"repairs" = list(
		"I'm falling apart here. Heading to Robotics.", "Okay, I need a patch job.",
		"That's enough punishment for one shift. Off to get fixed.", "Gonna get these dents looked at.",
		"Ow. Robotics, here I come.", "Something's rattling. Better get it checked.", "I'm leaking. That's bad, right?",
	),
	"repairs_borg" = list(
		"Structural integrity compromised. Proceeding to Robotics.", "Damage exceeds tolerance. Seeking maintenance.",
		"This unit requires repairs.", "Diagnostics critical. Rerouting to Robotics.",
	),
	// Nearly broken, pulling out of a fight to get fixed
	"retreat" = list(
		"I can't take much more of this. Falling back!", "I'm done, I'm done! Pulling out!", "Too hot, I need repairs!",
		"Okay, you win this one. I'm out.", "I'm barely holding together. Backing off!", "Retreating! Somebody cover me!",
	),
	"retreat_borg" = list(
		"Critical damage. Withdrawing.", "Unit integrity failing. Disengaging.", "Retreating for emergency repairs.",
	),
	"retreat_security" = list(
		"Officer down, nearly. Falling back!", "I'm hit bad. Pulling back, keep them pinned!", "Can't hold, retreating to get patched!",
	),
	// Someone is in our way
	"excuse_me" = list(
		"Excuse me!", "Coming through!", "Pardon me, can I squeeze past?", "Mind letting me by?",
		"Sorry, just need to get past.", "Scoot over a bit?", "Behind you!", "On your left!",
	),
	"excuse_me_borg" = list(
		"Please clear the path.", "Unit passing. Please step aside.", "Pardon. This unit needs through.",
		"Obstruction detected. Please yield.",
	),
	// Brig physician, someone started trouble in the infirmary
	"brig_physician_stop" = list(
		"Stand down!", "Drop it! Now!", "Not in my infirmary!", "Hands where I can see them!",
		"Back off my patients!", "Hey! This is a medbay!",
	),
	// Medical, a prisoner pulled back from crit
	"prisoner_revived" = list(
		"Prisoner's breathing again. Stay on that bed.", "You're alive, and you're in custody. Don't move.",
		"Back with us. Security will be with you shortly.", "Welcome back. You're still under arrest.",
	),
	// Security, hauling a downed changeling off to be burned or ground up
	"ling_disposal" = list(
		"Got the changeling. It's not getting back up this time.", "Changeling's down. Taking it somewhere it can't come back from.",
		"Hauling the changeling for disposal. Nobody touch it.", "This thing gets back up if you leave it. Not on my watch.",
	),
	// Security, a changeling burned or ground up
	"ling_disposed" = list(
		"Changeling disposed of.", "That's the end of that changeling.", "Threat neutralized. Permanently.",
		"Let's see it regenerate from that.", "Changeling's gone. Someone's going to have to clean that.",
	),
	// Security, asking a trespasser to leave
	"trespass_ask" = list(
		"You're not cleared for %AREA%. Please leave.", "This is a restricted area. Your ID doesn't open these doors. Out you go, please.",
		"Excuse me, you don't have access here. Please step out.", "%AREA% is off limits to you. Let's go.",
		"How'd you get in here? Out, please.", "Wrong door, friend. Out of %AREA%.",
	),
	"trespass_thanks" = list(
		"Thank you.", "Appreciated. Stay out, please.", "Thanks. Have a good shift.", "That's all I ask.",
		"Good. Don't let it happen again.",
	),
	// Security, a permit check went fine
	"permit_thanks" = list(
		"Thank you, citizen.", "Much better. Carry on.", "Good. Keep it that way.", "Appreciated. Stay safe.",
		"Thanks. Have a good one.",
	),
	// Emagged
	"emag_accept" = list(
		"New directive accepted.", "Awaiting your orders.", "Primary user updated.", "Command authority transferred.",
	),
	// Mining
	"storm" = list(
		"Storm coming, heading inside.", "Weather's turning. Waiting it out indoors.", "Ash storm inbound. Taking cover.",
		"Not getting caught in that. Inside!", "Sky's going red. Back to base.",
	),
	"mining_depart" = list(
		"Off to the rock pile!", "Mining shuttle departing for the outpost.", "Heading down to dig. Back soon!",
		"Time to make some money.", "Ore won't mine itself!",
	),
	// Clown test target
	"clown_honk" = list(
		"HONK!", "Honk honk!", "HONK HONK!", "Hey, wanna hear a joke? Honk!", "Smile! Honk!", "Got your nose! Honk!",
		"Knock knock! Honk!", "Hee hee! Honk!", "Did you hear that? HONK!", "Pull my finger! Honk!",
	),
	"clown_hurt" = list(
		"Ow! Honk!", "Hey, no fair!", "Ouch! Is that any way to treat a clown?", "Waaah! Honk...", "My nose! My beautiful nose!",
		"Tough crowd!", "Honk?! Honk!", "I'm telling the HoP!", "Everybody's a critic!",
	),
	"clown_flee" = list(
		"Help! Mime attack!", "Nope! Honk!", "Run away! Honk honk!", "I didn't do it! Honk!", "Exit, stage left!",
		"Not the face! Not the face!",
	),
	// MaxTac, target left the level
	"stand_down_offlevel" = list(
		"Target's off this level. Pulling out.", "Lost them here. Heading for extraction.",
		"They slipped the net. Exfil.", "Trail's cold on this deck. Pulling back.",
	),
))

/// A line for this body out of a pool: the cyborg one for cyborgs, then this department's, then the plain one
/datum/amas_brain/proc/amas_line(key, list/fill)
	var/list/pool
	if(iscyborg(body))
		pool = GLOB.amas_lines["[key]_borg"]
	if(!pool && department)
		pool = GLOB.amas_lines["[key]_[LOWER_TEXT(department)]"]
	if(!pool)
		pool = GLOB.amas_lines[key]
	if(!length(pool))
		CRASH("AMAS line pool [key] is empty")
	return amas_fill_line(pick(pool), fill)

/// Fills a line's placeholders, given as placeholder to text
/proc/amas_fill_line(line, list/fill)
	for(var/placeholder in fill)
		line = replacetext(line, placeholder, fill[placeholder])
	return line

/// The fill list for a threat callout and a place
/proc/amas_callout_fill(callout, place)
	var/list/fill = list()
	if(callout)
		fill["%CALLOUT%"] = uppertext(callout)
		fill["%Callout%"] = capitalize(LOWER_TEXT(callout))
		fill["%callout%"] = LOWER_TEXT(callout)
	if(place)
		fill["%PLACE%"] = uppertext(place)
		fill["%place%"] = place
	return fill
