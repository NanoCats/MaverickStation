# AMAS (Automated Management And Staffing)

**In flux.** This describes AMAS as it stands on the `playtest` branch on 2026-12-12 (PR #9, branch `amas-mvp`). It is not on `master` yet. Branch `amas-dispatch` builds on it and is under active work; check it before you change AMAS (`git log origin/playtest..origin/amas-dispatch`). The module's own readme is `modular_~maverick/code/modules/amas/readme.md`.

## What it is for

AMAS keeps the station working with one player or a hundred. It measures station functions, not headcount, and when a function stays short it builds a robot to fix it. Its units never take a job slot and never count as players. They step back when a real person does the work.

## Files

All under `modular_~maverick/code/modules/amas/` unless noted.

| File | What is in it |
|------|---------------|
| `amas_subsystem.dm` | `SSamas`: holds the watchdogs and rosters, runs the watchdogs, dispatches units |
| `watchdog.dm` | `/datum/amas_watchdog`: base type, shortfall timing, status line |
| `watchdogs/power.dm` | power watchdog: solars tracking, SMES charging. Has a cyborg. |
| `watchdogs/materials.dm` | materials watchdog: ore silo inflow against a target that scales with players. No cyborg yet. |
| `amas_brain.dm` | `/datum/amas_brain` (runs one cyborg) and `/datum/amas_task` with two tasks: `solar_tracking`, `smes_setup` |
| `cyborg_factory.dm` | `/obj/machinery/cyborg_factory` ("AMAS factory"), placed at mapload, builds units. Also moves player cyborgs onto it at spawn. |
| `automaton.dm`, `automaton_species.dm` | `create_amas_automaton()` and the `/datum/species/android/amas_automaton` body (human-shaped, synth brain, robotic parts) |
| `amas_ai_core.dm` | `/obj/machinery/amas_ai_core`, put on a free secondary AI spot at round start. Only announces for now. |
| `admin_verbs.dm` | Debug tab verbs: AMAS Status, Spawn AMAS Automaton, Build AMAS Unit |
| `observe.dm` | lets ghosts find mindless AMAS mobs in the orbit menu |
| `code/__DEFINES/~~~maverick_defines/amas.dm` | species ID, flavour text, path limits |
| `modular_~maverick/code/controllers/configuration/entries/amas.dm` | `maverick_amas_disabled` |
| `code/modules/unit_tests/~maverick/amas_units.dm` | factory builds a registered unit, both tasks work, brain dies with its unit |

## How dispatch works today

1. `SSamas` (`wait = 30 SECONDS`, `SS_BACKGROUND`, game runlevel only) creates one of every `/datum/amas_watchdog` subtype in `Initialize()`. `MAVERICK_AMAS_DISABLED` stops it there.
2. Each `fire()` calls `evaluate()` on every watchdog. A watchdog waits out its `warmup` (station time), then calls `measure()`, which returns health from 0 to 1 and sets `status_text`.
3. Health below `shortfall_threshold` starts a timer. If it stays short for `grace_period`, the watchdog calls `SSamas.report_shortfall()` once (`shortfall_reported`). Health back above the threshold resets both.
4. `report_shortfall()` calls `dispatch_unit()`. If the watchdog has a `dispatch_unit_model`, no living unit of that model exists, and a powered factory is on a station level, the factory builds one and AMAS makes a `minor_announce`. Otherwise the shortfall is only logged. `dispatch_job` is recorded but no automaton is sent yet.
5. `cyborg_factory.build_amas_unit(model, brain_type)` makes a plain cyborg (no AI link, default laws), names it `AMAS ENG-123` style, and attaches a new brain.

Watchdog numbers today:

| Watchdog | Threshold | Grace | Warmup | Unit |
|----------|-----------|-------|--------|------|
| Power | 1 (everything set up) | 5 min | 10 min | engineering cyborg with `/datum/amas_brain/engineering` |
| Materials | 0.5 | 10 min | 15 min | none |

## The brain

`/datum/amas_brain` processes on `SSprocessing`:

- It pauses while the body is not `STABLE`, is incapacitated, has no charge, or has a player in it (`body.client`).
- With no task, it asks each type in `task_types` (priority order) for a job. `pick_target()` takes the nearest candidate on the unit's z level that `needs_job()` and is still reachable.
- It walks with `GLOB.move_manager.jps_move()` on `SSai_movement`, with all-station access, up to `AMAS_MAX_PATH_LENGTH` (250) tiles.
- Next to the target, it calls `do_job()` and drops the task. A path that comes back empty counts a failure; after `AMAS_MAX_PATH_FAILURES` (5) on one target it gives up on it.
- With nothing to do, it says so once on the radio and parks on its factory.
- Unreachable targets are keyed by `REF()`, so the brain holds no hard reference to them. The brain deletes itself when its body is deleted (`COMSIG_QDELETING`).

## Adding to AMAS

- **A new task:** subtype `/datum/amas_task`, override `get_candidates()` (use `SSmachines.get_machines_by_type_and_subtypes()` for machines), `needs_job()` and `do_job()`. Add it to a brain's `task_types`. Log what it did with `log_game("AMAS: ...")`.
- **A new watchdog:** subtype `/datum/amas_watchdog`, set `name`, override `measure()` (it must not call the parent; the base proc crashes on purpose). Set `dispatch_unit_model` and `dispatch_brain` if a cyborg can fix it. `SSamas` picks it up by itself.
- **A new behaviour for a brain:** decide first whether it is a body skill, a crew decision or a decision each side makes its own way. NPC antagonists inherit the crew brain, so a crew habit added without a gate reaches them. See [maverick/notes/opfor-decisions.md](../notes/opfor-decisions.md).
- **Tests:** extend `amas_units.dm`. Use a plain `/mob/living/silicon/robot` in tests; model frames start a transform animation that outlives the test.
- **Admin testing:** "Build AMAS Unit" skips warmup and grace. "AMAS Status" shows every watchdog and unit.

## Coming on `amas-dispatch` (not merged, may change)

Automatons driven by brains, timed jobs, arrival and recall, a cleanliness watchdog with a janitor automaton, and shared tasks. New files there: `dispatch.dm`, `mess_tracking.dm`, `tasks_shared.dm`, `brains/janitor.dm`, `watchdogs/cleanliness.dm`. Re-read that branch rather than trusting this summary.
