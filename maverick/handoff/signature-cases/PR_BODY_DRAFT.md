Ghostwritten from a Q&A with leadership, written for the Bubberstation PR. Screenshots and testing were to be added by leadership. Rework the framing for MaverickStation before use.

```md
## About The Pull Request

TL;DR: **Every head of staff gun case is now the same kind of case.**

I made the QM's Szot case, and then I saw some other people had already done kind of the same thing for other roles. Mine is fancier. A maintainer said jump, so I modularized it.

There is now one shared signature weapon case. You swipe the right ID, pick one option from the radial, and the case unpacks around your choice. After that it stays a real case. You can lock it again, it holds what it came with, and it won't take anything else.

The old cases had problems. When you picked a weapon, the case mysteriously animorphed into the gun. Fucking how. Why? They also looked kind of boring, and most of the previews on the HoS case were broken. Credit where it's due, I stole the little info blurb on each radial option from the HoS case.

What uses it now:
- **Quartermaster:** the Szot case, same options as before.
- **Head of Security:** same options as before, in a navy case.
- **NT Consultant:** same options as before, in a CentCom green case. It lives in their locker now instead of their backpack.
- **Blueshield:** pick the X-02 energy revolver or the Lancer. You don't spawn with one and get a case of the other anymore. One case, one choice, same as everyone else.
- **Warden:** pick the disabler shotgun or the compact combat shotgun. I was mad that the HoS case stole the combat shotty from the Warden, so I'm giving it back.

**Theft objectives:** each case has its own steal objective. Until the case is opened, the target is the locked case. When the owner picks, the objective updates to the exact weapon they took out, and anyone holding that objective gets told. Grabbing another gun of the same make doesn't count. You also can't roll an objective to steal your own signature weapon, since heads of staff can be traitors on some configs.

**The grey one:** the base case is grey and recolorable, and I don't like dead code, so it isn't. Once in a blue moon it shows up in maintenance as treasure for some lucky assistant. What's inside is a surprise.

There's also a compact version of the generic case with a recolorable X on the lid. Nothing uses it yet; it's there for future cases.

## Why It's Good For The Game

We seem to be gravitating towards certain roles getting specialized equipment. That usually ends one of two ways: the head of staff locker fills up with 500 unique gadgets, or somebody culls them. These cases are a third option. Instead of dumping more stuff in a locker, the role gets a bounded choice. The QM case was the pilot for this, and it works.

It also opens the door to signature cases for other roles. I'm considering giving some options to other roles in the future, but not in this PR. I worked hard on the QM case and always planned to spread the love, but I am but one entity and only want so many PRs open at once.

## Proof Of Testing

Tested on my local server.

<details>
<summary>Screenshots/Videos</summary>

</details>

## AI Disclosure

AI assisted with parts of the code. I reviewed it and tested it in game.

## Changelog

:cl: Aeri
add: The Guncasening. Head of staff weapon cases are now real cases with a locked, pick-one choice inside.
add: The Warden gets a signature case, and the compact combat shotgun is back on the menu.
balance: The Blueshield now picks between the X-02 and the Lancer instead of getting both.
image: New weapon case sprites.
/:cl:
```
