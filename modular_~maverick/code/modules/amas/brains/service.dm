/// How long before the service unit offers the same person another drink
#define AMAS_SERVE_AGAIN (10 MINUTES)
/// Charge the service unit's synthesizers use for a glass and a drink
#define AMAS_SERVE_CHARGE (0.02 * STANDARD_CELL_CHARGE)

/**
 * The service cyborg: works the bar. It brings a drink to anyone who sits down at the bar or the cafeteria with a
 * table in front of them and nothing to drink, and busses the empty glasses off the tables between customers.
 * Its glass comes from its service synthesizer and its drink from its shakers, run off its own cell.
 */
/datum/amas_brain/service
	name = "Service unit"
	department = DEPARTMENT_SERVICE
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/serve_drink,
		/datum/amas_task/bus_tables,
		/datum/amas_task/patrol,
	)

/// The service unit keeps to the bar and the cafeteria, where its customers are
/datum/amas_brain/service/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(amas_is_bar_area(area_type))
			patrol_area_types += area_type
	return patrol_area_types

/// Whether an area is somewhere people sit down for a drink
/proc/amas_is_bar_area(area_type)
	if(!ispath(area_type))
		var/area/place = area_type
		area_type = place?.type
	return ispath(area_type, /area/station/service/bar) || ispath(area_type, /area/station/service/cafeteria)

/// What the service unit pours, as drink to the name it gives it
/datum/amas_globals/var/list/served_drinks = list(
	/datum/reagent/consumable/ethanol/beer = "beer",
	/datum/reagent/consumable/ethanol/wine = "glass of wine",
	/datum/reagent/consumable/ethanol/whiskey_cola = "whiskey cola",
	/datum/reagent/consumable/ethanol/screwdrivercocktail = "screwdriver",
	/datum/reagent/consumable/space_cola = "cola",
	/datum/reagent/consumable/orangejuice = "orange juice",
	/datum/reagent/consumable/lemonade = "lemonade",
	/datum/reagent/consumable/icetea = "iced tea",
	/datum/reagent/consumable/coffee = "coffee",
)

/datum/controller/subsystem/amas
	/// When the service unit last served each person, by ref
	var/list/served_at = list()

/// Whether someone already has a drink: in hand, or on the table by them
/proc/amas_has_drink(mob/living/carbon/human/person)
	for(var/obj/item/reagent_containers/cup/glass/drink in person.held_items)
		return TRUE
	for(var/obj/item/reagent_containers/cup/glass/drink in range(1, person))
		if(drink.reagents?.total_volume > 0)
			return TRUE
	return FALSE

/// The table in front of someone sitting down, which a drink goes on
/proc/amas_table_for(mob/living/carbon/human/person)
	if(!istype(person.buckled, /obj/structure/chair))
		return null
	var/obj/structure/table/ahead = locate() in get_step(person, person.dir)
	if(ahead)
		return ahead
	for(var/direction in GLOB.cardinals)
		var/obj/structure/table/beside = locate() in get_step(person, direction)
		if(beside)
			return beside
	return null

/**
 * Serves someone sitting at the bar a drink: a glass from the synthesizer, filled from the shakers, set on the table
 * in front of them. Only people, not other units, and once in a while each.
 */
/datum/amas_task/serve_drink
	name = "Serving a drink"
	work_time = 3 SECONDS
	/// The person the drink is for
	var/mob/living/carbon/human/customer

/datum/amas_task/serve_drink/Destroy()
	customer = null
	return ..()

/datum/amas_task/serve_drink/get_candidates()
	var/list/tables = list()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(!needs_serving(person))
			continue
		var/obj/structure/table/table = amas_table_for(person)
		if(table)
			tables[table] = person
	return tables

/// Whether someone is a customer waiting on a drink
/datum/amas_task/serve_drink/proc/needs_serving(mob/living/carbon/human/person)
	if(person.stat != STABLE || !person.client || !is_station_level(person.z) || SSamas.brain_of(person))
		return FALSE
	if(!amas_is_bar_area(get_area(person)))
		return FALSE
	if(world.time < SSamas.served_at[REF(person)] + AMAS_SERVE_AGAIN)
		return FALSE
	return !amas_has_drink(person)

/datum/amas_task/serve_drink/pick_target()
	var/list/tables = get_candidates()
	var/closest = INFINITY
	for(var/obj/structure/table/table as anything in tables)
		if(!brain.is_reachable(table))
			continue
		var/distance = get_dist(brain.body, table)
		if(distance < closest)
			closest = distance
			target = table
			customer = tables[table]
	return !isnull(target)

/datum/amas_task/serve_drink/still_needed()
	return !QDELETED(target) && !QDELETED(customer) && needs_serving(customer) && amas_table_for(customer) == target

/datum/amas_task/serve_drink/claim_key()
	return customer

/datum/amas_task/serve_drink/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] whirs, printing a glass and mixing a drink."))

/datum/amas_task/serve_drink/do_job(mob/living/worker)
	var/mob/living/silicon/robot/unit = worker
	if(istype(unit) && !unit.cell?.use(AMAS_SERVE_CHARGE))
		return
	var/drink_type = pick(GLOB.amas.served_drinks)
	var/drink_name = GLOB.amas.served_drinks[drink_type]
	var/obj/item/reagent_containers/cup/glass/drinkingglass/glass = new(get_turf(target))
	glass.reagents.add_reagent(drink_type, 30)
	playsound(target, 'sound/machines/click.ogg', 30, TRUE)
	SSamas.served_at[REF(customer)] = world.time
	worker.say(brain.amas_line("serve_drink", list("%DRINK%" = drink_name, "%NAME%" = first_name(customer.real_name))))
	brain.log_activity("Served [customer.real_name] a [drink_name] at [get_area_name(target, TRUE)].")

/datum/amas_task/serve_drink/describe()
	return "serving [customer] a drink at [get_area_name(target, TRUE)]"

/// Takes the empty glasses off the bar's tables between customers
/datum/amas_task/bus_tables
	name = "Bussing tables"
	work_time = 1 SECONDS

/datum/amas_task/bus_tables/get_candidates()
	var/list/glasses = list()
	for(var/obj/item/reagent_containers/cup/glass/glass in view(world.view, brain.body))
		if(isturf(glass.loc) && (locate(/obj/structure/table) in glass.loc))
			glasses += glass
	return glasses

/datum/amas_task/bus_tables/needs_job(obj/item/reagent_containers/cup/glass/glass)
	if(glass.reagents?.total_volume > 0 || !amas_is_bar_area(get_area(glass)))
		return FALSE
	// Not a glass someone is sitting right by
	for(var/mob/living/carbon/human/person in range(1, glass))
		if(person.client && person.stat == STABLE)
			return FALSE
	return TRUE

/datum/amas_task/bus_tables/do_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] clears [target] from the table."))
	qdel(target)

/datum/amas_task/bus_tables/describe()
	return "clearing empty glasses in [get_area_name(target, TRUE)]"

#undef AMAS_SERVE_AGAIN
#undef AMAS_SERVE_CHARGE
