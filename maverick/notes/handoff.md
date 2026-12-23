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

## 2026-12-14 startup-warnings Quiet two false startup warnings
Done: the "No /obj/docking_port/mobile/arrivals placed on the map!" mapping warning no longer fires when the Interlink arrivals relay (`/obj/docking_port/mobile/arrivals_skyrat`) exists, which is how every map here handles arrivals. `config/maps.txt` comments out `eventmap`, an upstream server-only map that this repo does not ship.
Checked: no station map places the stock arrivals port, so the warning fired on every map, not only Delta. SSshuttle initializes after SSatoms, so the relay is registered before the check.
Not checked: the server startup log in game.
Decisions: both are `MAVERICK EDIT`s in upstream files (one line each).
## 2026-12-14 relocate-airs-null No null.air runtimes when exploded atmos parts release gas
Done: two one-line `MAVERICK EDIT`s. `relocate_airs()` on atmos components (components_base.dm) and on machine gas connectors (machine_connector.dm) now let their gas out into the room when the pipenet was already torn down, instead of reading `.air` from a null pipenet. That happened after explosions, when neighbouring pipes go first.
Checked: unit test `relocate_airs_torn_pipenet` gives a pump a neighbour with no pipenet and checks the gas reaches the room. Ticked file enforcement passes.
Not checked: the fix has not been seen in game after an engine explosion.
Decisions: an upstream edit instead of an override, because the fix is one condition inside a longer proc.
Waiting on: leadership playtest.
Next: none.
## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
