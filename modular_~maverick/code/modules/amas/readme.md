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
- The power watchdog checks solars and SMES units. The medical watchdog watches for hurt crew who need a doctor.
- The cleanliness watchdog counts messy tiles in the station's rooms and halls. Only messes made during the round count, mapped grime is left alone.
- A shortfall that lasts past its grace period gets help: a cyborg from a cyborg factory if the watchdog has one, otherwise an automaton.
- Automatons turn up in the arrivals hallway where no player can see, and the arrival is announced on the radio like any new hire.
- Once the function they were sent for has been healthy for 15 minutes, automatons walk back to arrivals and leave where nobody is watching. Real crew doing the work counts.
- Automatons can also be spawned by admins. They have the job outfit, ID, access, a bank account and a random name and gender. Automatons spawned with the Spawn verb have no brain; ones hired from the control panel do.
- At roundstart, AMAS installs its AMAS core on a free secondary AI spot. The core only announces itself for now.
- Automatons have a synth brain and synthetic parts. A dead automaton is repaired and revived with the same reboot surgery as a synth.

### Brains and tasks

A brain runs one body, a cyborg or an automaton. It has a list of task types in priority order. Each task finds the nearest target that needs work, the body walks there with JPS, and the job is done. A task with a `work_time` takes that long and can be interrupted, the way it would for a person. Automatons path with the access on their ID, cyborgs with all station access.

- Engineering unit (cyborg): recharge at a cyborg charger, solar tracking, SMES setup, replace broken or burnt out lights, patrol.
- Station engineer (automaton): same as the cyborg minus recharging. It starts with a light replacer and glass.
- Janitor (automaton): mops messes within 12 tiles, otherwise patrols.
- Cargo technician (automaton): switches on the Auto Deliver tag of manifested crates in the cargo bay when a MULEbot is free to take them, and carries private order cases to the cargo lobby. The logistics watchdog sends one when crates or order cases pile up.
- Medical doctor (automaton): treats crew in crit anywhere on the station, and hurt or bleeding crew who are in medbay. Treatment takes 5 seconds and heals a fixed amount, like a pack of gauze and a kit would.
- Every other job (automaton): patrols its department, the halls and the common rooms.

`/datum/amas_task/patrol` is shared. Put it last in any brain that should walk around between jobs. `/datum/amas_task/move_to` is the admin "walk here" order. `GLOB.amas_job_brains` maps a job to its brain.

Every brain keeps a short activity log and a "doing" line with the reason behind it. Ghosts and admins see the doing line when they examine a body. A target a body could not reach is given up on after a few tries, and a cancelled target is left alone for 5 minutes.

To add a job: write its tasks, a brain that lists them, add the job to `GLOB.amas_job_brains`, and if AMAS should send it by itself, a watchdog that measures the function and names the brain in `dispatch_automaton_brain` (or `dispatch_unit_model` and `dispatch_brain` for a cyborg).

### MULEbots

Mapped MULEbots are swapped for `/mob/living/basic/bot/mulebot/custom` at mapload, and the cargo crate sells that type. The custom MULE does Auto Deliver jobs when nobody is driving it (no player, no pAI) and it is not emagged. Personality MULEs and the GHOULbot are left alone.

- Crates from departmental orders get an Auto Deliver tag (`/datum/component/mule_auto_delivery`), switched on. Crates ordered by crew get one switched off; it only works while the manifest is attached. Cargo staff toggle it with Alt-Right-Click, and the tag comes off when the crate is opened.
- A free MULE fetches the nearest tagged crate in the cargo bay or on the docked supply shuttle, then tries a ladder of drop spots: a delivery beacon in the area, the room itself, the hallway outside, and if all fail it brings the crate home and radios why.
- For the trip it borrows the crate's access and the access of the destination's doors, never armory, captain, AI upload, vault or HoS. The pass is taken back when the job ends.
- It radios only deliveries, returns and "I need help! Problem with X at Y!". Other lines are local chatter.
- Emag fully hacks it. Its speed follows its motor wires and stays right after a player leaves or it gets hit.

### Staffing

- At roundstart, a minute after the round begins, watchdogs with `roundstart_staffing` get a body if no player in their department joined. Power is the only one for now.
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

### Config

- `MAVERICK_AMAS_DISABLED` turns the whole module off.
