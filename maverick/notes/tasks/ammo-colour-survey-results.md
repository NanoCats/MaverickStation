# Ammo colour survey

MaverickStation source commit `88cda1f4e7470b46363865953e6bbfb848a5234c`.

610 type rows. 47 record runtime tints. 523 lack an isolated mark.

Excluded 159 internal energy-lens and laser projectile casing types.

Default full containers and live casings only. DMI previews use the first frame and direction. The standard shell hull sample uses pixel rectangle x=11–14, y=16–19. Variant pixels are localized changes against the listed parent art and may include decorative details. Sprite marks use the highest CIELAB lightness among shades present in at least three visible pixels, after removing every colour in the generic live casing. Runtime bands use the configured tint as the colour of record. The contact sheets apply that tint to the original shaded overlay. Eight-digit tints retain alpha in the tables. Round-kind groups use casing and projectile identifiers.

Rerun from the checkout with Python 3 and Pillow 12.1 or later installed. Run `python3 maverick/notes/tasks/ammo-colour-survey.py` for MaverickStation. To include the historical rows, pass `--historical-checkout /path/to/Bubberstation` with that checkout at the pre-removal revision below. Pass `--historical-art-checkout /path/to/earlier/Bubberstation` for the earlier full-loader art.

## Bubberstation R10

Removal found with `git log -S'R10'` at [`61031f6cfb9`](https://github.com/Bubberstation/Bubberstation/commit/61031f6cfb9f00020a30a099a6cd3f592933ee94). Historical rows use the [pre-removal revision](https://github.com/Bubberstation/Bubberstation/tree/8c543dc24e7b2dc91e4fc0574f860485f34785a8). The revolver loaded the six-round 10mm Auto cylinder. Its dedicated speed loaders use the `+38_ammo_band` overlay. The load-count rule requests `38-6`, which is absent from the pre-removal DMI. The [earlier revision](https://github.com/Bubberstation/Bubberstation/tree/5acd25e0f5c224f6e92b9d62efeaf75ac30be76f) has `38-6`. The six earlier loader rows use that revision's full sprite and overlay. All six agree with the pre-removal definitions on the load, icon, state, and tint. The unresolved list retains the missing state at removal.

| ID | Round kind | Runtime band tint |
| --- | --- | --- |
| A029 | Armour piercing | #1AC43F |
| A369 | Hollow point | #DF00AE |
| A374 | IHDF | #3D3181 |
| A412 | Incendiary | #C41D1A |
| A454 | Lethal | #DD6057 |
| A490 | Rubber | #1824C5 |

## Contact sheets

- [Armour piercing at 4×](ammo-colour-survey-contact-armour-piercing.png)
- [Ballistic, unspecified at 4×](ammo-colour-survey-contact-ballistic-unspecified.png)
- [Beanbag at 4×](ammo-colour-survey-contact-beanbag.png)
- [Buckshot at 4×](ammo-colour-survey-contact-buckshot.png)
- [Compressed at 4×](ammo-colour-survey-contact-compressed.png)
- [Cryogenic at 4×](ammo-colour-survey-contact-cryogenic.png)
- [Dart at 4×](ammo-colour-survey-contact-dart.png)
- [Energy at 4×](ammo-colour-survey-contact-energy.png)
- [Explosive at 4×](ammo-colour-survey-contact-explosive.png)
- [Flare at 4×](ammo-colour-survey-contact-flare.png)
- [Flechette at 4×](ammo-colour-survey-contact-flechette.png)
- [Foam at 4×](ammo-colour-survey-contact-foam.png)
- [Hollow point at 4×](ammo-colour-survey-contact-hollow-point.png)
- [Homing at 4×](ammo-colour-survey-contact-homing.png)
- [IHDF at 4×](ammo-colour-survey-contact-ihdf.png)
- [Incendiary at 4×](ammo-colour-survey-contact-incendiary.png)
- [Ion at 4×](ammo-colour-survey-contact-ion.png)
- [Lethal at 4×](ammo-colour-survey-contact-lethal.png)
- [Match at 4×](ammo-colour-survey-contact-match.png)
- [Phasic at 4×](ammo-colour-survey-contact-phasic.png)
- [Rubber at 4×](ammo-colour-survey-contact-rubber.png)
- [Slug at 4×](ammo-colour-survey-contact-slug.png)
- [Spent at 4×](ammo-colour-survey-contact-spent.png)
- [Stun at 4×](ammo-colour-survey-contact-stun.png)
- [Tracking at 4×](ammo-colour-survey-contact-tracking.png)
- [True Strike at 4×](ammo-colour-survey-contact-true-strike.png)
- [Unclassified at 4×](ammo-colour-survey-contact-unclassified.png)

## Conflicts

Groups use CIELAB CIE76 ΔE below 10 between every pair of member RGB values. The script assigns hex values in sorted order and uses rough hue names. Alpha is excluded from the distance calculation. Exact recorded hex values remain visible.

### Colour groups

- **Blue 1** · #066AFF (A148)
- **Blue 2** · #1824C5 (A490)
- **Blue 3** · #244A66 (A175, A180, A183)
- **Blue 4** · #2D81FF (A206)
- **Blue 5** · #3D3181 (A374, A481, A484) · shared by IHDF, Rubber
- **Cyan 1** · #00618E (A265)
- **Cyan 2** · #072E40 (A266)
- **Cyan 3** · #0DE3FF (A268, A269)
- **Cyan 4** · #396E80 (A053, A057, A059)
- **Green 1** · #1AC43F (A029)
- **Green 2** · #549500 (A274)
- **Green 3** · #849C4E (A010)
- **Grey 1** · #3F3F3F (A525)
- **Grey 2** · #77828A (A459), #778298 (A390) · shared by Incendiary, Match
- **Grey 3** · #C2C1C9 (A062, A063, A065, A308), #D9D9D9 (A007, A008, A009, A011, A014, A016, A152, A509) · shared by Armour piercing, Ballistic, unspecified, Explosive, Slug
- **Magenta 1** · #693A6A (A468)
- **Magenta 2** · #BD0ED4 (A531, A532)
- **Magenta 3** · #DF00AE (A369)
- **Magenta 4** · #FF05DE (A534, A535)
- **Orange 1** · #D15B1B (A401)
- **Orange 2** · #DCA01B (A464)
- **Orange 3** · #DEB63D (A359)
- **Orange 4** · #E6935C (A382)
- **Orange 5** · #EC8735 (A327)
- **Orange 6** · #F8D860 (A003, A456) · shared by Armour piercing, Match
- **Orange 7** · #FF7B00 (A387, A396)
- **Orange 8** · #FF9900 (A355, A357, A358, A360, A361)
- **Orange 9** · #FFB840 (A324)
- **Orange 10** · #FFE28A (A328)
- **Purple 1** · #7A0BB7 (A176, A366) · shared by Ballistic, unspecified, Hollow point
- **Purple 2** · #9D1DE8 (A054, A353) · shared by Ballistic, unspecified, Hollow point
- **Red 1** · #72382D (A508)
- **Red 2** · #802828 (A334)
- **Red 3** · #921212 (A149), #A91E1E (A371) · shared by Ballistic, unspecified, Homing
- **Red 4** · #BF0000 (A141), #C41D1A (A412) · shared by Ballistic, unspecified, Incendiary
- **Red 5** · #DD6057 (A454), #EB5E61 (A144) · shared by Ballistic, unspecified, Lethal
- **Red 6** · #E03305 (A394)
- **Red 7** · #F4001F (A385, A388, A389, A391, A392, A395), #F60021 (A321, A322) · shared by Flare, Incendiary
- **Red 8** · #FF0000A8 (A457, A458, A460, A482, A483) · shared by Match, Rubber
- **Yellow 1** · #CCCC00 (A150)
- **Yellow 2** · #FFCC00 (A528)
- **Yellow 3** · #FFE601 (A356, A362)
- **Yellow 4** · #FFFF0B (A325)

### One round kind across multiple colour groups

- **Armour piercing** · Green 1, Green 3, Grey 3, Orange 6
- **Ballistic, unspecified** · Blue 1, Blue 3, Blue 4, Cyan 4, Grey 3, Purple 1, Purple 2, Red 3, Red 4, Red 5, Yellow 1
- **Compressed** · Cyan 1, Cyan 2
- **Flechette** · Orange 5, Orange 9, Orange 10, Yellow 4
- **Hollow point** · Magenta 3, Orange 3, Orange 8, Purple 1, Purple 2, Yellow 3
- **Incendiary** · Grey 2, Orange 1, Orange 4, Orange 7, Red 4, Red 6, Red 7
- **Match** · Grey 2, Orange 2, Orange 6, Red 8
- **Rubber** · Blue 2, Blue 5, Red 8
- **Slug** · Grey 3, Red 1

## Inventory

### Armour piercing

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A001 | `/obj/item/ammo_box/c10mm/ap` | Ammo box | 10mm | `/obj/item/ammo_casing/c10mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | - | - |
| A002 | `/obj/item/ammo_box/c27_54cesarzowa` | Ammo box | .27-54 Cesarzowa | `/obj/item/ammo_casing/c27_54cesarzowa` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `27-54cesarzowa_box-full` | - | - |
| A003 | `/obj/item/ammo_box/c310_cargo_box/piercing` | Ammo box | .310 strilka | `/obj/item/ammo_casing/strilka310/ap` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `310_box_ap-full` | #F8D860 · Sprite variant pixels · vs `/obj/item/ammo_box/c310_cargo_box` | - |
| A004 | `/obj/item/ammo_box/c34/ap` | Ammo box | c34acp | `/obj/item/ammo_casing/c34/ap` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_34` | - | - |
| A005 | `/obj/item/ammo_box/c46x30mm/ap` | Ammo box | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/ap` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_46` | - | - |
| A006 | `/obj/item/ammo_box/c9mm/ap` | Ammo box | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | - | - |
| A007 | `/obj/item/ammo_box/magazine/m10mm/ap` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #D9D9D9 · ammo_band_color | +9x19ab / #d9d9d9 / - |
| A008 | `/obj/item/ammo_box/magazine/m7mm/ap` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #D9D9D9 · ammo_band_color | +a7mmab / #d9d9d9 / - |
| A009 | `/obj/item/ammo_box/magazine/m9mm/ap` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-12` | #D9D9D9 · ammo_band_color | +9x19ab / #d9d9d9 / - |
| A010 | `/obj/item/ammo_box/magazine/m9mm/stendo/ap` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `g18_ihdf-full` | #849C4E · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m9mm/stendo` | +9x19ab / - / - |
| A011 | `/obj/item/ammo_box/magazine/m9mm_aps/ap` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `9mmaps-15` | #D9D9D9 · ammo_band_color | +9mmapsab / #d9d9d9 / - |
| A012 | `/obj/item/ammo_box/magazine/miecz` | Magazine | .27-54 Cesarzowa | `/obj/item/ammo_casing/c27_54cesarzowa` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `miecz_mag-full` | - | - |
| A013 | `/obj/item/ammo_box/magazine/miecz/spawns_empty` | Magazine | .27-54 Cesarzowa | `/obj/item/ammo_casing/c27_54cesarzowa` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `miecz_mag-full` | - | - |
| A014 | `/obj/item/ammo_box/magazine/smgm45/ap` | Magazine | .45 | `/obj/item/ammo_casing/c45/ap` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | #D9D9D9 · ammo_band_color | +c20rab / #d9d9d9 / - |
| A015 | `/obj/item/ammo_box/magazine/smgm9mm/ap` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | - | - / #d9d9d9 / - |
| A016 | `/obj/item/ammo_box/magazine/wt550m9/wtap` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #D9D9D9 · ammo_band_color | +46x30mmab / #d9d9d9 / - |
| A017 | `/obj/item/ammo_casing/a223/ap` | Casing | a223 | - | `icons/obj/weapons/guns/ammo.dmi` · `223-casing-live` | - | - |
| A018 | `/obj/item/ammo_casing/c10mm/ap` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A019 | `/obj/item/ammo_casing/c27_54cesarzowa` | Casing | .27-54 Cesarzowa | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `27-54cesarzowa-live` | - | - |
| A020 | `/obj/item/ammo_casing/c34/ap` | Casing | c34acp | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A021 | `/obj/item/ammo_casing/c45/ap` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A022 | `/obj/item/ammo_casing/c46x30mm/ap` | Casing | 4.6x30mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A023 | `/obj/item/ammo_casing/c9mm/ap` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A024 | `/obj/item/ammo_casing/chemgun` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A025 | `/obj/item/ammo_casing/m7mm/ap` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | - | - |
| A026 | `/obj/item/ammo_casing/rocket/heap` | Casing | 84mm | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A027 | `/obj/item/ammo_casing/strilka310/ap` | Casing | .310 strilka | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/xhihao_light_arms/ammo.dmi` · `310-casing-ap-live` | - | - |
| A028 | `/obj/item/storage/toolbox/ammobox/wt550m9ap` | Ammo box | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/ap` | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A029 | `/obj/item/ammo_box/c10mm/speedloader/ap (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #1AC43F · ammo_band_color (earlier full art) | +38_ammo_band / #1ac43f / - |
| A030 | `/obj/item/ammo_casing/c10mm/ap (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Arrow

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A031 | `/obj/item/ammo_box/magazine/internal/bow` | Magazine | arrow | `/obj/item/ammo_casing/arrow` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A032 | `/obj/item/ammo_box/magazine/internal/bow/holy` | Magazine | arrow | `/obj/item/ammo_casing/arrow/holy` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A033 | `/obj/item/ammo_casing/arrow` | Casing | arrow | - | `icons/obj/weapons/bows/arrows.dmi` · `?` | - | - |
| A034 | `/obj/item/ammo_casing/arrow/ash` | Casing | arrow | - | `modular_skyrat/modules/tribal_extended/icons/ammo.dmi` · `?` | - | - |
| A035 | `/obj/item/ammo_casing/arrow/ashen` | Casing | arrow | - | `icons/obj/weapons/bows/arrows.dmi` · `?` | - | - |
| A036 | `/obj/item/ammo_casing/arrow/blunt` | Casing | arrow | - | `modular_zubbers/icons/obj/weapons/guns/arrows.dmi` · `?` | - | - |
| A037 | `/obj/item/ammo_casing/arrow/bone` | Casing | arrow | - | `modular_skyrat/modules/tribal_extended/icons/ammo.dmi` · `?` | - | - |
| A038 | `/obj/item/ammo_casing/arrow/bronze` | Casing | arrow | - | `modular_skyrat/modules/tribal_extended/icons/ammo.dmi` · `?` | - | - |
| A039 | `/obj/item/ammo_casing/arrow/holy` | Casing | arrow | - | `icons/obj/weapons/bows/arrows.dmi` · `?` | - | - |
| A040 | `/obj/item/ammo_casing/arrow/holy/blazing` | Casing | arrow | - | `icons/obj/weapons/bows/arrows.dmi` · `?` | - | - |
| A041 | `/obj/item/ammo_casing/arrow/plastic` | Casing | arrow | - | `icons/obj/weapons/bows/arrows.dmi` · `?` | - | - |
| A042 | `/obj/item/ammo_casing/arrow/poison` | Casing | arrow | - | `icons/obj/weapons/bows/arrows.dmi` · `?` | - | - |
| A043 | `/obj/item/ammo_casing/arrow/sticky` | Casing | arrow | - | `icons/obj/weapons/bows/arrows.dmi` · `?` | - | - |

### Ballistic, unspecified

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A044 | `/obj/item/ammo_box/a40mm/tear_gas` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm/tear_gas` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | - | - |
| A045 | `/obj/item/ammo_box/advanced/pepperballs` | Ammo box | pepperball | `/obj/item/ammo_casing/pepperball` | `modular_skyrat/modules/modular_weapons/icons/obj/pepperball/ammoboxes.dmi` · `box10x24-full` | - | - |
| A046 | `/obj/item/ammo_box/advanced/s12gauge/honkshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/honkshot` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `honk-full` | - | - |
| A047 | `/obj/item/ammo_box/advanced/s12gauge/hornets_nest` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/incapacitate` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `hornets_nest-full` | - | - |
| A048 | `/obj/item/ammo_box/advanced/s12gauge/junk` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/junk` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `junk-full` | - | - |
| A049 | `/obj/item/ammo_box/advanced/s12gauge/junk/empty` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/junk` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `junk-full` | - | - |
| A050 | `/obj/item/ammo_box/c310_cargo_box` | Ammo box | .310 strilka | `/obj/item/ammo_casing/strilka310` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `310_box-full` | - | - |
| A051 | `/obj/item/ammo_box/c34` | Ammo box | c34acp | `/obj/item/ammo_casing/c34` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_34` | - | - |
| A052 | `/obj/item/ammo_box/c35sol` | Ammo box | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35box-full` | - | - |
| A053 | `/obj/item/ammo_box/c35sol/incapacitator` | Ammo box | .35 Sol Short | `/obj/item/ammo_casing/c35sol/incapacitator` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35box_disabler-full` | #396E80 · Sprite variant pixels · vs `/obj/item/ammo_box/c35sol` | - |
| A054 | `/obj/item/ammo_box/c35sol/ripper` | Ammo box | .35 Sol Short | `/obj/item/ammo_casing/c35sol/ripper` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35box_shrapnel-full` | #9D1DE8 · Sprite variant pixels · vs `/obj/item/ammo_box/c35sol` | - |
| A055 | `/obj/item/ammo_box/c38/c32` | Ammo box | .32 | `/obj/item/ammo_casing/c38/c32` | `modular_~maverick/icons/obj/weapons/guns/ammo.dmi` · `32box` | - | - |
| A056 | `/obj/item/ammo_box/c40sol` | Ammo box | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40box-full` | - | - |
| A057 | `/obj/item/ammo_box/c40sol/fragmentation` | Ammo box | .40 Sol Long | `/obj/item/ammo_casing/c40sol/fragmentation` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40box_disabler-full` | #396E80 · Sprite variant pixels · vs `/obj/item/ammo_box/c40sol` | - |
| A058 | `/obj/item/ammo_box/c585trappiste` | Ammo box | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585box-full` | - | - |
| A059 | `/obj/item/ammo_box/c585trappiste/incapacitator` | Ammo box | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste/incapacitator` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585box_disabler-full` | #396E80 · Sprite variant pixels · vs `/obj/item/ammo_box/c585trappiste` | - |
| A060 | `/obj/item/ammo_box/c60strela` | Ammo box | .60 Strela | `/obj/item/ammo_casing/p60strela` | `modular_~maverick/icons/obj/weapons/guns/ammo/szot_strela.dmi` · `60strela_box-full` | - | - |
| A061 | `/obj/item/ammo_box/c980grenade` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_solid-full` | - | - |
| A062 | `/obj/item/ammo_box/c980grenade/riot` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/riot` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_gas-full` | #C2C1C9 · Sprite variant pixels · vs `/obj/item/ammo_box/c980grenade` | - |
| A063 | `/obj/item/ammo_box/c980grenade/shrapnel` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/shrapnel` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_explosive-full` | #C2C1C9 · Sprite variant pixels · vs `/obj/item/ammo_box/c980grenade` | - |
| A064 | `/obj/item/ammo_box/c980grenade/shrapnel/phosphor` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/shrapnel/phosphor` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_gas_alternate-full` | - | - |
| A065 | `/obj/item/ammo_box/c980grenade/smoke` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/smoke` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_smoke-full` | #C2C1C9 · Sprite variant pixels · vs `/obj/item/ammo_box/c980grenade` | - |
| A066 | `/obj/item/ammo_box/c9mm/security` | Ammo box | 9x19 Security | `/obj/item/ammo_casing/security` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | - | - |
| A067 | `/obj/item/ammo_box/magazine/c35sol_pistol` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `pistol_35_standard-full` | - | - |
| A068 | `/obj/item/ammo_box/magazine/c35sol_pistol/starts_empty` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `pistol_35_standard-full` | - | - |
| A069 | `/obj/item/ammo_box/magazine/c35sol_pistol/stendo` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `pistol_35_stended-full` | - | - |
| A070 | `/obj/item/ammo_box/magazine/c35sol_pistol/stendo/starts_empty` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `pistol_35_stended-full` | - | - |
| A071 | `/obj/item/ammo_box/magazine/c40sol_rifle` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_short-full` | - | - |
| A072 | `/obj/item/ammo_box/magazine/c40sol_rifle/drum` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_drum-full` | - | - |
| A073 | `/obj/item/ammo_box/magazine/c40sol_rifle/drum/starts_empty` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_drum-full` | - | - |
| A074 | `/obj/item/ammo_box/magazine/c40sol_rifle/standard` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_standard-full` | - | - |
| A075 | `/obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_standard-full` | - | - |
| A076 | `/obj/item/ammo_box/magazine/c40sol_rifle/starts_empty` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_short-full` | - | - |
| A077 | `/obj/item/ammo_box/magazine/c585trappiste_pistol` | Magazine | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `pistol_585_standard-full` | - | - |
| A078 | `/obj/item/ammo_box/magazine/c585trappiste_pistol/spawns_empty` | Magazine | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `pistol_585_standard-full` | - | - |
| A079 | `/obj/item/ammo_box/magazine/c980_grenade` | Magazine | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `granata_standard-full` | - | - |
| A080 | `/obj/item/ammo_box/magazine/c980_grenade/drum` | Magazine | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `granata_drum-full` | - | - |
| A081 | `/obj/item/ammo_box/magazine/c980_grenade/drum/starts_empty` | Magazine | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `granata_drum-full` | - | - |
| A082 | `/obj/item/ammo_box/magazine/c980_grenade/starts_empty` | Magazine | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `granata_standard-full` | - | - |
| A083 | `/obj/item/ammo_box/magazine/internal/boltaction` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A084 | `/obj/item/ammo_box/magazine/internal/boltaction/bubba` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A085 | `/obj/item/ammo_box/magazine/internal/boltaction/bubba/empty` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A086 | `/obj/item/ammo_box/magazine/internal/boltaction/empty` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A087 | `/obj/item/ammo_box/magazine/internal/boltaction/harpoon` | Magazine | harpoon | `/obj/item/ammo_casing/harpoon` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A088 | `/obj/item/ammo_box/magazine/internal/boltaction/jezail` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A089 | `/obj/item/ammo_box/magazine/internal/boltaction/jezail/empty` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A090 | `/obj/item/ammo_box/magazine/internal/boltaction/lionhunter` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310/lionhunter` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A091 | `/obj/item/ammo_box/magazine/internal/boltaction/lionhunter/clockwork` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310/lionhunter/clock` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A092 | `/obj/item/ammo_box/magazine/internal/boltaction/pipegun` | Magazine | junk | `/obj/item/ammo_casing/junk` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A093 | `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/empty` | Magazine | junk | `/obj/item/ammo_casing/junk` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A094 | `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/pistol` | Magazine | junk | `/obj/item/ammo_casing/junk` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A095 | `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/pistol/empty` | Magazine | junk | `/obj/item/ammo_casing/junk` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A096 | `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/pistol/prime` | Magazine | junk | `/obj/item/ammo_casing/junk/reaper` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A097 | `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/prime` | Magazine | junk | `/obj/item/ammo_casing/junk/reaper` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A098 | `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/prime/empty` | Magazine | junk | `/obj/item/ammo_casing/junk/reaper` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A099 | `/obj/item/ammo_box/magazine/internal/boltaction/rebarxbow/forced` | Magazine | sharpened rod | `/obj/item/ammo_casing/rebar` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A100 | `/obj/item/ammo_box/magazine/internal/boltaction/rebarxbow/normal` | Magazine | sharpened rod | `/obj/item/ammo_casing/rebar` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A101 | `/obj/item/ammo_box/magazine/internal/boltaction/rebarxbow/syndie` | Magazine | sharpened rod | `/obj/item/ammo_casing/rebar/syndie` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A102 | `/obj/item/ammo_box/magazine/internal/boltaction/surplus` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310/surplus` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A103 | `/obj/item/ammo_box/magazine/internal/cylinder/aniolek` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A104 | `/obj/item/ammo_box/magazine/internal/cylinder/c35sol` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A105 | `/obj/item/ammo_box/magazine/internal/cylinder/c585trappiste` | Magazine | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A106 | `/obj/item/ammo_box/magazine/internal/cylinder/peashooter` | Magazine | pea | `/obj/item/ammo_casing/pea` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A107 | `/obj/item/ammo_box/magazine/internal/cylinder/rev32` | Magazine | .32 | `/obj/item/ammo_casing/c38/c32` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A108 | `/obj/item/ammo_box/magazine/internal/cylinder/revchap` | Magazine | .38 | `/obj/item/ammo_casing/c38/holy` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A109 | `/obj/item/ammo_box/magazine/internal/cylinder/sec9mm` | Magazine | 9x19 Security | `/obj/item/ammo_casing/security` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A110 | `/obj/item/ammo_box/magazine/internal/derringer` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A111 | `/obj/item/ammo_box/magazine/internal/enchanted` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310/enchanted` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A112 | `/obj/item/ammo_box/magazine/internal/grenadelauncher/tear` | Magazine | 40mm | `/obj/item/ammo_casing/a40mm/tear_gas` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A113 | `/obj/item/ammo_box/magazine/internal/security_rocketlauncher` | Magazine | 69mm | `/obj/item/ammo_casing/security_missile` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A114 | `/obj/item/ammo_box/magazine/internal/security_rocketlauncher/debug` | Magazine | 69mm | `/obj/item/ammo_casing/security_missile` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A115 | `/obj/item/ammo_box/magazine/internal/shot/bounty` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/incapacitate` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A116 | `/obj/item/ammo_box/magazine/internal/sks` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A117 | `/obj/item/ammo_box/magazine/internal/sks/empty` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A118 | `/obj/item/ammo_box/magazine/internal/stingballer` | Magazine | stingball | `/obj/item/ammo_casing/stingballer` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A119 | `/obj/item/ammo_box/magazine/internal/stingballer/empty` | Magazine | stingball | `/obj/item/ammo_casing/stingballer` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A120 | `/obj/item/ammo_box/magazine/lahtimagazine` | Magazine | .50BMG | `/obj/item/ammo_casing/mm20x138` | `icons/obj/weapons/guns/ammo.dmi` · `.50mag` | - | - |
| A121 | `/obj/item/ammo_box/magazine/lanca` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `lanca_mag-full` | - | - |
| A122 | `/obj/item/ammo_box/magazine/lanca/extended` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `modular_zubbers/icons/obj/szot_extended_mag.dmi` · `lanca_mag_extended-full` | - | - |
| A123 | `/obj/item/ammo_box/magazine/lanca/spawns_empty` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `lanca_mag-full` | - | - |
| A124 | `/obj/item/ammo_box/magazine/m14mm` | Magazine | 14mm | `/obj/item/ammo_casing/c14mm` | `modular_skyrat/modules/moretraitoritems/icons/3516_mag.dmi` · `14mm-full` | - | - |
| A125 | `/obj/item/ammo_box/magazine/m223` | Magazine | a223 | `/obj/item/ammo_casing/a223` | `icons/obj/weapons/guns/ammo.dmi` · `.223-full` | - | +.223ab / - / - |
| A126 | `/obj/item/ammo_box/magazine/m44a` | Magazine | 300comp | `/obj/item/ammo_casing/c300` | `modular_skyrat/modules/marines/icons/m44a.dmi` · `300compressed-full` | - | - |
| A127 | `/obj/item/ammo_box/magazine/m50` | Magazine | .50AE | `/obj/item/ammo_casing/a50ae` | `icons/obj/weapons/guns/ammo.dmi` · `50ae-7` | - | - |
| A128 | `/obj/item/ammo_box/magazine/m75` | Magazine | .75 | `/obj/item/ammo_casing/a75` | `icons/obj/weapons/guns/ammo.dmi` · `75-full` | - | - |
| A129 | `/obj/item/ammo_box/magazine/m7mm` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | - | +a7mmab / - / - |
| A130 | `/obj/item/ammo_box/magazine/m9mm/security` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/security` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-10` | - | +9x19ab / - / - |
| A131 | `/obj/item/ammo_box/magazine/m9mm/security/rocket` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/security` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-8` | - | +9x19ab / - / - |
| A132 | `/obj/item/ammo_box/magazine/mmg_box` | Magazine | .50BMG | `/obj/item/ammo_casing/b50cal` | `modular_skyrat/modules/mounted_machine_gun/icons/turret_objects.dmi` · `ammobox-full` | - | - |
| A133 | `/obj/item/ammo_box/magazine/pepperball` | Magazine | pepperball | `/obj/item/ammo_casing/pepperball` | `modular_skyrat/modules/modular_weapons/icons/obj/pepperball/pepperball.dmi` · `pepperball-full` | - | - |
| A134 | `/obj/item/ammo_box/magazine/r45` | Magazine | .45 | `/obj/item/ammo_casing/c45/reaper` | `icons/obj/weapons/guns/ammo.dmi` · `r45-8` | - | - |
| A135 | `/obj/item/ammo_box/magazine/recharge/ntmp5` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22hl/ntmp5` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A136 | `/obj/item/ammo_box/magazine/recharge/ntmp5/empty` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22hl/ntmp5` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A137 | `/obj/item/ammo_box/magazine/recharge/ntmp5/laser` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22ls/ntmp5` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A138 | `/obj/item/ammo_box/magazine/recharge/ntmp5/laser/empty` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22ls/ntmp5` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A139 | `/obj/item/ammo_box/magazine/recharge/ntusp` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22hl` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `powerpack_small-12` | - | - |
| A140 | `/obj/item/ammo_box/magazine/recharge/ntusp/empty` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22hl` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `powerpack_small-12` | - | - |
| A141 | `/obj/item/ammo_box/magazine/recharge/ntusp/laser` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22ls` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `powerpack_small-l-8` | #BF0000 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/recharge/ntusp` | - |
| A142 | `/obj/item/ammo_box/magazine/recharge/ntusp/laser/empty` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22ls` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `powerpack_small-l-8` | - | - |
| A143 | `/obj/item/ammo_box/magazine/security` | Magazine | 9x19 Security | `/obj/item/ammo_casing/security` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-14` | - | - |
| A144 | `/obj/item/ammo_box/magazine/security/rocket` | Magazine | 9x19 Security | `/obj/item/ammo_casing/security` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19pI-10` | #EB5E61 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/security` | - |
| A145 | `/obj/item/ammo_box/magazine/smartgun` | Magazine | .160 Smart | `/obj/item/ammo_casing/c160smart` | `icons/obj/weapons/guns/ammo.dmi` · `smartgun-full` | - | - |
| A146 | `/obj/item/ammo_box/magazine/smartgun_drum` | Magazine | a10x28 | `/obj/item/ammo_casing/smart/a10x28` | `modular_skyrat/modules/marines/icons/items/ammo.dmi` · `smartgun_drum-full` | - | - |
| A147 | `/obj/item/ammo_box/magazine/sniper_rounds` | Magazine | .50BMG | `/obj/item/ammo_casing/p50` | `icons/obj/weapons/guns/ammo.dmi` · `.50mag-ammo` | - | - |
| A148 | `/obj/item/ammo_box/magazine/sniper_rounds/disruptor` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/disruptor` | `icons/obj/weapons/guns/ammo.dmi` · `disruptor-ammo` | #066AFF · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A149 | `/obj/item/ammo_box/magazine/sniper_rounds/marksman` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/marksman` | `icons/obj/weapons/guns/ammo.dmi` · `marksman-ammo` | #921212 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A150 | `/obj/item/ammo_box/magazine/sniper_rounds/penetrator` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/penetrator` | `icons/obj/weapons/guns/ammo.dmi` · `penetrator-ammo` | #CCCC00 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A151 | `/obj/item/ammo_box/magazine/sniper_rounds/soporific` | Magazine | .50BMG | `/obj/item/ammo_casing/p50` | `icons/obj/weapons/guns/ammo.dmi` · `.50mag-ammo` | - | - |
| A152 | `/obj/item/ammo_box/magazine/sniper_rounds/surplus` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/surplus` | `icons/obj/weapons/guns/ammo.dmi` · `surplus-ammo` | #D9D9D9 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A153 | `/obj/item/ammo_box/magazine/wylom` | Magazine | .60 Strela | `/obj/item/ammo_casing/p60strela` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `wylom_mag-full` | - | - |
| A154 | `/obj/item/ammo_box/maxtac_14mm` | Ammo box | 14mm | `/obj/item/ammo_casing/c14mm` | `icons/obj/weapons/guns/ammo.dmi` · `45box` | - | - |
| A155 | `/obj/item/ammo_box/speedloader/c357/peacemaker` | Speed loader | .357 | `/obj/item/ammo_casing/c357/peacemaker` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | - | +357_ammo_band / - / - |
| A156 | `/obj/item/ammo_box/speedloader/c38/c32` | Speed loader | .32 | `/obj/item/ammo_casing/c38/c32` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | - | +38_ammo_band / - / - |
| A157 | `/obj/item/ammo_box/speedloader/security` | Speed loader | 9x19 Security | `/obj/item/ammo_casing/security` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `9mm-base` | - | - |
| A158 | `/obj/item/ammo_box/speedloader/strilka310` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `310_strip-5` | - | - |
| A159 | `/obj/item/ammo_box/speedloader/strilka310/lionhunter` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310/lionhunter` | `icons/obj/weapons/guns/ammo.dmi` · `lionhunter_strip-3` | - | - |
| A160 | `/obj/item/ammo_box/speedloader/strilka310/lionhunter/clock` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310/lionhunter/clock` | `modular_skyrat/modules/clock_cult/icons/weapons/ammo.dmi` · `762_brass-3` | - | - |
| A161 | `/obj/item/ammo_box/speedloader/strilka310/surplus` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310/surplus` | `icons/obj/weapons/guns/ammo.dmi` · `310_strip-5` | - | - |
| A162 | `/obj/item/ammo_box/stingball` | Ammo box | stingball | `/obj/item/ammo_casing/stingballer` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `stingball_mag` | - | - |
| A163 | `/obj/item/ammo_casing/a223` | Casing | a223 | - | `icons/obj/weapons/guns/ammo.dmi` · `223-casing-live` | - | - |
| A164 | `/obj/item/ammo_casing/a223/weak` | Casing | a223 | - | `icons/obj/weapons/guns/ammo.dmi` · `223-casing-live` | - | - |
| A165 | `/obj/item/ammo_casing/a40mm/tear_gas` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | - | - |
| A166 | `/obj/item/ammo_casing/a50ae` | Casing | .50AE | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A167 | `/obj/item/ammo_casing/a75` | Casing | .75 | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A168 | `/obj/item/ammo_casing/b50cal` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | - | - |
| A169 | `/obj/item/ammo_casing/c14mm` | Casing | 14mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A170 | `/obj/item/ammo_casing/c160smart` | Casing | .160 Smart | - | `icons/obj/weapons/guns/ammo.dmi` · `smartgun_casing-live` | - | - |
| A171 | `/obj/item/ammo_casing/c300` | Casing | 300comp | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A172 | `/obj/item/ammo_casing/c34` | Casing | c34acp | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A173 | `/obj/item/ammo_casing/c357/peacemaker` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A174 | `/obj/item/ammo_casing/c35sol` | Casing | .35 Sol Short | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35sol-live` | - | - |
| A175 | `/obj/item/ammo_casing/c35sol/incapacitator` | Casing | .35 Sol Short | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35sol_disabler-live` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_casing/c35sol` | - |
| A176 | `/obj/item/ammo_casing/c35sol/ripper` | Casing | .35 Sol Short | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35sol_shrapnel-live` | #7A0BB7 · Sprite variant pixels · vs `/obj/item/ammo_casing/c35sol` | - |
| A177 | `/obj/item/ammo_casing/c38/c32` | Casing | .32 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A178 | `/obj/item/ammo_casing/c38/holy` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A179 | `/obj/item/ammo_casing/c40sol` | Casing | .40 Sol Long | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40sol-live` | - | - |
| A180 | `/obj/item/ammo_casing/c40sol/fragmentation` | Casing | .40 Sol Long | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40sol_disabler-live` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_casing/c40sol` | - |
| A181 | `/obj/item/ammo_casing/c45/reaper` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A182 | `/obj/item/ammo_casing/c585trappiste` | Casing | .585 Trappiste | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585trappiste-live` | - | - |
| A183 | `/obj/item/ammo_casing/c585trappiste/incapacitator` | Casing | .585 Trappiste | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585trappiste_disabler-live` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_casing/c585trappiste` | - |
| A184 | `/obj/item/ammo_casing/c980grenade` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_solid-live` | - | - |
| A185 | `/obj/item/ammo_casing/c980grenade/riot` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_gas-live` | - | - |
| A186 | `/obj/item/ammo_casing/c980grenade/shrapnel` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_explosive-live` | - | - |
| A187 | `/obj/item/ammo_casing/c980grenade/shrapnel/phosphor` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_gas_alternate-live` | - | - |
| A188 | `/obj/item/ammo_casing/c980grenade/smoke` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_smoke-live` | - | - |
| A189 | `/obj/item/ammo_casing/c9mm/security` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A190 | `/obj/item/ammo_casing/canister_shot` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `canister_shot-live` | - | - |
| A191 | `/obj/item/ammo_casing/gumball` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A192 | `/obj/item/ammo_casing/gumball/harmful` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A193 | `/obj/item/ammo_casing/harpoon` | Casing | harpoon | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A194 | `/obj/item/ammo_casing/junk` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | - | - |
| A195 | `/obj/item/ammo_casing/junk/hunter` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | - | - |
| A196 | `/obj/item/ammo_casing/junk/reaper` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | - | - |
| A197 | `/obj/item/ammo_casing/junk/ripper` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | - | - |
| A198 | `/obj/item/ammo_casing/junk/shock` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | - | - |
| A199 | `/obj/item/ammo_casing/lollipop` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A200 | `/obj/item/ammo_casing/lollipop/harmful` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A201 | `/obj/item/ammo_casing/m7mm` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | - | - |
| A202 | `/obj/item/ammo_casing/magic/honk` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A203 | `/obj/item/ammo_casing/mm20x138` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | - | - |
| A204 | `/obj/item/ammo_casing/mm40` | Casing | 40MM_shell | - | `icons/obj/weapons/guns/ammo.dmi` · `40mm-shell-live` | - | - |
| A205 | `/obj/item/ammo_casing/p50` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | - | - |
| A206 | `/obj/item/ammo_casing/p50/disruptor` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50disruptor-live` | #2D81FF · Sprite variant pixels · vs `/obj/item/ammo_casing/p50` | - |
| A207 | `/obj/item/ammo_casing/p50/marksman` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | - | - |
| A208 | `/obj/item/ammo_casing/p50/penetrator` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | - | - |
| A209 | `/obj/item/ammo_casing/p50/surplus` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | - | - |
| A210 | `/obj/item/ammo_casing/p60strela` | Casing | .60 Strela | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `amr_bullet-live` | - | - |
| A211 | `/obj/item/ammo_casing/pea` | Casing | pea | - | `icons/obj/weapons/guns/ammo.dmi` · `pea-live` | - | - |
| A212 | `/obj/item/ammo_casing/pepperball` | Casing | pepperball | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A213 | `/obj/item/ammo_casing/rebar` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A214 | `/obj/item/ammo_casing/rebar/healium` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A215 | `/obj/item/ammo_casing/rebar/hydrogen` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A216 | `/obj/item/ammo_casing/rebar/paperball` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A217 | `/obj/item/ammo_casing/rebar/supermatter` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A218 | `/obj/item/ammo_casing/rebar/syndie` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A219 | `/obj/item/ammo_casing/rebar/zaukerite` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A220 | `/obj/item/ammo_casing/security` | Casing | 9x19 Security | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A221 | `/obj/item/ammo_casing/security_missile` | Casing | 69mm | - | `modular_zubbers/icons/obj/weapons/guns/sec_missile.dmi` · `?` | - | - |
| A222 | `/obj/item/ammo_casing/shotgun/honkshot` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `honkshell-live` | - | - |
| A223 | `/obj/item/ammo_casing/shotgun/incapacitate` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `bountyshell-live` | - | - |
| A224 | `/obj/item/ammo_casing/shotgun/junk` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `improvshell-live` | - | - |
| A225 | `/obj/item/ammo_casing/smart/a10x28` | Casing | a10x28 | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A226 | `/obj/item/ammo_casing/stingballer` | Casing | stingball | - | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `stingball-live` | - | - |
| A227 | `/obj/item/ammo_casing/strilka310` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | - | - |
| A228 | `/obj/item/ammo_casing/strilka310/enchanted` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | - | - |
| A229 | `/obj/item/ammo_casing/strilka310/lionhunter` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | - | - |
| A230 | `/obj/item/ammo_casing/strilka310/lionhunter/clock` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | - | - |
| A231 | `/obj/item/ammo_casing/strilka310/surplus` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | - | - |
| A232 | `/obj/item/storage/box/security_missiles` | Ammo box | 69mm | `/obj/item/ammo_casing/security_missile` | `modular_zubbers/icons/obj/weapons/guns/sec_missile.dmi` · `rocket_box` | - | - |
| A233 | `/obj/item/storage/box/syndie_kit/sniper_surplus` | Ammo box | .50BMG | `/obj/item/ammo_casing/p50/surplus` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `syndiebox` | - | - |
| A234 | `/obj/item/storage/toolbox/ammobox/strilka310` | Ammo box | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A235 | `/obj/item/storage/toolbox/ammobox/strilka310/surplus` | Ammo box | .310 strilka | `/obj/item/ammo_casing/strilka310/surplus` | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |

### Beanbag

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A236 | `/obj/item/ammo_box/advanced/s12gauge/bean` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `bean-full` | - | - |
| A237 | `/obj/item/ammo_box/magazine/beandog` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A238 | `/obj/item/ammo_box/magazine/internal/shot` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A239 | `/obj/item/ammo_box/magazine/internal/shot/dual` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A240 | `/obj/item/ammo_box/magazine/internal/shot/less_lethal` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A241 | `/obj/item/ammo_box/magazine/internal/shot/single` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A242 | `/obj/item/ammo_box/magazine/internal/shot/somewhatextended` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A243 | `/obj/item/ammo_casing/shotgun/beanbag` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `bshell-live` | - | - |
| A244 | `/obj/item/storage/box/beanbag` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |

### Buckshot

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A245 | `/obj/item/ammo_box/a40mm/flak` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm/flak` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | - | - |
| A246 | `/obj/item/ammo_box/advanced/s12gauge/antitide` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/antitide` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `antitide-full` | - | - |
| A247 | `/obj/item/ammo_box/advanced/s12gauge/buckshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `buckshot-full` | - | - |
| A248 | `/obj/item/ammo_box/advanced/s12gauge/buckshot/marine` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `buckshot-full` | - | - |
| A249 | `/obj/item/ammo_box/advanced/s12gauge/hornet` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/beehive` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `beehive-full` | - | - |
| A250 | `/obj/item/ammo_box/advanced/s12gauge/milspec_buckshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/milspec` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `milspec_buckshot-full` | - | - |
| A251 | `/obj/item/ammo_box/advanced/s12gauge/old_buckshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/old` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `old_buckshot-full` | - | - |
| A252 | `/obj/item/ammo_box/magazine/internal/shot/as2/ubsg` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A253 | `/obj/item/ammo_box/magazine/internal/shot/extended` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A254 | `/obj/item/ammo_box/magazine/internal/shot/lethal` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A255 | `/obj/item/ammo_box/magazine/internal/shot/tube/buckshot` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A256 | `/obj/item/ammo_box/magazine/m12g` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/milspec` | `icons/obj/weapons/guns/ammo.dmi` · `m12gb-8` | - | - |
| A257 | `/obj/item/ammo_casing/a40mm/flak` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | - | - |
| A258 | `/obj/item/ammo_casing/shotgun/antitide` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `lasershell-live` | - | - |
| A259 | `/obj/item/ammo_casing/shotgun/beehive` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cnrshell-live` | - | - |
| A260 | `/obj/item/ammo_casing/shotgun/buckshot` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `gshell-live` | - | - |
| A261 | `/obj/item/ammo_casing/shotgun/buckshot/milspec` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `gshell-live` | - | - |
| A262 | `/obj/item/ammo_casing/shotgun/buckshot/old` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `gshell-live` | - | - |
| A263 | `/obj/item/storage/box/lethalshot` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |
| A264 | `/obj/item/storage/box/lethalshot/old` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/old` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |

### Compressed

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A265 | `/obj/item/ammo_box/magazine/wt550m9/compressed` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/compressed` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #00618E · ammo_band_color | +46x30mmab / #00618E / - |
| A266 | `/obj/item/ammo_box/magazine/wt550m9/compressed/super` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/compressed` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #072E40 · ammo_band_color | +46x30mmab / #072E40 / - |
| A267 | `/obj/item/ammo_casing/c46x30mm/compressed` | Casing | 4.6x30mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Cryogenic

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A268 | `/obj/item/ammo_box/magazine/m38/iceblox` | Magazine | .38 | `/obj/item/ammo_casing/c38/iceblox` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #0DE3FF · ammo_band_color | +38mag_ammo_band / #0de3ff / - |
| A269 | `/obj/item/ammo_box/speedloader/c38/iceblox` | Speed loader | .38 | `/obj/item/ammo_casing/c38/iceblox` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #0DE3FF · ammo_band_color | +38_ammo_band / #0de3ff / - |
| A270 | `/obj/item/ammo_casing/c38/iceblox` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Dart

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A271 | `/obj/item/ammo_box/advanced/s12gauge/dart` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/dart` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `dart-full` | - | - |
| A272 | `/obj/item/ammo_box/advanced/s12gauge/dart_bioterror` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/dart/bioterror` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `dart_bioterror-full` | - | - |
| A273 | `/obj/item/ammo_box/advanced/s12gauge/dart_large` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/dart/large` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `dart_large-full` | - | - |
| A274 | `/obj/item/ammo_box/magazine/m12g/bioterror` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/dart/bioterror` | `icons/obj/weapons/guns/ammo.dmi` · `m12gt-8` | #549500 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A275 | `/obj/item/ammo_casing/dnainjector` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A276 | `/obj/item/ammo_casing/junk/ants` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | - | - |
| A277 | `/obj/item/ammo_casing/shotgun/dart` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cshell-live` | - | - |
| A278 | `/obj/item/ammo_casing/shotgun/dart/bioterror` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cshell-live` | - | - |
| A279 | `/obj/item/ammo_casing/shotgun/dart/large` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cshell-live` | - | - |
| A280 | `/obj/item/ammo_casing/syringegun` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A281 | `/obj/item/ammo_casing/syringegun/dart` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A282 | `/obj/item/storage/box/large_dart` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/dart/large` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |

### Energy

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A283 | `/obj/item/ammo_box/advanced/s12gauge/laser` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/scatterlaser` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `laser-full` | - | - |
| A284 | `/obj/item/ammo_box/magazine/internal/bow/clockwork` | Magazine | arrow | `/obj/item/ammo_casing/arrow/clockbolt` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A285 | `/obj/item/ammo_box/magazine/recharge` | Magazine | laser | `/obj/item/ammo_casing/laser` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | - | - |
| A286 | `/obj/item/ammo_box/magazine/recharge/ctf` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | - | - |
| A287 | `/obj/item/ammo_box/magazine/recharge/ctf/deagle` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/deagle` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | - | - |
| A288 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | - | - |
| A289 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/blue` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman/blue` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | - | - |
| A290 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/green` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman/green` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | - | - |
| A291 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/red` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman/red` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | - | - |
| A292 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/yellow` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman/yellow` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | - | - |
| A293 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | - | - |
| A294 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/blue` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle/blue` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | - | - |
| A295 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/green` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle/green` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | - | - |
| A296 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/red` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle/red` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | - | - |
| A297 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/yellow` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle/yellow` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | - | - |
| A298 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | - | - |
| A299 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/blue` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun/blue` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | - | - |
| A300 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/green` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun/green` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | - | - |
| A301 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/red` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun/red` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | - | - |
| A302 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/yellow` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun/yellow` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | - | - |
| A303 | `/obj/item/ammo_box/magazine/recharge/marksman` | Magazine | laser | `/obj/item/ammo_casing/laser/marksman` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | - | - |
| A304 | `/obj/item/ammo_casing/arrow/clockbolt` | Casing | arrow | - | `modular_skyrat/modules/clock_cult/icons/weapons/ammo.dmi` · `?` | - | - |
| A305 | `/obj/item/ammo_casing/shotgun/scatterlaser` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `lshell-live` | - | - |

### Explosive

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A306 | `/obj/item/ammo_box/a40mm` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | - | - |
| A307 | `/obj/item/ammo_box/advanced/s12gauge/frag12` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/frag12` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `frag12-full` | - | - |
| A308 | `/obj/item/ammo_box/c980grenade/explosive` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/explosive` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_explosive-full` | #C2C1C9 · Sprite variant pixels · vs `/obj/item/ammo_box/c980grenade` | - |
| A309 | `/obj/item/ammo_box/magazine/internal/cylinder/grenademulti` | Magazine | 40mm | `/obj/item/ammo_casing/a40mm` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A310 | `/obj/item/ammo_box/magazine/internal/grenadelauncher` | Magazine | 40mm | `/obj/item/ammo_casing/a40mm` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A311 | `/obj/item/ammo_box/magazine/internal/rocketlauncher` | Magazine | 84mm | `/obj/item/ammo_casing/rocket` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A312 | `/obj/item/ammo_box/magazine/internal/rocketlauncher/empty` | Magazine | 84mm | `/obj/item/ammo_casing/rocket` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A313 | `/obj/item/ammo_box/magazine/internal/shot/lake` | Magazine | 40mm | `/obj/item/ammo_casing/a40mm` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A314 | `/obj/item/ammo_box/rocket` | Ammo box | 84mm | `/obj/item/ammo_casing/rocket` | `icons/obj/weapons/guns/ammo.dmi` · `rocketbundle-3` | - | - |
| A315 | `/obj/item/ammo_casing/a40mm` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | - | - |
| A316 | `/obj/item/ammo_casing/c980grenade/explosive` | Casing | .980 Tydhouer | - | `modular_~maverick/icons/obj/weapons/guns/ammo/carwo_he.dmi` · `980_he-live` | - | - |
| A317 | `/obj/item/ammo_casing/rocket` | Casing | 84mm | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A318 | `/obj/item/ammo_casing/rocket/reverse` | Casing | 84mm | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A319 | `/obj/item/ammo_casing/rocket/weak` | Casing | 84mm | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A320 | `/obj/item/ammo_casing/shotgun/frag12` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `heshell-live` | - | - |

### Flare

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A321 | `/obj/item/ammo_box/magazine/m38/flare` | Magazine | .38 | `/obj/item/ammo_casing/c38/flare` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #F60021 · ammo_band_color | +38mag_ammo_band / #f60021 / - |
| A322 | `/obj/item/ammo_box/speedloader/c38/flare` | Speed loader | .38 | `/obj/item/ammo_casing/c38/flare` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #F60021 · ammo_band_color | +38_ammo_band / #f60021 / - |
| A323 | `/obj/item/ammo_casing/c38/flare` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `sL-casing-live` | - | - |

### Flechette

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A324 | `/obj/item/ammo_box/advanced/s12gauge/donk` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/flechette/donk` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `donk-full` | #FFB840 · Sprite variant pixels · vs `/obj/item/ammo_box/advanced/s12gauge` | - |
| A325 | `/obj/item/ammo_box/advanced/s12gauge/flechette` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/flechette` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `flechette-full` | #FFFF0B · Sprite variant pixels · vs `/obj/item/ammo_box/advanced/s12gauge` | - |
| A326 | `/obj/item/ammo_box/magazine/internal/shot/single/musket` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/flechette/donk` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A327 | `/obj/item/ammo_box/magazine/m12g/donk` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/flechette/donk` | `icons/obj/weapons/guns/ammo.dmi` · `m12gd-8` | #EC8735 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A328 | `/obj/item/ammo_box/magazine/m12g/flechette` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/flechette` | `icons/obj/weapons/guns/ammo.dmi` · `m12gfl-8` | #FFE28A · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A329 | `/obj/item/ammo_casing/shotgun/flechette` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `flechette-live` | - | - |
| A330 | `/obj/item/ammo_casing/shotgun/flechette/donk` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `flechette_donk-live` | - | - |
| A331 | `/obj/item/storage/box/syndie_kit/shotgun_surplus` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/flechette/donk` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `syndiebox` | - | - |

### Foam

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A332 | `/obj/item/ammo_box/foambox` | Ammo box | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/toy.dmi` · `foambox` | - | - |
| A333 | `/obj/item/ammo_box/foambox/mini` | Ammo box | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/toy.dmi` · `foambox_mini` | - | - |
| A334 | `/obj/item/ammo_box/foambox/riot` | Ammo box | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/toy.dmi` · `foambox_riot` | #802828 · Sprite variant pixels · vs `/obj/item/ammo_box/foambox` | - |
| A335 | `/obj/item/ammo_box/foambox/riot/mini` | Ammo box | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/toy.dmi` · `foambox_riot_mini` | - | - |
| A336 | `/obj/item/ammo_box/magazine/internal/foamforce_implant` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A337 | `/obj/item/ammo_box/magazine/internal/shot/toy` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A338 | `/obj/item/ammo_box/magazine/internal/shot/toy/crossbow` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A339 | `/obj/item/ammo_box/magazine/internal/shot/toy/crossbow/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A340 | `/obj/item/ammo_box/magazine/internal/shot/toy/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A341 | `/obj/item/ammo_box/magazine/toy` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A342 | `/obj/item/ammo_box/magazine/toy/m762` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | - | - |
| A343 | `/obj/item/ammo_box/magazine/toy/m762/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | - | - |
| A344 | `/obj/item/ammo_box/magazine/toy/pistol` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | - | - |
| A345 | `/obj/item/ammo_box/magazine/toy/pistol/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | - | - |
| A346 | `/obj/item/ammo_box/magazine/toy/smg` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | - | - |
| A347 | `/obj/item/ammo_box/magazine/toy/smg/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | - | - |
| A348 | `/obj/item/ammo_box/magazine/toy/smgm45` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-toy-base` | - | - |
| A349 | `/obj/item/ammo_box/magazine/toy/smgm45/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-riot-base` | - | - |
| A350 | `/obj/item/ammo_casing/foam_dart` | Casing | foam force | - | `icons/obj/weapons/guns/toy.dmi` · `?` | - | - |
| A351 | `/obj/item/ammo_casing/foam_dart/riot` | Casing | foam force | - | `icons/obj/weapons/guns/toy.dmi` · `?` | - | - |

### Hollow point

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A352 | `/obj/item/ammo_box/c10mm/hp` | Ammo box | 10mm | `/obj/item/ammo_casing/c10mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | - | - |
| A353 | `/obj/item/ammo_box/c585trappiste/hollowpoint` | Ammo box | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste/hollowpoint` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585box_shrapnel-full` | #9D1DE8 · Sprite variant pixels · vs `/obj/item/ammo_box/c585trappiste` | - |
| A354 | `/obj/item/ammo_box/c9mm/hp` | Ammo box | 9mm | `/obj/item/ammo_casing/c9mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | - | - |
| A355 | `/obj/item/ammo_box/magazine/m10mm/hp` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #FF9900 · ammo_band_color | +9x19ab / #ff9900 / - |
| A356 | `/obj/item/ammo_box/magazine/m38/dumdum` | Magazine | .38 | `/obj/item/ammo_casing/c38/dumdum` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #FFE601 · ammo_band_color | +38mag_ammo_band / #ffe601 / - |
| A357 | `/obj/item/ammo_box/magazine/m7mm/hollow` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/hollow` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #FF9900 · ammo_band_color | +a7mmab / #ff9900 / - |
| A358 | `/obj/item/ammo_box/magazine/m9mm/hp` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/hp` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-12` | #FF9900 · ammo_band_color | +9x19ab / #ff9900 / - |
| A359 | `/obj/item/ammo_box/magazine/m9mm/stendo/hp` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/hp` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `g18_hp-full` | #DEB63D · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m9mm/stendo` | +9x19ab / - / - |
| A360 | `/obj/item/ammo_box/magazine/m9mm_aps/hp` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `9mmaps-15` | #FF9900 · ammo_band_color | +9mmapsab / #ff9900 / - |
| A361 | `/obj/item/ammo_box/magazine/smgm45/hp` | Magazine | .45 | `/obj/item/ammo_casing/c45/hp` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | #FF9900 · ammo_band_color | +c20rab / #ff9900 / - |
| A362 | `/obj/item/ammo_box/speedloader/c38/dumdum` | Speed loader | .38 | `/obj/item/ammo_casing/c38/dumdum` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #FFE601 · ammo_band_color | +38_ammo_band / #ffe601 / - |
| A363 | `/obj/item/ammo_casing/c10mm/hp` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A364 | `/obj/item/ammo_casing/c38/dumdum` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A365 | `/obj/item/ammo_casing/c45/hp` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A366 | `/obj/item/ammo_casing/c585trappiste/hollowpoint` | Casing | .585 Trappiste | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585trappiste_shrapnel-live` | #7A0BB7 · Sprite variant pixels · vs `/obj/item/ammo_casing/c585trappiste` | - |
| A367 | `/obj/item/ammo_casing/c9mm/hp` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A368 | `/obj/item/ammo_casing/m7mm/hollow` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | - | - |
| A369 | `/obj/item/ammo_box/c10mm/speedloader/hp (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #DF00AE · ammo_band_color (earlier full art) | +38_ammo_band / #df00ae / - |
| A370 | `/obj/item/ammo_casing/c10mm/hp (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Homing

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A371 | `/obj/item/ammo_box/speedloader/c357/heartseeker` | Speed loader | .357 | `/obj/item/ammo_casing/c357/heartseeker` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | #A91E1E · ammo_band_color | +357_ammo_band / #a91e1e / - |
| A372 | `/obj/item/ammo_casing/a357/heartseeker` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |
| A373 | `/obj/item/ammo_casing/c357/heartseeker` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### IHDF

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A374 | `/obj/item/ammo_box/c10mm/speedloader/ihdf (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/ihdf` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #3D3181 · ammo_band_color (earlier full art) | +38_ammo_band / #3d3181 / - |
| A375 | `/obj/item/ammo_casing/c10mm/ihdf (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Incendiary

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A376 | `/obj/item/ammo_box/a40mm/incendiary` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm/incendiary` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | - | - |
| A377 | `/obj/item/ammo_box/advanced/s12gauge/dragonsbreath` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/dragonsbreath` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `dragonsbreath-full` | - | - |
| A378 | `/obj/item/ammo_box/advanced/s12gauge/incendiary` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/incendiary` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `incendiary-full` | - | - |
| A379 | `/obj/item/ammo_box/advanced/s12gauge/precision_incendiary` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/incendiary/no_trail` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `precision_incendiary-full` | - | - |
| A380 | `/obj/item/ammo_box/c10mm/fire` | Ammo box | 10mm | `/obj/item/ammo_casing/c10mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | - | - |
| A381 | `/obj/item/ammo_box/c34/fire` | Ammo box | c34acp | `/obj/item/ammo_casing/c34_incendiary` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_34` | - | - |
| A382 | `/obj/item/ammo_box/c40sol/incendiary` | Ammo box | .40 Sol Long | `/obj/item/ammo_casing/c40sol/incendiary` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40box_flame-full` | #E6935C · Sprite variant pixels · vs `/obj/item/ammo_box/c40sol` | - |
| A383 | `/obj/item/ammo_box/c9mm/fire` | Ammo box | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | - | - |
| A384 | `/obj/item/ammo_box/magazine/internal/shot/tube/fire` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/incendiary/no_trail` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A385 | `/obj/item/ammo_box/magazine/m10mm/fire` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #F4001F · ammo_band_color | +9x19ab / #f4001f / - |
| A386 | `/obj/item/ammo_box/magazine/m12g/dragon` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/dragonsbreath` | `icons/obj/weapons/guns/ammo.dmi` · `m12gf-8` | - | - |
| A387 | `/obj/item/ammo_box/magazine/m38/hotshot` | Magazine | .38 | `/obj/item/ammo_casing/c38/hotshot` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #FF7B00 · ammo_band_color | +38mag_ammo_band / #ff7b00 / - |
| A388 | `/obj/item/ammo_box/magazine/m7mm/incen` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/incen` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #F4001F · ammo_band_color | +a7mmab / #f4001f / - |
| A389 | `/obj/item/ammo_box/magazine/m9mm/fire` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-12` | #F4001F · ammo_band_color | +9x19ab / #f4001f / - |
| A390 | `/obj/item/ammo_box/magazine/m9mm/stendo/fire` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `g18_r-full` | #778298 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m9mm/stendo` | +9x19ab / - / - |
| A391 | `/obj/item/ammo_box/magazine/m9mm_aps/fire` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `9mmaps-15` | #F4001F · ammo_band_color | +9mmapsab / #f4001f / - |
| A392 | `/obj/item/ammo_box/magazine/smgm45/incen` | Magazine | .45 | `/obj/item/ammo_casing/c45/inc` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | #F4001F · ammo_band_color | +c20rab / #f4001f / - |
| A393 | `/obj/item/ammo_box/magazine/smgm9mm/fire` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | - | - / #f4001f / - |
| A394 | `/obj/item/ammo_box/magazine/sniper_rounds/incendiary` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/incendiary` | `icons/obj/weapons/guns/ammo.dmi` · `incendiary-ammo` | #E03305 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A395 | `/obj/item/ammo_box/magazine/wt550m9/wtic` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/inc` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #F4001F · ammo_band_color | +46x30mmab / #f4001f / - |
| A396 | `/obj/item/ammo_box/speedloader/c38/hotshot` | Speed loader | .38 | `/obj/item/ammo_casing/c38/hotshot` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #FF7B00 · ammo_band_color | +38_ammo_band / #ff7b00 / - |
| A397 | `/obj/item/ammo_casing/a40mm/incendiary` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | - | - |
| A398 | `/obj/item/ammo_casing/c10mm/fire` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A399 | `/obj/item/ammo_casing/c34_incendiary` | Casing | c34acp | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A400 | `/obj/item/ammo_casing/c38/hotshot` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A401 | `/obj/item/ammo_casing/c40sol/incendiary` | Casing | .40 Sol Long | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40sol_flame-live` | #D15B1B · Sprite variant pixels · vs `/obj/item/ammo_casing/c40sol` | - |
| A402 | `/obj/item/ammo_casing/c45/inc` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A403 | `/obj/item/ammo_casing/c46x30mm/inc` | Casing | 4.6x30mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A404 | `/obj/item/ammo_casing/c9mm/fire` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A405 | `/obj/item/ammo_casing/junk/incendiary` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | - | - |
| A406 | `/obj/item/ammo_casing/m7mm/incen` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | - | - |
| A407 | `/obj/item/ammo_casing/p50/incendiary` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | - | - |
| A408 | `/obj/item/ammo_casing/shotgun/dragonsbreath` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `ishell2-live` | - | - |
| A409 | `/obj/item/ammo_casing/shotgun/incendiary` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `ishell-live` | - | - |
| A410 | `/obj/item/ammo_casing/shotgun/incendiary/no_trail` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `ishell-live` | - | - |
| A411 | `/obj/item/ammo_casing/shrapnel_exploder/phosphor` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A412 | `/obj/item/ammo_box/c10mm/speedloader/fire (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #C41D1A · ammo_band_color (earlier full art) | +38_ammo_band / #c41d1a / - |
| A413 | `/obj/item/ammo_casing/c10mm/fire (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Ion

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A414 | `/obj/item/ammo_box/advanced/s12gauge/ion` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/ion` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `ion-full` | - | - |
| A415 | `/obj/item/ammo_casing/shotgun/ion` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `ionshell-live` | - | - |

### Lethal

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A416 | `/obj/item/ammo_box/c10mm` | Ammo box | 10mm | `/obj/item/ammo_casing/c10mm` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | - | - |
| A417 | `/obj/item/ammo_box/c38` | Ammo box | .38 | `/obj/item/ammo_casing/c38` | `modular_~maverick/icons/obj/weapons/guns/ammo.dmi` · `38box` | - | - |
| A418 | `/obj/item/ammo_box/c45` | Ammo box | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `45box` | - | - |
| A419 | `/obj/item/ammo_box/c46x30mm` | Ammo box | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_46` | - | - |
| A420 | `/obj/item/ammo_box/c9mm` | Ammo box | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | - | - |
| A421 | `/obj/item/ammo_box/magazine/internal/cylinder` | Magazine | .357 | `/obj/item/ammo_casing/c357` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A422 | `/obj/item/ammo_box/magazine/internal/cylinder/defender38` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A423 | `/obj/item/ammo_box/magazine/internal/cylinder/handcrafted_single_action` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A424 | `/obj/item/ammo_box/magazine/internal/cylinder/rev38` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A425 | `/obj/item/ammo_box/magazine/internal/cylinder/rev762` | Magazine | n762 | `/obj/item/ammo_casing/n762` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A426 | `/obj/item/ammo_box/magazine/internal/cylinder/rus357` | Magazine | .357 | `/obj/item/ammo_casing/c357` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A427 | `/obj/item/ammo_box/magazine/internal/doorhickey` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A428 | `/obj/item/ammo_box/magazine/m10mm` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | - | +9x19ab / - / - |
| A429 | `/obj/item/ammo_box/magazine/m38` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | - | +38mag_ammo_band / - / - |
| A430 | `/obj/item/ammo_box/magazine/m38/empty` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | - | +38mag_ammo_band / - / - |
| A431 | `/obj/item/ammo_box/magazine/m45` | Magazine | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `45-8` | - | - |
| A432 | `/obj/item/ammo_box/magazine/m9mm` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-12` | - | +9x19ab / - / - |
| A433 | `/obj/item/ammo_box/magazine/m9mm/stendo` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `g18-full` | - | +9x19ab / - / - |
| A434 | `/obj/item/ammo_box/magazine/m9mm_aps` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `9mmaps-15` | - | +9mmapsab / - / - |
| A435 | `/obj/item/ammo_box/magazine/napad` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `napad_mag-full` | - | - |
| A436 | `/obj/item/ammo_box/magazine/napad/spawns_empty` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `napad_mag-full` | - | - |
| A437 | `/obj/item/ammo_box/magazine/smgm45` | Magazine | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | - | +c20rab / - / - |
| A438 | `/obj/item/ammo_box/magazine/smgm45/empty` | Magazine | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | - | +c20rab / - / - |
| A439 | `/obj/item/ammo_box/magazine/smgm9mm` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | - | - |
| A440 | `/obj/item/ammo_box/magazine/tommygunm45` | Magazine | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `drum45` | - | - |
| A441 | `/obj/item/ammo_box/magazine/uzim9mm` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `uzi9mm-32` | - | - |
| A442 | `/obj/item/ammo_box/magazine/wt550m9` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | - | +46x30mmab / - / - |
| A443 | `/obj/item/ammo_box/n762` | Ammo box | n762 | `/obj/item/ammo_casing/n762` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | - | - |
| A444 | `/obj/item/ammo_box/speedloader/c357` | Speed loader | .357 | `/obj/item/ammo_casing/c357` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | - | +357_ammo_band / - / - |
| A445 | `/obj/item/ammo_box/speedloader/c38` | Speed loader | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | - | +38_ammo_band / - / - |
| A446 | `/obj/item/ammo_casing/c10mm` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A447 | `/obj/item/ammo_casing/c357` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A448 | `/obj/item/ammo_casing/c38` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A449 | `/obj/item/ammo_casing/c45` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A450 | `/obj/item/ammo_casing/c46x30mm` | Casing | 4.6x30mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A451 | `/obj/item/ammo_casing/c9mm` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A452 | `/obj/item/ammo_casing/n762` | Casing | n762 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A453 | `/obj/item/storage/toolbox/ammobox/wt550m9` | Ammo box | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm` | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A454 | `/obj/item/ammo_box/c10mm/speedloader (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #DD6057 · ammo_band_color (earlier full art) | +38_ammo_band / #dd6057 / - |
| A455 | `/obj/item/ammo_casing/c10mm (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Match

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A456 | `/obj/item/ammo_box/c40sol/pierce` | Ammo box | .40 Sol Long | `/obj/item/ammo_casing/c40sol/pierce` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40box_pierce-full` | #F8D860 · Sprite variant pixels · vs `/obj/item/ammo_box/c40sol` | - |
| A457 | `/obj/item/ammo_box/magazine/m38/match` | Magazine | .38 | `/obj/item/ammo_casing/c38/match` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #FF0000A8 · ammo_band_color | +38mag_ammo_band / #ff0000a8 / - |
| A458 | `/obj/item/ammo_box/magazine/m7mm/match` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/match` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #FF0000A8 · ammo_band_color | +a7mmab / #ff0000a8 / - |
| A459 | `/obj/item/ammo_box/speedloader/c357/match` | Speed loader | .357 | `/obj/item/ammo_casing/c357/match` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | #77828A · ammo_band_color | +357_ammo_band / #77828a / - |
| A460 | `/obj/item/ammo_box/speedloader/c38/match` | Speed loader | .38 | `/obj/item/ammo_casing/c38/match` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #FF0000A8 · ammo_band_color | +38_ammo_band / #ff0000a8 / - |
| A461 | `/obj/item/ammo_casing/a357/match` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |
| A462 | `/obj/item/ammo_casing/c357/match` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A463 | `/obj/item/ammo_casing/c38/match` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A464 | `/obj/item/ammo_casing/c40sol/pierce` | Casing | .40 Sol Long | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40sol_pierce-live` | #DCA01B · Sprite variant pixels · vs `/obj/item/ammo_casing/c40sol` | - |
| A465 | `/obj/item/ammo_casing/m7mm/match` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | - | - |

### Phasic

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A466 | `/obj/item/ammo_box/magazine/internal/boltaction/phasic` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310/phasic` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A467 | `/obj/item/ammo_box/magazine/m223/phasic` | Magazine | a223 | `/obj/item/ammo_casing/a223/phasic` | `icons/obj/weapons/guns/ammo.dmi` · `.223-full` | - | +.223ab / - / - |
| A468 | `/obj/item/ammo_box/speedloader/c357/phasic` | Speed loader | .357 | `/obj/item/ammo_casing/c357/phasic` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | #693A6A · ammo_band_color | +357_ammo_band / #693a6a / - |
| A469 | `/obj/item/ammo_box/speedloader/strilka310/phasic` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310/phasic` | `icons/obj/weapons/guns/ammo.dmi` · `310_strip-5` | - | - |
| A470 | `/obj/item/ammo_casing/a223/phasic` | Casing | a223 | - | `icons/obj/weapons/guns/ammo.dmi` · `223-casing-live` | - | - |
| A471 | `/obj/item/ammo_casing/a357/phasic` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |
| A472 | `/obj/item/ammo_casing/c357/phasic` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A473 | `/obj/item/ammo_casing/junk/phasic` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | - | - |
| A474 | `/obj/item/ammo_casing/strilka310/phasic` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | - | - |

### Rubber

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A475 | `/obj/item/ammo_box/a40mm/rubber` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm/rubber` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | - | - |
| A476 | `/obj/item/ammo_box/advanced/s12gauge/rubber` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `rubber-full` | - | - |
| A477 | `/obj/item/ammo_box/magazine/internal/shot/com` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A478 | `/obj/item/ammo_box/magazine/internal/shot/com/compact` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A479 | `/obj/item/ammo_box/magazine/internal/shot/riot` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A480 | `/obj/item/ammo_box/magazine/internal/shot/tube` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A481 | `/obj/item/ammo_box/magazine/m38/match/bouncy` | Magazine | .38 | `/obj/item/ammo_casing/c38/match/bouncy` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #3D3181 · ammo_band_color | +38mag_ammo_band / #3d3181 / - |
| A482 | `/obj/item/ammo_box/magazine/m7mm/bouncy` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/bouncy` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #FF0000A8 · ammo_band_color | +a7mmab / #ff0000a8 / - |
| A483 | `/obj/item/ammo_box/magazine/m7mm/bouncy/hicap` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/bouncy` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #FF0000A8 · ammo_band_color | +a7mmab / #ff0000a8 / - |
| A484 | `/obj/item/ammo_box/speedloader/c38/match/bouncy` | Speed loader | .38 | `/obj/item/ammo_casing/c38/match/bouncy` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #3D3181 · ammo_band_color | +38_ammo_band / #3d3181 / - |
| A485 | `/obj/item/ammo_casing/a40mm/rubber` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | - | - |
| A486 | `/obj/item/ammo_casing/c38/match/bouncy` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A487 | `/obj/item/ammo_casing/m7mm/bouncy` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | - | - |
| A488 | `/obj/item/ammo_casing/shotgun/rubbershot` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `rshell-live` | - | - |
| A489 | `/obj/item/storage/box/rubbershot` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |
| A490 | `/obj/item/ammo_box/c10mm/speedloader/rubber (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/rubber` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #1824C5 · ammo_band_color (earlier full art) | +38_ammo_band / #1824c5 / - |
| A491 | `/obj/item/ammo_box/magazine/internal/cylinder/nt_sec (historical)` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm/rubber` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A492 | `/obj/item/ammo_casing/c10mm/rubber (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Slug

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A493 | `/obj/item/ammo_box/advanced/s12gauge` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `slug-full` | - | - |
| A494 | `/obj/item/ammo_box/advanced/s12gauge/breaching` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/breacher` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `breacher-full` | - | - |
| A495 | `/obj/item/ammo_box/advanced/s12gauge/executioner` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/executioner` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `executioner-full` | - | - |
| A496 | `/obj/item/ammo_box/advanced/s12gauge/frangible` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/frangible` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `fslug-full` | - | - |
| A497 | `/obj/item/ammo_box/advanced/s12gauge/generic` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun` | `modular_zubbers/icons/obj/weapons/guns/shotgun_shell_box_gags.dmi` · `n-full` | - | - |
| A498 | `/obj/item/ammo_box/advanced/s12gauge/hunter` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/hunter` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `hunter-full` | - | - |
| A499 | `/obj/item/ammo_box/advanced/s12gauge/meteor` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/meteorslug` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `meteor-full` | - | - |
| A500 | `/obj/item/ammo_box/advanced/s12gauge/milspec` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/milspec` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `milspec-full` | - | - |
| A501 | `/obj/item/ammo_box/advanced/s12gauge/pulse` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/pulseslug` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `pulse-full` | - | - |
| A502 | `/obj/item/ammo_box/advanced/s12gauge/pulverizer` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/pulverizer` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `pulverizer-full` | - | - |
| A503 | `/obj/item/ammo_box/magazine/internal/cylinder/rev12ga` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A504 | `/obj/item/ammo_box/magazine/internal/shot/dual/breacherslug` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/breacher` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A505 | `/obj/item/ammo_box/magazine/internal/shot/dual/slugs` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A506 | `/obj/item/ammo_box/magazine/internal/shot/tube/slug` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A507 | `/obj/item/ammo_box/magazine/m12g/empty` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `m12gb-8` | - | - |
| A508 | `/obj/item/ammo_box/magazine/m12g/meteor` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/meteorslug` | `icons/obj/weapons/guns/ammo.dmi` · `m12gbc-8` | #72382D · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A509 | `/obj/item/ammo_box/magazine/m12g/slug` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/milspec` | `icons/obj/weapons/guns/ammo.dmi` · `m12gsl-8` | #D9D9D9 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A510 | `/obj/item/ammo_casing/shotgun` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `blshell-live` | - | - |
| A511 | `/obj/item/ammo_casing/shotgun/breacher` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `breacher-live` | - | - |
| A512 | `/obj/item/ammo_casing/shotgun/executioner` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `stunshell-live` | - | - |
| A513 | `/obj/item/ammo_casing/shotgun/frangible` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `breacher-live` | - | - |
| A514 | `/obj/item/ammo_casing/shotgun/hunter` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `huntershell-live` | - | - |
| A515 | `/obj/item/ammo_casing/shotgun/meteorslug` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `mshell-live` | - | - |
| A516 | `/obj/item/ammo_casing/shotgun/milspec` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `blshell-live` | - | - |
| A517 | `/obj/item/ammo_casing/shotgun/pulseslug` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `pshell-live` | - | - |
| A518 | `/obj/item/ammo_casing/shotgun/pulverizer` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `stunshell-live` | - | - |
| A519 | `/obj/item/storage/box/breacherslug` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/breacher` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |
| A520 | `/obj/item/storage/box/slugs` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |

### Spent

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A521 | `/obj/item/ammo_box/advanced/s12gauge/spent_buckshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/spent` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `spent_buckshot-full` | - | - |
| A522 | `/obj/item/ammo_casing/c357/spent` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |
| A523 | `/obj/item/ammo_casing/c38/c32/spent` | Casing | .32 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |
| A524 | `/obj/item/ammo_casing/c45/spent` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |
| A525 | `/obj/item/ammo_casing/shotgun/buckshot/spent` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `gshell` | #3F3F3F · Sprite variant pixels · vs `/obj/item/ammo_casing/shotgun/buckshot` | - |
| A526 | `/obj/item/ammo_casing/spent` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |

### Stun

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A527 | `/obj/item/ammo_box/advanced/s12gauge/taser` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/stunslug` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `taser-full` | - | - |
| A528 | `/obj/item/ammo_box/magazine/m12g/stun` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/stunslug` | `icons/obj/weapons/guns/ammo.dmi` · `m12gs-8` | #FFCC00 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A529 | `/obj/item/ammo_casing/arrow/taser` | Casing | arrow | - | `modular_zubbers/icons/obj/weapons/guns/arrows.dmi` · `?` | - | - |
| A530 | `/obj/item/ammo_casing/shotgun/stunslug` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `stunshell-live` | - | - |

### Tracking

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A531 | `/obj/item/ammo_box/magazine/m38/trac` | Magazine | .38 | `/obj/item/ammo_casing/c38/trac` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #BD0ED4 · ammo_band_color | +38mag_ammo_band / #bd0ed4 / - |
| A532 | `/obj/item/ammo_box/speedloader/c38/trac` | Speed loader | .38 | `/obj/item/ammo_casing/c38/trac` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #BD0ED4 · ammo_band_color | +38_ammo_band / #bd0ed4 / - |
| A533 | `/obj/item/ammo_casing/c38/trac` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### True Strike

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A534 | `/obj/item/ammo_box/magazine/m38/true` | Magazine | .38 | `/obj/item/ammo_casing/c38/match/true` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #FF05DE · ammo_band_color | +38mag_ammo_band / #ff05de / - |
| A535 | `/obj/item/ammo_box/speedloader/c38/true` | Speed loader | .38 | `/obj/item/ammo_casing/c38/match/true` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #FF05DE · ammo_band_color | +38_ammo_band / #ff05de / - |
| A536 | `/obj/item/ammo_casing/c38/match/true` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |

### Unclassified

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Mark hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A537 | `/obj/item/ammo_box` | Ammo box | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A538 | `/obj/item/ammo_box/advanced` | Ammo box | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A539 | `/obj/item/ammo_box/advanced/s12gauge/techshell` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/techshell` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `techshell-full` | - | - |
| A540 | `/obj/item/ammo_box/magazine` | Magazine | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A541 | `/obj/item/ammo_box/magazine/internal` | Magazine | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A542 | `/obj/item/ammo_box/magazine/internal/hook` | Magazine | hook | `/obj/item/ammo_casing/magic/hook` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A543 | `/obj/item/ammo_box/magazine/recharge/plasma_battery` | Magazine | laser | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `?` | - | - |
| A544 | `/obj/item/ammo_box/speedloader` | Speed loader | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A545 | `/obj/item/ammo_casing` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |
| A546 | `/obj/item/ammo_casing/a357` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | - | - |
| A547 | `/obj/item/ammo_casing/bullsquid` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A548 | `/obj/item/ammo_casing/glockroach` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A549 | `/obj/item/ammo_casing/hivebot` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A550 | `/obj/item/ammo_casing/magic` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A551 | `/obj/item/ammo_casing/magic/animate` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A552 | `/obj/item/ammo_casing/magic/antag` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A553 | `/obj/item/ammo_casing/magic/antag/cult` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A554 | `/obj/item/ammo_casing/magic/antag/heretic` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A555 | `/obj/item/ammo_casing/magic/antimagic` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A556 | `/obj/item/ammo_casing/magic/arcane_barrage` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A557 | `/obj/item/ammo_casing/magic/arcane_barrage/blood` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A558 | `/obj/item/ammo_casing/magic/babel` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A559 | `/obj/item/ammo_casing/magic/bald` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A560 | `/obj/item/ammo_casing/magic/bloodchill` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A561 | `/obj/item/ammo_casing/magic/booze` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A562 | `/obj/item/ammo_casing/magic/bounty` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A563 | `/obj/item/ammo_casing/magic/change` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A564 | `/obj/item/ammo_casing/magic/chaos` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A565 | `/obj/item/ammo_casing/magic/death` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A566 | `/obj/item/ammo_casing/magic/door` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A567 | `/obj/item/ammo_casing/magic/fireball` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A568 | `/obj/item/ammo_casing/magic/flying` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A569 | `/obj/item/ammo_casing/magic/freeze` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A570 | `/obj/item/ammo_casing/magic/hallucination` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A571 | `/obj/item/ammo_casing/magic/heal` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A572 | `/obj/item/ammo_casing/magic/hook` | Casing | hook | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A573 | `/obj/item/ammo_casing/magic/hook/bounty` | Casing | hook | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A574 | `/obj/item/ammo_casing/magic/hook/contractor` | Casing | hook | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A575 | `/obj/item/ammo_casing/magic/levitate` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A576 | `/obj/item/ammo_casing/magic/locker` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A577 | `/obj/item/ammo_casing/magic/midas_round` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A578 | `/obj/item/ammo_casing/magic/necropotence` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A579 | `/obj/item/ammo_casing/magic/nothing` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A580 | `/obj/item/ammo_casing/magic/pax` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A581 | `/obj/item/ammo_casing/magic/pizza` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A582 | `/obj/item/ammo_casing/magic/plague` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A583 | `/obj/item/ammo_casing/magic/prank` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A584 | `/obj/item/ammo_casing/magic/rebellion` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A585 | `/obj/item/ammo_casing/magic/repulse` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A586 | `/obj/item/ammo_casing/magic/safety` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A587 | `/obj/item/ammo_casing/magic/shrink` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A588 | `/obj/item/ammo_casing/magic/shrink/wand` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A589 | `/obj/item/ammo_casing/magic/spellblade` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A590 | `/obj/item/ammo_casing/magic/swap` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A591 | `/obj/item/ammo_casing/magic/teleport` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A592 | `/obj/item/ammo_casing/magic/tentacle` | Casing | tentacle | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A593 | `/obj/item/ammo_casing/magic/tentacle_staff` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A594 | `/obj/item/ammo_casing/magic/wipe` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A595 | `/obj/item/ammo_casing/magic/zap` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A596 | `/obj/item/ammo_casing/shotgun/techshell` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cshell` | - | - |
| A597 | `/obj/item/ammo_casing/smart` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A598 | `/obj/item/ammo_casing/xenospit` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A599 | `/obj/item/ammo_casing/xenospit/spread/lethal` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | - | - |
| A600 | `/obj/item/storage/box/ammo_box` | Ammo box | - | - | `modular_skyrat/modules/microfusion/icons/microfusion_cells.dmi` · `microfusion_box` | - | - |
| A601 | `/obj/item/storage/box/ammo_box/revolver` | Ammo box | - | - | `modular_skyrat/modules/microfusion/icons/microfusion_cells.dmi` · `microfusion_box` | - | - |
| A602 | `/obj/item/storage/box/ammo_box/shotgun_12g` | Ammo box | - | - | `modular_skyrat/modules/microfusion/icons/microfusion_cells.dmi` · `microfusion_box` | - | - |
| A603 | `/obj/item/storage/box/techshell` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/techshell` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `box` | - | - |
| A604 | `/obj/item/storage/toolbox/ammobox` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A605 | `/obj/item/storage/toolbox/ammobox/full` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A606 | `/obj/item/storage/toolbox/ammobox/full/aps` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A607 | `/obj/item/storage/toolbox/ammobox/full/krinkov` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A608 | `/obj/item/storage/toolbox/ammobox/full/l6_saw` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A609 | `/obj/item/storage/toolbox/ammobox/full/mosin` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A610 | `/obj/item/storage/toolbox/ammobox/full/nri_smg` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |

## Unresolved details

- **A001** `/obj/item/ammo_box/c10mm/ap` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:17`
- **A002** `/obj/item/ammo_box/c27_54cesarzowa` · no isolated marking sample at `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm:142`
- **A004** `/obj/item/ammo_box/c34/ap` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:55`
- **A005** `/obj/item/ammo_box/c46x30mm/ap` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:44`
- **A006** `/obj/item/ammo_box/c9mm/ap` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:5`
- **A009** `/obj/item/ammo_box/magazine/m9mm/ap` · band preview unresolved at `code/modules/projectiles/boxes_magazines/external/pistol.dm:9`
- **A012** `/obj/item/ammo_box/magazine/miecz` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:21`
- **A013** `/obj/item/ammo_box/magazine/miecz/spawns_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:34`
- **A015** `/obj/item/ammo_box/magazine/smgm9mm/ap` · band tint without an active band state at `code/modules/projectiles/boxes_magazines/external/smg.dm:68` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:66`
- **A017** `/obj/item/ammo_casing/a223/ap` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/modular_projectiles.dm:30`
- **A018** `/obj/item/ammo_casing/c10mm/ap` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/pistol.dm:10`
- **A019** `/obj/item/ammo_casing/c27_54cesarzowa` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/ammo/pistol.dm:4`
- **A020** `/obj/item/ammo_casing/c34/ap` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/modular_projectiles.dm:58`
- **A021** `/obj/item/ammo_casing/c45/ap` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:300`
- **A022** `/obj/item/ammo_casing/c46x30mm/ap` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/smg.dm:8`
- **A023** `/obj/item/ammo_casing/c9mm/ap` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:9`
- **A024** `/obj/item/ammo_casing/chemgun` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/syringe.dm:52`
- **A025** `/obj/item/ammo_casing/m7mm/ap` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:10`
- **A026** `/obj/item/ammo_casing/rocket/heap` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:14`
- **A027** `/obj/item/ammo_casing/strilka310/ap` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/xhihao_light_arms/ammo.dm:5`
- **A028** `/obj/item/storage/toolbox/ammobox/wt550m9ap` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `code/game/objects/items/storage/toolboxes/weapons.dm:56`
- **A029** `/obj/item/ammo_box/c10mm/speedloader/ap` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A030** `/obj/item/ammo_casing/c10mm/ap` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:84`
- **A031** `/obj/item/ammo_box/magazine/internal/bow` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A032** `/obj/item/ammo_box/magazine/internal/bow/holy` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A033** `/obj/item/ammo_casing/arrow` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A034** `/obj/item/ammo_casing/arrow/ash` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A035** `/obj/item/ammo_casing/arrow/ashen` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A036** `/obj/item/ammo_casing/arrow/blunt` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A037** `/obj/item/ammo_casing/arrow/bone` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A038** `/obj/item/ammo_casing/arrow/bronze` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A039** `/obj/item/ammo_casing/arrow/holy` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A040** `/obj/item/ammo_casing/arrow/holy/blazing` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A041** `/obj/item/ammo_casing/arrow/plastic` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A042** `/obj/item/ammo_casing/arrow/poison` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A043** `/obj/item/ammo_casing/arrow/sticky` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A044** `/obj/item/ammo_box/a40mm/tear_gas` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:38`
- **A045** `/obj/item/ammo_box/advanced/pepperballs` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/pepperball_gun.dm:60`
- **A046** `/obj/item/ammo_box/advanced/s12gauge/honkshot` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:61`
- **A047** `/obj/item/ammo_box/advanced/s12gauge/hornets_nest` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:97`
- **A048** `/obj/item/ammo_box/advanced/s12gauge/junk` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:139`
- **A049** `/obj/item/ammo_box/advanced/s12gauge/junk/empty` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:145`
- **A050** `/obj/item/ammo_box/c310_cargo_box` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/ammo/rifle.dm:3`
- **A051** `/obj/item/ammo_box/c34` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:48`
- **A052** `/obj/item/ammo_box/c35sol` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/pistol.dm:29`
- **A055** `/obj/item/ammo_box/c38/c32` · no isolated marking sample at `modular_~maverick/code/modules/projectiles/boxes_magazines/ammo_boxes.dm:21`
- **A056** `/obj/item/ammo_box/c40sol` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:116`
- **A058** `/obj/item/ammo_box/c585trappiste` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/trappiste_fabriek/ammo.dm:19`
- **A060** `/obj/item/ammo_box/c60strela` · no isolated marking sample at `modular_~maverick/code/modules/szot_gunsets/szot_gunsets.dm:114`
- **A061** `/obj/item/ammo_box/c980grenade` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:66`
- **A064** `/obj/item/ammo_box/c980grenade/shrapnel/phosphor` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:178`
- **A066** `/obj/item/ammo_box/c9mm/security` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:32`
- **A067** `/obj/item/ammo_box/magazine/c35sol_pistol` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:3`
- **A068** `/obj/item/ammo_box/magazine/c35sol_pistol/starts_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:13`
- **A069** `/obj/item/ammo_box/magazine/c35sol_pistol/stendo` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:16`
- **A070** `/obj/item/ammo_box/magazine/c35sol_pistol/stendo/starts_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:22`
- **A071** `/obj/item/ammo_box/magazine/c40sol_rifle` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:27`
- **A072** `/obj/item/ammo_box/magazine/c40sol_rifle/drum` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:51`
- **A073** `/obj/item/ammo_box/magazine/c40sol_rifle/drum/starts_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:58`
- **A074** `/obj/item/ammo_box/magazine/c40sol_rifle/standard` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:40`
- **A075** `/obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:47`
- **A076** `/obj/item/ammo_box/magazine/c40sol_rifle/starts_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:37`
- **A077** `/obj/item/ammo_box/magazine/c585trappiste_pistol` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/trappiste_fabriek/magazines.dm:3`
- **A078** `/obj/item/ammo_box/magazine/c585trappiste_pistol/spawns_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/trappiste_fabriek/magazines.dm:13`
- **A079** `/obj/item/ammo_box/magazine/c980_grenade` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:63`
- **A080** `/obj/item/ammo_box/magazine/c980_grenade/drum` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:78`
- **A081** `/obj/item/ammo_box/magazine/c980_grenade/drum/starts_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:85`
- **A082** `/obj/item/ammo_box/magazine/c980_grenade/starts_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:75`
- **A083** `/obj/item/ammo_box/magazine/internal/boltaction` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A084** `/obj/item/ammo_box/magazine/internal/boltaction/bubba` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A085** `/obj/item/ammo_box/magazine/internal/boltaction/bubba/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A086** `/obj/item/ammo_box/magazine/internal/boltaction/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A087** `/obj/item/ammo_box/magazine/internal/boltaction/harpoon` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A088** `/obj/item/ammo_box/magazine/internal/boltaction/jezail` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A089** `/obj/item/ammo_box/magazine/internal/boltaction/jezail/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A090** `/obj/item/ammo_box/magazine/internal/boltaction/lionhunter` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A091** `/obj/item/ammo_box/magazine/internal/boltaction/lionhunter/clockwork` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A092** `/obj/item/ammo_box/magazine/internal/boltaction/pipegun` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A093** `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A094** `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/pistol` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A095** `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/pistol/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A096** `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/pistol/prime` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A097** `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/prime` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A098** `/obj/item/ammo_box/magazine/internal/boltaction/pipegun/prime/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A099** `/obj/item/ammo_box/magazine/internal/boltaction/rebarxbow/forced` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A100** `/obj/item/ammo_box/magazine/internal/boltaction/rebarxbow/normal` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A101** `/obj/item/ammo_box/magazine/internal/boltaction/rebarxbow/syndie` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A102** `/obj/item/ammo_box/magazine/internal/boltaction/surplus` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A103** `/obj/item/ammo_box/magazine/internal/cylinder/aniolek` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A104** `/obj/item/ammo_box/magazine/internal/cylinder/c35sol` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A105** `/obj/item/ammo_box/magazine/internal/cylinder/c585trappiste` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A106** `/obj/item/ammo_box/magazine/internal/cylinder/peashooter` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A107** `/obj/item/ammo_box/magazine/internal/cylinder/rev32` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A108** `/obj/item/ammo_box/magazine/internal/cylinder/revchap` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A109** `/obj/item/ammo_box/magazine/internal/cylinder/sec9mm` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A110** `/obj/item/ammo_box/magazine/internal/derringer` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A111** `/obj/item/ammo_box/magazine/internal/enchanted` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A112** `/obj/item/ammo_box/magazine/internal/grenadelauncher/tear` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A113** `/obj/item/ammo_box/magazine/internal/security_rocketlauncher` · name `"\improper \"VARS\" HE missile"` at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:8` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A114** `/obj/item/ammo_box/magazine/internal/security_rocketlauncher/debug` · name `"\improper \"VARS\" HE missile"` at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:8` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A115** `/obj/item/ammo_box/magazine/internal/shot/bounty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A116** `/obj/item/ammo_box/magazine/internal/sks` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A117** `/obj/item/ammo_box/magazine/internal/sks/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A118** `/obj/item/ammo_box/magazine/internal/stingballer` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A119** `/obj/item/ammo_box/magazine/internal/stingballer/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A120** `/obj/item/ammo_box/magazine/lahtimagazine` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/sniper.dm:48`
- **A121** `/obj/item/ammo_box/magazine/lanca` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:3`
- **A122** `/obj/item/ammo_box/magazine/lanca/extended` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/guns/ballistic/szot_aniolek.dm:63`
- **A123** `/obj/item/ammo_box/magazine/lanca/spawns_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:16`
- **A124** `/obj/item/ammo_box/magazine/m14mm` · no isolated marking sample at `modular_skyrat/modules/moretraitoritems/code/weapons.dm:183`
- **A125** `/obj/item/ammo_box/magazine/m223` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rifle.dm:1`
- **A126** `/obj/item/ammo_box/magazine/m44a` · no isolated marking sample at `modular_skyrat/modules/marines/code/gear.dm:29`
- **A127** `/obj/item/ammo_box/magazine/m50` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:129`
- **A128** `/obj/item/ammo_box/magazine/m75` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/grenade.dm:1`
- **A129** `/obj/item/ammo_box/magazine/m7mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/lmg.dm:1`
- **A130** `/obj/item/ammo_box/magazine/m9mm/security` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:17`
- **A131** `/obj/item/ammo_box/magazine/m9mm/security/rocket` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:23`
- **A132** `/obj/item/ammo_box/magazine/mmg_box` · no isolated marking sample at `modular_skyrat/modules/mounted_machine_gun/code/ammobox.dm:1`
- **A133** `/obj/item/ammo_box/magazine/pepperball` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/pepperball_gun.dm:22`
- **A134** `/obj/item/ammo_box/magazine/r45` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:96`
- **A135** `/obj/item/ammo_box/magazine/recharge/ntmp5` · full/live state at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:58` · additional overlays at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:62`
- **A136** `/obj/item/ammo_box/magazine/recharge/ntmp5/empty` · full/live state at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:58` · additional overlays at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:62`
- **A137** `/obj/item/ammo_box/magazine/recharge/ntmp5/laser` · full/live state at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:58` · additional overlays at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:62`
- **A138** `/obj/item/ammo_box/magazine/recharge/ntmp5/laser/empty` · full/live state at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:58` · additional overlays at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:62`
- **A139** `/obj/item/ammo_box/magazine/recharge/ntusp` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:37`
- **A140** `/obj/item/ammo_box/magazine/recharge/ntusp/empty` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:59`
- **A142** `/obj/item/ammo_box/magazine/recharge/ntusp/laser/empty` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:55`
- **A143** `/obj/item/ammo_box/magazine/security` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:1`
- **A145** `/obj/item/ammo_box/magazine/smartgun` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:29`
- **A146** `/obj/item/ammo_box/magazine/smartgun_drum` · no isolated marking sample at `modular_skyrat/modules/marines/code/smartgun.dm:96`
- **A147** `/obj/item/ammo_box/magazine/sniper_rounds` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/sniper.dm:1`
- **A151** `/obj/item/ammo_box/magazine/sniper_rounds/soporific` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:379`
- **A153** `/obj/item/ammo_box/magazine/wylom` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:65`
- **A154** `/obj/item/ammo_box/maxtac_14mm` · no isolated marking sample at `modular_~maverick/code/modules/maxtac/maxtac_gear.dm:142`
- **A155** `/obj/item/ammo_box/speedloader/c357/peacemaker` · no isolated marking sample at `modular_skyrat/modules/moretraitoritems/code/weapons.dm:43`
- **A156** `/obj/item/ammo_box/speedloader/c38/c32` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:106`
- **A157** `/obj/item/ammo_box/speedloader/security` · additional overlays at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:89` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:72`
- **A158** `/obj/item/ammo_box/speedloader/strilka310` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/speedloaders.dm:121`
- **A159** `/obj/item/ammo_box/speedloader/strilka310/lionhunter` · no isolated marking sample at `code/modules/antagonists/heretic/items/hunter_rifle.dm:177`
- **A160** `/obj/item/ammo_box/speedloader/strilka310/lionhunter/clock` · no isolated marking sample at `modular_skyrat/modules/clock_cult/code/items/weaponry.dm:290`
- **A161** `/obj/item/ammo_box/speedloader/strilka310/surplus` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/speedloaders.dm:130`
- **A162** `/obj/item/ammo_box/stingball` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/ammo_boxes.dm:1`
- **A163** `/obj/item/ammo_casing/a223` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:31`
- **A164** `/obj/item/ammo_casing/a223/weak` · no isolated marking sample at `modular_skyrat/modules/black_mesa/code/projectiles.dm:7`
- **A165** `/obj/item/ammo_casing/a40mm/tear_gas` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:74`
- **A166** `/obj/item/ammo_casing/a50ae` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:315`
- **A167** `/obj/item/ammo_casing/a75` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:46`
- **A168** `/obj/item/ammo_casing/b50cal` · no isolated marking sample at `modular_skyrat/modules/mounted_machine_gun/code/ammobox.dm:11`
- **A169** `/obj/item/ammo_casing/c14mm` · no isolated marking sample at `modular_skyrat/modules/moretraitoritems/code/weapons.dm:194`
- **A170** `/obj/item/ammo_casing/c160smart` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/pistol.dm:66`
- **A171** `/obj/item/ammo_casing/c300` · no isolated marking sample at `modular_skyrat/modules/marines/code/gear.dm:39`
- **A172** `/obj/item/ammo_casing/c34` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/modular_projectiles.dm:47`
- **A173** `/obj/item/ammo_casing/c357/peacemaker` · no isolated marking sample at `modular_skyrat/modules/moretraitoritems/code/weapons.dm:11`
- **A174** `/obj/item/ammo_casing/c35sol` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/pistol.dm:4`
- **A177** `/obj/item/ammo_casing/c38/c32` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/pistol.dm:83`
- **A178** `/obj/item/ammo_casing/c38/holy` · no isolated marking sample at `code/modules/religion/burdened/psyker.dm:223`
- **A179** `/obj/item/ammo_casing/c40sol` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:91`
- **A181** `/obj/item/ammo_casing/c45/reaper` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/smg.dm:42`
- **A182** `/obj/item/ammo_casing/c585trappiste` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/trappiste_fabriek/ammo.dm:4`
- **A184** `/obj/item/ammo_casing/c980grenade` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:20`
- **A185** `/obj/item/ammo_casing/c980grenade/riot` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:199`
- **A186** `/obj/item/ammo_casing/c980grenade/shrapnel` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:109`
- **A187** `/obj/item/ammo_casing/c980grenade/shrapnel/phosphor` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:157`
- **A188** `/obj/item/ammo_casing/c980grenade/smoke` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:83`
- **A189** `/obj/item/ammo_casing/c9mm/security` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/pistol.dm:34`
- **A190** `/obj/item/ammo_casing/canister_shot` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · DMI state unavailable at `code/modules/projectiles/ammunition/_ammunition.dm:112`
- **A191** `/obj/item/ammo_casing/gumball` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/game/objects/items/robot/items/food.dm:184`
- **A192** `/obj/item/ammo_casing/gumball/harmful` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/game/objects/items/robot/items/food.dm:194`
- **A193** `/obj/item/ammo_casing/harpoon` · full/live state at `code/modules/projectiles/ammunition/ballistic/harpoon.dm:13`
- **A194** `/obj/item/ammo_casing/junk` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:3`
- **A195** `/obj/item/ammo_casing/junk/hunter` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:40`
- **A196** `/obj/item/ammo_casing/junk/reaper` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:46`
- **A197** `/obj/item/ammo_casing/junk/ripper` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:43`
- **A198** `/obj/item/ammo_casing/junk/shock` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:37`
- **A199** `/obj/item/ammo_casing/lollipop` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/game/objects/items/robot/items/food.dm:217`
- **A200** `/obj/item/ammo_casing/lollipop/harmful` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/game/objects/items/robot/items/food.dm:227`
- **A201** `/obj/item/ammo_casing/m7mm` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:3`
- **A202** `/obj/item/ammo_casing/magic/honk` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:59`
- **A203** `/obj/item/ammo_casing/mm20x138` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/sniper.dm:39`
- **A204** `/obj/item/ammo_casing/mm40` · no isolated marking sample at `code/modules/awaymissions/mission_code/heretic/naval_cannon.dm:15`
- **A205** `/obj/item/ammo_casing/p50` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:262`
- **A207** `/obj/item/ammo_casing/p50/marksman` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:290`
- **A208** `/obj/item/ammo_casing/p50/penetrator` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:283`
- **A209** `/obj/item/ammo_casing/p50/surplus` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:266`
- **A210** `/obj/item/ammo_casing/p60strela` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/ammo/rifle.dm:31`
- **A211** `/obj/item/ammo_casing/pea` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:93`
- **A212** `/obj/item/ammo_casing/pepperball` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/pepperball_gun.dm:32`
- **A213** `/obj/item/ammo_casing/rebar` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A214** `/obj/item/ammo_casing/rebar/healium` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A215** `/obj/item/ammo_casing/rebar/hydrogen` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A216** `/obj/item/ammo_casing/rebar/paperball` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A217** `/obj/item/ammo_casing/rebar/supermatter` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A218** `/obj/item/ammo_casing/rebar/syndie` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A219** `/obj/item/ammo_casing/rebar/zaukerite` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A220** `/obj/item/ammo_casing/security` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:26`
- **A221** `/obj/item/ammo_casing/security_missile` · name `"\improper \"VARS\" HE missile"` at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:8` · full/live state at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:24`
- **A222** `/obj/item/ammo_casing/shotgun/honkshot` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:199`
- **A223** `/obj/item/ammo_casing/shotgun/incapacitate` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:58`
- **A224** `/obj/item/ammo_casing/shotgun/junk` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:6`
- **A225** `/obj/item/ammo_casing/smart/a10x28` · full/live state at `modular_skyrat/modules/marines/code/smartgun.dm:130`
- **A226** `/obj/item/ammo_casing/stingballer` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/rifle.dm:4`
- **A227** `/obj/item/ammo_casing/strilka310` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:3`
- **A228** `/obj/item/ammo_casing/strilka310/enchanted` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:255`
- **A229** `/obj/item/ammo_casing/strilka310/lionhunter` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:251`
- **A230** `/obj/item/ammo_casing/strilka310/lionhunter/clock` · no isolated marking sample at `modular_skyrat/modules/clock_cult/code/items/weaponry.dm:267`
- **A231** `/obj/item/ammo_casing/strilka310/surplus` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:16`
- **A232** `/obj/item/storage/box/security_missiles` · name `"\improper \"VARS\" HE missile"` at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:8` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:29`
- **A233** `/obj/item/storage/box/syndie_kit/sniper_surplus` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `code/game/objects/items/storage/uplink_kits.dm:681`
- **A234** `/obj/item/storage/toolbox/ammobox/strilka310` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `code/game/objects/items/storage/toolboxes/weapons.dm:43`
- **A235** `/obj/item/storage/toolbox/ammobox/strilka310/surplus` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `code/game/objects/items/storage/toolboxes/weapons.dm:49`
- **A236** `/obj/item/ammo_box/advanced/s12gauge/bean` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:31`
- **A237** `/obj/item/ammo_box/magazine/beandog` · full/live state at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/shotgun.dm:12`
- **A238** `/obj/item/ammo_box/magazine/internal/shot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A239** `/obj/item/ammo_box/magazine/internal/shot/dual` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A240** `/obj/item/ammo_box/magazine/internal/shot/less_lethal` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A241** `/obj/item/ammo_box/magazine/internal/shot/single` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A242** `/obj/item/ammo_box/magazine/internal/shot/somewhatextended` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A243** `/obj/item/ammo_casing/shotgun/beanbag` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:252`
- **A244** `/obj/item/storage/box/beanbag` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/aesthetics/storage/storage.dm:96`
- **A245** `/obj/item/ammo_box/a40mm/flak` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:30`
- **A246** `/obj/item/ammo_box/advanced/s12gauge/antitide` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:86`
- **A247** `/obj/item/ammo_box/advanced/s12gauge/buckshot` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:19`
- **A248** `/obj/item/ammo_box/advanced/s12gauge/buckshot/marine` · no isolated marking sample at `modular_skyrat/modules/modular_ert/code/marine_override/modified_gear.dm:8`
- **A249** `/obj/item/ammo_box/advanced/s12gauge/hornet` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:133`
- **A250** `/obj/item/ammo_box/advanced/s12gauge/milspec_buckshot` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:43`
- **A251** `/obj/item/ammo_box/advanced/s12gauge/old_buckshot` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:85`
- **A252** `/obj/item/ammo_box/magazine/internal/shot/as2/ubsg` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A253** `/obj/item/ammo_box/magazine/internal/shot/extended` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A254** `/obj/item/ammo_box/magazine/internal/shot/lethal` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A255** `/obj/item/ammo_box/magazine/internal/shot/tube/buckshot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A256** `/obj/item/ammo_box/magazine/m12g` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/shotgun.dm:1`
- **A257** `/obj/item/ammo_casing/a40mm/flak` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:62`
- **A258** `/obj/item/ammo_casing/shotgun/antitide` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:102`
- **A259** `/obj/item/ammo_casing/shotgun/beehive` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:66`
- **A260** `/obj/item/ammo_casing/shotgun/buckshot` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:89`
- **A261** `/obj/item/ammo_casing/shotgun/buckshot/milspec` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:19`
- **A262** `/obj/item/ammo_casing/shotgun/buckshot/old` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:98`
- **A263** `/obj/item/storage/box/lethalshot` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/aesthetics/storage/storage.dm:92`
- **A264** `/obj/item/storage/box/lethalshot/old` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `code/game/objects/items/storage/boxes/security_boxes.dm:184`
- **A267** `/obj/item/ammo_casing/c46x30mm/compressed` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/smg.dm:22`
- **A270** `/obj/item/ammo_casing/c38/iceblox` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:361`
- **A271** `/obj/item/ammo_box/advanced/s12gauge/dart` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:115`
- **A272** `/obj/item/ammo_box/advanced/s12gauge/dart_bioterror` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:127`
- **A273** `/obj/item/ammo_box/advanced/s12gauge/dart_large` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:121`
- **A275** `/obj/item/ammo_casing/dnainjector` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/syringe.dm:70`
- **A276** `/obj/item/ammo_casing/junk/ants` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:31`
- **A277** `/obj/item/ammo_casing/shotgun/dart` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:204`
- **A278** `/obj/item/ammo_casing/shotgun/dart/bioterror` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:29`
- **A279** `/obj/item/ammo_casing/shotgun/dart/large` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:220`
- **A280** `/obj/item/ammo_casing/syringegun` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/syringe.dm:1`
- **A281** `/obj/item/ammo_casing/syringegun/dart` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/medical/code/smartdarts.dm:185`
- **A282** `/obj/item/storage/box/large_dart` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/aesthetics/storage/storage.dm:108`
- **A283** `/obj/item/ammo_box/advanced/s12gauge/laser` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:13`
- **A284** `/obj/item/ammo_box/magazine/internal/bow/clockwork` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A285** `/obj/item/ammo_box/magazine/recharge` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rechargable.dm:1`
- **A286** `/obj/item/ammo_box/magazine/recharge/ctf` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:21`
- **A287** `/obj/item/ammo_box/magazine/recharge/ctf/deagle` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:132`
- **A288** `/obj/item/ammo_box/magazine/recharge/ctf/marksman` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:106`
- **A289** `/obj/item/ammo_box/magazine/recharge/ctf/marksman/blue` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:340`
- **A290** `/obj/item/ammo_box/magazine/recharge/ctf/marksman/green` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:399`
- **A291** `/obj/item/ammo_box/magazine/recharge/ctf/marksman/red` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:279`
- **A292** `/obj/item/ammo_box/magazine/recharge/ctf/marksman/yellow` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:462`
- **A293** `/obj/item/ammo_box/magazine/recharge/ctf/rifle` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:48`
- **A294** `/obj/item/ammo_box/magazine/recharge/ctf/rifle/blue` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:312`
- **A295** `/obj/item/ammo_box/magazine/recharge/ctf/rifle/green` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:369`
- **A296** `/obj/item/ammo_box/magazine/recharge/ctf/rifle/red` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:249`
- **A297** `/obj/item/ammo_box/magazine/recharge/ctf/rifle/yellow` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:432`
- **A298** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:79`
- **A299** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/blue` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:326`
- **A300** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/green` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:384`
- **A301** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/red` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:264`
- **A302** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/yellow` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:447`
- **A303** `/obj/item/ammo_box/magazine/recharge/marksman` · no isolated marking sample at `modular_skyrat/modules/black_mesa/code/guns.dm:16`
- **A304** `/obj/item/ammo_casing/arrow/clockbolt` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A305** `/obj/item/ammo_casing/shotgun/scatterlaser` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:168`
- **A306** `/obj/item/ammo_box/a40mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:19`
- **A307** `/obj/item/ammo_box/advanced/s12gauge/frag12` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:79`
- **A309** `/obj/item/ammo_box/magazine/internal/cylinder/grenademulti` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A310** `/obj/item/ammo_box/magazine/internal/grenadelauncher` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A311** `/obj/item/ammo_box/magazine/internal/rocketlauncher` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A312** `/obj/item/ammo_box/magazine/internal/rocketlauncher/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A313** `/obj/item/ammo_box/magazine/internal/shot/lake` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A314** `/obj/item/ammo_box/rocket` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:42`
- **A315** `/obj/item/ammo_casing/a40mm` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:48`
- **A316** `/obj/item/ammo_casing/c980grenade/explosive` · no isolated marking sample at `modular_~maverick/code/modules/carwo_revival/carwo_he_grenade.dm:11`
- **A317** `/obj/item/ammo_casing/rocket` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:14`
- **A318** `/obj/item/ammo_casing/rocket/reverse` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:14`
- **A319** `/obj/item/ammo_casing/rocket/weak` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:14`
- **A320** `/obj/item/ammo_casing/shotgun/frag12` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:48`
- **A323** `/obj/item/ammo_casing/c38/flare` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:85`
- **A326** `/obj/item/ammo_box/magazine/internal/shot/single/musket` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A329** `/obj/item/ammo_casing/shotgun/flechette` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:136`
- **A330** `/obj/item/ammo_casing/shotgun/flechette/donk` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:146`
- **A331** `/obj/item/storage/box/syndie_kit/shotgun_surplus` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `code/game/objects/items/storage/uplink_kits.dm:689`
- **A332** `/obj/item/ammo_box/foambox` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:58`
- **A333** `/obj/item/ammo_box/foambox/mini` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:66`
- **A335** `/obj/item/ammo_box/foambox/riot/mini` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:76`
- **A336** `/obj/item/ammo_box/magazine/internal/foamforce_implant` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A337** `/obj/item/ammo_box/magazine/internal/shot/toy` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A338** `/obj/item/ammo_box/magazine/internal/shot/toy/crossbow` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A339** `/obj/item/ammo_box/magazine/internal/shot/toy/crossbow/riot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A340** `/obj/item/ammo_box/magazine/internal/shot/toy/riot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A341** `/obj/item/ammo_box/magazine/toy` · abstract base at `code/modules/projectiles/boxes_magazines/external/toy.dm:4` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A342** `/obj/item/ammo_box/magazine/toy/m762` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:60`
- **A343** `/obj/item/ammo_box/magazine/toy/m762/riot` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:71`
- **A344** `/obj/item/ammo_box/magazine/toy/pistol` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:22`
- **A345** `/obj/item/ammo_box/magazine/toy/pistol/riot` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:28`
- **A346** `/obj/item/ammo_box/magazine/toy/smg` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:8`
- **A347** `/obj/item/ammo_box/magazine/toy/smg/riot` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:19`
- **A348** `/obj/item/ammo_box/magazine/toy/smgm45` · additional overlays at `code/modules/projectiles/boxes_magazines/external/toy.dm:43` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:31`
- **A349** `/obj/item/ammo_box/magazine/toy/smgm45/riot` · additional overlays at `code/modules/projectiles/boxes_magazines/external/toy.dm:43` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:55`
- **A350** `/obj/item/ammo_casing/foam_dart` · full/live state at `code/modules/projectiles/ammunition/ballistic/foam.dm:22`
- **A351** `/obj/item/ammo_casing/foam_dart/riot` · full/live state at `code/modules/projectiles/ammunition/ballistic/foam.dm:22`
- **A352** `/obj/item/ammo_box/c10mm/hp` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:22`
- **A354** `/obj/item/ammo_box/c9mm/hp` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:9`
- **A358** `/obj/item/ammo_box/magazine/m9mm/hp` · band preview unresolved at `code/modules/projectiles/boxes_magazines/external/pistol.dm:9`
- **A363** `/obj/item/ammo_casing/c10mm/hp` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/pistol.dm:15`
- **A364** `/obj/item/ammo_casing/c38/dumdum` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:354`
- **A365** `/obj/item/ammo_casing/c45/hp` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/modular_projectiles.dm:17`
- **A367** `/obj/item/ammo_casing/c9mm/hp` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:15`
- **A368** `/obj/item/ammo_casing/m7mm/hollow` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:15`
- **A369** `/obj/item/ammo_box/c10mm/speedloader/hp` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A370** `/obj/item/ammo_casing/c10mm/hp` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:88`
- **A372** `/obj/item/ammo_casing/a357/heartseeker` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:339`
- **A373** `/obj/item/ammo_casing/c357/heartseeker` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:22`
- **A374** `/obj/item/ammo_box/c10mm/speedloader/ihdf` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A375** `/obj/item/ammo_casing/c10mm/ihdf` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:121`
- **A376** `/obj/item/ammo_box/a40mm/incendiary` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:34`
- **A377** `/obj/item/ammo_box/advanced/s12gauge/dragonsbreath` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:49`
- **A378** `/obj/item/ammo_box/advanced/s12gauge/incendiary` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:55`
- **A379** `/obj/item/ammo_box/advanced/s12gauge/precision_incendiary` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:61`
- **A380** `/obj/item/ammo_box/c10mm/fire` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:27`
- **A381** `/obj/item/ammo_box/c34/fire` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:59`
- **A383** `/obj/item/ammo_box/c9mm/fire` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:13`
- **A384** `/obj/item/ammo_box/magazine/internal/shot/tube/fire` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A386** `/obj/item/ammo_box/magazine/m12g/dragon` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/shotgun.dm:27`
- **A389** `/obj/item/ammo_box/magazine/m9mm/fire` · band preview unresolved at `code/modules/projectiles/boxes_magazines/external/pistol.dm:9`
- **A393** `/obj/item/ammo_box/magazine/smgm9mm/fire` · band tint without an active band state at `code/modules/projectiles/boxes_magazines/external/smg.dm:73` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:71`
- **A397** `/obj/item/ammo_casing/a40mm/incendiary` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:69`
- **A398** `/obj/item/ammo_casing/c10mm/fire` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/pistol.dm:20`
- **A399** `/obj/item/ammo_casing/c34_incendiary` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/modular_projectiles.dm:72`
- **A400** `/obj/item/ammo_casing/c38/hotshot` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:357`
- **A402** `/obj/item/ammo_casing/c45/inc` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:307`
- **A403** `/obj/item/ammo_casing/c46x30mm/inc` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/smg.dm:15`
- **A404** `/obj/item/ammo_casing/c9mm/fire` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:20`
- **A405** `/obj/item/ammo_casing/junk/incendiary` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:28`
- **A406** `/obj/item/ammo_casing/m7mm/incen` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:20`
- **A407** `/obj/item/ammo_casing/p50/incendiary` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:277`
- **A408** `/obj/item/ammo_casing/shotgun/dragonsbreath` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:32`
- **A409** `/obj/item/ammo_casing/shotgun/incendiary` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:17`
- **A410** `/obj/item/ammo_casing/shotgun/incendiary/no_trail` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:28`
- **A411** `/obj/item/ammo_casing/shrapnel_exploder/phosphor` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:186`
- **A412** `/obj/item/ammo_box/c10mm/speedloader/fire` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A413** `/obj/item/ammo_casing/c10mm/fire` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:91`
- **A414** `/obj/item/ammo_box/advanced/s12gauge/ion` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:103`
- **A415** `/obj/item/ammo_casing/shotgun/ion` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:23`
- **A416** `/obj/item/ammo_box/c10mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:7`
- **A417** `/obj/item/ammo_box/c38` · no isolated marking sample at `modular_~maverick/code/modules/projectiles/boxes_magazines/ammo_boxes.dm:13`
- **A418** `/obj/item/ammo_box/c45` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:13`
- **A419** `/obj/item/ammo_box/c46x30mm` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:37`
- **A420** `/obj/item/ammo_box/c9mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:1`
- **A421** `/obj/item/ammo_box/magazine/internal/cylinder` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A422** `/obj/item/ammo_box/magazine/internal/cylinder/defender38` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A423** `/obj/item/ammo_box/magazine/internal/cylinder/handcrafted_single_action` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A424** `/obj/item/ammo_box/magazine/internal/cylinder/rev38` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A425** `/obj/item/ammo_box/magazine/internal/cylinder/rev762` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A426** `/obj/item/ammo_box/magazine/internal/cylinder/rus357` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A427** `/obj/item/ammo_box/magazine/internal/doorhickey` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A428** `/obj/item/ammo_box/magazine/m10mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:85`
- **A429** `/obj/item/ammo_box/magazine/m38` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rifle.dm:18`
- **A430** `/obj/item/ammo_box/magazine/m38/empty` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rifle.dm:35`
- **A431** `/obj/item/ammo_box/magazine/m45` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:116`
- **A432** `/obj/item/ammo_box/magazine/m9mm` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/nanotrasen_system_inc/magazine.dm:7`
- **A433** `/obj/item/ammo_box/magazine/m9mm/stendo` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/nanotrasen_system_inc/magazine.dm:11`
- **A434** `/obj/item/ammo_box/magazine/m9mm_aps` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:53`
- **A435** `/obj/item/ammo_box/magazine/napad` · no isolated marking sample at `code/modules/awaymissions/mission_code/heretic/heretic_gateway_guns.dm:41`
- **A436** `/obj/item/ammo_box/magazine/napad/spawns_empty` · no isolated marking sample at `code/modules/awaymissions/mission_code/heretic/heretic_gateway_guns.dm:52`
- **A437** `/obj/item/ammo_box/magazine/smgm45` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:76`
- **A438** `/obj/item/ammo_box/magazine/smgm45/empty` · no isolated marking sample at `modular_skyrat/master_files/code/modules/projectiles/boxes_magazines/external/smg.dm:1`
- **A439** `/obj/item/ammo_box/magazine/smgm9mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:53`
- **A440** `/obj/item/ammo_box/magazine/tommygunm45` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:106`
- **A441** `/obj/item/ammo_box/magazine/uzim9mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:40`
- **A442** `/obj/item/ammo_box/magazine/wt550m9` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:1`
- **A443** `/obj/item/ammo_box/n762` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:52`
- **A444** `/obj/item/ammo_box/speedloader/c357` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/speedloaders.dm:10`
- **A445** `/obj/item/ammo_box/speedloader/c38` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:347`
- **A446** `/obj/item/ammo_casing/c10mm` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/pistol.dm:3`
- **A447** `/obj/item/ammo_casing/c357` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:3`
- **A448** `/obj/item/ammo_casing/c38` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:41`
- **A449** `/obj/item/ammo_casing/c45` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/smg.dm:21`
- **A450** `/obj/item/ammo_casing/c46x30mm` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/smg.dm:1`
- **A451** `/obj/item/ammo_casing/c9mm` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:5`
- **A452** `/obj/item/ammo_casing/n762` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:33`
- **A453** `/obj/item/storage/toolbox/ammobox/wt550m9` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `code/game/objects/items/storage/toolboxes/weapons.dm:52`
- **A454** `/obj/item/ammo_box/c10mm/speedloader` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A455** `/obj/item/ammo_casing/c10mm` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/pistol.dm:3`
- **A461** `/obj/item/ammo_casing/a357/match` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:327`
- **A462** `/obj/item/ammo_casing/c357/match` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:13`
- **A463** `/obj/item/ammo_casing/c38/match` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:54`
- **A465** `/obj/item/ammo_casing/m7mm/match` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:25`
- **A466** `/obj/item/ammo_box/magazine/internal/boltaction/phasic` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A467** `/obj/item/ammo_box/magazine/m223/phasic` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rifle.dm:11`
- **A469** `/obj/item/ammo_box/speedloader/strilka310/phasic` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/speedloaders.dm:135`
- **A470** `/obj/item/ammo_casing/a223/phasic` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:38`
- **A471** `/obj/item/ammo_casing/a357/phasic` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:332`
- **A472** `/obj/item/ammo_casing/c357/phasic` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:18`
- **A473** `/obj/item/ammo_casing/junk/phasic` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:34`
- **A474** `/obj/item/ammo_casing/strilka310/phasic` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/rifle.dm:1`
- **A475** `/obj/item/ammo_box/a40mm/rubber` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:26`
- **A476** `/obj/item/ammo_box/advanced/s12gauge/rubber` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:25`
- **A477** `/obj/item/ammo_box/magazine/internal/shot/com` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A478** `/obj/item/ammo_box/magazine/internal/shot/com/compact` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A479** `/obj/item/ammo_box/magazine/internal/shot/riot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A480** `/obj/item/ammo_box/magazine/internal/shot/tube` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A485** `/obj/item/ammo_casing/a40mm/rubber` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:56`
- **A486** `/obj/item/ammo_casing/c38/match/bouncy` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:59`
- **A487** `/obj/item/ammo_casing/m7mm/bouncy` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:30`
- **A488** `/obj/item/ammo_casing/shotgun/rubbershot` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:117`
- **A489** `/obj/item/storage/box/rubbershot` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/aesthetics/storage/storage.dm:88`
- **A490** `/obj/item/ammo_box/c10mm/speedloader/rubber` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A491** `/obj/item/ammo_box/magazine/internal/cylinder/nt_sec` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A492** `/obj/item/ammo_casing/c10mm/rubber` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/bullets.dm:100`
- **A493** `/obj/item/ammo_box/advanced/s12gauge` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:1`
- **A494** `/obj/item/ammo_box/advanced/s12gauge/breaching` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:73`
- **A495** `/obj/item/ammo_box/advanced/s12gauge/executioner` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:49`
- **A496** `/obj/item/ammo_box/advanced/s12gauge/frangible` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:67`
- **A497** `/obj/item/ammo_box/advanced/s12gauge/generic` · runtime appearance or load at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:13`
- **A498** `/obj/item/ammo_box/advanced/s12gauge/hunter` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:37`
- **A499** `/obj/item/ammo_box/advanced/s12gauge/meteor` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:73`
- **A500** `/obj/item/ammo_box/advanced/s12gauge/milspec` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:37`
- **A501** `/obj/item/ammo_box/advanced/s12gauge/pulse` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:80`
- **A502** `/obj/item/ammo_box/advanced/s12gauge/pulverizer` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:55`
- **A503** `/obj/item/ammo_box/magazine/internal/cylinder/rev12ga` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A504** `/obj/item/ammo_box/magazine/internal/shot/dual/breacherslug` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A505** `/obj/item/ammo_box/magazine/internal/shot/dual/slugs` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A506** `/obj/item/ammo_box/magazine/internal/shot/tube/slug` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A507** `/obj/item/ammo_box/magazine/m12g/empty` · no isolated marking sample at `modular_skyrat/master_files/code/modules/projectiles/boxes_magazines/external/shotgun.dm:1`
- **A510** `/obj/item/ammo_casing/shotgun` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:1`
- **A511** `/obj/item/ammo_casing/shotgun/breacher` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:240`
- **A512** `/obj/item/ammo_casing/shotgun/executioner` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:22`
- **A513** `/obj/item/ammo_casing/shotgun/frangible` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:146`
- **A514** `/obj/item/ammo_casing/shotgun/hunter` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:170`
- **A515** `/obj/item/ammo_casing/shotgun/meteorslug` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:41`
- **A516** `/obj/item/ammo_casing/shotgun/milspec` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:16`
- **A517** `/obj/item/ammo_casing/shotgun/pulseslug` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:55`
- **A518** `/obj/item/ammo_casing/shotgun/pulverizer` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:25`
- **A519** `/obj/item/storage/box/breacherslug` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/aesthetics/storage/storage.dm:100`
- **A520** `/obj/item/storage/box/slugs` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/aesthetics/storage/storage.dm:104`
- **A521** `/obj/item/ammo_box/advanced/s12gauge/spent_buckshot` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:91`
- **A522** `/obj/item/ammo_casing/c357/spent` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:10`
- **A523** `/obj/item/ammo_casing/c38/c32/spent` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/pistol.dm:89`
- **A524** `/obj/item/ammo_casing/c45/spent` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/smg.dm:27`
- **A526** `/obj/item/ammo_casing/spent` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/_ammunition.dm:50`
- **A527** `/obj/item/ammo_box/advanced/s12gauge/taser` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:67`
- **A529** `/obj/item/ammo_casing/arrow/taser` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A530** `/obj/item/ammo_casing/shotgun/stunslug` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:31`
- **A533** `/obj/item/ammo_casing/c38/trac` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:350`
- **A536** `/obj/item/ammo_casing/c38/match/true` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:65`
- **A537** `/obj/item/ammo_box` · abstract base at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:6` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A538** `/obj/item/ammo_box/advanced` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A539** `/obj/item/ammo_box/advanced/s12gauge/techshell` · round kind at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:191` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:109`
- **A540** `/obj/item/ammo_box/magazine` · abstract base at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:311` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A541** `/obj/item/ammo_box/magazine/internal` · abstract base at `code/modules/projectiles/boxes_magazines/internal/_internal.dm:3` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A542** `/obj/item/ammo_box/magazine/internal/hook` · round kind at `code/modules/projectiles/guns/special/meat_hook.dm:51` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A543** `/obj/item/ammo_box/magazine/recharge/plasma_battery` · ammo_type `list(/obj/item/ammo_casing/energy/laser/plasma_glob)` at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:46` · round kind at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:39` · no specific default load at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:46` · full/live state at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:51`
- **A544** `/obj/item/ammo_box/speedloader` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A545** `/obj/item/ammo_casing` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/modular_projectiles.dm:1`
- **A546** `/obj/item/ammo_casing/a357` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:321`
- **A547** `/obj/item/ammo_casing/bullsquid` · round kind at `modular_skyrat/modules/black_mesa/code/mobs/bullsquid/bullsquid.dm:56` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/black_mesa/code/mobs/bullsquid/bullsquid.dm:54`
- **A548** `/obj/item/ammo_casing/glockroach` · round kind at `code/modules/mob/living/basic/vermin/cockroach/cockroach.dm:226` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/mob/living/basic/vermin/cockroach/cockroach.dm:223`
- **A549** `/obj/item/ammo_casing/hivebot` · round kind at `code/modules/mob/living/basic/space_fauna/hivebot/_hivebot.dm:139` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/mob/living/basic/space_fauna/hivebot/_hivebot.dm:137`
- **A550** `/obj/item/ammo_casing/magic` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:5` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:1`
- **A551** `/obj/item/ammo_casing/magic/animate` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:26` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:25`
- **A552** `/obj/item/ammo_casing/magic/antag` · round kind at `code/modules/projectiles/guns/magic/wand.dm:433` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wand.dm:432`
- **A553** `/obj/item/ammo_casing/magic/antag/cult` · round kind at `code/modules/projectiles/guns/magic/wand.dm:476` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wand.dm:475`
- **A554** `/obj/item/ammo_casing/magic/antag/heretic` · round kind at `code/modules/projectiles/guns/magic/wand.dm:462` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wand.dm:461`
- **A555** `/obj/item/ammo_casing/magic/antimagic` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:72` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:71`
- **A556** `/obj/item/ammo_casing/magic/arcane_barrage` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:57` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:56`
- **A557** `/obj/item/ammo_casing/magic/arcane_barrage/blood` · round kind at `code/modules/antagonists/cult/cult_items.dm:928` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/antagonists/cult/cult_items.dm:927`
- **A558** `/obj/item/ammo_casing/magic/babel` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:75` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:74`
- **A559** `/obj/item/ammo_casing/magic/bald` · round kind at `code/modules/projectiles/guns/magic/wands/wand_bald.dm:38` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_bald.dm:37`
- **A560** `/obj/item/ammo_casing/magic/bloodchill` · round kind at `code/modules/research/xenobiology/crossbreeding/_weapons.dm:125` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/research/xenobiology/crossbreeding/_weapons.dm:124`
- **A561** `/obj/item/ammo_casing/magic/booze` · round kind at `code/modules/projectiles/guns/magic/wands/wand_booze.dm:48` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_booze.dm:47`
- **A562** `/obj/item/ammo_casing/magic/bounty` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:69` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:68`
- **A563** `/obj/item/ammo_casing/magic/change` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:10` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:9`
- **A564** `/obj/item/ammo_casing/magic/chaos` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:51` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:50`
- **A565** `/obj/item/ammo_casing/magic/death` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:33` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:32`
- **A566** `/obj/item/ammo_casing/magic/door` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:44` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:43`
- **A567** `/obj/item/ammo_casing/magic/fireball` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:48` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:47`
- **A568** `/obj/item/ammo_casing/magic/flying` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:66` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:65`
- **A569** `/obj/item/ammo_casing/magic/freeze` · round kind at `code/modules/projectiles/guns/magic/wands/wand_freeze.dm:38` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_freeze.dm:37`
- **A570** `/obj/item/ammo_casing/magic/hallucination` · round kind at `code/modules/projectiles/guns/magic/wands/wand_hallucination.dm:61` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_hallucination.dm:60`
- **A571** `/obj/item/ammo_casing/magic/heal` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:29` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:28`
- **A572** `/obj/item/ammo_casing/magic/hook` · round kind at `code/modules/projectiles/guns/special/meat_hook.dm:51` · no isolated marking sample at `code/modules/projectiles/guns/special/meat_hook.dm:48`
- **A573** `/obj/item/ammo_casing/magic/hook/bounty` · round kind at `code/modules/projectiles/guns/special/meat_hook.dm:219` · no isolated marking sample at `code/modules/projectiles/guns/special/meat_hook.dm:218`
- **A574** `/obj/item/ammo_casing/magic/hook/contractor` · round kind at `modular_skyrat/modules/contractor/code/items/hook.dm:10` · no isolated marking sample at `modular_skyrat/modules/contractor/code/items/hook.dm:9`
- **A575** `/obj/item/ammo_casing/magic/levitate` · round kind at `code/modules/projectiles/guns/magic/wands/wand_levitate.dm:38` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_levitate.dm:37`
- **A576** `/obj/item/ammo_casing/magic/locker` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:63` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:62`
- **A577** `/obj/item/ammo_casing/magic/midas_round` · round kind at `code/modules/projectiles/guns/special/hand_of_midas.dm:122` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/special/hand_of_midas.dm:121`
- **A578** `/obj/item/ammo_casing/magic/necropotence` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:78` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:77`
- **A579** `/obj/item/ammo_casing/magic/nothing` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:84` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:83`
- **A580** `/obj/item/ammo_casing/magic/pax` · round kind at `code/modules/projectiles/guns/magic/wands/wand_pax.dm:31` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_pax.dm:30`
- **A581** `/obj/item/ammo_casing/magic/pizza` · round kind at `code/modules/projectiles/guns/magic/wands/wand_pizza.dm:37` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_pizza.dm:36`
- **A582** `/obj/item/ammo_casing/magic/plague` · round kind at `code/modules/projectiles/guns/magic/wands/wand_plague.dm:31` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_plague.dm:30`
- **A583** `/obj/item/ammo_casing/magic/prank` · round kind at `code/modules/projectiles/guns/magic/wands/wand_prank.dm:33` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_prank.dm:32`
- **A584** `/obj/item/ammo_casing/magic/rebellion` · round kind at `code/modules/projectiles/guns/magic/wands/wand_rebel.dm:31` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_rebel.dm:30`
- **A585** `/obj/item/ammo_casing/magic/repulse` · round kind at `code/modules/projectiles/guns/magic/wands/wand_repulse.dm:46` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_repulse.dm:45`
- **A586** `/obj/item/ammo_casing/magic/safety` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:40` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:39`
- **A587** `/obj/item/ammo_casing/magic/shrink` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:88` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:87`
- **A588** `/obj/item/ammo_casing/magic/shrink/wand` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:91` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:90`
- **A589** `/obj/item/ammo_casing/magic/spellblade` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:54` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:53`
- **A590** `/obj/item/ammo_casing/magic/swap` · round kind at `code/modules/projectiles/guns/magic/wands/wand_swap.dm:27` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_swap.dm:26`
- **A591** `/obj/item/ammo_casing/magic/teleport` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:36` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:35`
- **A592** `/obj/item/ammo_casing/magic/tentacle` · round kind at `code/modules/antagonists/changeling/powers/mutations.dm:337` · no isolated marking sample at `code/modules/antagonists/changeling/powers/mutations.dm:334`
- **A593** `/obj/item/ammo_casing/magic/tentacle_staff` · round kind at `code/modules/projectiles/guns/magic/wands/wand_tentacle.dm:28` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_tentacle.dm:27`
- **A594** `/obj/item/ammo_casing/magic/wipe` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:81` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/special/magic.dm:80`
- **A595** `/obj/item/ammo_casing/magic/zap` · round kind at `code/modules/projectiles/guns/magic/wands/wand_zap.dm:32` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/guns/magic/wands/wand_zap.dm:31`
- **A596** `/obj/item/ammo_casing/shotgun/techshell` · round kind at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:191` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:26`
- **A597** `/obj/item/ammo_casing/smart` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · full/live state at `modular_skyrat/modules/marines/code/smartgun.dm:130`
- **A598** `/obj/item/ammo_casing/xenospit` · round kind at `modular_skyrat/modules/xenos_skyrat_redo/code/xeno_types/praetorian.dm:78` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/xenos_skyrat_redo/code/xeno_types/praetorian.dm:76`
- **A599** `/obj/item/ammo_casing/xenospit/spread/lethal` · round kind at `modular_skyrat/modules/xenos_skyrat_redo/code/xeno_types/praetorian.dm:105` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/xenos_skyrat_redo/code/xeno_types/praetorian.dm:103`
- **A600** `/obj/item/storage/box/ammo_box` · round kind at `modular_skyrat/modules/sec_haul/code/guns/armory_spawns.dm:65` · no resolved calibre at `modular_skyrat/modules/sec_haul/code/guns/armory_spawns.dm:65` · no specific default load at `modular_skyrat/modules/sec_haul/code/guns/armory_spawns.dm:65` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/sec_haul/code/guns/armory_spawns.dm:65`
- **A601** `/obj/item/storage/box/ammo_box/revolver` · round kind at `modular_skyrat/modules/black_mesa/code/armaments/_armaments_secondary.dm:28` · no resolved calibre at `modular_skyrat/modules/black_mesa/code/armaments/_armaments_secondary.dm:28` · no specific default load at `modular_skyrat/modules/black_mesa/code/armaments/_armaments_secondary.dm:30` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/black_mesa/code/armaments/_armaments_secondary.dm:28`
- **A602** `/obj/item/storage/box/ammo_box/shotgun_12g` · round kind at `modular_skyrat/modules/black_mesa/code/armaments/_armament_primary.dm:65` · no resolved calibre at `modular_skyrat/modules/black_mesa/code/armaments/_armament_primary.dm:65` · no specific default load at `modular_skyrat/modules/black_mesa/code/armaments/_armament_primary.dm:65` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/modules/black_mesa/code/armaments/_armament_primary.dm:65`
- **A603** `/obj/item/storage/box/techshell` · round kind at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:191` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37` · no isolated marking sample at `modular_skyrat/master_files/code/game/objects/items/storage/boxes.dm:3`
- **A604** `/obj/item/storage/toolbox/ammobox` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:1` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:1` · no specific default load at `code/game/objects/items/storage/toolboxes/weapons.dm:38` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:1`
- **A605** `/obj/item/storage/toolbox/ammobox/full` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:11` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:11` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:12` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:11`
- **A606** `/obj/item/storage/toolbox/ammobox/full/aps` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:42` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:42` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:45` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:42`
- **A607** `/obj/item/storage/toolbox/ammobox/full/krinkov` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:25` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:25` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:28` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:25`
- **A608** `/obj/item/storage/toolbox/ammobox/full/l6_saw` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:36` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:36` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:39` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:36`
- **A609** `/obj/item/storage/toolbox/ammobox/full/mosin` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:20` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:20` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:22` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:20`
- **A610** `/obj/item/storage/toolbox/ammobox/full/nri_smg` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:31` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:31` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:33` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117` · no isolated marking sample at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:31`

## Appendix · Sprite body swatches

The most frequent visible RGB on the box or case. These swatches are separate from round marks.

| ID | Type | Body hex |
| --- | --- | --- |
| A001 | `/obj/item/ammo_box/c10mm/ap` | #9F0F0F |
| A002 | `/obj/item/ammo_box/c27_54cesarzowa` | #5A4E44 |
| A004 | `/obj/item/ammo_box/c34/ap` | #460F7D |
| A005 | `/obj/item/ammo_box/c46x30mm/ap` | #0F7D77 |
| A006 | `/obj/item/ammo_box/c9mm/ap` | #1A7D0F |
| A012 | `/obj/item/ammo_box/magazine/miecz` | #343442 |
| A013 | `/obj/item/ammo_box/magazine/miecz/spawns_empty` | #343442 |
| A015 | `/obj/item/ammo_box/magazine/smgm9mm/ap` | #584F4F |
| A017 | `/obj/item/ammo_casing/a223/ap` | #916B24 |
| A019 | `/obj/item/ammo_casing/c27_54cesarzowa` | #620B73 |
| A025 | `/obj/item/ammo_casing/m7mm/ap` | #916B24 |
| A027 | `/obj/item/ammo_casing/strilka310/ap` | #591A2A |
| A044 | `/obj/item/ammo_box/a40mm/tear_gas` | #200000 |
| A045 | `/obj/item/ammo_box/advanced/pepperballs` | #453E31 |
| A046 | `/obj/item/ammo_box/advanced/s12gauge/honkshot` | #956F1F |
| A047 | `/obj/item/ammo_box/advanced/s12gauge/hornets_nest` | #E8B020 |
| A048 | `/obj/item/ammo_box/advanced/s12gauge/junk` | #6A6A6A |
| A049 | `/obj/item/ammo_box/advanced/s12gauge/junk/empty` | #6A6A6A |
| A050 | `/obj/item/ammo_box/c310_cargo_box` | #EBEBEB |
| A051 | `/obj/item/ammo_box/c34` | #460F7D |
| A052 | `/obj/item/ammo_box/c35sol` | #C2C1C9 |
| A055 | `/obj/item/ammo_box/c38/c32` | #707885 |
| A056 | `/obj/item/ammo_box/c40sol` | #C2C1C9 |
| A058 | `/obj/item/ammo_box/c585trappiste` | #5A4E44 |
| A060 | `/obj/item/ammo_box/c60strela` | #5A4E44 |
| A061 | `/obj/item/ammo_box/c980grenade` | #C2C1C9 |
| A064 | `/obj/item/ammo_box/c980grenade/shrapnel/phosphor` | #C2C1C9 |
| A066 | `/obj/item/ammo_box/c9mm/security` | #1A7D0F |
| A067 | `/obj/item/ammo_box/magazine/c35sol_pistol` | #50555C |
| A068 | `/obj/item/ammo_box/magazine/c35sol_pistol/starts_empty` | #50555C |
| A069 | `/obj/item/ammo_box/magazine/c35sol_pistol/stendo` | #50555C |
| A070 | `/obj/item/ammo_box/magazine/c35sol_pistol/stendo/starts_empty` | #50555C |
| A071 | `/obj/item/ammo_box/magazine/c40sol_rifle` | #50555C |
| A072 | `/obj/item/ammo_box/magazine/c40sol_rifle/drum` | #50555C |
| A073 | `/obj/item/ammo_box/magazine/c40sol_rifle/drum/starts_empty` | #50555C |
| A074 | `/obj/item/ammo_box/magazine/c40sol_rifle/standard` | #50555C |
| A075 | `/obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty` | #50555C |
| A076 | `/obj/item/ammo_box/magazine/c40sol_rifle/starts_empty` | #50555C |
| A077 | `/obj/item/ammo_box/magazine/c585trappiste_pistol` | #50555C |
| A078 | `/obj/item/ammo_box/magazine/c585trappiste_pistol/spawns_empty` | #50555C |
| A079 | `/obj/item/ammo_box/magazine/c980_grenade` | #50555C |
| A080 | `/obj/item/ammo_box/magazine/c980_grenade/drum` | #50555C |
| A081 | `/obj/item/ammo_box/magazine/c980_grenade/drum/starts_empty` | #50555C |
| A082 | `/obj/item/ammo_box/magazine/c980_grenade/starts_empty` | #50555C |
| A120 | `/obj/item/ammo_box/magazine/lahtimagazine` | #1F1F1F |
| A121 | `/obj/item/ammo_box/magazine/lanca` | #343442 |
| A122 | `/obj/item/ammo_box/magazine/lanca/extended` | #343442 |
| A123 | `/obj/item/ammo_box/magazine/lanca/spawns_empty` | #343442 |
| A124 | `/obj/item/ammo_box/magazine/m14mm` | #555963 |
| A125 | `/obj/item/ammo_box/magazine/m223` | #8C8C8C |
| A126 | `/obj/item/ammo_box/magazine/m44a` | #0D0C19 |
| A127 | `/obj/item/ammo_box/magazine/m50` | #3F3F3F |
| A128 | `/obj/item/ammo_box/magazine/m75` | #3C3C3C |
| A129 | `/obj/item/ammo_box/magazine/m7mm` | #2B3D27 |
| A130 | `/obj/item/ammo_box/magazine/m9mm/security` | #555963 |
| A131 | `/obj/item/ammo_box/magazine/m9mm/security/rocket` | #555963 |
| A132 | `/obj/item/ammo_box/magazine/mmg_box` | #849C4E |
| A133 | `/obj/item/ammo_box/magazine/pepperball` | #505564 |
| A134 | `/obj/item/ammo_box/magazine/r45` | #999999 |
| A139 | `/obj/item/ammo_box/magazine/recharge/ntusp` | #7E7E7E |
| A140 | `/obj/item/ammo_box/magazine/recharge/ntusp/empty` | #7E7E7E |
| A142 | `/obj/item/ammo_box/magazine/recharge/ntusp/laser/empty` | #464646 |
| A143 | `/obj/item/ammo_box/magazine/security` | #555963 |
| A145 | `/obj/item/ammo_box/magazine/smartgun` | #3A373E |
| A146 | `/obj/item/ammo_box/magazine/smartgun_drum` | #2C2C2A |
| A147 | `/obj/item/ammo_box/magazine/sniper_rounds` | #1F1F1F |
| A151 | `/obj/item/ammo_box/magazine/sniper_rounds/soporific` | #1F1F1F |
| A153 | `/obj/item/ammo_box/magazine/wylom` | #343442 |
| A154 | `/obj/item/ammo_box/maxtac_14mm` | #1E5DD6 |
| A155 | `/obj/item/ammo_box/speedloader/c357/peacemaker` | #252525 |
| A156 | `/obj/item/ammo_box/speedloader/c38/c32` | #252525 |
| A158 | `/obj/item/ammo_box/speedloader/strilka310` | #591A2A |
| A159 | `/obj/item/ammo_box/speedloader/strilka310/lionhunter` | #591A2A |
| A160 | `/obj/item/ammo_box/speedloader/strilka310/lionhunter/clock` | #916B24 |
| A161 | `/obj/item/ammo_box/speedloader/strilka310/surplus` | #591A2A |
| A162 | `/obj/item/ammo_box/stingball` | #383A41 |
| A163 | `/obj/item/ammo_casing/a223` | #916B24 |
| A164 | `/obj/item/ammo_casing/a223/weak` | #916B24 |
| A165 | `/obj/item/ammo_casing/a40mm/tear_gas` | #0074B9 |
| A168 | `/obj/item/ammo_casing/b50cal` | #916B24 |
| A170 | `/obj/item/ammo_casing/c160smart` | #121217 |
| A174 | `/obj/item/ammo_casing/c35sol` | #2A847D |
| A179 | `/obj/item/ammo_casing/c40sol` | #2A847D |
| A182 | `/obj/item/ammo_casing/c585trappiste` | #8A8A9E |
| A184 | `/obj/item/ammo_casing/c980grenade` | #244A66 |
| A185 | `/obj/item/ammo_casing/c980grenade/riot` | #8A8A9E |
| A186 | `/obj/item/ammo_casing/c980grenade/shrapnel` | #DCA01B |
| A187 | `/obj/item/ammo_casing/c980grenade/shrapnel/phosphor` | #C2C1C9 |
| A188 | `/obj/item/ammo_casing/c980grenade/smoke` | #C2C1C9 |
| A194 | `/obj/item/ammo_casing/junk` | #3F3F3F |
| A195 | `/obj/item/ammo_casing/junk/hunter` | #3F3F3F |
| A196 | `/obj/item/ammo_casing/junk/reaper` | #3F3F3F |
| A197 | `/obj/item/ammo_casing/junk/ripper` | #3F3F3F |
| A198 | `/obj/item/ammo_casing/junk/shock` | #3F3F3F |
| A201 | `/obj/item/ammo_casing/m7mm` | #916B24 |
| A203 | `/obj/item/ammo_casing/mm20x138` | #916B24 |
| A204 | `/obj/item/ammo_casing/mm40` | #AE8F32 |
| A205 | `/obj/item/ammo_casing/p50` | #916B24 |
| A207 | `/obj/item/ammo_casing/p50/marksman` | #916B24 |
| A208 | `/obj/item/ammo_casing/p50/penetrator` | #916B24 |
| A209 | `/obj/item/ammo_casing/p50/surplus` | #916B24 |
| A210 | `/obj/item/ammo_casing/p60strela` | #620B73 |
| A211 | `/obj/item/ammo_casing/pea` | #559826 |
| A222 | `/obj/item/ammo_casing/shotgun/honkshot` | #FFB840 |
| A223 | `/obj/item/ammo_casing/shotgun/incapacitate` | #D58417 |
| A224 | `/obj/item/ammo_casing/shotgun/junk` | #3F3F3F |
| A226 | `/obj/item/ammo_casing/stingballer` | #3E4258 |
| A227 | `/obj/item/ammo_casing/strilka310` | #591A2A |
| A228 | `/obj/item/ammo_casing/strilka310/enchanted` | #591A2A |
| A229 | `/obj/item/ammo_casing/strilka310/lionhunter` | #591A2A |
| A230 | `/obj/item/ammo_casing/strilka310/lionhunter/clock` | #591A2A |
| A231 | `/obj/item/ammo_casing/strilka310/surplus` | #591A2A |
| A236 | `/obj/item/ammo_box/advanced/s12gauge/bean` | #259500 |
| A243 | `/obj/item/ammo_casing/shotgun/beanbag` | #004A00 |
| A245 | `/obj/item/ammo_box/a40mm/flak` | #200000 |
| A246 | `/obj/item/ammo_box/advanced/s12gauge/antitide` | #3F3F3F |
| A247 | `/obj/item/ammo_box/advanced/s12gauge/buckshot` | #B00000 |
| A248 | `/obj/item/ammo_box/advanced/s12gauge/buckshot/marine` | #B00000 |
| A249 | `/obj/item/ammo_box/advanced/s12gauge/hornet` | #4A4A4A |
| A250 | `/obj/item/ammo_box/advanced/s12gauge/milspec_buckshot` | #6B7445 |
| A251 | `/obj/item/ammo_box/advanced/s12gauge/old_buckshot` | #8F4A3E |
| A256 | `/obj/item/ammo_box/magazine/m12g` | #262529 |
| A257 | `/obj/item/ammo_casing/a40mm/flak` | #0074B9 |
| A258 | `/obj/item/ammo_casing/shotgun/antitide` | #60606F |
| A259 | `/obj/item/ammo_casing/shotgun/beehive` | #686868 |
| A260 | `/obj/item/ammo_casing/shotgun/buckshot` | #F4001F |
| A261 | `/obj/item/ammo_casing/shotgun/buckshot/milspec` | #F4001F |
| A262 | `/obj/item/ammo_casing/shotgun/buckshot/old` | #F4001F |
| A271 | `/obj/item/ammo_box/advanced/s12gauge/dart` | #F0F0F0 |
| A272 | `/obj/item/ammo_box/advanced/s12gauge/dart_bioterror` | #2B2B2B |
| A273 | `/obj/item/ammo_box/advanced/s12gauge/dart_large` | #2A6FDB |
| A276 | `/obj/item/ammo_casing/junk/ants` | #3F3F3F |
| A277 | `/obj/item/ammo_casing/shotgun/dart` | #D4A9FF |
| A278 | `/obj/item/ammo_casing/shotgun/dart/bioterror` | #D4A9FF |
| A279 | `/obj/item/ammo_casing/shotgun/dart/large` | #D4A9FF |
| A283 | `/obj/item/ammo_box/advanced/s12gauge/laser` | #3F3F3F |
| A285 | `/obj/item/ammo_box/magazine/recharge` | #4E4D51 |
| A286 | `/obj/item/ammo_box/magazine/recharge/ctf` | #4E4D51 |
| A287 | `/obj/item/ammo_box/magazine/recharge/ctf/deagle` | #4E4D51 |
| A288 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman` | #4E4D51 |
| A289 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/blue` | #4E4D51 |
| A290 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/green` | #4E4D51 |
| A291 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/red` | #4E4D51 |
| A292 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/yellow` | #4E4D51 |
| A293 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle` | #4E4D51 |
| A294 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/blue` | #4E4D51 |
| A295 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/green` | #4E4D51 |
| A296 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/red` | #4E4D51 |
| A297 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/yellow` | #4E4D51 |
| A298 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun` | #4E4D51 |
| A299 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/blue` | #4E4D51 |
| A300 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/green` | #4E4D51 |
| A301 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/red` | #4E4D51 |
| A302 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/yellow` | #4E4D51 |
| A303 | `/obj/item/ammo_box/magazine/recharge/marksman` | #4E4D51 |
| A305 | `/obj/item/ammo_casing/shotgun/scatterlaser` | #3F3F3F |
| A306 | `/obj/item/ammo_box/a40mm` | #200000 |
| A307 | `/obj/item/ammo_box/advanced/s12gauge/frag12` | #121212 |
| A314 | `/obj/item/ammo_box/rocket` | #5A694D |
| A315 | `/obj/item/ammo_casing/a40mm` | #0074B9 |
| A316 | `/obj/item/ammo_casing/c980grenade/explosive` | #C9C9D1 |
| A320 | `/obj/item/ammo_casing/shotgun/frag12` | #252525 |
| A323 | `/obj/item/ammo_casing/c38/flare` | #3F3F3F |
| A329 | `/obj/item/ammo_casing/shotgun/flechette` | #252525 |
| A330 | `/obj/item/ammo_casing/shotgun/flechette/donk` | #5B4213 |
| A332 | `/obj/item/ammo_box/foambox` | #187B06 |
| A333 | `/obj/item/ammo_box/foambox/mini` | #187B06 |
| A335 | `/obj/item/ammo_box/foambox/riot/mini` | #187B06 |
| A342 | `/obj/item/ammo_box/magazine/toy/m762` | #2B3D27 |
| A343 | `/obj/item/ammo_box/magazine/toy/m762/riot` | #2B3D27 |
| A344 | `/obj/item/ammo_box/magazine/toy/pistol` | #22282B |
| A345 | `/obj/item/ammo_box/magazine/toy/pistol/riot` | #22282B |
| A346 | `/obj/item/ammo_box/magazine/toy/smg` | #584F4F |
| A347 | `/obj/item/ammo_box/magazine/toy/smg/riot` | #584F4F |
| A352 | `/obj/item/ammo_box/c10mm/hp` | #9F0F0F |
| A354 | `/obj/item/ammo_box/c9mm/hp` | #1A7D0F |
| A368 | `/obj/item/ammo_casing/m7mm/hollow` | #916B24 |
| A372 | `/obj/item/ammo_casing/a357/heartseeker` | #B68F0E |
| A376 | `/obj/item/ammo_box/a40mm/incendiary` | #200000 |
| A377 | `/obj/item/ammo_box/advanced/s12gauge/dragonsbreath` | #34383D |
| A378 | `/obj/item/ammo_box/advanced/s12gauge/incendiary` | #FD9B38 |
| A379 | `/obj/item/ammo_box/advanced/s12gauge/precision_incendiary` | #FD9B38 |
| A380 | `/obj/item/ammo_box/c10mm/fire` | #9F0F0F |
| A381 | `/obj/item/ammo_box/c34/fire` | #460F7D |
| A383 | `/obj/item/ammo_box/c9mm/fire` | #1A7D0F |
| A386 | `/obj/item/ammo_box/magazine/m12g/dragon` | #262529 |
| A393 | `/obj/item/ammo_box/magazine/smgm9mm/fire` | #584F4F |
| A397 | `/obj/item/ammo_casing/a40mm/incendiary` | #0074B9 |
| A405 | `/obj/item/ammo_casing/junk/incendiary` | #3F3F3F |
| A406 | `/obj/item/ammo_casing/m7mm/incen` | #916B24 |
| A407 | `/obj/item/ammo_casing/p50/incendiary` | #916B24 |
| A408 | `/obj/item/ammo_casing/shotgun/dragonsbreath` | #FF850B |
| A409 | `/obj/item/ammo_casing/shotgun/incendiary` | #FF850B |
| A410 | `/obj/item/ammo_casing/shotgun/incendiary/no_trail` | #FF850B |
| A414 | `/obj/item/ammo_box/advanced/s12gauge/ion` | #1F3A4B |
| A415 | `/obj/item/ammo_casing/shotgun/ion` | #1F3A4B |
| A416 | `/obj/item/ammo_box/c10mm` | #9F0F0F |
| A417 | `/obj/item/ammo_box/c38` | #1FA724 |
| A418 | `/obj/item/ammo_box/c45` | #1E5DD6 |
| A419 | `/obj/item/ammo_box/c46x30mm` | #0F7D77 |
| A420 | `/obj/item/ammo_box/c9mm` | #1A7D0F |
| A428 | `/obj/item/ammo_box/magazine/m10mm` | #22282B |
| A429 | `/obj/item/ammo_box/magazine/m38` | #0D0C19 |
| A430 | `/obj/item/ammo_box/magazine/m38/empty` | #0D0C19 |
| A431 | `/obj/item/ammo_box/magazine/m45` | #949494 |
| A432 | `/obj/item/ammo_box/magazine/m9mm` | #555963 |
| A433 | `/obj/item/ammo_box/magazine/m9mm/stendo` | #565C71 |
| A434 | `/obj/item/ammo_box/magazine/m9mm_aps` | #3F3F3F |
| A435 | `/obj/item/ammo_box/magazine/napad` | #585858 |
| A436 | `/obj/item/ammo_box/magazine/napad/spawns_empty` | #585858 |
| A437 | `/obj/item/ammo_box/magazine/smgm45` | #3F3F3F |
| A438 | `/obj/item/ammo_box/magazine/smgm45/empty` | #3F3F3F |
| A439 | `/obj/item/ammo_box/magazine/smgm9mm` | #584F4F |
| A440 | `/obj/item/ammo_box/magazine/tommygunm45` | #393939 |
| A441 | `/obj/item/ammo_box/magazine/uzim9mm` | #2F3235 |
| A442 | `/obj/item/ammo_box/magazine/wt550m9` | #111111 |
| A443 | `/obj/item/ammo_box/n762` | #9F0F0F |
| A444 | `/obj/item/ammo_box/speedloader/c357` | #252525 |
| A445 | `/obj/item/ammo_box/speedloader/c38` | #252525 |
| A461 | `/obj/item/ammo_casing/a357/match` | #B68F0E |
| A465 | `/obj/item/ammo_casing/m7mm/match` | #916B24 |
| A467 | `/obj/item/ammo_box/magazine/m223/phasic` | #8C8C8C |
| A469 | `/obj/item/ammo_box/speedloader/strilka310/phasic` | #591A2A |
| A470 | `/obj/item/ammo_casing/a223/phasic` | #916B24 |
| A471 | `/obj/item/ammo_casing/a357/phasic` | #B68F0E |
| A473 | `/obj/item/ammo_casing/junk/phasic` | #3F3F3F |
| A474 | `/obj/item/ammo_casing/strilka310/phasic` | #591A2A |
| A475 | `/obj/item/ammo_box/a40mm/rubber` | #200000 |
| A476 | `/obj/item/ammo_box/advanced/s12gauge/rubber` | #FEB2FE |
| A485 | `/obj/item/ammo_casing/a40mm/rubber` | #0074B9 |
| A487 | `/obj/item/ammo_casing/m7mm/bouncy` | #916B24 |
| A488 | `/obj/item/ammo_casing/shotgun/rubbershot` | #FEB2FE |
| A493 | `/obj/item/ammo_box/advanced/s12gauge` | #FFFFFF |
| A494 | `/obj/item/ammo_box/advanced/s12gauge/breaching` | #1F5FC8 |
| A495 | `/obj/item/ammo_box/advanced/s12gauge/executioner` | #121212 |
| A496 | `/obj/item/ammo_box/advanced/s12gauge/frangible` | #7A8696 |
| A498 | `/obj/item/ammo_box/advanced/s12gauge/hunter` | #259500 |
| A499 | `/obj/item/ammo_box/advanced/s12gauge/meteor` | #2F3946 |
| A500 | `/obj/item/ammo_box/advanced/s12gauge/milspec` | #6B7445 |
| A501 | `/obj/item/ammo_box/advanced/s12gauge/pulse` | #3F3F3F |
| A502 | `/obj/item/ammo_box/advanced/s12gauge/pulverizer` | #4A4A4A |
| A507 | `/obj/item/ammo_box/magazine/m12g/empty` | #262529 |
| A510 | `/obj/item/ammo_casing/shotgun` | #FFFFFF |
| A511 | `/obj/item/ammo_casing/shotgun/breacher` | #206EEF |
| A512 | `/obj/item/ammo_casing/shotgun/executioner` | #FFFF0B |
| A513 | `/obj/item/ammo_casing/shotgun/frangible` | #206EEF |
| A514 | `/obj/item/ammo_casing/shotgun/hunter` | #F4001F |
| A515 | `/obj/item/ammo_casing/shotgun/meteorslug` | #1F3A4B |
| A516 | `/obj/item/ammo_casing/shotgun/milspec` | #FFFFFF |
| A517 | `/obj/item/ammo_casing/shotgun/pulseslug` | #3F3F3F |
| A518 | `/obj/item/ammo_casing/shotgun/pulverizer` | #FFFF0B |
| A521 | `/obj/item/ammo_box/advanced/s12gauge/spent_buckshot` | #9C7A4C |
| A522 | `/obj/item/ammo_casing/c357/spent` | #B68F0E |
| A523 | `/obj/item/ammo_casing/c38/c32/spent` | #B68F0E |
| A524 | `/obj/item/ammo_casing/c45/spent` | #B68F0E |
| A526 | `/obj/item/ammo_casing/spent` | #B68F0E |
| A527 | `/obj/item/ammo_box/advanced/s12gauge/taser` | #E3C21A |
| A530 | `/obj/item/ammo_casing/shotgun/stunslug` | #FFFF0B |
| A539 | `/obj/item/ammo_box/advanced/s12gauge/techshell` | #4A4F5C |
| A545 | `/obj/item/ammo_casing` | #B68F0E |
| A546 | `/obj/item/ammo_casing/a357` | #B68F0E |
| A596 | `/obj/item/ammo_casing/shotgun/techshell` | #D4A9FF |
