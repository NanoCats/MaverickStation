# Changing upstream behaviour the Maverick way

Change TG, Skyrat and Bubber behaviour from `modular_~maverick/`, not by editing their files. An override in our folder survives an upstream sync. An edit in their file turns into a merge conflict. Rules behind this: `.claude/CLAUDE.md` and `AGENTS.md` section 4.

Pick the first recipe that works. Before any of them, find every definition of the type ([layering.md](layering.md), "Finding the definition that wins").

Some examples below are only on the `playtest` branch until their PRs merge. Read one with `git show origin/playtest:<path>`.

## 1. Var override

Redefine the type in a Maverick file and set the var. Maverick loads last, so our value wins.

```dm
// modular_~maverick/code/modules/cargo/packs/shotgun_packs.dm
/datum/supply_pack/goody/shotgun_addons
	order_flags = ORDER_GOODY | ORDER_INVISIBLE
```

A subtype that sets the same var itself keeps its own value. Check subtypes with `grep -rn "^/datum/supply_pack/goody/shotgun_addons/"`.

## 2. Proc override that calls `..()`

Define the same proc on the same type again. Inside it, `..()` calls the definition that loaded before ours (the upstream one), not the parent type's.

Run upstream, then adjust the result:

```dm
// modular_~maverick/code/modules/automapper/automapper_disable.dm
/datum/controller/subsystem/automapper/preload_templates_from_toml(map_names)
	. = ..()
	var/list/disabled = CONFIG_GET(keyed_list/maverick_automapper_disabled)
	...
```

Run upstream, then add to it: `/datum/job/cyborg/after_spawn` in `modular_~maverick/code/modules/amas/cyborg_factory.dm` (playtest branch).

Fix bad input before upstream sees it (`modular_~maverick/code/datums/components/earprotection.dm`, PR #107):

```dm
/datum/component/wearertargeting/earprotection/Initialize(protection_amount = EAR_PROTECTION_NORMAL)
	if(islist(protection_amount))
		protection_amount = EAR_PROTECTION_NORMAL
	return ..(protection_amount)
```

Keep the return value. Many procs return something the caller needs (`Initialize` returns a hint, `examine` returns a list). Use `. = ..()` and return `.`, or `return ..()`.

## 3. Switch it off, do not delete it

A switched-off feature can come back and causes no sync conflicts.

| To switch off | Do this | Example |
|---------------|---------|---------|
| A feature, behind a toggle | config entry plus an early return in a proc override | `modular_~maverick/code/modules/jobs/blacksmith_job.dm` |
| A cargo pack | `order_flags = ORDER_INVISIBLE` (keep `ORDER_GOODY` if it had it) | `shotgun_packs.dm` |
| An automapper room | add its template name to `MAVERICK_AUTOMAPPER_DISABLED` | `config/maverick/maverick_config.txt` |
| A random event | add an entry keyed by its typepath with `"weight": 0` to `config/events.json`, like `"/datum/round_event_control/fake_virus"`. Entries keyed by the event's name are TG's format and do nothing here: the storyteller only reads typepath keys, and TG's name loader is off (`EVENTS_CONFIG_ENABLED`). | JSON has no comments, so say so in the PR |
| A whole upstream feature | add its files to `maverick/angle_grinder.txt` (playtest branch) | [layering.md](layering.md) |

## 4. Signals and roundstart hooks

Hook into upstream without touching it:

- Round start: `RegisterSignal(SSticker, COMSIG_TICKER_ROUND_STARTING, PROC_REF(...))` (`modular_~maverick/code/modules/amas/amas_subsystem.dm`, playtest branch), or `SSticker.OnRoundstart(CALLBACK(...))` (`modular_~maverick/code/modules/cargo/marked_cargo_bays.dm`, PR #82).
- Global events: `RegisterSignal(SSdcs, COMSIG_GLOB_PRE_JOBS_ASSIGNED, ...)` (`modular_~maverick/code/modules/age_gate/age_gate_subsystem.dm`).
- Examine text on one mob: register `COMSIG_ATOM_EXAMINE` (`modular_~maverick/code/modules/amas/automaton_species.dm`).

## 5. Fix maps without editing maps

Maps are overwritten by every sync, so change what spawns at load instead:

- Override a landmark's `Initialize(mapload)` to place something next to it. AMAS puts a cyborg factory in every room with a cyborg spawn point this way (`cyborg_factory.dm`).
- Write a `SS_NO_FIRE` subsystem with `dependencies = list(/datum/controller/subsystem/atoms)` that fixes the loaded map once. Example: `modular_~maverick/code/modules/robotics_surgery_tray/robotics_surgery_tray.dm` stocks robotics with a surgery tray on every map.

## 6. One catalogue file for scattered values

When a feature's values are set in many upstream files, override them all in one Maverick file and say in its header that it is the only place to set them. Example: `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm`. Back it with a unit test that enforces the rule (`code/modules/unit_tests/~maverick/gunset_catalog.dm`).

## 7. When you must edit an upstream file

Some things cannot be reached from outside: a `var/static` inside a proc, a line in the middle of a long proc, a `.tsx` file, the include list. Then:

- Keep the edit as small as you can, and put the logic in a Maverick proc that the edited line calls.
- Wrap it: `// MAVERICK EDIT BEGIN - <reason>` and `// MAVERICK EDIT END`, or `// MAVERICK EDIT - <reason>` at the end of one line.
- The repo has an `Upstream File Edit` label for PRs like this.

## 8. Reverting an upstream PR

Reverting a whole upstream PR is a veto. Record it in `maverick/upstream_vetoes.md` with what was kept and where the override lives, so the next sync does not bring it back.
