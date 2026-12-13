# Task: ammo colour survey

Status: ready. Research only. No code changes, no sprites.

## Goal

Leadership wants one colour code for ammunition types across every gun: the same colour means the same kind of round (for example rubber, armour piercing, incendiary), whatever the calibre. Before a palette can be chosen, we need to know what colours are in use now.

## What to do

1. List every ammunition type in the repo: casings, magazines, speed loaders, ammo boxes and shell boxes. Include `code/`, `modular_skyrat/`, `modular_zubbers/` and `modular_~maverick/`.
2. For each one, record: type path, calibre, round kind (lethal, rubber, AP, hollow point, incendiary, and so on), and the colour it shows. Read the colour from the sprite (the band, tip or shell colour), not from the name. Record it as a hex value.
3. Find the removed R10 revolver in Bubberstation history (`git log -S` on the Bubberstation repo). It had its own ammo colour scheme. Record that scheme the same way.
4. Group the results by round kind and show where colours conflict: the same kind in different colours, or different kinds in the same colour.

## Deliverable

`maverick/notes/tasks/ammo-colour-survey-results.md` with:

- the full table;
- the conflict list;
- a contact sheet image of every ammo sprite grouped by round kind, at 4x zoom, with labels.

Do not propose a palette. Leadership picks it after reading the survey.

## Rules

- Follow `AGENTS.md`. Write a plan and send it to leadership before you start.
- Read colours from the actual sprites with a script and keep the script with the results, so the survey can be rerun after an upstream sync.
- Ammo band work is in progress on another branch. Do not change any sprite.
