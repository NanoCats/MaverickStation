# Duet — Snapshot 41 follow-up

Playtest base 2932cc9. The evidence below is from the director's Delta round on Snapshot 40. Times use the log clock. The export covers 44 units at round time 01:05:08. The logs continue beyond that point.

## Before sign-off

The Snapshot 41 test build compiled under BYOND 516.1693 with 0 errors and 4 warnings. The executor stopped before final results could be recovered. Rerun AMAS and MULE tests on Delta and Minimal Runtime Station. An earlier, partial build on MetaStation failed amas_built_in_suit_paramedic at amas_atmospherics.dm line 20. Verify whether QDEL_IN(src, 0) has actually fired after the test's sleep(1) during a busy round. Check that the detached suit cannot be used. Don't weaken the assertion without checking the lifetime. No Delta end-to-end pass claimed.

## First priority — response and custody

**7, 10, 15.** All 44 charge lines were against Unknown. The first five-star charge came at 23:14:01. The Monarch docked at 23:15:40. Its departure report confirms both officers walked off. A sixth star was recorded at 23:24:37. Both officers stood down at 23:44:24. Only two ferry seats were exercised.

Crime stars, response wave and MaxTac lock-on are separate in Maverick. A sixth crime star alone did not summon MaxTac. The second wave waited for all first responders to go down. ERT and SolGov are alternatives.

1. Select ERT on the escalation panel. Let the first officers live and obstruct their route. After the response window, generate another witnessed assault. Verify exactly one ERT dispatch.
2. After the next muster and response window, repeat for MaxTac. Repeat with SolGov. A lost team should still advance normally. Theft, silence, custody and a live MaxTac team must not advance on this timer.
3. The new trigger requires fresh violence. A stranded officer with no further reports still needs a dispatch attendance check and reassignment. Audit the existing two-to-eight-minute standing replacement delay alongside watchdog fabrication and adoption. Avoid sending individual replacements back into a known loss area.
4. The prior round had 21 destroyed units in the export. Track service loss and recovery capacity separately from occupied staffing slots.

**4, 9, 11–13, 16.** Rusty's log shows one baton stun at 23:16:12 and cuffs at 23:16:22, followed by route failures. Verify neutral theft wording, passive escort, no fresh surrender commands for a cuffed suspect, cancelled escort releasing its pull, stars and music silenced during custody, and resumption after escape. Inherited living.dm execute_resist excludes TRAIT_RESTRAINED from grab resistance. Test uncuffed, pinned, cuffed and dragged separately before changing that shared rule. Check a critically damaged station officer completes retreat without reacquiring the suspect immediately.

**17, 19, 20.** Murphy remains outstanding. Maverick brains/security.dm setup_body and get_gun currently depend on an energy service gun for nonlethal mode. Preserve that capability and test paid magazine replacement and dry-silo behavior. Check Beepsky with a known Arrest record as a control. Compare visible face, masked suspect with stolen ID, then unmasking on a working camera while actively tracked. Confirm earlier crimes reach the named record exactly once, and a stolen ID by itself never convicts its owner. Voice attribution remains a design decision.

## Recovery and staffing

**2, 3.** Pun Pun pulled an arrivals alarm at 22:43:14. A reset in that area came at 22:44:20. The second Atmos tech arrived at 22:44:48 for three fire alarms, zero burning tiles and zero air alarms. Test two panels with the first unreachable. Consider distinguishing repeated pulls from active fires for staffing. Keep firelock safety checks.

**14, 24.** Medical body recovery excludes machines. Check Robotics and brig medical as well. Emily spent 30m18s on a single self-repair. Reproduce recurring damage, electrical wounds, overheating and organic burns. Queue a downed borg behind the roboticist. Confirm she yields after four non-improving follow-up passes and retries later. Support is partial. Fractures, infection, missing parts and recovery when the sole paramedic or roboticist goes down still need work.

**6, 27.** Test the janitor with a full pack during tool switches. The hand-freeing fallback now protects the mop and trash bag. Check initial equipment overflow, stuns and disarms separately. Verify idle airlock clearance and deliberate standby orders.

## Mining, Engineering and Science

**25, 26, 29.** MINE-817 bought and fitted a PKA damage upgrade at 23:02:28. Both 817 and 494 defeated a goliath earlier. 817 died at (152,45,3) at 23:05:32. The exact lava entry step is unconfirmed. After restoration the duplicate standing post triggered a misleading recall. The miner failed 15 times to reach the factory and was crushed by the shuttle at (150,23,3) at 23:53:52.

Test a restored miner with a replacement already staffed, a returning shuttle with a miner on the empty pad, two miners sharing a single entrance, and a rejected boarding square at (186,154,2). Check whether an obstructed last step or forced movement can still strand one. Watch for firing and retreat oscillation. The Materials percentage measures recent deposits, not silo reserves. Regular damage, charge, evacuation, storm and empty-trip retry rules remain. Check for stale cooldown reasons after interruptions.

**21, 22.** ENG-884 had three aimed, three welded and one running. The export shows repeated route failures to plating (78,125,2). Block a planned destination, confirm the engineer skips the haul during backoff, then clear it. Retest rod damage after pressure returns. Track sealing, flooring and debris as separate completion checks.

**23, 28.** Put an upgradable holopad beside Science and eligible production equipment farther away. Verify station boulder machinery, ammo workbench, lathe, ore redemption and exofab take priority. Off-station Science trips still need transport planning. Inspect and deconstruct a new AMAS borg, then verify a normal player borg is unchanged.

**Phasic costs.** The silo logged 89 .357 phasic casings for iron alone. Check the price, refusal with either rare material missing, actual deductions, and recycling for .357, .223 and junk phasic. The new base cost adds one SMALL_MATERIAL_AMOUNT each of diamond and bluespace per casing. Preserve the disabled .310 recipe.

## Remaining investigations

**1, 23.** Prepare brown Cargo Treads and distinct Science chassis options for leadership to preview. Preserve player choices.

**5, 8.** PDA light and intermittent examine failures lack a confirmed cause. Capture the first failed click, compare a standard object on the same tile, and record client output, interaction cooldown, power and living versus ghost state.

**18.** Three runtimes need separate reproduction. The operative_team.dm line 321 nuke assignment failed at 23:29:57 after admin conversion. Check with and without a bomb. At 23:52:10 carbon updatehealth read null.max_damage on Red Omni Hive with null location. At 23:56:41 a silicon camera registered area_power_change twice during MINE-242's Lavaland movement. Trace teardown and area transitions before suppressing any warning.
