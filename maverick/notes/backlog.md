# Backlog

What is open, what is planned, and what is only an idea. Leadership owns priorities; ask before you start anything from this list. Update this file when you finish or start something.

## In progress

- **Ammo bands.** Colour bands on magazines and boxes so ammo types can be told apart. Hand-drawn band states, not stripes generated at runtime, and no default grey band on every magazine. Sprites that redo the existing art (Sol rifle mags, Kiboko box, Lanca panels, .45 handgun, .50 box, Napad) go to leadership as a mockup first. In scope: AMR mags, Donksoft and foam mags, Murphy mags.
- **Codex onboarding.** This file, `known-issues.md`, `handoff.md` and `AGENTS.md`.

## Waiting on leadership

- #78 stun baton skins: CI clean, needs a playtest.
- #76 Elephant tally: a weekly read-only Action that counts CI failures. Needs a yes.

## Ready to pick up

- **Ammo colour survey.** See `tasks/ammo-colour-survey.md`. Research only.

## Planned

- **Universal ammo colours.** The same colour means the same round kind on every gun. Comes after the survey; leadership picks the palette.
- **Shotgun ammo rebalance.** Bring Stardust back once it is rebalanced (it used to ignore armour). Rare rounds must never be cheap to order: no 100 credit meteor slugs. More wacky shell types are welcome.
- **Taser shells.** A tether with a fixed timer, like the handheld taser. Loadable in the Ystervark.
- **Murphy pistol takes regular 9mm magazines.** Keep "Murphy" as a policy, not a hardware lock. Switch off the upstream restriction rather than deleting it.
- **Manufacturer labels.** Every gun gets a maker line on examine. Salvage from the Bubber-era work.
- **Wespe and Eland revolvers** back into circulation.
- **Debug cheats** for solo testing: global access bypass, all doors to emergency access, target range, instant arsenal, express cargo.
- **BYOND 516.1690 watcher.** A daily check for the release that fixes BF-3 (see `known-issues.md`).

## Small cleanups

- Renoster supply packs once used `parent_type` to borrow Company Import behaviour. Removed from the catalogue; check nothing else does this.
- Carwo `_sights` default is green where some original sprites had red details. Cosmetic; leadership can retune.
- `crew_monitor.dm:31` reads `.z` on null when a worn protean has no turf. One null guard, as a proc override in `modular_~maverick/`.
