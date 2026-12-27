# Build, lint, test and CI

Read `maverick/notes/known-issues.md` first for native library setup and expected local test failures.

## Versions

`dependencies.sh` pins BYOND 516.1694, rust-g 6.2.0, dreamluau 0.1.2 and SpacemanDMM suite-1.11. CI and the install scripts read it. Keep the quoted BYOND version in `.tgs.yml` synchronized. For local Windows builds, check the DreamMaker version in the build log.

## Build

- Leadership (Windows): `.\BUILD.cmd` in the repo root. It runs `tools/build/build.bat`.
- Linux: `tools/build/build.sh`. `tools/build/build.sh --help` lists targets. The build skips steps whose inputs did not change; `modular_~maverick/**` is in the inputs list (a MAVERICK EDIT in `tools/build/build.ts`).
- Pass defines after the target: `tools/build/build.sh dm -DCBT -DUNIT_TESTS`.

A fresh Linux container has no BYOND. Set it up once:

```bash
bash tools/ci/install_byond.sh
source $HOME/BYOND/byond/bin/byondsetup
bash tools/ci/install_rust_g.sh
bash tools/ci/install_dreamluau.sh
```

## Unit tests locally

1. Compile with `-DCBT -DUNIT_TESTS`. Do not use `-DCIBUILDING` locally; `AGENTS.md` notes that it skips most tests in a local run.
2. `tools/ci/run_server.sh runtimestation_minimal` (or another map name from `_maps/*.json`).
3. Results: `data/unit_tests.json`. Status 1 is a failure, 2 is skipped. Failures only: `jq 'to_entries | map(.value | select(.status == 1))' data/unit_tests.json`
4. The run writes into `ci_test/`. Copy any changed map icons from `ci_test/icons/map_icons/` to `icons/map_icons/` and commit them, then delete `ci_test/`.

A clean run of `runtimestation_minimal` is about 458 passed, 14 failed, 9 skipped. The 14 are listed in `known-issues.md`.

Unit tests and CI use `tools/ci/ci_config.txt` as the whole config. `config/maverick/maverick_config.txt` is not read, so every Maverick entry runs at its code default. See [config.md](config.md).

## Write a unit test

- File: `code/modules/unit_tests/~maverick/<name>.dm`, a `/datum/unit_test/<name>` with a `Run()` proc.
- Include it in `code/modules/unit_tests/_unit_tests.dm`, inside the `// MAVERICK EDIT BEGIN - Maverick unit tests` block, in sorted order. The include checker does not scan subfolders, so a forgotten include means the test silently never runs.
- Use `allocate(type, loc)` so the test framework cleans up, and `TEST_ASSERT`, `TEST_ASSERT_EQUAL`, `TEST_ASSERT_NULL` and friends. For a human, use `/mob/living/carbon/human/consistent` (a lint rule enforces it).
- Example: `code/modules/unit_tests/~maverick/gunset_catalog.dm`. AMAS has one on the playtest branch: `amas_units.dm`.

## Lint before you push

These are the CI linters that catch Maverick changes most often. Run them from the repo root:

```bash
# tgstation.dme include order (also reads maverick/angle_grinder.txt on the playtest branch)
python3 tools/ticked_file_enforcement/ticked_file_enforcement.py < tools/ticked_file_enforcement/schemas/tgstation_dme.json
python3 tools/ticked_file_enforcement/ticked_file_enforcement.py < tools/ticked_file_enforcement/schemas/unit_tests.json
# Grep rules: tabs not spaces, LF line endings, trailing newline, proc refs, LOWER_TEXT and more
bash tools/ci/check_grep.sh
# Every file referenced from the dme exists
bash tools/ci/check_filedirs.sh tgstation.dme
```

`check_grep.sh` needs ripgrep (`bash tools/ci/install_ripgrep.sh`). DreamChecker (`bash tools/ci/install_spaceman_dmm.sh dreamchecker`, then `~/dreamchecker`) catches type errors without a full compile.

## What CI runs

`.github/workflows/ci_suite.yml` runs on pushes to `master` and `project/**` branches, and on PRs that target `master` or `project/**`. A PR based on any other branch gets no checks.

- **Run Linters** (`run_linters.yml`): the checks above, plus define and trait sanity, DreamChecker, OpenDream, map checks when a `.dmm` changed, icon cutter, DMI tests, changelog format, tgui lint.
- **Compile Maps**: every map compiles.
- **Integration Tests**: a build with `tools/build/build.sh --ci dm -DCIBUILDING -DANSICOLORS -Werror`, then the unit tests once per station map in `_maps/*.json` (maps with `exclude_from_ci` are skipped). `-Werror` makes compiler warnings fail the build.
- **Completion Gate**: green only if all of the above passed. This is the check to read.

To run CI on the whole playtest build, push the same commit to a `project/` branch. `project/playtest-ci` exists for this: `git push origin playtest:project/playtest-ci` (a plain push, so it must fast-forward). That branch has no PR; look at the Actions tab, or `gh api "repos/NanoCats/MaverickStation/actions/runs?branch=project/playtest-ci&per_page=3"`.

Separate workflow: `check_bt_compiled.yml` checks that behaviour tree JSON (`*.bt.json`) matches its compiled copy in `build/behavior_trees/`. After editing a `.bt.json`, run `python3 tools/build_bt.py` and commit the compiled file too.

## CI gotchas

- Map icons: change an item's look and the test run regenerates `icons/map_icons/`. Commit the regenerated icons or CI fails.
- `create_and_destroy` flakes in CI, upstream too. One rerun is fine; a second failure is real.
- `-Werror` in CI: a compiler warning that is harmless locally fails CI. Only `defined but not used`, `loop_checks` and `TG0001` are ignored (`setup_build_artifact.yml`).
- Several Bubber workflows are disabled on purpose; see `maverick/disabled_workflows.md`. Changelog workflows are off, but PRs with player-facing changes still need a `:cl:` block.
