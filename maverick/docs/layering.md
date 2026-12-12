# Layering and load order

MaverickStation sits at the end of a chain of forks: /tg/station, then Skyrat, then Bubberstation, then Maverick. Each fork keeps most of its own code in its own folder, so upstream syncs stay simple.

## Where each layer lives

| Layer | Code | Defines | Edit marker in shared files |
|-------|------|---------|-----------------------------|
| /tg/station | `code/`, `interface/`, `tgui/`, `_maps/` | `code/__DEFINES/` | none |
| Skyrat | `modular_skyrat/master_files/` (changes to TG files), `modular_skyrat/modules/<feature>/` (about 200 features) | `code/__DEFINES/~skyrat_defines/` | `// SKYRAT EDIT` |
| Bubber | `modular_zubbers/code/` (TG-style paths), `modular_zubbers/modules/` (older layout), `modular_zubbers/master_files/`, `modular_zubbers/maps/` | `code/__DEFINES/~~bubber_defines/`, `modular_zubbers/code/__DEFINES/` | `// BUBBER EDIT` |
| Maverick | `modular_~maverick/code/` (TG-style paths) | `code/__DEFINES/~~~maverick_defines/` | `// MAVERICK EDIT` |

Other top-level folders you can mostly ignore: `skyrat/` (Skyrat tools), `bubber_archive/` (old Bubber maps), `goon/` (Goonstation sounds under their own licence), `lua/`.

About 500 files in `code/` carry SKYRAT EDIT markers and about 500 carry BUBBER EDIT markers. So the TG file you are reading is often not plain TG.

## Load order

`tgstation.dme` includes every file in this order: `code/` (defines first, then helpers, globals, controllers, datums, game, modules), `interface/`, `modular_skyrat/`, `modular_zubbers/`, and last `modular_~maverick/`. Inside each folder the includes are sorted by path.

The `~` is what puts Maverick last: `~` sorts after letters. The define folders use the same trick (`~skyrat`, `~~bubber`, `~~~maverick`), so Maverick defines load after the other defines but before any code that uses them.

Why it matters: DM merges every definition of a type. When two files set the same var or define the same proc on the same type, the one included later wins. Maverick loads last, so a Maverick var override or proc override beats TG, Skyrat and Bubber. See [overrides.md](overrides.md) for the recipes.

## Finding the definition that wins

A type can be defined in several files across all four layers.

1. Search all layers: `grep -rn "^/obj/item/foo\b" code modular_skyrat modular_zubbers modular_~maverick`
2. For a proc, search for the proc name too: `grep -rn "/obj/item/foo/proc/bar\|/obj/item/foo/bar(" ...`
3. The hit with the highest line number in `tgstation.dme` loads last and wins: `grep -nF 'path\to\file.dm' tgstation.dme` (the `.dme` uses backslashes)
4. Check `parent_type`. A type with `parent_type` set inherits from that parent, not from the path it is written under.

## Files cut from the build (Operation Angle Grinder)

On the `playtest` branch (PR #87, branch `angle-grinder`), whole upstream features are cut by removing their includes from `tgstation.dme`. Nothing is deleted from disk.

- The list of cut files: `maverick/angle_grinder.txt` (one glob per line).
- `python3 tools/maverick/angle_grinder.py` removes matching includes. Run it after an upstream sync. `--check` only reports.
- `tools/ticked_file_enforcement/ticked_file_enforcement.py` reads the same list (a MAVERICK EDIT), so CI fails if a cut file comes back and does not complain that it is missing.

A file on disk is not proof that it compiles. Check that it is included in `tgstation.dme` before you read it as live code.

## Non-DM parts

- **Defines** go in `code/__DEFINES/~~~maverick_defines/`, one file per feature. A define used by one file only goes at the top of that file and is `#undef`'d at the bottom.
- **Unit tests** go in `code/modules/unit_tests/~maverick/` and are included from `code/modules/unit_tests/_unit_tests.dm`, inside the `MAVERICK EDIT` block. Not from `tgstation.dme`.
- **Icons and sounds** go in `modular_~maverick/icons/` and `modular_~maverick/sound/`.
- **GAGS configs** (JSON) go in a `json_configs` folder, today `modular_~maverick/code/datums/greyscale/json_configs/`. GAGS reads them from disk at runtime. `modular_~maverick/tools/deploy_maverick.sh` copies every `json_configs` folder and the icons folder next to the build. Bubber's `modular_zubbers/tools/deploy_bubber.sh` calls it, and `tools/deploy.sh` calls that.
- **tgui** has no modular folder. New interfaces go straight into `tgui/packages/tgui/interfaces/`. Edits to upstream `.tsx` files carry `// MAVERICK EDIT` comments.
- **Maps**: avoid `.dmm` edits, because syncs overwrite them. Bubber's automapper loads extra rooms from templates listed in `_maps/bubber/automapper/automapper_config.toml`; Maverick can switch templates off (see [config.md](config.md)).
- **Config**: `config/maverick/` (see [config.md](config.md)).
- **Maverick records**: `maverick/` holds the veto ledger, disabled workflows, notes and these docs.
