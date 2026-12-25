# MaverickStation map

Start here. This file is an index: read only the doc your task needs.

- `.claude/CLAUDE.md`: leadership's rules. They win over everything else.
- `AGENTS.md`: how work gets done (plan first, build and test, handoff).
- `maverick/notes/known-issues.md`: failures that are not your bug. Read before you build or test.
- `maverick/notes/backlog.md` and `handoff.md`: open work and the last task's handoff.

## Codebase map (`maverick/docs/`)

| Doc | Read it when you need to |
|-----|--------------------------|
| [layering.md](maverick/docs/layering.md) | find where code lives across TG, Skyrat, Bubber and Maverick, and which definition wins |
| [overrides.md](maverick/docs/overrides.md) | change or switch off upstream behaviour without editing upstream files |
| [config.md](maverick/docs/config.md) | add a config toggle or read one |
| [build-and-ci.md](maverick/docs/build-and-ci.md) | compile, lint, run unit tests, or read a CI failure |
| [hosting.md](maverick/docs/hosting.md) | host from a home PC with the local database (Local MicroDB), back it up, or move it to a real server |
| [playtest-batches.md](maverick/docs/playtest-batches.md) | open a PR, add it to a playtest build, or merge a tested batch |
| [amas.md](maverick/docs/amas.md) | work on AMAS (automated staffing) |
| [pitfalls.md](maverick/docs/pitfalls.md) | avoid the traps earlier sessions fell into |

## Fast facts

- Maverick code: `modular_~maverick/code/`, mirroring the TG path. Defines: `code/__DEFINES/~~~maverick_defines/`. Unit tests: `code/modules/unit_tests/~maverick/`.
- Every new `.dm` file needs an include in `tgstation.dme`, in sorted order. Unit tests are included from `code/modules/unit_tests/_unit_tests.dm` instead.
- Config switches: `config/maverick/maverick_config.txt`. Entry names start with `maverick_`.
- Upstream edits are marked `// MAVERICK EDIT`. Find them all with `grep -rn "MAVERICK EDIT" --include=*.dm .`
- Feature PRs target `master`. The `playtest` branch merges them together for one test build.
- The PR label is `Needs Playtest` (with a capital N and P).
- No em dashes anywhere. Commit as Aeri, unsigned, no trailers.
