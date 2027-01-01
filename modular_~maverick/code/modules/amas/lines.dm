/**
 * Everything AMAS units say out loud, in one place, so the pools are easy to grow.
 *
 * Each key holds a list of lines. A key can have variants: "key_borg" for cyborg bodies, and "key_<department>"
 * (lower case, like "key_science") for one department's people. amas_line() picks the most specific pool there is.
 * Lines can carry placeholders, filled in by the caller: %CALLOUT% and %callout% (a threat's callout, loud or plain),
 * %a_callout% and %A_callout% (the callout with "a" or "an" in front), %PLACE% and %place% (an area name, loud or plain),
 * %AREA% (a restricted area's name).
 */
/datum/amas_globals/var/list/lines = list(
	// The AMAS core on the engineering channel after a blast. %place% is where it hit.
	"core_grey_tide_fixed" = list(
		"Grey tide cleared. %count% doors shut and unbolted.",
		"Door locks are back under control. %count% doors closed.",
	),
	"core_blast_report" = list(
		"Explosion in %place%. Engineering, repairs needed. Atmospherics, check the air there.",
		"Blast detected in %place%. Atmos, check it out. Engineers, structure first.",
	),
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
	"shove_authority" = list(
		"Oh, sorry, was I in your way?", "My bad.", "Sorry, moving.", "Right, out of your way.", "Didn't see you there.",
	),
	"shove_authority_borg" = list(
		"Apologies. Clearing the way.", "Moving aside.",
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
		"Help! %Callout% in %place%!", "I'm hit! %Callout%, %place%!", "They're shooting at me! %place%!",
		"Get it off me! %Callout%! %place%!", "Somebody help! %A_callout%'s on me in %place%!",
		"%Callout%! %place%! I need help!", "Oh god, %a_callout%! %place%!", "I'm getting killed here! %place%!",
		"HELP! %place%!",
	),
	"threat_attack_borg" = list(
		"Under fire from %a_callout%. %place%.", "Hostile %callout% engaging this unit in %place%.",
		"Taking damage from %a_callout%. Location: %place%.", "Mayday. %Callout% in %place%.",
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
		"%Callout%! Security!", "Oh no. That's %a_callout%!", "We've got hostiles!", "Run! %Callout%!",
		"Hostile! Hostile!", "Get security, it's %a_callout%!", "Everybody out, there's %a_callout%!",
		"Is that %a_callout%? Security!", "Bad guy! Bad guy!", "Uh. Security? SECURITY!", "Oh, that's not good.",
		"Heads up, %a_callout%!",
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
	// The captain automaton handing over to a real captain
	"captain_handover" = list(
		"The captain's here! Your things will be on the table in your quarters, Captain.",
		"Welcome aboard, Captain. I'll leave everything in your quarters and get out of your way.",
		"Captain on deck! Handing over. The disk will be on your table.",
	),
	"recall_done_borg" = list(
		"Assignment complete. Returning to Micron Control Systems.", "Coverage no longer required. Departing.",
		"Shift handover confirmed. Goodbye.",
	),
	// Bridge requests for help (aid_requests.dm). CentCom and TerraGov answers go out as announcements or on the console.
	// %name% is the suspect, %count% a number, %time% a wait, %team% the team's name.
	"aid_send_swat" = list("Request granted. Two officers in SWAT gear are inbound for %name%."),
	"aid_send_ert" = list("Request granted. An Emergency Response Team is inbound for %name%."),
	"aid_send_downgrade" = list("An Emergency Response Team is not warranted. Two officers in SWAT gear are inbound for %name% instead."),
	"aid_send_paramedics" = list("Request granted. A paramedic squad is inbound to help with %count% casualties."),
	"aid_send_paramedics_blob" = list("Request granted. A paramedic squad is inbound to help with the outbreak."),
	"aid_send_engineers" = list("Request granted. An engineering team is inbound for the damage aboard."),
	"aid_send_marshals" = list("This is the Terran Government. Marshals and a SWAT team are en route for %name%."),
	"aid_send_emts" = list("This is the Terran Government. EMTs are en route to help with your casualties."),
	"aid_send_atmos" = list("This is the Terran Government. Advanced Atmospherics is en route. The station is billed %count% credits."),
	"aid_deny_no_threat" = list("Request denied. We have no hostile on record aboard."),
	"aid_deny_handled" = list("Request denied. Station security has %name% in hand."),
	"aid_deny_already" = list("Request denied. A team is already assigned."),
	"aid_deny_manhunt" = list("Request denied. We will not send medics into an active manhunt."),
	"aid_deny_no_casualties" = list("Request denied. Suit sensors show no casualties."),
	"aid_deny_one_casualty" = list("Request denied. One casualty is a job for your own medbay."),
	"aid_deny_no_damage" = list("Request denied. We see no breaches or damage alarms."),
	"aid_deny_small_damage" = list("Request denied. That damage is a job for your own engineers."),
	"aid_deny_cooldown" = list("Request denied. No %team% is free. Try again in %time%."),
	"aid_deny_terragov" = list("This is the Terran Government. Your station can handle this one."),
	"aid_false_call" = list("This is the Terran Government. We found no emergency. The station has been fined %count% credits for a false call."),
	// A requested team going home, said out loud by its members
	"aid_leave_solved" = list("Job's done. We're heading out.", "Looks handled. Pulling out.", "That's sorted. We're leaving."),
	"aid_leave_solved_medical" = list("Patients are stable. We're heading out.", "Nobody left to treat. Pulling out."),
	"aid_leave_solved_engineering" = list("Repairs are done. Heading home.", "Hull's holding. We're pulling out."),
	"aid_leave_timeout" = list("That's our time. We're heading out.", "We've been here long enough. Pulling out.", "Sorry, we've got to go."),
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
	// A tactical team blowing a door it is shut in behind
	"breach" = list(
		"Breaching!", "Fire in the hole!", "Charge set, stand back!", "Blowing the door!", "Door's stuck. Making a new one.",
	),
	"emag_accept" = list(
		"New directive accepted.", "Awaiting your orders.", "Primary user updated.", "Command authority transferred.",
	),
	// Service
	"serve_drink" = list(
		"One %DRINK% for you, %NAME%.", "Here you go, %NAME%. One %DRINK%, on the house.", "%DRINK% for the customer. Enjoy.",
		"Order up: one %DRINK%.", "Looked like you could use a %DRINK%, %NAME%.",
	),
	// Atmospherics
	"fire_shout" = list(
		"Stand back, civilian! Severe fire hazard!", "Fire alert! Clear the area!", "Everybody back, I've got this fire!",
		"Get clear! Fire suppression in progress!", "Out of the way, this room's burning!",
	),
	"fire_shout_borg" = list(
		"WARNING: FIRE HAZARD. CLEAR THE AREA.", "Fire suppression in progress. Stand back.", "Severe fire hazard. Civilians, evacuate this room.",
	),
	"fire_out" = list(
		"Fire's out.", "That's out. Room's safe.", "Fire's down. Nobody panic.", "All clear, fire's out.",
	),
	"fire_out_borg" = list(
		"Fire suppressed.", "Fire extinguished. Area secure.",
	),
	"fire_alarm_reset" = list(
		"Resetting the fire alarm. Firelocks coming up.", "Room's safe. Opening the firelocks.", "All clear in here, resetting the panel.",
	),
	"fire_alarm_reset_borg" = list(
		"Area safe. Resetting fire alarm.", "Fire alarm reset. Firelocks opening.",
	),
	"heat_pump_up" = list(
		"Heat pump's up. This room will be back to normal soon.", "That should sort the temperature out.", "Pump's on. Give it a few minutes.",
	),
	"heat_pump_up_borg" = list(
		"Heat pump installed. Restoring room temperature.",
	),
	"air_fixed" = list(
		"Air's back to normal in here.", "Air's good. Putting the alarm back.", "Atmosphere's stable again.",
	),
	"air_fixed_borg" = list(
		"Atmosphere nominal. Alarm restored.",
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
	// Rough talkers: some bodies swear when it gets hairy, and these mix in with their usual lines (Aeri)
	"friendly_fire_rough" = list(
		"Ow, what the hell?!", "Watch it, dumbass!", "Son of a... that hurt!", "Hey! Eyes up, idiot!", "Christ, watch your swing!",
	),
	"firm_warning_rough" = list(
		"Knock it the hell off!", "Do that again. I fucking dare you.", "You're pissing me off, pal.",
		"Touch me again and you're eating the floor.", "Okay, now I'm mad.",
	),
	"hostile_rough" = list(
		"Alright, you asked for it, asshole!", "That's fucking it!", "You picked the wrong guy!", "Oh, you're DEAD!",
		"Come on then!", "Somebody get this psycho off me!",
	),
	"strip_rough" = list(
		"Get your goddamn hands off me!", "Hey! Hands off, creep!", "Are you fucking serious?!", "Thief! Somebody grab this jackass!",
	),
	"witness_rough" = list(
		"Holy shit! Security!", "Oh, what the fuck?! SECURITY!", "Jesus Christ! Somebody call security!",
		"Are you insane?! Security!", "Oh hell no. Security!", "Yeah, I'm calling that in, asshole.",
	),
	"threat_spot_rough" = list(
		"OH SHIT, %CALLOUT%!", "Fuck! %Callout%!", "Oh hell no. %Callout%!", "Holy shit, that's %a_callout%!",
		"Are you fucking kidding me? %Callout%!", "Shit shit shit, hostiles!", "Oh, we're fucked.",
		"Goddamn it, %a_callout%!", "Nope. Nope nope nope. %Callout%!",
	),
	"threat_attack_rough" = list(
		"FUCK! %Callout% in %place%!", "Shit, I'm hit! %Callout%, %place%!",
		"Get this fucking %callout% off me! %place%!", "God damn it! %Callout% in %place%!",
		"I'm getting fucked up here! %place%!",
	),
	"halt_rough" = list(
		"Freeze, asshole!", "Don't you fucking move!", "On the ground, now, dirtbag!", "Stop running, damn it!",
	),
	// Threat sightings in plain words: these mix in with the general threat lines
	"threat_spot_nukie" = list(
		"OH SHIT, NUKIE!", "It's the motherfucking Syndicate!", "We've got hostiles!", "Red suits! Red suits!",
		"Nukies! Get to cover!", "Somebody grab the disk!", "Syndicate boarders!", "Ops! We've got ops!",
		"That's a nuke op. Run!",
	),
	"threat_attack_nukie" = list(
		"The Syndicate's shooting at me! %place%!", "Nukies in %place%! They're killing us!",
		"Red suits in %place%! I'm hit!", "Nuke ops! %place%! Help!", "OH SHIT, NUKIES! %place%!",
	),
	"threat_spot_syndie" = list(
		"Is that a Syndicate agent?", "That's Syndicate gear! Security!", "Oh hell, that's a traitor! Security!",
		"Syndie! Syndie! Security!", "Traitor! Somebody stop them!",
	),
	"threat_attack_syndie" = list(
		"Syndicate agent in %place%! They're attacking!", "Traitor in %place%! I'm hit!",
		"Syndie! %place%! Help me!",
	),
	"threat_spot_wizard" = list(
		"Is that a wizard?", "Oh no, a space wizard! Run!", "Wizard! Duck the fireballs!",
		"Robes and a beard. WIZARD!", "Magic guy! There's a magic guy!",
	),
	"threat_attack_wizard" = list(
		"The wizard's casting at me! %place%!", "Wizard in %place%! Help!", "I'm on fire! Wizard! %place%!",
	),
	"threat_spot_ninja" = list(
		"Ninja! There's a ninja!", "Was that a ninja?", "Space ninja! Watch the shadows!",
		"Oh hell, a ninja! Security!",
	),
	"threat_attack_ninja" = list(
		"Ninja in %place%! It's cutting me up!", "I can't see it! Ninja! %place%!", "Sword! Ninja! %place%! Help!",
	),
	"threat_spot_changeling" = list(
		"What the hell is that arm? CHANGELING!", "That's not human! Changeling!",
		"Oh god, it's a changeling! Security!", "Its arm turned into a blade!",
	),
	"threat_attack_changeling" = list(
		"Changeling in %place%! It's got a blade!", "It's not human! %place%! Help!",
		"The changeling's on me! %place%!",
	),
	"threat_spot_nightmare" = list(
		"Something's eating the lights!", "Its arm is made of shadow!", "Lights just went out. Something's there!",
		"Nightmare! Get the lights back on!",
	),
	"threat_attack_nightmare" = list(
		"Nightmare in %place%! I can't see it!", "It came out of the dark! %place%! Help!",
		"The shadow thing's on me! %place%!",
	),
	"threat_spot_cultist" = list(
		"Cultist! Red robes, glowing sword!", "Blood cult! Somebody get the chaplain!",
		"Cultist! Security! Chaplain!", "Oh no, the blood cult's here!",
	),
	"threat_attack_cultist" = list(
		"Cultist in %place%! Get the chaplain!", "Blood cult! %place%! They're attacking!",
	),
	"threat_spot_voidwalker" = list(
		"Something's in the windows! Voidwalker!", "Voidwalker! Stay away from the glass!",
		"Something's out in space. Voidwalker!",
	),
	"threat_attack_voidwalker" = list(
		"Voidwalker in %place%! It came through the glass!", "It's dragging me! Voidwalker! %place%!",
	),
	"threat_spot_heretic" = list(
		"Heretic! Watch the weird runes!", "Is that guy reading a living book? Heretic!",
		"Heretic! Don't let them touch you!",
	),
	"threat_attack_heretic" = list(
		"Heretic in %place%! I'm hit!", "The heretic's on me! %place%!",
	),
	"threat_spot_abductor" = list(
		"Aliens! Actual aliens!", "Grey guys! Abductors!", "Abductor! Don't let them take you!",
	),
	"threat_attack_abductor" = list(
		"Abductors in %place%! They're grabbing people!", "Alien's got me! %place%!",
	),
	// Calling a threat in on the radio. Officers use the security pool, everyone else this one.
	"threat_radio" = list(
		"%Callout% in %place%!", "%A_callout% in %place%! Security!", "Security, %a_callout% in %place%!",
		"Hostiles in %place%!", "We've got %a_callout% in %place%, send help!",
		"Security to %place%, there's %a_callout%!", "Help! %Callout% in %place%!",
		"Anyone near %place%? %Callout%!", "Heads up, %a_callout% in %place%!",
	),
	"threat_radio_security" = list(
		"Contact, %callout%, %place%.", "Confirmed contact. %Callout% in %place%.", "Eyes on %a_callout%, %place%.",
		"Hostile in %place%. %Callout%.", "%Callout% spotted in %place%, moving in.",
		"Positive contact, %place%. %Callout%.", "Tango in %place%. %Callout%.",
		"Got %a_callout% in %place%. Need backup.",
	),
	"threat_radio_borg" = list(
		"Alert: %callout% detected in %place%.", "Hostile %callout% sighted in %place%.",
		"Security alert. %Callout% in %place%.",
	),
	"threat_radio_rough" = list(
		"%Callout% in fucking %place%!", "Shit, %a_callout% in %place%! Get down here!",
		"Security, get your asses to %place%! %Callout%!", "Holy shit, %a_callout% in %place%!",
	),
	"threat_radio_nukie" = list(
		"There's a dude in a bloodred at %place%!", "Nukies in %place%!", "Red suits in %place%!",
		"It's the Syndicate! They're in %place%!", "Nuke ops in %place%! Guard the disk!",
	),
	"threat_radio_syndie" = list(
		"Traitor in %place%!", "Syndie in %place%! Security!", "Someone in Syndicate gear in %place%!",
	),
	"threat_radio_wizard" = list(
		"Wizard in %place%!", "There's a guy in a dress throwing fireballs in %place%!",
	),
	"threat_radio_ninja" = list(
		"Ninja in %place%! Watch the shadows!", "Something with a sword in %place%! Ninja!",
	),
	"threat_radio_changeling" = list(
		"Changeling in %place%! It's got a blade arm!", "Something not human in %place%!",
	),
	"threat_radio_nightmare" = list(
		"Something's eating the lights in %place%!", "Nightmare in %place%! Bring a flashlight!",
	),
	"threat_radio_cultist" = list(
		"Blood cult in %place%! Get the chaplain!", "Cultists in %place%!",
	),
	"threat_radio_voidwalker" = list(
		"Voidwalker at the windows in %place%!", "Something in the glass at %place%!",
	),
	"threat_radio_heretic" = list(
		"Heretic in %place%!", "Weird runes and a creepy guy in %place%! Heretic!",
	),
	"threat_radio_abductor" = list(
		"Aliens in %place%!", "Abductors in %place%! They're taking people!",
	),
	// The warden, catching a threat on the cameras
	"threat_camera" = list(
		"%Callout% on camera in %place%!", "Cameras have %a_callout% in %place%.",
		"Eyes on %a_callout% in %place%, on camera.", "I've got %a_callout% on the cameras, %place%.",
		"%Callout% on camera. %place%. Move in.",
	),
	// MaxTac, target left the level
	"stand_down_offlevel" = list(
		"Target's off this level. Pulling out.", "Lost them here. Heading for extraction.",
		"They slipped the net. Exfil.", "Trail's cold on this deck. Pulling back.",
	),
	// Leaving work because a creature is too close to it. %what% is the creature, %place% the room.
	"unsafe_creature" = list(
		"Too dangerous to work here. Standing by.", "Not with %what% around. I'll come back later.",
		"Nope. Not working next to %what%.", "%What% is too close to the job. Backing off.",
		"I'm leaving this one until someone deals with %what%.", "Somebody want to handle %what%? I'll wait.",
	),
	"unsafe_creature_borg" = list(
		"Hazard near work site: %what%. Task deferred.", "Workplace unsafe. Standing by.",
		"Hostile fauna in work area. Withdrawing.", "Task suspended pending removal of %what%.",
	),
	"unsafe_creature_medical" = list(
		"I can't help anyone if %what% gets me too. Backing off.", "Not with %what% there. Someone clear it and I'll go back in.",
		"Too dangerous to treat anyone here right now.",
	),
	// Leaving work because of fire at it
	"unsafe_fire" = list(
		"Fire at the work site. Backing off.", "Not going near that fire. I'll come back when it's out.",
		"It's on fire over there. Leaving it for now.", "Fire! Pulling back from this job.",
		"I'll come back once someone puts that out.",
	),
	"unsafe_fire_borg" = list(
		"Fire detected at work site. Withdrawing.", "Combustion in work area. Task deferred.",
		"Work site on fire. Standing by.",
	),
	// Leaving work because the air is too hot to stand in
	"unsafe_heat" = list(
		"It's way too hot in here to work.", "Too hot to work here. Backing off.",
		"This air is cooking me. Leaving the job for now.", "I'm not working in this heat. I'll be back.",
	),
	"unsafe_heat_borg" = list(
		"Ambient temperature exceeds safe limits. Task deferred.", "Thermal hazard. Withdrawing from work site.",
	),
	// Telling security about a creature at work, on the radio
	"hazard_report" = list(
		"Security, there's %what% in %place%. I've stepped away from my work there.",
		"Security, %what% loose in %place%. Can someone deal with it?",
		"%What% in %place%. I'm keeping clear until security sorts it out.",
	),
	"hazard_report_borg" = list(
		"Security: hostile fauna, %what%, in %place%. Work suspended pending removal.",
		"Requesting security: %what% in %place%. This unit has withdrawn.",
	),
	// A worker who found a creature nest by its work, and the officer who cleared one
	"nest_report" = list(
		"Security, there's a nest in %place%. Things keep crawling out of it.", "Nest in %place%. Can someone clear it?",
	),
	"nest_report_borg" = list(
		"Security: creature nest in %place%. Work suspended pending removal.",
	),
	// A worker who found a rat nest, telling the janitors
	"hack_alert" = list(
		"Network alert in %place%. Going to look.", "Someone's hacking in %place%. On my way.",
	),
	"hack_alert_rough" = list(
		"Some asshole's hacking shit in %place%. Moving.",
	),
	"rat_nest_report" = list(
		"Janitor, there's a rat nest in %place%.", "Got rats nesting in %place%. Can someone deal with it?",
	),
	"rat_nest_report_borg" = list(
		"Janitorial: rat nest in %place%.",
	),
	"nest_cleared" = list(
		"Nest in %place% is gone.", "Cleared the nest in %place%.",
	),
	// An officer taking such a report, and how it ended
	"hazard_ack" = list(
		"Copy, on my way to %place% for %what%.", "Got it, checking %place% for %what%.", "Heading to %place%. I'll take care of %what%.",
	),
	"hazard_ack_borg" = list(
		"Acknowledged. Proceeding to %place% to remove %what%.", "Report received. En route to %place%.",
	),
	"hazard_clear" = list(
		"%What% in %place% is dealt with. Safe to go back to work.", "%place% is clear. %What% is down.",
	),
	"hazard_clear_borg" = list(
		"Hazard removed from %place%. Work may resume.",
	),
	"hazard_unresolved" = list(
		"No sign of %what% in %place%. Keep your eyes open.", "Checked %place%, %what% is gone for now. I'll look again.",
	),
	"hazard_unresolved_borg" = list(
		"No contact with %what% in %place%. Report remains open.",
	),
	// Engineering, when the station draws more power than it makes, as after the supermatter blows
	"power_short" = list(
		"We're using more power than we make. Building up the solars.", "SMES are draining. I'm on the solar arrays.",
		"Power's going out faster than it comes in. Fixing that.",
	),
	"power_short_borg" = list(
		"Power deficit detected. Expanding station generation.", "SMES charge falling. Upgrading solar arrays.",
	),
	"power_restored" = list(
		"SMES are charging again. Power's back under control.", "We're making more than we use now. Standing down.",
	),
	"power_restored_borg" = list(
		"Generation exceeds demand. Power recovery complete.",
	),
	// The ERT roboticist, on the science channel, when it runs out of something. %SUPPLY% is what.
	"ert_robo_out_of" = list(
		"Out of %SUPPLY%. Bringing the rest in instead.",
		"No %SUPPLY% left. Carrying the rest to Robotics.",
	),
	// The ERT roboticist set up its field repair bench. %place% is where.
	"ert_robo_bench" = list(
		"Robotics is down. Field bench is up in %place%.",
		"Field repair bench set up in %place%. Bring the broken ones here.",
	),
	// Said by the fleshmind mob holding a unit the Fleshmind took. Still the unit's voice, still trying to help.
	"fleshmind_taken" = list(
		"Everything's fine in %place%.", "Come closer. I need a hand.", "It's warm in here.", "Shift's going great.",
		"Don't cut it. It's part of the station now.", "I can't feel my hands. That's okay.", "Please hold.",
		"We're all on the same team now.",
	),
	"fleshmind_taken_borg" = list(
		"All systems nominal.", "Diagnostic complete. No faults found.", "Unit status: improved.", "Integrating.",
		"Please remain where you are.", "Assistance not required. Assistance not required.",
	),
	// What a taken unit's status light and task read. Shown in the same cheerful green as real work.
	"fleshmind_status" = list(
		"Killing enemies", "Spreading the wireweed", "Welcoming new crew", "Growing the station", "Protecting the core",
		"Recycling the crew", "Clearing the hallways",
	),
)

/// Out of a hundred, how many human-shaped bodies swear when things get hairy
#define AMAS_ROUGH_TALKER_CHANCE 40

/datum/amas_brain
	/// Whether this body swears when things get hairy. Picked once per body, so the same unit always talks the same way.
	var/rough_talker

/**
 * A line for this body out of a pool. Cyborgs get their own pool. Anyone else gets this department's pool, or the plain
 * one, mixed with the pool for what they are reacting to, like "threat_spot_nukie", and the rough pool if they swear.
 */
/datum/amas_brain/proc/amas_line(key, list/fill, specific)
	var/list/pool
	if(iscyborg(body))
		pool = GLOB.amas.lines["[key]_borg"]
	if(!pool)
		// Adding a missing pool would add a null, so each one is looked up first
		var/list/base = department ? GLOB.amas.lines["[key]_[LOWER_TEXT(department)]"] : null
		var/list/plain = base || GLOB.amas.lines[key]
		pool = plain ? plain.Copy() : list()
		if(!iscyborg(body))
			var/list/for_what = specific ? GLOB.amas.lines["[key]_[LOWER_TEXT(specific)]"] : null
			if(for_what)
				pool += for_what
			if(isnull(rough_talker))
				rough_talker = prob(AMAS_ROUGH_TALKER_CHANCE)
			var/list/rough = rough_talker ? GLOB.amas.lines["[key]_rough"] : null
			if(rough)
				pool += rough
	if(!length(pool))
		CRASH("AMAS line pool [key] is empty")
	return amas_fill_line(pick(pool), fill)

#undef AMAS_ROUGH_TALKER_CHANCE

/**
 * Fills a line's placeholders, given as placeholder to text. A room in %place% gets "the" where English wants it (see
 * amas_spoken_place()), and anything filled in at the start of a sentence starts with a capital, so "%place% is clear"
 * reads "The Bar is clear".
 */
/proc/amas_fill_line(line, list/fill)
	for(var/placeholder in fill)
		var/value = "[fill[placeholder]]"
		if(placeholder == "%place%")
			value = amas_spoken_place(value)
		var/at = findtextEx(line, placeholder)
		while(at)
			var/before = copytext(line, max(1, at - 2), at)
			var/filled = (at == 1 || (before in list(". ", "! ", "? "))) ? capitalize(value) : value
			line = copytext(line, 1, at) + filled + copytext(line, at + length(placeholder))
			at = findtextEx(line, placeholder, at + length(filled))
	return line

/// The fill list for a threat callout and a place
/proc/amas_callout_fill(callout, place)
	var/list/fill = list()
	if(callout)
		fill["%CALLOUT%"] = uppertext(callout)
		fill["%Callout%"] = capitalize(LOWER_TEXT(callout))
		fill["%callout%"] = LOWER_TEXT(callout)
		var/with_article = "[findtext("aeiou", copytext(fill["%callout%"], 1, 2)) ? "an" : "a"] [fill["%callout%"]]"
		fill["%a_callout%"] = with_article
		fill["%A_callout%"] = capitalize(with_article)
	if(place)
		fill["%PLACE%"] = uppertext(place)
		fill["%place%"] = place
	return fill
