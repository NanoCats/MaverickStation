#define BOTANY_FETCH_SEED "fetch"
#define BOTANY_PLANT_SEED "plant"

/**
 * The botanist automaton: grows what the kitchen needs.
 *
 * It harvests ripe trays, clears dead plants, and waters, feeds and weeds trays in hydroponics.
 * Empty trays get planted with whatever the kitchen is shortest on. While a cook is aboard it keeps
 * the staples a kitchen goes through in stock, counting what is already in the produce fridges and
 * what is still growing. A cook, or anyone talking to botany, can ask for a crop by name, by voice
 * or over the radio, and it grows extra of that.
 *
 * Seeds come from its own harvests first, like a botanist with a seed extractor, then from the
 * MegaSeed Servitor. Produce goes to a smartfridge in the kitchen, or the one in hydroponics.
 */
/datum/amas_brain/botany
	name = "Botanist automaton"
	department = DEPARTMENT_SERVICE
	task_types = list(
		/datum/amas_task/fuel_biomass,
		/datum/amas_task/harvest_tray,
		/datum/amas_task/clear_dead_tray,
		/datum/amas_task/tend_tray,
		/datum/amas_task/deliver_produce/full_bag,
		/datum/amas_task/compost_surplus,
		/datum/amas_task/gather_produce,
		/datum/amas_task/plant_tray,
		/datum/amas_task/deliver_produce,
		/datum/amas_task/patrol,
	)
	/// Crops the kitchen asked for by name: seed type to the world.time the request runs out
	var/list/requests = list()

/datum/amas_brain/botany/register_body()
	. = ..()
	RegisterSignal(body, COMSIG_MOVABLE_HEAR, PROC_REF(on_hear))

/datum/amas_brain/botany/setup_body()
	if(get_bag())
		return
	var/obj/item/storage/bag/plants/bag = new(body.drop_location())
	if(body.equip_to_storage(bag, ITEM_SLOT_BACK, indirect_action = TRUE))
		return
	if(!body.put_in_hands(bag))
		log_activity("No room for a plant bag. Left it on the floor.")

/// Botanists keep to hydroponics and the kitchen they supply. The public garden is not theirs.
/datum/amas_brain/botany/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/service/hydroponics/garden) || amas_abandoned_area(area_type))
			continue
		if(ispath(area_type, /area/station/service/hydroponics) || ispath(area_type, /area/station/service/kitchen))
			patrol_area_types += area_type
	return length(patrol_area_types) ? patrol_area_types : ..()

/// Inventory queries must never replace a lost bag or its contents.
/datum/amas_brain/botany/proc/get_bag()
	return locate(/obj/item/storage/bag/plants) in body.get_all_contents()

/// Whether the bag has room for a whole harvest. A harvest that does not fit lands on the floor and stays there.
/datum/amas_brain/botany/proc/bag_has_room(room = AMAS_BOTANY_HARVEST_ROOM)
	var/obj/item/storage/bag/plants/bag = get_bag()
	// No bag yet, like right after losing it: setup_body hands out a new one, harvests wait for it
	if(isnull(bag))
		return FALSE
	return length(bag.contents) + room <= bag.atom_storage.max_slots

/// The produce in the bag, waiting to go to the kitchen
/datum/amas_brain/botany/proc/carried_produce()
	var/list/produce = list()
	var/obj/item/storage/bag/plants/bag = get_bag()
	if(!bag)
		return produce
	for(var/obj/item/food/grown/item in bag)
		produce += item
	return produce

/// A seed in the bag that grows this crop, or null
/datum/amas_brain/botany/proc/find_kept_seed(crop)
	var/product = amas_crop_product(crop)
	var/obj/item/storage/bag/plants/bag = get_bag()
	if(!bag)
		return null
	for(var/obj/item/seeds/seed in bag)
		if(ispath(seed.product, product) && !(seed.seed_flags & NO_PLANTING))
			return seed
	return null

/// Keeps a seed back from a tray before harvesting it, if it is a crop the kitchen uses and the bag is short of them
/datum/amas_brain/botany/proc/keep_seed_from(obj/machinery/hydroponics/tray)
	var/crop = amas_crop_for_seed(tray.myseed)
	if(isnull(crop))
		return
	var/product = amas_crop_product(crop)
	var/kept = 0
	var/obj/item/storage/bag/plants/bag = get_bag()
	if(!bag)
		return null
	for(var/obj/item/seeds/seed in bag)
		if(ispath(seed.product, product))
			kept++
	if(kept >= AMAS_BOTANY_KEEP_SEEDS)
		return
	var/obj/item/seeds/copy = tray.myseed.Copy()
	copy.forceMove(body.drop_location())
	if(!bag.atom_storage.attempt_insert(copy, body, override = TRUE, messages = FALSE))
		qdel(copy)

/// How many of each crop the kitchen wants on hand: the staples (half as many with no cook aboard), plus anything asked for
/datum/amas_brain/botany/proc/get_crop_targets()
	var/list/targets = GLOB.amas.kitchen_staples.Copy()
	if(!amas_station_has_cook())
		for(var/crop in targets)
			targets[crop] = CEILING(targets[crop] / 2, 1)
	for(var/crop in requests.Copy())
		if(requests[crop] < world.time)
			requests -= crop
			continue
		targets[crop] += AMAS_BOTANY_REQUEST_AMOUNT
	return targets

/// Each crop the kitchen is short of, with how many it is short, after counting stock and what is already growing
/datum/amas_brain/botany/proc/crop_shortfall()
	var/list/targets = get_crop_targets()
	var/list/shortfall = list()
	if(!length(targets))
		return shortfall
	var/list/stock = amas_kitchen_stock(targets)
	var/list/growing = amas_crops_growing(targets)
	for(var/crop in targets)
		var/short = targets[crop] - stock[crop] - growing[crop] * AMAS_BOTANY_EXPECTED_YIELD
		if(short > 0)
			shortfall[crop] = short
	return shortfall

/// The crop to plant next: the one the kitchen is shortest on that we have a seed for, or null
/datum/amas_brain/botany/proc/pick_crop()
	var/list/shortfall = crop_shortfall()
	var/best
	var/best_short = 0
	for(var/crop in shortfall)
		var/short = shortfall[crop]
		if(short <= best_short)
			continue
		if(isnull(find_kept_seed(crop)) && isnull(find_seed_vendor(crop)))
			continue
		best = crop
		best_short = short
	return best

/// The closest working seed vendor on our level that has this seed in stock, or null
/datum/amas_brain/botany/proc/find_seed_vendor(crop)
	var/obj/machinery/vending/hydroseeds/closest
	var/closest_distance = INFINITY
	for(var/obj/machinery/vending/hydroseeds/vendor as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/vending/hydroseeds))
		if(vendor.z != body.z || !is_station_level(vendor.z) || (vendor.machine_stat & (NOPOWER|BROKEN)) || !is_reachable(vendor))
			continue
		if(isnull(amas_seed_record(vendor, crop)))
			continue
		var/distance = get_dist(body, vendor)
		if(distance < closest_distance)
			closest_distance = distance
			closest = vendor
	return closest

/// Listens for the kitchen asking for a crop, by voice or over the radio
/datum/amas_brain/botany/proc/on_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	var/atom/movable/speaker = hearing_args[HEARING_SPEAKER]
	if(istype(speaker, /atom/movable/virtualspeaker))
		var/atom/movable/virtualspeaker/virtual = speaker
		speaker = virtual.source
	if(!isliving(speaker) || speaker == body || (speaker in SSamas.automatons) || !can_work())
		return
	var/list/crops = amas_crops_in_message(hearing_args[HEARING_RAW_MESSAGE], amas_is_cook(speaker))
	if(!length(crops))
		return
	var/list/names = list()
	for(var/crop in crops)
		requests[crop] = world.time + AMAS_BOTANY_REQUEST_TIME
		names += amas_crop_name(crop)
	log_activity("[speaker] asked for [english_list(names)].")
	var/frequency = hearing_args[HEARING_RADIO_FREQ]
	var/prefix = ""
	if(frequency)
		prefix = frequency == FREQ_SERVICE ? ".[RADIO_KEY_SERVICE] " : "; "
	INVOKE_ASYNC(body, TYPE_PROC_REF(/atom/movable, say), "[prefix]Got it, I'll grow [english_list(names)] for the kitchen.")

/// Drops requests the kitchen now has enough of, and tells the kitchen they are in
/datum/amas_brain/botany/proc/check_requests(obj/machinery/smartfridge/fridge)
	if(!length(requests))
		return
	var/list/stock = amas_kitchen_stock(requests)
	var/list/names = list()
	for(var/crop in requests.Copy())
		if(stock[crop] >= AMAS_BOTANY_REQUEST_AMOUNT)
			requests -= crop
			names += amas_crop_name(crop)
	if(length(names))
		INVOKE_ASYNC(body, TYPE_PROC_REF(/atom/movable, say), "Fresh [english_list(names)] in [fridge] in [get_area_name(fridge, TRUE)].")

/// Crops a kitchen goes through, and how many of each a botanist automaton keeps in stock (half as many with no cook aboard)
/datum/amas_globals/var/list/kitchen_staples = list(
	/obj/item/seeds/wheat = 6,
	/obj/item/seeds/tomato = 4,
	/obj/item/seeds/potato = 4,
	/obj/item/seeds/cabbage = 3,
	/obj/item/seeds/carrot = 3,
	/obj/item/seeds/onion = 3,
	/obj/item/seeds/wheat/rice = 3,
	/obj/item/seeds/corn = 2,
	/obj/item/seeds/apple = 2,
	/obj/item/seeds/banana = 2,
	/obj/item/seeds/sugarcane = 2,
)

/// Words the kitchen can use to ask for a crop, and the seed that grows it
/datum/amas_globals/var/list/crop_words = list(
	"wheat" = /obj/item/seeds/wheat,
	"flour" = /obj/item/seeds/wheat,
	"tomato" = /obj/item/seeds/tomato,
	"tomatoes" = /obj/item/seeds/tomato,
	"potato" = /obj/item/seeds/potato,
	"potatoes" = /obj/item/seeds/potato,
	"cabbage" = /obj/item/seeds/cabbage,
	"cabbages" = /obj/item/seeds/cabbage,
	"lettuce" = /obj/item/seeds/cabbage,
	"carrot" = /obj/item/seeds/carrot,
	"carrots" = /obj/item/seeds/carrot,
	"onion" = /obj/item/seeds/onion,
	"onions" = /obj/item/seeds/onion,
	"rice" = /obj/item/seeds/wheat/rice,
	"corn" = /obj/item/seeds/corn,
	"apple" = /obj/item/seeds/apple,
	"apples" = /obj/item/seeds/apple,
	"banana" = /obj/item/seeds/banana,
	"bananas" = /obj/item/seeds/banana,
	"sugar" = /obj/item/seeds/sugarcane,
	"sugarcane" = /obj/item/seeds/sugarcane,
	"chili" = /obj/item/seeds/chili,
	"chilis" = /obj/item/seeds/chili,
	"chilies" = /obj/item/seeds/chili,
	"chillies" = /obj/item/seeds/chili,
	"soy" = /obj/item/seeds/soya,
	"soya" = /obj/item/seeds/soya,
	"soybeans" = /obj/item/seeds/soya,
	"garlic" = /obj/item/seeds/garlic,
	"berry" = /obj/item/seeds/berry,
	"berries" = /obj/item/seeds/berry,
	"lemon" = /obj/item/seeds/lemon,
	"lemons" = /obj/item/seeds/lemon,
	"lime" = /obj/item/seeds/lime,
	"limes" = /obj/item/seeds/lime,
	"orange" = /obj/item/seeds/orange,
	"oranges" = /obj/item/seeds/orange,
	"pumpkin" = /obj/item/seeds/pumpkin,
	"pumpkins" = /obj/item/seeds/pumpkin,
	"eggplant" = /obj/item/seeds/eggplant,
	"eggplants" = /obj/item/seeds/eggplant,
	"grape" = /obj/item/seeds/grape,
	"grapes" = /obj/item/seeds/grape,
	"watermelon" = /obj/item/seeds/watermelon,
	"watermelons" = /obj/item/seeds/watermelon,
)

/datum/controller/subsystem/amas
	/// Words that show someone is talking to botany, so a crop they name is a request (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/botany_call_words = list("botany", "botanist", "botanists", "hydroponics", "hydro", "gardener", "garden", "farmer")

/datum/controller/subsystem/amas
	/// Words that turn a cook naming a crop into a request (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/botany_ask_words = list("need", "needs", "want", "more", "grow", "send", "bring", "please", "low", "short", "out", "some")

/// The crops a message asks botany for. Anyone can ask by talking to botany. A cook only has to ask for a crop.
/proc/amas_crops_in_message(message, from_cook = FALSE)
	var/list/words = splittext(LOWER_TEXT("[message]"), regex(@"[^a-z]+"))
	var/called = FALSE
	var/asked = FALSE
	var/list/crops = list()
	for(var/word in words)
		if(!length(word))
			continue
		if(word in SSamas.botany_call_words)
			called = TRUE
		if(word in SSamas.botany_ask_words)
			asked = TRUE
		var/crop = GLOB.amas.crop_words[word]
		if(crop)
			crops |= crop
	if(called || (from_cook && asked))
		return crops
	return list()

/// The crop this seed counts as, or null if the kitchen does not use it
/proc/amas_crop_for_seed(obj/item/seeds/seed)
	if(isnull(seed))
		return null
	for(var/crop in GLOB.amas.kitchen_staples)
		if(ispath(seed.product, amas_crop_product(crop)))
			return crop
	for(var/word in GLOB.amas.crop_words)
		var/crop = GLOB.amas.crop_words[word]
		if(ispath(seed.product, amas_crop_product(crop)))
			return crop
	return null

/// What a crop's seed grows into
/proc/amas_crop_product(crop)
	var/obj/item/seeds/seed_type = crop
	return initial(seed_type.product)

/// The everyday name of what a crop grows: "tomato"
/proc/amas_crop_name(crop)
	var/obj/item/product = amas_crop_product(crop)
	return product ? initial(product.name) : "produce"

/// Whether this person is the station's cook
/proc/amas_is_cook(mob/living/person)
	return istype(person?.mind?.assigned_role, /datum/job/cook)

/// Whether a living cook is aboard the station, so the kitchen needs its staples
/proc/amas_station_has_cook()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person.stat != DEAD && is_station_level(person.z) && amas_is_cook(person))
			return TRUE
	return FALSE

/proc/amas_in_hydroponics(atom/thing)
	return istype(get_area(thing), /area/station/service/hydroponics)

/proc/amas_in_kitchen(atom/thing)
	return istype(get_area(thing), /area/station/service/kitchen)

/// Every tray in hydroponics on the station, optionally only on one level
/proc/amas_farm_trays(z)
	var/list/trays = list()
	for(var/obj/machinery/hydroponics/tray as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/hydroponics))
		if((isnull(z) || tray.z == z) && tray.anchored && is_station_level(tray.z) && amas_in_hydroponics(tray) && !amas_tray_abandoned(tray))
			trays += tray
	return amas_own_bay_first(trays)

/**
 * The public garden and the soil out in maintenance are for the crew. A station with its own hydroponics bay farms
 * there. Snapshot 81: the botanist kept working the public garden and maintenance soil instead of its own trays.
 */
/proc/amas_own_bay_first(list/trays)
	var/list/own = list()
	for(var/obj/machinery/hydroponics/tray as anything in trays)
		if(!istype(get_area(tray), /area/station/service/hydroponics/garden))
			own += tray
	return length(own) ? own : trays

/proc/amas_tray_empty(obj/machinery/hydroponics/tray)
	return isnull(tray.myseed) && tray.plant_status == HYDROTRAY_NO_PLANT

/// Ripe and safe to pick. Replica pods hold people, so those are left for the crew.
/proc/amas_tray_harvestable(obj/machinery/hydroponics/tray)
	return !isnull(tray.myseed) && tray.plant_status == HYDROTRAY_PLANT_HARVESTABLE && !istype(tray.myseed, /obj/item/seeds/replicapod) && !tray.myseed.amas_weed

/// Weeds that took over an empty tray by themselves. Nobody planted them, so they get pulled, not picked.
/proc/amas_tray_weedy(obj/machinery/hydroponics/tray)
	return !isnull(tray.myseed) && tray.myseed.amas_weed

/obj/item/seeds
	/// Set when this seed grew from weeds taking over an empty tray, not from anyone planting it
	var/amas_weed = FALSE

/obj/machinery/hydroponics/weedinvasion()
	. = ..()
	if(myseed)
		myseed.amas_weed = TRUE

/proc/amas_tray_dead(obj/machinery/hydroponics/tray)
	return !isnull(tray.myseed) && tray.plant_status == HYDROTRAY_PLANT_DEAD

/// A live plant that is thirsty, hungry, weedy or full of pests. Trays on autogrow look after themselves.
/proc/amas_tray_needs_tending(obj/machinery/hydroponics/tray)
	if(isnull(tray.myseed) || tray.myseed.amas_weed || tray.plant_status == HYDROTRAY_PLANT_DEAD || tray.self_sustaining)
		return FALSE
	if(tray.waterlevel < tray.maxwater * AMAS_BOTANY_WATER_SHARE || tray.reagents.total_volume < tray.maxnutri * AMAS_BOTANY_NUTRIENT_SHARE)
		return TRUE
	return tray.weedlevel >= AMAS_BOTANY_PEST_LEVEL || tray.pestlevel >= AMAS_BOTANY_PEST_LEVEL

/// Waters a tray to the top, fills its nutrients with E-Z-Nutrient, and clears weeds and pests
/proc/amas_tend_tray(obj/machinery/hydroponics/tray)
	tray.set_waterlevel(tray.maxwater, update_icon = FALSE)
	var/missing = tray.reagents.maximum_volume - tray.reagents.total_volume
	if(missing >= 1)
		tray.reagents.add_reagent(/datum/reagent/plantnutriment/eznutriment, missing)
	tray.set_weedlevel(0, update_icon = FALSE)
	tray.set_pestlevel(0, update_icon = FALSE)
	tray.update_appearance()

/// Produce smartfridges the kitchen can reach: those in the kitchen first, then those in hydroponics
/proc/amas_produce_fridges(z)
	var/list/kitchen = list()
	var/list/hydroponics = list()
	for(var/obj/machinery/smartfridge/fridge as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/smartfridge))
		if(fridge.type != /obj/machinery/smartfridge && !istype(fridge, /obj/machinery/smartfridge/food))
			continue
		if(!is_station_level(fridge.z) || (!isnull(z) && fridge.z != z))
			continue
		if(amas_in_kitchen(fridge))
			kitchen += fridge
		else if(amas_in_hydroponics(fridge))
			hydroponics += fridge
	return kitchen + hydroponics

/// How much of each crop the kitchen has: in the produce fridges, and in botanist automatons' bags on the way there
/proc/amas_kitchen_stock(list/crops)
	var/list/stock = list()
	var/list/holders = amas_produce_fridges()
	for(var/datum/amas_brain/botany/botanist in SSamas.all_brains())
		var/obj/item/storage/bag/plants/bag = botanist.get_bag()
		if(bag)
			holders += bag
	for(var/atom/holder as anything in holders)
		for(var/obj/item/food/grown/produce in holder)
			for(var/crop in crops)
				if(istype(produce, amas_crop_product(crop)))
					stock[crop] += 1
					break
	return stock

/// How many trays in hydroponics are growing each crop
/proc/amas_crops_growing(list/crops)
	var/list/growing = list()
	for(var/obj/machinery/hydroponics/tray as anything in amas_farm_trays())
		if(isnull(tray.myseed) || tray.plant_status == HYDROTRAY_PLANT_DEAD)
			continue
		for(var/crop in crops)
			if(ispath(tray.myseed.product, amas_crop_product(crop)))
				growing[crop] += 1
				break
	return growing

/// The vendor's stock record for this seed, if it has any left
/proc/amas_seed_record(obj/machinery/vending/vendor, crop)
	for(var/datum/data/vending_product/record as anything in vendor.product_records)
		if(record.product_path == crop && record.amount > 0)
			return record
	return null

/**
 * Picks a ripe tray. The produce goes in the bag, and a seed is kept back for replanting.
 */
/datum/amas_task/harvest_tray
	name = "Harvesting a tray"
	work_time = AMAS_BOTANY_WORK_TIME

/datum/amas_task/harvest_tray/get_candidates()
	var/datum/amas_brain/botany/botanist = brain
	if(!botanist.get_bag() || length(botanist.carried_produce()) >= AMAS_BOTANY_FULL_BAG)
		return list()
	var/list/targets = botanist.get_crop_targets()
	var/list/stock = amas_kitchen_stock(targets)
	var/list/ripe = list()
	var/needs_fuel = botanist.biomass_destination()
	for(var/obj/machinery/hydroponics/tray as anything in amas_farm_trays(brain.body.z))
		if(!amas_tray_harvestable(tray))
			continue
		var/crop = amas_crop_for_seed(tray.myseed)
		if(!targets[crop] || stock[crop] < targets[crop] || (needs_fuel && tray.myseed.product == amas_crop_product(crop)))
			ripe += tray
	return ripe

/datum/amas_task/harvest_tray/needs_job(obj/machinery/hydroponics/tray)
	var/datum/amas_brain/botany/botanist = brain
	// A ripe plant keeps until there is room for what it gives
	return amas_tray_harvestable(tray) && (!istype(botanist) || botanist.bag_has_room())

/datum/amas_task/harvest_tray/describe()
	var/obj/machinery/hydroponics/tray = target
	return "harvesting [tray?.myseed?.plantname || "a tray"] in [get_area_name(target, TRUE)]"

/datum/amas_task/harvest_tray/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts picking [target]."))

/datum/amas_task/harvest_tray/do_job(mob/living/worker)
	var/obj/machinery/hydroponics/tray = target
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(tray) || !istype(botanist) || !amas_tray_harvestable(tray))
		return
	var/obj/item/storage/bag/plants/bag = botanist.get_bag()
	if(!bag || length(botanist.carried_produce()) >= AMAS_BOTANY_FULL_BAG)
		return
	// A second botanist may have filled the order during the walk.
	var/crop = amas_crop_for_seed(tray.myseed)
	var/list/targets = botanist.get_crop_targets()
	if(targets[crop] && amas_kitchen_stock(targets)[crop] >= targets[crop] && !(botanist.biomass_destination() && tray.myseed.product == amas_crop_product(crop)))
		return
	var/plant_name = tray.myseed.plantname
	botanist.keep_seed_from(tray)
	var/list/harvest = tray.myseed.harvest(worker)
	var/bagged = 0
	// Food goes to the kitchen. Anything else the plant gives, like logs, is left by the tray for the crew.
	for(var/obj/item/food/grown/produce in harvest)
		if(!QDELETED(produce) && isturf(produce.loc) && bag.atom_storage.attempt_insert(produce, worker, messages = FALSE))
			bagged++
	brain.log_activity("Harvested [bagged] from [plant_name] in [get_area_name(tray, TRUE)].")

/**
 * Pulls a dead plant out of its tray so the tray can be planted again.
 */
/datum/amas_task/clear_dead_tray
	name = "Clearing a dead plant"
	work_time = AMAS_BOTANY_WORK_TIME

/datum/amas_task/clear_dead_tray/get_candidates()
	return amas_farm_trays(brain.body.z)

/datum/amas_task/clear_dead_tray/needs_job(obj/machinery/hydroponics/tray)
	return amas_tray_dead(tray) || amas_tray_weedy(tray)

/datum/amas_task/clear_dead_tray/describe()
	var/obj/machinery/hydroponics/tray = target
	if(istype(tray) && amas_tray_weedy(tray))
		return "pulling weeds in [get_area_name(target, TRUE)]"
	return "clearing a dead plant in [get_area_name(target, TRUE)]"

/datum/amas_task/clear_dead_tray/do_job(mob/living/worker)
	var/obj/machinery/hydroponics/tray = target
	if(!istype(tray) || !needs_job(tray))
		return
	var/weedy = amas_tray_weedy(tray)
	var/plant_name = tray.myseed.plantname
	tray.set_seed(null)
	tray.set_weedlevel(0, update_icon = FALSE)
	tray.update_appearance()
	if(weedy)
		worker.visible_message(span_notice("[worker] rips the [plant_name] out of [tray]."))
		brain.log_activity("Pulled weeds ([plant_name]) out of a tray in [get_area_name(tray, TRUE)].")
	else
		worker.visible_message(span_notice("[worker] pulls the dead plant out of [tray]."))

/**
 * Waters, feeds and weeds a tray, and sprays its pests.
 */
/datum/amas_task/tend_tray
	name = "Tending a tray"
	work_time = AMAS_BOTANY_TEND_TIME

/datum/amas_task/tend_tray/get_candidates()
	return amas_farm_trays(brain.body.z)

/datum/amas_task/tend_tray/needs_job(obj/machinery/hydroponics/tray)
	return amas_tray_needs_tending(tray)

/datum/amas_task/tend_tray/describe()
	var/obj/machinery/hydroponics/tray = target
	return "tending [tray?.myseed?.plantname || "a tray"] in [get_area_name(target, TRUE)]"

/datum/amas_task/tend_tray/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts watering and weeding [target]."))

/datum/amas_task/tend_tray/do_job(mob/living/worker)
	var/obj/machinery/hydroponics/tray = target
	if(!istype(tray))
		return
	amas_tend_tray(tray)
	playsound(tray, 'sound/effects/slosh.ogg', 25, TRUE)

/**
 * Plants an empty tray with the crop the kitchen is shortest on.
 * With no seed of it in the bag, it gets one from the MegaSeed Servitor first.
 */
/datum/amas_task/plant_tray
	name = "Planting a crop"
	work_time = AMAS_BOTANY_WORK_TIME
	continuous = TRUE
	/// The tray we are planting
	var/obj/machinery/hydroponics/tray
	/// The seed type of the crop we are planting
	var/crop
	var/stage = BOTANY_PLANT_SEED

/datum/amas_task/plant_tray/Destroy()
	tray = null
	return ..()

/datum/amas_task/plant_tray/get_candidates()
	return amas_farm_trays(brain.body.z)

/datum/amas_task/plant_tray/needs_job(obj/machinery/hydroponics/candidate)
	return amas_tray_empty(candidate)

/datum/amas_task/plant_tray/pick_target()
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(botanist) || !botanist.get_bag())
		return FALSE
	var/wanted = botanist.pick_crop()
	if(isnull(wanted) || !..())
		target = null
		return FALSE
	tray = target
	crop = wanted
	if(botanist.find_kept_seed(crop))
		stage = BOTANY_PLANT_SEED
		return TRUE
	var/obj/machinery/vending/hydroseeds/vendor = botanist.find_seed_vendor(crop)
	if(isnull(vendor))
		tray = null
		target = null
		return FALSE
	stage = BOTANY_FETCH_SEED
	target = vendor
	return TRUE

/datum/amas_task/plant_tray/still_needed()
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(botanist) || QDELETED(tray) || QDELETED(target) || isnull(crop) || !amas_tray_empty(tray))
		return FALSE
	if(stage == BOTANY_FETCH_SEED)
		var/obj/machinery/vending/vendor = target
		return istype(vendor) && !isnull(amas_seed_record(vendor, crop))
	return target == tray && !isnull(botanist.find_kept_seed(crop))

/datum/amas_task/plant_tray/describe()
	if(stage == BOTANY_FETCH_SEED)
		return "getting [amas_crop_name(crop)] seeds from [target || "a seed vendor"]"
	return "planting [amas_crop_name(crop)] in [get_area_name(tray || target, TRUE) || "a tray"]"

/datum/amas_task/plant_tray/do_job(mob/living/worker)
	if(stage == BOTANY_FETCH_SEED)
		fetch_seed(worker)
	else
		plant(worker)

/// We are at the vendor: take a seed packet and head for the tray
/datum/amas_task/plant_tray/proc/fetch_seed(mob/living/worker)
	var/datum/amas_brain/botany/botanist = brain
	var/obj/machinery/vending/vendor = target
	var/datum/data/vending_product/record = amas_seed_record(vendor, crop)
	var/obj/item/storage/bag/plants/bag = botanist.get_bag()
	if(isnull(record) || !bag)
		target = null
		return
	var/obj/item/seeds/seed = vendor.dispense(record, worker.drop_location())
	if(isnull(seed) || !bag.atom_storage.attempt_insert(seed, worker, override = TRUE, messages = FALSE))
		target = null
		return
	worker.visible_message(span_notice("[worker] gets [seed] from [vendor]."))
	stage = BOTANY_PLANT_SEED
	target = tray
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/// We are at the tray: plant the seed, then water and feed it
/datum/amas_task/plant_tray/proc/plant(mob/living/worker)
	var/datum/amas_brain/botany/botanist = brain
	var/obj/item/seeds/seed = botanist.find_kept_seed(crop)
	if(isnull(seed) || !amas_tray_empty(tray))
		target = null
		return
	seed.forceMove(tray)
	SEND_SIGNAL(seed, COMSIG_SEED_ON_PLANTED, tray)
	tray.set_seed(seed)
	tray.set_plant_health(seed.endurance)
	tray.lastcycle = world.time
	amas_tend_tray(tray)
	worker.visible_message(span_notice("[worker] plants [seed] in [tray] and waters it."))
	brain.log_activity("Planted [amas_crop_name(crop)] in [get_area_name(tray, TRUE)].")
	target = null

/datum/amas_task/plant_tray/on_end(mob/living/worker)
	tray = null
	stage = BOTANY_PLANT_SEED

/**
 * Takes the produce in the bag to a produce fridge, the kitchen's if there is one.
 */
/datum/amas_task/deliver_produce
	name = "Bringing produce to the kitchen"
	work_time = AMAS_BOTANY_WORK_TIME

/// Only when the bag is full, so ripe trays do not keep the kitchen waiting
/datum/amas_task/deliver_produce/full_bag
	name = "Bringing a full bag to the kitchen"

/datum/amas_task/deliver_produce/get_candidates()
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(botanist) || !length(botanist.carried_produce()))
		return list()
	return amas_produce_fridges(brain.body.z)

/datum/amas_task/deliver_produce/full_bag/get_candidates()
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(botanist) || length(botanist.carried_produce()) < AMAS_BOTANY_FULL_BAG)
		return list()
	return ..()

/// Prefer the kitchen, then balance deliveries across working fridges in that department.
/datum/amas_task/deliver_produce/pick_target()
	var/best_load = INFINITY
	for(var/obj/machinery/smartfridge/fridge as anything in get_candidates())
		if(!brain.is_reachable(fridge) || !needs_job(fridge))
			continue
		var/load_fraction = fridge.visible_items() / fridge.max_n_of_items
		if(!amas_in_kitchen(fridge))
			load_fraction += 1
		if(load_fraction < best_load)
			target = fridge
			best_load = load_fraction
	return !isnull(target)

/datum/amas_task/deliver_produce/needs_job(obj/machinery/smartfridge/fridge)
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(fridge) || fridge.machine_stat || fridge.panel_open || fridge.visible_items() >= fridge.max_n_of_items)
		return FALSE
	return istype(botanist) && length(botanist.carried_produce())

/datum/amas_task/deliver_produce/describe()
	return "bringing produce to [target || "the kitchen"] in [get_area_name(target, TRUE)]"

/datum/amas_task/deliver_produce/do_job(mob/living/worker)
	var/datum/amas_brain/botany/botanist = brain
	var/obj/machinery/smartfridge/fridge = target
	if(!istype(botanist) || !istype(fridge))
		return
	var/loaded = 0
	for(var/obj/item/food/grown/produce as anything in botanist.carried_produce())
		if(fridge.visible_items() >= fridge.max_n_of_items)
			break
		// Anything the fridge refuses would keep us coming back, so it goes on the floor for the crew
		if(!fridge.can_load_item(produce))
			produce.amas_left_out = TRUE
			produce.forceMove(worker.drop_location())
			continue
		if(fridge.load(produce, worker))
			loaded++
	SStgui.update_uis(fridge)
	fridge.update_appearance()
	if(!loaded)
		return
	worker.visible_message(span_notice("[worker] loads [fridge] with fresh produce."))
	brain.log_activity("Put [loaded] produce in [fridge] in [get_area_name(fridge, TRUE)].")
	botanist.check_requests(fridge)

/// Set on produce a fridge would not take, which was left out for the crew. It is not picked up again.
/obj/item/food/grown/var/amas_left_out = FALSE

/**
 * Picks up produce lying loose in hydroponics, like a harvest that spilled or a pile someone left, so it goes to the
 * kitchen or the biogenerator instead of rotting on the floor.
 */
/datum/amas_task/gather_produce
	name = "Picking up produce"
	work_time = 1 SECONDS

/datum/amas_task/gather_produce/get_candidates()
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(botanist) || !botanist.bag_has_room(1))
		return list()
	var/list/found = list()
	for(var/obj/item/food/grown/produce in view(AMAS_JANITOR_NOTICE_RANGE, brain.body))
		found += produce
	return found

/datum/amas_task/gather_produce/needs_job(obj/item/food/grown/produce)
	return !produce.amas_left_out && isturf(produce.loc) && amas_in_hydroponics(produce)

/datum/amas_task/gather_produce/describe()
	return "picking up produce in [get_area_name(target, TRUE)]"

/datum/amas_task/gather_produce/do_job(mob/living/worker)
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(botanist))
		return
	var/obj/item/storage/bag/plants/bag = botanist.get_bag()
	if(!bag)
		return
	var/bagged = 0
	for(var/obj/item/food/grown/produce in range(1, worker))
		if(!needs_job(produce))
			continue
		if(!bag.atom_storage.attempt_insert(produce, worker, messages = FALSE))
			break
		bagged++
	if(!bagged)
		return
	worker.visible_message(span_notice("[worker] gathers [bagged == 1 ? "a piece" : "[bagged] pieces"] of produce off the floor."))
	brain.log_activity("Picked up [bagged] produce in [get_area_name(worker, TRUE)].")

/**
 * With every produce fridge full, the surplus goes into the biogenerator, the way a botanist turns extra crops into
 * biomass for nutrients and supplies. The bag then has room for the next harvest.
 */
/datum/amas_task/compost_surplus
	name = "Composting surplus produce"
	work_time = AMAS_BOTANY_WORK_TIME

/datum/amas_task/compost_surplus/get_candidates()
	var/datum/amas_brain/botany/botanist = brain
	if(!istype(botanist) || length(botanist.carried_produce()) < AMAS_BOTANY_FULL_BAG)
		return list()
	// Food that still fits in a fridge goes there first
	for(var/obj/machinery/smartfridge/fridge as anything in amas_produce_fridges(brain.body.z))
		if(!fridge.machine_stat && fridge.visible_items() < fridge.max_n_of_items && brain.is_reachable(fridge))
			return list()
	var/list/found = list()
	for(var/obj/machinery/biogenerator/biogen as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/biogenerator))
		if(is_station_level(biogen.z) && amas_in_hydroponics(biogen))
			found += biogen
	return found

/datum/amas_task/compost_surplus/needs_job(obj/machinery/biogenerator/biogen)
	return !biogen.machine_stat && !biogen.panel_open && biogen.get_content_count() < biogen.max_items

/datum/amas_task/compost_surplus/describe()
	return "putting surplus produce in [target || "the biogenerator"] in [get_area_name(target, TRUE)]"

/datum/amas_task/compost_surplus/do_job(mob/living/worker)
	var/datum/amas_brain/botany/botanist = brain
	var/obj/machinery/biogenerator/biogen = target
	if(!istype(botanist) || !istype(biogen) || !needs_job(biogen))
		return
	var/fed = 0
	for(var/obj/item/food/grown/produce as anything in botanist.carried_produce())
		if(biogen.get_content_count() >= biogen.max_items)
			break
		produce.forceMove(biogen)
		fed++
	if(!fed)
		return
	biogen.get_content_count()
	if(!biogen.processing)
		biogen.start_process()
	SStgui.update_uis(biogen)
	worker.visible_message(span_notice("[worker] tips surplus produce into [biogen] and starts it up."))
	brain.log_activity("Put [fed] surplus produce in [biogen]: the produce fridges are full.")

#undef BOTANY_FETCH_SEED
#undef BOTANY_PLANT_SEED

/// Carry small batches and stop at the full mark on the machine display.
#define AMAS_BIOMASS_BATCH 5

/datum/amas_brain/botany/proc/biomass_destination()
	var/obj/machinery/biogenerator/best
	var/lowest_fill = INFINITY
	var/list/claimed = SSamas.claimed_targets(/datum/amas_task/fuel_biomass, src)
	for(var/obj/machinery/biogenerator/machine as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/biogenerator))
		if(machine.z != body.z || !is_station_level(machine.z) || claimed[machine] || !is_reachable(machine))
			continue
		if(!amas_biomass_ready(machine))
			continue
		var/fill = machine.biomass / machine.max_visual_biomass
		if(!best || fill < lowest_fill || (fill == lowest_fill && get_dist(body, machine) < get_dist(body, best)))
			lowest_fill = fill
			best = machine
	return best

/// Do not start a batch someone else loaded. Portable printers may operate unanchored.
/proc/amas_biomass_ready(obj/machinery/biogenerator/machine)
	if(QDELETED(machine) || !isturf(machine.loc) || machine.machine_stat || machine.panel_open || machine.processing)
		return FALSE
	if(istype(get_area(machine), /area/station/service/hydroponics/garden) || (!amas_in_hydroponics(machine) && !amas_in_kitchen(machine)))
		return FALSE
	return machine.max_visual_biomass > 0 && machine.biomass < machine.max_visual_biomass && machine.max_items > 0 && !machine.get_content_count()

/// Count physical stock in working fridges and our own bag. Never rely on another worker's delivery.
/datum/amas_brain/botany/proc/spare_produce(atom/source)
	var/list/spares = list()
	var/list/targets = get_crop_targets()
	var/list/holders = list()
	var/obj/item/storage/bag/plants/bag = get_bag()
	if(!bag || !source)
		return spares
	holders += bag
	for(var/obj/machinery/smartfridge/fridge as anything in amas_produce_fridges(body.z))
		if(!fridge.machine_stat && !fridge.panel_open)
			holders += fridge
	if(!(source in holders))
		return spares
	var/list/counts = list()
	for(var/atom/holder as anything in holders)
		for(var/obj/item/food/grown/produce in holder)
			counts[produce.type] += 1
	for(var/obj/item/food/grown/produce in source)
		if(!produce.reagents?.get_reagent_amount(/datum/reagent/consumable/nutriment, type_check = REAGENT_PARENT_TYPE))
			continue
		for(var/crop in targets)
			if(produce.type != amas_crop_product(crop))
				continue
			if(counts[produce.type] > targets[crop])
				spares += produce
				counts[produce.type]--
			break
		if(length(spares) >= AMAS_BIOMASS_BATCH)
			break
	return spares

/datum/amas_task/fuel_biomass
	name = "Feeding a biogenerator"
	work_time = AMAS_BOTANY_WORK_TIME

/datum/amas_task/fuel_biomass/pick_target()
	var/datum/amas_brain/botany/botanist = brain
	var/obj/item/storage/bag/plants/bag = botanist.get_bag()
	if(!bag)
		return FALSE
	var/obj/machinery/biogenerator/machine = botanist.biomass_destination()
	if(!machine)
		return FALSE
	if(length(botanist.spare_produce(bag)))
		target = machine
		return TRUE
	if(length(botanist.carried_produce()))
		return FALSE
	var/list/claimed = SSamas.claimed_targets(type, brain)
	for(var/obj/machinery/smartfridge/fridge as anything in amas_produce_fridges(brain.body.z))
		if(amas_in_hydroponics(fridge) && !claimed[fridge] && brain.is_reachable(fridge) && length(botanist.spare_produce(fridge)))
			target = fridge
			return TRUE
	return FALSE

/datum/amas_task/fuel_biomass/needs_job(atom/candidate)
	var/datum/amas_brain/botany/botanist = brain
	if(!botanist.get_bag() || candidate.z != brain.body.z)
		return FALSE
	if(istype(candidate, /obj/machinery/smartfridge))
		var/obj/machinery/smartfridge/fridge = candidate
		return amas_in_hydroponics(fridge) && !fridge.machine_stat && !fridge.panel_open
	return istype(candidate, /obj/machinery/biogenerator) && amas_biomass_ready(candidate)

/datum/amas_task/fuel_biomass/describe()
	return istype(target, /obj/machinery/smartfridge) ? "collecting surplus produce from [target]" : "loading surplus produce into [target]"

/datum/amas_task/fuel_biomass/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts [describe()]."))

/datum/amas_task/fuel_biomass/do_job(mob/living/worker)
	if(QDELETED(target) || !worker.Adjacent(target) || !needs_job(target))
		return
	var/datum/amas_brain/botany/botanist = brain
	var/obj/item/storage/bag/plants/bag = botanist.get_bag()
	if(!bag)
		return
	var/loaded = 0
	if(istype(target, /obj/machinery/smartfridge))
		var/obj/machinery/smartfridge/fridge = target
		if(!botanist.biomass_destination())
			return
		for(var/obj/item/food/grown/produce as anything in botanist.spare_produce(fridge))
			if(!bag.atom_storage.attempt_insert(produce, worker, messages = FALSE))
				break
			fridge.use_energy(fridge.active_power_usage)
			loaded++
		if(loaded)
			if(fridge.vend_sound)
				playsound(fridge, fridge.vend_sound, 50, TRUE)
			fridge.update_appearance()
			worker.visible_message(span_notice("[worker] bags [loaded] surplus crops from [fridge]."))
		else
			brain.skip_until[REF(fridge)] = world.time + AMAS_CANCEL_SKIP_TIME
		return
	var/obj/machinery/biogenerator/machine = target
	// Mirror convert_to_biomass for the estimate only. The machine does the conversion.
	var/projected = machine.biomass
	for(var/obj/item/food/grown/produce as anything in botanist.spare_produce(bag))
		if(loaded >= machine.max_items || projected >= machine.max_visual_biomass)
			break
		if(bag.atom_storage.attempt_remove(produce, machine))
			projected += ROUND_UP(produce.reagents.get_reagent_amount(/datum/reagent/consumable/nutriment, type_check = REAGENT_PARENT_TYPE)) * machine.productivity
			loaded++
	if(!loaded)
		brain.skip_until[REF(machine)] = world.time + AMAS_CANCEL_SKIP_TIME
		return
	machine.get_content_count()
	machine.start_process()
	worker.visible_message(span_notice("[worker] empties [loaded] surplus crops into [machine]."))
	brain.log_activity("Loaded [loaded] crops into [machine] in [get_area_name(machine, TRUE)].")

#undef AMAS_BIOMASS_BATCH

/**
 * Whether a tray stands in an abandoned garden or out in maintenance: boarded up rooms nobody farms. Round 70: Delta's
 * botanists kept walking to the abandoned garden and asking engineering to pull the planks off its door.
 */
/proc/amas_tray_abandoned(obj/machinery/hydroponics/tray)
	var/area/place = get_area(tray)
	return istype(place, /area/station/service/hydroponics/garden/abandoned) || istype(place, /area/station/maintenance) || amas_abandoned_area(place.type)
