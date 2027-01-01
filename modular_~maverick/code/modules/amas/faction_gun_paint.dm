/**
 * Faction colours on the recolourable guns a response team brings (Aeri, Dec 31: "AMAS response teams that come with
 * their own weapon, if that weapon can be gags, what if it was customized for their faction"). Each faction lists
 * colours by GAGS config, since the gun families take different numbers of colours. Guns a scheme does not list keep
 * their defaults: Carwo's default is already SolGov blue, so SolFed only repaints Trappiste.
 *
 * MaxTac: the dark body and police blue of their headsets. SolFed: SolGov blue furniture on the Eland.
 * The ERT roboticist's Wespe is its own subtype in Nanotrasen colours. The colours are suggestions: Aeri tweaks freely.
 */
GLOBAL_LIST_INIT(amas_faction_gun_paint, list(
	AMAS_PAINT_MAXTAC = list(
		/datum/greyscale_config/carwo_defense_systems_48 = "#2A2B38#2F62D8",
		/datum/greyscale_config/carwo_defense_systems_32 = "#2A2B38#2F62D8",
		/datum/greyscale_config/trappiste_fabriek_32 = "#2A2B38#3A3B48#2F62D8",
	),
	AMAS_PAINT_SOLFED = list(
		/datum/greyscale_config/trappiste_fabriek_32 = "#7C8287#396E80#77BD5D",
	),
))

/// Paints every recolourable gun someone carries in a faction's colours
/proc/amas_paint_faction_guns(mob/living/wearer, palette)
	var/list/paint = GLOB.amas_faction_gun_paint[palette]
	if(isnull(wearer) || !length(paint))
		return
	for(var/obj/item/gun/gun in wearer.get_all_contents())
		var/colors = paint[gun.greyscale_config]
		if(colors && gun.greyscale_colors != colors)
			gun.set_greyscale(colors)

/// The ERT roboticist's sidearm: Nanotrasen navy with Robotics purple sights
/obj/item/gun/ballistic/automatic/pistol/sol/nanotrasen_ert
	greyscale_colors = "#3A3F4F#2A2F45#9C4FD8"

/datum/outfit/request_911/police/amas/post_equip(mob/living/carbon/human/human_to_equip, visuals_only = FALSE)
	. = ..()
	amas_paint_faction_guns(human_to_equip, AMAS_PAINT_SOLFED)
