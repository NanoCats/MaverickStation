# Signature weapon cases: handoff notes

Everything from the thread that designed and built the signature weapon cases ("The Guncasening"). The work was built and verified against Bubberstation, then parked. This folder exists so a new thread can port it to MaverickStation and finish it.

Nothing in this folder compiles into the game. Source files are stored as `.dm.txt` on purpose: ticked file enforcement scans every `.dm` in the repo, so loose `.dm` files would fail CI.

## Status

- Built, dreamchecked and CI-checked against Bubberstation master. NOT tested in game.
- NOT ported to MaverickStation. Maverick master still has the old cases.
- The patches do not apply to Maverick master (see "Porting to MaverickStation").
- One more case (general security) is designed but not built.

## What is in here

| Path | What it is |
|---|---|
| `patches/1-signature-cases.patch` | First full build. |
| `patches/2-latches-and-compact.patch` | HoS latches to gunmetal, adds the compact generic GAGS case. Stacks on 1. |
| `patches/3-assistant-lock.patch` | Grey case opens for assistant trims only. Stacks on 1 and 2. |
| `patches/signature-cases-combined.patch` | 1, 2 and 3 as one diff. Base: Bubberstation `0efba072` (2026-11-06). |
| `patches/changed-files.txt` | Every file the combined patch adds (A) or modifies (M). |
| `source/` | Full copies of every file the patch ADDS, at their Bubber paths. Rename `.dm.txt` back to `.dm`. |
| `mockups/` | Every preview image shown to leadership in the thread. |
| `tools/` | The Python scripts that made the sprites and mockups. |
| `PR_BODY_DRAFT.md` | Ghostwritten PR body, written for Bubberstation. Needs reworking for Maverick. |

## Design: decided by leadership

### The parent type
- `/obj/item/storage/toolbox/guncase/signature`. Built on TG's `toolbox/guncase`, not `guncase/skyrat`.
- It is a real container. You swipe an ID, pick one option from a radial, and the case unpacks around the choice. Nothing transforms into a gun.
- After unpacking it stays a case: it relocks with the same ID, it holds only what it came with plus `extra_holdables` (spare ammo and similar), and nothing else.
- Each option is a `/datum/signature_choice` with `name`, `blurb`, `item_path`, optional `signature_path` (the weapon inside a holster or sheath), optional `preview_path`, `extras` (type = count), and an overridable `unpack()`.
- Radial previews snapshot a real spawned item's appearance, cached per type. This fixes the old HoS case's broken previews (X-01 charge, shotgun sprite, smart pistol slide).
- The lock can be beaten open. The case itself is indestructible; a cosmetic `scuffing` tally pops the lock and drives the examine text. This is universal to every case.
- Pick telemetry: blackbox nested tally `signature_case_choice`, keyed by each case's `blackbox_id`.
- `required_trim` var: if set, only an ID with that trim works and access is ignored. Only the grey case uses it.

### Access per case
| Case | Lock |
|---|---|
| Grey surplus case | Assistant trim only ("the gun for poor people") |
| Quartermaster | Vault. Deliberate: it is funny, and only the QM and Captain have vault. |
| Head of Security | HoS office |
| Warden | Armory |
| Blueshield | Captain (matches the Blueshield locker; there is no Blueshield-only access) |
| NT Consultant | CentCom general (matches the consultant locker) |

### The cases and their options
- **Grey surplus case (the base type, a joke).** Desc: "A strange, banged up gun case in Jumpsuit Grey. It reeks of shitty booze and gunpowder." Holding it and examining says "Abstract." (faked, not `abstract_type`). Choices: regal pipegun (`pipegun/prime`) or heroic laser musket (`musket/prime`). Always packs hooch and the revolutionary bedsheet. The pipegun option adds 4 junk shell spawners. Rare maint oddity loot, weight 5. The regal pipegun spawns preloaded with reaper rounds; leadership chose to KEEP that, since cheap cargo guns outclass it anyway.
- **Quartermaster.** The Szot case, repathed. Jastrząb, Aniołek, Opór, Strażnik mine pack (4 mines). Bonus Szot beret. The Strażnik choice makes the case itself the steal target, because planted mines change object.
- **Head of Security.** Same four options as the old HoS case (X-01, compact shotgun, smart pistol, The Law in its holster).
- **Warden.** Compact combat shotgun (restored on purpose) and the warden disabler shotgun. Leadership wants FOUR options eventually; slots 3 and 4 are undecided.
- **Blueshield.** Standing order: must CHOOSE the X-02 energy revolver OR the NTMP5 "Lancer" (with its mags, suppressor and note). The X-02 is removed from the Blueshield outfit's suit slot. More options may come later.
- **NT Consultant.** Options unchanged (commander sabre, admiral sabre, mini egun, The Verdict). The case moves out of the backpack and into the consultant's locker.

### Theft objectives
- Each role case has `/datum/objective_item/steal/signature_weapon/<role>`.
- Before the case is opened the target is the locked case. When the owner picks, every live objective retargets to the exact weapon issued, its text updates, and the thief gets a chat notice.
- Only the issued instance counts (tracked by weakref). Another gun of the same make does not.
- `excludefromjob` stops anyone rolling an objective to steal their own weapon (heads can be traitors on some configs).
- Issued weapons get `INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF` so objectives stay possible. Only cases with an objective do this; the grey case's guns stay normal.
- The old "steal the HoS laser" objective is disabled. The warden's kaza ruk gloves get their own clean objective, so the gloves AND the warden's signature weapon are both targets. The compact shotgun no longer registers as a steal item by type.
- QM, Blueshield and NT Rep weapons are new steal targets; leadership confirmed this.

### Sprites
- Grey base: GAGS, 2 colours (body, latches), default `#B3B3B3#5A5D63`, large Szot/carwo shell.
- Compact generic: GAGS, 3 colours (body, latches, X), default `#B3B3B3#5A5D63#4A86D8`, trappiste shell. Not used by any case yet; it exists for future cases.
- Bespoke (`signature_cases.dmi`): HoS compact navy with gunmetal latches and silver N; Warden large crimson with silver N; Blueshield large blue with silver shield; NT Rep large CentCom green with gold latches and gold N. QM keeps `szot_case.dmi`.
- Every case has 4 states: `case_x`, `case_x_unlocked`, `case_x-open`, `case_x-broken`.
- Leadership's stated intent: the "main character" cases get personalised sprites; the GAGS bases are for future modular cases.

## Open items

1. **General security sidearm case.** Designed, not built. It replaces the upstream security sidearm voucher (officer lockers) with a pick-one case: Murphy service pistol with 2 mags, Protector revolver with 2 speedloaders and 1 Murphy mag, Type 5/C laser pistol. Security access, no steal objective (one per officer), compact shell. Look: match the voucher sprite. Recommended candidate is V1 in `mockups/security_case_voucher_style.png` (navy `#334566` body, cream `#DCD5D2` latches and two diagonal cream stripes). Leadership has NOT picked yet. Still unanswered: delete the sidearm voucher item, its 3 voucher sets and 3 redeemer hookups (lean: yes, it becomes dead code); the case name (draft: "security sidearm case"). Check Maverick still has the voucher before building.
2. **Warden options 3 and 4.** Undecided.
3. **Junk shell pack in the grey case.** Leadership wants it; it depends on the shotgun ammo box work. The pipegun takes junk caliber, not 12 gauge, so a shell box only fits if a 12 gauge option is added.
4. **In-game test.** Never done. Test list: boot log has no `iconforge` errors; each case accepts the right ID and refuses a wrong one; radial previews show overlays; pick, put back, relock, unlock; Blueshield spawns with no suit-slot gun; grey case opens for an assistant and refuses a Captain; a steal objective retargets when its case is opened; a toolbox beating pops a lock.
5. **PR body.** Ghostwritten from a Q&A with leadership; see `PR_BODY_DRAFT.md`. Title: "The Guncasening". It was written for Bubberstation and mentions a maintainer request; rewrite the framing for Maverick.
6. **Future cases (ideas only, do not build).** CE (engineering yellow, TF2 Engineer style shotgun pistol or wrench), RD (RD's unique items), CMO (medigun case migration plus a medbeam or AFAD option). Mockups in `mockups/ce_rd_case_mockups.png`. Watch for existing objectives: RD reactive armour, CMO hypospray.

## Porting to MaverickStation

The patches target Bubberstation `0efba072` and do NOT apply to Maverick master. `case.dm` and `tgstation.dme` have drifted (Maverick's `case.dm` no longer has the Bobr shell code). Port by hand from `source/` and `patches/signature-cases-combined.patch`.

Follow `.claude/CLAUDE.md` and `modular_~maverick/readme.md`:

- **New files** go under `modular_~maverick/`, mirroring the Bubber path. Change every `modular_zubbers/icons/...` and `modular_zubbers/code/datums/greyscale/json_configs/...` path inside the code to match. Keep `tgstation.dme` includes alphabetical.
- **Upstream edits**: the Bubber patch deleted old types and rewrote lockers. On Maverick, prefer overrides and switching off over deleting. What each modified file did, and a starting point for the Maverick approach:

| File (Bubber path) | What the patch did | Maverick approach to consider |
|---|---|---|
| `modular_zubbers/.../ballistic/case.dm` | Removed the old Szot case and the old Blueshield NTMP5 case | Leave old types defined and stop spawning them |
| `modular_zubbers/.../security/sec_vouchers_vendor.dm` | Removed `hos_primary_case` and its retarget proc | Same: leave defined, stop spawning |
| `modular_zubbers/.../job_types/nanotrasen_consultant.dm` | Removed `consultant/weapon_case`, took it out of the backpack, put the new case in the closet | Outfit and closet overrides in `modular_~maverick` |
| `modular_zubbers/.../closets/secure/security.dm` | HoS and Warden lockers spawn the new cases; gloves objective fix | `PopulateContents` overrides calling `..()` |
| `modular_skyrat/.../secure/cargo.dm` | QM locker spawns the new case | Override |
| `modular_skyrat/modules/blueshield/code/closet.dm`, `blueshield.dm` | Blueshield locker spawns the new case; outfit `suit_store` removed | Override; outfit var override |
| `modular_zubbers/.../objectives/steal.dm` | Disables the HoS laser objective, gloves objective, compact shotgun registration | Overrides in `modular_~maverick` |
| `modular_zubbers/_globalvars/lists/maintenance_loot_oddity.dm` | Adds the grey case at weight 5 | A list init cannot be overridden cleanly: small `// MAVERICK EDIT` line or inject at init |

- Re-audit every target on Maverick master before porting. Maverick has its own gun work (for example the Carwo revival) and may have changed lockers or outfits since November.
- The design above was shaped partly by upstream review politics (for example the Blueshield nerf as a standing order). On Maverick, leadership decides fresh; ask before assuming any of it still holds.

## Gotchas learned building this

- Any atom with a `greyscale_config` needs `flags_1 = parent_type::flags_1 | NO_NEW_GAGS_PREVIEW_1`, or SSgreyscale_previews runtimes on an empty icon_state.
- DMI metadata must be written as a zTXt chunk (`add_text(..., zip=True)`) or IconForge rejects the sheet. `tools/casegen.py` does this right.
- `set_holdable()` rebuilds `can_hold_description` from `initial(name)`; set the description after calling it.
- Ticked file enforcement: a folder's loose files are listed before its subfolders in `tgstation.dme`.
- Run `tools/ci/check_grep.sh` rules and dreamchecker (`SPACEMAN_DMM_VERSION` from `dependencies.sh`) before handing over.

## Verification done (on Bubberstation)

dreamchecker 0 diagnostics, check_grep clean, ticked file enforcement clean, `dmi.test` clean, zTXt chunks present. All three patches applied clean to Bubberstation master on 2026-11-08.

## Tools

All scripts use Pillow and read sprites from a checkout path set by a `BS` constant at the top (`/tmp/bs` or `/tmp/bsnew` in the thread). Point it at a tree that has the patch applied.

- `casegen.py`: builds `signature_cases.dmi`, `signature_case_gags.dmi` and `signature_case_compact_gags.dmi`. Colour ramps for each role are at the `ROLES` dict.
- `lineup.py`: renders every case in all 4 states on a checkerboard (`mockups/guncasening_lineup.png`).
- `mockups.py`: CE and RD colour candidates from the GAGS bases.
- `secmock.py`: first security case candidates (grey with blue N).
- `voucher_case.py`: voucher-style security case candidates. Reads `voucher_reference.png`.
