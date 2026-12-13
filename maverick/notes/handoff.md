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

## 2026-12-13 storyteller-untether Storyteller vote ignores player count
Done: `modular_~maverick/code/modules/storyteller/untether_population.dm` clears every storyteller's population_min and population_max before the vote builds its list, so every votable storyteller is offered at any population.
Checked: unit test `storyteller_untether` gives Gamer an impossible population window and checks that every votable storyteller is offered and no admin-only one is. Ticked file enforcement passes.
Not checked: the vote has not been seen in game.
Decisions: Extended and Enemy Within stay admin-only (votable = FALSE). The no-repeat rule on last round's storyteller type stays. No config toggle.
Waiting on: leadership playtest and any answer on Extended and Enemy Within.
Next: none.
## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
