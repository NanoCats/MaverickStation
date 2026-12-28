# Working on MaverickStation

MaverickStation is a private downstream fork of Bubberstation (SS13, BYOND/DM). Leadership owns it and makes every design call. This file is how work gets done here. Read it before any task. If it ever disagrees with `.claude/CLAUDE.md`, that file is leadership's own and it wins. The shared notes are in `maverick/notes/`; read `known-issues.md` before you build or test anything. The codebase map (where things live, how to override upstream, build and CI, AMAS) is in `maverick/docs/`, indexed from `CLAUDE.md`.

Each rule states its reason.

## 1. Before you build: propose, ask, stop

For any task bigger than a one-line fix:

1. Read the code first (section 2).
2. Write a short plan: what changes, which files, what the player will see, and what you will not touch.
3. Send the plan to leadership and stop. Build only after a yes.

For anything visual (sprites, colours, UI), the plan includes a rendered mockup of about three options (section 6). Leadership picks one, then you build it.

You do not need to ask about choices that are cheap to undo, such as a variable name or which file a helper goes in. Make the call, and say what you chose in the handoff. Ask about anything that is hard to undo, or that a player will notice.

Stay inside the task. Do not refactor, rename, reformat, move or delete anything the task did not ask for. If a change outside the task looks necessary, stop and ask. If you did something you did not plan, say so in the handoff.

**Why:** changes are tested in game, and a playtest is the most expensive step. A plan is cheap to review. A wrong build costs a playtest.

## 2. Find every definition before you change one

DM lets any file redefine a type's variables, and the last definition in `tgstation.dme` order wins. A type can be set in several files that override each other, so no single file shows its real values.

Before you change a type:

- `grep -rn "^/the/type/path$"` across the whole repo, including `code/`, `modular_skyrat/`, `modular_zubbers/` and `modular_~maverick/`.
- Read every hit, and check which one loads last.
- Check `parent_type` overrides. A type with `parent_type` set is not a child of the path it is written under, so it gets that parent's behaviour, including flags such as who may buy a cargo pack.

When a feature is spread over many files, pull its values into one file that loads last, and say in its header comment that it is the only place to set them. Example: `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm`.

## 3. Check facts instead of guessing

If a claim can be checked, check it before you build on it: read the proc, grep the define, run the code.

When you measure something, measure the right group. Pooling data from items that differ (for example guns with different default colours) gives wrong answers. Measure per item, per layer, then compare.

If you could not check something, say so in the handoff. Do not present a guess as a fact.

## 4. Change as little as possible, and keep it easy to undo

- Maverick code, icons and sounds go in `modular_~maverick/`, mirroring the layout of `modular_zubbers/`. The `~` makes the folder compile last, so our overrides win.
- Change upstream behaviour from outside it where you can: var overrides, proc overrides that call `..()`, signals, roundstart injection. Avoid map file edits, because upstream syncs overwrite them.
- To stop an upstream feature, switch it off: a config value, a define, an early return, `ORDER_INVISIBLE` on a cargo pack. Do not delete it. A switched-off feature can come back, and it causes fewer merge conflicts at the next upstream sync.
- When you must edit an upstream file, mark the edit with `// MAVERICK EDIT` (with BEGIN and END for blocks), so the next sync can find it.
- Colony gear (RCF gear, colony machines) must never be restricted from the station. Reject any upstream change that does this; keep the real fixes from it. See `maverick/upstream_vetoes.md`.
- No player-facing mention of Bubberstation. Keep license files, copyright notices and asset credits.
- One feature per branch. Small commits.
- Do not use `parent_type` to borrow behaviour from an unrelated type unless there is no other way. If you do, write a comment that says why.

Upstream syncs come from Bubberstation `master`, by hand, at most weekly. The sync PR lists every upstream PR with a short summary and flags the ones in areas leadership cares about. Check `maverick/upstream_vetoes.md` first: revert vetoed PRs, and flag later PRs that build on one.

## 5. Make the computer enforce the rules

If a rule must always hold (every gun ships in a gunset, every crate that sells guns is locked), write a unit test for it in `code/modules/unit_tests/~maverick/`. A test fails the build when an upstream sync breaks the rule. A note in a doc does not.

## 6. Sprites and colours

At 32x32, one misplaced pixel is visible. Do not draw sprites freehand. Work in this order:

1. **Derive** from existing art when you can: recolour, hue-rotate, cut, or combine sprites that are already in the repo. Write a script that does it, so the result can be made again.
2. **Measure**: compare your output to the source pixel by pixel. Report how many pixels changed and by how much.
3. **Render**: make a contact sheet at 4x zoom with the original next to each option. For GAGS work, show the default colours, white, and at least two recolours.
4. **Ask**: send the sheet to leadership before anything goes in the repo.

If a task needs new art that cannot be derived, say so in the plan. Leadership decides who makes it. Do not start a new sprite without a yes.

GAGS notes:

- Multiplying a greyscale layer by one colour can only make shades of that one colour. If the original art shifts hue from shadow to highlight, the default cannot match it exactly. Measure the error and report it. Do not hide it.
- Do not store tinted pixels in a layer to make the default exact. The tint then shows in every recolour. Use a fixed overlay layer for detail that the colour cannot reach (see the Ystervark sheen layers in `carwo_gags_48.json`).
- The compile time `icon` and `icon_state` are what the spawn menu and the loadout show. Make them match what spawns.

## 7. Build and test before you hand over

- Compile with `-DCBT -DUNIT_TESTS`. `-DCIBUILDING` skips most tests locally.
- Run `tools/ci/run_server.sh runtimestation_minimal`. Results are in `data/unit_tests.json`.
- The run regenerates map icons in `ci_test/icons/map_icons/`. Copy any that changed into `icons/map_icons/` and commit them, or CI fails. Then delete `ci_test/`.
- `maverick/notes/known-issues.md` lists the failures that are expected locally. Anything else is yours until you prove otherwise.
- New files must be added to `tgstation.dme` in sorted order. Check with `python3 tools/ticked_file_enforcement/ticked_file_enforcement.py < tools/ticked_file_enforcement/schemas/tgstation_dme.json`.

## 8. Git and GitHub

- Commit as `Aeri <14065903+NanoCats@users.noreply.github.com>`, for example: `git -c user.name=Aeri -c user.email=14065903+NanoCats@users.noreply.github.com commit -m "..."`.
- No `Co-Authored-By` lines, no "Generated with" footers, no session links, in commits or PRs.
- Commit messages are short and say what changed: "Fix include order", not "QA pass Alpha".
- Never force push. Never rewrite history on `master`. Never `git reset --hard` a PR branch onto its base: GitHub closes a PR with no commits, and leadership cannot reopen it.
- You may make branches, push and open PRs. Do not merge a PR unless leadership said so for that PR. Do not delete branches. Do not change repo settings, rulesets or workflows that deploy or post.
- Bubberstation and every other repo are read only. Never push, open PRs or comment there.
- PR bodies: what changed, why, how to test, and a `:cl:` changelog block. Label visual or gameplay PRs `Needs Playtest`.

## 9. Write for leadership

- Answer first, then the detail.
- Short sentences, active voice, one idea per sentence. Plain words.
- No em dashes, anywhere: code comments, docs, commit messages, PR bodies, chat. Use a period, comma, colon, semicolon or parentheses.
- Say what you did not check.
- Refer to the project owner as "leadership" in repo docs. Do not name or criticize Bubberstation people anywhere public.
- When you hand over something to test, give PowerShell commands with the real path: `cd "C:\Users\Aeri\Desktop\GameDevelopmentGroup\SS13 Repos\Maverick"`, then fetch, switch, pull and `.\BUILD.cmd`. Leave out any commit step; leadership writes her own commits.

## 10. Hand over with the handoff format

End every task with an entry in `maverick/notes/handoff.md`, in the format at the top of that file. The next task starts from that entry.
