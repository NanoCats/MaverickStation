# Wanted music drop-in folder

The game ships four basic loops for the wanted-level music, one per tier. Put a file here to play your own music for a tier instead. Files here are not committed to git, so you can use music the repository cannot host.

Name each file for its tier:

- `low.ogg`: one or two stars
- `mid.ogg`: three or four stars
- `high.ogg`: five stars
- `lockon.ogg`: six stars, locked on

`.mp3` and `.wav` work too. A tier with no file here plays the shipped loop. The server reads this folder once per round, so changes show up next round.

The track loops for as long as the player has that many stars, so music that loops cleanly sounds best. Players hear it at their ambience volume setting.
