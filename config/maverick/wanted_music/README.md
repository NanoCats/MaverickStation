# Wanted music drop-in folder

The game ships four loops for the wanted-level music, one per tier, and a short stinger. Put your own files here to play them instead. Nothing in this folder except this README is committed to git, so you can use music the repository cannot host.

## Tiers

| Tier | Stars | Name your files |
|------|-------|-----------------|
| Low | one or two | `low.ogg` |
| Mid | three or four | `mid.ogg` |
| High | five | `high.ogg` |
| Lock on | six, MaxTac on the way | `lockon.ogg` |
| Stinger | plays when the heat goes up a tier | `stinger.ogg` |

`.mp3` and `.wav` work too, but `.ogg` is smallest for players to download.

## Several tracks per tier

Give each one the tier name, then an underscore, a dash or a space and anything you like: `low_1.ogg`, `low_rooftops.ogg`, `mid - night drive.mp3`. You can also make a folder named for the tier, like `high/`, and put any files in it. One track is picked at random each time a player reaches that tier.

A tier with no files here plays the shipped loop. The server reads this folder once per round, so changes show up next round.

## Making tracks sound right

- **Loop cleanly.** A track repeats for as long as the player holds that many stars. Cut it at a bar line, and leave out any intro or fade-out.
- **Level the tiers.** Tracks mastered at different loudness will make a higher tier sound like a step down. Aim for about -12 LUFS integrated with peaks under -1 dBTP, a little louder for each tier up. If you can't re-master a file, use the volume trims in `config/maverick/maverick_config.txt` (`MAVERICK_AMAS_WANTED_MUSIC_TRIM_LOW` and so on, in decibels).
- **Expect a hard change.** Tracks rarely share a key, so the change between tiers is quick: the stinger hits, the new track starts and the old one fades in half a second. With the shipped loops the change waits for the next bar line. Your own tracks change at once, since the game doesn't know their tempo, so a track that starts on a strong downbeat sounds best.

Players hear the music at their alert music volume setting, and not at all when that is 0. While an antagonist's going-loud music plays, wanted music keeps quiet and comes back after.

## Making new shipped loops

The shipped loops are made from scratch by `modular_~maverick/sound/amas/wanted/make_loops.py` (needs numpy and ffmpeg). Only original or freely licensed music goes in the repository.
