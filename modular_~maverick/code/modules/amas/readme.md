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
- The cleanliness watchdog counts messy tiles in the station's rooms and halls. Only messes made during the round count, mapped grime is left alone.
- A shortfall that lasts past its grace period gets help: a cyborg from a cyborg factory if the watchdog has one, otherwise an automaton.
- Automatons turn up in the arrivals hallway where no player can see, and the arrival is announced on the radio like any new hire.
- Once the function they were sent for has been healthy for 15 minutes, automatons walk back to arrivals and leave where nobody is watching. Real crew doing the work counts.
- Automatons can also be spawned by admins. They have the job outfit, ID, access, a bank account and a random name and gender. Hand-spawned automatons have no brain.
- At roundstart, AMAS installs its AMAS core on a free secondary AI spot. The core only announces itself for now.
- Automatons have a synth brain and synthetic parts. A dead automaton is repaired and revived with the same reboot surgery as a synth.

### Brains and tasks

A brain runs one body, a cyborg or an automaton. It has a list of task types in priority order. Each task finds the nearest target that needs work, the body walks there with JPS, and the job is done. A task with a `work_time` takes that long and can be interrupted, the way it would for a person. Automatons path with the access on their ID, cyborgs with all station access.

- Engineering unit (cyborg): solar tracking, SMES setup.
- Janitor (automaton): mops messes within 12 tiles, otherwise patrols the halls and common rooms.

`/datum/amas_task/patrol` is shared. Put it last in any brain that should walk around between jobs.

To add a job: write its tasks, a brain that lists them, and a watchdog that measures the function and names the brain in `dispatch_automaton_brain` (or `dispatch_unit_model` and `dispatch_brain` for a cyborg).

### Admin verbs (Debug tab)

- AMAS Status: watchdog readings and the automaton roster.
- Spawn AMAS Automaton: builds an automaton for a job where you stand, with no brain.
- Build AMAS Unit: has AMAS build the cyborg for a watchdog now.
- Dispatch AMAS Automaton: has AMAS send the automaton for a watchdog now, skipping warmup and grace period.

### Config

- `MAVERICK_AMAS_DISABLED` turns the whole module off.
