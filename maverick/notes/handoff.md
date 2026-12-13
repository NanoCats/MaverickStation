# Handoff log

Newest entry first. Add one at the end of every task, even a small one.

## Format

```
## YYYY-MM-DD <branch or PR> <one line summary>
Done: what changed, in a few lines.
Checked: what you built, tested or measured, with results.
Not checked: what you could not verify.
Decisions: choices you made without asking, so leadership can reverse them.
Waiting on: what leadership needs to answer or test.
Next: the next step, if there is one.
```

## 2026-12-13 run 5 follow-ups (#131, #129, #133) Protean nukie visor and pins, Makeover, holodeck runtime
Done: #131: set_up_parts() makes new suit parts, so modules that draw on parts (the nuke ops visor) are hooked to the new parts after every rebuild (module_overlay_rebind.dm). A protean taking in a suit pins the same modules again, including the suit's default pins (protean_modsuit_pins.dm). #129: the Makeover button recolors every GAGS item you carry in one press, no color menu, and paints a GAGS MODsuit. The reality overwrite turns every PDA you carry pink, not only ones registered to you. #133: the holodeck console's Destroy left the holodeck area a power list of one entry (list(7)), which is the areas.dm:550 "list index out of bounds"; the area gets a proper list again.
Checked: ticked file enforcement. Compile and tests in CI, including new asserts for the visor overlay and pins and a Makeover test.
Not checked: the visor in game. The holodeck cause is from reading the code; her log does not say which area ran it.
Decisions: Makeover palette is hot pink, white, LustWish pink, violet, soft pink (BIMBO_MAKEOVER_PALETTE). The overwrite only imprints carried PDAs that are blank or already hers.
Waiting on: playtest.
Next: none.

## 2026-12-13 run5-fixes Boot screen percentage, respawn grace period, build version
Done: the boot screen throws out bad startup times from the progress cache (a startup past midnight saved negative times, so it showed 59971% and -611566%) and never shows under 0% or over 100%. RESPAWN_GRACE_PERIOD is 0 in bubbers_config.txt, so the respawn timer applies from the start of the round. New MAVERICK_VERSION define with the short commit, shown in the Status tab ("Build:") and in the corner of the lobby desktop.
Checked: JS syntax with node --check, ticked file enforcement. Compile and tests in CI.
Not checked: how the build tag looks on the desktop in game. The poisoned cache theory is from the numbers, not from her cache file.
Decisions: version follows Minecraft Java (leadership, 2026-12-13): year.drop.hotfix, playtest builds are snapshots of the next drop. Starts at 26.1-snapshot-6, since run 6 is the next build. Grace period off rather than shortened.
Waiting on: playtest.
Next: bump the snapshot number in MAVERICK_VERSION on the playtest branch for each new build, set it to 26.1 when the batch merges, and say the number in the ready message.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
