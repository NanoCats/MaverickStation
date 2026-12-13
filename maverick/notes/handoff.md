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

## 2026-12-13 fashion-armor-vest Recolourable armor vest
Done: `/obj/item/clothing/suit/armor/vest/fashion`, the stock slim vest rebuilt as GAGS: colour 1 plates, colour 2 straps and seams, black outline fixed. Same armor as the stock vest. Loadout entry for security jobs. Layers come from `tools/maverick_icons/fashion_vest.py`; the map preview sheet is rendered at the default colours and the type sets NO_NEW_GAGS_PREVIEW_1, so no map icon regeneration is needed.
Checked: unit test fashion_vest (armor matches, two colours on both configs, can be worn). Rendered the layers in three palettes and looked at them.
Not checked: in game look, digitigrade and taur bodies.
Decisions: loadout locked to security roles, following the rule that dedicated armor vests are access restricted. Default colours are LustWish pink on charcoal.
Waiting on: leadership playtest and a call on who can take it in loadout.
Next: once the bimbo PRs merge, add it to the bimbo-coded outfit list.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
