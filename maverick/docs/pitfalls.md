# Pitfalls

Traps that cost earlier sessions time. Each line says what to do instead.

## DM language

- **`!` binds tighter than `in`.** `if(!x in my_list)` means `if((!x) in my_list)`. Write `if(!(x in my_list))`.
- **Parenthesize bit tests.** Comparison binds tighter than `&`, so `flags & FLAG == FLAG` is `flags & (FLAG == FLAG)`. Write `(flags & FLAG)` or `!(machine_stat & (BROKEN|NOPOWER))`.
- **A second definition of the same proc on the same type replaces the first.** Inside it, `..()` calls the earlier definition, not the parent type. This is how Maverick overrides work. Forget `..()` and upstream behaviour silently stops.
- **Keep the parent's return value.** Use `. = ..()` then return `.`, or `return ..()`. `examine()` returns a list, `Initialize()` returns a hint, many procs return TRUE or FALSE.
- **`Initialize(mapload)` takes `mapload` and calls `..()`.** A lint rule fails an override without `mapload`. Never sleep in it. To delete the atom, return `INITIALIZE_HINT_QDEL`.
- **Mob stat names changed upstream.** `stat` is `STABLE`, `SOFT_CRIT`, `HARD_CRIT` or `DEAD` (`code/__DEFINES/stat.dm`). `CONSCIOUS` does not exist as a stat value. Using an old name in a behaviour tree JSON caused the bileworm runtime (PR #108).
- **List operators work on elements.** `a += b` adds b's elements when b is a list. To store a list inside a list, write `a += list(b)`, and remove it with `a -= list(b)` (see `watchdogs/materials.dm` on the playtest branch).
- **`as anything` skips the type filter** in a `for` loop. Use it only when every element is the right type. Lint rejects it on typeless loops and on built-in procs.
- **`var/static/list/x`**, not `var/list/static/x` (lint). The false "invalid variable" errors once blamed on `NAMEOF_STATIC` were BF-3, a BYOND 516.1689 bug fixed in 516.1690 (Maverick pins 516.1693); see `maverick/notes/known-issues.md`.

## Signals, references and deletion

- **A `SIGNAL_HANDLER` proc must not sleep.** Anything that can sleep (`say()`, `do_after()`, input prompts, `sleep()`) goes through `INVOKE_ASYNC(src, PROC_REF(proc_name), args)`. `amas_brain.dm` does this in `on_path_finished()`.
- **Registering a signal twice** on the same target throws a stack trace. Pass `override = TRUE` when re-registering is intended (`modular_~maverick/code/modules/admin/cheat_engine.dm`).
- **Any reference you keep can cause a hard delete.** A var, list or global list that still points at a deleted atom keeps it alive, and `create_and_destroy` fails. Do one of these:
  - null your references in `Destroy()` before `return ..()`;
  - remove the atom from your list on `COMSIG_QDELETING` (how `SSamas` keeps its rosters clean);
  - key lists by `REF(thing)` text, or hold a `WEAKREF`, when you only need to remember it (the AMAS brain's `unreachable` list);
  - add to a global list in `Initialize` and remove in `Destroy` (`cyborg_factory.dm`).
  More in `.github/guides/HARDDELETES.md`.
- **Trait sources are strings.** Use `REF(src)` or a define, never `src` (lint).
- **Use the helpers lint expects:** `PROC_REF()`, `TYPE_PROC_REF()`, `GLOBAL_PROC_REF()`, `LOWER_TEXT()`, `GLOB.` for globals, `ADMIN_VERB()` for verbs.

## This codebase

- **A file on disk may not be compiled.** Check `tgstation.dme`. Operation Angle Grinder (playtest branch) cuts whole features by removing their includes.
- **The TG file you read is often not plain TG.** About 500 files in `code/` have Skyrat edits and about 500 have Bubber edits. Read the markers before you assume upstream behaviour.
- **Upstream changes signatures and modular callers lag behind.** When a Skyrat or Bubber caller passes old arguments, fix it with one Maverick override that accepts both forms (`modular_~maverick/code/datums/components/earprotection.dm`, PR #107), instead of editing ten callers.
- **Tests do not read the Maverick config.** Code defaults decide what tests see ([config.md](config.md)).
- **New files need an include.** `.dm` files in `tgstation.dme`, unit tests in `code/modules/unit_tests/_unit_tests.dm`. A missing unit test include is not caught.
- **`parent_type` brings the parent's flags with it.** A cargo pack that borrowed Company Import behaviour this way also borrowed who could buy it (fixed in #80).
- **The compile-time `icon` and `icon_state` are what the spawn menu and loadout show.** Make them match what actually spawns. The `loadout_icons` unit test (playtest branch) checks loadout items.
- **Robot model frames play a transform animation** that outlives a unit test. Build a plain `/mob/living/silicon/robot` in tests.
- **Changing a `.bt.json` needs its compiled copy too** (`python3 tools/build_bt.py`).
- **`.dmm` edits are lost at the next sync.** Use a landmark override, a fix-up subsystem or the automapper ([overrides.md](overrides.md)).
- **Paths in `tgstation.dme` use backslashes.** Search it with `grep -F`. Files must use LF line endings and end with a newline (lint).

## Git and GitHub

- `gh` in Claude sessions: REST only (`gh api ...`). GraphQL and `gh pr` / `gh issue` are blocked.
- Never leave a PR branch with zero commits ahead of its base (no `git reset --hard` onto the base, no force push). GitHub closes the PR and leadership cannot reopen it.
- The playtest label is `Needs Playtest`, with capitals and a space. A lowercase `needs-playtest` label was deleted; do not recreate it.
- No `Co-Authored-By` lines or "Generated with" footers, in commits or PRs.
- **Headless server goes idle.** With nobody connected, `Master` sets `world.sleep_offline` once init finishes and the world stops ticking, so timers, sleeps and the round never advance. A headless test or soak run must set `Master.sleep_offline_after_initializations = FALSE` (as autowiki does).
