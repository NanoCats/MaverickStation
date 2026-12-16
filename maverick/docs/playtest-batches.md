# Playtest batches

Leadership tests gameplay on a local server, and a playtest round is the most expensive step. So features are tested in batches: many PRs in one build, one round, one sign-off.

## The flow

1. **One branch and one PR per feature.** The PR targets `master`, so CI runs on it. Label it `Needs Playtest` if it changes anything a player or admin can see. Docs and CI-only changes do not need the label. Trivial one-offs (for example switching off one upstream edit) can go through on their own.
2. **Stack the batch on `playtest`.** Merge each feature branch into `playtest`: `git switch playtest && git merge --no-edit origin/<branch>`. `playtest` is only a test build. It is never merged into `master`, and it is never force pushed.
3. **Check the combined build.** Resolve merge conflicts (see below), run the include checker, then compile and run the unit tests. Set the build number (step 4), then push `playtest` and push the same commit to `project/playtest-ci` to get CI on it ([build-and-ci.md](build-and-ci.md)).
4. **Set the build number last.** After the final merge, run `python3 tools/maverick/build_version.py next`, commit `version.dm`, then push. It takes the next unused snapshot number in `MAVERICK_VERSION` (`code/__DEFINES/~~~maverick_defines/version.dm`), like `26.1-snapshot-7`. The scheme follows Minecraft Java Edition and is explained in that file. The Build Name Check workflow fails a push to `playtest` or `project/playtest-ci` if game code changed after the number was set, or if the number was used before, because leadership quotes it in bug reports. When a batch is merged into `master`, set it to the drop number, like `26.1`, by hand.
5. **Hand it over.** Say the build number in the hand-over. Leadership pulls `playtest`, runs `.\BUILD.cmd`, and plays. Give leadership a checklist of what to look at, grouped by where she will be in the round, with exact names of prefs, verbs and items. Leave out any commit step.
6. **Fix on the feature branch.** A bug found in the playtest is fixed on its own branch (so the PR gets the fix), then merged into `playtest` again. Never fix only on `playtest`.
7. **Merge after sign-off.** When leadership signs off the batch, the batch's PRs are merged into `master` together. Merging needs her explicit go for that batch; `.claude/CLAUDE.md` lists what needs her sign-off.

There is a Claude skill for steps 1 to 5, `maverick-playtest-batch`, available in leadership's Claude sessions. It names helper scripts (`mergeall.sh`, `runtests.sh`) that live outside this repo, so they may not exist in your environment.

## Merge conflicts to expect

Every feature appends to the same few places, so the batch merge conflicts there:

- `tgstation.dme`: keep both include lines, in sorted order, then run the include checker.
- `config/maverick/maverick_config.txt` and `modular_~maverick/code/controllers/configuration/entries/maverick_config_entries.dm`: keep both entries. Putting a feature's config entry in its own file avoids the second one ([config.md](config.md)).
- `code/modules/unit_tests/_unit_tests.dm`: keep both includes, sorted.

Any other conflict means two features touch the same system. Fix it by hand, or move one of them to a later batch.

## Where the records are

- Open PRs and their labels: `gh api "repos/NanoCats/MaverickStation/pulls?state=open&per_page=100"` (REST only; GraphQL is blocked in Claude sessions).
- What is in `playtest` but not `master`: `git log --oneline --merges origin/master..origin/playtest`.
- Batch handover notes, checklists and leadership's playtest feedback live in the Claude project files (`maverick/playtest/`), not in this repo.
