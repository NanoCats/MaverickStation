// Plain names for the Sol and Trappiste rounds. Skyrat named several of them after a marketing word
// rather than what they do: "incapacitator" is a rubber round, "ripper" and "hollowhead" are hollow
// points, "fragmentation" is a less-lethal stingball round. Each name here says what the round does, in
// the words TG uses for the same kind of round on other calibers. Only names and descriptions change;
// the type paths stay, so the ammo workbench, cases and crates keep working.
//
// The one stat change is .40 Sol "match", which was a high-pressure ricochet round and is now an honest
// armor-piercing round. See the note on it below.

// .35 Sol Short

/obj/item/ammo_casing/c35sol/incapacitator
	name = ".35 Sol Short rubber bullet casing"
	desc = "A TerraGov standard caseless rubber pistol round. Exhausts targets on hit, and has a tendency to bounce off walls at shallow angles."

/obj/projectile/bullet/c35sol/incapacitator
	name = ".35 Sol Short rubber bullet"

/obj/item/ammo_box/c35sol/incapacitator
	name = "ammo box (.35 Sol Short rubber)"
	desc = "A box of .35 Sol Short pistol rounds, holds twenty-four rounds. The blue stripe indicates less-lethal rubber ammunition."

/obj/item/ammo_casing/c35sol/ripper
	name = ".35 Sol Short hollow-point bullet casing"
	desc = "A TerraGov standard caseless hollow-point pistol round. Lodges in flesh and causes slashing wounds, but is weak to armor."

/obj/projectile/bullet/c35sol/ripper
	name = ".35 Sol Short hollow-point bullet"

/obj/item/ammo_box/c35sol/ripper
	name = "ammo box (.35 Sol Short hollow-point)"
	desc = "A box of .35 Sol Short pistol rounds, holds twenty-four rounds. The purple stripe indicates hollow-point ammunition."

// .40 Sol Long

/obj/item/ammo_casing/c40sol/fragmentation
	name = ".40 Sol Long stingball bullet casing"
	desc = "A TerraGov standard caseless less-lethal rifle round. Shatters on impact and lodges painful stingball shrapnel in the target, the same as a stingbang grenade."

/obj/projectile/bullet/c40sol/fragmentation
	name = ".40 Sol Long stingball bullet"

/obj/item/ammo_box/c40sol/fragmentation
	name = "ammo box (.40 Sol Long stingball)"
	desc = "A box of .40 Sol Long rifle rounds, holds thirty bullets. The blue stripe indicates less-lethal stingball ammunition."

// Armor-piercing. It does less damage than the plain lethal round (25 against 35), so against an
// unarmored target it is the worse choice. Its 40 armor penetration means body armor takes much less off
// that 25: about even with the lethal round against a 30 bullet armor vest, and ahead against heavier
// armor. It no longer ricochets. It still passes through people wearing light armor, as before.
/obj/item/ammo_casing/c40sol/pierce
	name = ".40 Sol Long armor-piercing bullet casing"
	desc = "A TerraGov standard caseless armor-piercing rifle round. Hits softer than a plain round, but punches through body armor, and through a lightly armored target into whoever is behind them."

/obj/projectile/bullet/c40sol/pierce
	name = ".40 Sol Long armor-piercing bullet"
	armour_penetration = 40
	ricochets_max = 0
	ricochet_chance = 0
	ricochet_auto_aim_range = 0
	ricochet_incidence_leeway = 0

/obj/item/ammo_box/c40sol/pierce
	name = "ammo box (.40 Sol Long armor-piercing)"
	desc = "A box of .40 Sol Long rifle rounds, holds thirty bullets. The yellow stripe indicates armor-piercing ammunition."

// .585 Trappiste

/obj/item/ammo_casing/c585trappiste/incapacitator
	name = ".585 Trappiste rubber bullet casing"
	desc = "A white polymer cased high caliber rubber round. Flattens against the target instead of penetrating."

/obj/projectile/bullet/c585trappiste/incapacitator
	name = ".585 Trappiste rubber bullet"

/obj/item/ammo_box/c585trappiste/incapacitator
	name = "ammo box (.585 Trappiste rubber)"
	desc = "A box of .585 Trappiste pistol rounds, holds twelve cartridges. The blue stripe indicates less-lethal rubber ammunition."

/obj/item/ammo_casing/c585trappiste/hollowpoint
	name = ".585 Trappiste hollow-point bullet casing"
	desc = "A white polymer cased high caliber hollow-point round. Built to do as much damage as possible to unarmored targets."

/obj/projectile/bullet/c585trappiste/hollowpoint
	name = ".585 Trappiste hollow-point bullet"

/obj/item/ammo_box/c585trappiste/hollowpoint
	name = "ammo box (.585 Trappiste hollow-point)"
	desc = "A box of .585 Trappiste pistol rounds, holds twelve cartridges. The purple stripe indicates hollow-point ammunition."
