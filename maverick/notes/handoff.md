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

## 2026-12-13 starting-id-in-pda ID card starts inside the PDA
Done: after a job spawns (roundstart and late join), the ID card moves into the person's PDA and the PDA is worn in the ID slot. It finds the PDA wherever the job put it (belt, pocket, hands or bag) and skips synth brain PDAs. No PDA, or a wallet already in the ID slot, leaves the card alone. If the PDA cannot be worn, the card goes back in the ID slot. Config switch `MAVERICK_ID_IN_PDA`, on by default.
Checked: unit test `starting_id_in_pda` covers a belt PDA, a PDA in the bag, a prisoner with no PDA, and a second run. Ticked file enforcement passes.
Not checked: not seen in game. Jobs that spawn odd PDAs (synth internal computers, loadout PDAs) only reasoned about.
Decisions: the card is put in quietly (no insert sound), so a full arrivals shuttle does not click at once. A PDA still in the bag is taken out and worn.
Waiting on: leadership playtest.
Next: the gear spawn location options she asked to fill out are a separate backlog item.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
