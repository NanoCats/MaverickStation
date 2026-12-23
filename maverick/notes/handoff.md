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

## 2026-12-23 claude/project-thread-di9g8o BYOND 516.1694 test
Done: pin moved to 516.1694 (guard still allows 516.1692). Docs and known-issues updated.
Checked: full CI green on 516.1694. Headless Metastation rounds (harness at 69c5d822): the playtest branch on 1693 and on 1694 has 38 null keys in `global.vars`, and with the guards stripped the server never finishes starting on either version. With Codex's guards, playtest on 1694 ran clean (142 of 147 energy guns cycled 10 times, no bad index). PR 147 on 1694 has no null keys and ran clean. So 1694 is safe, but it does not fix the null keys, and the guards must stay.
Not checked: a local compile or a live round with a player connected.

## 2026-12-20 claude/project-thread-di9g8o BYOND 516.1693
Done: pin moved to 516.1693 in `dependencies.sh` and `.tgs.yml`, docs updated. The version guard still allows 516.1692, which also passed.
Checked: full CI green on 516.1693 (two jobs needed one rerun after GitHub's runner hung installing system packages, before BYOND ran). The headless Metastation soak (harness at 78c13c28) matched master on 516.1689: 140 of 145 energy guns cycled 10 times, clean exit, same 4 config runtimes.
Not checked: a local compile or a live round with a player connected.

## 2026-12-18 claude/project-thread-di9g8o BYOND 516.1692 retest
Done: pin moved to 516.1692 in `dependencies.sh` and `.tgs.yml`. The version guard in `byond_version.dm` now stops anything older than 516.1692. Known-issues, build-and-ci, pitfalls and alternate_byond_versions updated.
Checked: full CI on 516.1692 is green. It compiles with 0 errors in about 30 seconds, and all 19 maps boot and pass their integration tests, so the 516.1690 energy gun crash is gone. A 516.1691 alternate build hung the compiler past CI's 5 minute limit, so 1691 is skipped. No `continue <label>` is left in the code (only `break <label>`), so the open BYOND labeled-loop bug report does not hit Maverick.
Soak (Dec 19): a temporary CI workflow ran a real Metastation round headless on 516.1692 and, for comparison, on master with 516.1689. Each fired, mode-cycled, drained and refilled 140 of the 145 energy gun types every 30 seconds for 10 rounds, then shut down cleanly. Both builds logged the same runtimes (only 4 roundstart_races config warnings), and the 5 CTF instakill guns throw on both because they need a CTF game. The harness is at commit 78c13c28 if it is needed again. Gotcha: with nobody connected the server sets `world.sleep_offline` after init and stops ticking, so a headless soak must set `Master.sleep_offline_after_initializations = FALSE` first.
Not checked: a local compile or a live round with a player connected. The TGS test fails on master too.
Waiting on: leadership's live round and sign-off. PR 147 stays a draft until then.

## 2026-12-16 claude/project-thread-di9g8o BYOND 516.1690 pin, BF-3 workaround removed
Done: BYOND pin moved to 516.1690 in `dependencies.sh` and `.tgs.yml`. Deleted the BF-3 spare vars (`bf3_spare_vars.dm` and two vars in `guncase_lock.dm`). Added `modular_~maverick/code/__HELPERS/byond_version.dm`, which stops a compile on anything older than 516.1690 with a clear error. Updated known-issues, build-and-ci, pitfalls, backlog and alternate_byond_versions. 516.1690 also compiles a phantom null key into `global.vars`, which broke Master at boot with `bad index`; all six loops over `global.vars` now skip null keys (MAVERICK EDITs). Codex's investigation notes and reproducer came over from `codex/byond-1690-boot`. 516.1690 refuses `continue <label>` aimed at an outer loop from inside an inner loop ("label must be associated with a loop"); `break <label>` still works. Rewrote the four upstream uses (gas_mixture.dm, ruins.dm, puzzgrid.dm, technologists_lectern.dm) as MAVERICK EDITs with a flag and a plain `continue`, and dropped the labels that became unused (unused labels are a warning, and CI builds with -Werror).
Checked: CI compiles clean on 516.1690 with no spare vars. With the null guards the bad index is gone, but DreamDaemon 516.1690 segfaults in SSatoms on every map (traced to the first energy gun, see known-issues). Include order checker passes. BYOND downloads are blocked in Claude sandboxes, so CI is the only compile.
Not checked: a local compile or a live round.
Decisions: the version guard is new; delete the file to allow older BYOND again.
Waiting on: a BYOND build that fixes the 516.1690 crash. Master stays on 516.1689 with the BF-3 spare vars.
Next: retest on the next BYOND 516 build; the reproducer in byond-1690/ is ready for a BYOND bug report if leadership wants one.

## 2026-12-16 codex/byond-1690-boot Investigation of #147
Done: See byond-1690-boot.md and byond-1690/repro.py. No game changes.
Checked: Both compiler and server versions crossed in a standalone test. Normal builds reached Reagents. The diagnostic UNIT_TESTS build hit a null key at 1977, then reached Reagents with a null guard.
Not checked: Full CI, a playable round or exact internal compiler IDs.
Decisions: Used the four loop fixes to make master compilable and kept the spare variables in that comparison.
Waiting on: No decision needed for the investigation.
Next: Guard the global.vars scans in the draft and run CI before upgrading.

## 2026-12-09 szot-gunsets (#80) Carwo and Szot gun catalogue
Done: every Carwo and Szot gun ships in a gunset. Single guns are private Goodies "Single-Packs" listed to weapon permit holders. Bulk and heavy guns are locked crates in maker livery. All of it is set in `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm` and nowhere else. A loadout custom name and description go on the gun, not the case. The Ystervark is recolourable without its orange bleeding into recolours.
Checked: unit test `gunset_catalog` enforces the catalogue rules. Full local suite clean apart from known issues. Ystervark default compared pixel by pixel with the original art.
Not checked: the Ystervark sheen layer has not been seen in game.
Decisions: the Lanca stays under Imports on the cargo budget, in a crate that opens with a weapon permit (leadership decision).
Waiting on: #80 merge when CI is green (approved by leadership).
Next: ammo bands, then the ammo colour survey (`tasks/ammo-colour-survey.md`).
