// Manufacturer labels for guns the Skyrat list in modular_skyrat/modules/manufacturer_examine misses.
// This file compiles after that one, so an entry here replaces the upstream entry for the same type.

// Ballistics

/obj/item/gun/ballistic/rifle/lionhunter/give_manufacturer_examine()
	return

/obj/item/gun/ballistic/shotgun/automatic/combat/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_AUSSEC)

/obj/item/gun/ballistic/revolver/mateba/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_TKACH)

/obj/item/gun/ballistic/revolver/reverse/mateba/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_TKACH)

/obj/item/gun/ballistic/automatic/ar/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/automatic/battle_rifle/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/automatic/battle_rifle_basic/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/automatic/proto/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/automatic/wt550/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/rocketlauncher/security/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/automatic/laser/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/automatic/laser/marksman/give_manufacturer_examine()
	return

/obj/item/gun/ballistic/rifle/stingballer/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_BOLT)

/obj/item/gun/ballistic/shotgun/ctf/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/automatic/pistol/deagle/ctf/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/ballistic/automatic/smartgun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_CYBERSUN)

/obj/item/gun/ballistic/rocketlauncher/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_WAFFLE)

/obj/item/gun/ballistic/revolver/badass/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_WAFFLE)

/obj/item/gun/ballistic/automatic/lahti/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_REMOVED)

/obj/item/gun/ballistic/automatic/tommygun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SERIAL_FILED)

/obj/item/gun/ballistic/automatic/c20r/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SCARBOROUGH)

/obj/item/gun/ballistic/automatic/m90/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SCARBOROUGH)

/obj/item/gun/ballistic/automatic/mini_uzi/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SCARBOROUGH)

/obj/item/gun/ballistic/rifle/sniper_rifle/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SCARBOROUGH)

/obj/item/gun/ballistic/automatic/sniper_rifle/syndicate/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SCARBOROUGH)

/obj/item/gun/ballistic/automatic/gyropistol/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SCARBOROUGH)

/obj/item/gun/ballistic/rifle/rebarxbow/syndie/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SCARBOROUGH)

/obj/item/gun/ballistic/automatic/sniper_rifle/modular/blackmarket/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SCARBOROUGH)

/obj/item/gun/ballistic/automatic/l6_saw/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_AUSSEC)

/obj/item/gun/ballistic/automatic/sniper_rifle/modular/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_AUSSEC)

/obj/item/gun/ballistic/rifle/sks/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SAKHNO)

/obj/item/gun/ballistic/shotgun/musket/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_DONK)

/obj/item/gun/ballistic/automatic/toy/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_DONK)

/obj/item/gun/ballistic/toy/foamforce_implant/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_DONK)

/obj/item/gun/ballistic/automatic/m6pdw/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_REMOVED)

/obj/item/gun/ballistic/automatic/napad/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_REMOVED)

/obj/item/gun/ballistic/automatic/mini_uzi/chimpgun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SERIAL_FILED)

/obj/item/gun/ballistic/automatic/tommygun/chimpgun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SERIAL_FILED)

/obj/item/gun/ballistic/shotgun/monkey/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SERIAL_FILED)

// Energy

/obj/item/gun/energy/recharge/shrink_ray/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_ABDUCTOR)

/obj/item/gun/energy/disabler/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_ALLSTAR)

/obj/item/gun/energy/disabler/smoothbore/give_manufacturer_examine()
	return

/obj/item/gun/energy/laser/musket/give_manufacturer_examine()
	return

/obj/item/gun/energy/taser/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_ALLSTAR)

/obj/item/gun/energy/minigun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_ALLSTAR)

/obj/item/gun/energy/laser/hellgun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_SERIAL_FILED)

/obj/item/gun/energy/e_gun/nuclear/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/e_gun/nuclear_smg/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/event_horizon/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/tesla_cannon/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/photon/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/cell_loaded/medigun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_VEYMED)

/obj/item/gun/energy/recharge/resonant_system/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_TARKON)

/obj/item/gun/energy/wormhole_projector/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/wiremod_gun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/gravity_gun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/floragun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NT_SCIENCE)

/obj/item/gun/energy/laser/instakill/ctf/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NANOTRASEN)

/obj/item/gun/energy/recharge/kinetic_accelerator/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NAKAMURA)

/obj/item/gun/energy/plasmacutter/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_NAKAMURA)

// Syringe

/obj/item/gun/chem/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_INTERDYNE)

// Medical beams

/obj/item/gun/medbeam/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_VEYMED)

// Magic

/obj/item/gun/magic/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_WIZARD)

/obj/item/gun/magic/tentacle/give_manufacturer_examine()
	return

/obj/item/gun/magic/hook/give_manufacturer_examine()
	return

/obj/item/gun/magic/bloodchill/give_manufacturer_examine()
	return

/obj/item/gun/magic/midas_hand/give_manufacturer_examine()
	return

/obj/item/gun/magic/wand/antag/give_manufacturer_examine()
	return

/obj/item/gun/magic/wand/arcane_barrage/blood/give_manufacturer_examine()
	return
