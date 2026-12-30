## AMAS: Automated Management And Staffing

Module ID: AMAS

### Description

The station is on the frontier, where real crew are hard to find. AMAS watches the vital functions of the station and staffs them with automatons built by Micron Control Systems when the crew does not.

Rules the module follows:

- Automatons never take a job slot and never count as players.
- AMAS watches output, not headcount. A job that is filled but not worked counts as a shortfall.
- Automatons step back when a real person is doing the work.

### Current state

- `SSamas` runs watchdogs. The materials watchdog measures ore silo inflow against a target that scales with living players.
- The power watchdog checks solars and SMES units. The medical watchdog watches for hurt crew who need a doctor, and the body recovery watchdog for dead crew left lying around.
- The cleanliness watchdog counts messy tiles in the station's rooms and halls. Only messes made during the round count, mapped grime is left alone.
- A shortfall that lasts past its grace period gets help: a cyborg from a cyborg factory or an automaton, whichever the watchdog has. Watchdogs with both pick by their `unit_chance` (janitor and medical are 50/50) and fall back to the other.
- Automatons turn up in the arrivals hallway where no player can see, and the arrival is announced on the radio like any new hire.
- Once the function they were sent for has been healthy for 15 minutes, automatons walk back to arrivals and leave where nobody is watching. Real crew doing the work counts.
- Automatons can also be spawned by admins. They have the job outfit, ID, access, a bank account and a random name and gender. Automatons spawned with the Spawn verb have no brain; ones hired from the control panel do.
- At roundstart, AMAS installs its AMAS core on a free secondary AI spot. The core only announces itself for now.
- Automatons have a synth brain and synthetic parts. A dead automaton is repaired and revived with the same reboot surgery as a synth.

### Brains and tasks

A brain runs one body, a cyborg or an automaton. It has a list of task types in priority order. Each task finds the nearest target that needs work, the body walks there with JPS, and the job is done. A task with a `work_time` takes that long and can be interrupted, the way it would for a person. Automatons path with the access on their ID, cyborgs with all station access.

Automatons get a name from the common name lists, so no alien sounding names. Each has a random figure: female frames a breast size from A to E cup, everyone a butt size from average to hefty, weighted toward the middle. They have a synth liver and stomach, so synth chems work on them, and size chems like succubus milk grow or shrink them. With no player to set content preferences, they take size changes and nothing that adds, removes or swaps parts (`GLOB.amas_automaton_erp_prefs`).

- Engineering unit (cyborg): recharge at a cyborg charger, solar tracking, SMES setup, replace broken or burnt out lights, patrol.
- Station engineer (automaton): same as the cyborg minus recharging. It starts with a light replacer and glass.
- Janitor (automaton): mops messes within 12 tiles, otherwise patrols.
- Cargo technician (automaton): drags arrived departmental crates (and sealed crates whose manifest names a single department) to a free custom MULEbot, loads them and presses Auto Deliver. Carries private order cases to the cargo lobby. The logistics watchdog sends one when crates or order cases pile up.
- Medical doctor (automaton): treats crew in crit anywhere on the station, and hurt or bleeding crew who are in medbay. Treatment takes 5 seconds and heals a fixed amount, like a pack of gauze and a kit would.
- Janitor (automaton or cyborg): mops messes within 12 tiles, otherwise patrols. The cyborg also recharges.
- Medical doctor (automaton): treats crew in crit anywhere on the station, and hurt or bleeding crew who are in medbay. Treatment takes 5 seconds and heals a fixed amount, like a pack of gauze and a kit would. It treats organic crew only. The medical cyborg does the same and recharges.
- Paramedic (automaton): fetches dead crew. A body that can still be saved is dragged to a bed in medbay (stasis first), patched up until a defibrillator can work, and shocked back with the compact defibrillator it carries. A body past saving goes to a free morgue tray. Synths, androids and automatons are dragged to Robotics and left for the roboticists, never to medbay. Between bodies it treats patients like the doctor.
- Mining unit (cyborg) and shaft miner (automaton): the cyborg charges to 60% or more first. It takes the mining shuttle to lavaland through the shuttle consoles, digs ore within 20 tiles of the outpost (tunnelling through plain rock toward buried ore, never gibtonite, never within 4 tiles of live wildlife), and comes home when it carries 30 ore, its cell drops below 35%, its health drops below 70%, a storm is coming, or it has been down there 15 minutes. It never sets out while a storm is on lavaland. It is a slow, careful miner: it fights only wildlife that hit it in the last 30 seconds or has picked it as a target, shooting with its kinetic accelerator once the threat is within 3 tiles, and backs away while the accelerator recharges or when something hits it from out of range. A hit stops a dig at once. The automaton carries its own accelerator in hand on lavaland. Ore goes to the ore redemption machine. No path that crosses lava or a chasm is ever taken.
- Roboticist (automaton): repairs synths, androids, automatons and cyborgs in Robotics, 20 brute and 20 burn per 5 second pass, and reboots a dead one once its frame is sound, like the reboot surgery. Organic crew and machines outside Robotics are not its job. The robotics watchdog sends one when machines wait there.
- Botanist (automaton): grows what the kitchen needs. It harvests ripe trays in hydroponics into its plant bag, pulls dead plants, and waters, feeds and weeds trays. Empty trays get the crop the kitchen is shortest on: while a cook is aboard it keeps the staples in stock (wheat, tomatoes, potatoes, cabbage, carrots, onions, rice, corn, apples, bananas, sugarcane), counting the produce fridges and what is already growing. A cook asking for a crop ("need more potatoes"), or anyone talking to botany ("botany, can we get some limes?"), by voice or radio, adds five of it for 20 minutes, and it says when they are in. Seeds come from its own harvests first, then the MegaSeed Servitor. Produce goes to a smartfridge in the kitchen, or the one in hydroponics. The hydroponics watchdog sends one when trays go untended or the kitchen runs low on staples while a cook is aboard.
- Department purchases: an automaton walks to its department's order console. Things on the acquisitions list (`GLOB.amas.acquisition_types`) go in as soon as the console is free, while they are still wanted: engineering's colonization kit while the station has no RCF, and security's battle rifle and combat shotgun crates once a shift. Otherwise, after 20 idle minutes, it orders something off its department's wishlist.
- RCF: an engineering automaton opens the colonization kit once it reaches engineering and sets the RCF up against a wall, clear of doors. The engineering cyborg lets itself into the vault and links the RCF, or any other lathe left off the network, to the ore silo with its multitool.
- Mail: the cargo automaton sets the mail sorter down from its flat pack if the station has none. Cargo opens mail crates and loads every letter into the sorter. Anyone swipes their ID on the sorter to get their own mail.
- Every other job (automaton): patrols its department, the halls and the common rooms.
- Patrol units (cyborg): admins can build any station model except security from the Build AMAS Unit verb. It patrols its model's department, the halls and the common rooms, and recharges.
- Security officer (automaton) and security unit (cyborg): see Security below.
- Warden (automaton): see Dispatch below. Medics also watch their own crew monitors, see Dispatch.

`/datum/amas_task/patrol` is shared. Put it last in any brain that should walk around between jobs. `/datum/amas_task/move_to` is the admin "walk here" order. `GLOB.amas_job_brains` maps a job to its brain.

Every brain keeps a short activity log and a "doing" line with the reason behind it. Ghosts and admins see the doing line when they examine a body. A target a body could not reach is given up on after a few tries, and a cancelled target is left alone for 5 minutes.

To add a job: write its tasks, a brain that lists them, add the job to `GLOB.amas_job_brains`, and if AMAS should send it by itself, a watchdog that measures the function and names the brain in `dispatch_automaton_brain` (or `dispatch_unit_model` and `dispatch_brain` for a cyborg).

### MULEbots

The MULE itself is not AMAS. It is the custom MULEbot (`modular_~maverick/code/modules/mulebot_custom/`), which drives itself once its Auto Deliver button is pressed. The cargo automaton only loads it: a free MULE is idle, on, powered, empty, not emagged and has no player or pAI. Two automatons never pick the same MULE (`GLOB.amas.reserved_mules`).
### Security

AMAS security keeps a GTA style wanted level, 0 to 6 stars, on anyone it has charges on. The stars show in the top right of that player's screen. They are white while security can see you, grey while it searches, flashing as the search runs out and red at six. When the search ends they leave the screen, and the charges stay.

- Crimes only reach AMAS when an AMAS body sees them, or the warden happens to be watching the right camera. The AI never reports. An AMAS officer who sees a crime lays the charge at once. Anyone else starts a radio call (a filling triangle over its head); the charge lands after 6 seconds unless the witness is hurt, knocked down, grabbed or jammed.
- Assault is 2 stars, assault on an officer 3, murder 4. One light hit is forgiven, a second within 20 seconds or one heavy hit is assault. Hitting back at an attacker, shoves, and fighting someone already wanted are not crimes. Violence on top of 3 stars or more adds a star.
- Friendly fire on an AMAS body: a warning, a firmer warning, then it turns hostile and reports it. Grudges fade with peace and stay with that body.
- Weapons: a gun without a weapons permit is 1 star after a warning, 2 if it stays out. Plasma cutters, PKAs and crushers are fine for supply staff and permit holders, and count as weapons once used on a person. At red alert and up (`AMAS_WEAPONS_FREE_LEVEL`), anyone may carry weapons and contraband is ignored.
- Loose contraband: an officer automaton that sees contraband nobody stands within 2 tiles of picks it up and puts it in the nearest evidence locker (`security/contraband.dm`). Contraband is anything with `TRAIT_CONTRABAND`, emags, grenades, tank bombs, and any gun (toys and laser tag aside) or permit weapon. A tank bomb gets its trigger and tanks taken off first, so it cannot go off; the tanks stay on the floor. Things where they belong are left alone (`amas_belongs_here()`): anything in security, bombs and grenades in science, chem grenades, syringe guns and medbeams in medbay, mining tools (PKAs, crushers, plasma cutters) in cargo, the mining base on lavaland or icemoon and the mining shuttle, guns in a head's office, and the double-barrel in the bar.
- Fines: a lesser crime gets a citation on the crew record, not an arrest (`SSamas.issue_citation()`), with the PDA message and the fine evasion clock like a player's citation. Putting a weapon away when told costs `AMAS_PERMIT_FINE` (100 credits). At red alert there is no fine.
- Officers arrest from 2 stars: disabler shots at range, baton up close, cuffs, then a free brig cell with 2 minutes per star on the timer. Booking sends contraband and dangerous items to the evidence locker and the rest of the prisoner's things (bag, belt, pockets, ID, headset, coat, hat, gloves) to a brig locker that unlocks on release. 4 stars or more means the permabrig. With no free cell, they are let go with the charges standing. Lethal shots from 4 stars, reinforcements by pod at 5.
- 6 stars: red stars, a station announcement, and the Justice Enforcer Team in pods. They shoot on sight, never take surrender, and leave once the target is dead or cleared, with a green ALL CLEAR banner.
- Someone with 4 stars or more who leaves the station level is on the run. Staying in one place there for the track down time (10 minutes) brings a kill squad.
- Charges go into the crew records. Player security clearing, discharging or paroling the record ends it, and a warrant set by hand gets picked up by AMAS officers.
- An emagged AMAS cyborg follows and defends its emagger with its emag weapons for 5 minutes, then crashes, reboots and goes back to work. Emagging one in view of a witness is 2 stars.
- The security watchdog sends an officer automaton or a security cyborg when no player security is aboard.
- Handover: once player security has been on duty for a minute (`MAVERICK_AMAS_SECURITY_HANDOFF_SECONDS`, or `SSamas.security_handoff_delay` live), an AMAS officer automaton makes no new arrests, finishes the one it is on, and goes off duty. It only hands over while player security answers trouble (see Security response below). Going off duty for any reason, it leaves its guns, batons and ammo on the armory desk (a table in the warden's office, else the security office) and puts its armor and belt in a security locker, then leaves. Security cyborgs, the warden and the pod teams are not covered.

Threat sightings: some sights put someone straight on the wanted list, without waiting for a crime, with a callout on the security radio ("NUKIE in the Bar!"). Only what a unit can see counts: worn suits and hats, and what is in hand, on the belt, on the back or in suit storage. Costumes and toys do not count. A sighting only raises the stars to its level, and the same person is not called in for the same thing again for 2 minutes. The table lives in `security/threats.dm`:

- 5 stars: NUKIE (a deployed syndicate or elite MODsuit, unless they wear a station crew ID whose name is on the crew manifest), WIZARD (real robes or hat, or an enchanted MODsuit), NINJA (ninja MODsuit or energy katana).
- 4 stars: CULTIST (cult robes or blade), CHANGELING (arm blade, tentacle, chitin), ABDUCTOR (abductor vest or baton).
- 3 stars: HERETIC (eldritch robes or blade, not the void cloak), SYNDIE (red syndicate space suit, C-20r, Bulldog, L6 SAW, lit energy sword).

A NUKIE callout makes the AMAS core ask for red alert. A threat's `raises_alert` sets this. See Security response for when the core raises it.

Security response (`security/response.dm`): AMAS judges security by outcomes, not by what officers do. Every AMAS check (30 seconds), a wanted person with 2 stars or more counts as answered while any security member, player or AMAS, is within 7 tiles. Nobody near for 4 minutes makes them unanswered. One unanswered person at 3 stars, or two at any level, means security is failing:
- the security watchdog counts security as short even with players on duty, so backup comes after its grace period;
- AMAS officers stop handing over to player security.

The alert: the AMAS core raises it for a threat only when nobody can call it (no player AI, no captain, fewer than two heads for the keycard device), when security is failing, or when the heads leave it for 3 minutes after the sighting. Any alert change AMAS did not make holds for 10 minutes. AMAS never lowers the alert. Tunables are the `AMAS_ANSWER_RANGE`, `AMAS_UNANSWERED_TIME`, `AMAS_ALERT_HEADS_GRACE` and `AMAS_ALERT_OVERRIDE_TIME` defines.

Combat skill (`skill.dm`): units fight like people, not like RoboCop. Each one rolls a skill level when it comes online, from a sluggish newbie (0) to a very robust human player (1), the average of three dice so most land in the middle. Nobody is better than the best profile. The level sets reaction time (from first going for a target to the first attack: 0.3s best, 1.5s worst), aim (chance a shot at range goes wide to a tile next to the target: 15% best, 60% worst; never at point blank, a third as often against someone down or pinned) and pace (shortest time between attacks: 1s best, 2s worst; a brain thinks once a second, so even the best is slower than a robust human with a gun). An attack due between two thinks is timed to the moment. The Justice Enforcer Team rolls a quarter of the range higher, still capped at the best. Admins tune all of it with "AMAS Combat Skill"; the panel's Debug section shows each unit's numbers.

Combat telemetry (`telemetry.dm`): configured by `MAVERICK_AMAS_COMBAT_TELEMETRY`. The AMAS Telemetry button controls both logs independently for the current round. It follows every player in a body and every AMAS unit and writes `amas_combat.log` in the round's log folder: reaction time (target in view within 7 tiles to first attack, waits over 10 seconds left out), shots, hits and hit rate, melee attacks, pace, time to put the target down, and damage taken, with a summary every 5 minutes. AMAS units are logged with their skill level beside the humans. It checks everyone's view five times a second, so it is for test builds.

Wanted music: a loop plays for anyone with stars, more intense as they climb (one or two stars, three or four, five, six). The four shipped loops are synthesized by `modular_~maverick/sound/amas/wanted/make_loops.py`. Drop a file named for the tier (`low`, `mid`, `high`, `lockon`; ogg, mp3 or wav) into `config/maverick/wanted_music/` to play your own; that folder is gitignored. It plays at the player's alert music volume, and keeps quiet while going-loud music plays (see `modular_~maverick/code/modules/alert_banner/`).

### Dispatch

Dispatch works from what players see: suit sensors and the radio. Security and medical are split. The warden automaton directs officers; medics watch their own crew monitors, like player paramedics do.

Warden automaton (security). It stands at a crew monitor, one in Security first, and reads it every 5 seconds. Away from the console it reads its handheld crew monitor. Without either it is blind.

- If someone was fine on the last reading, then drops to critical or dead with 40 or more brute and burn on their vitals (more than oxygen and toxin damage), security hears "Possible assault" and the nearest free officer checks a few spots there.
- Calls for security: on the security channel any trouble word counts ("help", "attack", "changeling"...). Out loud or on the common channel the call has to ask for security ("security", "officer", "warden"...). The room named in the message comes first, then the caller's sensors, then where they stand if they said it to its face. With none of those it asks for a location. A call that only asks for a medic is left to the medics.
- Wanted suspects whose sensors show a location move their last known spot there, and security hears where. It is a lead, not a sighting: the stars still go grey and the search still runs out. Sensors off loses the warden.
- With a camera console within 4 tiles of its post, it flicks to one station camera every 30 seconds and watches it for 10, favouring cameras with someone in shot. A crime it catches goes on the books, out on the radio ("On camera: assault in the Bar"), and an officer is sent. It sees one feed at a time, so most crimes go unseen.
- Armory: at amber alert or higher it presses the armory shutter button, and presses it again when the alert drops. Crates of armory gear delivered to Security get unpacked, and weapons off-duty officers left on the armory desk get racked. Every minute or so it puts one stray item away: weapons, ammo, armor and tactical gear each get their own rack or table. A shelf keeps the kind most of its items already are; an empty one takes whatever needs room, next to its own kind if it can. A shelf it touches is laid out in a neat staggered row. It only moves loose items, never anything in a locker or someone's hands.
- Weapon requests: on blue alert, security crew can ask for a weapon, in person or on the security channel ("Warden, requesting a shotgun"). It fetches the one named if the racks have it, else any gun, and leaves it on the armory desk. One per person every 10 minutes; one left uncollected for 5 minutes goes back on the rack. On green it says no; from amber the armory is open anyway.
- It is a security officer too, so it arrests suspects that come past its desk.
- The dispatch watchdog sends a warden when AMAS officers are aboard and no player is warden.

Medics (medical automaton, medical unit, paramedic). Doctors and paramedics carry a handheld crew monitor; medical units have one built in.

- Every 5 seconds one medic reads the monitor. Someone whose sensors drop to critical or dead is called in on the medical channel with their room, if the sensors give one. The closest free medic says "I'll get them" and goes, or the paramedic goes for a body.
- Calls for a medic: on the medical channel any hurt word or "help" counts. Out loud or on the common channel the call has to ask for a medic or doctor and say they need one ("I need a medic in the bar"). The closest free medic answers "On my way" and patches up the first hurt person it finds there, or asks where they are.

Some shortcuts are fine as long as nobody sees them (Aeri). The planned rule: a unit may skip steps and spawn a result only when no player has seen the spot for about a minute, the station could really have done it, and the costs and logs are real.

### Staffing

- At roundstart, as the shift begins, watchdogs with `roundstart_staffing` get a body if no player in their department joined. The body starts at a free spawn point for its job, like crew, instead of being built at the factory or shipped in at arrivals. With no free spawn point it is dispatched the usual way. Every watchdog does this by default, so with nobody aboard AMAS hires each job it has a brain for, roboticist, paramedic and brig physician included (Aeri). The clown has a brain but no watchdog, so it is not hired.
- Seats go to players. The security watchdog stands down while any player security is aboard, the dispatch watchdog while there is a player warden, the medical watchdog while there is a player doctor or CMO, and body recovery while there is a player paramedic. An automaton already sent stays until its function has been healthy for 15 minutes.
- Headcount targets keep a set number of automatons in a job no matter what the station needs. 0 means staff by need. Set them in the control panel.
- Factories inside the AI satellite are picked last, so a cyborg is not built somewhere it cannot walk out of.

### Control panel (Debug tab, AMAS Control Panel)

An admin and developer tool. Needs R_DEBUG to open and R_SPAWN to hire or dispatch.

- Roster of every body with job, location, health, cell charge and what it is doing. Filter by department.
- Pick a body to see why it is doing it, its task list in priority order, where it is walking, what it gave up on, and its activity log in a box you can copy from.
- Orders: follow, jump, walk to me, cancel task, do a task now, send home, reset, reset and move home, teleport to me.
- Pause one body, one department or all of AMAS. Paused bodies stand still and nobody new is sent.
- Staffing tab: hire into any job at arrivals or where you stand, and set headcounts.
- Station functions tab: watchdog readings and buttons to send help now.

Every action is logged to the admin log.

### Admin verbs (Debug tab)

- AMAS Control Panel: see above.
- AMAS Status: watchdog readings and the automaton roster in chat.
- Spawn AMAS Automaton: builds an automaton for a job where you stand, with no brain.
- Build AMAS Unit: has AMAS build the cyborg for a watchdog now.
- Dispatch AMAS Automaton: has AMAS send the automaton for a watchdog now, skipping warmup and grace period.
- AMAS Set Wanted Level: set anyone's stars from 0 to 6.
- AMAS Freeze Wanted System: no new charges and no chases while frozen, for combat tests.
- AMAS Security Banner: force a banner on everyone's screen, or hand it back.
- AMAS Track Down Time: how long someone on the run can sit still before the kill squad comes.

### Config

- `MAVERICK_AMAS_DISABLED` turns the whole module off.
