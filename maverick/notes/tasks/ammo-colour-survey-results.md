# Ammo colour survey

MaverickStation source commit `88cda1f4e7470b46363865953e6bbfb848a5234c`.

769 type rows. 44 have measured runtime bands. 261 have a body swatch with no isolated marking. 176 have no defensible pixel sample.

Default full containers and live casings only. DMI previews use the first frame and direction. The standard shell hull uses pixel rectangle x=11–14, y=16–19. The shared live casing tip uses x=12–13, y=15–16. Variant pixels are localized changes against the listed parent art and may include decorative details. Runtime-band hex is the most frequent RGB under the tinted mask after alpha compositing. The configured tint is listed separately, including alpha where present. An overlay-only sample uses a transparent background when the full base state is missing. Sprite body is the most frequent visible RGB across the frame. It is a proxy for appearance and may represent the case or housing instead of a tip or printed mark. Round-kind groups use casing and projectile identifiers. Ballistic, unspecified retains projectiles without a more specific identified effect.

Rerun from the checkout with Python 3 and Pillow 12.1 or later installed. Run `python3 maverick/notes/tasks/ammo-colour-survey.py` for MaverickStation. To include the historical rows, pass `--historical-checkout /path/to/Bubberstation` with that checkout at the pre-removal revision below. Pass `--historical-art-checkout /path/to/earlier/Bubberstation` for the earlier full-loader art.

## Bubberstation R10

Removal found with `git log -S'R10'` at [`61031f6cfb9`](https://github.com/Bubberstation/Bubberstation/commit/61031f6cfb9f00020a30a099a6cd3f592933ee94). Historical rows use the [pre-removal revision](https://github.com/Bubberstation/Bubberstation/tree/8c543dc24e7b2dc91e4fc0574f860485f34785a8). The revolver loaded the six-round 10mm Auto cylinder. Its dedicated speed loaders use the `+38_ammo_band` overlay. The load-count rule requests `38-6`, which is absent from the pre-removal DMI. The [earlier revision](https://github.com/Bubberstation/Bubberstation/tree/5acd25e0f5c224f6e92b9d62efeaf75ac30be76f) has `38-6`. The six earlier loader rows use that revision's full sprite and overlay. All six agree with the pre-removal definitions on the load, icon, state, and tint. The unresolved list retains the missing state at removal.

| ID | Round kind | Configured tint | Measured band |
| --- | --- | --- | --- |
| A029 | Armour piercing | #1AC43F | #084315 |
| A523 | Hollow point | #DF00AE | #4C003C |
| A528 | IHDF | #3D3181 | #15102C |
| A568 | Incendiary | #C41D1A | #430A08 |
| A612 | Lethal | #DD6057 | #4C211E |
| A648 | Rubber | #1824C5 | #080C43 |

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

Exact RGB matches. The configured tint comparison includes known tints whose full appearance is unresolved.

### Configured tint

**One kind, multiple colours**

- **Armour piercing** · #1AC43F (A029), #D9D9D9 (A007, A008, A009, A011, A014, A016)
- **Compressed** · #00618E (A269), #072E40 (A270)
- **Hollow point** · #DF00AE (A523), #FF9900 (A509, A511, A512, A514, A515), #FFE601 (A510, A516)
- **Incendiary** · #C41D1A (A568), #F4001F (A539, A542, A543, A545, A546, A549), #FF7B00 (A541, A550)
- **Match** · #77828A (A617), #FF0000A8 (A615, A616, A618)
- **Rubber** · #1824C5 (A648), #3D3181 (A639, A642), #FF0000A8 (A640, A641)

**One colour, multiple kinds**

- **#3D3181** · IHDF (A528), Rubber (A639, A642)
- **#FF0000A8** · Match (A615, A616, A618), Rubber (A640, A641)

### Rendered marks

**One kind, multiple colours**

- **Armour piercing** · #084315 (A029), #849C4E (A010), #995E41 (A018, A020, A021, A022, A023, A024, A030), #C4C4C4 (A007, A008, A011, A014, A016), #F8D860 (A003)
- **Ballistic, unspecified** · #0046B0 (A148), #004EC1 (A210), #244A66 (A053, A057, A059, A175, A180, A183), #24A157 (A065), #630C0C (A149), #7A0BB7 (A054, A176), #88242D (A062, A063), #970000 (A141), #995E41 (A166, A169, A171, A172, A173, A177, A178, A181, A189, A191, A192, A193, A194, A195, A196, A203, A204, A206, A216, A224), #9C9323 (A150), #AE4243 (A144), #AFAFAF (A152)
- **Compressed** · #005780 (A269), #062939 (A270), #995E41 (A271)
- **Cryogenic** · #001735 (A272), #044E58 (A273), #995E41 (A274, A275)
- **Dart** · #549500 (A279), #995E41 (A280, A285, A286)
- **Flare** · #120006 (A474), #54000B (A475), #995E41 (A477)
- **Flechette** · #8B651D (A478), #CAC000 (A479), #D45030 (A481), #FFE28A (A482)
- **Hollow point** · #131700 (A510), #4C003C (A523), #584F00 (A516), #7A0BB7 (A507, A520), #995E41 (A517, A518, A519, A521, A524), #DEB63D (A513), #E78A00 (A509, A511, A514, A515)
- **Homing** · #3A0A0A (A525), #995E41 (A527)
- **IHDF** · #15102C (A528), #995E41 (A529)
- **Incendiary** · #130C00 (A541), #430A08 (A568), #582A00 (A550), #582A1F (A548), #995E41 (A552, A553, A554, A556, A557, A558, A559, A560, A567, A569), #B02800 (A544), #D15B1B (A536, A555), #DD001C (A539, A542, A545, A546, A549), #DD2D00 (A540)
- **Lethal** · #4C211E (A612), #995E41 (A604, A605, A606, A607, A608, A609, A610, A613)
- **Match** · #110409 (A615), #292C2F (A617), #470D0D (A618), #995E41 (A620, A621), #B22414 (A616), #DCA01B (A614, A622)
- **Phasic** · #241424 (A626), #995E41 (A630)
- **Rubber** · #04041A (A639), #080C43 (A648), #15102C (A642), #995E41 (A644, A650), #B22414 (A640, A641)
- **Slug** · #462300 (A666), #D9D9D9 (A667)
- **Tracking** · #0E012C (A689), #410449 (A690), #995E41 (A691)
- **True Strike** · #13002E (A692), #58014C (A693), #995E41 (A694)

**One colour, multiple kinds**

- **#15102C** · IHDF (A528), Rubber (A642)
- **#7A0BB7** · Ballistic, unspecified (A054, A176), Hollow point (A507, A520)
- **#88242D** · Ballistic, unspecified (A062, A063), Explosive (A461)
- **#995E41** · Armour piercing (A018, A020, A021, A022, A023, A024, A030), Ballistic, unspecified (A166, A169, A171, A172, A173, A177, A178, A181, A189, A191, A192, A193, A194, A195, A196, A203, A204, A206, A216, A224), Compressed (A271), Cryogenic (A274, A275), Dart (A280, A285, A286), Energy (A310, A311, A312, A313, A314, A315, A316, A317, A318, A319, A320, A321, A322, A323, A324, A326, A327, A328, A329, A330, A331, A332, A333, A334, A335, A336, A337, A338, A339, A340, A341, A342, A343, A344, A345, A346, A347, A348, A349, A350, A351, A352, A353, A354, A355, A356, A357, A358, A359, A360, A361, A362, A363, A364, A365, A366, A367, A368, A369, A370, A371, A372, A373, A374, A375, A377, A378, A379, A380, A381, A382, A383, A384, A385, A386, A387, A388, A389, A390, A391, A392, A393, A394, A395, A396, A397, A398, A399, A400, A401, A402, A403, A404, A405, A406, A407, A408, A409, A410, A411, A412, A413, A414, A415, A416, A417, A418, A419, A420, A421, A422, A423, A424, A425, A426, A427, A428, A429, A430, A431, A432, A433, A434, A435, A436, A437, A438), Flare (A477), Hollow point (A517, A518, A519, A521, A524), Homing (A527), IHDF (A529), Incendiary (A552, A553, A554, A556, A557, A558, A559, A560, A567, A569), Ion (A571, A572), Lethal (A604, A605, A606, A607, A608, A609, A610, A613), Match (A620, A621), Phasic (A630), Rubber (A644, A650), Tracking (A691), True Strike (A694)
- **#B22414** · Match (A616), Rubber (A640, A641)

### Sprite body (proxy)

**One kind, multiple colours**

- **Armour piercing** · #0F7D77 (A005), #1A7D0F (A006), #343442 (A012, A013), #460F7D (A004), #584F4F (A015), #591A2A (A027), #5A4E44 (A002), #620B73 (A019), #916B24 (A017, A025), #9F0F0F (A001)
- **Ballistic, unspecified** · #0074B9 (A165), #0D0C19 (A126), #121217 (A170), #1A7D0F (A066), #1E5DD6 (A154), #1F1F1F (A120, A147, A151), #200000 (A044), #244A66 (A184), #252525 (A155, A156), #2A847D (A174, A179), #2B3D27 (A129), #2C2C2A (A146), #343442 (A121, A122, A123, A153), #383A41 (A162), #3A373E (A145), #3C3C3C (A128), #3E4258 (A230), #3F3F3F (A127, A198, A199, A200, A201, A202, A228), #453E31 (A045), #460F7D (A051), #464646 (A142), #50555C (A067, A068, A069, A070, A071, A072, A073, A074, A075, A076, A077, A078, A079, A080, A081, A082), #505564 (A133), #555963 (A124, A130, A131, A143), #559826 (A215), #591A2A (A158, A159, A161, A231, A232, A233, A234, A235), #5A4E44 (A058, A060), #620B73 (A214), #6A6A6A (A048, A049), #707885 (A055), #7E7E7E (A139, A140), #849C4E (A132), #8A8A9E (A182, A185), #8C8C8C (A125), #916B24 (A160, A163, A164, A168, A205, A207, A209, A211, A212, A213), #956F1F (A046), #999999 (A134), #AE8F32 (A208), #C2C1C9 (A052, A056, A061, A064, A187, A188), #D58417 (A227), #DCA01B (A186), #E8B020 (A047), #EBEBEB (A050), #FFB840 (A226)
- **Beanbag** · #004A00 (A247), #259500 (A240)
- **Buckshot** · #0074B9 (A261), #200000 (A249), #262529 (A260), #3F3F3F (A250), #4A4A4A (A253), #60606F (A262), #686868 (A263), #6B7445 (A254), #8F4A3E (A255), #B00000 (A251, A252), #F4001F (A264, A265, A266)
- **Dart** · #2A6FDB (A278), #2B2B2B (A277), #3F3F3F (A281), #D4A9FF (A282, A283, A284), #F0F0F0 (A276)
- **Energy** · #3F3F3F (A288, A458), #4E4D51 (A290, A291, A292, A293, A294, A295, A296, A297, A298, A299, A300, A301, A302, A303, A304, A305, A306, A307, A308)
- **Explosive** · #0074B9 (A468), #121212 (A460), #200000 (A459), #252525 (A473), #5A694D (A467), #C9C9D1 (A469)
- **Flechette** · #252525 (A483), #5B4213 (A484)
- **Foam** · #187B06 (A486, A487, A489), #22282B (A498, A499), #2B3D27 (A496, A497), #584F4F (A500, A501)
- **Hollow point** · #1A7D0F (A508), #916B24 (A522), #9F0F0F (A506)
- **Incendiary** · #0074B9 (A551), #1A7D0F (A537), #200000 (A530), #34383D (A531), #3F3F3F (A561), #460F7D (A535), #584F4F (A547), #916B24 (A562, A563), #9F0F0F (A534), #FD9B38 (A532, A533), #FF850B (A564, A565, A566)
- **Lethal** · #0D0C19 (A587, A588), #0F7D77 (A577), #111111 (A600), #1A7D0F (A578), #1E5DD6 (A576), #1FA724 (A575), #22282B (A586), #252525 (A602, A603), #2F3235 (A599), #393939 (A598), #3F3F3F (A592, A595, A596), #555963 (A590), #565C71 (A591), #584F4F (A597), #585858 (A593, A594), #949494 (A589), #9F0F0F (A574, A601)
- **Match** · #916B24 (A623), #B68F0E (A619)
- **Phasic** · #3F3F3F (A631), #591A2A (A627, A632), #8C8C8C (A625), #916B24 (A628), #B68F0E (A629)
- **Rubber** · #0074B9 (A643), #200000 (A633), #916B24 (A645), #FEB2FE (A634, A646)
- **Slug** · #121212 (A653), #1F3A4B (A673), #1F5FC8 (A652), #206EEF (A669, A671), #259500 (A656), #262529 (A665), #2F3946 (A657), #3F3F3F (A659, A675), #4A4A4A (A660), #6B7445 (A658), #7A8696 (A654), #F4001F (A672), #FFFF0B (A670, A676), #FFFFFF (A651, A668, A674)
- **Spent** · #9C7A4C (A679), #B68F0E (A680, A681, A682, A684)
- **Stun** · #E3C21A (A685), #FFFF0B (A688)

**One colour, multiple kinds**

- **#0074B9** · Ballistic, unspecified (A165), Buckshot (A261), Explosive (A468), Incendiary (A551), Rubber (A643)
- **#0D0C19** · Ballistic, unspecified (A126), Lethal (A587, A588)
- **#0F7D77** · Armour piercing (A005), Lethal (A577)
- **#121212** · Explosive (A460), Slug (A653)
- **#1A7D0F** · Armour piercing (A006), Ballistic, unspecified (A066), Hollow point (A508), Incendiary (A537), Lethal (A578)
- **#1E5DD6** · Ballistic, unspecified (A154), Lethal (A576)
- **#1F3A4B** · Ion (A570, A573), Slug (A673)
- **#200000** · Ballistic, unspecified (A044), Buckshot (A249), Explosive (A459), Incendiary (A530), Rubber (A633)
- **#22282B** · Foam (A498, A499), Lethal (A586)
- **#252525** · Ballistic, unspecified (A155, A156), Explosive (A473), Flechette (A483), Lethal (A602, A603)
- **#259500** · Beanbag (A240), Slug (A656)
- **#262529** · Buckshot (A260), Slug (A665)
- **#2B3D27** · Ballistic, unspecified (A129), Foam (A496, A497)
- **#343442** · Armour piercing (A012, A013), Ballistic, unspecified (A121, A122, A123, A153)
- **#3F3F3F** · Ballistic, unspecified (A127, A198, A199, A200, A201, A202, A228), Buckshot (A250), Dart (A281), Energy (A288, A458), Flare (A476), Incendiary (A561), Lethal (A592, A595, A596), Phasic (A631), Slug (A659, A675)
- **#460F7D** · Armour piercing (A004), Ballistic, unspecified (A051), Incendiary (A535)
- **#4A4A4A** · Buckshot (A253), Slug (A660)
- **#555963** · Ballistic, unspecified (A124, A130, A131, A143), Lethal (A590)
- **#584F4F** · Armour piercing (A015), Foam (A500, A501), Incendiary (A547), Lethal (A597)
- **#591A2A** · Armour piercing (A027), Ballistic, unspecified (A158, A159, A161, A231, A232, A233, A234, A235), Phasic (A627, A632)
- **#5A4E44** · Armour piercing (A002), Ballistic, unspecified (A058, A060)
- **#620B73** · Armour piercing (A019), Ballistic, unspecified (A214)
- **#6B7445** · Buckshot (A254), Slug (A658)
- **#8C8C8C** · Ballistic, unspecified (A125), Phasic (A625)
- **#916B24** · Armour piercing (A017, A025), Ballistic, unspecified (A160, A163, A164, A168, A205, A207, A209, A211, A212, A213), Hollow point (A522), Incendiary (A562, A563), Match (A623), Phasic (A628), Rubber (A645)
- **#9F0F0F** · Armour piercing (A001), Hollow point (A506), Incendiary (A534), Lethal (A574, A601)
- **#B68F0E** · Homing (A526), Match (A619), Phasic (A629), Spent (A680, A681, A682, A684)
- **#F4001F** · Buckshot (A264, A265, A266), Slug (A672)
- **#FFFF0B** · Slug (A670, A676), Stun (A688)

## Inventory

### Armour piercing

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A001 | `/obj/item/ammo_box/c10mm/ap` | Ammo box | 10mm | `/obj/item/ammo_casing/c10mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | #9F0F0F · Sprite body (proxy) | - |
| A002 | `/obj/item/ammo_box/c27_54cesarzowa` | Ammo box | .27-54 Cesarzowa | `/obj/item/ammo_casing/c27_54cesarzowa` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `27-54cesarzowa_box-full` | #5A4E44 · Sprite body (proxy) | - |
| A003 | `/obj/item/ammo_box/c310_cargo_box/piercing` | Ammo box | .310 strilka | `/obj/item/ammo_casing/strilka310/ap` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `310_box_ap-full` | #F8D860 · Sprite variant pixels · vs `/obj/item/ammo_box/c310_cargo_box` | - |
| A004 | `/obj/item/ammo_box/c34/ap` | Ammo box | c34acp | `/obj/item/ammo_casing/c34/ap` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_34` | #460F7D · Sprite body (proxy) | - |
| A005 | `/obj/item/ammo_box/c46x30mm/ap` | Ammo box | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/ap` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_46` | #0F7D77 · Sprite body (proxy) | - |
| A006 | `/obj/item/ammo_box/c9mm/ap` | Ammo box | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | #1A7D0F · Sprite body (proxy) | - |
| A007 | `/obj/item/ammo_box/magazine/m10mm/ap` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #C4C4C4 · ammo_band_color | +9x19ab / #d9d9d9 / - |
| A008 | `/obj/item/ammo_box/magazine/m7mm/ap` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #C4C4C4 · ammo_band_color | +a7mmab / #d9d9d9 / - |
| A009 | `/obj/item/ammo_box/magazine/m9mm/ap` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-12` | ammo_band_color | +9x19ab / #d9d9d9 / - |
| A010 | `/obj/item/ammo_box/magazine/m9mm/stendo/ap` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `g18_ihdf-full` | #849C4E · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m9mm/stendo` | +9x19ab / - / - |
| A011 | `/obj/item/ammo_box/magazine/m9mm_aps/ap` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `9mmaps-15` | #C4C4C4 · ammo_band_color | +9mmapsab / #d9d9d9 / - |
| A012 | `/obj/item/ammo_box/magazine/miecz` | Magazine | .27-54 Cesarzowa | `/obj/item/ammo_casing/c27_54cesarzowa` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `miecz_mag-full` | #343442 · Sprite body (proxy) | - |
| A013 | `/obj/item/ammo_box/magazine/miecz/spawns_empty` | Magazine | .27-54 Cesarzowa | `/obj/item/ammo_casing/c27_54cesarzowa` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `miecz_mag-full` | #343442 · Sprite body (proxy) | - |
| A014 | `/obj/item/ammo_box/magazine/smgm45/ap` | Magazine | .45 | `/obj/item/ammo_casing/c45/ap` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | #C4C4C4 · ammo_band_color | +c20rab / #d9d9d9 / - |
| A015 | `/obj/item/ammo_box/magazine/smgm9mm/ap` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | #584F4F · Sprite body (proxy) | - / #d9d9d9 / - |
| A016 | `/obj/item/ammo_box/magazine/wt550m9/wtap` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #C4C4C4 · ammo_band_color | +46x30mmab / #d9d9d9 / - |
| A017 | `/obj/item/ammo_casing/a223/ap` | Casing | a223 | - | `icons/obj/weapons/guns/ammo.dmi` · `223-casing-live` | #916B24 · Sprite body (proxy) | - |
| A018 | `/obj/item/ammo_casing/c10mm/ap` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A019 | `/obj/item/ammo_casing/c27_54cesarzowa` | Casing | .27-54 Cesarzowa | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `27-54cesarzowa-live` | #620B73 · Sprite body (proxy) | - |
| A020 | `/obj/item/ammo_casing/c34/ap` | Casing | c34acp | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A021 | `/obj/item/ammo_casing/c45/ap` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A022 | `/obj/item/ammo_casing/c46x30mm/ap` | Casing | 4.6x30mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A023 | `/obj/item/ammo_casing/c9mm/ap` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A024 | `/obj/item/ammo_casing/chemgun` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A025 | `/obj/item/ammo_casing/m7mm/ap` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | #916B24 · Sprite body (proxy) | - |
| A026 | `/obj/item/ammo_casing/rocket/heap` | Casing | 84mm | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A027 | `/obj/item/ammo_casing/strilka310/ap` | Casing | .310 strilka | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/xhihao_light_arms/ammo.dmi` · `310-casing-ap-live` | #591A2A · Sprite body (proxy) | - |
| A028 | `/obj/item/storage/toolbox/ammobox/wt550m9ap` | Ammo box | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/ap` | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A029 | `/obj/item/ammo_box/c10mm/speedloader/ap (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/ap` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #084315 · ammo_band_color (earlier full art) | +38_ammo_band / #1ac43f / - |
| A030 | `/obj/item/ammo_casing/c10mm/ap (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Arrow

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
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

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A044 | `/obj/item/ammo_box/a40mm/tear_gas` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm/tear_gas` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | #200000 · Sprite body (proxy) | - |
| A045 | `/obj/item/ammo_box/advanced/pepperballs` | Ammo box | pepperball | `/obj/item/ammo_casing/pepperball` | `modular_skyrat/modules/modular_weapons/icons/obj/pepperball/ammoboxes.dmi` · `box10x24-full` | #453E31 · Sprite body (proxy) | - |
| A046 | `/obj/item/ammo_box/advanced/s12gauge/honkshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/honkshot` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `honk-full` | #956F1F · Sprite body (proxy) | - |
| A047 | `/obj/item/ammo_box/advanced/s12gauge/hornets_nest` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/incapacitate` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `hornets_nest-full` | #E8B020 · Sprite body (proxy) | - |
| A048 | `/obj/item/ammo_box/advanced/s12gauge/junk` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/junk` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `junk-full` | #6A6A6A · Sprite body (proxy) | - |
| A049 | `/obj/item/ammo_box/advanced/s12gauge/junk/empty` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/junk` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `junk-full` | #6A6A6A · Sprite body (proxy) | - |
| A050 | `/obj/item/ammo_box/c310_cargo_box` | Ammo box | .310 strilka | `/obj/item/ammo_casing/strilka310` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `310_box-full` | #EBEBEB · Sprite body (proxy) | - |
| A051 | `/obj/item/ammo_box/c34` | Ammo box | c34acp | `/obj/item/ammo_casing/c34` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_34` | #460F7D · Sprite body (proxy) | - |
| A052 | `/obj/item/ammo_box/c35sol` | Ammo box | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35box-full` | #C2C1C9 · Sprite body (proxy) | - |
| A053 | `/obj/item/ammo_box/c35sol/incapacitator` | Ammo box | .35 Sol Short | `/obj/item/ammo_casing/c35sol/incapacitator` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35box_disabler-full` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_box/c35sol` | - |
| A054 | `/obj/item/ammo_box/c35sol/ripper` | Ammo box | .35 Sol Short | `/obj/item/ammo_casing/c35sol/ripper` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35box_shrapnel-full` | #7A0BB7 · Sprite variant pixels · vs `/obj/item/ammo_box/c35sol` | - |
| A055 | `/obj/item/ammo_box/c38/c32` | Ammo box | .32 | `/obj/item/ammo_casing/c38/c32` | `modular_~maverick/icons/obj/weapons/guns/ammo.dmi` · `32box` | #707885 · Sprite body (proxy) | - |
| A056 | `/obj/item/ammo_box/c40sol` | Ammo box | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40box-full` | #C2C1C9 · Sprite body (proxy) | - |
| A057 | `/obj/item/ammo_box/c40sol/fragmentation` | Ammo box | .40 Sol Long | `/obj/item/ammo_casing/c40sol/fragmentation` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40box_disabler-full` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_box/c40sol` | - |
| A058 | `/obj/item/ammo_box/c585trappiste` | Ammo box | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585box-full` | #5A4E44 · Sprite body (proxy) | - |
| A059 | `/obj/item/ammo_box/c585trappiste/incapacitator` | Ammo box | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste/incapacitator` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585box_disabler-full` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_box/c585trappiste` | - |
| A060 | `/obj/item/ammo_box/c60strela` | Ammo box | .60 Strela | `/obj/item/ammo_casing/p60strela` | `modular_~maverick/icons/obj/weapons/guns/ammo/szot_strela.dmi` · `60strela_box-full` | #5A4E44 · Sprite body (proxy) | - |
| A061 | `/obj/item/ammo_box/c980grenade` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_solid-full` | #C2C1C9 · Sprite body (proxy) | - |
| A062 | `/obj/item/ammo_box/c980grenade/riot` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/riot` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_gas-full` | #88242D · Sprite variant pixels · vs `/obj/item/ammo_box/c980grenade` | - |
| A063 | `/obj/item/ammo_box/c980grenade/shrapnel` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/shrapnel` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_explosive-full` | #88242D · Sprite variant pixels · vs `/obj/item/ammo_box/c980grenade` | - |
| A064 | `/obj/item/ammo_box/c980grenade/shrapnel/phosphor` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/shrapnel/phosphor` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_gas_alternate-full` | #C2C1C9 · Sprite body (proxy) | - |
| A065 | `/obj/item/ammo_box/c980grenade/smoke` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/smoke` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_smoke-full` | #24A157 · Sprite variant pixels · vs `/obj/item/ammo_box/c980grenade` | - |
| A066 | `/obj/item/ammo_box/c9mm/security` | Ammo box | 9x19 Security | `/obj/item/ammo_casing/security` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | #1A7D0F · Sprite body (proxy) | - |
| A067 | `/obj/item/ammo_box/magazine/c35sol_pistol` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `pistol_35_standard-full` | #50555C · Sprite body (proxy) | - |
| A068 | `/obj/item/ammo_box/magazine/c35sol_pistol/starts_empty` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `pistol_35_standard-full` | #50555C · Sprite body (proxy) | - |
| A069 | `/obj/item/ammo_box/magazine/c35sol_pistol/stendo` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `pistol_35_stended-full` | #50555C · Sprite body (proxy) | - |
| A070 | `/obj/item/ammo_box/magazine/c35sol_pistol/stendo/starts_empty` | Magazine | .35 Sol Short | `/obj/item/ammo_casing/c35sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `pistol_35_stended-full` | #50555C · Sprite body (proxy) | - |
| A071 | `/obj/item/ammo_box/magazine/c40sol_rifle` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_short-full` | #50555C · Sprite body (proxy) | - |
| A072 | `/obj/item/ammo_box/magazine/c40sol_rifle/drum` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_drum-full` | #50555C · Sprite body (proxy) | - |
| A073 | `/obj/item/ammo_box/magazine/c40sol_rifle/drum/starts_empty` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_drum-full` | #50555C · Sprite body (proxy) | - |
| A074 | `/obj/item/ammo_box/magazine/c40sol_rifle/standard` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_standard-full` | #50555C · Sprite body (proxy) | - |
| A075 | `/obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_standard-full` | #50555C · Sprite body (proxy) | - |
| A076 | `/obj/item/ammo_box/magazine/c40sol_rifle/starts_empty` | Magazine | .40 Sol Long | `/obj/item/ammo_casing/c40sol` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `rifle_short-full` | #50555C · Sprite body (proxy) | - |
| A077 | `/obj/item/ammo_box/magazine/c585trappiste_pistol` | Magazine | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `pistol_585_standard-full` | #50555C · Sprite body (proxy) | - |
| A078 | `/obj/item/ammo_box/magazine/c585trappiste_pistol/spawns_empty` | Magazine | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `pistol_585_standard-full` | #50555C · Sprite body (proxy) | - |
| A079 | `/obj/item/ammo_box/magazine/c980_grenade` | Magazine | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `granata_standard-full` | #50555C · Sprite body (proxy) | - |
| A080 | `/obj/item/ammo_box/magazine/c980_grenade/drum` | Magazine | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `granata_drum-full` | #50555C · Sprite body (proxy) | - |
| A081 | `/obj/item/ammo_box/magazine/c980_grenade/drum/starts_empty` | Magazine | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `granata_drum-full` | #50555C · Sprite body (proxy) | - |
| A082 | `/obj/item/ammo_box/magazine/c980_grenade/starts_empty` | Magazine | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `granata_standard-full` | #50555C · Sprite body (proxy) | - |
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
| A120 | `/obj/item/ammo_box/magazine/lahtimagazine` | Magazine | .50BMG | `/obj/item/ammo_casing/mm20x138` | `icons/obj/weapons/guns/ammo.dmi` · `.50mag` | #1F1F1F · Sprite body (proxy) | - |
| A121 | `/obj/item/ammo_box/magazine/lanca` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `lanca_mag-full` | #343442 · Sprite body (proxy) | - |
| A122 | `/obj/item/ammo_box/magazine/lanca/extended` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `modular_zubbers/icons/obj/szot_extended_mag.dmi` · `lanca_mag_extended-full` | #343442 · Sprite body (proxy) | - |
| A123 | `/obj/item/ammo_box/magazine/lanca/spawns_empty` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `lanca_mag-full` | #343442 · Sprite body (proxy) | - |
| A124 | `/obj/item/ammo_box/magazine/m14mm` | Magazine | 14mm | `/obj/item/ammo_casing/c14mm` | `modular_skyrat/modules/moretraitoritems/icons/3516_mag.dmi` · `14mm-full` | #555963 · Sprite body (proxy) | - |
| A125 | `/obj/item/ammo_box/magazine/m223` | Magazine | a223 | `/obj/item/ammo_casing/a223` | `icons/obj/weapons/guns/ammo.dmi` · `.223-full` | #8C8C8C · Sprite body (proxy) | +.223ab / - / - |
| A126 | `/obj/item/ammo_box/magazine/m44a` | Magazine | 300comp | `/obj/item/ammo_casing/c300` | `modular_skyrat/modules/marines/icons/m44a.dmi` · `300compressed-full` | #0D0C19 · Sprite body (proxy) | - |
| A127 | `/obj/item/ammo_box/magazine/m50` | Magazine | .50AE | `/obj/item/ammo_casing/a50ae` | `icons/obj/weapons/guns/ammo.dmi` · `50ae-7` | #3F3F3F · Sprite body (proxy) | - |
| A128 | `/obj/item/ammo_box/magazine/m75` | Magazine | .75 | `/obj/item/ammo_casing/a75` | `icons/obj/weapons/guns/ammo.dmi` · `75-full` | #3C3C3C · Sprite body (proxy) | - |
| A129 | `/obj/item/ammo_box/magazine/m7mm` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #2B3D27 · Sprite body (proxy) | +a7mmab / - / - |
| A130 | `/obj/item/ammo_box/magazine/m9mm/security` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/security` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-10` | #555963 · Sprite body (proxy) | +9x19ab / - / - |
| A131 | `/obj/item/ammo_box/magazine/m9mm/security/rocket` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/security` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-8` | #555963 · Sprite body (proxy) | +9x19ab / - / - |
| A132 | `/obj/item/ammo_box/magazine/mmg_box` | Magazine | .50BMG | `/obj/item/ammo_casing/b50cal` | `modular_skyrat/modules/mounted_machine_gun/icons/turret_objects.dmi` · `ammobox-full` | #849C4E · Sprite body (proxy) | - |
| A133 | `/obj/item/ammo_box/magazine/pepperball` | Magazine | pepperball | `/obj/item/ammo_casing/pepperball` | `modular_skyrat/modules/modular_weapons/icons/obj/pepperball/pepperball.dmi` · `pepperball-full` | #505564 · Sprite body (proxy) | - |
| A134 | `/obj/item/ammo_box/magazine/r45` | Magazine | .45 | `/obj/item/ammo_casing/c45/reaper` | `icons/obj/weapons/guns/ammo.dmi` · `r45-8` | #999999 · Sprite body (proxy) | - |
| A135 | `/obj/item/ammo_box/magazine/recharge/ntmp5` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22hl/ntmp5` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A136 | `/obj/item/ammo_box/magazine/recharge/ntmp5/empty` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22hl/ntmp5` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A137 | `/obj/item/ammo_box/magazine/recharge/ntmp5/laser` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22ls/ntmp5` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A138 | `/obj/item/ammo_box/magazine/recharge/ntmp5/laser/empty` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22ls/ntmp5` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A139 | `/obj/item/ammo_box/magazine/recharge/ntusp` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22hl` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `powerpack_small-12` | #7E7E7E · Sprite body (proxy) | - |
| A140 | `/obj/item/ammo_box/magazine/recharge/ntusp/empty` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22hl` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `powerpack_small-12` | #7E7E7E · Sprite body (proxy) | - |
| A141 | `/obj/item/ammo_box/magazine/recharge/ntusp/laser` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22ls` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `powerpack_small-l-8` | #970000 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/recharge/ntusp` | - |
| A142 | `/obj/item/ammo_box/magazine/recharge/ntusp/laser/empty` | Magazine | laser | `/obj/item/ammo_casing/caseless/c22ls` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `powerpack_small-l-8` | #464646 · Sprite body (proxy) | - |
| A143 | `/obj/item/ammo_box/magazine/security` | Magazine | 9x19 Security | `/obj/item/ammo_casing/security` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-14` | #555963 · Sprite body (proxy) | - |
| A144 | `/obj/item/ammo_box/magazine/security/rocket` | Magazine | 9x19 Security | `/obj/item/ammo_casing/security` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19pI-10` | #AE4243 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/security` | - |
| A145 | `/obj/item/ammo_box/magazine/smartgun` | Magazine | .160 Smart | `/obj/item/ammo_casing/c160smart` | `icons/obj/weapons/guns/ammo.dmi` · `smartgun-full` | #3A373E · Sprite body (proxy) | - |
| A146 | `/obj/item/ammo_box/magazine/smartgun_drum` | Magazine | a10x28 | `/obj/item/ammo_casing/smart/a10x28` | `modular_skyrat/modules/marines/icons/items/ammo.dmi` · `smartgun_drum-full` | #2C2C2A · Sprite body (proxy) | - |
| A147 | `/obj/item/ammo_box/magazine/sniper_rounds` | Magazine | .50BMG | `/obj/item/ammo_casing/p50` | `icons/obj/weapons/guns/ammo.dmi` · `.50mag-ammo` | #1F1F1F · Sprite body (proxy) | - |
| A148 | `/obj/item/ammo_box/magazine/sniper_rounds/disruptor` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/disruptor` | `icons/obj/weapons/guns/ammo.dmi` · `disruptor-ammo` | #0046B0 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A149 | `/obj/item/ammo_box/magazine/sniper_rounds/marksman` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/marksman` | `icons/obj/weapons/guns/ammo.dmi` · `marksman-ammo` | #630C0C · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A150 | `/obj/item/ammo_box/magazine/sniper_rounds/penetrator` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/penetrator` | `icons/obj/weapons/guns/ammo.dmi` · `penetrator-ammo` | #9C9323 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A151 | `/obj/item/ammo_box/magazine/sniper_rounds/soporific` | Magazine | .50BMG | `/obj/item/ammo_casing/p50` | `icons/obj/weapons/guns/ammo.dmi` · `.50mag-ammo` | #1F1F1F · Sprite body (proxy) | - |
| A152 | `/obj/item/ammo_box/magazine/sniper_rounds/surplus` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/surplus` | `icons/obj/weapons/guns/ammo.dmi` · `surplus-ammo` | #AFAFAF · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A153 | `/obj/item/ammo_box/magazine/wylom` | Magazine | .60 Strela | `/obj/item/ammo_casing/p60strela` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `wylom_mag-full` | #343442 · Sprite body (proxy) | - |
| A154 | `/obj/item/ammo_box/maxtac_14mm` | Ammo box | 14mm | `/obj/item/ammo_casing/c14mm` | `icons/obj/weapons/guns/ammo.dmi` · `45box` | #1E5DD6 · Sprite body (proxy) | - |
| A155 | `/obj/item/ammo_box/speedloader/c357/peacemaker` | Speed loader | .357 | `/obj/item/ammo_casing/c357/peacemaker` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | #252525 · Sprite body (proxy) | +357_ammo_band / - / - |
| A156 | `/obj/item/ammo_box/speedloader/c38/c32` | Speed loader | .32 | `/obj/item/ammo_casing/c38/c32` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #252525 · Sprite body (proxy) | +38_ammo_band / - / - |
| A157 | `/obj/item/ammo_box/speedloader/security` | Speed loader | 9x19 Security | `/obj/item/ammo_casing/security` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `9mm-base` | - | - |
| A158 | `/obj/item/ammo_box/speedloader/strilka310` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/weapons/guns/ammo.dmi` · `310_strip-5` | #591A2A · Sprite body (proxy) | - |
| A159 | `/obj/item/ammo_box/speedloader/strilka310/lionhunter` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310/lionhunter` | `icons/obj/weapons/guns/ammo.dmi` · `lionhunter_strip-3` | #591A2A · Sprite body (proxy) | - |
| A160 | `/obj/item/ammo_box/speedloader/strilka310/lionhunter/clock` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310/lionhunter/clock` | `modular_skyrat/modules/clock_cult/icons/weapons/ammo.dmi` · `762_brass-3` | #916B24 · Sprite body (proxy) | - |
| A161 | `/obj/item/ammo_box/speedloader/strilka310/surplus` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310/surplus` | `icons/obj/weapons/guns/ammo.dmi` · `310_strip-5` | #591A2A · Sprite body (proxy) | - |
| A162 | `/obj/item/ammo_box/stingball` | Ammo box | stingball | `/obj/item/ammo_casing/stingballer` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `stingball_mag` | #383A41 · Sprite body (proxy) | - |
| A163 | `/obj/item/ammo_casing/a223` | Casing | a223 | - | `icons/obj/weapons/guns/ammo.dmi` · `223-casing-live` | #916B24 · Sprite body (proxy) | - |
| A164 | `/obj/item/ammo_casing/a223/weak` | Casing | a223 | - | `icons/obj/weapons/guns/ammo.dmi` · `223-casing-live` | #916B24 · Sprite body (proxy) | - |
| A165 | `/obj/item/ammo_casing/a40mm/tear_gas` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | #0074B9 · Sprite body (proxy) | - |
| A166 | `/obj/item/ammo_casing/a50ae` | Casing | .50AE | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A167 | `/obj/item/ammo_casing/a75` | Casing | .75 | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A168 | `/obj/item/ammo_casing/b50cal` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | #916B24 · Sprite body (proxy) | - |
| A169 | `/obj/item/ammo_casing/c14mm` | Casing | 14mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A170 | `/obj/item/ammo_casing/c160smart` | Casing | .160 Smart | - | `icons/obj/weapons/guns/ammo.dmi` · `smartgun_casing-live` | #121217 · Sprite body (proxy) | - |
| A171 | `/obj/item/ammo_casing/c300` | Casing | 300comp | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A172 | `/obj/item/ammo_casing/c34` | Casing | c34acp | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A173 | `/obj/item/ammo_casing/c357/peacemaker` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A174 | `/obj/item/ammo_casing/c35sol` | Casing | .35 Sol Short | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35sol-live` | #2A847D · Sprite body (proxy) | - |
| A175 | `/obj/item/ammo_casing/c35sol/incapacitator` | Casing | .35 Sol Short | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35sol_disabler-live` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_casing/c35sol` | - |
| A176 | `/obj/item/ammo_casing/c35sol/ripper` | Casing | .35 Sol Short | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `35sol_shrapnel-live` | #7A0BB7 · Sprite variant pixels · vs `/obj/item/ammo_casing/c35sol` | - |
| A177 | `/obj/item/ammo_casing/c38/c32` | Casing | .32 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A178 | `/obj/item/ammo_casing/c38/holy` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A179 | `/obj/item/ammo_casing/c40sol` | Casing | .40 Sol Long | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40sol-live` | #2A847D · Sprite body (proxy) | - |
| A180 | `/obj/item/ammo_casing/c40sol/fragmentation` | Casing | .40 Sol Long | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40sol_disabler-live` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_casing/c40sol` | - |
| A181 | `/obj/item/ammo_casing/c45/reaper` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A182 | `/obj/item/ammo_casing/c585trappiste` | Casing | .585 Trappiste | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585trappiste-live` | #8A8A9E · Sprite body (proxy) | - |
| A183 | `/obj/item/ammo_casing/c585trappiste/incapacitator` | Casing | .585 Trappiste | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585trappiste_disabler-live` | #244A66 · Sprite variant pixels · vs `/obj/item/ammo_casing/c585trappiste` | - |
| A184 | `/obj/item/ammo_casing/c980grenade` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_solid-live` | #244A66 · Sprite body (proxy) | - |
| A185 | `/obj/item/ammo_casing/c980grenade/riot` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_gas-live` | #8A8A9E · Sprite body (proxy) | - |
| A186 | `/obj/item/ammo_casing/c980grenade/shrapnel` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_explosive-live` | #DCA01B · Sprite body (proxy) | - |
| A187 | `/obj/item/ammo_casing/c980grenade/shrapnel/phosphor` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_gas_alternate-live` | #C2C1C9 · Sprite body (proxy) | - |
| A188 | `/obj/item/ammo_casing/c980grenade/smoke` | Casing | .980 Tydhouer | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980_smoke-live` | #C2C1C9 · Sprite body (proxy) | - |
| A189 | `/obj/item/ammo_casing/c9mm/security` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A190 | `/obj/item/ammo_casing/canister_shot` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `canister_shot-live` | - | - |
| A191 | `/obj/item/ammo_casing/caseless/c22hl` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A192 | `/obj/item/ammo_casing/caseless/c22hl/ntmp5` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A193 | `/obj/item/ammo_casing/caseless/c22ls` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A194 | `/obj/item/ammo_casing/caseless/c22ls/ntmp5` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A195 | `/obj/item/ammo_casing/gumball` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A196 | `/obj/item/ammo_casing/gumball/harmful` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A197 | `/obj/item/ammo_casing/harpoon` | Casing | harpoon | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A198 | `/obj/item/ammo_casing/junk` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A199 | `/obj/item/ammo_casing/junk/hunter` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A200 | `/obj/item/ammo_casing/junk/reaper` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A201 | `/obj/item/ammo_casing/junk/ripper` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A202 | `/obj/item/ammo_casing/junk/shock` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A203 | `/obj/item/ammo_casing/lollipop` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A204 | `/obj/item/ammo_casing/lollipop/harmful` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A205 | `/obj/item/ammo_casing/m7mm` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | #916B24 · Sprite body (proxy) | - |
| A206 | `/obj/item/ammo_casing/magic/honk` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A207 | `/obj/item/ammo_casing/mm20x138` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | #916B24 · Sprite body (proxy) | - |
| A208 | `/obj/item/ammo_casing/mm40` | Casing | 40MM_shell | - | `icons/obj/weapons/guns/ammo.dmi` · `40mm-shell-live` | #AE8F32 · Sprite body (proxy) | - |
| A209 | `/obj/item/ammo_casing/p50` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | #916B24 · Sprite body (proxy) | - |
| A210 | `/obj/item/ammo_casing/p50/disruptor` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50disruptor-live` | #004EC1 · Sprite variant pixels · vs `/obj/item/ammo_casing/p50` | - |
| A211 | `/obj/item/ammo_casing/p50/marksman` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | #916B24 · Sprite body (proxy) | - |
| A212 | `/obj/item/ammo_casing/p50/penetrator` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | #916B24 · Sprite body (proxy) | - |
| A213 | `/obj/item/ammo_casing/p50/surplus` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | #916B24 · Sprite body (proxy) | - |
| A214 | `/obj/item/ammo_casing/p60strela` | Casing | .60 Strela | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `amr_bullet-live` | #620B73 · Sprite body (proxy) | - |
| A215 | `/obj/item/ammo_casing/pea` | Casing | pea | - | `icons/obj/weapons/guns/ammo.dmi` · `pea-live` | #559826 · Sprite body (proxy) | - |
| A216 | `/obj/item/ammo_casing/pepperball` | Casing | pepperball | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A217 | `/obj/item/ammo_casing/rebar` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A218 | `/obj/item/ammo_casing/rebar/healium` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A219 | `/obj/item/ammo_casing/rebar/hydrogen` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A220 | `/obj/item/ammo_casing/rebar/paperball` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A221 | `/obj/item/ammo_casing/rebar/supermatter` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A222 | `/obj/item/ammo_casing/rebar/syndie` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A223 | `/obj/item/ammo_casing/rebar/zaukerite` | Casing | sharpened rod | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A224 | `/obj/item/ammo_casing/security` | Casing | 9x19 Security | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A225 | `/obj/item/ammo_casing/security_missile` | Casing | 69mm | - | `modular_zubbers/icons/obj/weapons/guns/sec_missile.dmi` · `?` | - | - |
| A226 | `/obj/item/ammo_casing/shotgun/honkshot` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `honkshell-live` | #FFB840 · Sprite body (proxy) | - |
| A227 | `/obj/item/ammo_casing/shotgun/incapacitate` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `bountyshell-live` | #D58417 · Sprite body (proxy) | - |
| A228 | `/obj/item/ammo_casing/shotgun/junk` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A229 | `/obj/item/ammo_casing/smart/a10x28` | Casing | a10x28 | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A230 | `/obj/item/ammo_casing/stingballer` | Casing | stingball | - | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `stingball-live` | #3E4258 · Sprite body (proxy) | - |
| A231 | `/obj/item/ammo_casing/strilka310` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | #591A2A · Sprite body (proxy) | - |
| A232 | `/obj/item/ammo_casing/strilka310/enchanted` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | #591A2A · Sprite body (proxy) | - |
| A233 | `/obj/item/ammo_casing/strilka310/lionhunter` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | #591A2A · Sprite body (proxy) | - |
| A234 | `/obj/item/ammo_casing/strilka310/lionhunter/clock` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | #591A2A · Sprite body (proxy) | - |
| A235 | `/obj/item/ammo_casing/strilka310/surplus` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | #591A2A · Sprite body (proxy) | - |
| A236 | `/obj/item/storage/box/security_missiles` | Ammo box | 69mm | `/obj/item/ammo_casing/security_missile` | `modular_zubbers/icons/obj/weapons/guns/sec_missile.dmi` · `rocket_box` | - | - |
| A237 | `/obj/item/storage/box/syndie_kit/sniper_surplus` | Ammo box | .50BMG | `/obj/item/ammo_casing/p50/surplus` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `syndiebox` | - | - |
| A238 | `/obj/item/storage/toolbox/ammobox/strilka310` | Ammo box | .310 strilka | `/obj/item/ammo_casing/strilka310` | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A239 | `/obj/item/storage/toolbox/ammobox/strilka310/surplus` | Ammo box | .310 strilka | `/obj/item/ammo_casing/strilka310/surplus` | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |

### Beanbag

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A240 | `/obj/item/ammo_box/advanced/s12gauge/bean` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `bean-full` | #259500 · Sprite body (proxy) | - |
| A241 | `/obj/item/ammo_box/magazine/beandog` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `modular_zubbers/icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A242 | `/obj/item/ammo_box/magazine/internal/shot` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A243 | `/obj/item/ammo_box/magazine/internal/shot/dual` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A244 | `/obj/item/ammo_box/magazine/internal/shot/less_lethal` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A245 | `/obj/item/ammo_box/magazine/internal/shot/single` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A246 | `/obj/item/ammo_box/magazine/internal/shot/somewhatextended` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A247 | `/obj/item/ammo_casing/shotgun/beanbag` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `bshell-live` | #004A00 · Sprite body (proxy) | - |
| A248 | `/obj/item/storage/box/beanbag` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/beanbag` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |

### Buckshot

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A249 | `/obj/item/ammo_box/a40mm/flak` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm/flak` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | #200000 · Sprite body (proxy) | - |
| A250 | `/obj/item/ammo_box/advanced/s12gauge/antitide` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/antitide` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `antitide-full` | #3F3F3F · Sprite body (proxy) | - |
| A251 | `/obj/item/ammo_box/advanced/s12gauge/buckshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `buckshot-full` | #B00000 · Sprite body (proxy) | - |
| A252 | `/obj/item/ammo_box/advanced/s12gauge/buckshot/marine` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `buckshot-full` | #B00000 · Sprite body (proxy) | - |
| A253 | `/obj/item/ammo_box/advanced/s12gauge/hornet` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/beehive` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `beehive-full` | #4A4A4A · Sprite body (proxy) | - |
| A254 | `/obj/item/ammo_box/advanced/s12gauge/milspec_buckshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/milspec` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `milspec_buckshot-full` | #6B7445 · Sprite body (proxy) | - |
| A255 | `/obj/item/ammo_box/advanced/s12gauge/old_buckshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/old` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `old_buckshot-full` | #8F4A3E · Sprite body (proxy) | - |
| A256 | `/obj/item/ammo_box/magazine/internal/shot/as2/ubsg` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A257 | `/obj/item/ammo_box/magazine/internal/shot/extended` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A258 | `/obj/item/ammo_box/magazine/internal/shot/lethal` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A259 | `/obj/item/ammo_box/magazine/internal/shot/tube/buckshot` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A260 | `/obj/item/ammo_box/magazine/m12g` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/milspec` | `icons/obj/weapons/guns/ammo.dmi` · `m12gb-8` | #262529 · Sprite body (proxy) | - |
| A261 | `/obj/item/ammo_casing/a40mm/flak` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | #0074B9 · Sprite body (proxy) | - |
| A262 | `/obj/item/ammo_casing/shotgun/antitide` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `lasershell-live` | #60606F · Sprite body (proxy) | - |
| A263 | `/obj/item/ammo_casing/shotgun/beehive` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cnrshell-live` | #686868 · Sprite body (proxy) | - |
| A264 | `/obj/item/ammo_casing/shotgun/buckshot` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `gshell-live` | #F4001F · Sprite body (proxy) | - |
| A265 | `/obj/item/ammo_casing/shotgun/buckshot/milspec` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `gshell-live` | #F4001F · Sprite body (proxy) | - |
| A266 | `/obj/item/ammo_casing/shotgun/buckshot/old` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `gshell-live` | #F4001F · Sprite body (proxy) | - |
| A267 | `/obj/item/storage/box/lethalshot` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |
| A268 | `/obj/item/storage/box/lethalshot/old` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/old` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |

### Compressed

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A269 | `/obj/item/ammo_box/magazine/wt550m9/compressed` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/compressed` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #005780 · ammo_band_color | +46x30mmab / #00618E / - |
| A270 | `/obj/item/ammo_box/magazine/wt550m9/compressed/super` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/compressed` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #062939 · ammo_band_color | +46x30mmab / #072E40 / - |
| A271 | `/obj/item/ammo_casing/c46x30mm/compressed` | Casing | 4.6x30mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Cryogenic

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A272 | `/obj/item/ammo_box/magazine/m38/iceblox` | Magazine | .38 | `/obj/item/ammo_casing/c38/iceblox` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #001735 · ammo_band_color | +38mag_ammo_band / #0de3ff / - |
| A273 | `/obj/item/ammo_box/speedloader/c38/iceblox` | Speed loader | .38 | `/obj/item/ammo_casing/c38/iceblox` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #044E58 · ammo_band_color | +38_ammo_band / #0de3ff / - |
| A274 | `/obj/item/ammo_casing/c38/iceblox` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A275 | `/obj/item/ammo_casing/energy/nanite/cryo` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Dart

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A276 | `/obj/item/ammo_box/advanced/s12gauge/dart` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/dart` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `dart-full` | #F0F0F0 · Sprite body (proxy) | - |
| A277 | `/obj/item/ammo_box/advanced/s12gauge/dart_bioterror` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/dart/bioterror` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `dart_bioterror-full` | #2B2B2B · Sprite body (proxy) | - |
| A278 | `/obj/item/ammo_box/advanced/s12gauge/dart_large` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/dart/large` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `dart_large-full` | #2A6FDB · Sprite body (proxy) | - |
| A279 | `/obj/item/ammo_box/magazine/m12g/bioterror` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/dart/bioterror` | `icons/obj/weapons/guns/ammo.dmi` · `m12gt-8` | #549500 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A280 | `/obj/item/ammo_casing/dnainjector` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A281 | `/obj/item/ammo_casing/junk/ants` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A282 | `/obj/item/ammo_casing/shotgun/dart` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cshell-live` | #D4A9FF · Sprite body (proxy) | - |
| A283 | `/obj/item/ammo_casing/shotgun/dart/bioterror` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cshell-live` | #D4A9FF · Sprite body (proxy) | - |
| A284 | `/obj/item/ammo_casing/shotgun/dart/large` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cshell-live` | #D4A9FF · Sprite body (proxy) | - |
| A285 | `/obj/item/ammo_casing/syringegun` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A286 | `/obj/item/ammo_casing/syringegun/dart` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A287 | `/obj/item/storage/box/large_dart` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/dart/large` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |

### Energy

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A288 | `/obj/item/ammo_box/advanced/s12gauge/laser` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/scatterlaser` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `laser-full` | #3F3F3F · Sprite body (proxy) | - |
| A289 | `/obj/item/ammo_box/magazine/internal/bow/clockwork` | Magazine | arrow | `/obj/item/ammo_casing/arrow/clockbolt` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A290 | `/obj/item/ammo_box/magazine/recharge` | Magazine | laser | `/obj/item/ammo_casing/laser` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | #4E4D51 · Sprite body (proxy) | - |
| A291 | `/obj/item/ammo_box/magazine/recharge/ctf` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | #4E4D51 · Sprite body (proxy) | - |
| A292 | `/obj/item/ammo_box/magazine/recharge/ctf/deagle` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/deagle` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | #4E4D51 · Sprite body (proxy) | - |
| A293 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | #4E4D51 · Sprite body (proxy) | - |
| A294 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/blue` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman/blue` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | #4E4D51 · Sprite body (proxy) | - |
| A295 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/green` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman/green` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | #4E4D51 · Sprite body (proxy) | - |
| A296 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/red` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman/red` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | #4E4D51 · Sprite body (proxy) | - |
| A297 | `/obj/item/ammo_box/magazine/recharge/ctf/marksman/yellow` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/marksman/yellow` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-8` | #4E4D51 · Sprite body (proxy) | - |
| A298 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | #4E4D51 · Sprite body (proxy) | - |
| A299 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/blue` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle/blue` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | #4E4D51 · Sprite body (proxy) | - |
| A300 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/green` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle/green` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | #4E4D51 · Sprite body (proxy) | - |
| A301 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/red` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle/red` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | #4E4D51 · Sprite body (proxy) | - |
| A302 | `/obj/item/ammo_box/magazine/recharge/ctf/rifle/yellow` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/rifle/yellow` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-20` | #4E4D51 · Sprite body (proxy) | - |
| A303 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | #4E4D51 · Sprite body (proxy) | - |
| A304 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/blue` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun/blue` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | #4E4D51 · Sprite body (proxy) | - |
| A305 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/green` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun/green` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | #4E4D51 · Sprite body (proxy) | - |
| A306 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/red` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun/red` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | #4E4D51 · Sprite body (proxy) | - |
| A307 | `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/yellow` | Magazine | laser | `/obj/item/ammo_casing/laser/ctf/shotgun/yellow` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | #4E4D51 · Sprite body (proxy) | - |
| A308 | `/obj/item/ammo_box/magazine/recharge/marksman` | Magazine | laser | `/obj/item/ammo_casing/laser/marksman` | `icons/obj/weapons/guns/ammo.dmi` · `oldrifle-4` | #4E4D51 · Sprite body (proxy) | - |
| A309 | `/obj/item/ammo_casing/arrow/clockbolt` | Casing | arrow | - | `modular_skyrat/modules/clock_cult/icons/weapons/ammo.dmi` · `?` | - | - |
| A310 | `/obj/item/ammo_casing/energy/bolt` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A311 | `/obj/item/ammo_casing/energy/bolt/halloween` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A312 | `/obj/item/ammo_casing/energy/bolt/large` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A313 | `/obj/item/ammo_casing/energy/c3dbullet` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A314 | `/obj/item/ammo_casing/energy/chameleon` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A315 | `/obj/item/ammo_casing/energy/cybersun_big_disabler` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A316 | `/obj/item/ammo_casing/energy/cybersun_big_kill` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A317 | `/obj/item/ammo_casing/energy/cybersun_big_launcher` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A318 | `/obj/item/ammo_casing/energy/cybersun_big_shotgun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A319 | `/obj/item/ammo_casing/energy/cybersun_big_sniper` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A320 | `/obj/item/ammo_casing/energy/cybersun_small_blade` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A321 | `/obj/item/ammo_casing/energy/cybersun_small_disabler` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A322 | `/obj/item/ammo_casing/energy/cybersun_small_shotgun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A323 | `/obj/item/ammo_casing/energy/disabler` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A324 | `/obj/item/ammo_casing/energy/disabler/hos` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A325 | `/obj/item/ammo_casing/energy/disabler/rainbow` | Casing | energy | - | `modular_skyrat/modules/aesthetics/guns/icons/nucgun.dmi` · `laser-live` | - | - |
| A326 | `/obj/item/ammo_casing/energy/disabler/smg` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A327 | `/obj/item/ammo_casing/energy/disabler/smoothbore` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A328 | `/obj/item/ammo_casing/energy/disabler/smoothbore/prime` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A329 | `/obj/item/ammo_casing/energy/duel` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A330 | `/obj/item/ammo_casing/energy/electrode` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A331 | `/obj/item/ammo_casing/energy/electrode/ai_turrets` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A332 | `/obj/item/ammo_casing/energy/electrode/blueshield` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A333 | `/obj/item/ammo_casing/energy/electrode/debug` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A334 | `/obj/item/ammo_casing/energy/electrode/gun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A335 | `/obj/item/ammo_casing/energy/electrode/old` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A336 | `/obj/item/ammo_casing/energy/electrode/sec` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A337 | `/obj/item/ammo_casing/energy/electrode/sec/tacticool` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A338 | `/obj/item/ammo_casing/energy/electrode/spec` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A339 | `/obj/item/ammo_casing/energy/event_horizon` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A340 | `/obj/item/ammo_casing/energy/fisher` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A341 | `/obj/item/ammo_casing/energy/flora` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A342 | `/obj/item/ammo_casing/energy/flora/mut` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A343 | `/obj/item/ammo_casing/energy/flora/revolution` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A344 | `/obj/item/ammo_casing/energy/flora/yield` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A345 | `/obj/item/ammo_casing/energy/gravity` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A346 | `/obj/item/ammo_casing/energy/gravity/attract` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A347 | `/obj/item/ammo_casing/energy/gravity/chaos` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A348 | `/obj/item/ammo_casing/energy/gravity/repulse` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A349 | `/obj/item/ammo_casing/energy/instakill` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A350 | `/obj/item/ammo_casing/energy/instakill/blue` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A351 | `/obj/item/ammo_casing/energy/instakill/green` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A352 | `/obj/item/ammo_casing/energy/instakill/red` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A353 | `/obj/item/ammo_casing/energy/instakill/yellow` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A354 | `/obj/item/ammo_casing/energy/kinetic` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A355 | `/obj/item/ammo_casing/energy/kinetic/glock` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A356 | `/obj/item/ammo_casing/energy/kinetic/m79` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A357 | `/obj/item/ammo_casing/energy/kinetic/railgun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A358 | `/obj/item/ammo_casing/energy/kinetic/repeater` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A359 | `/obj/item/ammo_casing/energy/kinetic/shockwave` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A360 | `/obj/item/ammo_casing/energy/kinetic/shotgun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A361 | `/obj/item/ammo_casing/energy/laser` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A362 | `/obj/item/ammo_casing/energy/laser/accelerator` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A363 | `/obj/item/ammo_casing/energy/laser/blueshield` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A364 | `/obj/item/ammo_casing/energy/laser/bluetag` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A365 | `/obj/item/ammo_casing/energy/laser/bluetag/hitscan` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A366 | `/obj/item/ammo_casing/energy/laser/heavy` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A367 | `/obj/item/ammo_casing/energy/laser/hos` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A368 | `/obj/item/ammo_casing/energy/laser/minigun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A369 | `/obj/item/ammo_casing/energy/laser/musket` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A370 | `/obj/item/ammo_casing/energy/laser/musket/prime` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A371 | `/obj/item/ammo_casing/energy/laser/musket/repeater` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A372 | `/obj/item/ammo_casing/energy/laser/musket/repeater/handheld` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A373 | `/obj/item/ammo_casing/energy/laser/plasma_glob` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A374 | `/obj/item/ammo_casing/energy/laser/practice` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A375 | `/obj/item/ammo_casing/energy/laser/pulse` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A376 | `/obj/item/ammo_casing/energy/laser/rainbow` | Casing | energy | - | `modular_skyrat/modules/aesthetics/guns/icons/nucgun.dmi` · `laser-live` | - | - |
| A377 | `/obj/item/ammo_casing/energy/laser/redtag` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A378 | `/obj/item/ammo_casing/energy/laser/redtag/hitscan` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A379 | `/obj/item/ammo_casing/energy/laser/scatter` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A380 | `/obj/item/ammo_casing/energy/laser/scatter/disabler` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A381 | `/obj/item/ammo_casing/energy/lasergun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A382 | `/obj/item/ammo_casing/energy/lasergun/assault` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A383 | `/obj/item/ammo_casing/energy/lasergun/blueshield` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A384 | `/obj/item/ammo_casing/energy/lasergun/carbine` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A385 | `/obj/item/ammo_casing/energy/lasergun/carbine/practice` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A386 | `/obj/item/ammo_casing/energy/lasergun/carbine_old` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A387 | `/obj/item/ammo_casing/energy/lasergun/cybersun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A388 | `/obj/item/ammo_casing/energy/lasergun/old` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A389 | `/obj/item/ammo_casing/energy/lasergun/pistol` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A390 | `/obj/item/ammo_casing/energy/marksman` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A391 | `/obj/item/ammo_casing/energy/medical` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A392 | `/obj/item/ammo_casing/energy/medical/brute1` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A393 | `/obj/item/ammo_casing/energy/medical/brute1/safe` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A394 | `/obj/item/ammo_casing/energy/medical/brute2` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A395 | `/obj/item/ammo_casing/energy/medical/brute2/safe` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A396 | `/obj/item/ammo_casing/energy/medical/brute3` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A397 | `/obj/item/ammo_casing/energy/medical/brute3/safe` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A398 | `/obj/item/ammo_casing/energy/medical/burn1` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A399 | `/obj/item/ammo_casing/energy/medical/burn1/safe` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A400 | `/obj/item/ammo_casing/energy/medical/burn2` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A401 | `/obj/item/ammo_casing/energy/medical/burn2/safe` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A402 | `/obj/item/ammo_casing/energy/medical/burn3` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A403 | `/obj/item/ammo_casing/energy/medical/burn3/safe` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A404 | `/obj/item/ammo_casing/energy/medical/oxy2` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A405 | `/obj/item/ammo_casing/energy/medical/oxy3` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A406 | `/obj/item/ammo_casing/energy/medical/toxin1` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A407 | `/obj/item/ammo_casing/energy/medical/toxin2` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A408 | `/obj/item/ammo_casing/energy/medical/toxin3` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A409 | `/obj/item/ammo_casing/energy/medical/utility/bed` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A410 | `/obj/item/ammo_casing/energy/medical/utility/body_teleporter` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A411 | `/obj/item/ammo_casing/energy/medical/utility/clotting` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A412 | `/obj/item/ammo_casing/energy/medical/utility/gown` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A413 | `/obj/item/ammo_casing/energy/medical/utility/relocation` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A414 | `/obj/item/ammo_casing/energy/medical/utility/relocation/standard` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A415 | `/obj/item/ammo_casing/energy/medical/utility/salve` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A416 | `/obj/item/ammo_casing/energy/medical/utility/temperature` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A417 | `/obj/item/ammo_casing/energy/meteor` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A418 | `/obj/item/ammo_casing/energy/mindflayer` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A419 | `/obj/item/ammo_casing/energy/nanite` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A420 | `/obj/item/ammo_casing/energy/nanite/inferno` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A421 | `/obj/item/ammo_casing/energy/photon` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A422 | `/obj/item/ammo_casing/energy/plasma` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A423 | `/obj/item/ammo_casing/energy/plasma/adv` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A424 | `/obj/item/ammo_casing/energy/plasma/brg` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A425 | `/obj/item/ammo_casing/energy/radiation` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A426 | `/obj/item/ammo_casing/energy/radiation/weak` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A427 | `/obj/item/ammo_casing/energy/resonance` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A428 | `/obj/item/ammo_casing/energy/scatter` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A429 | `/obj/item/ammo_casing/energy/shrink` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A430 | `/obj/item/ammo_casing/energy/shrink/worse` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A431 | `/obj/item/ammo_casing/energy/snare` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A432 | `/obj/item/ammo_casing/energy/temp` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A433 | `/obj/item/ammo_casing/energy/temp/hot` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A434 | `/obj/item/ammo_casing/energy/tesla_cannon` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A435 | `/obj/item/ammo_casing/energy/wiremod_gun` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A436 | `/obj/item/ammo_casing/energy/wormhole` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A437 | `/obj/item/ammo_casing/energy/wormhole/orange` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A438 | `/obj/item/ammo_casing/energy/xray` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A439 | `/obj/item/ammo_casing/laser` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A440 | `/obj/item/ammo_casing/laser/ctf` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A441 | `/obj/item/ammo_casing/laser/ctf/deagle` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A442 | `/obj/item/ammo_casing/laser/ctf/marksman` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A443 | `/obj/item/ammo_casing/laser/ctf/marksman/blue` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A444 | `/obj/item/ammo_casing/laser/ctf/marksman/green` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A445 | `/obj/item/ammo_casing/laser/ctf/marksman/red` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A446 | `/obj/item/ammo_casing/laser/ctf/marksman/yellow` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A447 | `/obj/item/ammo_casing/laser/ctf/rifle` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A448 | `/obj/item/ammo_casing/laser/ctf/rifle/blue` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A449 | `/obj/item/ammo_casing/laser/ctf/rifle/green` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A450 | `/obj/item/ammo_casing/laser/ctf/rifle/red` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A451 | `/obj/item/ammo_casing/laser/ctf/rifle/yellow` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A452 | `/obj/item/ammo_casing/laser/ctf/shotgun` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A453 | `/obj/item/ammo_casing/laser/ctf/shotgun/blue` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A454 | `/obj/item/ammo_casing/laser/ctf/shotgun/green` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A455 | `/obj/item/ammo_casing/laser/ctf/shotgun/red` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A456 | `/obj/item/ammo_casing/laser/ctf/shotgun/yellow` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A457 | `/obj/item/ammo_casing/laser/marksman` | Casing | laser | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A458 | `/obj/item/ammo_casing/shotgun/scatterlaser` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `lshell-live` | #3F3F3F · Sprite body (proxy) | - |

### Explosive

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A459 | `/obj/item/ammo_box/a40mm` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | #200000 · Sprite body (proxy) | - |
| A460 | `/obj/item/ammo_box/advanced/s12gauge/frag12` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/frag12` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `frag12-full` | #121212 · Sprite body (proxy) | - |
| A461 | `/obj/item/ammo_box/c980grenade/explosive` | Ammo box | .980 Tydhouer | `/obj/item/ammo_casing/c980grenade/explosive` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `980box_explosive-full` | #88242D · Sprite variant pixels · vs `/obj/item/ammo_box/c980grenade` | - |
| A462 | `/obj/item/ammo_box/magazine/internal/cylinder/grenademulti` | Magazine | 40mm | `/obj/item/ammo_casing/a40mm` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A463 | `/obj/item/ammo_box/magazine/internal/grenadelauncher` | Magazine | 40mm | `/obj/item/ammo_casing/a40mm` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A464 | `/obj/item/ammo_box/magazine/internal/rocketlauncher` | Magazine | 84mm | `/obj/item/ammo_casing/rocket` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A465 | `/obj/item/ammo_box/magazine/internal/rocketlauncher/empty` | Magazine | 84mm | `/obj/item/ammo_casing/rocket` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A466 | `/obj/item/ammo_box/magazine/internal/shot/lake` | Magazine | 40mm | `/obj/item/ammo_casing/a40mm` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A467 | `/obj/item/ammo_box/rocket` | Ammo box | 84mm | `/obj/item/ammo_casing/rocket` | `icons/obj/weapons/guns/ammo.dmi` · `rocketbundle-3` | #5A694D · Sprite body (proxy) | - |
| A468 | `/obj/item/ammo_casing/a40mm` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | #0074B9 · Sprite body (proxy) | - |
| A469 | `/obj/item/ammo_casing/c980grenade/explosive` | Casing | .980 Tydhouer | - | `modular_~maverick/icons/obj/weapons/guns/ammo/carwo_he.dmi` · `980_he-live` | #C9C9D1 · Sprite body (proxy) | - |
| A470 | `/obj/item/ammo_casing/rocket` | Casing | 84mm | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A471 | `/obj/item/ammo_casing/rocket/reverse` | Casing | 84mm | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A472 | `/obj/item/ammo_casing/rocket/weak` | Casing | 84mm | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A473 | `/obj/item/ammo_casing/shotgun/frag12` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `heshell-live` | #252525 · Sprite body (proxy) | - |

### Flare

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A474 | `/obj/item/ammo_box/magazine/m38/flare` | Magazine | .38 | `/obj/item/ammo_casing/c38/flare` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #120006 · ammo_band_color | +38mag_ammo_band / #f60021 / - |
| A475 | `/obj/item/ammo_box/speedloader/c38/flare` | Speed loader | .38 | `/obj/item/ammo_casing/c38/flare` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #54000B · ammo_band_color | +38_ammo_band / #f60021 / - |
| A476 | `/obj/item/ammo_casing/c38/flare` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `sL-casing-live` | #3F3F3F · Sprite body (proxy) | - |
| A477 | `/obj/item/ammo_casing/energy/cybersun_small_launcher` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Flechette

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A478 | `/obj/item/ammo_box/advanced/s12gauge/donk` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/flechette/donk` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `donk-full` | #8B651D · Sprite variant pixels · vs `/obj/item/ammo_box/advanced/s12gauge` | - |
| A479 | `/obj/item/ammo_box/advanced/s12gauge/flechette` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/flechette` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `flechette-full` | #CAC000 · Sprite variant pixels · vs `/obj/item/ammo_box/advanced/s12gauge` | - |
| A480 | `/obj/item/ammo_box/magazine/internal/shot/single/musket` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/flechette/donk` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A481 | `/obj/item/ammo_box/magazine/m12g/donk` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/flechette/donk` | `icons/obj/weapons/guns/ammo.dmi` · `m12gd-8` | #D45030 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A482 | `/obj/item/ammo_box/magazine/m12g/flechette` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/flechette` | `icons/obj/weapons/guns/ammo.dmi` · `m12gfl-8` | #FFE28A · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A483 | `/obj/item/ammo_casing/shotgun/flechette` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `flechette-live` | #252525 · Sprite body (proxy) | - |
| A484 | `/obj/item/ammo_casing/shotgun/flechette/donk` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `flechette_donk-live` | #5B4213 · Sprite body (proxy) | - |
| A485 | `/obj/item/storage/box/syndie_kit/shotgun_surplus` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/flechette/donk` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `syndiebox` | - | - |

### Foam

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A486 | `/obj/item/ammo_box/foambox` | Ammo box | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/toy.dmi` · `foambox` | #187B06 · Sprite body (proxy) | - |
| A487 | `/obj/item/ammo_box/foambox/mini` | Ammo box | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/toy.dmi` · `foambox_mini` | #187B06 · Sprite body (proxy) | - |
| A488 | `/obj/item/ammo_box/foambox/riot` | Ammo box | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/toy.dmi` · `foambox_riot` | #661212 · Sprite variant pixels · vs `/obj/item/ammo_box/foambox` | - |
| A489 | `/obj/item/ammo_box/foambox/riot/mini` | Ammo box | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/toy.dmi` · `foambox_riot_mini` | #187B06 · Sprite body (proxy) | - |
| A490 | `/obj/item/ammo_box/magazine/internal/foamforce_implant` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A491 | `/obj/item/ammo_box/magazine/internal/shot/toy` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A492 | `/obj/item/ammo_box/magazine/internal/shot/toy/crossbow` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A493 | `/obj/item/ammo_box/magazine/internal/shot/toy/crossbow/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A494 | `/obj/item/ammo_box/magazine/internal/shot/toy/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A495 | `/obj/item/ammo_box/magazine/toy` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A496 | `/obj/item/ammo_box/magazine/toy/m762` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #2B3D27 · Sprite body (proxy) | - |
| A497 | `/obj/item/ammo_box/magazine/toy/m762/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #2B3D27 · Sprite body (proxy) | - |
| A498 | `/obj/item/ammo_box/magazine/toy/pistol` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #22282B · Sprite body (proxy) | - |
| A499 | `/obj/item/ammo_box/magazine/toy/pistol/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #22282B · Sprite body (proxy) | - |
| A500 | `/obj/item/ammo_box/magazine/toy/smg` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | #584F4F · Sprite body (proxy) | - |
| A501 | `/obj/item/ammo_box/magazine/toy/smg/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | #584F4F · Sprite body (proxy) | - |
| A502 | `/obj/item/ammo_box/magazine/toy/smgm45` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-toy-base` | - | - |
| A503 | `/obj/item/ammo_box/magazine/toy/smgm45/riot` | Magazine | foam force | `/obj/item/ammo_casing/foam_dart/riot` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-riot-base` | - | - |
| A504 | `/obj/item/ammo_casing/foam_dart` | Casing | foam force | - | `icons/obj/weapons/guns/toy.dmi` · `?` | - | - |
| A505 | `/obj/item/ammo_casing/foam_dart/riot` | Casing | foam force | - | `icons/obj/weapons/guns/toy.dmi` · `?` | - | - |

### Hollow point

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A506 | `/obj/item/ammo_box/c10mm/hp` | Ammo box | 10mm | `/obj/item/ammo_casing/c10mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | #9F0F0F · Sprite body (proxy) | - |
| A507 | `/obj/item/ammo_box/c585trappiste/hollowpoint` | Ammo box | .585 Trappiste | `/obj/item/ammo_casing/c585trappiste/hollowpoint` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585box_shrapnel-full` | #7A0BB7 · Sprite variant pixels · vs `/obj/item/ammo_box/c585trappiste` | - |
| A508 | `/obj/item/ammo_box/c9mm/hp` | Ammo box | 9mm | `/obj/item/ammo_casing/c9mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | #1A7D0F · Sprite body (proxy) | - |
| A509 | `/obj/item/ammo_box/magazine/m10mm/hp` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #E78A00 · ammo_band_color | +9x19ab / #ff9900 / - |
| A510 | `/obj/item/ammo_box/magazine/m38/dumdum` | Magazine | .38 | `/obj/item/ammo_casing/c38/dumdum` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #131700 · ammo_band_color | +38mag_ammo_band / #ffe601 / - |
| A511 | `/obj/item/ammo_box/magazine/m7mm/hollow` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/hollow` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #E78A00 · ammo_band_color | +a7mmab / #ff9900 / - |
| A512 | `/obj/item/ammo_box/magazine/m9mm/hp` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/hp` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-12` | ammo_band_color | +9x19ab / #ff9900 / - |
| A513 | `/obj/item/ammo_box/magazine/m9mm/stendo/hp` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/hp` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `g18_hp-full` | #DEB63D · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m9mm/stendo` | +9x19ab / - / - |
| A514 | `/obj/item/ammo_box/magazine/m9mm_aps/hp` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `9mmaps-15` | #E78A00 · ammo_band_color | +9mmapsab / #ff9900 / - |
| A515 | `/obj/item/ammo_box/magazine/smgm45/hp` | Magazine | .45 | `/obj/item/ammo_casing/c45/hp` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | #E78A00 · ammo_band_color | +c20rab / #ff9900 / - |
| A516 | `/obj/item/ammo_box/speedloader/c38/dumdum` | Speed loader | .38 | `/obj/item/ammo_casing/c38/dumdum` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #584F00 · ammo_band_color | +38_ammo_band / #ffe601 / - |
| A517 | `/obj/item/ammo_casing/c10mm/hp` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A518 | `/obj/item/ammo_casing/c38/dumdum` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A519 | `/obj/item/ammo_casing/c45/hp` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A520 | `/obj/item/ammo_casing/c585trappiste/hollowpoint` | Casing | .585 Trappiste | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/ammo.dmi` · `585trappiste_shrapnel-live` | #7A0BB7 · Sprite variant pixels · vs `/obj/item/ammo_casing/c585trappiste` | - |
| A521 | `/obj/item/ammo_casing/c9mm/hp` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A522 | `/obj/item/ammo_casing/m7mm/hollow` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | #916B24 · Sprite body (proxy) | - |
| A523 | `/obj/item/ammo_box/c10mm/speedloader/hp (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/hp` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #4C003C · ammo_band_color (earlier full art) | +38_ammo_band / #df00ae / - |
| A524 | `/obj/item/ammo_casing/c10mm/hp (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Homing

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A525 | `/obj/item/ammo_box/speedloader/c357/heartseeker` | Speed loader | .357 | `/obj/item/ammo_casing/c357/heartseeker` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | #3A0A0A · ammo_band_color | +357_ammo_band / #a91e1e / - |
| A526 | `/obj/item/ammo_casing/a357/heartseeker` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |
| A527 | `/obj/item/ammo_casing/c357/heartseeker` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### IHDF

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A528 | `/obj/item/ammo_box/c10mm/speedloader/ihdf (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/ihdf` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #15102C · ammo_band_color (earlier full art) | +38_ammo_band / #3d3181 / - |
| A529 | `/obj/item/ammo_casing/c10mm/ihdf (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Incendiary

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A530 | `/obj/item/ammo_box/a40mm/incendiary` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm/incendiary` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | #200000 · Sprite body (proxy) | - |
| A531 | `/obj/item/ammo_box/advanced/s12gauge/dragonsbreath` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/dragonsbreath` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `dragonsbreath-full` | #34383D · Sprite body (proxy) | - |
| A532 | `/obj/item/ammo_box/advanced/s12gauge/incendiary` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/incendiary` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `incendiary-full` | #FD9B38 · Sprite body (proxy) | - |
| A533 | `/obj/item/ammo_box/advanced/s12gauge/precision_incendiary` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/incendiary/no_trail` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `precision_incendiary-full` | #FD9B38 · Sprite body (proxy) | - |
| A534 | `/obj/item/ammo_box/c10mm/fire` | Ammo box | 10mm | `/obj/item/ammo_casing/c10mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | #9F0F0F · Sprite body (proxy) | - |
| A535 | `/obj/item/ammo_box/c34/fire` | Ammo box | c34acp | `/obj/item/ammo_casing/c34_incendiary` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_34` | #460F7D · Sprite body (proxy) | - |
| A536 | `/obj/item/ammo_box/c40sol/incendiary` | Ammo box | .40 Sol Long | `/obj/item/ammo_casing/c40sol/incendiary` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40box_flame-full` | #D15B1B · Sprite variant pixels · vs `/obj/item/ammo_box/c40sol` | - |
| A537 | `/obj/item/ammo_box/c9mm/fire` | Ammo box | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | #1A7D0F · Sprite body (proxy) | - |
| A538 | `/obj/item/ammo_box/magazine/internal/shot/tube/fire` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/incendiary/no_trail` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A539 | `/obj/item/ammo_box/magazine/m10mm/fire` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #DD001C · ammo_band_color | +9x19ab / #f4001f / - |
| A540 | `/obj/item/ammo_box/magazine/m12g/dragon` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/dragonsbreath` | `icons/obj/weapons/guns/ammo.dmi` · `m12gf-8` | #DD2D00 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A541 | `/obj/item/ammo_box/magazine/m38/hotshot` | Magazine | .38 | `/obj/item/ammo_casing/c38/hotshot` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #130C00 · ammo_band_color | +38mag_ammo_band / #ff7b00 / - |
| A542 | `/obj/item/ammo_box/magazine/m7mm/incen` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/incen` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #DD001C · ammo_band_color | +a7mmab / #f4001f / - |
| A543 | `/obj/item/ammo_box/magazine/m9mm/fire` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-12` | ammo_band_color | +9x19ab / #f4001f / - |
| A544 | `/obj/item/ammo_box/magazine/m9mm/stendo/fire` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `g18_r-full` | #B02800 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m9mm/stendo` | +9x19ab / - / - |
| A545 | `/obj/item/ammo_box/magazine/m9mm_aps/fire` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `9mmaps-15` | #DD001C · ammo_band_color | +9mmapsab / #f4001f / - |
| A546 | `/obj/item/ammo_box/magazine/smgm45/incen` | Magazine | .45 | `/obj/item/ammo_casing/c45/inc` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | #DD001C · ammo_band_color | +c20rab / #f4001f / - |
| A547 | `/obj/item/ammo_box/magazine/smgm9mm/fire` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | #584F4F · Sprite body (proxy) | - / #f4001f / - |
| A548 | `/obj/item/ammo_box/magazine/sniper_rounds/incendiary` | Magazine | .50BMG | `/obj/item/ammo_casing/p50/incendiary` | `icons/obj/weapons/guns/ammo.dmi` · `incendiary-ammo` | #582A1F · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/sniper_rounds` | - |
| A549 | `/obj/item/ammo_box/magazine/wt550m9/wtic` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm/inc` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #DD001C · ammo_band_color | +46x30mmab / #f4001f / - |
| A550 | `/obj/item/ammo_box/speedloader/c38/hotshot` | Speed loader | .38 | `/obj/item/ammo_casing/c38/hotshot` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #582A00 · ammo_band_color | +38_ammo_band / #ff7b00 / - |
| A551 | `/obj/item/ammo_casing/a40mm/incendiary` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | #0074B9 · Sprite body (proxy) | - |
| A552 | `/obj/item/ammo_casing/c10mm/fire` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A553 | `/obj/item/ammo_casing/c34_incendiary` | Casing | c34acp | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A554 | `/obj/item/ammo_casing/c38/hotshot` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A555 | `/obj/item/ammo_casing/c40sol/incendiary` | Casing | .40 Sol Long | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40sol_flame-live` | #D15B1B · Sprite variant pixels · vs `/obj/item/ammo_casing/c40sol` | - |
| A556 | `/obj/item/ammo_casing/c45/inc` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A557 | `/obj/item/ammo_casing/c46x30mm/inc` | Casing | 4.6x30mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A558 | `/obj/item/ammo_casing/c9mm/fire` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A559 | `/obj/item/ammo_casing/energy/cybersun_small_hellfire` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A560 | `/obj/item/ammo_casing/energy/laser/hellfire` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A561 | `/obj/item/ammo_casing/junk/incendiary` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A562 | `/obj/item/ammo_casing/m7mm/incen` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | #916B24 · Sprite body (proxy) | - |
| A563 | `/obj/item/ammo_casing/p50/incendiary` | Casing | .50BMG | - | `icons/obj/weapons/guns/ammo.dmi` · `.50-live` | #916B24 · Sprite body (proxy) | - |
| A564 | `/obj/item/ammo_casing/shotgun/dragonsbreath` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `ishell2-live` | #FF850B · Sprite body (proxy) | - |
| A565 | `/obj/item/ammo_casing/shotgun/incendiary` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `ishell-live` | #FF850B · Sprite body (proxy) | - |
| A566 | `/obj/item/ammo_casing/shotgun/incendiary/no_trail` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `ishell-live` | #FF850B · Sprite body (proxy) | - |
| A567 | `/obj/item/ammo_casing/shrapnel_exploder/phosphor` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A568 | `/obj/item/ammo_box/c10mm/speedloader/fire (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/fire` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #430A08 · ammo_band_color (earlier full art) | +38_ammo_band / #c41d1a / - |
| A569 | `/obj/item/ammo_casing/c10mm/fire (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Ion

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A570 | `/obj/item/ammo_box/advanced/s12gauge/ion` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/ion` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `ion-full` | #1F3A4B · Sprite body (proxy) | - |
| A571 | `/obj/item/ammo_casing/energy/ion` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A572 | `/obj/item/ammo_casing/energy/ion/hos` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A573 | `/obj/item/ammo_casing/shotgun/ion` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `ionshell-live` | #1F3A4B · Sprite body (proxy) | - |

### Lethal

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A574 | `/obj/item/ammo_box/c10mm` | Ammo box | 10mm | `/obj/item/ammo_casing/c10mm` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | #9F0F0F · Sprite body (proxy) | - |
| A575 | `/obj/item/ammo_box/c38` | Ammo box | .38 | `/obj/item/ammo_casing/c38` | `modular_~maverick/icons/obj/weapons/guns/ammo.dmi` · `38box` | #1FA724 · Sprite body (proxy) | - |
| A576 | `/obj/item/ammo_box/c45` | Ammo box | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `45box` | #1E5DD6 · Sprite body (proxy) | - |
| A577 | `/obj/item/ammo_box/c46x30mm` | Ammo box | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm` | `modular_skyrat/modules/company_imports/icons/ammo.dmi` · `ammo_46` | #0F7D77 · Sprite body (proxy) | - |
| A578 | `/obj/item/ammo_box/c9mm` | Ammo box | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `9mmbox` | #1A7D0F · Sprite body (proxy) | - |
| A579 | `/obj/item/ammo_box/magazine/internal/cylinder` | Magazine | .357 | `/obj/item/ammo_casing/c357` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A580 | `/obj/item/ammo_box/magazine/internal/cylinder/defender38` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A581 | `/obj/item/ammo_box/magazine/internal/cylinder/handcrafted_single_action` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A582 | `/obj/item/ammo_box/magazine/internal/cylinder/rev38` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A583 | `/obj/item/ammo_box/magazine/internal/cylinder/rev762` | Magazine | n762 | `/obj/item/ammo_casing/n762` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A584 | `/obj/item/ammo_box/magazine/internal/cylinder/rus357` | Magazine | .357 | `/obj/item/ammo_casing/c357` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A585 | `/obj/item/ammo_box/magazine/internal/doorhickey` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A586 | `/obj/item/ammo_box/magazine/m10mm` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm` | `icons/obj/weapons/guns/ammo.dmi` · `9x19p-full` | #22282B · Sprite body (proxy) | +9x19ab / - / - |
| A587 | `/obj/item/ammo_box/magazine/m38` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #0D0C19 · Sprite body (proxy) | +38mag_ammo_band / - / - |
| A588 | `/obj/item/ammo_box/magazine/m38/empty` | Magazine | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #0D0C19 · Sprite body (proxy) | +38mag_ammo_band / - / - |
| A589 | `/obj/item/ammo_box/magazine/m45` | Magazine | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `45-8` | #949494 · Sprite body (proxy) | - |
| A590 | `/obj/item/ammo_box/magazine/m9mm` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `9x19p-12` | #555963 · Sprite body (proxy) | +9x19ab / - / - |
| A591 | `/obj/item/ammo_box/magazine/m9mm/stendo` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `modular_skyrat/modules/aesthetics/guns/icons/magazine.dmi` · `g18-full` | #565C71 · Sprite body (proxy) | +9x19ab / - / - |
| A592 | `/obj/item/ammo_box/magazine/m9mm_aps` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `9mmaps-15` | #3F3F3F · Sprite body (proxy) | +9mmapsab / - / - |
| A593 | `/obj/item/ammo_box/magazine/napad` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `napad_mag-full` | #585858 · Sprite body (proxy) | - |
| A594 | `/obj/item/ammo_box/magazine/napad/spawns_empty` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `napad_mag-full` | #585858 · Sprite body (proxy) | - |
| A595 | `/obj/item/ammo_box/magazine/smgm45` | Magazine | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | #3F3F3F · Sprite body (proxy) | +c20rab / - / - |
| A596 | `/obj/item/ammo_box/magazine/smgm45/empty` | Magazine | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `c20r45-24` | #3F3F3F · Sprite body (proxy) | +c20rab / - / - |
| A597 | `/obj/item/ammo_box/magazine/smgm9mm` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `smg9mm-full` | #584F4F · Sprite body (proxy) | - |
| A598 | `/obj/item/ammo_box/magazine/tommygunm45` | Magazine | .45 | `/obj/item/ammo_casing/c45` | `icons/obj/weapons/guns/ammo.dmi` · `drum45` | #393939 · Sprite body (proxy) | - |
| A599 | `/obj/item/ammo_box/magazine/uzim9mm` | Magazine | 9mm | `/obj/item/ammo_casing/c9mm` | `icons/obj/weapons/guns/ammo.dmi` · `uzi9mm-32` | #2F3235 · Sprite body (proxy) | - |
| A600 | `/obj/item/ammo_box/magazine/wt550m9` | Magazine | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm` | `icons/obj/weapons/guns/ammo.dmi` · `46x30mmt-20` | #111111 · Sprite body (proxy) | +46x30mmab / - / - |
| A601 | `/obj/item/ammo_box/n762` | Ammo box | n762 | `/obj/item/ammo_casing/n762` | `icons/obj/weapons/guns/ammo.dmi` · `10mmbox` | #9F0F0F · Sprite body (proxy) | - |
| A602 | `/obj/item/ammo_box/speedloader/c357` | Speed loader | .357 | `/obj/item/ammo_casing/c357` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | #252525 · Sprite body (proxy) | +357_ammo_band / - / - |
| A603 | `/obj/item/ammo_box/speedloader/c38` | Speed loader | .38 | `/obj/item/ammo_casing/c38` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #252525 · Sprite body (proxy) | +38_ammo_band / - / - |
| A604 | `/obj/item/ammo_casing/c10mm` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A605 | `/obj/item/ammo_casing/c357` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A606 | `/obj/item/ammo_casing/c38` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A607 | `/obj/item/ammo_casing/c45` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A608 | `/obj/item/ammo_casing/c46x30mm` | Casing | 4.6x30mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A609 | `/obj/item/ammo_casing/c9mm` | Casing | 9mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A610 | `/obj/item/ammo_casing/n762` | Casing | n762 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A611 | `/obj/item/storage/toolbox/ammobox/wt550m9` | Ammo box | 4.6x30mm | `/obj/item/ammo_casing/c46x30mm` | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A612 | `/obj/item/ammo_box/c10mm/speedloader (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #4C211E · ammo_band_color (earlier full art) | +38_ammo_band / #dd6057 / - |
| A613 | `/obj/item/ammo_casing/c10mm (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Match

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A614 | `/obj/item/ammo_box/c40sol/pierce` | Ammo box | .40 Sol Long | `/obj/item/ammo_casing/c40sol/pierce` | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40box_pierce-full` | #DCA01B · Sprite variant pixels · vs `/obj/item/ammo_box/c40sol` | - |
| A615 | `/obj/item/ammo_box/magazine/m38/match` | Magazine | .38 | `/obj/item/ammo_casing/c38/match` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #110409 · ammo_band_color | +38mag_ammo_band / #ff0000a8 / - |
| A616 | `/obj/item/ammo_box/magazine/m7mm/match` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/match` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #B22414 · ammo_band_color | +a7mmab / #ff0000a8 / - |
| A617 | `/obj/item/ammo_box/speedloader/c357/match` | Speed loader | .357 | `/obj/item/ammo_casing/c357/match` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | #292C2F · ammo_band_color | +357_ammo_band / #77828a / - |
| A618 | `/obj/item/ammo_box/speedloader/c38/match` | Speed loader | .38 | `/obj/item/ammo_casing/c38/match` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #470D0D · ammo_band_color | +38_ammo_band / #ff0000a8 / - |
| A619 | `/obj/item/ammo_casing/a357/match` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |
| A620 | `/obj/item/ammo_casing/c357/match` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A621 | `/obj/item/ammo_casing/c38/match` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A622 | `/obj/item/ammo_casing/c40sol/pierce` | Casing | .40 Sol Long | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/ammo.dmi` · `40sol_pierce-live` | #DCA01B · Sprite variant pixels · vs `/obj/item/ammo_casing/c40sol` | - |
| A623 | `/obj/item/ammo_casing/m7mm/match` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | #916B24 · Sprite body (proxy) | - |

### Phasic

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A624 | `/obj/item/ammo_box/magazine/internal/boltaction/phasic` | Magazine | .310 strilka | `/obj/item/ammo_casing/strilka310/phasic` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A625 | `/obj/item/ammo_box/magazine/m223/phasic` | Magazine | a223 | `/obj/item/ammo_casing/a223/phasic` | `icons/obj/weapons/guns/ammo.dmi` · `.223-full` | #8C8C8C · Sprite body (proxy) | +.223ab / - / - |
| A626 | `/obj/item/ammo_box/speedloader/c357/phasic` | Speed loader | .357 | `/obj/item/ammo_casing/c357/phasic` | `icons/obj/weapons/guns/ammo.dmi` · `357-7` | #241424 · ammo_band_color | +357_ammo_band / #693a6a / - |
| A627 | `/obj/item/ammo_box/speedloader/strilka310/phasic` | Speed loader | .310 strilka | `/obj/item/ammo_casing/strilka310/phasic` | `icons/obj/weapons/guns/ammo.dmi` · `310_strip-5` | #591A2A · Sprite body (proxy) | - |
| A628 | `/obj/item/ammo_casing/a223/phasic` | Casing | a223 | - | `icons/obj/weapons/guns/ammo.dmi` · `223-casing-live` | #916B24 · Sprite body (proxy) | - |
| A629 | `/obj/item/ammo_casing/a357/phasic` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |
| A630 | `/obj/item/ammo_casing/c357/phasic` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A631 | `/obj/item/ammo_casing/junk/phasic` | Casing | junk | - | `icons/obj/weapons/guns/ammo.dmi` · `improvshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A632 | `/obj/item/ammo_casing/strilka310/phasic` | Casing | .310 strilka | - | `icons/obj/weapons/guns/ammo.dmi` · `310-casing-live` | #591A2A · Sprite body (proxy) | - |

### Rubber

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A633 | `/obj/item/ammo_box/a40mm/rubber` | Ammo box | 40mm | `/obj/item/ammo_casing/a40mm/rubber` | `icons/obj/weapons/guns/ammo.dmi` · `40mm-4` | #200000 · Sprite body (proxy) | - |
| A634 | `/obj/item/ammo_box/advanced/s12gauge/rubber` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `rubber-full` | #FEB2FE · Sprite body (proxy) | - |
| A635 | `/obj/item/ammo_box/magazine/internal/shot/com` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A636 | `/obj/item/ammo_box/magazine/internal/shot/com/compact` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A637 | `/obj/item/ammo_box/magazine/internal/shot/riot` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A638 | `/obj/item/ammo_box/magazine/internal/shot/tube` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A639 | `/obj/item/ammo_box/magazine/m38/match/bouncy` | Magazine | .38 | `/obj/item/ammo_casing/c38/match/bouncy` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #04041A · ammo_band_color | +38mag_ammo_band / #3d3181 / - |
| A640 | `/obj/item/ammo_box/magazine/m7mm/bouncy` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/bouncy` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #B22414 · ammo_band_color | +a7mmab / #ff0000a8 / - |
| A641 | `/obj/item/ammo_box/magazine/m7mm/bouncy/hicap` | Magazine | a7mm | `/obj/item/ammo_casing/m7mm/bouncy` | `icons/obj/weapons/guns/ammo.dmi` · `a7mm-50` | #B22414 · ammo_band_color | +a7mmab / #ff0000a8 / - |
| A642 | `/obj/item/ammo_box/speedloader/c38/match/bouncy` | Speed loader | .38 | `/obj/item/ammo_casing/c38/match/bouncy` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #15102C · ammo_band_color | +38_ammo_band / #3d3181 / - |
| A643 | `/obj/item/ammo_casing/a40mm/rubber` | Casing | 40mm | - | `icons/obj/weapons/guns/ammo.dmi` · `40mmHE-live` | #0074B9 · Sprite body (proxy) | - |
| A644 | `/obj/item/ammo_casing/c38/match/bouncy` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A645 | `/obj/item/ammo_casing/m7mm/bouncy` | Casing | a7mm | - | `icons/obj/weapons/guns/ammo.dmi` · `762-casing-live` | #916B24 · Sprite body (proxy) | - |
| A646 | `/obj/item/ammo_casing/shotgun/rubbershot` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `rshell-live` | #FEB2FE · Sprite body (proxy) | - |
| A647 | `/obj/item/storage/box/rubbershot` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/rubbershot` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |
| A648 | `/obj/item/ammo_box/c10mm/speedloader/rubber (historical)` | Speed loader | 10mm | `/obj/item/ammo_casing/c10mm/rubber` | `icons/obj/weapons/guns/ammo.dmi` · `38-6` | #080C43 · ammo_band_color (earlier full art) | +38_ammo_band / #1824c5 / - |
| A649 | `/obj/item/ammo_box/magazine/internal/cylinder/nt_sec (historical)` | Magazine | 10mm | `/obj/item/ammo_casing/c10mm/rubber` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A650 | `/obj/item/ammo_casing/c10mm/rubber (historical)` | Casing | 10mm | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Slug

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A651 | `/obj/item/ammo_box/advanced/s12gauge` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `slug-full` | #FFFFFF · Sprite body (proxy) | - |
| A652 | `/obj/item/ammo_box/advanced/s12gauge/breaching` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/breacher` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `breacher-full` | #1F5FC8 · Sprite body (proxy) | - |
| A653 | `/obj/item/ammo_box/advanced/s12gauge/executioner` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/executioner` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `executioner-full` | #121212 · Sprite body (proxy) | - |
| A654 | `/obj/item/ammo_box/advanced/s12gauge/frangible` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/frangible` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `fslug-full` | #7A8696 · Sprite body (proxy) | - |
| A655 | `/obj/item/ammo_box/advanced/s12gauge/generic` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun` | `modular_zubbers/icons/obj/weapons/guns/shotgun_shell_box_gags.dmi` · `n-full` | - | - |
| A656 | `/obj/item/ammo_box/advanced/s12gauge/hunter` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/hunter` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `hunter-full` | #259500 · Sprite body (proxy) | - |
| A657 | `/obj/item/ammo_box/advanced/s12gauge/meteor` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/meteorslug` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `meteor-full` | #2F3946 · Sprite body (proxy) | - |
| A658 | `/obj/item/ammo_box/advanced/s12gauge/milspec` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/milspec` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `milspec-full` | #6B7445 · Sprite body (proxy) | - |
| A659 | `/obj/item/ammo_box/advanced/s12gauge/pulse` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/pulseslug` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `pulse-full` | #3F3F3F · Sprite body (proxy) | - |
| A660 | `/obj/item/ammo_box/advanced/s12gauge/pulverizer` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/pulverizer` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `pulverizer-full` | #4A4A4A · Sprite body (proxy) | - |
| A661 | `/obj/item/ammo_box/magazine/internal/cylinder/rev12ga` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A662 | `/obj/item/ammo_box/magazine/internal/shot/dual/breacherslug` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/breacher` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A663 | `/obj/item/ammo_box/magazine/internal/shot/dual/slugs` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A664 | `/obj/item/ammo_box/magazine/internal/shot/tube/slug` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A665 | `/obj/item/ammo_box/magazine/m12g/empty` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun` | `icons/obj/weapons/guns/ammo.dmi` · `m12gb-8` | #262529 · Sprite body (proxy) | - |
| A666 | `/obj/item/ammo_box/magazine/m12g/meteor` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/meteorslug` | `icons/obj/weapons/guns/ammo.dmi` · `m12gbc-8` | #462300 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A667 | `/obj/item/ammo_box/magazine/m12g/slug` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/milspec` | `icons/obj/weapons/guns/ammo.dmi` · `m12gsl-8` | #D9D9D9 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A668 | `/obj/item/ammo_casing/shotgun` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `blshell-live` | #FFFFFF · Sprite body (proxy) | - |
| A669 | `/obj/item/ammo_casing/shotgun/breacher` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `breacher-live` | #206EEF · Sprite body (proxy) | - |
| A670 | `/obj/item/ammo_casing/shotgun/executioner` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `stunshell-live` | #FFFF0B · Sprite body (proxy) | - |
| A671 | `/obj/item/ammo_casing/shotgun/frangible` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `breacher-live` | #206EEF · Sprite body (proxy) | - |
| A672 | `/obj/item/ammo_casing/shotgun/hunter` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `huntershell-live` | #F4001F · Sprite body (proxy) | - |
| A673 | `/obj/item/ammo_casing/shotgun/meteorslug` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `mshell-live` | #1F3A4B · Sprite body (proxy) | - |
| A674 | `/obj/item/ammo_casing/shotgun/milspec` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `blshell-live` | #FFFFFF · Sprite body (proxy) | - |
| A675 | `/obj/item/ammo_casing/shotgun/pulseslug` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `pshell-live` | #3F3F3F · Sprite body (proxy) | - |
| A676 | `/obj/item/ammo_casing/shotgun/pulverizer` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `stunshell-live` | #FFFF0B · Sprite body (proxy) | - |
| A677 | `/obj/item/storage/box/breacherslug` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/breacher` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |
| A678 | `/obj/item/storage/box/slugs` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `secbox_xl` | - | - |

### Spent

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A679 | `/obj/item/ammo_box/advanced/s12gauge/spent_buckshot` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/buckshot/spent` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `spent_buckshot-full` | #9C7A4C · Sprite body (proxy) | - |
| A680 | `/obj/item/ammo_casing/c357/spent` | Casing | .357 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |
| A681 | `/obj/item/ammo_casing/c38/c32/spent` | Casing | .32 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |
| A682 | `/obj/item/ammo_casing/c45/spent` | Casing | .45 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |
| A683 | `/obj/item/ammo_casing/shotgun/buckshot/spent` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `gshell` | #252525 · Sprite variant pixels · vs `/obj/item/ammo_casing/shotgun/buckshot` | - |
| A684 | `/obj/item/ammo_casing/spent` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |

### Stun

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A685 | `/obj/item/ammo_box/advanced/s12gauge/taser` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/stunslug` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `taser-full` | #E3C21A · Sprite body (proxy) | - |
| A686 | `/obj/item/ammo_box/magazine/m12g/stun` | Magazine | shotgun | `/obj/item/ammo_casing/shotgun/stunslug` | `icons/obj/weapons/guns/ammo.dmi` · `m12gs-8` | #FFCC00 · Sprite variant pixels · vs `/obj/item/ammo_box/magazine/m12g` | - |
| A687 | `/obj/item/ammo_casing/arrow/taser` | Casing | arrow | - | `modular_zubbers/icons/obj/weapons/guns/arrows.dmi` · `?` | - | - |
| A688 | `/obj/item/ammo_casing/shotgun/stunslug` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `stunshell-live` | #FFFF0B · Sprite body (proxy) | - |

### Tracking

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A689 | `/obj/item/ammo_box/magazine/m38/trac` | Magazine | .38 | `/obj/item/ammo_casing/c38/trac` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #0E012C · ammo_band_color | +38mag_ammo_band / #bd0ed4 / - |
| A690 | `/obj/item/ammo_box/speedloader/c38/trac` | Speed loader | .38 | `/obj/item/ammo_casing/c38/trac` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #410449 · ammo_band_color | +38_ammo_band / #bd0ed4 / - |
| A691 | `/obj/item/ammo_casing/c38/trac` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### True Strike

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A692 | `/obj/item/ammo_box/magazine/m38/true` | Magazine | .38 | `/obj/item/ammo_casing/c38/match/true` | `icons/obj/weapons/guns/ammo.dmi` · `38mag-ammo` | #13002E · ammo_band_color | +38mag_ammo_band / #ff05de / - |
| A693 | `/obj/item/ammo_box/speedloader/c38/true` | Speed loader | .38 | `/obj/item/ammo_casing/c38/match/true` | `icons/obj/weapons/guns/ammo.dmi` · `38-base` | #58014C · ammo_band_color | +38_ammo_band / #ff05de / - |
| A694 | `/obj/item/ammo_casing/c38/match/true` | Casing | .38 | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |

### Unclassified

| ID | Type | Form | Calibre | Default round | DMI and full/live state | Hex / source | Full band / tint / empty band |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A695 | `/obj/item/ammo_box` | Ammo box | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A696 | `/obj/item/ammo_box/advanced` | Ammo box | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A697 | `/obj/item/ammo_box/advanced/s12gauge/techshell` | Shell box | shotgun | `/obj/item/ammo_casing/shotgun/techshell` | `modular_skyrat/modules/shotgunrebalance/icons/shotbox.dmi` · `techshell-full` | #4A4F5C · Sprite body (proxy) | - |
| A698 | `/obj/item/ammo_box/magazine` | Magazine | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A699 | `/obj/item/ammo_box/magazine/internal` | Magazine | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A700 | `/obj/item/ammo_box/magazine/internal/hook` | Magazine | hook | `/obj/item/ammo_casing/magic/hook` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A701 | `/obj/item/ammo_box/magazine/recharge/plasma_battery` | Magazine | laser | - | `modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/szot_dynamica/ammo.dmi` · `?` | - | - |
| A702 | `/obj/item/ammo_box/speedloader` | Speed loader | - | `/obj/item/ammo_casing` | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A703 | `/obj/item/ammo_casing` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |
| A704 | `/obj/item/ammo_casing/a357` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing` | #B68F0E · Sprite body (proxy) | - |
| A705 | `/obj/item/ammo_casing/bullsquid` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A706 | `/obj/item/ammo_casing/energy` | Casing | energy | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A707 | `/obj/item/ammo_casing/glockroach` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A708 | `/obj/item/ammo_casing/hivebot` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A709 | `/obj/item/ammo_casing/magic` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A710 | `/obj/item/ammo_casing/magic/animate` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A711 | `/obj/item/ammo_casing/magic/antag` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A712 | `/obj/item/ammo_casing/magic/antag/cult` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A713 | `/obj/item/ammo_casing/magic/antag/heretic` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A714 | `/obj/item/ammo_casing/magic/antimagic` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A715 | `/obj/item/ammo_casing/magic/arcane_barrage` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A716 | `/obj/item/ammo_casing/magic/arcane_barrage/blood` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A717 | `/obj/item/ammo_casing/magic/babel` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A718 | `/obj/item/ammo_casing/magic/bald` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A719 | `/obj/item/ammo_casing/magic/bloodchill` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A720 | `/obj/item/ammo_casing/magic/booze` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A721 | `/obj/item/ammo_casing/magic/bounty` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A722 | `/obj/item/ammo_casing/magic/change` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A723 | `/obj/item/ammo_casing/magic/chaos` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A724 | `/obj/item/ammo_casing/magic/death` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A725 | `/obj/item/ammo_casing/magic/door` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A726 | `/obj/item/ammo_casing/magic/fireball` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A727 | `/obj/item/ammo_casing/magic/flying` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A728 | `/obj/item/ammo_casing/magic/freeze` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A729 | `/obj/item/ammo_casing/magic/hallucination` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A730 | `/obj/item/ammo_casing/magic/heal` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A731 | `/obj/item/ammo_casing/magic/hook` | Casing | hook | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A732 | `/obj/item/ammo_casing/magic/hook/bounty` | Casing | hook | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A733 | `/obj/item/ammo_casing/magic/hook/contractor` | Casing | hook | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A734 | `/obj/item/ammo_casing/magic/levitate` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A735 | `/obj/item/ammo_casing/magic/locker` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A736 | `/obj/item/ammo_casing/magic/midas_round` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A737 | `/obj/item/ammo_casing/magic/necropotence` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A738 | `/obj/item/ammo_casing/magic/nothing` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A739 | `/obj/item/ammo_casing/magic/pax` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A740 | `/obj/item/ammo_casing/magic/pizza` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A741 | `/obj/item/ammo_casing/magic/plague` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A742 | `/obj/item/ammo_casing/magic/prank` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A743 | `/obj/item/ammo_casing/magic/rebellion` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A744 | `/obj/item/ammo_casing/magic/repulse` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A745 | `/obj/item/ammo_casing/magic/safety` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A746 | `/obj/item/ammo_casing/magic/shrink` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A747 | `/obj/item/ammo_casing/magic/shrink/wand` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A748 | `/obj/item/ammo_casing/magic/spellblade` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A749 | `/obj/item/ammo_casing/magic/swap` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A750 | `/obj/item/ammo_casing/magic/teleport` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A751 | `/obj/item/ammo_casing/magic/tentacle` | Casing | tentacle | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A752 | `/obj/item/ammo_casing/magic/tentacle_staff` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A753 | `/obj/item/ammo_casing/magic/wipe` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A754 | `/obj/item/ammo_casing/magic/zap` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A755 | `/obj/item/ammo_casing/shotgun/techshell` | Casing | shotgun | - | `modular_skyrat/modules/shotgunrebalance/icons/shotshells.dmi` · `cshell` | #D4A9FF · Sprite body (proxy) | - |
| A756 | `/obj/item/ammo_casing/smart` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `?` | - | - |
| A757 | `/obj/item/ammo_casing/xenospit` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A758 | `/obj/item/ammo_casing/xenospit/spread/lethal` | Casing | - | - | `icons/obj/weapons/guns/ammo.dmi` · `s-casing-live` | #995E41 · Sprite tip (shared) | - |
| A759 | `/obj/item/storage/box/ammo_box` | Ammo box | - | - | `modular_skyrat/modules/microfusion/icons/microfusion_cells.dmi` · `microfusion_box` | - | - |
| A760 | `/obj/item/storage/box/ammo_box/revolver` | Ammo box | - | - | `modular_skyrat/modules/microfusion/icons/microfusion_cells.dmi` · `microfusion_box` | - | - |
| A761 | `/obj/item/storage/box/ammo_box/shotgun_12g` | Ammo box | - | - | `modular_skyrat/modules/microfusion/icons/microfusion_cells.dmi` · `microfusion_box` | - | - |
| A762 | `/obj/item/storage/box/techshell` | Ammo box | shotgun | `/obj/item/ammo_casing/shotgun/techshell` | `modular_skyrat/modules/aesthetics/storage/storage.dmi` · `box` | - | - |
| A763 | `/obj/item/storage/toolbox/ammobox` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A764 | `/obj/item/storage/toolbox/ammobox/full` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A765 | `/obj/item/storage/toolbox/ammobox/full/aps` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A766 | `/obj/item/storage/toolbox/ammobox/full/krinkov` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A767 | `/obj/item/storage/toolbox/ammobox/full/l6_saw` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A768 | `/obj/item/storage/toolbox/ammobox/full/mosin` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |
| A769 | `/obj/item/storage/toolbox/ammobox/full/nri_smg` | Ammo box | - | - | `icons/obj/storage/toolbox.dmi` · `ammobox` | - | - |

## Unresolved details

- **A001** `/obj/item/ammo_box/c10mm/ap` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:17`
- **A002** `/obj/item/ammo_box/c27_54cesarzowa` · no isolated marking sample at `modular_~maverick/code/modules/szot_gunsets/gunset_catalog.dm:142`
- **A004** `/obj/item/ammo_box/c34/ap` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:55`
- **A005** `/obj/item/ammo_box/c46x30mm/ap` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:44`
- **A006** `/obj/item/ammo_box/c9mm/ap` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:5`
- **A009** `/obj/item/ammo_box/magazine/m9mm/ap` · band pixels unresolved at `code/modules/projectiles/boxes_magazines/external/pistol.dm:9`
- **A012** `/obj/item/ammo_box/magazine/miecz` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:21`
- **A013** `/obj/item/ammo_box/magazine/miecz/spawns_empty` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:34`
- **A015** `/obj/item/ammo_box/magazine/smgm9mm/ap` · band tint without an active band state at `code/modules/projectiles/boxes_magazines/external/smg.dm:68` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:66`
- **A017** `/obj/item/ammo_casing/a223/ap` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/modular_projectiles.dm:30`
- **A019** `/obj/item/ammo_casing/c27_54cesarzowa` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/ammo/pistol.dm:4`
- **A024** `/obj/item/ammo_casing/chemgun` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A025** `/obj/item/ammo_casing/m7mm/ap` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:10`
- **A026** `/obj/item/ammo_casing/rocket/heap` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:14`
- **A027** `/obj/item/ammo_casing/strilka310/ap` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/xhihao_light_arms/ammo.dm:5`
- **A028** `/obj/item/storage/toolbox/ammobox/wt550m9ap` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A029** `/obj/item/ammo_box/c10mm/speedloader/ap` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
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
- **A157** `/obj/item/ammo_box/speedloader/security` · additional overlays at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/pistol.dm:89`
- **A158** `/obj/item/ammo_box/speedloader/strilka310` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/speedloaders.dm:121`
- **A159** `/obj/item/ammo_box/speedloader/strilka310/lionhunter` · no isolated marking sample at `code/modules/antagonists/heretic/items/hunter_rifle.dm:177`
- **A160** `/obj/item/ammo_box/speedloader/strilka310/lionhunter/clock` · no isolated marking sample at `modular_skyrat/modules/clock_cult/code/items/weaponry.dm:290`
- **A161** `/obj/item/ammo_box/speedloader/strilka310/surplus` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/speedloaders.dm:130`
- **A162** `/obj/item/ammo_box/stingball` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/ammo_boxes.dm:1`
- **A163** `/obj/item/ammo_casing/a223` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:31`
- **A164** `/obj/item/ammo_casing/a223/weak` · no isolated marking sample at `modular_skyrat/modules/black_mesa/code/projectiles.dm:7`
- **A165** `/obj/item/ammo_casing/a40mm/tear_gas` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:74`
- **A167** `/obj/item/ammo_casing/a75` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:46`
- **A168** `/obj/item/ammo_casing/b50cal` · no isolated marking sample at `modular_skyrat/modules/mounted_machine_gun/code/ammobox.dm:11`
- **A170** `/obj/item/ammo_casing/c160smart` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/pistol.dm:66`
- **A174** `/obj/item/ammo_casing/c35sol` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/pistol.dm:4`
- **A179** `/obj/item/ammo_casing/c40sol` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/magazines.dm:91`
- **A182** `/obj/item/ammo_casing/c585trappiste` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/trappiste_fabriek/ammo.dm:4`
- **A184** `/obj/item/ammo_casing/c980grenade` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:20`
- **A185** `/obj/item/ammo_casing/c980grenade/riot` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:199`
- **A186** `/obj/item/ammo_casing/c980grenade/shrapnel` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:109`
- **A187** `/obj/item/ammo_casing/c980grenade/shrapnel/phosphor` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:157`
- **A188** `/obj/item/ammo_casing/c980grenade/smoke` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/carwo_defense_systems/ammo/grenade.dm:83`
- **A190** `/obj/item/ammo_casing/canister_shot` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · DMI state unavailable at `code/modules/projectiles/ammunition/_ammunition.dm:112`
- **A195** `/obj/item/ammo_casing/gumball` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A196** `/obj/item/ammo_casing/gumball/harmful` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A197** `/obj/item/ammo_casing/harpoon` · full/live state at `code/modules/projectiles/ammunition/ballistic/harpoon.dm:13`
- **A198** `/obj/item/ammo_casing/junk` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:3`
- **A199** `/obj/item/ammo_casing/junk/hunter` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:40`
- **A200** `/obj/item/ammo_casing/junk/reaper` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:46`
- **A201** `/obj/item/ammo_casing/junk/ripper` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:43`
- **A202** `/obj/item/ammo_casing/junk/shock` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:37`
- **A203** `/obj/item/ammo_casing/lollipop` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A204** `/obj/item/ammo_casing/lollipop/harmful` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A205** `/obj/item/ammo_casing/m7mm` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:3`
- **A206** `/obj/item/ammo_casing/magic/honk` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A207** `/obj/item/ammo_casing/mm20x138` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/sniper.dm:39`
- **A208** `/obj/item/ammo_casing/mm40` · no isolated marking sample at `code/modules/awaymissions/mission_code/heretic/naval_cannon.dm:15`
- **A209** `/obj/item/ammo_casing/p50` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:262`
- **A211** `/obj/item/ammo_casing/p50/marksman` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:290`
- **A212** `/obj/item/ammo_casing/p50/penetrator` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:283`
- **A213** `/obj/item/ammo_casing/p50/surplus` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:266`
- **A214** `/obj/item/ammo_casing/p60strela` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/ammo/rifle.dm:31`
- **A215** `/obj/item/ammo_casing/pea` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:93`
- **A217** `/obj/item/ammo_casing/rebar` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A218** `/obj/item/ammo_casing/rebar/healium` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A219** `/obj/item/ammo_casing/rebar/hydrogen` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A220** `/obj/item/ammo_casing/rebar/paperball` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A221** `/obj/item/ammo_casing/rebar/supermatter` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A222** `/obj/item/ammo_casing/rebar/syndie` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A223** `/obj/item/ammo_casing/rebar/zaukerite` · full/live state at `code/modules/projectiles/ammunition/ballistic/rifle.dm:101`
- **A225** `/obj/item/ammo_casing/security_missile` · name `"\improper \"VARS\" HE missile"` at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:8` · full/live state at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:24`
- **A226** `/obj/item/ammo_casing/shotgun/honkshot` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:199`
- **A227** `/obj/item/ammo_casing/shotgun/incapacitate` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:58`
- **A228** `/obj/item/ammo_casing/shotgun/junk` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:6`
- **A229** `/obj/item/ammo_casing/smart/a10x28` · full/live state at `modular_skyrat/modules/marines/code/smartgun.dm:130`
- **A230** `/obj/item/ammo_casing/stingballer` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/rifle.dm:4`
- **A231** `/obj/item/ammo_casing/strilka310` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:3`
- **A232** `/obj/item/ammo_casing/strilka310/enchanted` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:255`
- **A233** `/obj/item/ammo_casing/strilka310/lionhunter` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:251`
- **A234** `/obj/item/ammo_casing/strilka310/lionhunter/clock` · no isolated marking sample at `modular_skyrat/modules/clock_cult/code/items/weaponry.dm:267`
- **A235** `/obj/item/ammo_casing/strilka310/surplus` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:16`
- **A236** `/obj/item/storage/box/security_missiles` · name `"\improper \"VARS\" HE missile"` at `modular_zubbers/code/modules/security_rocket_launcher/ammo.dm:8` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A237** `/obj/item/storage/box/syndie_kit/sniper_surplus` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A238** `/obj/item/storage/toolbox/ammobox/strilka310` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A239** `/obj/item/storage/toolbox/ammobox/strilka310/surplus` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A240** `/obj/item/ammo_box/advanced/s12gauge/bean` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:31`
- **A241** `/obj/item/ammo_box/magazine/beandog` · full/live state at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/shotgun.dm:12`
- **A242** `/obj/item/ammo_box/magazine/internal/shot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A243** `/obj/item/ammo_box/magazine/internal/shot/dual` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A244** `/obj/item/ammo_box/magazine/internal/shot/less_lethal` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A245** `/obj/item/ammo_box/magazine/internal/shot/single` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A246** `/obj/item/ammo_box/magazine/internal/shot/somewhatextended` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A247** `/obj/item/ammo_casing/shotgun/beanbag` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:252`
- **A248** `/obj/item/storage/box/beanbag` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A249** `/obj/item/ammo_box/a40mm/flak` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:30`
- **A250** `/obj/item/ammo_box/advanced/s12gauge/antitide` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:86`
- **A251** `/obj/item/ammo_box/advanced/s12gauge/buckshot` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:19`
- **A252** `/obj/item/ammo_box/advanced/s12gauge/buckshot/marine` · no isolated marking sample at `modular_skyrat/modules/modular_ert/code/marine_override/modified_gear.dm:8`
- **A253** `/obj/item/ammo_box/advanced/s12gauge/hornet` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:133`
- **A254** `/obj/item/ammo_box/advanced/s12gauge/milspec_buckshot` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:43`
- **A255** `/obj/item/ammo_box/advanced/s12gauge/old_buckshot` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:85`
- **A256** `/obj/item/ammo_box/magazine/internal/shot/as2/ubsg` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A257** `/obj/item/ammo_box/magazine/internal/shot/extended` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A258** `/obj/item/ammo_box/magazine/internal/shot/lethal` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A259** `/obj/item/ammo_box/magazine/internal/shot/tube/buckshot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A260** `/obj/item/ammo_box/magazine/m12g` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/shotgun.dm:1`
- **A261** `/obj/item/ammo_casing/a40mm/flak` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:62`
- **A262** `/obj/item/ammo_casing/shotgun/antitide` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:102`
- **A263** `/obj/item/ammo_casing/shotgun/beehive` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:66`
- **A264** `/obj/item/ammo_casing/shotgun/buckshot` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:89`
- **A265** `/obj/item/ammo_casing/shotgun/buckshot/milspec` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:19`
- **A266** `/obj/item/ammo_casing/shotgun/buckshot/old` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:98`
- **A267** `/obj/item/storage/box/lethalshot` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A268** `/obj/item/storage/box/lethalshot/old` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A276** `/obj/item/ammo_box/advanced/s12gauge/dart` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:115`
- **A277** `/obj/item/ammo_box/advanced/s12gauge/dart_bioterror` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:127`
- **A278** `/obj/item/ammo_box/advanced/s12gauge/dart_large` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:121`
- **A280** `/obj/item/ammo_casing/dnainjector` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A281** `/obj/item/ammo_casing/junk/ants` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:31`
- **A282** `/obj/item/ammo_casing/shotgun/dart` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:204`
- **A283** `/obj/item/ammo_casing/shotgun/dart/bioterror` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:29`
- **A284** `/obj/item/ammo_casing/shotgun/dart/large` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:220`
- **A285** `/obj/item/ammo_casing/syringegun` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A286** `/obj/item/ammo_casing/syringegun/dart` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A287** `/obj/item/storage/box/large_dart` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A288** `/obj/item/ammo_box/advanced/s12gauge/laser` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:13`
- **A289** `/obj/item/ammo_box/magazine/internal/bow/clockwork` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A290** `/obj/item/ammo_box/magazine/recharge` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rechargable.dm:1`
- **A291** `/obj/item/ammo_box/magazine/recharge/ctf` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:21`
- **A292** `/obj/item/ammo_box/magazine/recharge/ctf/deagle` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:132`
- **A293** `/obj/item/ammo_box/magazine/recharge/ctf/marksman` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:106`
- **A294** `/obj/item/ammo_box/magazine/recharge/ctf/marksman/blue` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:340`
- **A295** `/obj/item/ammo_box/magazine/recharge/ctf/marksman/green` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:399`
- **A296** `/obj/item/ammo_box/magazine/recharge/ctf/marksman/red` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:279`
- **A297** `/obj/item/ammo_box/magazine/recharge/ctf/marksman/yellow` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:462`
- **A298** `/obj/item/ammo_box/magazine/recharge/ctf/rifle` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:48`
- **A299** `/obj/item/ammo_box/magazine/recharge/ctf/rifle/blue` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:312`
- **A300** `/obj/item/ammo_box/magazine/recharge/ctf/rifle/green` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:369`
- **A301** `/obj/item/ammo_box/magazine/recharge/ctf/rifle/red` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:249`
- **A302** `/obj/item/ammo_box/magazine/recharge/ctf/rifle/yellow` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:432`
- **A303** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:79`
- **A304** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/blue` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:326`
- **A305** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/green` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:384`
- **A306** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/red` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:264`
- **A307** `/obj/item/ammo_box/magazine/recharge/ctf/shotgun/yellow` · no isolated marking sample at `code/modules/capture_the_flag/ctf_equipment.dm:447`
- **A308** `/obj/item/ammo_box/magazine/recharge/marksman` · no isolated marking sample at `modular_skyrat/modules/black_mesa/code/guns.dm:16`
- **A309** `/obj/item/ammo_casing/arrow/clockbolt` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A325** `/obj/item/ammo_casing/energy/disabler/rainbow` · DMI state unavailable at `code/modules/projectiles/ammunition/_ammunition.dm:112`
- **A376** `/obj/item/ammo_casing/energy/laser/rainbow` · DMI state unavailable at `code/modules/projectiles/ammunition/_ammunition.dm:112`
- **A439** `/obj/item/ammo_casing/laser` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A440** `/obj/item/ammo_casing/laser/ctf` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A441** `/obj/item/ammo_casing/laser/ctf/deagle` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A442** `/obj/item/ammo_casing/laser/ctf/marksman` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A443** `/obj/item/ammo_casing/laser/ctf/marksman/blue` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A444** `/obj/item/ammo_casing/laser/ctf/marksman/green` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A445** `/obj/item/ammo_casing/laser/ctf/marksman/red` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A446** `/obj/item/ammo_casing/laser/ctf/marksman/yellow` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A447** `/obj/item/ammo_casing/laser/ctf/rifle` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A448** `/obj/item/ammo_casing/laser/ctf/rifle/blue` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A449** `/obj/item/ammo_casing/laser/ctf/rifle/green` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A450** `/obj/item/ammo_casing/laser/ctf/rifle/red` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A451** `/obj/item/ammo_casing/laser/ctf/rifle/yellow` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A452** `/obj/item/ammo_casing/laser/ctf/shotgun` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A453** `/obj/item/ammo_casing/laser/ctf/shotgun/blue` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A454** `/obj/item/ammo_casing/laser/ctf/shotgun/green` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A455** `/obj/item/ammo_casing/laser/ctf/shotgun/red` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A456** `/obj/item/ammo_casing/laser/ctf/shotgun/yellow` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A457** `/obj/item/ammo_casing/laser/marksman` · full/live state at `code/modules/projectiles/ammunition/energy/laser.dm:192`
- **A458** `/obj/item/ammo_casing/shotgun/scatterlaser` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:168`
- **A459** `/obj/item/ammo_box/a40mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:19`
- **A460** `/obj/item/ammo_box/advanced/s12gauge/frag12` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:79`
- **A462** `/obj/item/ammo_box/magazine/internal/cylinder/grenademulti` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A463** `/obj/item/ammo_box/magazine/internal/grenadelauncher` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A464** `/obj/item/ammo_box/magazine/internal/rocketlauncher` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A465** `/obj/item/ammo_box/magazine/internal/rocketlauncher/empty` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A466** `/obj/item/ammo_box/magazine/internal/shot/lake` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A467** `/obj/item/ammo_box/rocket` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:42`
- **A468** `/obj/item/ammo_casing/a40mm` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:48`
- **A469** `/obj/item/ammo_casing/c980grenade/explosive` · no isolated marking sample at `modular_~maverick/code/modules/carwo_revival/carwo_he_grenade.dm:11`
- **A470** `/obj/item/ammo_casing/rocket` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:14`
- **A471** `/obj/item/ammo_casing/rocket/reverse` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:14`
- **A472** `/obj/item/ammo_casing/rocket/weak` · full/live state at `code/modules/projectiles/ammunition/ballistic/rocket.dm:14`
- **A473** `/obj/item/ammo_casing/shotgun/frag12` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:48`
- **A476** `/obj/item/ammo_casing/c38/flare` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:85`
- **A480** `/obj/item/ammo_box/magazine/internal/shot/single/musket` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A483** `/obj/item/ammo_casing/shotgun/flechette` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:136`
- **A484** `/obj/item/ammo_casing/shotgun/flechette/donk` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:146`
- **A485** `/obj/item/storage/box/syndie_kit/shotgun_surplus` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A486** `/obj/item/ammo_box/foambox` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:58`
- **A487** `/obj/item/ammo_box/foambox/mini` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:66`
- **A489** `/obj/item/ammo_box/foambox/riot/mini` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:76`
- **A490** `/obj/item/ammo_box/magazine/internal/foamforce_implant` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A491** `/obj/item/ammo_box/magazine/internal/shot/toy` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A492** `/obj/item/ammo_box/magazine/internal/shot/toy/crossbow` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A493** `/obj/item/ammo_box/magazine/internal/shot/toy/crossbow/riot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A494** `/obj/item/ammo_box/magazine/internal/shot/toy/riot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A495** `/obj/item/ammo_box/magazine/toy` · abstract base at `code/modules/projectiles/boxes_magazines/external/toy.dm:4` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A496** `/obj/item/ammo_box/magazine/toy/m762` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:60`
- **A497** `/obj/item/ammo_box/magazine/toy/m762/riot` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:71`
- **A498** `/obj/item/ammo_box/magazine/toy/pistol` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:22`
- **A499** `/obj/item/ammo_box/magazine/toy/pistol/riot` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:28`
- **A500** `/obj/item/ammo_box/magazine/toy/smg` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:8`
- **A501** `/obj/item/ammo_box/magazine/toy/smg/riot` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/toy.dm:19`
- **A502** `/obj/item/ammo_box/magazine/toy/smgm45` · additional overlays at `code/modules/projectiles/boxes_magazines/external/toy.dm:43`
- **A503** `/obj/item/ammo_box/magazine/toy/smgm45/riot` · additional overlays at `code/modules/projectiles/boxes_magazines/external/toy.dm:43`
- **A504** `/obj/item/ammo_casing/foam_dart` · full/live state at `code/modules/projectiles/ammunition/ballistic/foam.dm:22`
- **A505** `/obj/item/ammo_casing/foam_dart/riot` · full/live state at `code/modules/projectiles/ammunition/ballistic/foam.dm:22`
- **A506** `/obj/item/ammo_box/c10mm/hp` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:22`
- **A508** `/obj/item/ammo_box/c9mm/hp` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:9`
- **A512** `/obj/item/ammo_box/magazine/m9mm/hp` · band pixels unresolved at `code/modules/projectiles/boxes_magazines/external/pistol.dm:9`
- **A522** `/obj/item/ammo_casing/m7mm/hollow` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:15`
- **A523** `/obj/item/ammo_box/c10mm/speedloader/hp` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A526** `/obj/item/ammo_casing/a357/heartseeker` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:339`
- **A528** `/obj/item/ammo_box/c10mm/speedloader/ihdf` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A530** `/obj/item/ammo_box/a40mm/incendiary` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:34`
- **A531** `/obj/item/ammo_box/advanced/s12gauge/dragonsbreath` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:49`
- **A532** `/obj/item/ammo_box/advanced/s12gauge/incendiary` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:55`
- **A533** `/obj/item/ammo_box/advanced/s12gauge/precision_incendiary` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:61`
- **A534** `/obj/item/ammo_box/c10mm/fire` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:27`
- **A535** `/obj/item/ammo_box/c34/fire` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:59`
- **A537** `/obj/item/ammo_box/c9mm/fire` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:13`
- **A538** `/obj/item/ammo_box/magazine/internal/shot/tube/fire` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A543** `/obj/item/ammo_box/magazine/m9mm/fire` · band pixels unresolved at `code/modules/projectiles/boxes_magazines/external/pistol.dm:9`
- **A547** `/obj/item/ammo_box/magazine/smgm9mm/fire` · band tint without an active band state at `code/modules/projectiles/boxes_magazines/external/smg.dm:73` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:71`
- **A551** `/obj/item/ammo_casing/a40mm/incendiary` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:69`
- **A561** `/obj/item/ammo_casing/junk/incendiary` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:28`
- **A562** `/obj/item/ammo_casing/m7mm/incen` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:20`
- **A563** `/obj/item/ammo_casing/p50/incendiary` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:277`
- **A564** `/obj/item/ammo_casing/shotgun/dragonsbreath` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:32`
- **A565** `/obj/item/ammo_casing/shotgun/incendiary` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:17`
- **A566** `/obj/item/ammo_casing/shotgun/incendiary/no_trail` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:28`
- **A567** `/obj/item/ammo_casing/shrapnel_exploder/phosphor` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A568** `/obj/item/ammo_box/c10mm/speedloader/fire` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A570** `/obj/item/ammo_box/advanced/s12gauge/ion` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:103`
- **A573** `/obj/item/ammo_casing/shotgun/ion` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:23`
- **A574** `/obj/item/ammo_box/c10mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:7`
- **A575** `/obj/item/ammo_box/c38` · no isolated marking sample at `modular_~maverick/code/modules/projectiles/boxes_magazines/ammo_boxes.dm:13`
- **A576** `/obj/item/ammo_box/c45` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:13`
- **A577** `/obj/item/ammo_box/c46x30mm` · no isolated marking sample at `modular_skyrat/modules/company_imports/code/objects/vitezstvi/ammo_boxes.dm:37`
- **A578** `/obj/item/ammo_box/c9mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:1`
- **A579** `/obj/item/ammo_box/magazine/internal/cylinder` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A580** `/obj/item/ammo_box/magazine/internal/cylinder/defender38` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A581** `/obj/item/ammo_box/magazine/internal/cylinder/handcrafted_single_action` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A582** `/obj/item/ammo_box/magazine/internal/cylinder/rev38` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A583** `/obj/item/ammo_box/magazine/internal/cylinder/rev762` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A584** `/obj/item/ammo_box/magazine/internal/cylinder/rus357` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A585** `/obj/item/ammo_box/magazine/internal/doorhickey` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A586** `/obj/item/ammo_box/magazine/m10mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:85`
- **A587** `/obj/item/ammo_box/magazine/m38` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rifle.dm:18`
- **A588** `/obj/item/ammo_box/magazine/m38/empty` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rifle.dm:35`
- **A589** `/obj/item/ammo_box/magazine/m45` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:116`
- **A590** `/obj/item/ammo_box/magazine/m9mm` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/nanotrasen_system_inc/magazine.dm:7`
- **A591** `/obj/item/ammo_box/magazine/m9mm/stendo` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/nanotrasen_system_inc/magazine.dm:11`
- **A592** `/obj/item/ammo_box/magazine/m9mm_aps` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/pistol.dm:53`
- **A593** `/obj/item/ammo_box/magazine/napad` · no isolated marking sample at `code/modules/awaymissions/mission_code/heretic/heretic_gateway_guns.dm:41`
- **A594** `/obj/item/ammo_box/magazine/napad/spawns_empty` · no isolated marking sample at `code/modules/awaymissions/mission_code/heretic/heretic_gateway_guns.dm:52`
- **A595** `/obj/item/ammo_box/magazine/smgm45` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:76`
- **A596** `/obj/item/ammo_box/magazine/smgm45/empty` · no isolated marking sample at `modular_skyrat/master_files/code/modules/projectiles/boxes_magazines/external/smg.dm:1`
- **A597** `/obj/item/ammo_box/magazine/smgm9mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:53`
- **A598** `/obj/item/ammo_box/magazine/tommygunm45` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:106`
- **A599** `/obj/item/ammo_box/magazine/uzim9mm` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/smg.dm:40`
- **A600** `/obj/item/ammo_box/magazine/wt550m9` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/external/smg.dm:1`
- **A601** `/obj/item/ammo_box/n762` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:52`
- **A602** `/obj/item/ammo_box/speedloader/c357` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/speedloaders.dm:10`
- **A603** `/obj/item/ammo_box/speedloader/c38` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:347`
- **A611** `/obj/item/storage/toolbox/ammobox/wt550m9` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A612** `/obj/item/ammo_box/c10mm/speedloader` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A619** `/obj/item/ammo_casing/a357/match` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:327`
- **A623** `/obj/item/ammo_casing/m7mm/match` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:25`
- **A624** `/obj/item/ammo_box/magazine/internal/boltaction/phasic` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A625** `/obj/item/ammo_box/magazine/m223/phasic` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/external/rifle.dm:11`
- **A627** `/obj/item/ammo_box/speedloader/strilka310/phasic` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/speedloaders.dm:135`
- **A628** `/obj/item/ammo_casing/a223/phasic` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:38`
- **A629** `/obj/item/ammo_casing/a357/phasic` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:332`
- **A631** `/obj/item/ammo_casing/junk/phasic` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/junk.dm:34`
- **A632** `/obj/item/ammo_casing/strilka310/phasic` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/rifle.dm:1`
- **A633** `/obj/item/ammo_box/a40mm/rubber` · no isolated marking sample at `code/modules/projectiles/boxes_magazines/ammo_boxes.dm:26`
- **A634** `/obj/item/ammo_box/advanced/s12gauge/rubber` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:25`
- **A635** `/obj/item/ammo_box/magazine/internal/shot/com` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A636** `/obj/item/ammo_box/magazine/internal/shot/com/compact` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A637** `/obj/item/ammo_box/magazine/internal/shot/riot` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A638** `/obj/item/ammo_box/magazine/internal/shot/tube` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A643** `/obj/item/ammo_casing/a40mm/rubber` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/rifle.dm:56`
- **A645** `/obj/item/ammo_casing/m7mm/bouncy` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/lmg.dm:30`
- **A646** `/obj/item/ammo_casing/shotgun/rubbershot` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:117`
- **A647** `/obj/item/storage/box/rubbershot` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A648** `/obj/item/ammo_box/c10mm/speedloader/rubber` · DMI state unavailable at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A649** `/obj/item/ammo_box/magazine/internal/cylinder/nt_sec` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:231`
- **A651** `/obj/item/ammo_box/advanced/s12gauge` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:1`
- **A652** `/obj/item/ammo_box/advanced/s12gauge/breaching` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:73`
- **A653** `/obj/item/ammo_box/advanced/s12gauge/executioner` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:49`
- **A654** `/obj/item/ammo_box/advanced/s12gauge/frangible` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:67`
- **A655** `/obj/item/ammo_box/advanced/s12gauge/generic` · runtime appearance or load at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:13`
- **A656** `/obj/item/ammo_box/advanced/s12gauge/hunter` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:37`
- **A657** `/obj/item/ammo_box/advanced/s12gauge/meteor` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:73`
- **A658** `/obj/item/ammo_box/advanced/s12gauge/milspec` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:37`
- **A659** `/obj/item/ammo_box/advanced/s12gauge/pulse` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/ammobox.dm:80`
- **A660** `/obj/item/ammo_box/advanced/s12gauge/pulverizer` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:55`
- **A661** `/obj/item/ammo_box/magazine/internal/cylinder/rev12ga` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A662** `/obj/item/ammo_box/magazine/internal/shot/dual/breacherslug` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A663** `/obj/item/ammo_box/magazine/internal/shot/dual/slugs` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A664** `/obj/item/ammo_box/magazine/internal/shot/tube/slug` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A665** `/obj/item/ammo_box/magazine/m12g/empty` · no isolated marking sample at `modular_skyrat/master_files/code/modules/projectiles/boxes_magazines/external/shotgun.dm:1`
- **A668** `/obj/item/ammo_casing/shotgun` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:1`
- **A669** `/obj/item/ammo_casing/shotgun/breacher` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:240`
- **A670** `/obj/item/ammo_casing/shotgun/executioner` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:22`
- **A671** `/obj/item/ammo_casing/shotgun/frangible` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:146`
- **A672** `/obj/item/ammo_casing/shotgun/hunter` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:170`
- **A673** `/obj/item/ammo_casing/shotgun/meteorslug` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:41`
- **A674** `/obj/item/ammo_casing/shotgun/milspec` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:16`
- **A675** `/obj/item/ammo_casing/shotgun/pulseslug` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:55`
- **A676** `/obj/item/ammo_casing/shotgun/pulverizer` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:25`
- **A677** `/obj/item/storage/box/breacherslug` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A678** `/obj/item/storage/box/slugs` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A679** `/obj/item/ammo_box/advanced/s12gauge/spent_buckshot` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:91`
- **A680** `/obj/item/ammo_casing/c357/spent` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/revolver.dm:10`
- **A681** `/obj/item/ammo_casing/c38/c32/spent` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/pistol.dm:89`
- **A682** `/obj/item/ammo_casing/c45/spent` · no isolated marking sample at `code/modules/projectiles/ammunition/ballistic/smg.dm:27`
- **A684** `/obj/item/ammo_casing/spent` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `code/modules/projectiles/ammunition/_ammunition.dm:50`
- **A685** `/obj/item/ammo_box/advanced/s12gauge/taser` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:67`
- **A687** `/obj/item/ammo_casing/arrow/taser` · full/live state at `code/modules/projectiles/guns/ballistic/bows/bow_arrows.dm:23`
- **A688** `/obj/item/ammo_casing/shotgun/stunslug` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/ammunition/ballistic/shotgun.dm:31`
- **A695** `/obj/item/ammo_box` · abstract base at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:6` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A696** `/obj/item/ammo_box/advanced` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A697** `/obj/item/ammo_box/advanced/s12gauge/techshell` · round kind at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:191` · no isolated marking sample at `modular_zubbers/code/modules/projectiles/boxes_magazines/shotgun_shell_boxes.dm:109`
- **A698** `/obj/item/ammo_box/magazine` · abstract base at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:311` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A699** `/obj/item/ammo_box/magazine/internal` · abstract base at `code/modules/projectiles/boxes_magazines/internal/_internal.dm:3` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A700** `/obj/item/ammo_box/magazine/internal/hook` · round kind at `code/modules/projectiles/guns/special/meat_hook.dm:51` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A701** `/obj/item/ammo_box/magazine/recharge/plasma_battery` · ammo_type `list(/obj/item/ammo_casing/energy/laser/plasma_glob)` at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:46` · round kind at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:39` · no specific default load at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:46` · full/live state at `modular_skyrat/modules/modular_weapons/code/company_and_or_faction_based/szot_dynamica/magazines.dm:51`
- **A702** `/obj/item/ammo_box/speedloader` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no specific default load at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:22` · full/live state at `code/modules/projectiles/boxes_magazines/_box_magazine.dm:285`
- **A703** `/obj/item/ammo_casing` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/modular_weapons/code/modular_projectiles.dm:1`
- **A704** `/obj/item/ammo_casing/a357` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · no isolated marking sample at `modular_skyrat/modules/aesthetics/guns/code/guns.dm:321`
- **A705** `/obj/item/ammo_casing/bullsquid` · round kind at `modular_skyrat/modules/black_mesa/code/mobs/bullsquid/bullsquid.dm:56` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A706** `/obj/item/ammo_casing/energy` · round kind at `code/modules/projectiles/ammunition/energy/_energy.dm:5`
- **A707** `/obj/item/ammo_casing/glockroach` · round kind at `code/modules/mob/living/basic/vermin/cockroach/cockroach.dm:226` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A708** `/obj/item/ammo_casing/hivebot` · round kind at `code/modules/mob/living/basic/space_fauna/hivebot/_hivebot.dm:139` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A709** `/obj/item/ammo_casing/magic` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:5` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A710** `/obj/item/ammo_casing/magic/animate` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:26` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A711** `/obj/item/ammo_casing/magic/antag` · round kind at `code/modules/projectiles/guns/magic/wand.dm:433` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A712** `/obj/item/ammo_casing/magic/antag/cult` · round kind at `code/modules/projectiles/guns/magic/wand.dm:476` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A713** `/obj/item/ammo_casing/magic/antag/heretic` · round kind at `code/modules/projectiles/guns/magic/wand.dm:462` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A714** `/obj/item/ammo_casing/magic/antimagic` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:72` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A715** `/obj/item/ammo_casing/magic/arcane_barrage` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:57` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A716** `/obj/item/ammo_casing/magic/arcane_barrage/blood` · round kind at `code/modules/antagonists/cult/cult_items.dm:928` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A717** `/obj/item/ammo_casing/magic/babel` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:75` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A718** `/obj/item/ammo_casing/magic/bald` · round kind at `code/modules/projectiles/guns/magic/wands/wand_bald.dm:38` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A719** `/obj/item/ammo_casing/magic/bloodchill` · round kind at `code/modules/research/xenobiology/crossbreeding/_weapons.dm:125` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A720** `/obj/item/ammo_casing/magic/booze` · round kind at `code/modules/projectiles/guns/magic/wands/wand_booze.dm:48` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A721** `/obj/item/ammo_casing/magic/bounty` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:69` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A722** `/obj/item/ammo_casing/magic/change` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:10` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A723** `/obj/item/ammo_casing/magic/chaos` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:51` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A724** `/obj/item/ammo_casing/magic/death` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:33` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A725** `/obj/item/ammo_casing/magic/door` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:44` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A726** `/obj/item/ammo_casing/magic/fireball` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:48` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A727** `/obj/item/ammo_casing/magic/flying` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:66` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A728** `/obj/item/ammo_casing/magic/freeze` · round kind at `code/modules/projectiles/guns/magic/wands/wand_freeze.dm:38` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A729** `/obj/item/ammo_casing/magic/hallucination` · round kind at `code/modules/projectiles/guns/magic/wands/wand_hallucination.dm:61` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A730** `/obj/item/ammo_casing/magic/heal` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:29` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A731** `/obj/item/ammo_casing/magic/hook` · round kind at `code/modules/projectiles/guns/special/meat_hook.dm:51`
- **A732** `/obj/item/ammo_casing/magic/hook/bounty` · round kind at `code/modules/projectiles/guns/special/meat_hook.dm:219`
- **A733** `/obj/item/ammo_casing/magic/hook/contractor` · round kind at `modular_skyrat/modules/contractor/code/items/hook.dm:10`
- **A734** `/obj/item/ammo_casing/magic/levitate` · round kind at `code/modules/projectiles/guns/magic/wands/wand_levitate.dm:38` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A735** `/obj/item/ammo_casing/magic/locker` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:63` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A736** `/obj/item/ammo_casing/magic/midas_round` · round kind at `code/modules/projectiles/guns/special/hand_of_midas.dm:122` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A737** `/obj/item/ammo_casing/magic/necropotence` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:78` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A738** `/obj/item/ammo_casing/magic/nothing` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:84` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A739** `/obj/item/ammo_casing/magic/pax` · round kind at `code/modules/projectiles/guns/magic/wands/wand_pax.dm:31` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A740** `/obj/item/ammo_casing/magic/pizza` · round kind at `code/modules/projectiles/guns/magic/wands/wand_pizza.dm:37` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A741** `/obj/item/ammo_casing/magic/plague` · round kind at `code/modules/projectiles/guns/magic/wands/wand_plague.dm:31` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A742** `/obj/item/ammo_casing/magic/prank` · round kind at `code/modules/projectiles/guns/magic/wands/wand_prank.dm:33` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A743** `/obj/item/ammo_casing/magic/rebellion` · round kind at `code/modules/projectiles/guns/magic/wands/wand_rebel.dm:31` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A744** `/obj/item/ammo_casing/magic/repulse` · round kind at `code/modules/projectiles/guns/magic/wands/wand_repulse.dm:46` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A745** `/obj/item/ammo_casing/magic/safety` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:40` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A746** `/obj/item/ammo_casing/magic/shrink` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:88` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A747** `/obj/item/ammo_casing/magic/shrink/wand` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:91` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A748** `/obj/item/ammo_casing/magic/spellblade` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:54` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A749** `/obj/item/ammo_casing/magic/swap` · round kind at `code/modules/projectiles/guns/magic/wands/wand_swap.dm:27` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A750** `/obj/item/ammo_casing/magic/teleport` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:36` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A751** `/obj/item/ammo_casing/magic/tentacle` · round kind at `code/modules/antagonists/changeling/powers/mutations.dm:337`
- **A752** `/obj/item/ammo_casing/magic/tentacle_staff` · round kind at `code/modules/projectiles/guns/magic/wands/wand_tentacle.dm:28` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A753** `/obj/item/ammo_casing/magic/wipe` · round kind at `code/modules/projectiles/ammunition/special/magic.dm:81` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A754** `/obj/item/ammo_casing/magic/zap` · round kind at `code/modules/projectiles/guns/magic/wands/wand_zap.dm:32` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A755** `/obj/item/ammo_casing/shotgun/techshell` · round kind at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:191` · no isolated marking sample at `modular_skyrat/modules/shotgunrebalance/code/shotgun.dm:26`
- **A756** `/obj/item/ammo_casing/smart` · round kind at `code/modules/projectiles/ammunition/_ammunition.dm:18` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16` · full/live state at `modular_skyrat/modules/marines/code/smartgun.dm:130`
- **A757** `/obj/item/ammo_casing/xenospit` · round kind at `modular_skyrat/modules/xenos_skyrat_redo/code/xeno_types/praetorian.dm:78` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A758** `/obj/item/ammo_casing/xenospit/spread/lethal` · round kind at `modular_skyrat/modules/xenos_skyrat_redo/code/xeno_types/praetorian.dm:105` · no resolved calibre at `code/modules/projectiles/ammunition/_ammunition.dm:16`
- **A759** `/obj/item/storage/box/ammo_box` · round kind at `modular_skyrat/modules/sec_haul/code/guns/armory_spawns.dm:65` · no resolved calibre at `modular_skyrat/modules/sec_haul/code/guns/armory_spawns.dm:65` · no specific default load at `modular_skyrat/modules/sec_haul/code/guns/armory_spawns.dm:65` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A760** `/obj/item/storage/box/ammo_box/revolver` · round kind at `modular_skyrat/modules/black_mesa/code/armaments/_armaments_secondary.dm:28` · no resolved calibre at `modular_skyrat/modules/black_mesa/code/armaments/_armaments_secondary.dm:28` · no specific default load at `modular_skyrat/modules/black_mesa/code/armaments/_armaments_secondary.dm:30` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A761** `/obj/item/storage/box/ammo_box/shotgun_12g` · round kind at `modular_skyrat/modules/black_mesa/code/armaments/_armament_primary.dm:65` · no resolved calibre at `modular_skyrat/modules/black_mesa/code/armaments/_armament_primary.dm:65` · no specific default load at `modular_skyrat/modules/black_mesa/code/armaments/_armament_primary.dm:65` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A762** `/obj/item/storage/box/techshell` · round kind at `code/modules/projectiles/ammunition/ballistic/shotgun.dm:191` · additional overlays at `code/game/objects/items/storage/boxes/_boxes.dm:37`
- **A763** `/obj/item/storage/toolbox/ammobox` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:1` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:1` · no specific default load at `code/game/objects/items/storage/toolboxes/weapons.dm:38` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A764** `/obj/item/storage/toolbox/ammobox/full` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:11` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:11` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:12` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A765** `/obj/item/storage/toolbox/ammobox/full/aps` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:42` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:42` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:45` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A766** `/obj/item/storage/toolbox/ammobox/full/krinkov` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:25` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:25` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:28` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A767** `/obj/item/storage/toolbox/ammobox/full/l6_saw` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:36` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:36` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:39` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A768** `/obj/item/storage/toolbox/ammobox/full/mosin` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:20` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:20` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:22` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
- **A769** `/obj/item/storage/toolbox/ammobox/full/nri_smg` · round kind at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:31` · no resolved calibre at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:31` · no specific default load at `modular_skyrat/modules/novaya_ert/code/toolbox.dm:33` · additional overlays at `code/game/objects/items/storage/toolboxes/_toolbox.dm:117`
