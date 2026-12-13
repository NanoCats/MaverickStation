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

## 2026-12-13 admin-rejoin-character Admins can late join again as a played character
Done: with ALLOW_RESPAWN 2, an admin who picks a character they already played this round gets a Yes/No prompt to use their permissions and join as them anyway, like the respawn wait bypass. The join is logged with log_admin. Players without admin rights get the upstream refusal as before.
Checked: ticked file enforcement. Compile in CI.
Not checked: no unit test (the prompt is a tgui alert). Not seen in game.
Decisions: R_ADMIN is the right needed, matching the respawn wait bypass.
Waiting on: leadership playtest.
Next: none.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
