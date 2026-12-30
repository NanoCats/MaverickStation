# Crew and OPFOR decisions

NPC antagonist brains (`/datum/amas_brain/pve`) are subtypes of the crew brain, so they inherit every crew habit unless something stops it. The wizard walking to Robotics for repairs was that mistake. Code: `modular_~maverick/code/modules/amas/allegiance.dm`. Test: `code/modules/unit_tests/~maverick/amas_opfor_decisions.dm`.

The rule (Aeri, Dec 29 2026): crew-exclusive behaviour and universally useful behaviour are different things. A nuclear operative may get treated by its squad's medic or use antagonist self-healing. It never radios Medbay for a paramedic.

## How it works

- Every brain has `allegiance`: `AMAS_SIDE_CREW` on `/datum/amas_brain`, `AMAS_SIDE_OPFOR` on `/datum/amas_brain/pve`. `is_crew()` reads it.
- Crew-only procs start with `AMAS_CREW_ONLY`. An OPFOR brain gets nothing back, and the call goes into `SSamas.crew_leaks` and the game log.
- Crew-only steps in `think()` check `is_crew()` first. Crew urgent habits go in `check_crew_urgent()`, not `check_urgent()`.
- The crew's sinks refuse OPFOR callers: `SSamas.dispatch_radio`, `SSamas.report_hazard` (both note a leak), and `SSamas.let_out` (the AI core opens doors for the crew only).
- Where both sides need an answer, the base proc is the crew's answer and `/datum/amas_brain/pve` overrides it with the OPFOR answer.

## Adding a behaviour

1. A body skill any side can use: put it on `/datum/amas_brain`, no gate.
2. A crew decision: `AMAS_CREW_ONLY` as its first line, and an `is_crew()` check at the call site in `think()`, or put it in `check_crew_urgent()`.
3. A decision both sides make differently: a hook on `/datum/amas_brain` with the crew answer, overridden on `/datum/amas_brain/pve`.
4. Add the proc to `amas_opfor_crew_paths` if it is crew-only.

## Inventory (snapshot 126)

Shared body skills, unchanged for both sides:
- Drop pod wait, stepping off vines and airlocks, transit tubes, flashlight, doors its own access opens, held doors.
- Waking wildlife, dozing, getting out of space, stop drop and roll, beams, climbing, clearing an obstruction itself.
- Picking up its own stripped or knocked-loose gear (`check_regear`, `check_knocked_loose`).
- Threat scan and cyborg recharge (`check_urgent`), task runner, stall watch, patrols, pathing, aim, combat skill, speech lines.
- Holding on to its kit when someone grabs at it (`on_body_stripped`).
- Talking on a radio it carries (`amas_own_radio`). Boarding a shuttle (`board_evac`, `gather_for_evac`).
- Keeping up with someone on the move (`chase.dm`): a route that goes stale is planned again after the unit's reaction time.
- Reflexes and aim, rolled apart on one bell curve (`skill.dm`). NPC antagonists roll a little higher (`AMAS_SKILL_NPC_ANTAG_BIAS`), the same curve with another center.

Crew-only decisions, guarded:
- `check_recall`, `check_centcom_arrival`, `check_head_orders` and head reservations.
- `survey_vines`, `vine_response`, the department free order in `find_task`.
- `check_danger` (running and telling security), `check_workplace` (leaving unsafe work and reporting it).
- `check_crew_urgent` and `check_repairs` (Robotics).
- `report_attack_on_self`, `report_own_death`, `start_witness_call`.
- `call_out_task` (department radio callouts), the standby announcements in `go_home`.
- Reporting a creature it ran from (`give_task` in workplace_safety.dm).

Decisions each side answers its own way:
- Who to radio: crew uses department channels through `dispatch_radio`. OPFOR uses `radio_own_side()` on its `side_channel` (lone operative: Syndicate). No channel, no radio.
- When adrift (`call_for_pickup`) and when shut in (`ask_to_be_let_out`): crew asks Engineering or everyone; OPFOR asks its own side.
- Clearing what it cannot (`ask_for_clearing`): crew asks Engineering; OPFOR has nobody to ask.
- The emergency shuttle (`evac_role`): crew gets a spot when it docks; OPFOR returns null unless its objective wants out that way.
- Being attacked (`handle_attack`): crew weighs grievances and reports; OPFOR marks a foe.
- Dying (`on_own_death`): crew reports who did it; the wizard says its last words.
- Who counts as its side (`on_our_side`): crew means AMAS units; OPFOR means its own faction.
- Whether someone it runs from is still a danger (`still_threatened_by`): crew uses hostility and wildlife; OPFOR uses its foes, and the wizard also whoever it is avoiding.
- Who gets care (`care_withheld_from`): a crew medic holds back from someone it turned hostile to, a visible threat or anyone at `AMAS_CARE_WITHHELD_STARS` stars, until they are cuffed or in the brig.

Opposing force only, opt-in per type:
- Offscreen recovery (`antagonists/pve/offscreen_recovery.dm`, `offscreen_recovery`): heals while no living player sees it and it is out of the fight. On for the wizard only.

## Not built yet

- Treatment: offscreen recovery is the first OPFOR self-healing. A squad medic for NPC antagonists would be an OPFOR hook. Medbay stays crew-only.
- Escape: no NPC antagonist wants the crew's shuttle yet. A subtype that does returns `AMAS_EVAC_SEAT` from `evac_role()`.
- PR #198 (Wirepriest) hooks `/datum/amas_brain/check_urgent()` for wireweed reports. Once this lands it must use `check_crew_urgent()`. A patch is in the project files under `maverick/patches/amas-wireweed/`.
