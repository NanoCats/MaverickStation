# Handoff log

Newest entry first. Add one at the end of every task, even a small one.

## 2026-12-30 bimbo-unified | One Bimbo implementation
Done: Started from bimbo-finale, which already holds bimbo-quirk (#89), fashion-armor-vest (#138), bimbo-extras (#129) and bimbo-shift-onset. Merged master. Ported what only lived on playtest: the restless mood after ten unmet minutes, the three MOD LustWish accessory modules, the worn ID HUD refresh after an overwrite, role-mapped LustWish Makeover looks (snapshot 74 fix) and capitalization kept through the accent (snapshot 104). Ported one like per line from the last #129 commit. Test file statics dropped, as on playtest.
Removed as duplicates: the playtest welcome box (finale's LustWish gift box checks the toy prefs), a second Cat Gloves entry, and playtest's copy of the onset sounds (same clips and credits as finale).
Checked: include order, grep lint and filedirs pass. No local BYOND, so CI is the compile and test check.
Not checked: in game.
Decisions: finale's tuning wins wherever it differs from playtest (quirk minimum 10, two minute console grace, no butterfingers, cosmetic title with the real job kept). The restless mood and the MOD modules stay; both only act with the ERP prefs on.
Waiting on: playtest. On playtest, take this branch's side for every Bimbo file when it is stacked.
Next: close the old Bimbo branches once merged (needs leadership's yes to delete).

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

## 2026-12-13 starting-id-in-pda ID card starts inside the PDA
Done: after a job spawns (roundstart and late join), the ID card moves into the person's PDA and the PDA is worn in the ID slot. It finds the PDA wherever the job put it (belt, pocket, hands or bag) and skips synth brain PDAs. No PDA, or a wallet already in the ID slot, leaves the card alone. If the PDA cannot be worn, the card goes back in the ID slot. Config switch `MAVERICK_ID_IN_PDA`, on by default.
Checked: unit test `starting_id_in_pda` covers a belt PDA, a PDA in the bag, a prisoner with no PDA, and a second run. Ticked file enforcement passes.
Not checked: not seen in game. Jobs that spawn odd PDAs (synth internal computers, loadout PDAs) only reasoned about.
Decisions: the card is put in quietly (no insert sound), so a full arrivals shuttle does not click at once. A PDA still in the bag is taken out and worn.
Waiting on: leadership playtest.
Next: the gear spawn location options she asked to fill out are a separate backlog item.

## 2026-12-13 gunset-lock-protean-hud (#128) and bimbo-extras (#129) run-1 playtest fixes outside AMAS
Done: #128: emags break the lock on every locking gun case, and wear plus a broken lock now show on examine from the shared guncase lock (the signature case copy of those lines is gone). The protean suit core reports a real cell state so the finer charge bar draws. #129, on top of #89: Makeover action (GAGS menu on any recolourable item in reach), pink onset glow, own confusion icon, Bimbo PDA theme with a heart background.
Checked: unit tests `guncase_lock` and `bimbo_extras` written; tgui built locally and the theme compiles. DM compile and tests left to CI (no BYOND in the container).
Not checked: nothing seen in game. The protean bar and the glow need eyes.
Decisions: emag works on signature cases too. The Bimbo theme is open to everyone like Bird and is applied automatically on the reality overwrite. Makeover starts from the item's current colours. Confusion sprite is a placeholder (generator in `tools/maverick_icons/bimbo_confused.py`).
Waiting on: leadership playtest in the next batch; #129 merges after #89.
Next: none planned.
## 2026-12-13 declutter-spawn (#137) Case choices also case held items and weapons
Done: with "Move job to case" or "Move job and quirk items to case", after the job spawns, whatever the job put in your hands and any gun or melee weapon on your belt slot, suit storage or pockets go in the job gear case. Bag contents stay. Air tanks, stuck items, the case itself and anything holding a pet stay put.
Checked: unit test job_case_held_and_weapons. Enforcement checks pass.
Not checked: in game, including how security feels starting with the sidearm cased.
Decisions: weapons inside a belt (a sec belt's baton) stay in the belt; only weapons worn directly in a slot move.
Next: none.
## 2026-12-13 declutter-spawn "Move job and quirk items to case"
Done: new loadout placement choice that works like "Move job to case" and also puts the items quirks hand out at spawn (surgical mask, pill bottles, pins, dog tags and so on) into the same job gear case. Prescription glasses and anything with a pet inside stay where the quirk puts them. Stacks on #117 (job-gear-case).
Checked: unit test declutter_quirk_items. CI is the compile check.
Not checked: a real roundstart and latejoin spawn with the choice picked.
Decisions: an extra choice in the existing dropdown rather than a separate toggle, so it needs no new preferences UI. Glasses for Nearsighted stay on the face.
Waiting on: #117 merging first, then leadership playtest.
Next: none.
## 2026-12-13 lone-op-respawn-fixes Run 4 fixes: nukie base atmos, held item runtime, respawn after round end, stale species config
Done: lazy templates (the nuke ops base) now set up turf air before the machines and mobs on them, and hold new atmos machines until the template is built, which stops the burst of null air runtimes when the base loads. Mobs that lose their AI controller no longer runtime in the held item element. Respawn says "Sorry, the round is over! Maybe next time." once the round has ended. Teshari, Vox, Shadekin and Cursekin are commented out of ROUNDSTART_RACES, since Angle Grinder cuts them.
Checked: unit tests `lazy_template_atmos_hold` and `protean_nukie_suit` pass in CI. The protean test equips the full lone op kit (minus uplink, implants and base load) and the suit comes out switched on, sealed, nukie skin, with the jetpack. So the run 4 suit failure did not reproduce in tests.
Not checked: a real protean lone op spawn in game. If the suit still fails there, suspect the post_equip steps or the old base load runtimes, not the suit absorb. The respawn refusal has no test.
Decisions: the config cleanup for MAVERICK_SPECIES_DISABLED lines that name cut species belongs on #88, so it is not here.
Waiting on: playtest. Whether a lone op should load the player's own character instead of TG's random body and name.
Next: none.
## 2026-12-13 run 5 follow-ups (#131, #129, #133) Protean nukie visor and pins, Makeover, holodeck runtime
Done: #131: set_up_parts() makes new suit parts, so modules that draw on parts (the nuke ops visor) are hooked to the new parts after every rebuild (module_overlay_rebind.dm). A protean taking in a suit pins the same modules again, including the suit's default pins (protean_modsuit_pins.dm). #129: the Makeover button recolors every GAGS item you carry in one press, no color menu, and paints a GAGS MODsuit. The reality overwrite turns every PDA you carry pink, not only ones registered to you. #133: the holodeck console's Destroy left the holodeck area a power list of one entry (list(7)), which is the areas.dm:550 "list index out of bounds"; the area gets a proper list again.
Checked: ticked file enforcement. Compile and tests in CI, including new asserts for the visor overlay and pins and a Makeover test.
Not checked: the visor in game. The holodeck cause is from reading the code; her log does not say which area ran it.
Decisions: Makeover palette is hot pink, white, LustWish pink, violet, soft pink (BIMBO_MAKEOVER_PALETTE). The overwrite only imprints carried PDAs that are blank or already hers.
Waiting on: playtest.
## 2026-12-13 run5-fixes Boot screen percentage, respawn grace period, build version
Done: the boot screen throws out bad startup times from the progress cache (a startup past midnight saved negative times, so it showed 59971% and -611566%) and never shows under 0% or over 100%. RESPAWN_GRACE_PERIOD is 0 in bubbers_config.txt, so the respawn timer applies from the start of the round. New MAVERICK_VERSION define with the short commit, shown in the Status tab ("Build:") and in the corner of the lobby desktop.
Checked: JS syntax with node --check, ticked file enforcement. Compile and tests in CI.
Not checked: how the build tag looks on the desktop in game. The poisoned cache theory is from the numbers, not from her cache file.
Decisions: version follows Minecraft Java (leadership, 2026-12-13): year.drop.hotfix, playtest builds are snapshots of the next drop. Starts at 26.1-snapshot-6, since run 6 is the next build. Grace period off rather than shortened.
Waiting on: playtest.
Next: bump the snapshot number in MAVERICK_VERSION on the playtest branch for each new build, set it to 26.1 when the batch merges, and say the number in the ready message.
## 2026-12-13 admin-rejoin-character Admins can late join again as a played character
Done: with ALLOW_RESPAWN 2, an admin who picks a character they already played this round gets a Yes/No prompt to use their permissions and join as them anyway, like the respawn wait bypass. The join is logged with log_admin. Players without admin rights get the upstream refusal as before.
Checked: ticked file enforcement. Compile in CI.
Not checked: no unit test (the prompt is a tgui alert). Not seen in game.
Decisions: R_ADMIN is the right needed, matching the respawn wait bypass.
## 2026-12-13 copy-status-panel Copy Status verb
Done: OOC verb "Copy Status" opens a window with the Status tab as plain text in a read-only box, so it can be selected and copied without the panel's refresh clearing the selection.
Checked: unit test copy_status_text covers link labels and same_line joins. CI is the compile check.
Not checked: the window in game.
Decisions: a verb in the OOC tab instead of a button inside the stat panel, which would need statbrowser JS edits to an upstream file.
## 2026-12-13 loadout-hazard-jumpsuit Engineer's hazard jumpsuit in the loadout
Done: new loadout uniform "Engineer's Hazard Jumpsuit", open to every job, in `modular_~maverick/code/modules/loadout/categories/uniforms.dm`.
Checked: unit test loadout_hazard_jumpsuit (entry exists, no job lock). Enforcement checks pass.
Not checked: in game.
Decisions: no job lock, following the rule that anything harmless goes in the loadout.
## 2026-12-13 pride-pin-preset Pride pin keeps the flag picked in the loadout
Done: the pin now has one reskin component, using the downstream flag set (the one that matches its sprites), reusable, and the loadout entry points at the same set. Before, two sets folded into one single use component that the loadout's pick could not find.
Checked: unit test pride_pin_preset (pin attached to a jumpsuit, loadout pick "Lesbian Pride", pin and its jumpsuit overlay show pride_lesbian, the pin can still be reskinned). Enforcement checks pass.
Not checked: in game. The cause is from reading the code, not from her log, so it needs her eyes.
Decisions: the downstream "Man-Loving-Man / Gay Pride" flag is renamed "Gay Pride" to match the base game name, so saved picks still find it.
## 2026-12-14 no-tg-admins Drop the inherited /tg/station admin list
Done: `config/admins.txt` keeps its format header and lists no admins. The 147 /tg/station admins inherited from upstream are gone. `admin_ranks.txt` is unchanged: it defines ranks, not people. SQL admin loading is off, so there is no database list to clean.
Checked: no other config file lists admins. The host still gets full rights from ENABLE_LOCALHOST_RANK.
Not checked: the permissions panel in game.
Decisions: did not add leadership's own ckey, because localhost already covers her.
## 2026-12-14 relocate-airs-null No null.air runtimes when exploded atmos parts release gas
Done: two one-line `MAVERICK EDIT`s. `relocate_airs()` on atmos components (components_base.dm) and on machine gas connectors (machine_connector.dm) now let their gas out into the room when the pipenet was already torn down, instead of reading `.air` from a null pipenet. That happened after explosions, when neighbouring pipes go first.
Checked: unit test `relocate_airs_torn_pipenet` gives a pump a neighbour with no pipenet and checks the gas reaches the room. Ticked file enforcement passes.
Not checked: the fix has not been seen in game after an engine explosion.
Decisions: an upstream edit instead of an override, because the fix is one condition inside a longer proc.
## 2026-12-14 startup-warnings Quiet two false startup warnings
Done: the "No /obj/docking_port/mobile/arrivals placed on the map!" mapping warning no longer fires when the Interlink arrivals relay (`/obj/docking_port/mobile/arrivals_skyrat`) exists, which is how every map here handles arrivals. `config/maps.txt` comments out `eventmap`, an upstream server-only map that this repo does not ship.
Checked: no station map places the stock arrivals port, so the warning fired on every map, not only Delta. SSshuttle initializes after SSatoms, so the relay is registered before the check.
Not checked: the server startup log in game.
Decisions: both are `MAVERICK EDIT`s in upstream files (one line each).
## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
