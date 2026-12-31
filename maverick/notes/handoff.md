# Handoff log

Newest entry first. Add one at the end of every task, even a small one.

## 2026-12-31 claude/project-thread-pv1ml4 (PR #196) Snapshot 182, Latexified quirk and latex expansion
Done: Neutral quirk "Latexified" (leadership's description word for word) starts the holder sealed, gear included, with no spread and no chat or sounds (start_sealed). Latex now grows existing breasts, butt and penis to N cup (14), 3 and 21 (where the large penis sprite starts on both shapes) with the usual size prefs, never shrinking. A covered face reads "Unknown (as Name)" beside a worn ID. Sealed bodies get TRAIT_NOBREATH. Same commit on PR #196.
Checked: All 11 latex tests pass in CI on project/latex-review-ci, including the new latexified_quirk.
Not checked: Live round.
Decisions: Named the quirk "Latexified". Taking it counts as the Object transformation opt-in; size growth still follows the enlargement prefs. Testicles keep their small +1 growth. Safe Word still clears the coating; the quirk stays.
Waiting on: Playtest.
Next: None.

## 2026-12-31 claude/project-thread-pv1ml4 (PR #196) Snapshot 153, Liquid Latex: carried items and the gag
Done: From the snapshot 145 boss rush notes. Items exposed with the wearer now show the latex tint on their own sprites (hands, inventory) while carried; it comes off when they leave the wearer and returns when they come back. Worn and held copies on the body were already coated. The gag keeps its line over accents that hook treat_message (bimbo speech, stutter and so on): the gag handler moves itself last before treat_message runs. Only lines spoken that tick, so a typed console announcement is left alone. Same commit on PR #196.
Checked: New asserts in liquid_latex_equipment and a new liquid_latex_accent test. CI on project/latex-review-ci.
Not checked: Live round.
Decisions: Read "items you are carrying" as the items' own sprites, since the worn copies already coat.
Waiting on: Playtest.
Next: None.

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

## 2026-12-18 claude/project-thread-41r586 (#172) Simple bots finish their jobs
Done: repairbot search uses one reachability map per search (nearest first, path budget scales with radius). Medibots skip MOB_ROBOTIC patients. Securitron chase switches to JPS when basic_avoidance stalls, drops the suspect when JPS has no path. Projectiles pass over small bots unless aimed at them (ED-209 and MULEbots excluded). Pingsky personality chip at the exosuit fab (Robotics node). Bot diagnostics on examine (diag HUD, silicons, ghosts). All in modular_~maverick/code/modules/mob/living/basic/bots/.
Checked: dreamchecker clean, with and without UNIT_TESTS (the UNIT_TESTS run shows 4 unrelated upstream warnings). Include order checked. New unit tests: medibot_skips_synthetic_patients, projectiles_pass_over_small_bots, bot_search_reachability. Not compiled with BYOND locally.
Not checked: anything in game. The secbot chase change has no unit test.
Decisions: Pingsky's 252 hits in Snapshot 25 were AI satellite turrets tasering a stoat; Pingsky is stationary by design. Leadership chose "shots pass over small bots". The chip refuses emagged securitrons and subtypes.
Waiting on: playtest. Weldn'Fix sprite pick (options in maverick/previews/weldnfix-options.png in the project files).
Next: Weldn'Fix (code ready in the project files under maverick/weldnfix-tools/stash) joins this PR once the sprite is picked. Compatibility review of cleanbot, firebot, hygienebot, honkbot is still open.
## 2026-12-13 starting-id-in-pda ID card starts inside the PDA
Done: after a job spawns (roundstart and late join), the ID card moves into the person's PDA and the PDA is worn in the ID slot. It finds the PDA wherever the job put it (belt, pocket, hands or bag) and skips synth brain PDAs. No PDA, or a wallet already in the ID slot, leaves the card alone. If the PDA cannot be worn, the card goes back in the ID slot. Config switch `MAVERICK_ID_IN_PDA`, on by default.
Checked: unit test `starting_id_in_pda` covers a belt PDA, a PDA in the bag, a prisoner with no PDA, and a second run. Ticked file enforcement passes.
Not checked: not seen in game. Jobs that spawn odd PDAs (synth internal computers, loadout PDAs) only reasoned about.
Decisions: the card is put in quietly (no insert sound), so a full arrivals shuttle does not click at once. A PDA still in the bag is taken out and worn.
Waiting on: leadership playtest.
Next: the gear spawn location options she asked to fill out are a separate backlog item.
## 2026-12-29 playtest Snapshot 128 Boss Rush and XR-0
Done: Boss Rush sends sorted names and reads checkbox pairs or a single native selection. XR-0 gets ion in the radial, standard security vest storage, two-second loaded swaps and hum volume 9.
Checked: 516.1694 normal compile clean. Isolated checkbox parser passed multi-select, duplicate, unknown, native and cancel cases. Both boss_rush_roster and boss_rush_cycle passed. Overall local minimal run failed with 754 runtimes after staging omitted GAGS configs. Do not copy icons from this run.
Not checked: Live menu, vest, sound and combat. Wizard field findings are with leadership for the OPFOR branch.
Decisions: Snapshot 128 blocks swaps while printing to prevent overlapping timers. For PR #183 take 509e70e4b99 only. Its d45cad1497c already handles mid-print takeover, so omit temporary guard 4ea2ca4b0b2.
Waiting on: Live playtest.
Next: Confirm a two-boss selection and XR-0 loaded swap to Iconoclast or ion, then verify the full post-shot print delay.

## 2026-12-29 claude/project-thread-pv1ml4 (PR #196) Snapshot 127, Liquid Latex review fixes
Done: Reviewed Codex's Liquid Latex (snapshots 99 to 117). The latex Safe Word is now a proc verb given only to coated non-human bodies, logged like the human one; the old /mob/living/Initialize override that edited every living mob's verbs is gone. No stamina drain on a dead wearer. Coated layers hide inside Skyrat's kinky sleeping bag like the originals do. Growth caps are latex's own defines (LIQUID_LATEX_*), same values, so latex no longer needs the Bimbo quirk. Opened PR #196 (branch latex-and-cube) with Liquid Latex and The Cube on top of master, labelled Needs Playtest.
Checked: All latex and Cube unit tests pass in CI, including the new liquid_latex_sleepbag. Full suite on runtimestation_minimal fails only amas_pve_wizard_loadouts, which comes from the wizard work.
Not checked: Live round with the fixes.
Decisions: Latex stays unwashable and drinking still coats worn gear (leadership, Dec 29).
Waiting on: Playtest of PR #196 before merge.
Next: None.

## 2026-12-29 claude/project-thread-g8uq73 (CI mirror project/amas-wave-ci) Snapshot 81 notes, second wave
Done: MULE door rung tries the goal room and the department's delivery areas before any department door (mule_custom_door_drop). Shield satellites pick a tow spot that covers the most uncovered hull, 3+ tiles from any airlock (amas_shield_cover_spot); watched, the engineer throws the satellite along a clear line and switches it on where it lands (shove_out). Miners prefer the legion over its brood; the materials watchdog allows up to 2 more miners while miners are down on a mining level. Engineering deploys flatpacked flatpackers or autolathes (deploy_flatpack, SSamas.flatpacks); storage_autolathe also accepts the engineering techfab in place of the RCF. fit_supply_lane is continuous and moves straight to the next missing piece. Engineers and atmos techs answer vines with lit welders (vine_welder).
Checked: AMAS, storyteller, smart_reactive and borg skin suites, 358 of 358 on runtimestation_minimal. Delta soak 12: 0 of 33 stuck, 0 runtimes, power 86%.
Not checked: flatpack deploy and satellite placement in a live round (neither came up in the soak); MULE door choice on Delta itself.
Later the same day, from leadership's snapshot 93 notes: lazy templates load whole again. The Dec 13 reorder (turfs before movables) let lava in the wizard den burn an uninitialized light, the crash stopped InitializeAtoms and left 280 of 341 den floors airless (wizard breathing runtimed every tick, and SSmapping's lazy_loading flag can stick). Now the upstream order is back and open turfs get air before init. Doors the core opens for a unit are held open until it is through (amas_door_hold), and the unit steps into the doorway at once (check_route_door). Units missing their job's jumpsuit or shoes take new ones from the nearest wardrobe vendor (check_redress, redress task). Tests: lazy_template_air, amas_snap93/*; all 424 Maverick tests pass. Then, on leadership's call: security officers (base security brain only, not warden, enforcer or reinforcement) are built with /obj/item/mod/control/pre_equipped/security/amas_officer (full-size storage module, ion jetpack pinned and kept on). The chestplate takes security vest items so the sidearm stays holstered. Routes cross space only when the unit can fly and it or its target is out in space (may_cross_space, amas_out_in_space); amas_turf_is_safe treats space as safe for a flying unit. Observe menu label is "NPC antagonists". Local full suite 431 of 432: amas_pve_wizard_loadouts (wizard thread) fails only in the local full run, alone it passes.
Decisions: security EVA not built, waiting on leadership's choice of gear. Salvage and unexaminable vines waiting on logs or a screenshot.

## 2026-12-29 claude/amas-wizard (#181) | Snapshots 113 to 122, AI wizard: varied spells, Aeri's voice, Raging Mages, antimagic, safe blinks
Done: The AI wizard rolls its own loadout from the whole spellbook (pool in pve/wizard_spells.dm): Knock, two ways to hurt people, usually a way out, 40% a Ritual (Summon Events, Guns or Magic) cast 2 to 6 minutes after it comes aboard, the rest on anything in the pool, staffs, wands, Mjolnir and perks included. attack_foe picks among every attack that fits at random, weighted. Blink and Teleport land only on safe ground, Blink waits 8 to 15 s between casts, and a wizard out in space blinks, teleports or jaunts back. Wizard lines are Aeri's, in pve/wizard_lines.dm (one list per moment, add lines freely). The Wizard Federation announces every AI wizard 20 s before it leaves the den (10% Central Command version); player wizards get a one-use "Federation Announcement" button. The event waits 30 s for a ghost even when none is online. Raging Mages (pve/wizard_doctrine.dm): rival wizards, players too, are foes and come second after whoever attacks it. Against antimagic (null rod, iconoclast slug) it uses a real melee weapon or a plain gun, else backs off for a minute. With nobody to hurt it vandalises vending machines, arcades, plants and sinks away from space. PVE antagonists no longer go to Robotics or say crew lines. AI antagonists show under "AI antagonists" in Orbit. The Cube's static type lint warning on playtest got a type annotation in snapshot 121.
Checked: DreamChecker clean. 18 wizard unit tests, all green with the full CI suite on snapshot 122.
Not checked: A live round with each spell. The LINDA runtime is fixed on the AMAS playable thread's branch, not here.
Decisions: Left out of the pool: staff of change and summon ghosts (disabled on Maverick), apprentice, guardian, demons, mind swap, rod form, lichdom, Tesla blast, enchanted armour, soulstones. A few small line pools (excuse_me, flee, rune, ritual, lost) are Claude's, in Aeri's voice.
Waiting on: Aeri's playtest.
Next: none.

## 2026-12-29 playtest | Snapshot 106, die of fate, clown crate and Random Chimp Event (#184)
Done: Every die of fate rolls one 20-face table (TG's, in modular_~maverick/code/game/objects/items/dice_of_fate.dm). 1 is Bubber's smite roulette, 4 locks gear in a clown crate, 5 runs the new Random Chimp Event, 6 slowness lasts 10 minutes. Bubber's wizardly die keeps its own 20. Clown crate from Aeri's sprites replaces the wooden toy box and carries the Standard Costume Crate.
Checked: DreamChecker clean, include and grep checks passed. New die_of_fate unit test. No local BYOND in that session, so CI is the compile.
Not checked: A live round.
Decisions (Aeri): no face may destroy the body, no kink smites on a 1, keep every loot face, creature swarm unchanged.
Waiting on: Playtest.
Next: Chimpcon tiers 4 to 1 as their own PR.

## 2026-12-28 playtest | Snapshot 117, Liquid Latex rendering, gear and speech
Done: Reuse one sheet with all 32 spread states and the finished state per sprite part. Prepare replacements before removing old overlays. Track worn and held gear by weak reference at each exposure, including ingestion. Stockings follow body coverage. Speech uses the ball gag replacement signal. Shortened the jar and reagent descriptions. Included the missing generated FLUX Linear case map icon.
Checked: All 19 focused tests passed on runtimestation_minimal over Snapshot 112. Verified the full spread and blinking with 80 extra markings, MOD control, mixed hands, hat replacement, speech and release. The bulk mask probe matched the individual-frame sheet byte for byte. BYOND 516.1694 compiled the final Snapshot 117 over 116 with zero errors and four existing warnings. Grep, include order, map icons and whitespace passed.
Not checked: Live client flicker, floating psionic hands, every MOD skin, radio playback, full suite. No repeat server run after later upstream wizard and railgun changes or flavor text edits.
Decisions: Original items retain coverage on re-equipping. Later pickups stay clean unless exposed again. Audio keeps its existing preference check and cooldown.
Waiting on: Leadership recipe choice for factory production and live client feedback.
Next: Check a 50u drink with a deployed MODsuit, change hands during the spread and speak after mouth coverage. Confirm Safe Word restores appearance and voice.

## 2026-12-28 playtest | Snapshot 105, Liquid Latex sound effects
Done: Cut five mono Vorbis cues from the approved Cooler, Gel Pop and Heavy Glug previews. The original Sound recordings are Cooler and Gel Pop. Heavy Glug mixes both. The old Cold Seal preview is excluded.
Checked: BYOND 516.1694 compiled with zero errors and four existing warnings. All 18 focused tests passed on runtimestation_minimal. Listened to all five decoded cues. Checked 192 timing simulations, map icons, grep and includes.
Not checked: Live client levels, nearby listener preferences or the full suite.
Decisions: Contact glug, three variable bubbles tied to spread progress and a final gel pop. Skip missed bubbles during lag. Kept the existing sound preference, stretch, muffled speech and heel steps.
Waiting on: Live mix feedback.
Next: Compare 1u and 50u in a noisy room with a second listener.

## 2026-12-28 playtest | Snapshot 104, Bimbo capitalization and onset sounds
Done: Preserve shouted lines, emphasized substitutions and initial acronyms. Restored the two chest and two rear cues from bimbo-finale with the original CC BY-NC 4.0 credits. Commit 833acf9 added the clips there. Playtest had no history for the audio folder and its onset file matched bimbo-extras.
Checked: BYOND 516.1694 compiled with zero errors and four existing warnings. All 41 focused tests passed on runtimestation_minimal. All four OGGs decoded. Clips and credits match 67edd501aba exactly. Map icons unchanged. Grep and include checks passed.
Not checked: Live client sound levels, preference combinations, full test suite.
Decisions: Kept the four-tile range and filtered listeners by master, bimbofication and sound preferences. Only play on actual growth in the staged onset. No change to gradual growth, Latex audio or the rest of bimbo-finale.
Waiting on: Leadership feedback on the separate Cold Seal preview.
Next: Check both onset stages with opted-in and opted-out listeners nearby. Check an all-caps announcement.

## 2026-12-28 playtest | Snapshot 103, Liquid Latex and The Cube
Done: Rounded 32-frame spread from the torso. Stronger gear reflections, shorter sounds, high heel steps, a bitter taste, capped stamina drain and earlier muting. Blindness lasts from eye coverage to completion. Consent-gated size changes restore on Safe Word. The Cube uses one protected directive. Added Latexify and ownerless Borgify smites. Guarded missing undershirt and underwear entries in shared visibility code.
Checked: Built on the Snapshot 102 Cargo changes with BYOND 516.1694. Zero errors, four existing warnings. All 16 focused tests passed on runtimestation_minimal, including missing clothing, two simultaneous wearers, size rollback, smites and Cube self-use. Grep lint, include order and map icons passed. All 54560 sampled pixels matched across 160 partial renders. Snapshot 100 also passed all 13 tests.
Not checked: Live sound mix, animation smoothness, exact player saves, all custom gear or the full suite.
Decisions: Growth happens once with separate opt-ins. Breast and butt caps 16 and 5, length and testicle caps 12 and 5. Never create anatomy or shrink larger sizes. Drain stops at 45 stamina loss. Smite uses a station chassis. A handheld Cube retains self-ownership on self-use.
Waiting on: Playtest feedback and approval for the separate bimbo speech capitalization fix.
Next: Check the accent substitutions and openers. Gear on ingestion, pool entry, ID color, arousal and roundstart quirk remain separate.

## 2026-12-28 playtest | Snapshot 100, Liquid Latex overlay overflow
Done: Partial coating replaces each source with a single composite, keeping the 150-overlay guard. The sealed face hides eye render sources and uses the worn ID or Unknown. Added examine text and a local Mph on the existing cooldown.
Checked: BYOND 516.1694 compiled with four existing warnings and no errors. Grep lint passed. 112 partial renders matched across 17696 visible pixel checks, with unchanged alpha. Server tests still running at handoff.
Not checked: Exact player save and live client.
Decisions: Preserve markings and the eye organs. Suppress the displayed eye layer from stage seven and leave the original animations alone.
Waiting on: Live retest with the detailed character.
Next: Review timing, taste, sounds, blindness through completion and optional capped changes to existing anatomy.

## 2026-12-28 playtest | Snapshot 99, LustWish Liquid Latex
Done: Three 50u contraband beakers. Drink to coat the body, mist or splash to include gear. Object transformation opt-in, eight stages, Body Gloss, Fade Up, a separate tail reflection, temporary blindness, mood changes and muffled speech. Other living bodies use a tint and get a temporary OOC Safe Word verb.
Checked: BYOND 516.1694 compiled with zero errors and four existing warnings. Grep lint passed. Twelve focused tests passed before the mood and vision revision. Follow-up server run pending at push. BYOND sample across 17 layers changed 2786 pixels with no alpha differences.
Not checked: Live appearance, sound, every chassis, TGUI, pool entry. Narrow stream still uses the injection check.
Decisions: One unit takes about 60 seconds. Doses accelerate remaining spread up to 100u. Gear is coated visually while carried. Mood starts at -2, moves to -4 and settles at +3 on bodies with moods. Eyes clear after two seconds.
Waiting on: Playtest feedback on spread and shading.
Next: Check black liquid pools and entry exposure, then a small arousal increase. Future borg anatomy overlays should be checked with the tint.

## 2026-12-28 playtest | Snapshot 98, Cube conversion effects
Done: Both cubes project the chosen skin over a cyan floor grid with three cosmetic electrical pulses. Successful conversion plays a short chime and raises a pink heart. Removed the drill and reveal narration. No added speech.
Checked: BYOND 516.1694 compiled with zero errors and four warnings. All nine focused tests passed, including another target, Protean self-use, interruption cleanup, wide Tarkon centering and tall Medical heart height. Include order, grep lint and map icons passed.
Not checked: Appearance and sound in a live client or every skin individually.
Decisions: Reuse the radial image and existing electricity and heart sprites. Generate the floor grid once. Kept the private conversion and owner notice.
Waiting on: Nothing.
Next: Check the five-second effect in a live round.

## 2026-12-28 playtest | Snapshot 97, admin-spawned Cube
Done: Anyone holding an admin-spawned cube can configure and fire it. Admin spawning, vendor stock, target consent and single-use rules are unchanged.
Checked: BYOND 516.1694 compiled with zero errors and four warnings. All eight focused tests passed, including a non-admin holder converting a test target into Syndicate Assault and becoming the owner. Include order, grep lint and map icons passed.
Not checked: Live player handoff and radial clicks.
Decisions: None.
Waiting on: Nothing.

## 2026-12-28 playtest | Snapshot 96, admin Cube
Done: Spawn /obj/item/borg_cube/admin. Requires R_ADMIN throughout setup and conversion. Uses the Omniborg roster with model-specific radial icons and labels. No vendor changes.
Checked: BYOND 516.1694 test build had zero errors and four warnings. All eight focused tests passed on runtimestation_minimal, including all chassis previews and admin denial under debug consent. Include order and grep lint passed. Map icons unchanged. All 20 frames match B. Average 200.5 changed pixels per frame versus Dorms, mean absolute RGB channel change 37.6 on edited pixels.
Not checked: Live admin client and conversion with every special model.
Decisions: Kept single use, consent, operator law, no binary and existing job-based access. Unmapped models get no door access.
Waiting on: Nothing.
Next: Try the Ninja and Tarkon choices in the admin radial.

## 2026-12-27 playtest | Snapshot 95, The Cube
Done: Shortened text. The operator chooses a chassis and skin by radial, then a name. Self-use keeps the cube through the stun. Protean conversion runs species cleanup before dropping gear. The protected zeroth law names the operator as owner and sole human above the three Asimov laws.
Checked: BYOND 516.1694 test build, zero errors and four warnings. Seven focused tests passed on runtimestation_minimal after fixing a missing Cargo Haydee sheet in the deployment. Verified 140 deployed borg sheets against source. Map icons unchanged. Include order and grep lint passed.
Not checked: Clicking the radials in a live client, two-player handoff and conversion with an assimilated external suit.
Decisions: A self-converted borg owns itself. Extracted the original preview and selection code in robot_model.dm to share skin handling. Packaged Maverick borg sprites alongside Bubber sheets for HUD dimensions.
Waiting on: Nothing.
Next: Try both radials and click yourself as a Protean. Have another player fire a configured cube and check the name in law zero.

## 2026-12-27 playtest | Snapshot 94, Dorms cyborg cube
Done: Added three single-use contraband cubes to the Dorms vendor. Use in hand to choose a station chassis and optional name. The five-second beam checks Object transformation throughout. The converted cyborg obeys the operator and has job access, no binary and no station AI link. The preference explains that Safe Word cannot undo this conversion.
Checked: BYOND 516.1694 test build, zero errors and four warnings. All five focused tests passed on runtimestation_minimal with reduced Rust worker counts. Map icons unchanged. Include order and grep lint passed. Rebuilt dark option C from prison_cube with the 20-frame occupied positronic brain lights. All 206 visible pixels recolored per frame, mean absolute RGB channel difference 62.8, 64 animated positions, unchanged alpha.
Not checked: Two connected players, the live vendor and the preference UI.
Decisions: Seven-tile range. Use Bartender access for Service and Security Officer access for Peacekeeper. Interrupted attempts leave the cube intact. LustWish chassis deferred.
Waiting on: Nothing.
Next: Try a custom name and interrupt the beam once before completing it. Check department doors, binary and the operator law on a connected client.

## 2026-12-27 playtest | Haydee Assault and Ninja skins
Done: Syndicate Assault A, Ninja Assault C with the existing energy katana in hand, plain hands for Ninja Medical and Saboteur. Visual only. Extended the generator and roster tests.
Checked: All four facings against the selected previews. Syndicate Assault changes 749 pixels, Ninja Assault 385 and Ninja support 307. Mean absolute RGB channel changes on edited pixels are 41, 58 and 52 respectively. DMI metadata and all cover pixels preserved.
Not checked: BYOND compile and runtime tests. The workspace executor failed to start.
Decisions: Use the complete right-hand blade rotated around the grip and occlude it behind the body on the far side. Other Syndicate roles keep the upstream sheet.
Waiting on: Nothing.

## 2026-12-27 claude/project-thread-g8uq73 (playtest snapshot 89) Core lets you out, PR 174, snapshot 81 notes
Done: the core opens a restricted room's door toward the public halls (prisoners stay in). PRs 174 and 180 merged in for the build. Cyborgs come to Robotics; the roboticist only goes out to a dead one, never on a shuttle or into a room it could not leave. amas_trapped_exits starts the public area walk when nothing has (it never started in soaks, so nobody was ever "trapped"). The core opens non-cell secure windoors (amas_is_cell_door). Observe menu: core has the AI icon, unassigned units get a display_job (post, dispatch job or cyborg model) for colour and sorting, AI antagonists (PVE brains and wild monsters) list under antagonists. amas_clear_shot knows the loaded shot's PASSGLASS/PASSGRILLE. Voidwalker prowls toward the nearest person and avoids live grilles. Supermatter chamber is not a kept area. Botanists farm their own bay before the public garden.
Checked: AMAS, storyteller and smart_reactive suites on runtimestation_minimal (344, then the snapshot 80 file again after fixes). Delta probe: an AMAS roboticist in Delta's Security Medical is shut in behind the Security Infirmary windoor (only exit), and check_trapped now returns TRUE there. Soak 10 before these fixes: 1 of 30 stuck (that roboticist), 1 TG conveyor runtime.
Not checked: the orbit menu in a browser; voidwalker behaviour in a live round; what made the snapshot 81 voidwalker sit by a downed crewmate (needs her round logs).
Found: conveyor_movement.dm:35 null.dir runtime during the soak, upstream code, not chased.
Decisions: laser note was cut off mid-sentence, built the obvious part only. Haydee borg skins went to a separate task.

## 2026-12-27 playtest | Haydee role palettes
Done: Security and BlueSec B, Ninja B for both models, Cargo C with Medical hands, CentCom B and Clown A with Medical hands, plus Tarkon with Medical hands in palette C. Existing upstream sheets are unchanged. Standard unchanged.
Checked: Compared four directions, decoded each DMI after writing and verified all three cover states against curverobot_syndie. Each palette changes 680 pixels except Cargo, Clown and Tarkon, which each change 896 including 88 alpha changes around the hands. Extended borg_skin_roster.
Not checked: BYOND build, unit tests and in-game selection. Cloud executor failed to start. The generator logic ran with a substitute PNG codec.
Decisions: Keep HaydeeSecClassic as the state name on separate sheets. Regenerate with tools/maverick/haydee.cjs.
Waiting on: No further palette choices.
Next: Check the skin menu and maintenance cover in game.

## 2026-12-27 playtest | Snapshot 84, borg skin roster (PR #182, Duet)
Done: modular_~maverick/code/modules/mob/silicon/borg_skin_roster.dm. Leadership's Dec 22 cull list (Hound, Darkhound, Drake, Borgi, Vale, F3-LINE, Myomer, Dragon (her "goodra"), Xenoborg) is trimmed from borg_skins in be_transformed_to and the borg chameleon's set_disguise_vars. Zoomba is janitor only. Security gets Haydee from Bubber's HaydeeSecClassic sheet. Localhost cyborgs get a "Playtest: Reset Chassis" action when MAVERICK_LOCAL_DEBUG is on. Unit test borg_skin_roster.
Checked: dreamchecker 0 diagnostics on master and playtest, include order, check_grep. No local BYOND here (byond.com blocked), so compile and tests rely on CI.
Decisions: no new Haydee art drawn. Haydee is a character from the game Haydee, so new versions stay out; only Bubber's existing sheets get reused.
Waiting on: leadership's picks for cargo, standard, clown, ninja, centcom and Tarkon, and a second cull round (Otie, ValeDark, Partyhound, Scrubpuppy, Pup Dozer, K1-T7Y, C9-T7O). Previews in the project files, maverick/previews/.

## 2026-12-27 playtest | Snapshot 83, AI space wizard (PR 181) and PR 180 (Duet)
Done: Snapshot 83 is snapshot 81 plus PR 180 (AI captain, lone op, changeling, Nightmare) and PR 181 (AI wizard, branch claude/amas-wizard, stacked on 180). Snapshot 82 was a CI-only candidate, never on playtest.
Done: modular_~maverick/code/modules/antagonists/pve/wizard.dm. A PVE wizard on the PR 180 driver. It starts in the Wizard Den, buys one of four 10 point loadouts through the spellbook entries (Classic, Battlemage, Hulk, Traveller, all with Knock), waits 30 to 90 seconds and reads its scroll to come aboard. Tasks in priority order: regear (hat and robe back on), lie low, finish off, invoke rune, draw rune, patrol. Rune spots avoid space within 2 tiles and portable tanks. Far ritual areas are reached by the Teleport spell or the scroll (one use kept spare). The seventh rune picks a finale in code (amas_pve_pick_finale): never Armageddon, Perpetuation or cheese.
Done: Leadership's rules (Dec 27): a chaos agent. Anyone within prey_range (rolled 3 to 6) is a foe, plus officers and anyone at the rune; pick_foe puts armed attackers first, then attackers, then officers. It finishes off anyone it downs once nobody stands against it. Defensive spells every second (get away below flee_health 0.3 to 0.55, Repulse, Disable Tech, Forcewall while chanting). Knock at doors it cannot open; path access is all station while it knows Knock.
Done: Events: Spawn Space Wizard (ghost track, weight 3, 35 min) and Roundstart Space Wizard (weight 2), one a round via shared_occurence_type. Ghosts first, AI fallback in the den. security/anomaly_alerts.dm: the rune's anomaly announcement (potency 3 and up) sends up to 3 free officers. MAVERICK EDIT in _teleport.dm: area_teleport takes amas_chosen_area. pve_fight asks has_ranged_attack() instead of ready_gun().
Done: Fixed PR 180's amas_disk_held_by_unit on runtimestation_minimal (the test room is off the station level there) and its unit test include order.
Checked: dreamchecker, check_grep, define sanity, include order, CI on project/playtest-ci (see PR 181). No local BYOND (byond.com blocked in that session), so no soak.
Not checked: a live round. Roundstart variant firing. Player wizard from the ghost poll. Jaunt drift. Forcewall facing.
Decisions: AI wizard purchases skip the spellbook's purchase log (keyed by player key). Roundstart wizard polls observers, not ready players (a player wizard pulled from the ready list is not done). Arrival goes to the first ritual room unless it is in Security or Command.
Waiting on: leadership's playtest of snapshot 83 (checklist maverick/playtest/playtest-snapshot-83.md in the Claude project files). Do not merge AMAS work to master without her.
Next: tune from her round. Possible: healing between fights, roundstart pull from ready players.

## 2026-12-27 playtest | Snapshot 81, backup and failed approaches (Duet)
Done: amas_task/on_unreachable hook, called from give_up before end_task. A violence call (respond task) the first officer cannot reach goes to the next closest free officer who can (amas_find_responder now takes an exclude list), at most AMAS_RESPOND_HANDOFFS times and never back to an officer in tried_by. An officer someone is fighting (hostile or 2+ stars) calls the nearest free officer straight away (security/call_backup, once per AMAS_BACKUP_CALL_COOLDOWN). A hazard report one officer cannot reach is skipped only by that officer (skip_key) and stays open for others; before, next_look_at froze it for everyone.
Done: A give-up on a target in another area makes the unit look whether it is shut in (check_trapped, every AMAS_TRAPPED_LOOK_INTERVAL), not only after AMAS_STRANDED_GIVE_UPS in a row. The soak showed two roboticists shut in Security Medical for 13 minutes after repairing officers there: small jobs inside kept resetting the in-a-row count.
Done: think() skips while the body is inside a supply pod (relief team drop ran wire_solars on z 0). The soak now drops a relief team at 6 minutes, keeps it on station, and blows a hull breach at 7 minutes.
Checked: 318 of 318 AMAS tests on runtimestation_minimal (local BYOND 516.1689 with a local-only BF-3 spare var, not committed). Clean Delta soak: 0 of 26 units stuck, killer jailed, ERT engineer 70 jobs and 7 give-ups, one blocked call passed to a second officer. Lint, define sanity, ticked files.
Not checked: Wible's 44 failed approaches did not reproduce. Miners: the inbound-shuttle repair guard from ec0f9144 is in; the soak showed miners boarding and leaving the shuttle normally, one mining cyborg destroyed by a brimdemon while waiting for the shuttle.
Found: an atmos tech that the core let into the Kitchen spent about 3 minutes failing to reach deliveries in Engineering. A Delta round earlier in the day (log mixed with a stray server, so not certain) showed an atmos tech locked out of the arrivals hallway for 30 minutes after a fire, which fits the alarm-reset hold plus hot-hallway firelock hazard. Worth a look with real logs.
Next: Aeri's playtest. Fold Smart Reactive PRs 174 and 180 into the next snapshot.

## 2026-12-27 playtest | Snapshot 80, Delta 22.04.53, handoff to Duet
Done: Reviewed Snapshot 79 ae355a6299d and the 31-unit export 51203. At 20 minutes the core can use a free Engineering order for one shield crate. Existing goals and severe warnings can still request paid supplies. Fixed stamped manifest returns, red-alert commander magazines, hazard names, denied approaches, repeated gun choices at the same rack, miner exit interrupted by repairs and missing alarm listeners. A real Bomb Squad announcement now dispatches up to two available officers and lets one equipped engineer stage and handle a visible active event device. No storyteller weight changes.
Checked: acfc846ca29 compiled on BYOND 516.1694 with zero errors and four usual test warnings. CI 52061458667 passed, including Delta, 316 AMAS tests, the alarm test and create_and_destroy. Earlier 5ee1b0f86e3 local minimal under QEMU had 853 passes, 9 skips and 16 failures. The extra failure over the established 15 was the preventive test using an off-station console. Corrected the fixture and verified in final CI. Map icons unchanged. Include order and diff checks passed.
Not checked: Live Delta. No proof the null listener caused the Vault firelock failure. Event access, physical approach under fire, shield deployment, manifest payment and the mining dock exit need live checks. The minimal test map lacks a docked mining shuttle. The event response tracks one announced room for nine minutes. A blocked entrance or surviving guards can still prevent defusal.
Decisions: Respect crew proposals, normal cooldowns and mapped Engineering destinations. Leave stamped forms on the shuttle even though scanners hide the payout. Replaced obsolete magazines with a baton. The Bomb Squad response uses the existing room warning and the EZ-Bomb interaction. No universal door bypass, changes to ordinary bombs or new event frequency.
Waiting on: Leadership intends to work with Duet next. Work directly on playtest. Use project/playtest-ci as the CI mirror. Keep telemetry defaults unchanged.
Next: Focus on backup and failed approaches. In brains/warden.dm, amas_free_to_respond already accepts patrol. In hazard_reports.dm a second officer skips a report being investigated. Check early assistance when an officer is attacked and reassignment when the first route fails. In this round SEC-418 took the Vault motion alarm at 00:57:34 and failed to reach it at 00:57:51. Test two officers on different departmental patrols, one route blocked, then confirm return to post. Relief Engineer Wible already had the engineer brain but logged 44 failed approaches and zero completed jobs. Check safe firelock access. The miners logged 124 repair decisions aboard NMC Phoenix. Check dock pressure and disembarkation after damage.
Backlog: ERT robotic revival and first-aid access, tagged gear recovery and medkit storage, blue requisition filing, AI-style core icon and possible eye, shots crossing dead borgs, voidwalker avoidance of energized glass, accent capitalization. Investigate storyteller null.current and null.len runtimes separately. The manually triggered Bomb Squad event was a stress test. Do not infer natural pacing from it.

## 2026-12-27 playtest | Snapshot 79, Delta round 18.43.03
Done: Brought Snapshot 78 fixes onto playtest. Miners defend themselves on return trips, avoid hunting pet raptors and tow recoverable mining borgs to Robotics. A full satchel no longer starts the exhausted-rock cooldown. Cargo checks shuttle blockers, handles paperwork, collects salvage and ships exports while waiting for funds. Departments restock earlier and more roles receive deliveries. Filtered minor blast alerts, adjusted fire and pet obstruction handling, added Orbit colors and core status, hid unused spectator arrows and combined telemetry controls. Guarded vent equalization and late atmospheric shares.
Checked: 656d72d9e54 compiled with BYOND 516.1694, zero errors and four usual test warnings. CI 52035116260 passed, including Delta, Blueshift, 312 AMAS tests and both atmosphere regressions. Earlier local QEMU minimal had 847 passes, 9 skips and 16 failures. The only new failure was amas_cargo_salvage, fixed in 0cdc305e05a and verified in CI. Map icons unchanged. Include order and diff checks passed.
Not checked: Live Delta tow through transit, handoff to Robotics, spectator rendering, repeated breaches, and delivery or deployment before impact. The vent guards cover invalid inputs but the exact live divisor was not captured.
Decisions: Limit rescue to nearby recoverable mining chassis when safe. Batch idle exports for 45 seconds and handle manifests correctly 95% of the time. Keep existing telemetry defaults. Shield requests use normal Cargo funds. The round had 500 credits against a cost of 1200.
Waiting on: Leadership's next round.
Next: Watch a full mining return with a casualty and check Cargo income and departmental storage before triggering meteors.

## 2026-12-26 project/amas-snapshot78-fixes | Delta round 15.20.55
Done: Engineering and Atmos now share alarm safety checks at selection and reset. Check the room and connected firelock areas for holes outside the repair queue. Five HFR resets by ENG-929 and ENG-514 were logged. The core can request shields directly through Cargo. Adjusted deployment priority, floor restoration and repair announcements, Science and Robotics work, techfab eligibility, vine and door routing, miner search, evasion and shuttle waiting.
Checked: d4de9063fd0 compiled on 516.1694 with zero errors and four existing warnings. CI 52010827461 passed with 309 AMAS passes on minimal after a Glitch visor pixel mismatch passed on retry. Earlier 5ec5760bf06 local minimal under QEMU had 845 passes, 9 skips and 15 failures, all present in the local baseline. Map icons unchanged. Include order and diff checks passed.
Not checked: Live Delta behavior, especially firelock reopening after repairs and shield deployment before impact. The round also logged LINDA excited group errors. Their relationship to the breach is unknown.
Decisions: Keep manual resets and station alarms unchanged. Hold automatic resets conservatively across connected rooms. Preserve Cargo approval and payment. No cosmetic app changes.
Waiting on: Delta playtest feedback.
Next: Leave one breach open while air recovers near the panel, then seal it. Check alarm behavior through both stages. Trigger a meteor warning with only engineering borgs and track the order through deployment.

## 2026-12-26 playtest | 26.1-snapshot-78
Done: Prepared Snapshot 78 from Snapshot 77 plus the reviewed AMAS fixes and BYOND 516.1694 work through 39f995816fb. No wizard changes.
Checked: Verified ancestry against origin/playtest and the prior CI and TGS results below. Use project/playtest-ci for checks on this exact build.
Not checked: Windows hosting and live gameplay.
Decisions: Kept the current research priorities and the existing wizard spellbook.
Waiting on: Leadership's playtest. On Delta, watch whether a second officer takes over cuffing and whether release happens on time. Check shield coverage over the Supermatter, armory and Cargo. Watch research after the equipment queue empties.
Next: Compare the round log and AMAS behavior export with the snapshot number.

## 2026-12-26 project/byond-516-1694 | BYOND update on the Snapshot 77 review branch
Done: Pinned CI and TGS to 516.1694. Removed the BF-3 variable workaround. Linux TGS builds DreamLuau 0.1.2 with Rust 1.80.1 because 1.101 rejects its locked dependency. Other Rust builds are unchanged.
Checked: At 0333e7d57fc, GitHub CI 51994853434 passed all 19 map jobs. TGS 51994853435 compiled and launched 516.1694. On push, TGS uses branch scripts with default branch game files. Local release compiled cleanly. Unit build had four existing warnings. Minimal ran 844 passes, 16 failures and 9 skips. Fifteen failures also appeared in the older baseline. The paramedic forced suit removal assertion failed identically in isolated Snapshot 77 tests on 516.1689 and 516.1694 under QEMU and passed in CI. Map icons matched. Include order passed.
Not checked: Windows, a live server update, and gameplay on a deployed server. Local suit deletion timing remains unresolved.
Decisions: Keep the DreamLuau compiler pin inside PreCompile.sh so the script works with older dependencies.sh files. No change to the playtest branch.
Waiting on: Leadership can try the branch with Windows BYOND 516.1694.
Next: Wizard review only. Leadership ruled out the rigid ruin mob. Explore a human wizard with a mind, standard spell checks, tactical choices and a goal between fights. Regular Fireball is available. No spell reversions or wizard code changes made.

## 2026-12-26 project/amas-snapshot77-review | Review of Snapshot 77 and AMAS follow-ups
Done: Based on playtest 9fd762076b0. Kept the voicebox fix. Vent teams recheck staffing, health, charge, range and odds before drilling. Shield orders ignore stranded satellites and recheck duplicates. The Supermatter, armory and Cargo get priority in that order.
Done: Officers try usable hands for cuffs, call for help and release custody after three failed attempts. A delayed exit no longer restarts an active sentence. Science prefers the bluespace RPED, checks camera access again before swapping parts and continues through available research after equipment demand.
Checked: Code through 18337fd771e passed GitHub CI run 51968222708. Local CBT unit test builds on 516.1689 and 516.1694 both had zero errors and four existing warnings. On 516.1694 all 22 focused tests passed on Delta and minimal. Minimal lacked a free ferry dock and brig cell for two checks. Delta exercised both. Map icons matched. Include order, define sanity, trait validity and git diff --check passed.
Not checked: Live rounds, a real vent defense after casualties, a broken camera mid-swap, and whether a particular on-station satellite is reachable through obstructions. Delta's long reference search found an ablative suit retained by the theft objective tracker, also seen in the older Snapshot 67 run. No changes to that system.
Decisions: A failed officer waits 30 seconds before retrying a subdued suspect. Supply shuttle stock counts in transit. Keep the existing one purchase per minute and crew queue priority. Fallback uses the first affordable eligible node in web order. No custom priority chart applied. No pin or version changes.
Waiting on: Leadership's preferred research ordering and next playtest observations.
Next: Verify the handoff from an injured officer to a partner and a full emergency satellite deployment. Do not merge the unfinished Snapshot 67 security edits over this branch.

## 2026-12-26 claude/project-thread-g8uq73 | Spawn language root cause (playtest snapshot 77)
Done: Found why Aeri's character spawned in Encoded Audio Language by loading her real character file in a local test and logging the language after each spawn step. mind.transfer_to swaps the body's mind languages out for a moment (transfer_mind_languages through a temp holder), so only the voicebox's LANGUAGE_TONGUE Encoded Audio Language is left and get_selected_language picks it. The prefs step granted Common back but kept the still-speakable selection, and the old drop_unchosen_selection never fired because her prefs list Encoded Audio Language. Fix: adjust_languages_to_prefs now picks fresh from the pref languages (pick_from_prefs). The setup-finished backstop stays.
Checked: default_language_after_voicebox fails without the fix and passes with it. Her file: Common from the prefs step on. ALL_MAPS compile clean (BF-3 not hit).
Not checked: a real roundstart and latejoin on her server.
Waiting on: leadership's playtest of snapshot 77. Smart Reactive PRs 174 and 180 still to fold into the next snapshot.

## 2026-12-26 claude/project-thread-g8uq73 | AMAS wave 3 and the snapshot 74 notes (playtest snapshot 76)
Done: Checklist maverick/playtest/playtest-snapshot-76.md in the Claude project files.
Done: Miners scan ore vents and tap the ones the silo is short of when no player shaft miner is aboard (mining_vents.dm). Odds from vent size, wave count and the defenders' health and damage against the team's kinetic accelerators; they drill only at 90% or better and petition the materials watchdog for up to 4 miners.
Done: A scientist upgrades the lavaland refinery and smelter with a bluespace RPED through a camera console (science_remote_upgrades.dm). Cargo builds the express supply console beside the supply console (cargo_express.dm).
Done: A threatening or catastrophic meteor wave makes CentCom authorize shield satellites without the goal (SSamas.meteor_shields_authorized).
Done: Paramedic follows leadership's demo: waits at Paramedic Dispatch, worst case first, stops bleeding on scene, roller bed, leaves patients for doctors when any are on duty.
Done: Relief ERT (relief_teams.dm): 5 or more down, or a blob, with nobody at 5 stars, brings 2 ERT medics and an ERT engineer by pod.
Done: Patrols stay in rooms the unit's own ID opens. Security turns on loose hostile creatures (loose_counts). Wanted stars follow body height. Damaged units wait out in the room. Service skins Bootyborg, Haydee, Bundee. Spawn language swap runs after character setup finishes. Makeover LustWish colours map by role.
Done: Bees (soak 5). Tiny stinging pests (amas_is_swarm_pest) are swatted when on a unit and otherwise ignored; no flight, no work set aside; security closes in to swat instead of shooting. Security also now honours skip_until on a creature it gave up on (it re-picked it at once before).
Checked: Full AMAS suite 304 of 304 on runtimestation_minimal. Lint, define sanity, trait validity, ticked files. Delta soak 5: 0 runtimes, killer cuffed, 2 of 26 flagged (both bees, fixed above).
Not checked: a real vent defense with modkits; shield authorization in a live meteor round; the language bug's original path (no logs to reproduce it, fix is a late safety net).
Found: a miner waited 4 minutes in the Delivery Office after "no rock left in reach of the outpost" while materials sat at 100%. It should wait somewhere sensible.
Found: snapshot 75 tripped BF-3 (BYOND 516.1689 variable count) in the all-maps compile; spare_b added, snapshot 76 is the build to test.
Waiting on: leadership's playtest of snapshot 76.

## 2026-12-26 claude/project-thread-g8uq73 | AMAS wave 2: wildlife, meteor shields, mining, security, fire alarm faults (playtest snapshot 73)
Done: Leadership's follow-up questions after snapshot 72. Checklist: maverick/playtest/playtest-snapshot-73.md in the Claude project files.
Done: Wildlife parity (new wildlife_parity.dm). TG's AI controllers sleep off the station until a client is near, so lavaland and space fauna slept beside AMAS units. AMAS bodies now count as nearby for has_nearby_client, and wake sleeping AI around them every AMAS_WILDLIFE_WAKE_TIME. Targeting itself never told units apart.
Done: Meteor shields. find_launch picks the supermatter (or its room before setup), the cargo shuttle dock and the armory first, then spreads out. Where the airlock is far, the satellite is towed along the hull to a spot next to the place, only while nobody watches (shortcut rule). Still only with the Station Shield goal.
Done: Miners give up a standoff after AMAS_MINER_STANDOFF_TIME when the creature neither gets hurt nor hits back.
Done: Security. Officers down, in crit or waiting for repairs no longer count as on duty. With someone on 4+ stars the watchdog wants more officers, asks every 30 seconds and allows 5. Every free officer searches for a 4+ star suspect even while one is in pursuit. 4+ stars unanswered for 4 minutes calls backup before 5 stars.
Done: New atmospherics_faults.dm. Fire alarms trace to the side of the firelock with bad air. Atmos answer the air alarm there first. A trip facing only space or unkept areas (incinerator, maintenance) is noted once and rested for 20 minutes.
Done: The soak lets a 4-star killer loose at 3 minutes and reports how security answered.
Checked: Delta soak with the killer: first officer there in 30 seconds, 3 officers at once, cuffed in 36 seconds, jailed in 3 minutes, 0 runtimes. Full AMAS suite 278 of 278 on runtimestation_minimal. Delta probe: all three strategic places get a tow spot (3, 8 and 10 tiles off).
Not checked: a meteor shield round with the goal set. Real EVA flight (Codex's satellite route planner may replace the tow).
Found: the roboticist gave up 43 times in the soak when Robotics filled with 5 machines waiting. Next wave.
Found: runtimestation_minimal create_and_destroy fails on playtest with an airlock_pump hard delete since at least Dec 25 05:42, before this work.
Waiting on: leadership's playtest of snapshot 73, and whether the shield satellite crate should be orderable without the goal.

## 2026-12-26 claude/project-thread-g8uq73 | AMAS fixes from the snapshot 70 round (playtest snapshot 71)
Done: Root-cause fixes for leadership's 36 notes from the snapshot 70 Delta round (notes 1 to 17, 19, 21 to 35). Checklist: maverick/playtest/playtest-snapshot-71.md in the Claude project files.
Done: Stuck units. Transit tube trips only when the target is on another island (BFS in transit_tubes.dm), which stopped engineers looping to the AI satellite. The core lets trapped units out toward a public hallway and gives them a walk_out task (trapped.dm). Supply shuttle spots skip space (cargo_deliveries.dm). Units ask an idle or often-met unit to step aside instead of circling it (pathing.dm). Path planning counts airlocks the core would open.
Done: Security. Trespass follows a person between restricted rooms. The core opens a way out after a warning or fine. Officers baton and then cuff (no more pin down), punch with no baton, open lockers a suspect hid in, and borgs leave evidence where it lies. New security/sightings.dm: witnesses radio in sightings of 3+ star fugitives, and peacekeeper borgs watch wanted people. Perma booking takes sec HUDs and issues a prisoner ID (TG prisoners have no PDA).
Done: Fire, repair, medical, evac. Only clear shots and sprays (amas_clear_shot in skill.dm). Fire alarms reset only once the tripped firelocks are clear, with growing rests on re-trips. Atmos suits come off by local air. New engineering_floors.dm fixes broken and burnt tiles. New flashlights.dm. Paramedics get Robotics access, automatons in soft crit get fetched, and repeat treatment that heals is not a loop. Evac standing spots avoid doors, and units wander CentCom after evac.
Done: Cyborgs ignore weak pests (clown bugs), and nobody runs from creatures with no attack (goldgrubs). Hazard reports an officer cannot reach rest before a retry.
Done: New soak harness. tools/maverick/amas_soak.sh [map] [minutes] runs an unattended round (AMAS_SOAK build, amas_soak.dm) with blasts, a plasma fire and broken lights, and writes data/amas_soak.txt.
Checked: Delta soaks, 20 minutes each. Snapshot 70 code: 1 of 23 units stuck. With the fixes: 0 of 25 and 0 of 22 stuck, 0 runtimes. Full AMAS unit suite on runtimestation_minimal passes. New tests in amas_snapshot70.dm. Grep checks and ticked file enforcement pass.
Not checked: dreamchecker (CI runs it). The fixes on a live round with a player.
Decisions: MAVERICK_AMAS_COMBAT_TELEMETRY and MAVERICK_AMAS_INTERACTION_TELEMETRY are on by default in maverick_config.txt. Peacekeepers follow at 4 tiles. Sightings need 3 stars, 20 seconds unseen, 90 seconds between calls.
Codex: this touches transit_tubes.dm and trapped.dm, near your uncommitted satellite route planner and trapped-worker recovery. Compare before you commit yours.
Waiting on: leadership's playtest of snapshot 71.
Next: Notes 27b (security space suits), 28b (atmos tracing the fault location) and 32 (borg facing east) are open.

## 2026-12-25 claude/codex-round63-pickup | Codex's uncommitted playtest 63 security fixes, redone
Done: Codex ran out of usage before committing its round 63 security work. This redoes the approved part on top of amas/round63-fixes, with amas/firelock-crossings merged in. Codex, compare this with anything left in your workspace before redoing it.
Done: A booked prisoner's sentence starts when the cell timer does. A stopped timer before that is not a served sentence (AMAS marked Aeri's six-minute sentence served after 1.47 seconds, while the officer was still in the cell; the clown did serve the full six minutes). If nobody starts the timer within AMAS_SENTENCE_START_WINDOW (1 minute), the core starts it. wanted.dm: jailed_at, sentence_started, check_sentence.
Done: Less-lethal fire picks a taser (electrode) setting over a disabler one, so the hybrid taser fires taser shots. amas_gun_mode_for in brains/security.dm.
Done: has_free_hand() skips the hand slot of a lost or disabled arm. Used by free_a_hand, supply pickup and the MaxTac medbeam.
Done: Teams boarding a strike shuttle that is already docked are unbuckled and woken like the first team (deploy_member in strike_shuttle.dm).
Done: AMAS automatons get /obj/item/organ/brain/synth/amas_automaton, a synth brain with ORGAN_VITAL. Removing it kills the unit. Losing the head still does not, since the brain is in the chest.
Done: A null entry in the arrest's dropped-evidence notes no longer runtimes collect_evidence, and the drop signal ignores a non-item.
Done: Bracketed the `src in cycle_pump.external_airlocks` check in mining.dm's docked-airlock test. Without brackets DM read it as `src in (list && outer != src)`, and the OpenDream linter failed the playtest build.
Checked: grep checks, define sanity, unit test include order and dreamchecker (0 diagnostics). New tests in amas_playtest63.dm: amas_sentence_waits_for_timer, amas_hybrid_taser_mode, amas_missing_arm_hand, amas_automaton_brain_vital, amas_strike_late_team (skips on maps with no free ferry dock). CI results in the playtest run for this snapshot.
Not checked: the two Warden task crashes from round 63. There are no runtime logs here to find them. The satellite and shield borg route planner and the trapped-worker recovery changes from Codex's session are not redone: they are outside the approved security scope and were never committed. Beepsky, click handling and MULE changes left out, as Codex planned.
Next: Codex, recheck the Warden crashes against the round 63 runtime log, and commit the satellite and recovery work from your workspace.

## 2026-12-25 amas/round63-fixes | Playtest 63 fixes on snapshot 67
Done: Reserve the displaced job PDA before the case is packed. Imprint the device, tuck the original ID and wear it. Recover missing pocket PDAs for kits like CE MOD. Skip negative blood drip calculations.
Done: Respect one-way exits, ask the core for guarded help at a blocked step and recheck the goal after a door opens. Mining borgs can unbolt a powered, pressurized cycling connection to the idle mining shuttle. Keep the pump's departure close. Stop sending idle borgs to the factory. Give officers existing departmental gear, ID and patrol assignments. Keep roboticists near Robotics and repair mechanical wounds.
Done: Report vines, cut them with tools and let equipped Security use energy weapons with a clear shot. Use conditional Service scythe orders. Drop routine Service orders including bulbs. Score Security purchases against stocks, alert and vines. Store permit cases intact in the armory and the pink technician kit in Brig Medical. Use medical freezers, storage shelves and spare department tables. Deploy the organics printer, recycle panels through a linked machine and fit an autolathe in shared Engineering storage when possible.
Checked: Based on origin/playtest 2f106dac121. BYOND 516.1694 with -DCBT -DUNIT_TESTS, 0 errors and 4 existing test build warnings. 26 focused tests green on Delta, including RCF setup, Cargo delivery, shuttle route, holster, officer post, wound, blood freezer, vine, door and PDA tests. Minimal reported 26 green with three map-dependent early exits. Delta passed again with automatic hard-delete reference searches disabled for that run only. Normal Delta logged a retained ablative suit in an objective item handler. Map icons unchanged. No persistent test flags or BYOND pin changes.
Not checked: Full suite on this branch. Live crowded boarding, departure during a door animation, a complete vine outbreak through delivery, the autolathe build and an extended crew round.
Decisions: The Carwo Infanterie is the preferred missing rifle. The DeForest technician bag is pink. Alert raises the automatic weapon reserve from three to six. Vines can outrank rifles. Scythe requests roll once per minute with a 35 percent base plus sightings, capped at 90 percent. Crew retain the 30 second order window. Delta prefers (94,142) or (92,145) for the RCF and (131,177) for the printer. Workshop planning is map-independent and spends silo materials after research. It prefers open wall space and can clear a plain lighting rack into a tool locker. It does not require a specific rack on every map.
Waiting on: Leadership's live Delta playtest. Watch the Phoenix doors on departure, an officer pursuing wildlife through a windoor, a wounded synth in Robotics and the first two supply cycles.
Next: Compare real behavior and runtime logs with playtest 63 before merging. Build the branch locally in PowerShell.

```powershell
cd "C:\Users\Aeri\Desktop\GameDevelopmentGroup\SS13 Repos\Maverick"
git fetch origin
git switch amas/round63-fixes
git pull --ff-only origin amas/round63-fixes
.\BUILD.cmd
```

## 2026-12-25 PR #179 Heat pump emissive states for its coils and power button
Done: new `modular_~maverick/icons/obj/machines/heat_pump.dmi`, built by `tools/maverick_icons/heat_pump_emissive.py`. It copies the five colony fabricator heat pump states unchanged and adds `heat_pump-heat-emissive`, `-cool-emissive` and `-standby-emissive`. Each emissive frame is the pixels that differ from `heat_pump-off`: the coils and the power button. The machine and its wall frame use the new file through a var override (`modular_~maverick/code/modules/colony_fabricator/heat_pump_emissive.dm`). New unit test `heat_pump_emissive`.
Checked: the script checks that the base states came through byte for byte. PR #179 CI is green. On the playtest CI run (a3a81f10), `amas_atmos_cold_room` and `heat_pump_emissive` pass with no missing emissive runtime. Before, the cold room test logged "non-existant icon_state heat_pump-standby-emissive".
Not checked: the glow in game. No local compile (no BYOND in the container); CI compiled it.
Decisions: leadership picked orange over red for heat (2026-12-25): the heat frames' three red shades are hue rotated 33 degrees in our copy, since an emissive only carries alpha and glows in the sprite's colour. Masks keep the lit pixels' own colours at full alpha. Off and open get no emissive (the code never asks for one). Standby glows only on the button blink frame. A copy of the art in our folder instead of editing the upstream dmi, so syncs do not conflict; rerun the script if upstream art changes.
Waiting on: playtest (snapshot 60 or later).
Next: none.

## 2026-12-24 amas/firelock-crossings | Delta hallway investigation and AMAS crossings
Done: Engineers and atmos techs can path through closed unwelded firelocks with shut panels. At the door they check local air, try a detour on danger and check protection before crossing hazardous tiles. A two-second timer asks the door to restore its alarm state without an indefinite hold. No player or alarm reset changes.
Checked: 247d6cd2 compiled under QEMU on 516.1694 with -DCBT, 0 errors and 0 warnings. With -DCBT -DUNIT_TESTS, 516.1689 and 516.1694 each had 0 errors and 4 test warnings. On Minimal Runtime Station all 816 test statuses matched across versions. Each had 790 passes, 17 failures, 9 skips and 7 runtimes. Both passed amas_atmos_firelocks including pressure, heat and role assertions. Git diff whitespace check passed.
Checked: 258 AMAS passes and 2 failures on each version. amas_atmos_cold_room requests heat_pump-standby-emissive, absent from heat_pump.dmi. amas_holster reports a calm officer keeping a gun out. Other failures include local screenshot references, plane_layer_sanity and create_and_destroy (blobstart, deletion and telecomms runtimes, garbage queue timeout).
Not checked: TGS deployment, Windows build and live Delta playtest. Keep the pins unchanged pending compatibility confirmation. Matching failures do not establish safe deployment. QEMU required -R 4000M, MALLOC_ARENA_MAX=2, RAYON_NUM_THREADS=1 and TOKIO_WORKER_THREADS=1 on the successful startup path. Use a real source tree for deployment so find can discover Maverick JSON configs.
Decisions: A quarter atmosphere difference triggers a detour. Cyborgs count as protected. Vacuum-rated automatons can enter cold or depressurized spaces. For heat and flammable gases an automaton needs its sealed atmos suit. Avoidance uses the existing one-turf detour, so a second hazardous door on a detour still requires protection. Two seconds follows AI door control. An active alarm determines whether the door closes.
Waiting on: Delta reproduction. The crossing change alone does not resolve the reported hallway-wide opening.
Next: Compare a breach with AMAS paused against the same breach with AMAS active. Log panel resets, room.fire, issue_turfs, alarm_type, active, ignore_alarms, being_held_open, affecting_areas.fire_detect and pressure on both sides before reset and after 3 seconds. Test a hole far from the panel and one across the Medbay boundary. Interrupt a crossing and confirm the active shutter closes.

Round 13.23.43 predates Snapshot 58. Times below follow game.log. Rod at 18:38:21. Royce Levett, AMAS atmos, reset Aft Central alarms at 18:46:36, 18:46:51, 18:47:12, 18:47:30 and 18:48:05. Nearby Delta panels on z2 are (135,110), (147,104), (163,106), (171,105), (184,115). The map has 16 firelock tiles in Aft Central plus possible bordering doors. Fore Central is separate. A player triggered and reset its alarm at 18:47:56 and 18:48:02.
Each firealarm.reset calls crack_open on every registered area door. release_constraints needs a retained alarm type and enabled detection after 3 seconds. Snapshot 58 checks panel air, known hull faults and in-area air near shutters. Hull faults only cover tracked damage zones and Canary leak areas. Check the other side of shared doors and untracked damage before assuming all holes are covered. Logs lack door state, so neither a persistent hold nor a failed reclose is proven.
The round also logged 53 LINDA process_cell errors at LAST_SHARE_CHECK and 7 zero-volume reagent errors from the medbay reservoir. No demonstrated causal link to the hallway.

## playtest | Snapshot 58 after the Delta test
Done: Register rod impacts with hull repair. Keep incomplete hull orders open. Recheck room and firelock safety before an AMAS alarm reset. Group rods with meteor waves under the existing Smart Reactive weight and 45-minute cooldown.
Done: Limit RCF sites to Engineering, its lobby and shared storage. Store other delivered flat packs. Refresh Trappiste overlays on spawn and repaint. Use the basic Science chassis and Default or Zoomba for Janitors. Retract the atmos technician's suit after ten seconds of safe conditions.
Done: Preserve Cat Gloves, refresh the worn ID HUD after the overwrite, and issue the quirk's welcome box once.
Checked: Source only. Added factory, glove and cooldown regression cases. Workspace startup failed. Neither the runtime paste nor round-13.23.43.rar was readable here.
Next: Compile and run AMAS tests. On Delta compare a manual alarm with an actual pressure drop at the shutter. Inspect issue_turfs, fire_detect, ignore_alarms and room.fire. Confirm AMAS cannot reset while breached. Check rod wall and window restoration, plating after repressurization and re-sealing across doors. The rod hook records structural hits. It does not reconstruct every destroyed machine.
Next: Try repainting a loaded Skild. Test fresh character spawn with a full bag. Check RCF deployment from a kit delivered to storage, spare packs and silo linking. Verify that the Science icon and Janitor lights render. Inspect the atmos technician's resin mister and check for dropped gear when retracting.
Bimbo: Both tiers gain a single restless mood after ten unmet minutes (-2 standard, -5 Hardcore). Existing satisfaction, mirror, attention and fashion checks provide relief. Makeover and overwrite fit three zero-complexity, zero-power modules to the worn MOD when the wearer enables both preferences. Each starts off and the wearer can toggle it.
Check: Test with preferences on and off. Repaint twice. Confirm one of each, no charge change attributable to the modules, and ordinary speech after retracting the helmet, removing a module or changing wearers. Confirm the restless mood clears and does not stack.
Pending: Diagnose the actual runtimes and test automatic firelock triggering at a pressure boundary.

## playtest | Standing staffing relief
Done: Standing borgs yield one slot per conscious player with two role observations 5 seconds to 5 minutes apart. Work renews coverage for 10 minutes. Orders and existing factory limits still apply.
Checked: Static review only. Added amas_standing_work to the included AMAS tests. BYOND executor unavailable.
Decisions: Mining uses drilling, Cargo and Security use hauling, Clown uses the held horn. Other checks sample outcomes six seconds after relevant interactions (cables, power settings, upgrades, cleaning, patient health, cuffs and drinks). Estimates can miss work or attribute nearby changes to the wrong worker. No general click or proximity credit.
Next: Run the test and latejoin as engineer. Stay idle through two roster checks, lay cable twice at least seven seconds apart and wait for the next check. Expect two borgs, then one, then a refill after ten idle minutes. Verify an ordered unit stays. Separate department head-start and watchdog policies are unchanged.

## playtest | Snapshot 53 Trappiste examine hint
Done: Corrected the second Wespe examine definition in Skyrat's pistol.dm to target the Skild. A downstream override would leave the duplicate definition in place.
Checked: Compared the two examine and examine_more paths and the four base states in the new GAGS config.
Not checked: BYOND build and live sprites. Try each pistol empty, loaded and recoloured, then the black Wespe.
Next: Standing AMAS still subtracts job holders before any work is observed. Treat that separately from this visual update.

## 2026-12-23 playtest | Snapshot 41 Response and recovery
Done: AMAS now advances stalled first and second response waves on fresh violence, carries masked charges into existing records after identification, and releases escort grabs on abandonment. Updated custody, retreat, miner recall and pad clearance, blocked job selection, Science priorities, factory processors, recurring repairs, wound care, idle airlocks, janitor gear and phasic costs.
Checked: BYOND 516.1693 focused test compile, 0 errors and 4 warnings. Reviewed Delta Snapshot 40 logs.
Not checked: Final AMAS and MULE results unavailable after the executor failed to restart. Earlier MetaStation run failed amas_built_in_suit_paramedic line 20. No live Snapshot 41 sign-off.
Decisions: Reuse the existing response window. Require a new witnessed assault or killing for a stalled live wave. Retain the loss rule and top-tier limits. Four recurring repair passes yield to other patients.
Next: See [Duet's checklist](../playtest/playtest-snapshot-41.md) for all 29 observations, the remaining issues and Delta retests. Rerun tests before merging.

## 2026-12-23 playtest | Snapshot 40 Strike shuttle capacity
Done: Aeri asked how many people the strike shuttle really carries.
- Delta uses ferry_skyrat, the NAV Monarch (Skyrat's ferry): 8 seats. Snapshot 39 counted 1 as usable. 5 sit behind the "Bridge" windoor, which wants cent_general, and 2 share their tile with Skyrat wall lockers (/obj/structure/closet/emcloset/wall), which are dense but walkable (TG's closet CanAllowThrough lets anyone through a wall_mounted closet).
- Reachability (strike_shuttle.dm open_zone) now uses the passenger's own access and the pathfinder's own step test (LinkBlockedWithAccess), walking back from the outer airlocks.
- Each team member gets AMAS_STRIKE_SHUTTLE_ACCESS on their ID. When the shuttle is built, each door aboard that wants one access also takes that key (key_doors). The key opens nothing else, and nobody gets CentCom access. A door that wants several accesses at once is left alone and logged.
- pathing.dm: the pathfinder walks under a wall locker that hangs over a seat. Not over bare floor: the Monarch's two lockers beside the bridge door sit on dead-end tiles behind a directional window, and opening those made JPS lose routes out of the bridge (probe: 0 steps from 56,29 and 58,29 to the side airlocks).
- trespass.dm: amas_edge and amas_can_stand_on ignore wall-mounted closets.
- board_team: each member steps in at an airlock, takes the nearest seat they could walk out from, else free floor they could walk out from (never a doorway). With neither, they and the rest of the team pod into arrivals. No fallback to a random shuttle tile, also on the way home.
- Diagnostics: run.report() gives template, total seats, usable seats, assigned, standing, podded and how many walked off. Logged at boarding, docking and departure.
Checked: test build 0 errors, normal build 0 errors. New test amas_strike_shuttle_capacity on Delta: 8 of 8 seats usable, 10 members board (8 seated, 2 standing, 0 podded), every one plans a route with its own access, opens each door on it and walks to an airlock. Full AMAS and MULE run on Delta: 258 of 258.
Not checked: the overflow pod path in a test, a live round, stepping off onto a real dock (the test shuttle waits in transit space).
Decisions: the key-on-ID approach; lockers over bare floor stay unwalkable for the pathfinder.
Waiting on: playtest.
Next: whatever the playtest finds.

## 2026-12-23 playtest | Snapshot 39 Aeri's snapshot 38 review fixes
Done: Consolidation and regression fixes from Aeri's snapshot 38 review.
- S-4 (obstructions.dm): people, floors and items are valid targets, like C-4. Pacifists can't plant on living things. A charge on a moving target remembers the last turf, so the blast goes off where the target is, and it follows the target if the target is deleted. The radio credits the ID that passed the access check (worn first, then held). Examine shows the seconds left. The vacuum interlock now also refuses a floor with space under it. AMAS officers still only breach their own list.
- Security: arrests only use central brig cells, never department holding cells (Aeri). Dropped evidence is stored on the wanted entry (dropped_evidence), so another officer picks it up later. Evidence the officer carries when an arrest falls through stays with the officer, and seize_contraband takes it to evidence.
- Strike shuttle: the door access change from snapshot 38 is reverted. Teams are seated only on turfs that can reach an outer airlock (open_zone), which was the real cause of SWAT being shut in.
- Trapped units: the core never opens a bolted, welded, unpowered or AI-cut door, a brig door, a cell, the armory or other guarded rooms, or a door to vacuum, and never for a wanted, cuffed or buckled unit.
- Humanoid units seek repair below 75% health. Cyborgs stay at 50%.
- Cargo: running belts no longer stop the conveyor builder; only freight on a running belt does. Shutters count as shut only when dense and not moving. Plastic flaps and anchored fixtures aren't doorway blockers. amas_freight_moving follows queues up to 30 crates. Empty crates on the shuttle or on a belt count as outgoing.
- Static cap: the test build sat at BYOND's limit again. Freed 9 static slots by turning rarely used var/static lists into locals.
- Delta failures: all three were test setups. amas_rcf_setup picked a sealed room in Delta engineering with no tile to stand on. amas_cargo_delivery_lifecycle moved the automaton but not the crate it drags. amas_cargo_salvage then failed because the stranded delivery left Cargo busy.
Checked: BYOND 516.1689, normal build 0 errors, test build 0 errors. All 256 AMAS and MULE tests pass on Delta and on runtimestation_minimal. On Delta, 4 tests returned early (cobwebs, engine, injured_seeks_repair, solar_delta) and 2 skipped one part. On Runtime Station about 40 returned early for missing rooms or machines. New tests: amas_evidence_survives, amas_perma_no_loop, amas_injured_seeks_repair, amas_cargo_belt_checks.
Not checked: a live round, Windows, a human playing against the S-4.
Decisions: blast size stays (0, 0, 1). Trapped-door guarded access list: armory, AI upload, vault, captain, HoS, weapons.
Waiting on: playtest, maverick/playtest/playtest-snapshot-39.md.
Next: whatever the playtest finds.

## 2026-12-23 playtest | Snapshot 38 Security, S-4 like C-4, cargo belts
Done: The security list Codex could not publish, plus Aeri's cargo belt call.
- S-4 (obstructions.dm) now follows TG's C-4 in code/game/objects/items/grenades/plastic.dm: it sticks to what it is planted on (moves to nullspace and shows as an overlay), goes on any solid non-living target including doors and reinforced walls, and the blast is EX_ACT heavy on the target plus explosion(0, 0, 1). It keeps the security access lock, refuses people and bare floor, keeps the vacuum interlock, and always clears a plain wall, window, grille or barricade so AMAS officers can rely on it. It is not a grenade subtype on purpose: AMAS treats grenades as contraband.
- Arrests (brains/security.dm): cells rank main brig, then other security rooms, then department posts. Booking clears every unit's hostility and grievance against the prisoner; the old hostility kept a booked prisoner at priority 3, which was the perma recuff loop. A new charge on a jailed entry no longer sets the record to Arrest, which check_sentence took as a release (security/wanted.dm). An arrest with no charges goes to a timed cell, not perma.
- Evidence: the arrest records what the suspect drops, picks it up once they are cuffed and hands it in at booking.
- trapped.dm: before a unit waits out repeated route failures, it checks whether it can walk out with its own access. If not, it radios once and the AMAS core opens the nearest door, except brig cell doors, prison, wanted units, or with a player AI aboard.
- Security radio status with per-kind cooldowns: moving in, in custody, broke free, lost sight, no cell.
- SWAT: the five star backup are station officers, and the ferry template's brig door wants CentCom access, so they were shut in on the strike shuttle. Strike shuttle doors now have no access. The arrival call used to go out at boarding, from the shuttle in flight, where no radio reaches; it now goes out on landing.
- Cargo (brains/cargo_belts.dm): Aeri wants borgs to switch the belts on and still load and unload by hand. The cargo borg turns on cargoload, cargounload and amas_lane_ switches and leaves them running; one a player switched off stays off for 10 minutes. A crate on a running belt stuck against a shut door no longer counts as moving. Sending the shuttle waits for every cargo blast door to shut; something in a doorway holds it and is reported on Supply.
Cause: see Done.
Checked: BYOND 516.1689, test build 0 errors. New tests amas_arrest_ends, amas_trapped_unit, amas_strike_shuttle_doors. Full AMAS and MULE sweep on Delta: see the snapshot 38 report.
Not checked: a live round, Windows, the core actually opening a door on Delta in play.
Decisions: Aeri on cargo belts (on, hand loading and unloading). S-4 target rules follow C-4; blast size (0, 0, 1) is mine and can change.
Waiting on: playtest. Aeri's view on the S-4 breaching reinforced walls and doors.
Next: the three Delta-only test failures from snapshot 36.

## 2026-12-23 playtest | Snapshot 37 S-4 handles like C-4
Done: Snapshot 36 unchanged, plus the S-4 breaching charge fix in modular_~maverick/code/modules/amas/obstructions.dm. Use it in hand to set a 10 to 60 second timer, hold it to a target for 3 seconds to plant it, and a planted charge can't be picked up. Without security access it says so in chat and over the charge, whatever it is pointed at, and it refuses people and targets it can't breach out loud. Each arming is reported on the security channel through the charge's own radio, naming the ID that armed it and the timer. AMAS officers still plant in one go with a 5 second fuse.
Cause: the old charge returned nothing for any target outside its breach list (doors, reinforced walls), so a click did nothing and printed nothing. It only ever reported once planted, so the radio report never came either. The access warning was a balloon alert only.
Checked: BYOND 516.1689, test build 0 errors. New test amas_s4_handling plus amas_s4_satchel, amas_s4_access, amas_breach and amas_obstructions pass on Delta. Before the fix, the full 239 AMAS and MULE test sweep of snapshot 36 on Delta passed 236. amas_cargo_delivery_lifecycle, amas_cargo_salvage and amas_rcf_setup fail on Delta every time and pass on runtimestation_minimal. Not yet looked into.
Not checked: Windows, a live round, whether the radio message is heard over a real telecomms setup.
Decisions: still only breaches what it did before (plain walls and windows, grilles, barricades); not on people. Timer range 10 to 60 seconds, like C-4's minimum.
Waiting on: playtest. Whether the S-4 should also damage doors or reinforced walls like C-4 does.
Next: look into the three Delta-only test failures.

## 2026-12-22 playtest | Snapshot 36 Cargo, Engineering and Atmos
Done: AMAS Cargo uses Treads with the original Cargo tools and access. Both Corrupt skins are removed from the inherited mining selector for players too. No art files changed.
Done: Cargo appraises loose maintenance items with the existing exporter in dry-run mode, puts valuables and loose unsellable freight on bay tables, and takes empty crates to the shuttle. Real orders interrupt scavenging. A unit already carrying a loose item finishes shelving it. Running belts and empty exports on belts are left to the operator. Unload inbound crates before starting a return.
Done: On a quiet docked shuttle, the Cargo cyborg infers a perimeter lane from the load and unload ports. It checks both directions of each segment, feeds marked pads into it, fits a separate switch, and pairs factory-prefixed onboard blast door controls with matching dock channels. No automatic door cycling or belt startup. Custom channels and competing lines are left alone. The inherited shuttle prefix explains the split controls.
Done: Engineers can unpack the correct RCF from mixed kits, place it against a clear wall and verify the lathe link to the silo. Atmos checks missing oxygen and actual filters, addresses contamination first and spaces heat pumps at least four tiles apart with a cap of two per room.
Checked: BYOND 516.1693 under QEMU, CBT and UNIT_TESTS, zero errors and four warnings. All 251 focused AMAS and custom MULE tests passed on runtimestation_minimal using cached UI. Temporary focus only. Include order passed and no map icon differences. The lane test caught the inherited quarter-turn corner convention before release.
Not checked: Windows, live Delta freight flow, live room gas trends or the full upstream suite.
Decisions: Delta map comparison against Yamika's Snapshot 35 recording gives 18 perimeter placements and three pad feeders. Added one corner to reach the unloading port, for 22 belts plus a switch. Preflight remaining materials, then charge the silo per installed piece at recipe cost. Do not repeat the accidental screwdriver inversions. Only build on compatible holds with clear floor and matching controls. Use ordinary one-atmosphere vents, with a short nitrogen exchange only when a breathable supply is connected.
Waiting on: Playtest on Delta. Leave the empty shuttle at station with no queued orders. Check the silo log, paired buttons, forward unload and reverse travel, plus an order during scavenging. Try a mixed colonization kit in Engineering, plasma with an incorrect filter, oxygen-poor air at normal pressure and a second pump in a cold room.
Next: Duet should work from playtest directly. Check other shuttle shapes before extending the planner. Keep unsupported layouts on manual handling.

## 2026-12-22 playtest | Snapshot 35 departmental orders and Warden housekeeping
Status: Integrated on playtest after the notes-only commit c205b04. Check for 26.1-snapshot-35 in Status. Duet can work from this branch directly. Do not reapply the draft patch.
Done: Workers announce a specific pack 30 seconds in advance on their department channel, or locally without that channel. Browsing does not interrupt. Placing a crew order does. Recheck demand at purchase time and never silently switch packs.
Done: AMAS tracks its departmental orders through delivery, puts away the shipped items and brings empty crates to a clear hallway edge for Cargo. The Warden groups like items on shelves, straightens displays in spare time and remembers loose stock after the original crate moves.
Checked: BYOND 516.1693 under QEMU with CBT and UNIT_TESTS, zero errors and four warnings. Include order passed. All 243 focused AMAS and custom MULE tests passed on runtimestation_minimal with cached UI assets. Test focus was temporary.
Not checked: Windows, live Delta deliveries, all station layouts or the full upstream suite.
Decisions: Use the five existing free order programs. Only humanoids with suitable credentials place orders. Keep priority acquisitions first. After 20 idle minutes, compare the fraction missing from one pack against stock on designated shelves and require space. Track only AMAS purchases for general receiving. Keep the Warden's existing specialist intake. Look within 14 tiles for a clear hallway wall and give the department three minutes before Cargo can take over an empty.
Files: Under modular_~maverick/code/modules/amas, department_orders.dm owns the proposal, stock scoring and receipts. Receiving joins the worker task list before patrol. amas_brain.dm is unchanged. See brains/cargo_deliveries.dm for returns, brains/warden_armory.dm for sorting and debugger.dm for supply_hold. Tests live in amas_cargo.dm and amas_armory.dm under code/modules/unit_tests/~maverick.
Waiting on: Live playtest on Delta. Check the department radio notice, timing, crate pickup and Warden shelves. If a unit stalls, export its AMAS behaviour report and record the area and crate contents.
Next: On Delta, browse during a notice and let it finish. Confirm exactly one order for the advertised pack. On another console place a crew order during the countdown. Watch an order reach Service, check the rack and Cargo pickup, then move an unpacked crate during Warden cleanup and inspect the shelves.

## 2026-12-22 playtest | Snapshot 34
Done: The AMAS core plans purchases from installed part tiers and missing civilian tools, follows prerequisites and spends station points through the existing research web. A queued crew order takes priority. Science debugger lines show the latest decision. Empty Science departments get a humanoid scientist in addition to the existing standing research borg. Both run non-destructive machinery studies and fit janitor and miner modules. The research borg also changes machine parts.
Done: Engineers can carry a folded RCF inside a borg and keep both setup and linking jobs across their timed steps. MULEs check the receiving side of a departmental beacon, respect directional windows and reserve distinct parking where possible. Damaged roboticists return to Robotics for self-repair. Mining work avoids the miner's recent danger zone without deleting other miners' work. Corrected the pre-existing AMAS include order.
Checked: BYOND 516.1693 under QEMU with CBT and UNIT_TESTS, zero errors and four warnings. All 241 focused AMAS and custom MULE tests passed on runtimestation_minimal using cached UI assets. Include order passed. Test focus lives only in the temporary build.
Not checked: Full suite, Windows client, live Delta routing and actual research pace. No change to combat, dispatch latency, security equipment or shuttle AI. A miner may still respond to a nearby creature independently of which worksite it chooses.
Decisions: One research decision per minute. Each missing tool counts like ten eligible stock part slots, with shorter prerequisite chains preferred. The core may act with crew present when their queue is empty. Borg upgrades require an operational station mech fabricator on the same level, researched designs and silo payment at installation. Only tier and exact-part machinery scans are automated.
Waiting on: Live playtest. Start outside Science. Check for a scientist and RES unit, queue a node manually and watch the core yield. Clear the queue and check for upgraded machines and scanner credit. Have a kit delivered to Engineering and verify an unassisted silo link. Watch two empty MULEs return and a damaged roboticist recover. Check a retreating miner switches rocks.
Next: For any returning loop, capture the AMAS export with unit ID and time so the interrupted job and next target can be compared.

## 2026-12-21 playtest | Snapshot 33
Done: Includes the 516.1693 startup fix tested in 36d61e0. Dedicated miners expand an exhausted search and wait for their next trip without station patrols. The Cargo factory selects visible skins. Cargo prefers delivery squares. Reports keep the last failed destination, emitter counts and ramp safety. Engineers skip temporarily unreachable production machines and suppress repeat startup calls after activation. Medical considers sensor-visible mindless patients after crew. Closed a failed-open path in the inherited paper UI.
Done: Exempted treatment, lobby and patient rooms from trespass. Skip unattended copies. One shared ten-minute billing window per crew record, falling back to the person. A Suspect status caused by the fine no longer counts as walking out. Peacekeeper patrols withdraw from ordinary self-defence. Automatic standing Security replacements wait two minutes, then four and eight after repeated losses. Existing officers can fill vacancies.
Checked: BYOND 516.1693 under QEMU with CBT and UNIT_TESTS. Zero errors and four warnings. All 231 focused AMAS tests passed on runtimestation_minimal after one emulator worker-thread failure and a direct DreamDaemon retry. Clean run marker present. No map icon changes. Used cached UI assets. Three tests now supply missing map fixtures for hallways, a station redemption machine and a station fabrication site.
Not checked: Live Delta round, full suite, paper window exhaustion, Windows client. Existing include-order check still fails at tgstation.dme line 10772. Booking, prisoner belongings, the trapped roboticist, S-4 and SWAT ferry behaviour remain open. Pink prompt is separate on bimbo-finale.
Decisions: Search grows from 60 steps and 6,000 tiles to at most 120 steps and an 18,000 tile spread budget. No change to engine safety, player skin selection, emergency staffing or existing fines.
Waiting on: Delta playtest. Use a Throngler copy in Treatment. Check both copies get zero fines. Check a real restricted visit with two officers bills once. Verify Cargo sprites, marked deliveries and the mining report beyond 144 digs. Check Pun Pun on sensors beside an injured crew member. Reopen the same paper repeatedly.
Next: Export behaviour while blocked. Check the last failed route, frontier counts and emitter report. Record a revival only if an eligible patient reaches a bed and the paramedic fails there.

## 2026-12-21 fix/byond-1693-startup | Skip invalid global names
Done: Skip non-text entries before indexing global.vars at all six enumeration sites. Based on Snapshot 32. No dependency change.
Checked: Reproduced master.dm line 116 on 516.1693 using the Bimbo checkout. An instrumented copy saw 38 non-text keys and 4,021 valid names. With the guard, both checkouts completed runtimestation_minimal on 516.1693 under QEMU with CBT and UNIT_TESTS. Snapshot 32 passed 8 reference tests. The separate Bimbo checkout passed its 31 tests plus static reference lookup. Both compiled with zero errors and four warnings. Map icons unchanged on Snapshot 32.
Not checked: Windows login, full station round, full suite, live controller recovery or a fresh UI build. Used cached TGUI bundles. Snapshot 32 already fails include order at tgstation.dme line 10772 (amas_globals before amas_brain). One emulator launch failed creating a Rust thread. The retry with one worker per pool passed.
Decisions: Preserve the 1689 pin, all text lookups and existing exceptions. No changes to verb metadata, login, AMAS or Bimbo. Test focus and diagnostic logging stayed local.
Waiting on: Windows playtest using matching 516.1693 compiler and server.
Next: Verify lobby, reconnect and round start. Keep the fix separate from gameplay changes.

## 2026-12-15 codex/flowers-test Production wing playtest corrections
Done: 2043dda7 on the combined branch, also 21f3d515 on codex/lavaland-boulder-line. These supersede the layout, relay and payout details below. Take one copy. The station boulder conveyor and its switch retire at round start. The production wing has a gap after the matrix, the refinery at (156,40), then the smelter at (157,39) facing south. Removed two intake belts and the bin. A wrench now releases the relay. Anchored processors on the same deck and in the same area can use it. The old three-tile radius missed the moved smelter. Examine the console for individual processor output and swipe to choose a point amount.
Checked: BYOND 516.1689 with CBT and UNIT_TESTS compiled with zero errors and four existing warnings. Include checks passed. Compared six modified map tiles, checked conveyor groups on 15 station maps and verified the recolored GPS sprite including both working frames. An isolated BYOND harness with stubbed surroundings checked belt cleanup, moving the relay, indicator changes and partial, stale and repeated claims.
Not checked: A live Delta round and the full unit suite. The previous emulated server retry stalled during startup.
Decisions: The two-frame blue light indicates an active silo connection. A machine can still output sheets when the silo rejects a deposit. Moving the relay into another area transfers coverage there.
Waiting on: Start a fresh Delta round. Check Cargo after round start, then run a mixed boulder, partially withdraw points and move the relay with a wrench.
Next: Keep the station ore redemption machine and silo unchanged. The sprite generator is in tools/maverick_icons/material_relay.dme.

## 2026-12-15 codex/flowers-test Lavaland production, working botanists and recording integrity
Done: Integrated three independent branches based on playtest d20efe05. Use this branch as a combined test, or take the three feature branches below individually. Do not apply both sets.

- codex/lavaland-boulder-line (cb91eb20) replaces the old Lavaland production setup with the standard matrix, refinery and smelter on the mining_internal conveyor. Start the belt and enable automatic retrieval at the matrix. The relay owns the default silo connection. When it loses power or is gone the normal machines drop sheets locally. The console reports local tapped vents, fully processed boulders and unclaimed points. Swiping drains the same balances as the machines. The station-side line retires at round start on maps with this replacement. Station ore redemption, silo and silo art are unchanged.
- codex/amas-click-ids (cc024a3a) captures action_id and for_t per callback. New readers should join by action_id within each recording. Old macros only have timestamps, which can be ambiguous. Timed events still have their original schema.
- codex/botany-supply (df82633f) issues a real plant bag at setup, stops silently replacing it, balances working fridges within the preferred department, and uses spare crops for biogenerator subtypes. Kitchen targets include active requests. Only spare standard produce is fuel. The worker takes it from its bag or hydroponics fridges, loads an idle machine and starts its normal process. Lowest percentage first, up to five items per trip. Stop at the UI's max_visual_biomass, with at most the last indivisible crop overshooting. The machine awards biomass through its normal process.

Checked: BYOND 516.1689 with CBT and UNIT_TESTS compiled with zero errors and four warnings. The TGUI build passed. Verified the three branches reproduce the combined source tree. Both include-order checks passed. Compared the Lavaland grid and areas against the base, including the labor camp. Eight tile definitions changed. Checked all 16 station maps with mapped boulder lines, including Tramstation's off-belt smelter. Isolated BYOND checks with stubbed surroundings exercised the actual click callbacks, point depletion, surplus calculation, machine selection and final partial batch.
Not checked: The first full test run aborted on a native thread allocation failure under emulation. A live Delta round, relay appearance in game, long-run performance and full departmental interactions.
Decisions: The local layout is in Lavaland.dmm. Keep its eight tile edits when syncing. The relay uses an existing yellow tank-holder sprite recolored in DM. The console uses examine and interaction text. Conveyor infrastructure stays on station. Biomass work covers Hydroponics and Kitchen rather than sending botanists across the station. No automatic withdrawal from kitchen fridges or processing of player-loaded batches.
Waiting on: Playtest Delta. At the mining wing, check auto mode with a tapped vent, one mixed boulder through both machines, points claimed directly then by ID twice, relay power loss and restoration. Validate the station ORM still works. In Hydroponics, place two fridges and an organic printer, request apples during a delivery, check the machine fill bar and inspect the worker's real bag after interruption. Record a door click immediately followed by a floor click.
Next: Duet can continue the janitor, mining travel, engineering and obstruction work already queued. The miner still delivers ordinary ore to the station ORM. Consider a distinct outpost duty to inspect and activate the boulder line, plus retrieval of replacement bags from real storage. Check the pending cargo and MULE branches separately. The general loadout audit and physical water and nutrient supplies are still open.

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
## 2026-12-13 starting-id-in-pda ID card starts inside the PDA
Done: after a job spawns (roundstart and late join), the ID card moves into the person's PDA and the PDA is worn in the ID slot. It finds the PDA wherever the job put it (belt, pocket, hands or bag) and skips synth brain PDAs. No PDA, or a wallet already in the ID slot, leaves the card alone. If the PDA cannot be worn, the card goes back in the ID slot. Config switch `MAVERICK_ID_IN_PDA`, on by default.
Checked: unit test `starting_id_in_pda` covers a belt PDA, a PDA in the bag, a prisoner with no PDA, and a second run. Ticked file enforcement passes.
Not checked: not seen in game. Jobs that spawn odd PDAs (synth internal computers, loadout PDAs) only reasoned about.
Decisions: the card is put in quietly (no insert sound), so a full arrivals shuttle does not click at once. A PDA still in the bag is taken out and worn.
Waiting on: leadership playtest.
Next: the gear spawn location options she asked to fill out are a separate backlog item.
## 2026-12-13 admin-rejoin-character Admins can late join again as a played character
Done: with ALLOW_RESPAWN 2, an admin who picks a character they already played this round gets a Yes/No prompt to use their permissions and join as them anyway, like the respawn wait bypass. The join is logged with log_admin. Players without admin rights get the upstream refusal as before.
Checked: ticked file enforcement. Compile in CI.
Not checked: no unit test (the prompt is a tgui alert). Not seen in game.
Decisions: R_ADMIN is the right needed, matching the respawn wait bypass.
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
## 2026-12-13 copy-status-panel Copy Status verb
Done: OOC verb "Copy Status" opens a window with the Status tab as plain text in a read-only box, so it can be selected and copied without the panel's refresh clearing the selection.
Checked: unit test copy_status_text covers link labels and same_line joins. CI is the compile check.
Not checked: the window in game.
Decisions: a verb in the OOC tab instead of a button inside the stat panel, which would need statbrowser JS edits to an upstream file.
Waiting on: leadership playtest.
Next: none.
## 2026-12-13 fashion-armor-vest Recolourable armor vest
Done: `/obj/item/clothing/suit/armor/vest/fashion`, the stock slim vest rebuilt as GAGS: colour 1 plates, colour 2 straps and seams, black outline fixed. Same armor as the stock vest. Not in the loadout: leadership wants it to come only from a bimbo's worn armor vest (bimbofication or Makeover), which the bimbo PR handles. Layers come from `tools/maverick_icons/fashion_vest.py`; the map preview sheet is rendered at the default colours and the type sets NO_NEW_GAGS_PREVIEW_1, so no map icon regeneration is needed.
Checked: unit test fashion_vest (armor matches, two colours on both configs, can be worn). Rendered the layers in three palettes and looked at them.
Not checked: in game look, digitigrade and taur bodies.
Decisions: default colours are LustWish pink on charcoal.
Waiting on: leadership playtest.
Next: the gear spawn location options she asked to fill out are a separate backlog item.
Next: none. The bimbo PR (#129) adds it to the bimbo-coded list and does the swap.

## 2026-12-13 gunset-lock-protean-hud (#128) and bimbo-extras (#129) run-1 playtest fixes outside AMAS
Done: #128: emags break the lock on every locking gun case, and wear plus a broken lock now show on examine from the shared guncase lock (the signature case copy of those lines is gone). The protean suit core reports a real cell state so the finer charge bar draws. #129, on top of #89: Makeover action (GAGS menu on any recolourable item in reach), pink onset glow, own confusion icon, Bimbo PDA theme with a heart background.
Checked: unit tests `guncase_lock` and `bimbo_extras` written; tgui built locally and the theme compiles. DM compile and tests left to CI (no BYOND in the container).
Not checked: nothing seen in game. The protean bar and the glow need eyes.
Decisions: emag works on signature cases too. The Bimbo theme is open to everyone like Bird and is applied automatically on the reality overwrite. Makeover starts from the item's current colours. Confusion sprite is a placeholder (generator in `tools/maverick_icons/bimbo_confused.py`).
Waiting on: leadership playtest in the next batch; #129 merges after #89.
Next: none planned.
## 2026-12-13 starting-id-in-pda ID card starts inside the PDA
Done: after a job spawns (roundstart and late join), the ID card moves into the person's PDA and the PDA is worn in the ID slot. It finds the PDA wherever the job put it (belt, pocket, hands or bag) and skips synth brain PDAs. No PDA, or a wallet already in the ID slot, leaves the card alone. If the PDA cannot be worn, the card goes back in the ID slot. Config switch `MAVERICK_ID_IN_PDA`, on by default.
Checked: unit test `starting_id_in_pda` covers a belt PDA, a PDA in the bag, a prisoner with no PDA, and a second run. Ticked file enforcement passes.
Not checked: not seen in game. Jobs that spawn odd PDAs (synth internal computers, loadout PDAs) only reasoned about.
Decisions: the card is put in quietly (no insert sound), so a full arrivals shuttle does not click at once. A PDA still in the bag is taken out and worn.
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
## 2026-12-13 fashion-armor-vest Recolourable armor vest
Done: `/obj/item/clothing/suit/armor/vest/fashion`, the stock slim vest rebuilt as GAGS: colour 1 plates, colour 2 straps and seams, black outline fixed. Same armor as the stock vest. Not in the loadout: leadership wants it to come only from a bimbo's worn armor vest (bimbofication or Makeover), which the bimbo PR handles. Layers come from `tools/maverick_icons/fashion_vest.py`; the map preview sheet is rendered at the default colours and the type sets NO_NEW_GAGS_PREVIEW_1, so no map icon regeneration is needed.
Checked: unit test fashion_vest (armor matches, two colours on both configs, can be worn). Rendered the layers in three palettes and looked at them.
Not checked: in game look, digitigrade and taur bodies.
Decisions: loadout locked to security roles, following the rule that dedicated armor vests are access restricted. Default colours are LustWish pink on charcoal.
Waiting on: leadership playtest and a call on who can take it in loadout.
Next: once the bimbo PRs merge, add it to the bimbo-coded outfit list.
Decisions: default colours are LustWish pink on charcoal.
Waiting on: leadership playtest.
Next: none. The bimbo PR (#129) adds it to the bimbo-coded list and does the swap.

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
Waiting on: leadership playtest.
## 2026-12-13 storyteller-untether Storyteller vote ignores player count
Done: `modular_~maverick/code/modules/storyteller/untether_population.dm` clears every storyteller's population_min and population_max before the vote builds its list, so every votable storyteller is offered at any population.
Checked: unit test `storyteller_untether` gives Gamer an impossible population window and checks that every votable storyteller is offered and no admin-only one is. Ticked file enforcement passes.
Not checked: the vote has not been seen in game.
Decisions: Extended and Enemy Within stay admin-only (votable = FALSE). The no-repeat rule on last round's storyteller type stays. No config toggle.
Waiting on: leadership playtest and any answer on Extended and Enemy Within.
Next: none.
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
Waiting on: leadership playtest.
Next: none.
## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
## 2026-12-30 amas-snapshot128-crew Crew bugs from the second snapshot 128 round
Done: a death in custody logs "Custody ended: X died in Y before reaching Z", not "Done" (new `outcome()` task hook). Paramedics prefer medbay's morgue, recheck they still have the body, step off the tray and never close it on anyone else. Cold room plastic flaps (`require_resting = FALSE`) no longer count as a wall in `amas_edge` and `amas_can_stand_on`: on Delta the cold room's way out is a maintenance hatch with those flaps, so crew there read as shut in and the core kept opening the delivery windoor back into the same room. A part of the unit's own room it cannot walk to (a stage behind railings and curtains) is found after two give-ups, skipped, and not counted toward being stranded. Shut-in notes name each door and why. Trespass exit picks a hallway over maintenance, holds the door, and says "Exit opened for X. Please leave Y." Patching up stops cuts with no wound behind them and logs the bleed rate. Officers bring their built-in suit back up after an EMP.
Checked: `amas_snapshot128_notes.dm` (8 tests). A Delta probe showed the cold room hatch edge came back null; soak 16 showed the windoor loop and the theater stage.
Not checked: Theater and cold room in a live round.
Decisions: dropped a "can I get back out" check before asking the core to open a door; it stranded janitors who rely on the core to get into a room and back out.
Waiting on: leadership playtest.
Next: retest on Delta per Codex's plan. Seven tests (cargo lifecycle, geofence, strike shuttle x4, roboticist fetches) fail locally with and without this work; playtest CI passes them.
## 2026-12-30 amas-snapshot128-notes Leadership's notes on the crew fixes (PR 203)
Done: officers never tell the head of security or captain to leave (`amas_security_command`). The trespass exit door says "Opening for <officer>". Officers shoot biting creatures from range and back away once they are close (`back_away_from`). A creature biting an officer calls backup. `pull_back` also flees creatures. `amas_soak.sh` adds `SSDECAY_DISABLE_NESTS` to match the live config, since the soak spiders were Skyrat decay nests.
Checked: `amas_snapshot128_notes.dm` (12 tests). Delta soak with nests off: no spiders, 1 of 26 stuck (a miner at the necropolis).
Not checked: officers against an event's spiders in a live round.
Decisions: only security's own commanders are exempt from trespass checks; other heads of staff are not.
Waiting on: leadership playtest (PR 203, Needs Playtest; the playtest task stacks it).
Next: leadership's other notes (voidwalker hunting, bomb cleanup, atmos refill) belong to other tasks.

## amas-nests (Dec 30, PR 210, base project/playtest-ci)
- Leadership turned maintenance creature nests on: `SSDECAY_DISABLE_NESTS` commented out in `config/skyrat/skyrat_config.txt`.
- `amas/security/nests.dm`: crew report nests near their work and keep clear; officers shoot nests from range (`clear_nest`).
- Heads of staff pass in their own department (tested in `heads_own_department`).
- Delta soak 21, nests on: 5 nests cleared, 3 spiders all round, no officer lost, 1 of 28 stuck (an escort jam at the Labor Shuttle Dock, freed itself).
- CI on the playtest base: every map fails one runtime, the `items/_item` map icon in `icons/map_icons/` is out of date. It is not from this branch.

## amas-suits-routes (Dec 31, PR 210)
- Built-in MODsuits fold unless a module or hazard needs them: `manage_built_in_suit` in `amas/built_in_suits.dm`, run from `think()` and on each move. Parts overslot the unit's own clothes now.
- Own-access routes: `amas_core_doors_planned` in `amas/pathing.dm`. JPS plans are strict. `path_failed` replans once with core doors allowed for that target.
- MULEbot drop squares ignore border objects not on the beacon's edge (Meta engineering).
- Meta soak 22: no stuck science unit. One miner was stuck 18 minutes failing to reach the docked mining shuttle (NMC Phoenix) through the Mining Dock cycling airlock. That is not fixed yet.

## amas-bossrush145 (Dec 31, PR 210)
- Medbay loop: medics skip a loose attacker (`care_withheld_from`); officers stop shooting anyone down, in stasis or cuffed (`amas_out_of_fight`); a cuffed prisoner on a bed stays while in crit (`free_from_bed`).
- All clear: `end_lock_on` moves a squad to the next live lock-on, keeps it on while `amas_fleshmind_active()`, and sounds ALL CLEAR only when `threats_remain()` is false.
- Strike shuttle: crowbars for all, one S-4 breaching charge per enforcer (`security/breaching.dm`). The search clock starts when a member steps off (`note_disembarked`). The straggler clock starts at recall, and a unit with no route back leaves another way.
- Threats: looted syndicate suits book "Carrying syndicate gear" at 2 stars unless `amas_threat_backed_up` (earlier stars, hidden name, weapon out).
- Death warrants cite `amas_warrant_grounds` from the charge sheet. MaxTac medbeam stays off a crossing (`amas_medbeam_would_cross`). ERT commander: Desert Eagle, 2 magazines, telescopic shield, raised beside one-handed guns.
- Officers with a working gun back off and shoot instead of swinging; `note_melee_fallback` logs why when they swing.
- Tests: `amas_bossrush145_notes.dm` (12 tests).
- Not traced: a response team sent for a single contact. Robotics bunching root cause not confirmed (repaired officers stood "heading back" with no route failures logged).
- Waiting on leadership: stolen ID weapon permits, mindshield firing pins on higher ERT tiers, MaxTac repair-only implant.
- Janitors (Dec 31 note): `brains/janitor_vermin.dm`. Rat nests are reported on the service channel and broken up by janitors (`clear_rat_nest`); officers skip reported rat nests. Dead non-pet creatures up to human size go to the nearest disposal bin (`bin_carcass`). Exterminate now follows rats a few tiles into maintenance.
- Leadership's Dec 31 answers: `amas_threat_backed_up` is now earlier stars or any antag datum (allowed hidden knowledge). Stolen IDs: `SSamas.id_doubts`, started by `note_id_doubt` in weapon_check; a card stops counting as a permit after `AMAS_STOLEN_ID_NOTICE_TIME` with the face showing another name.
- Merged playtest snapshot 169 (0bbbde91), which fixed the electric welder map icon and the "the Bar" spoken-name test that failed CI on every map.
