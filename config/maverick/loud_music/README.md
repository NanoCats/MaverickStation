# Going-loud music drop-in folder

When an antagonist goes loud, everyone sees its banner and hears its music. The game ships a synthesized loop for each one. They are placeholders: put your own files here to play them instead. Nothing in this folder except this README is committed to git, so you can use music the repository cannot host.

## Names

| Plays when | Name your file |
|------------|----------------|
| A wizard goes loud | `wizard.ogg` |
| A changeling goes loud | `changeling.ogg` |
| A lone operative or nuclear operatives go loud | `lone_op.ogg` |
| A nightmare goes loud | `nightmare.ogg` |
| A voidwalker goes loud | `voidwalker.ogg` |
| The fleshmind goes loud | `fleshmind.ogg` |
| The blob goes loud | `blob.ogg` |
| An admin's banner with music, or any name that has no loop of its own | `assault.ogg` |

`.mp3` and `.wav` work too, but `.ogg` is smallest for players to download.

The presets in `modular_~maverick/code/modules/alert_banner/presets.dm` pick which music each banner plays. A new name there plays the file of that name from this folder, or `assault.ogg` until you add one.

## Several tracks for one name

Put them side by side, each named for the threat, then an underscore, a dash or a space and anything you like:

```
wizard.ogg
wizard_2.ogg
wizard_3.ogg
wizard - boss theme.mp3
```

Each time the music starts, one of them is rolled at random, so each wizard fight can get a different track. You can also make a folder named for it, like `wizard/`, and put any files in it; they join the same pool.

A name with no files here plays the shipped loop. The server reads this folder the first time each name plays in a round, so changes show up next round.

## Making tracks sound right

- **Loop cleanly.** A track repeats for as long as the banner is up. Cut it at a bar line, and leave out any intro or fade-out.
- **Level them.** Aim for about -12 LUFS integrated with peaks under -1 dBTP, like the shipped loops and the wanted music. Most released music is already close to that. The game plays every track at 35% of the player's alert music volume (`ALERT_MUSIC_VOLUME`), the same as the wanted music, so tracks levelled alike swap without a jump.

Players hear the music at their alert music volume setting, and not at all when that is 0. While it plays, wanted music keeps quiet and comes back after.
