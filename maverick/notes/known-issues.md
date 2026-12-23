# Known issues

Things that look like your bug and are not. Check here before you spend time on a failure.

## Build

- **BF-3: "invalid variable" compile error in a file you did not touch.** Fixed. It was a BYOND 516.1689 bug: an overflow in the compiler's variable table at about 65,468 variable definitions, with a random file and variable named as the victim. BYOND 516.1690 fixes it, Maverick pins 516.1694, and the spare-var workaround is gone. Compiling with an older BYOND stops at a clear error from `modular_~maverick/code/__HELPERS/byond_version.dm`. If you still see this error, check the BYOND version first. Do not add lint rules against `NAMEOF_STATIC`, `type::` or typed statics for it; two earlier theories blamed those and were wrong.
- **"bad index" at boot, Master never finishes initializing.** A BYOND 516.1690 compiler bug: once the game has about 65,500 variable definitions, the compiled `global.vars` gains a phantom null key, and looking that key up throws `bad index`. It follows the compiler, not the server. Every loop over `global.vars` skips null keys under a `MAVERICK EDIT` (master.dm, failsafe.dm, timer.dm, admin.dm, reference_tracking.dm, find_reference_sanity.dm). Still true on 516.1694: a headless test of the playtest branch found 38 null keys out of 4014, and without the guards the server never finished starting, on 1693 and 1694 alike. The count grows with the codebase (PR 147's smaller base had none on 1694). A new loop over `global.vars` needs the same guard. Codex's version on playtest (`fix/byond-1693-startup`) skips any non-text key with `if(!istext(key)) continue` at the same six places; when PR 147 meets playtest, keep one guard per loop, not both. Direct reads like `global.vars["name"]` are fine. Details and a standalone reproducer: `maverick/notes/byond-1690-boot.md`.
- **BYOND 516.1690 server crash (segfault) during Atoms init.** Fixed by BYOND 516.1692. On 516.1690 every CI map crashed DreamDaemon inside SSatoms, right after the first `/obj/item/gun/energy/e_gun` built its charge meter overlays (a mutable appearance copy bug that 516.1691 and 516.1692 fixed). The diagnostic commits were e2ad1435 through febd7e60 on `claude/project-thread-di9g8o` (reverted). Do not go back to 516.1690.
- **BYOND 516.1691 compiler hang.** DreamMaker 516.1691 never finishes compiling Maverick (CI stops it at 5 minutes; 516.1692 takes about 30 seconds). 516.1692 fixed a compiler hang on some `?.`, `?:` and `?[]` expressions. Skip 516.1691.
- **"label must be associated with a loop" on `continue <label>`.** BYOND 516.1690 and later (still open on 516.1692 in a BYOND bug report) refuse `continue` to an outer loop's label from inside an inner loop. `break <label>` still works. Use a flag, `break` the inner loop, then `continue` the outer one.
- **Server segfaults at startup, or "undefined symbol: rg_git_revparse" / "dmi_read_metadata".** The native libraries are missing (common after a container restart). Rerun `tools/ci/install_rust_g.sh` and `tools/ci/install_dreamluau.sh`.
- **Include out of order.** The linter checks that `tgstation.dme` is sorted. Run `python3 tools/ticked_file_enforcement/ticked_file_enforcement.py < tools/ticked_file_enforcement/schemas/tgstation_dme.json`.

## Local unit test failures that are expected

A clean local run of `runtimestation_minimal` is about 458 passed, 14 failed, 9 skipped (status 2 in `unit_tests.json` means skipped). The 14 are:

- Screenshot tests (`screenshot_*`, `cardboard_cutouts`, `transformation_sting`): no reference images in a local run.
- `create_and_destroy`: "Unable to find a blobstart landmark" for the nuke disk. Locally every atom runs on one map that has no blobstart.

Also seen, not every run:

- `job_display_order` when the Human AI station trait rolls (Human AI and AI share a display order). Also fails on master.
- On Delta: `plane_layer_sanity` (a stray flick_visual) and `monkey_business` (an ambient showering timer runtime).

Anything else that fails is assumed to be caused by your change until you show it is not.

## CI

- CI only runs on PRs that target `master` (or a `project/` branch). A PR based on another branch shows no checks. To test the whole playtest build in CI, push it to `project/playtest-ci`.
- Map icons: the test run regenerates `icons/map_icons/`. If you changed an item's look and did not commit the regenerated icons, CI fails.
- `create_and_destroy` also flakes in CI, upstream as well. One rerun is fine. A second failure is real.

## GAGS

- The Carwo guns (except the Ystervark) use layers that store slightly tinted pixels, so their default matches the original art exactly. The price is a faint blue tint on recolours. Leadership accepted this on 2026-12-09. Do not "fix" it.
- The Ystervark uses true greyscale layers plus white sheen layers. Its default lands within 2 points of the art.
