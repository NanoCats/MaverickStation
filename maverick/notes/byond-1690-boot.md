# BYOND 516.1690 and the Maverick boot failure

Investigated 2026-12-16 against [draft PR #147](https://github.com/NanoCats/MaverickStation/pull/147). Base `24f43315`, draft `f8f44561`. Linux BYOND builds under qemu-i386. Full game compiles used `-DCBT` without `UNIT_TESTS`.

**Conclusion.** 1690 introduces a compiler regression reproducible outside Maverick. The normal draft reached subsystem initialization. The unit-test build failed on a null key, then passed the same early boot check with one guard enabled. See [the workaround](#a-way-forward-for-147).

## Standalone report for BYOND

**DreamMaker 516.1690 can emit a null entry in global.vars.** Iterating that list and looking up each key throws `bad index`. Direct reads on both sides still work. This reproduces without TG, maps, native extensions, macros, a global controller or even a user-defined static.

Run from the directory containing [repro.py](byond-1690/repro.py) in a Linux shell with BYOND on PATH.

```sh
python3 repro.py 65466 --prefix > repro.dme
DreamMaker repro.dme
DreamDaemon repro.dmb -invisible -close
```

The generator declares four plain globals, 65,466 ordinary fields in groups of up to 1,000 on separate datum types, then a fifth global. It never instantiates the padding types. It catches the exception so the next entry can be inspected. Expected 67 built-ins plus five globals. The two direct reads return 11 and 22 on both versions.

| DreamMaker | DreamDaemon | global.vars length | Result |
| --- | --- | ---: | --- |
| 516.1689 | 516.1689 | 72 | after_pad at 72 |
| 516.1689 | 516.1690 | 72 | after_pad at 72 |
| 516.1690 | 516.1689 | 73 | null at 72, after_pad at 73 |
| 516.1690 | 516.1690 | 73 | null at 72, after_pad at 73 |

The failure follows the compiler in both cross-version runs. All four runs printed the end marker. Some test servers needed termination after logging results under emulation. The evidence is the logged lookups, not the shutdown status.

```text
direct 11 22 length 73
slot 71 key 'before_pad' value 11
slot 72 null_key 1 exception bad index
slot 73 key 'after_pad' value 22
end
```

## What controls the failure

With two globals and 65,536 ordinary fields, distinct field names reproduce the null key at position 69. Reusing the same 1,000 names on separate types (`--reuse`) gives the expected 69 entries and no error. Both results held with and without field initializers. Simply counting declarations is insufficient.

For a closer boundary test, I fixed 64,000 distinct ordinary fields and varied only the count of extra globals between those fields and `after_pad`. I bisected the result and ran both adjacent cases. Use the same filename for both.

```sh
python3 repro.py 64000 --globals 1352 > b.dme
DreamMaker b.dme
DreamDaemon b.dmb -invisible -close
python3 repro.py 64000 --globals 1353 > b.dme
DreamMaker b.dme
DreamDaemon b.dmb -invisible -close
```

| Extra globals | User globals including the two sentinels | Observed length | Result on 1690 |
| ---: | ---: | ---: | --- |
| 1,352 | 1,354 | 1,421 | All keys readable |
| 1,353 | 1,355 | 1,423 | Null at 1,167 between m1097 and m1098 |
| 1,600 | 1,602 | 1,670 | Null at 1,166 between m1096 and m1097 |

The first bad build in that pair has 65,355 explicitly generated fields and globals combined. Even though only one global was added, two slots appeared. This boundary belongs to that generator and compiler. The extra entry can move. Do not hard-code an index or treat 65,355 as an engine limit.

## Maverick checks

1. Untouched master failed to compile with four outer-loop label errors at `gas_mixture.dm:540`, `ruins.dm:162`, `technologists_lectern.dm:433` and `puzzgrid.dm:114`. There was no unmodified 1690 binary to boot.
2. I substituted only those four files from the PR via an alternate DME. Both gun case fields and the spare datum field stayed. The build compiled with zero warnings and zero errors. With `runtimestation_minimal` selected, it passed the global scan and initialized nine subsystems through Reagents before the early boot check stopped. Four species configuration warnings produced runtimes. No bad index appeared.
3. For the draft I used the PR's DM inputs via an alternate DME. I added a diagnostic scan immediately before the subsystem search in `code/controllers/master.dm`. It records the length, counts entries and invalid keys, logs selected names and their neighbors, and optionally skips null keys in the original loop when launched with `skip-null=1`. This adds local variables and no globals. The checks use the same map selection and the same prebuilt TGUI assets.

| Draft flags | global.vars slots | Non-null keys | areas_by_type | Master | GLOB | SSatoms | First invalid key |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| -DCBT | 3,964 | 3,964 | 376 | 1,541 | 1,573 | 1,574 | None. Reached Reagents. |
| -DCBT -DUNIT_TESTS | 3,986 | 3,985 | 376 | 1,551 | 1,583 | 1,584 | 1,977 after exclusive_surgery_states |

These are one-based enumeration positions. They are far below 65,535. A separate probe verified that this list includes built-ins, plain globals, datum statics, type-level `var/global` and proc statics. Duplicate names can occur. Subtracting the 67 built-ins observed in the small Linux project gives estimates of 3,897 and 3,918 project entries. I cannot assign exact internal IDs or a complete compiler-wide variable count. DreamMaker's separate code tree export hit a locked resource file and crashed before completion. I discarded that partial count.

The diagnostic build with local unit tests compiled with four warnings. Before any tests ran, the first runtime was `bad index` in Master.New at the original line 116. Verb registration errors in `verb_metadata.dm` followed. Master scans all global keys before creating the subsystems and then creating the GLOB controller. An exception interrupts that sequence. This explains how valid names can have uninitialized values later. I did not establish that any named global was directly corrupted.

`GLOBAL_REAL` creates a plain global and `GLOBAL_VAR` uses a static on `/datum/controller/global_vars`. Neither mechanism is needed to reproduce the extra key. The standalone behavior suggests a compiler bookkeeping issue near a wider identifier boundary. The implementation detail is a hypothesis. Turning on tests changes more than the variable count. The standalone experiment isolates the count change.

## A way forward for #147

I relaunched the **same unit-test binary** with `skip-null=1`. It still logged the null at 1,977. This time it loaded the world and initialized nine subsystems through Reagents with no bad index before the early stop. The effective change inside the loop in `code/controllers/master.dm` was

```dm
for(var/global_var in global.vars)
    if(isnull(global_var))
        continue
    // Existing lookup and subsystem handling follows.
```

This is a tested early boot workaround. It does not repair the emitted table. Review all equivalent scans, especially `code/modules/unit_tests/find_reference_sanity.dm:177`, `code/modules/admin/view_variables/reference_tracking.dm:89`, `code/controllers/admin.dm:63`, `code/controllers/failsafe.dm:169` and `code/controllers/subsystem/timer.dm:338`. A direct lookup by a known valid name is a separate operation. Log unexpected null entries once so a future compiler fix is detectable.

Keep #147 in draft until the guarded build completes CI and a live round. I did not run the entire test suite, test every map, compile the exact CI flag combination, or repeat the unit-test variant with the spares kept. The normal build passed early startup both ways. There is no evidence here that deleting gameplay content or redesigning GLOB is necessary. Send the standalone generator and compiler/runtime matrix to BYOND. No production change is included in this investigation.
