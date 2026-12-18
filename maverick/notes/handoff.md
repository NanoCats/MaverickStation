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

## 2026-12-18 claude/project-thread-41r586 (#172) Simple bots finish their jobs
Done: repairbot search uses one reachability map per search (nearest first, path budget scales with radius). Medibots skip MOB_ROBOTIC patients. Securitron chase switches to JPS when basic_avoidance stalls, drops the suspect when JPS has no path. Projectiles pass over small bots unless aimed at them (ED-209 and MULEbots excluded). Pingsky personality chip at the exosuit fab (Robotics node). Bot diagnostics on examine (diag HUD, silicons, ghosts). All in modular_~maverick/code/modules/mob/living/basic/bots/.
Checked: dreamchecker clean, with and without UNIT_TESTS (the UNIT_TESTS run shows 4 unrelated upstream warnings). Include order checked. New unit tests: medibot_skips_synthetic_patients, projectiles_pass_over_small_bots, bot_search_reachability. Not compiled with BYOND locally.
Not checked: anything in game. The secbot chase change has no unit test.
Decisions: Pingsky's 252 hits in Snapshot 25 were AI satellite turrets tasering a stoat; Pingsky is stationary by design. Leadership chose "shots pass over small bots". The chip refuses emagged securitrons and subtypes.
Waiting on: playtest. Weldn'Fix sprite pick (options in maverick/previews/weldnfix-options.png in the project files).
Next: Weldn'Fix (code ready in the project files under maverick/weldnfix-tools/stash) joins this PR once the sprite is picked. Compatibility review of cleanbot, firebot, hygienebot, honkbot is still open.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
