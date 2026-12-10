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

## 2026-12-10 ammo-colour-survey (#83) Ammunition colour inventory
Done: scoped conflicts to handled containers and kept loose casings, internal magazines, and abstract or inactive types marked out of scope in the inventory. Used body swatches for 71 ammo or shell boxes without a band or isolated mark. Listed the calibres covered by each colour group.
Checked: 610 inventory rows, including 13 historical R10 types. Verified 57 colour groups, 27 sheets, and a byte-for-byte rerun. The four 10mm box variants share the same red 10mmbox state on this branch.
Not checked: in-game rendering and unresolved definitions or markings listed in the report. 133 handled containers lack a recorded colour.
Decisions: used the most frequent visible body shade for boxes that lack an identified band or print. Retained the earlier Bubberstation sprite for the six full R10 loaders.
Waiting on: leadership review of the survey.
Next: leadership chooses the ammo colour code.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
