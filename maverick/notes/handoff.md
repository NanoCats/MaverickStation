# Handoff log

Newest entry first. Add one at the end of every task, even a small one.

## 2026-12-21 bimbo-finale | Pink Reality Overwrite prompt
Done: Applied the pink chat style to the full wake-up prompt, including job, access, pay and both ending variants.
Checked: BYOND 516.1689 with CBT and UNIT_TESTS under QEMU. Zero errors, four warnings. All 31 focused Bimbo tests passed on runtimestation_minimal. Map icons unchanged.
Not checked: Rendering on a live client, BYOND 1693 on this branch or an integrated playtest build.
Decisions: Kept the dialogue unchanged for editorial review. The 1693 startup fix remains separate.
Waiting on: Check both wake-up prompts in chat.
Next: Review the dialogue export.

## 2026-12-20 bimbo-finale | One Reality Overwrite per Hardcore shift
Done: Reworked the onset, speech, everyday interactions, permanent identity and mood. Added preference checks at selection and spawn, filtered nearby cues, kept records and protective gear, removed the jingle and stopped recurring attacks. Added tests for speech, records, consoles, preferences, size limits, perks and gear.
Checked: BYOND 516.1689 under QEMU with CBT and UNIT_TESTS, 0 errors and 4 existing warnings. All 31 focused Bimbo tests passed on runtimestation_minimal. Local DME only for focus. Retried after an intermittent Rust worker startup failure. Include order and whitespace passed. Map icons unchanged.
Not checked: Live clients, TGUI build, full unrelated suite or integrated playtest build.
Decisions: Normal starts at 10 by default. Hardcore begins after 10 to 120 seconds, then ramps for 54 seconds. The peak is implied. The title is cosmetic and the actual job stays. Rift protection only applies to examining a spent influence. The four OpenNSFW cues retain their CC BY-NC 4.0 attribution.
Waiting on: Director playtest with a CE, two observers with opposite preferences and a spare ID.
Next: Verify one wake-up, sound range, clothing, ID access after replacement, console reopening, long papers, death and revival mid-onset, and a subsequent body swap. Compare ordinary intensity 10 and 100. Keep separate from AMAS.

## 2026-12-19 bimbo-finale | The ID booth jingle
Done: Joined bimbo-shift-onset and bimbo-extras. The two-note warning returns before blackout. Waking resolves it into a memory of the ID booth. Two alternate samples for each growth stage play only on actual growth. Tightened speech around destinations, refusals, acronyms and repeated fillers.
Checked: BYOND 516.1689 under QEMU with CBT and UNIT_TESTS, zero errors and four existing warnings. All 27 focused Bimbo tests passed twice on runtimestation_minimal, including the final build with OpenNSFW audio. Focus was in a temporary DME only. Map icons unchanged. Include order passed.
Not checked: Live client timing, levels, inventory placement with real preferences, full unrelated suite or combined playtest build.
Decisions: Added cues have four-tile range and respect walls. The four excerpts are CC BY-NC 4.0. Keep modular_~maverick/sound/bimbo/CREDITS.md with them. The original chimes follow the default asset license.
Waiting on: Play a normal and a Hardcore character with Cat Gloves. Check the gift once with eligible preferences and once without. Compare sound beside the character and behind a wall. Check speech before and after the one-minute change and verify ID access.
Next: Integrate bimbo-finale as a whole. It includes both WIP tips. Keep the temporary test focus out of the game.

## 2026-12-19 bimbo-shift-onset (#129 follow-up) Two first days
Done: Based on bimbo-extras at 9f6573ce. Delay the Hardcore quirk until the first shiver. Speech, reading and action speed progress with the twelve stages. Pause random life-tick distractions during onset. Tie the original job, ID photo and new memories together. Keep permanent trauma and component together through chemical recovery.
Checked: BYOND 516.1689 under QEMU with CBT and UNIT_TESTS, zero errors and four baseline warnings. All 25 Bimbo tests passed on runtimestation_minimal. Test focus was in a local DME only. Include order and diff checks passed. No map icon changes.
Not checked: live client, full unrelated suite or pacing at normal speed. Local build used ace-builds 1.43.3 for missing TGUI editor dependencies, with no package edits.
Decisions: ordinary Bliss keeps its curve. An overwrite with bonus intensity offsets 80% of visible negative mood, permanent 95%, excluding fashion. The full smite shares the new prose. Only Hardcore ramps intensity.
Waiting on: playtest the first minute with a job and custom lipstick. Check first-person text against an observer, then check reading, access, mood and an ordinary quirk spawn.
Next: review against bimbo-extras before integration.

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

## 2026-12-16 bimbo-extras (#129), amas-synth-compat (#145), nifsoft-no-nif Playtest notes from Dec 15
Done: the Bimbo smite now plays the twelve stage onset like roundstart (Max Intensity Only stays instant). The bimbo ray passes glass and grilles like a laser. LustWish blue is now matched slot for slot to the black-teal stripper outfit (BIMBO_LUSTWISH_BLUE_PALETTE). On #145: automatons lose the android overdose immunity, which is why succubus milk and bimbonium never overdosed an AMAS body; their breasts and butt no longer use the skin tone sprites (the odd colors after a Bimbo overwrite); grown parts are copied into the species parts list so examine shows the size line. On nifsoft-no-nif: buying a NIFSoft without a NIF says so instead of runtiming.
Checked: unit tests bimbo_smite_onset, bimbo_ray_and_blue, bimbonium_overdose_overwrite, amas_synth_compat. Enforcement checks pass. CI is the compile check.
Not checked: in game.
Decisions: the smite onset skips the blonde hair step, same as the roundstart onset. Automatons keep their AMAS consent list, so bimbonium on a clientless unit still needs bimbofication on that list.
Waiting on: leadership playtest.
Next: none.
## 2026-12-13 bimbo-extras (#129) Overwrite keeps worn LustWish wear
Done: GLOB.bimbo_lustwish_stock lists everything wearable the LustWish sells (subtypes count). is_thematic_piece keeps those on, so a LustWish collar, gloves, mittens and the rest survive the reality overwrite. The old icon path check missed them because collars and mittens use TG or GAGS icons.
Checked: unit test bimbo_keeps_lustwish_wear (kink collar, choker, mittens, flower collar kept; worn collar and mittens survive reality_overwrite). Enforcement checks pass.
Not checked: in game.
Decisions: the list is hand copied from the LustWish stock lists; new stock upstream needs adding by hand.
Waiting on: leadership playtest.
Next: none.
## 2026-12-13 bimbo-extras (#129) Armor vests turn into the fashion vest
Done: `bimbo_fashion_vest_swap()` in bimbo_body.dm. When bimbofication reaches the suit slot, or the wearer presses Makeover, a worn armor vest becomes the fashion armor vest with the old vest's armor values and suit storage list; the suit storage item is put back and anything inside the old vest drops. The fashion vest is on the bimbo-coded list, so later wardrobe passes keep it. Branch now includes fashion-armor-vest (#138).
Checked: unit test bimbo_fashion_vest_swap (swap happens, armor matches, old vest gone, suit storage item stays, no second swap). Enforcement checks pass. CI is the compile check.
Not checked: in game.
Decisions: any armor vest subtype counts, including security's alt vests; NODROP and indestructible vests are left alone.
Waiting on: leadership playtest.
Next: none.
## 2026-12-13 bimbo-extras (#129) Makeover schemes, announcement speech, attraction
Done: Makeover asks for a color scheme first (Barbie, LustWish, LustWish blue, Pink and Black, Pastel). Bimbo speech moved from COMSIG_MOB_SAY to COMSIG_LIVING_TREAT_MESSAGE, so console and request announcements come out bimbo, like slurring. The walk-toward compulsion skips monkeys and follows the holder's attraction pref against the target's shown gender (display_gender pref, else body gender).
Checked: unit tests bimbo_makeover_schemes, bimbo_attraction and bimbo_announcement_speech. No local compiler, so CI is the compile check.
Not checked: none of it seen in game yet.
Decisions: attraction mapping: Straight = other binary gender, Gay = same, Lesbian = women and nonbinary, Skoliosexual = nonbinary only, Asexual/Aromantic/Aro-Ace = mirrors only, the rest = anyone. LustWish blue, Pink and Black and Pastel palettes are my picks.
Waiting on: leadership playtest.
Next: none.
## 2026-12-13 fashion-armor-vest Recolourable armor vest
Done: `/obj/item/clothing/suit/armor/vest/fashion`, the stock slim vest rebuilt as GAGS: colour 1 plates, colour 2 straps and seams, black outline fixed. Same armor as the stock vest. Not in the loadout: leadership wants it to come only from a bimbo's worn armor vest (bimbofication or Makeover), which the bimbo PR handles. Layers come from `tools/maverick_icons/fashion_vest.py`; the map preview sheet is rendered at the default colours and the type sets NO_NEW_GAGS_PREVIEW_1, so no map icon regeneration is needed.
Checked: unit test fashion_vest (armor matches, two colours on both configs, can be worn). Rendered the layers in three palettes and looked at them.
Not checked: in game look, digitigrade and taur bodies.
Decisions: default colours are LustWish pink on charcoal.
Waiting on: leadership playtest.
Next: none. The bimbo PR (#129) adds it to the bimbo-coded list and does the swap.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
