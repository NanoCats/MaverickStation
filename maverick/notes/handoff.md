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

## 2026-12-13 declutter-spawn (#137) Case choices also case held items and weapons
Done: with "Move job to case" or "Move job and quirk items to case", after the job spawns, whatever the job put in your hands and any gun or melee weapon on your belt slot, suit storage or pockets go in the job gear case. Bag contents stay. Air tanks, stuck items, the case itself and anything holding a pet stay put.
Checked: unit test job_case_held_and_weapons. Enforcement checks pass.
Not checked: in game, including how security feels starting with the sidearm cased.
Decisions: weapons inside a belt (a sec belt's baton) stay in the belt; only weapons worn directly in a slot move.
Waiting on: leadership playtest.
Next: none.
## 2026-12-13 declutter-spawn "Move job and quirk items to case"
Done: new loadout placement choice that works like "Move job to case" and also puts the items quirks hand out at spawn (surgical mask, pill bottles, pins, dog tags and so on) into the same job gear case. Prescription glasses and anything with a pet inside stay where the quirk puts them. Stacks on #117 (job-gear-case).
Checked: unit test declutter_quirk_items. CI is the compile check.
Not checked: a real roundstart and latejoin spawn with the choice picked.
Decisions: an extra choice in the existing dropdown rather than a separate toggle, so it needs no new preferences UI. Glasses for Nearsighted stay on the face.
Waiting on: #117 merging first, then leadership playtest.
Next: none.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
