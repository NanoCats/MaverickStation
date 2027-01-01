/**
 * Power recovery: what engineers do when the station draws more power than it makes, from roundstart on, as when the
 * supermatter blows or the rooms start drawing more than the station was built for. Keeping supply above demand is
 * engineering's first job.
 *
 * They read it the way a person at the power monitor would: what the station's generators put out against what its
 * rooms draw, and whether the engine is gone. Only generation that reaches the rooms counts, through an APC or a SMES,
 * and it is averaged over a few minutes so a storm gust or a supermatter pulse does not count as the station's output. The SMES are only a buffer: the main ones running flat after a blast is
 * fine, as long as generation covers what the rooms draw. Then they build generation, cheapest first:
 * 1. Better glass on the solar panels the station has. Two sheets of titanium, plasma or plastitanium glass more than
 *    double what a panel makes, for a little titanium or plasma from the ore silo.
 * 2. Wind turbines from the RCF, where the station stands outdoors on a planet with air, like Icebox and Moonstation.
 * 3. New panels on the solar arrays: flanking the walkways the arrays already have, and lengthening those walkways
 *    once their flanks are full.
 * Everything comes out of the ore silo at the price a lathe or the RCF charges, with a line in the silo log, and the
 * silo keeps a reserve back for hull repairs. While they work, engineering orders iron and glass from cargo when the
 * silo runs low, and loose sheets lying around the station go into the silo. Engineers stand down once generation has
 * covered demand, with some to spare, for a while.
 */

/// Generation counts as covering demand once it is this much more than demand, so the sun dipping does not end it
#define AMAS_POWER_HEADROOM 1.1
/// Without a lost engine, how long the station must run short before engineers act
#define AMAS_POWER_SHORT_WAIT (3 MINUTES)
/// Generation is judged as its average over this long, so storms and supermatter pulses even out
#define AMAS_POWER_AVERAGE_WINDOW (5 MINUTES)
/// How long generation must cover demand before engineers stand down
#define AMAS_POWER_RECOVERED_WAIT (5 MINUTES)
/// After standing down, no new recovery for this long unless the engine is lost again, so the sun cannot set it flapping
#define AMAS_POWER_RESTART_WAIT (10 MINUTES)
/// The most new panels and the most new walkway tiles engineers add to one array in a round
#define AMAS_SOLAR_EXPAND_MAX 48
#define AMAS_SOLAR_SPINE_MAX 20
/// The most wind turbines engineers put up at one site
#define AMAS_WIND_TURBINES_MAX 8
/// How far a new walkway may run before its flanks have room for a panel, far enough to cross an array's lattice frame
#define AMAS_SOLAR_LOOKAHEAD 6
/// How long a site that had nowhere to build is left before it is searched again
#define AMAS_SOLAR_SEARCH_WAIT (1 MINUTES)
/// How far from its console a new panel or turbine can go
#define AMAS_SOLAR_BUILD_RANGE 50
/// How far from the edge of the map engineers keep their building, clear of the transition into the next level
#define AMAS_SOLAR_MAP_EDGE 10
/// The most units out building generation at once, so the rest of engineering keeps up with repairs
#define AMAS_POWER_CREW_MAX 3
/// How long a unit on power work may go without getting anywhere before it stops counting toward that limit
#define AMAS_POWER_IDLE_HOLD (3 MINUTES)
/// A delivered crate nobody has unpacked for this long no longer holds up engineering's orders for power work
#define AMAS_POWER_STALE_ORDER (15 MINUTES)
/// How long a run of cable engineers lay to tie stray generation into the grid can be
#define AMAS_GRID_TIE_MAX 60
/// Engineers fill an emergency generator to this many sheets, top it up below the low mark, and run it at the safe level
#define AMAS_PACMAN_FUEL_LOAD 20
#define AMAS_PACMAN_LOW_FUEL 5
#define AMAS_PACMAN_SAFE_LEVEL 3
/// Engineering orders a crate of a sheet from cargo during a recovery once the silo holds less than this many
#define AMAS_POWER_ORDER_BELOW 60

/datum/controller/subsystem/amas
	/// Whether engineers are building generation because the station draws more power than it makes
	var/power_recovery = FALSE
	/// Why, in a few words, for the control panel and the logs
	var/power_recovery_reason
	/// When the last recovery ended
	var/power_recovery_ended_at = -INFINITY
	/// What the station's generators put out at the last look, in watts
	var/station_generation = 0
	/// What the station's rooms drew at the last look, in watts, whether they got it or not
	var/station_demand = 0
	/// What share of the grid SMES capacity is charged, from 0 to 1, for the control panel
	var/grid_charge_share = 0
	/// What share of the station's APCs run off the grid, from 0 to 1
	var/grid_apc_share = 1
	/// When generation fell short of demand, and when it last started covering demand with headroom
	var/power_short_since = 0
	var/power_met_since = 0
	/// Whether the station had a supermatter this round, so its loss can be told from a map without one
	var/saw_supermatter = FALSE
	/// Whether the engine was already gone at the last recovery, so one loss starts one recovery
	var/engine_loss_handled = FALSE
	/// What engineers added to each site this round, by REF of its anchor: list(panels, walkway tiles, turbines)
	var/list/solar_additions = list()
	/// When each site may be searched again for somewhere to build, by task type and REF of its anchor
	var/list/solar_search_at = list()

/// What a SMES holds and can hold, from its cells, as list(charge, capacity)
/proc/amas_smes_charge(obj/machinery/power/smes/smes)
	var/charge = 0
	var/capacity = 0
	for(var/obj/item/stock_parts/power_store/power_cell in smes.component_parts)
		charge += power_cell.charge()
		capacity += power_cell.max_charge()
	return list(charge, capacity)

/// Whether a wind turbine turns: outdoors, in enough air
/proc/amas_wind_turbine_turning(obj/machinery/power/colony_wind_turbine/turbine)
	var/area/turbine_area = get_area(turbine)
	return turbine_area?.outdoors && !turbine.pressure_too_low && !isnull(turbine.powernet)

/**
 * Whether power put into this powernet reaches the station's rooms: the net holds an APC's terminal, or the input
 * terminal of a SMES that feeds the grid. A wind farm or array wired to nothing makes power nobody gets.
 * Answers are kept in the cache, by REF of the net, for one look.
 */
/proc/amas_net_serves_rooms(datum/powernet/net, list/cache)
	if(isnull(net))
		return FALSE
	var/key = REF(net)
	if(!isnull(cache[key]))
		return cache[key]
	. = FALSE
	for(var/obj/machinery/power/terminal/terminal in net.nodes)
		if(istype(terminal.master, /obj/machinery/power/apc))
			. = TRUE
			break
		if(istype(terminal.master, /obj/machinery/power/smes) && amas_smes_feeds_grid(terminal.master))
			. = TRUE
			break
	cache[key] = .

/**
 * What the station's generators put out into the rooms' grid, in watts: solar arrays, wind turbines, generators
 * burning fuel, RTGs, the supermatter's tesla coils and the like. SMES are left out, since they only pass on what was
 * made before, and so is anything wired to no APC or grid SMES.
 */
/proc/amas_station_generation()
	. = 0
	var/list/serves = list()
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(is_station_level(console.z) && amas_net_serves_rooms(console.powernet, serves))
			. += console.lastgen
	for(var/obj/machinery/power/colony_wind_turbine/turbine as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/colony_wind_turbine))
		if(is_station_level(turbine.z) && amas_wind_turbine_turning(turbine) && amas_net_serves_rooms(turbine.powernet, serves))
			. += (turbine.icon_state == "turbine_storm") ? turbine.storm_power_production : turbine.regular_power_production
	for(var/obj/machinery/power/port_gen/generator as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/port_gen))
		if(is_station_level(generator.z) && generator.active && amas_net_serves_rooms(generator.powernet, serves))
			. += generator.power_gen * generator.power_output
	for(var/obj/machinery/power/rtg/rtg as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/rtg))
		if(is_station_level(rtg.z) && amas_net_serves_rooms(rtg.powernet, serves))
			. += rtg.power_gen
	for(var/obj/machinery/power/energy_accumulator/accumulator as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/energy_accumulator))
		if(is_station_level(accumulator.z) && accumulator.wants_powernet && amas_net_serves_rooms(accumulator.powernet, serves))
			. += energy_to_power(accumulator.processed_energy)
	for(var/obj/machinery/power/stirling_generator/stirling as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/stirling_generator))
		if(is_station_level(stirling.z) && amas_net_serves_rooms(stirling.powernet, serves))
			. += stirling.current_power_generation

/datum/controller/subsystem/amas
	/// What each APC drew the last time it had mains power, by REF, so a dark room still counts what it needs
	var/list/apc_powered_draw = list()

/**
 * What the station's rooms draw, in watts, from their APCs. A room that has lost mains power shuts its machines and
 * lights off and draws next to nothing, so it counts what it drew the last time it had power: that is what it needs back.
 */
/proc/amas_station_demand()
	. = 0
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(!is_station_level(apc.z) || (apc.machine_stat & BROKEN))
			continue
		var/key = REF(apc)
		if(apc.main_status == APC_HAS_POWER)
			SSamas.apc_powered_draw[key] = apc.lastused_total
			. += apc.lastused_total
		else
			. += max(apc.lastused_total, SSamas.apc_powered_draw[key])

/**
 * Reads the station's power the way an engineer at the power monitor would, generation against demand, and starts or
 * ends a recovery. Called with the power watchdog's look, every AMAS tick.
 */
/datum/controller/subsystem/amas/proc/update_power_recovery()
	var/charge = 0
	var/capacity = 0
	for(var/obj/machinery/power/smes/smes as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/smes))
		if(!is_station_level(smes.z) || (smes.machine_stat & BROKEN) || !amas_smes_feeds_grid(smes))
			continue
		var/list/held = amas_smes_charge(smes)
		charge += held[1]
		capacity += held[2]
	grid_charge_share = capacity ? charge / capacity : 0
	var/apcs_total = 0
	var/apcs_powered = 0
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(!is_station_level(apc.z) || (apc.machine_stat & BROKEN))
			continue
		apcs_total++
		if(apc.main_status == APC_HAS_POWER)
			apcs_powered++
	grid_apc_share = apcs_total ? apcs_powered / apcs_total : 1
	var/obj/machinery/power/supermatter_crystal/engine = GLOB.main_supermatter_engine
	judge_power(average_generation(amas_station_generation()), amas_station_demand(), !QDELETED(engine) && is_station_level(engine.z))

/datum/controller/subsystem/amas
	/// Recent readings of generation, as list(world.time, watts), for the average engineers judge by
	var/list/generation_readings = list()

/// Adds a reading of generation and gives the average over the last few minutes
/datum/controller/subsystem/amas/proc/average_generation(watts)
	generation_readings += list(list(world.time, watts))
	while(length(generation_readings) > 1 && world.time - generation_readings[1][1] > AMAS_POWER_AVERAGE_WINDOW)
		generation_readings.Cut(1, 2)
	var/total = 0
	for(var/list/reading as anything in generation_readings)
		total += reading[2]
	return total / length(generation_readings)

/// Weighs generation against demand, in watts, and starts or ends a recovery
/datum/controller/subsystem/amas/proc/judge_power(generation, demand, engine_running)
	station_generation = generation
	station_demand = demand
	if(engine_running)
		saw_supermatter = TRUE
		engine_loss_handled = FALSE
	var/engine_lost = saw_supermatter && !engine_running
	if(station_generation < station_demand)
		power_met_since = 0
		if(!power_short_since)
			power_short_since = world.time
	else if(station_generation >= station_demand * AMAS_POWER_HEADROOM)
		power_short_since = 0
		if(!power_met_since)
			power_met_since = world.time
	if(power_recovery)
		// Done once generation has covered demand for a while and the rooms have their power back
		if(power_met_since && world.time - power_met_since >= AMAS_POWER_RECOVERED_WAIT && grid_apc_share >= 0.9)
			end_power_recovery()
		else
			check_power_orders()
		return
	// Short of power with the engine gone: everyone on engineering knows the supermatter blew
	if(engine_lost && !engine_loss_handled && power_short_since)
		engine_loss_handled = TRUE
		start_power_recovery("the supermatter is gone")
		return
	// Short for a few minutes, engine or no engine: whatever the station runs on, it is not enough, and keeping the
	// power on comes first
	if(world.time < power_recovery_ended_at + AMAS_POWER_RESTART_WAIT)
		return
	if(power_short_since && world.time - power_short_since >= AMAS_POWER_SHORT_WAIT)
		start_power_recovery("generation has been short of demand for [DisplayTimeText(world.time - power_short_since)]")

/datum/controller/subsystem/amas
	/// When the AMAS core next looks at whether engineering needs sheets from cargo for its power work
	var/next_power_order_check = 0
	/// The crates the AMAS core ordered for power work this round, by name, for the logs and the soak
	var/list/power_orders = list()

/**
 * While engineers rebuild the station's power, the AMAS core orders a crate of glass or iron through Engineering's
 * order console whenever the silo runs low on it, as a department order at no cost to cargo. The crate comes to
 * engineering like any other, and the loose sheets go into the silo.
 */
/datum/controller/subsystem/amas/proc/check_power_orders()
	if(!power_recovery || world.time < next_power_order_check)
		return FALSE
	next_power_order_check = world.time + 1 MINUTES
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return FALSE
	// New panels eat iron faster than glass, so the scarcer of the two goes first
	// Sheets already bought and on their way count as stock: a crate waiting in cargo is not a reason to buy another
	// (Aeri's live test, Dec 31: twenty crates of iron piled up in the cargo bay during one blackout)
	var/glass = silo.materials.get_material_amount(SSmaterials.get_material(/datum/material/glass)) + power_sheets_coming(/datum/material/glass)
	var/iron = silo.materials.get_material_amount(SSmaterials.get_material(/datum/material/iron)) + power_sheets_coming(/datum/material/iron)
	var/pack_type
	if(iron < AMAS_POWER_ORDER_BELOW * SHEET_MATERIAL_AMOUNT && iron <= glass)
		pack_type = /datum/supply_pack/materials/iron50
	else if(glass < AMAS_POWER_ORDER_BELOW * SHEET_MATERIAL_AMOUNT)
		pack_type = /datum/supply_pack/materials/glass50
	else if(iron < AMAS_POWER_ORDER_BELOW * SHEET_MATERIAL_AMOUNT)
		pack_type = /datum/supply_pack/materials/iron50
	if(isnull(pack_type))
		power_order_blocker = null
		return FALSE
	if(!SSamas.core_online() || !SSamas.ai_core?.is_operational)
		note_power_order_blocker("the AMAS core is offline or unpowered")
		return FALSE
	if(SSamas.awaiting_delivery(DEPARTMENT_ENGINEERING, AMAS_POWER_STALE_ORDER) || SSamas.order_proposals[DEPARTMENT_ENGINEERING])
		note_power_order_blocker("engineering is waiting on an earlier order")
		return budget_power_order(pack_type)
	for(var/obj/machinery/modular_computer/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer))
		if(!is_station_level(console.z) || !istype(get_area(console), /area/station))
			continue
		var/datum/computer_file/program/department_order/program = amas_order_program(console)
		if(program?.amas_core_order(pack_type, AMAS_POWER_STALE_ORDER))
			var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_type]
			power_orders[pack.name] += 1
			power_order_blocker = null
			return TRUE
	note_power_order_blocker("no working Engineering order console could send it, or it is on cooldown")
	return budget_power_order(pack_type)

/datum/controller/subsystem/amas
	/// The last order the AMAS core paid for from the Engineering budget, so it places one at a time
	var/datum/weakref/power_budget_order
	/// The crates those orders came in, until they are emptied
	var/list/datum/weakref/power_budget_crates = list()
	/// How many crates the core bought from the Engineering budget in this blackout
	var/power_budget_bought = 0

/// The most crates of sheets the core buys from the Engineering budget in one blackout
#define AMAS_POWER_BUDGET_CRATES 3

/// Marks a supply order the AMAS core paid for from the Engineering budget, so its crate is followed until emptied
/datum/supply_order/var/amas_power_budget = FALSE

/datum/supply_order/generate(atom/destination)
	. = ..()
	var/obj/structure/closet/crate/crate = .
	if(amas_power_budget && istype(crate))
		SSamas.power_budget_crates += WEAKREF(crate)

/// Sheets of a material that engineering has bought and not yet put in the silo: in shuttle orders and in crates on the station
/datum/controller/subsystem/amas/proc/power_sheets_coming(mat_type)
	. = 0
	var/list/crates = list()
	for(var/datum/weakref/key as anything in power_budget_crates)
		var/obj/structure/closet/crate/crate = key.resolve()
		if(crate)
			crates |= crate
	for(var/datum/weakref/key as anything in receiving)
		var/datum/amas_receipt/receipt = receiving[key]
		var/obj/structure/closet/crate/crate = key.resolve()
		if(crate && receipt.department == DEPARTMENT_ENGINEERING)
			crates |= crate
	for(var/obj/structure/closet/crate/crate as anything in crates)
		for(var/obj/item/stack/sheet/sheets in crate)
			if(sheets.material_type == mat_type)
				. += sheets.amount * SHEET_MATERIAL_AMOUNT
	for(var/datum/supply_order/order as anything in SSshuttle.shopping_list)
		if(!order.amas_department && !order.amas_power_budget)
			continue
		for(var/item_type in order.pack.contains)
			var/obj/item/stack/sheet/fake = item_type
			if(ispath(item_type, /obj/item/stack/sheet) && initial(fake.material_type) == mat_type)
				. += initial(fake.amount) * SHEET_MATERIAL_AMOUNT * max(order.pack.contains[item_type], 1)

/**
 * With no Chief Engineer on duty to decide what engineering buys, the AMAS core pays for sheets from the Engineering
 * budget when the free department order cannot go out: the console is on cooldown, or an earlier crate has not come.
 * Department budgets mostly sit unused, and the station still builds from its own silo first: this only runs once
 * the silo is low. One paid order at a time, delivered to engineering like a department order.
 */
/datum/controller/subsystem/amas/proc/budget_power_order(pack_type)
	if(job_has_players(list(/datum/job/chief_engineer)))
		note_power_order_blocker("the Chief Engineer is on duty and decides what engineering buys")
		return FALSE
	var/datum/supply_order/last = power_budget_order?.resolve()
	if(last && (last in SSshuttle.shopping_list))
		return FALSE
	// One paid crate at a time, from order to empty: the last one has to be in the silo before the next is bought
	for(var/datum/weakref/key as anything in power_budget_crates.Copy())
		var/obj/structure/closet/crate/crate = key.resolve()
		if(QDELETED(crate) || !(locate(/obj/item/stack/sheet) in crate))
			power_budget_crates -= key
			continue
		note_power_order_blocker("the last crate the core bought has not been emptied into the silo")
		return FALSE
	if(power_budget_bought >= AMAS_POWER_BUDGET_CRATES)
		note_power_order_blocker("the core already bought [AMAS_POWER_BUDGET_CRATES] crates for this blackout")
		return FALSE
	var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_type]
	var/datum/bank_account/department/budget = SSeconomy.get_dep_account(ACCOUNT_ENG)
	if(!pack || !budget)
		return FALSE
	if(!budget.has_money(pack.get_cost()))
		note_power_order_blocker("the Engineering budget cannot cover it")
		return FALSE
	if(SSshuttle.supply.get_order_count(pack) == OVER_ORDER_LIMIT)
		return FALSE
	var/datum/job_department/engineering = SSjob.get_department_type(/datum/job_department/engineering)
	var/destination
	for(var/delivery_area_type in engineering?.department_delivery_areas)
		if(GLOB.areas_by_type[delivery_area_type])
			destination = delivery_area_type
			break
	if(!destination)
		return FALSE
	var/datum/supply_order/order = new(
		pack = pack,
		orderer = ai_core?.name || "AMAS Core",
		orderer_rank = "AMAS Core",
		orderer_ckey = null,
		reason = "Power recovery with no Chief Engineer on duty",
		paying_account = budget,
		department_destination = destination,
		coupon = null,
		manifest_can_fail = FALSE,
	)
	order.amas_department = DEPARTMENT_ENGINEERING
	order.amas_power_budget = TRUE
	SSshuttle.shopping_list += order
	pending_supply[DEPARTMENT_ENGINEERING] = WEAKREF(order)
	power_budget_order = WEAKREF(order)
	power_budget_bought++
	power_orders["[pack.name] (Engineering budget)"] += 1
	power_order_blocker = null
	log_game("AMAS: [ai_core || "The AMAS core"] bought [pack.name] for [pack.get_cost()] credits from the Engineering budget, with no Chief Engineer on duty.")
	return TRUE

/datum/controller/subsystem/amas
	/// Why the last order for power work could not go out, or null when nothing stopped it
	var/power_order_blocker
	/// How often each reason stopped an order this round, for the logs and the soak
	var/list/power_order_blockers = list()

/// Notes why an order for power work could not go out, and logs it the first time that reason comes up in a row
/datum/controller/subsystem/amas/proc/note_power_order_blocker(reason)
	power_order_blockers[reason] += 1
	if(power_order_blocker == reason)
		return
	power_order_blocker = reason
	log_game("AMAS: engineering could not order sheets for power work: [reason].")

/datum/controller/subsystem/amas/proc/start_power_recovery(reason)
	power_recovery = TRUE
	power_budget_bought = 0
	power_recovery_reason = reason
	log_game("AMAS: power recovery started, [reason]. Generation [display_power(station_generation)] against demand [display_power(station_demand)].")
	engineering_power_radio("power_short")

/datum/controller/subsystem/amas/proc/end_power_recovery()
	power_recovery = FALSE
	power_recovery_ended_at = world.time
	log_game("AMAS: power recovery over, generation [display_power(station_generation)] against demand [display_power(station_demand)].")
	power_recovery_reason = null
	engineering_power_radio("power_restored")

/// Has one engineering unit on duty say a line about the station's power on the engineering channel
/datum/controller/subsystem/amas/proc/engineering_power_radio(line_key)
	for(var/datum/amas_brain/engineering/brain in all_brains())
		if(QDELETED(brain.body) || brain.body.stat != STABLE || brain.body.client || !brain.is_crew())
			continue
		dispatch_radio(brain.body, brain.amas_line(line_key), RADIO_CHANNEL_ENGINEERING)
		return

/// The glass a solar panel of this tier takes, as a material type
/proc/amas_solar_glass_material(tier)
	switch(tier)
		if(2)
			return /datum/material/alloy/titaniumglass
		if(3)
			return /datum/material/alloy/plasmaglass
		if(4)
			return /datum/material/alloy/plastitaniumglass
	return /datum/material/glass

/// What two sheets of a tier's glass cost the silo, at the price the smelter and protolathe charge
/proc/amas_solar_glass_cost(tier)
	switch(tier)
		if(2)
			return list(/datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
		if(3)
			return list(/datum/material/plasma = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
		if(4)
			return list(/datum/material/plasma = SHEET_MATERIAL_AMOUNT, /datum/material/titanium = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	return list(/datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)

/// What the silo keeps back from power work, in sheets, so the hull, the lathes and science are never starved for it
/proc/amas_power_silo_reserve(mat_type)
	switch(mat_type)
		if(/datum/material/iron, /datum/material/glass)
			return 20
		if(/datum/material/plasma, /datum/material/titanium)
			return 5
		if(/datum/material/gold)
			return 2
	return 0

/// Whether the silo holds these materials with its reserve for other work still left over
/proc/amas_power_silo_affords(list/mats)
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo) || !length(mats))
		return FALSE
	for(var/mat_type in mats)
		var/datum/material/mat = SSmaterials.get_material(mat_type)
		if(silo.materials.get_material_amount(mat) - amas_power_silo_reserve(mat_type) * SHEET_MATERIAL_AMOUNT < mats[mat_type])
			return FALSE
	return TRUE

/// Adds two material lists together
/proc/amas_add_materials(list/first, list/second)
	var/list/total = first.Copy()
	for(var/mat_type in second)
		total[mat_type] += second[mat_type]
	return total

/// The best glass the silo can spare for one panel, on top of what else the job costs, or 0 if not even plain glass
/proc/amas_solar_glass_tier(list/other_costs)
	for(var/tier in list(4, 3, 2, 1))
		var/list/cost = amas_solar_glass_cost(tier)
		if(length(other_costs))
			cost = amas_add_materials(cost, other_costs)
		if(amas_power_silo_affords(cost))
			return tier
	return 0

/// Puts the base materials of a panel's old glass back in the silo, as the unit carries the sheets back to be recycled
/proc/amas_solar_refund_glass(tier, mob/living/worker)
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return
	var/list/mats = amas_solar_glass_cost(tier)
	var/list/returned = list()
	for(var/mat_type in mats)
		var/datum/material/mat = SSmaterials.get_material(mat_type)
		returned[mat] = silo.materials.insert_amount_mat(mats[mat_type], mat)
	var/alist/user_data = worker ? ID_DATA(worker) : alist("name" = "AMAS")
	silo.silo_log(silo, "deposited", 1, "old solar panel glass (Engineering)", returned, user_data)

/// Whether a tile is the bare space or bare ground a new panel or turbine can go on, out of everyone's way
/proc/amas_solar_free_spot(turf/spot, datum/powernet/net, atom/anchor)
	if(!amas_solar_buildable_turf(spot, anchor))
		return FALSE
	// Lattice and catwalks are the ways out to the arrays and round them, so nothing is built over them
	if(locate(/obj/structure/lattice) in spot)
		return FALSE
	if(HAS_TRAIT(spot, TRAIT_TURF_SUN_BLOCKED) || (locate(/obj/structure/cable) in spot))
		return FALSE
	for(var/obj/thing in spot)
		if(thing.anchored && !istype(thing, /obj/effect))
			return FALSE
	if(net && amas_touches_other_net(spot, net, list()))
		return FALSE
	// Never up against the station's own rooms, so nothing new blocks a door or a way in
	for(var/turf/near as anything in RANGE_TURFS(1, spot))
		if(near == spot)
			continue
		if(locate(/obj/machinery/door) in near)
			return FALSE
		var/area/near_area = get_area(near)
		if(istype(near_area, /area/station) && !istype(near_area, /area/station/solars) && !isclosedturf(near))
			return FALSE
	return TRUE

/// Whether a tile is open space or open ground outside the station's rooms, clear of the map edge and near enough the site
/proc/amas_solar_buildable_turf(turf/spot, atom/anchor)
	if(isnull(spot) || !isopenturf(spot))
		return FALSE
	if(spot.x < AMAS_SOLAR_MAP_EDGE || spot.y < AMAS_SOLAR_MAP_EDGE || spot.x > world.maxx - AMAS_SOLAR_MAP_EDGE || spot.y > world.maxy - AMAS_SOLAR_MAP_EDGE)
		return FALSE
	if(!isspaceturf(spot) && !amas_outdoor_cable_spot(spot))
		return FALSE
	var/area/spot_area = get_area(spot)
	if(istype(spot_area, /area/station) && !istype(spot_area, /area/station/solars))
		return FALSE
	if(anchor && get_dist(spot, anchor) > AMAS_SOLAR_BUILD_RANGE)
		return FALSE
	return !spot.is_blocked_turf(exclude_mobs = TRUE)

/// Whether a tile is a walkway out at an array or a wind farm: a catwalk over space, or open ground a person walks along
/proc/amas_solar_walkway(turf/spot)
	if(!amas_eva_walkable(spot))
		return FALSE
	if(isspaceturf(spot))
		return !isnull(locate(/obj/structure/lattice/catwalk) in spot)
	return TRUE

/// The walkway tiles of a site on one level: walkways with the site's cable on them, where a unit stands to build beside
/proc/amas_solar_spine(datum/powernet/net, z_level)
	. = list()
	if(isnull(net))
		return
	for(var/obj/structure/cable/cable as anything in net.cables)
		if(!(cable.cable_layer & CABLE_LAYER_2) || cable.z != z_level)
			continue
		var/turf/spot = get_turf(cable)
		var/area/spot_area = get_area(spot)
		// The site's own walkways, not the station's corridors its cable runs back through
		if(istype(spot_area, /area/station) && !istype(spot_area, /area/station/solars))
			continue
		if(amas_solar_walkway(spot))
			. += spot

/// Whether a new panel, or with want_turbine a new turbine, could go on this tile
/proc/amas_generator_spot(turf/spot, datum/powernet/net, atom/anchor, want_turbine)
	return amas_solar_free_spot(spot, net, anchor) && (!want_turbine || amas_wind_spot(spot))

/**
 * The nearest place to add to a site, from a tile: list(spot, stand, kind). A "panel" (or turbine) goes on a free tile
 * beside one of the site's walkways, with the unit standing on that walkway. A "walkway" lengthens one of the site's
 * walkways where it ends, straight on or round a corner into a new row, when something could go beside it within a
 * few tiles. Null if there is nowhere.
 * With want_turbine, only spots outdoors in enough air for a wind turbine count.
 */
/proc/amas_solar_build_site(datum/powernet/net, atom/anchor, z_level, turf/origin, allow_walkway = TRUE, want_turbine = FALSE)
	var/list/spine = amas_solar_spine(net, z_level)
	var/list/best
	var/best_distance = INFINITY
	for(var/turf/walkway as anything in spine)
		for(var/direction in GLOB.cardinals)
			var/turf/spot = get_step(walkway, direction)
			if(!amas_generator_spot(spot, net, anchor, want_turbine))
				continue
			var/distance = get_dist(origin, spot)
			if(distance < best_distance)
				best_distance = distance
				best = list(spot, walkway, "panel")
	if(best || !allow_walkway)
		return best
	for(var/turf/walkway as anything in spine)
		// The last tile of a walkway may also turn a corner, so a full array grows a new row; never out sideways from
		// the middle of a walkway
		var/list/joined = list()
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(walkway, direction)
			if((next in spine) || amas_solar_walkway(next))
				joined += direction
		var/walkway_end = length(joined) == 1
		for(var/direction in GLOB.cardinals)
			if(direction in joined)
				continue
			var/turf/behind = get_step(walkway, REVERSE_DIR(direction))
			if(!walkway_end && !(behind in spine) && !amas_solar_walkway(behind))
				continue
			var/turf/spot = get_step(walkway, direction)
			if(!amas_solar_walkway_spot(spot, net, anchor) || !amas_solar_comb_spacing(spot, direction, spine) || !amas_solar_room_ahead(spot, direction, net, anchor, want_turbine))
				continue
			var/distance = get_dist(origin, spot)
			if(distance < best_distance)
				best_distance = distance
				best = list(spot, walkway, "walkway")
	return best

/**
 * Whether a new walkway tile keeps the comb: walkway rows every third row, two rows of panels between them. No walkway
 * may run one or two tiles to either side of it, so each panel beside it touches this walkway and no other one. Each
 * walkway tile then serves two panels, the most a connected walkway can, and every panel stays reachable to upgrade.
 */
/proc/amas_solar_comb_spacing(turf/spot, direction, list/spine)
	for(var/side in list(turn(direction, 90), turn(direction, -90)))
		var/turf/near = spot
		for(var/step in 1 to 2)
			near = get_step(near, side)
			if(isnull(near))
				break
			if((near in spine) || (isspaceturf(near) && (locate(/obj/structure/lattice/catwalk) in near)))
				return FALSE
	return TRUE

/// Whether a walkway can be lengthened onto this tile: open space, bare lattice or open ground with nothing on it
/proc/amas_solar_walkway_spot(turf/spot, datum/powernet/net, atom/anchor)
	if(!amas_solar_buildable_turf(spot, anchor) || (locate(/obj/structure/lattice/catwalk) in spot) || (locate(/obj/structure/cable) in spot))
		return FALSE
	return !amas_touches_other_net(spot, net, list())

/// Whether a walkway lengthened onto this tile would have room for a panel or turbine beside it within a few tiles straight on
/proc/amas_solar_room_ahead(turf/spot, direction, datum/powernet/net, atom/anchor, want_turbine)
	var/turf/ahead = spot
	for(var/step in 1 to AMAS_SOLAR_LOOKAHEAD)
		if(step > 1)
			ahead = get_step(ahead, direction)
			if(!amas_solar_walkway_spot(ahead, net, anchor))
				return FALSE
		for(var/side in list(turn(direction, 90), turn(direction, -90)))
			if(amas_generator_spot(get_step(ahead, side), null, anchor, want_turbine))
				return TRUE
	return FALSE

/// Whether a tile is outdoors on a planet, in enough air to turn a wind turbine, with room to walk between turbines
/proc/amas_wind_spot(turf/spot)
	if(isnull(spot) || isspaceturf(spot))
		return FALSE
	var/area/spot_area = get_area(spot)
	if(!spot_area?.outdoors)
		return FALSE
	var/datum/gas_mixture/air = spot.return_air()
	if(isnull(air) || air.return_pressure() < /obj/machinery/power/colony_wind_turbine::minimum_pressure)
		return FALSE
	return isnull(locate(/obj/machinery/power/colony_wind_turbine) in range(1, spot))

/// What engineers added to a site this round: list(panels, walkway tiles, turbines)
/datum/controller/subsystem/amas/proc/solar_added(atom/anchor)
	var/key = REF(anchor)
	if(!solar_additions[key])
		solar_additions[key] = list(0, 0, 0)
	return solar_additions[key]

/// What one piece of cable, one rod and one floor tile cost the silo
#define AMAS_CABLE_PIECE_COST list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 0.1, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 0.1)
#define AMAS_ROD_COST list(/datum/material/iron = HALF_SHEET_MATERIAL_AMOUNT)

/// A solar panel frame as the autolathe prints it
/proc/amas_solar_assembly_cost()
	return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 1.75, /datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT)

/// What a flat-packed colony solar panel costs at the RCF. It comes with its plain glass fitted.
/proc/amas_colony_panel_cost()
	return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 1.5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)

/// What the frame of a new panel costs: a colony panel from the RCF where the station has one, as engineers prefer, or a
/// standard assembly from a lathe
/proc/amas_solar_frame_cost()
	return amas_station_has_rcf() ? amas_colony_panel_cost() : amas_solar_assembly_cost()

/// A flat-packed wind turbine as the RCF prints it
/proc/amas_wind_turbine_cost()
	return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2, /datum/material/gold = HALF_SHEET_MATERIAL_AMOUNT)

/// Whether the station has a working RCF to print flat-packed machines from
/proc/amas_station_has_rcf()
	for(var/obj/machinery/rnd/production/colony_lathe/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/colony_lathe))
		if(is_station_level(lathe.z) && !(lathe.machine_stat & BROKEN))
			return TRUE
	return FALSE

/// Sets a console tracking once it has panels, the way the tracking job does
/proc/amas_solar_track(obj/machinery/power/solar_control/console)
	console.search_for_connected()
	if(!length(console.connected_panels) || console.track != SOLAR_TRACK_OFF)
		return
	if(console.connected_tracker)
		console.track = SOLAR_TRACK_AUTO
		console.connected_tracker.sun_update(SSsun, SSsun.azimuth)
	else
		console.track = SOLAR_TRACK_TIMED
	console.update_appearance()

/// The station's solar arrays on a level, by their consoles
/proc/amas_solar_sites(z_level)
	. = list()
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(console.z == z_level && is_station_level(console.z) && !(console.machine_stat & BROKEN) && !isnull(console.powernet))
			. += console

/**
 * A trip out to a solar array or wind farm and back: walk out along the site's walkways to a tile beside the work, do
 * it, hop along the walkways to the next piece, and walk back inside when there is nothing left or nothing to pay with.
 * A site is a powered machine whose cable runs through it: a solar array's console, or one turbine of a wind farm.
 * Subtypes say what the work is with get_sites(), next_work(), work_needed() and do_job().
 */
/datum/amas_task/array_trip
	continuous = TRUE
	steps_count_as_progress = TRUE
	/// The site we work on, which no other unit takes for the same job
	var/datum/weakref/site_ref
	/// What we work on once we stand at the end of the route: a panel, or a tile to build on
	var/atom/work
	/// What goes on the work tile, for jobs that build: "panel" (or turbine) or "walkway"
	var/kind
	/// Tiles still to walk, in order, ending on the tile we work from
	var/list/turf/route = list()
	/// The way back inside, walked from the end of the list
	var/list/turf/walk_back = list()
	/// Whether we are done with the site and only walking back
	var/done = FALSE
	/// What this trip got done, for the log
	var/finished_pieces = 0

/datum/amas_task/array_trip/Destroy()
	work = null
	route = null
	walk_back = null
	return ..()

/datum/amas_task/array_trip/claim_key()
	return site_ref?.resolve()

/datum/amas_task/array_trip/action_key()
	return "[REF(target)]|[length(route)]|[length(walk_back)]|[work ? REF(work) : ""]|[work_stage()]"

/// The site's powernet, whose cable the work joins
/datum/amas_task/array_trip/proc/site_net()
	var/obj/machinery/power/site = site_ref?.resolve()
	return site?.powernet

/// The step the work is at, for jobs in several steps
/datum/amas_task/array_trip/proc/work_stage()
	var/turf/spot = work
	if(kind != "walkway" || !isturf(spot))
		return null
	if(amas_needs_lattice(spot))
		return "lattice"
	if(isspaceturf(spot) && isnull(locate(/obj/structure/lattice/catwalk) in spot))
		return "catwalk"
	return "cable"

/// The sites this job works on, on a level
/datum/amas_task/array_trip/proc/get_sites(z_level)
	return amas_solar_sites(z_level)

/// The next piece of work at a site from a tile: list(work, stand) or null
/datum/amas_task/array_trip/proc/next_work(obj/machinery/power/site, turf/from)
	return null

/// Whether a piece of work still needs doing
/datum/amas_task/array_trip/proc/work_needed(atom/piece)
	return FALSE

/datum/amas_task/array_trip/pick_target()
	if(!SSamas.power_recovery)
		return FALSE
	// A unit that has got nowhere for a few minutes, hurt or lost on its way, does not hold a place or a site
	var/crew_out = 0
	var/list/claimed = list()
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other == brain || !istype(other.current_task, /datum/amas_task/array_trip))
			continue
		if(world.time - max(other.last_progress_at, other.task_started_at) > AMAS_POWER_IDLE_HOLD)
			continue
		crew_out++
		if(istype(other.current_task, type))
			var/key = other.current_task.claim_key()
			if(!isnull(key))
				claimed[key] = TRUE
	if(crew_out >= AMAS_POWER_CREW_MAX)
		return FALSE
	var/list/by_distance = list()
	for(var/obj/machinery/power/site as anything in get_sites(brain.body.z))
		by_distance[site] = get_dist(brain.body, site)
	by_distance = sortTim(by_distance, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)
	for(var/obj/machinery/power/site as anything in by_distance)
		if(claimed[site])
			continue
		var/search_key = "[type]|[REF(site)]"
		if(world.time < SSamas.solar_search_at[search_key])
			continue
		site_ref = WEAKREF(site)
		var/list/found = next_work(site, get_turf(brain.body))
		var/miss
		if(isnull(found))
			miss = "nowhere left to build"
		else if(!plan_trip(found[1], found[2]))
			miss = "no way out to the work"
		if(miss)
			site_ref = null
			SSamas.solar_search_at[search_key] = world.time + AMAS_SOLAR_SEARCH_WAIT
			SSamas.power_search_misses["[name]: [miss]"] += 1
			continue
		return TRUE
	return FALSE

/datum/controller/subsystem/amas
	/// Why power jobs found no work at a site this round, with counts, for the logs and the soak
	var/list/power_search_misses = list()

/// Plans the walk from inside the station out to the tile beside the first piece of work
/datum/amas_task/array_trip/proc/plan_trip(atom/piece, turf/stand)
	var/list/turf/new_route = list(stand)
	if(isspaceturf(stand))
		var/list/turf/approach = amas_catwalk_approach(stand, unbolt = issilicon(brain.body))
		if(isnull(approach))
			return FALSE
		new_route = approach + stand
	if(!brain.is_reachable(new_route[1]))
		return FALSE
	route = new_route
	work = piece
	target = route[1]
	done = FALSE
	return TRUE

/// Plans the hop along the walkways from where the body stands to the tile beside the next piece of work
/datum/amas_task/array_trip/proc/plan_hop(atom/piece, turf/stand)
	var/turf/here = get_turf(brain.body)
	if(here == stand)
		route = list()
		work = piece
		target = piece
		return TRUE
	var/list/turf/path = amas_eva_path(here, stand, unbolt = issilicon(brain.body))
	if(isnull(path))
		return FALSE
	route = path + stand
	work = piece
	target = route[1]
	return TRUE

/// Finds the next piece at this site from where the body stands, or heads back inside
/datum/amas_task/array_trip/proc/move_on()
	var/obj/machinery/power/site = site_ref?.resolve()
	if(!done && SSamas.power_recovery && !QDELETED(site))
		var/list/found = next_work(site, get_turf(brain.body))
		if(found && plan_hop(found[1], found[2]))
			return
	head_back()

/// Done with the site: walks back inside the way a person would, over the walkways to the nearest door
/datum/amas_task/array_trip/proc/head_back(reason)
	if(reason)
		brain.log_activity("Stopped work at [describe_site()]: [reason].")
	if(!done)
		report_trip()
	done = TRUE
	route = list()
	work = null
	walk_back = amas_catwalk_approach(get_turf(brain.body), unbolt = issilicon(brain.body)) || list()
	target = length(walk_back) ? walk_back[length(walk_back)] : get_turf(brain.body)

/// The site in a few words: "the Fore Port Solar Array"
/datum/amas_task/array_trip/proc/describe_site()
	var/obj/machinery/power/site = site_ref?.resolve()
	if(isnull(site))
		return "a solar array"
	if(istype(site, /obj/machinery/power/colony_wind_turbine))
		return "the wind farm in [get_area_name(site, TRUE)]"
	return "the [get_area_name(site, TRUE)] array"

/// Writes what the trip got done to the unit's log
/datum/amas_task/array_trip/proc/report_trip()
	return

/datum/amas_task/array_trip/still_needed()
	if(done)
		return length(walk_back) > 0
	if(length(route))
		return TRUE
	if(!QDELETED(work) && work_needed(work))
		return TRUE
	move_on()
	return !done || length(walk_back) > 0

/datum/amas_task/array_trip/describe()
	return "[LOWER_TEXT(name)] at [describe_site()]"

/**
 * Steps the body onto a tile next to it, opening a door first, and lifting its bolts for a cyborg.
 * Returns TRUE once the body stands there.
 */
/datum/amas_task/array_trip/proc/step_onto(mob/living/worker, turf/spot)
	if(get_turf(worker) == spot)
		return TRUE
	for(var/obj/machinery/door/door in spot)
		if(!door.density)
			continue
		var/obj/machinery/door/airlock/airlock = door
		if(istype(airlock) && airlock.locked && issilicon(worker) && amas_can_unbolt(airlock))
			airlock.unbolt()
			return FALSE
		if(!door.allowed(worker) || door.welded || door.locked)
			head_back("no way through [door] at [AREACOORD(door)]")
			return FALSE
		if(!door.operating)
			door.bumpopen(worker)
		return FALSE
	if(!worker.Move(spot, get_dir(worker, spot)) && get_turf(worker) != spot)
		worker.forceMove(spot)
	amas_hold_on(worker)
	return TRUE

/datum/amas_task/array_trip/act_from_range(mob/living/worker)
	if(done)
		if(!length(walk_back))
			return FALSE
		if(step_onto(worker, walk_back[length(walk_back)]))
			walk_back.len--
			if(length(walk_back))
				target = walk_back[length(walk_back)]
		return TRUE
	if(!length(route))
		target = work
		return FALSE
	if(!worker.Adjacent(target) && get_turf(worker) != target)
		return FALSE
	if(!step_onto(worker, target))
		return TRUE
	route.Cut(1, 2)
	target = length(route) ? route[1] : work
	return TRUE

/// One piece done: counts it, and plans the next
/datum/amas_task/array_trip/proc/piece_done()
	finished_pieces++
	brain.note_progress(capitalize(describe()))
	move_on()

/// Whether a tile picked for a walkway still needs work: a catwalk out in space and the site's cable on it
/datum/amas_task/array_trip/proc/walkway_needed(turf/spot)
	return isturf(spot) && (!amas_solar_walkway(spot) || isnull(amas_cable_net(spot)))

/// One step of lengthening a walkway: lattice, then a catwalk out in space, then cable joined to the site
/datum/amas_task/array_trip/proc/build_walkway(mob/living/worker, turf/spot)
	switch(work_stage())
		if("lattice")
			if(!amas_silo_pay(AMAS_ROD_COST, "rods for [describe_site()] (Engineering)", worker))
				head_back("the silo could not spare iron for rods")
				return
			new /obj/structure/lattice(spot)
			playsound(spot, 'sound/items/weapons/genhit.ogg', 50, TRUE)
		if("catwalk")
			var/obj/structure/lattice/lattice = locate() in spot
			if(!lattice || !amas_silo_pay(AMAS_ROD_COST, "rods for [describe_site()] (Engineering)", worker))
				head_back("the silo could not spare iron for rods")
				return
			lattice.replace_with_catwalk()
			playsound(spot, 'sound/items/weapons/genhit.ogg', 50, TRUE)
		if("cable")
			if(!amas_silo_pay(AMAS_CABLE_PIECE_COST, "cable for [describe_site()] (Engineering)", worker))
				head_back("the silo could not spare cable")
				return
			amas_lay_cable(spot, CABLE_LAYER_2)
			playsound(spot, 'sound/items/deconstruct.ogg', 25, TRUE)
			var/list/added = SSamas.solar_added(site_ref?.resolve())
			added[2]++
			piece_done()

/datum/amas_task/array_trip/start_job(mob/living/worker)
	switch(work_stage())
		if("lattice")
			worker.visible_message(span_notice("[worker] starts laying a lattice out into space."))
		if("catwalk", "plating")
			worker.visible_message(span_notice("[worker] starts laying rods across the lattice."))
		if("cable")
			worker.visible_message(span_notice("[worker] starts laying cable."))

/**
 * Fits better glass to the solar panels the station has: two sheets of titanium, plasma or plastitanium glass make a
 * panel give two, three or four times what plain glass does. The old glass goes back to the silo.
 */
/datum/amas_task/array_trip/upgrade_solars
	name = "Fitting better glass to solar panels"
	work_time = 3 SECONDS
	tool_type = /obj/item/crowbar
	/// The best glass tier fitted this trip, for the log
	var/fitted_tier = 0

/datum/amas_task/array_trip/upgrade_solars/next_work(obj/machinery/power/solar_control/console, turf/from)
	var/tier = amas_solar_glass_tier()
	if(tier < 2 || !istype(console))
		return null
	var/list/by_distance = list()
	for(var/obj/machinery/power/solar/panel as anything in console.connected_panels)
		if(panel.z == from.z && panel.power_tier < tier && !(panel.machine_stat & BROKEN))
			by_distance[panel] = get_dist(from, panel)
	by_distance = sortTim(by_distance, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)
	var/tries = 0
	for(var/obj/machinery/power/solar/panel as anything in by_distance)
		if(tries++ >= 6)
			break
		for(var/direction in GLOB.cardinals)
			var/turf/stand = get_step(panel, direction)
			if(amas_solar_walkway(stand) && !amas_edge_blocked(stand, get_turf(panel)))
				return list(panel, stand)
	return null

/datum/amas_task/array_trip/upgrade_solars/work_needed(obj/machinery/power/solar/panel)
	return istype(panel) && !(panel.machine_stat & BROKEN) && panel.control && panel.power_tier < amas_solar_glass_tier()

/datum/amas_task/array_trip/upgrade_solars/callout_line()
	return site_ref?.resolve() ? "Fitting better glass to [describe_site()]." : null

/datum/amas_task/array_trip/upgrade_solars/start_job(mob/living/worker)
	if(istype(target, /obj/machinery/power/solar/deployable))
		worker.visible_message(span_notice("[worker] lines up new glass on [target]."))
		return
	worker.visible_message(span_notice("[worker] pries the glass off [target]."))

/datum/amas_task/array_trip/upgrade_solars/do_job(mob/living/worker)
	var/obj/machinery/power/solar/panel = target
	if(!istype(panel) || !work_needed(panel))
		return
	var/tier = amas_solar_glass_tier()
	var/datum/material/glass = SSmaterials.get_material(amas_solar_glass_material(tier))
	if(!amas_silo_pay(amas_solar_glass_cost(tier), "[LOWER_TEXT(glass.name)] for solar panels (Engineering)", worker))
		head_back("the silo could not spare the glass")
		return
	// A colony panel's plain glass came fitted from the RCF and does not come off whole; better glass does
	if(!istype(panel, /obj/machinery/power/solar/deployable) || panel.power_tier > 1)
		amas_solar_refund_glass(panel.power_tier, worker)
	var/obj/machinery/power/solar_control/control = panel.control
	panel.unset_control()
	panel.power_tier = tier
	panel.material_type = glass.type
	if(control)
		panel.set_control(control)
	panel.update_appearance(UPDATE_OVERLAYS)
	playsound(panel, 'sound/machines/click.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] fits [LOWER_TEXT(glass.name)] to [panel]."))
	fitted_tier = max(fitted_tier, tier)
	piece_done()

/datum/amas_task/array_trip/upgrade_solars/report_trip()
	if(!finished_pieces)
		return
	var/datum/material/glass = SSmaterials.get_material(amas_solar_glass_material(fitted_tier))
	brain.log_activity("Fitted [LOWER_TEXT(glass.name)] to [finished_pieces] solar panel\s at [describe_site()].")
	log_game("AMAS: [brain.body.real_name] fitted better glass to [finished_pieces] solar panels at [describe_site()].")

/**
 * Builds new solar panels onto an array: lattice and plating out in space, a piece of cable joined to the array, then a
 * panel frame from the autolathe and the best glass the silo can spare. Once every walkway has panels on both sides,
 * it lengthens a walkway straight on, with a catwalk and cable, and builds beside that.
 */
/datum/amas_task/array_trip/expand_solars
	name = "Adding panels to a solar array"
	work_time = 2 SECONDS

/**
 * Solar arrays, and on a level with no solar array at all, like Moonstation's surface, its wind farms: the sun shines on
 * the moon too (Aeri, Dec 31), so panels go up along the farm's walkways, and once a few stand a console goes up to turn them.
 */
/datum/amas_task/array_trip/expand_solars/get_sites(z_level)
	. = amas_solar_sites(z_level)
	if(length(.))
		return
	. = amas_wind_farm_sites(z_level)

/datum/amas_task/array_trip/expand_solars/next_work(obj/machinery/power/site, turf/from)
	if(isnull(site.powernet) || !amas_solar_glass_tier(amas_add_materials(amas_solar_frame_cost(), AMAS_ROD_COST)))
		return null
	var/obj/machinery/power/solar_control/console = site
	if(istype(console) && !length(console.connected_panels))
		return null
	var/list/added = SSamas.solar_added(site)
	if(added[1] >= AMAS_SOLAR_EXPAND_MAX)
		return null
	var/list/found_site = amas_solar_build_site(site.powernet, site, from.z, from, allow_walkway = added[2] < AMAS_SOLAR_SPINE_MAX)
	if(isnull(found_site))
		return null
	kind = found_site[3]
	return list(found_site[1], found_site[2])

/datum/amas_task/array_trip/expand_solars/work_needed(turf/spot)
	var/obj/machinery/power/site = site_ref?.resolve()
	if(!isturf(spot) || QDELETED(site))
		return FALSE
	if(kind == "walkway")
		return walkway_needed(spot)
	return isnull(locate(/obj/machinery/power/solar) in spot) && !spot.is_blocked_turf(exclude_mobs = TRUE)

/datum/amas_task/array_trip/expand_solars/work_stage()
	if(kind == "walkway")
		return ..()
	var/turf/spot = work
	if(!isturf(spot))
		return null
	if(amas_needs_lattice(spot))
		return "lattice"
	// A catwalk under each panel, not plating, the way the station's own arrays are laid (Aeri, Jan 1)
	if(isspaceturf(spot) && isnull(locate(/obj/structure/lattice/catwalk) in spot))
		return "catwalk"
	if(isnull(amas_cable_net(spot)))
		return "cable"
	return "panel"

/datum/amas_task/array_trip/expand_solars/callout_line()
	return site_ref?.resolve() ? "Adding panels to [describe_site()]." : null

/datum/amas_task/array_trip/expand_solars/start_job(mob/living/worker)
	if(work_stage() == "panel")
		worker.visible_message(span_notice("[worker] starts bolting down a solar panel frame."))
		return
	return ..()

/datum/amas_task/array_trip/expand_solars/do_job(mob/living/worker)
	var/turf/spot = target
	var/obj/machinery/power/console = site_ref?.resolve()
	if(!isturf(spot) || QDELETED(console) || !work_needed(spot))
		return
	if(kind == "walkway")
		build_walkway(worker, spot)
		return
	switch(work_stage())
		if("lattice")
			if(!amas_silo_pay(AMAS_ROD_COST, "rods for [describe_site()] (Engineering)", worker))
				head_back("the silo could not spare iron for rods")
				return
			new /obj/structure/lattice(spot)
			playsound(spot, 'sound/items/weapons/genhit.ogg', 50, TRUE)
		if("catwalk")
			var/obj/structure/lattice/lattice = locate() in spot
			if(!lattice || !amas_silo_pay(AMAS_ROD_COST, "rods for [describe_site()] (Engineering)", worker))
				head_back("the silo could not spare iron for rods")
				return
			lattice.replace_with_catwalk()
			playsound(spot, 'sound/items/weapons/genhit.ogg', 50, TRUE)
		if("cable")
			if(!amas_silo_pay(AMAS_CABLE_PIECE_COST, "cable for [describe_site()] (Engineering)", worker))
				head_back("the silo could not spare cable")
				return
			amas_lay_cable(spot, CABLE_LAYER_2)
			playsound(spot, 'sound/items/deconstruct.ogg', 25, TRUE)
		if("panel")
			build_panel(worker, spot, console)

/// Bolts a printed frame onto the cable and puts the best glass the silo can spare in it
/datum/amas_task/array_trip/expand_solars/proc/build_panel(mob/living/worker, turf/spot, obj/machinery/power/site)
	// Colony gear first: a flat-packed panel from the RCF comes with plain glass and takes better glass on top
	var/colony = amas_station_has_rcf()
	var/list/frame_cost = colony ? amas_colony_panel_cost() : amas_solar_assembly_cost()
	var/tier = amas_solar_glass_tier(frame_cost)
	if(!tier)
		head_back("the silo could not spare a panel frame and glass")
		return
	var/datum/material/glass = SSmaterials.get_material(amas_solar_glass_material(tier))
	var/list/cost = (colony && tier <= 1) ? frame_cost : amas_add_materials(frame_cost, amas_solar_glass_cost(tier))
	var/noun = colony ? "a flat-packed solar panel from the RCF with [LOWER_TEXT(glass.name)] (Engineering)" : "a solar panel with [LOWER_TEXT(glass.name)] (Engineering)"
	if(!amas_silo_pay(cost, noun, worker))
		head_back("the silo could not spare a panel frame and glass")
		return
	var/obj/machinery/power/solar/panel
	if(colony)
		panel = new /obj/machinery/power/solar/deployable(spot)
	else
		var/obj/item/solar_assembly/assembly = new(spot)
		assembly.glass_type = glass.sheet_type
		assembly.set_anchored(TRUE)
		panel = new /obj/machinery/power/solar(spot, assembly)
	panel.power_tier = tier
	panel.material_type = glass.type
	panel.update_appearance(UPDATE_OVERLAYS)
	playsound(spot, 'sound/machines/click.ogg', 50, TRUE)
	var/message = colony ? "[worker] unfolds a colony solar panel[tier > 1 ? " and fits [LOWER_TEXT(glass.name)] to it" : ""]." : "[worker] fits [LOWER_TEXT(glass.name)] to a new solar panel."
	worker.visible_message(span_notice(message))
	var/obj/machinery/power/solar_control/console = site
	if(istype(console))
		amas_solar_track(console)
	else
		SSamas.plan_solar_console(site)
	var/list/added = SSamas.solar_added(site)
	added[1]++
	piece_done()

/datum/amas_task/array_trip/expand_solars/report_trip()
	var/obj/machinery/power/console = site_ref?.resolve()
	if(!finished_pieces || isnull(console))
		return
	var/list/added = SSamas.solar_added(console)
	brain.log_activity("Built onto [describe_site()]: [added[1]] new panels and [added[2]] tiles of walkway so far this shift.")
	log_game("AMAS: [brain.body.real_name] added [finished_pieces] pieces to the solar array at [AREACOORD(console)].")

/**
 * Puts up wind turbines from the RCF, outdoors on a planet with air: at a wind farm the map already has, like
 * Moonstation's, or beside a solar array that stands outdoors, like Icebox's. Each one sits on a piece of cable joined
 * to the site and turns on its own, and many times faster in a storm.
 */
/datum/amas_task/array_trip/build_wind_turbines
	name = "Putting up wind turbines"
	work_time = 3 SECONDS
	tool_type = /obj/item/multitool

/// A wind site is a solar array's console, or one turbine of each wind farm, one per powernet
/datum/amas_task/array_trip/build_wind_turbines/get_sites(z_level)
	. = amas_solar_sites(z_level)
	. += amas_wind_farm_sites(z_level)

/// One turbine of each wind farm on a level, one per powernet
/proc/amas_wind_farm_sites(z_level)
	. = list()
	var/list/nets_seen = list()
	for(var/obj/machinery/power/colony_wind_turbine/turbine as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/colony_wind_turbine))
		if(turbine.z != z_level || !is_station_level(turbine.z) || isnull(turbine.powernet) || nets_seen[turbine.powernet])
			continue
		nets_seen[turbine.powernet] = TRUE
		. += turbine

/datum/controller/subsystem/amas
	/// Wind farms that have a solar console planned for their panels, by a weakref to the farm's turbine
	var/list/datum/weakref/solar_consoles_planned = list()

/// How many loose panels a wind farm gets before a console goes up to turn them toward the sun
#define AMAS_SOLAR_CONSOLE_PANELS 4

/**
 * Plans a solar console for the panels on a wind farm, once a few stand: the farm's cable has to reach a powered room,
 * and the console goes on that cable there, so it finds the panels. An engineer then prints the board and builds it,
 * the same way a bombed machine goes back (blast_rebuild.dm).
 */
/datum/controller/subsystem/amas/proc/plan_solar_console(obj/machinery/power/site)
	var/datum/powernet/net = site.powernet
	if(isnull(net))
		return
	for(var/datum/weakref/key as anything in solar_consoles_planned)
		var/obj/machinery/power/planned_site = key.resolve()
		if(planned_site?.powernet == net)
			return
	var/loose = 0
	for(var/obj/machinery/power/solar/panel in net.nodes)
		if(!panel.control)
			loose++
	if(loose < AMAS_SOLAR_CONSOLE_PANELS)
		return
	if(locate(/obj/machinery/power/solar_control) in net.nodes)
		return
	var/turf/best
	for(var/obj/structure/cable/cable as anything in net.cables)
		var/turf/spot = get_turf(cable)
		var/area/room = get_area(spot)
		if(!istype(room, /area/station) || istype(room, /area/station/solars) || amas_in_engine(spot))
			continue
		if(QDELETED(room.apc) || (room.apc.machine_stat & BROKEN) || !isfloorturf(spot) || spot.is_blocked_turf(exclude_mobs = TRUE) || (locate(/obj/machinery) in spot))
			continue
		if(isnull(best) || get_dist(spot, site) < get_dist(best, site))
			best = spot
	if(isnull(best))
		return
	solar_consoles_planned[WEAKREF(site)] = TRUE
	amas_plan_machine(best, /obj/machinery/power/solar_control, "a solar console for [get_area_name(site, TRUE)]")
	log_game("AMAS: planned a solar console at [AREACOORD(best)] for the panels on the wind farm at [AREACOORD(site)].")

/datum/amas_task/array_trip/build_wind_turbines/next_work(obj/machinery/power/site, turf/from)
	if(isnull(site.powernet) || !amas_power_silo_affords(amas_add_materials(amas_wind_turbine_cost(), AMAS_CABLE_PIECE_COST)) || !amas_station_has_rcf())
		return null
	var/list/added = SSamas.solar_added(site)
	if(added[3] >= AMAS_WIND_TURBINES_MAX)
		return null
	var/list/found = amas_solar_build_site(site.powernet, site, from.z, from, allow_walkway = added[2] < AMAS_SOLAR_SPINE_MAX, want_turbine = TRUE)
	if(isnull(found))
		return null
	kind = found[3]
	return list(found[1], found[2])

/datum/amas_task/array_trip/build_wind_turbines/work_needed(turf/spot)
	if(!isturf(spot))
		return FALSE
	if(kind == "walkway")
		return walkway_needed(spot)
	return isnull(locate(/obj/machinery/power/colony_wind_turbine) in spot) && !spot.is_blocked_turf(exclude_mobs = TRUE)

/datum/amas_task/array_trip/build_wind_turbines/work_stage()
	if(kind == "walkway")
		return ..()
	var/turf/spot = work
	return (isturf(spot) && isnull(amas_cable_net(spot))) ? "cable" : "turbine"

/datum/amas_task/array_trip/build_wind_turbines/callout_line()
	return site_ref?.resolve() ? "Putting wind turbines up by [describe_site()]." : null

/datum/amas_task/array_trip/build_wind_turbines/start_job(mob/living/worker)
	if(work_stage() == "turbine")
		worker.visible_message(span_notice("[worker] starts setting up a flat-packed wind turbine."))
		return
	return ..()

/datum/amas_task/array_trip/build_wind_turbines/do_job(mob/living/worker)
	var/turf/spot = target
	var/obj/machinery/power/site = site_ref?.resolve()
	if(!isturf(spot) || QDELETED(site) || !work_needed(spot))
		return
	if(kind == "walkway")
		build_walkway(worker, spot)
		return
	if(work_stage() == "cable")
		if(!amas_silo_pay(AMAS_CABLE_PIECE_COST, "cable for a wind turbine (Engineering)", worker))
			head_back("the silo could not spare cable")
			return
		amas_lay_cable(spot, CABLE_LAYER_2)
		playsound(spot, 'sound/items/deconstruct.ogg', 25, TRUE)
		return
	if(!amas_silo_pay(amas_wind_turbine_cost(), "a flat-packed wind turbine from the RCF (Engineering)", worker))
		head_back("the silo could not spare a wind turbine")
		return
	var/obj/machinery/power/colony_wind_turbine/turbine = new(spot)
	new /obj/effect/temp_visual/mook_dust(spot)
	playsound(spot, 'sound/machines/terminal/terminal_eject.ogg', 70, TRUE)
	worker.visible_message(span_notice("[worker] sets up [turbine]."))
	var/list/added = SSamas.solar_added(site)
	added[3]++
	piece_done()

/datum/amas_task/array_trip/build_wind_turbines/report_trip()
	if(!finished_pieces)
		return
	brain.log_activity("Put up wind turbines at [describe_site()]: [finished_pieces] piece\s of work this trip.")
	log_game("AMAS: [brain.body.real_name] built [finished_pieces] pieces of a wind farm at [describe_site()].")

/**
 * Emergency power while the rest is rebuilt: the station's P.A.C.M.A.N. generators, where they stand on a cable that
 * feeds the rooms. An engineer wrenches a loose one down onto the cable, fuels it from the ore silo, at a sheet of plasma (or uranium, for the high-output board) a sheet,
 * sets it to a level it runs at without overheating, and starts it. Once engineering stands down, the generators it
 * started are switched off again so the fuel is not burned for nothing.
 */
/datum/amas_task/run_pacman
	name = "Starting an emergency generator"
	work_time = 3 SECONDS
	tool_type = /obj/item/wrench

/datum/controller/subsystem/amas
	/// The generators engineering started for power work this round, by REF, so it switches off only its own
	var/list/power_generators_started = list()

/// What one sheet of a generator's fuel costs from the silo
/proc/amas_pacman_sheet_cost(obj/machinery/power/port_gen/pacman/generator)
	if(ispath(generator.sheet_path, /obj/item/stack/sheet/mineral/uranium))
		return list(/datum/material/uranium = SHEET_MATERIAL_AMOUNT)
	return list(/datum/material/plasma = SHEET_MATERIAL_AMOUNT)

/datum/amas_task/run_pacman/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/port_gen/pacman)

/datum/amas_task/run_pacman/needs_job(obj/machinery/power/port_gen/pacman/generator)
	if(!is_station_level(generator.z) || !istype(get_area(generator), /area/station) || (generator.machine_stat & BROKEN) || generator.panel_open)
		return FALSE
	// Switch off what engineering started, once it stands down
	if(!SSamas.power_recovery)
		return generator.active && SSamas.power_generators_started[REF(generator)]
	// A generator left in maintenance is a few minutes of power on a sheet of plasma, not worth an engineer's trip.
	// Snapshot 189: a cyborg set up a stray one in maintenance. Only engineering's own generators, or ones mapped in
	// place, are run, and only engineering's are wrenched down.
	var/area/place = get_area(generator)
	if(istype(place, /area/station/maintenance))
		return FALSE
	if(!generator.anchored && !istype(place, /area/station/engineering))
		return FALSE
	// One standing loose on a cable that feeds the rooms is wrenched down onto it first, as mapped ones usually stand
	if(!generator.anchored)
		var/datum/powernet/under = amas_cable_net(get_turf(generator))
		if(!under || !amas_net_serves_rooms(under, list()))
			return FALSE
	else if(!amas_net_serves_rooms(generator.powernet, list()))
		return FALSE
	var/can_refuel = generator.sheets < AMAS_PACMAN_FUEL_LOAD && amas_power_silo_affords(amas_pacman_sheet_cost(generator))
	// A running generator is topped up when it runs low; one standing idle is started on what it holds, or on fuel
	if(generator.active)
		return generator.sheets < AMAS_PACMAN_LOW_FUEL && can_refuel
	return generator.sheets >= 1 || can_refuel

/datum/amas_task/run_pacman/do_job(mob/living/worker)
	var/obj/machinery/power/port_gen/pacman/generator = target
	var/key = REF(generator)
	if(!SSamas.power_recovery)
		if(generator.active)
			generator.TogglePower()
		SSamas.power_generators_started -= key
		worker.visible_message(span_notice("[worker] switches [generator] off."))
		log_game("AMAS: [worker.real_name] switched off [generator] at [AREACOORD(generator)] after power recovery.")
		return
	if(!generator.anchored)
		generator.set_anchored(TRUE)
		generator.connect_to_network()
		playsound(generator, 'sound/items/tools/ratchet.ogg', 40, TRUE)
	var/loaded = 0
	var/list/sheet_cost = amas_pacman_sheet_cost(generator)
	while(generator.sheets < AMAS_PACMAN_FUEL_LOAD && amas_power_silo_affords(sheet_cost) && amas_silo_pay(sheet_cost, "fuel for [generator.name]", worker))
		generator.sheets++
		loaded++
	// Level three runs without the heat climbing toward a meltdown, as anyone who has watched one would set it
	generator.power_output = AMAS_PACMAN_SAFE_LEVEL
	if(!generator.active)
		generator.TogglePower()
	if(generator.active)
		SSamas.power_generators_started[key] = TRUE
	worker.visible_message(span_notice("[worker] [loaded ? "loads [loaded] sheet\s of fuel into [generator] and " : ""][generator.active ? "starts it up" : "tries to start it"]."))
	playsound(generator, 'sound/machines/click.ogg', 40, TRUE)
	brain.log_activity("[generator.active ? "Started" : "Could not start"] the emergency generator at [get_area_name(generator, TRUE)] with [loaded] sheet\s of fuel from the silo.")
	log_game("AMAS: [worker.real_name] fuelled [generator] with [loaded] sheets and set it to level [generator.power_output] at [AREACOORD(generator)] (active [generator.active]).")

/**
 * Ties generation that feeds no rooms straight into the grid: a solar array or wind farm whose cable reaches no APC and
 * no grid SMES gets a run of cable out to the nearest net that does, as Moonstation's outer turbine farms need. New
 * generation needs no SMES of its own; on the grid, it feeds the rooms directly. Laid the same way as wiring up an
 * array, from the unit's own coil, outside the station's rooms.
 */
/datum/amas_task/wire_solars/grid_tie
	name = "Tying generation into the grid"

/// The station's generation sites on a level whose power reaches no rooms: solar consoles, and one turbine per wind farm
/proc/amas_unserved_generation(z_level)
	. = list()
	var/list/serves = list()
	var/list/seen_nets = list()
	var/list/sites = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control) + SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/colony_wind_turbine)
	for(var/obj/machinery/power/site as anything in sites)
		if(site.z != z_level || (site.machine_stat & BROKEN) || isnull(site.powernet) || seen_nets[site.powernet])
			continue
		seen_nets[site.powernet] = TRUE
		if(istype(site, /obj/machinery/power/colony_wind_turbine) && !amas_wind_turbine_turning(site))
			continue
		if(!amas_net_serves_rooms(site.powernet, serves))
			. += site

/// The nets on a level that feed rooms, to tie into
/proc/amas_room_nets(z_level)
	. = list()
	for(var/obj/machinery/power/terminal/terminal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/terminal))
		if(terminal.z != z_level || isnull(terminal.powernet) || (terminal.powernet in .))
			continue
		if(istype(terminal.master, /obj/machinery/power/apc) || (istype(terminal.master, /obj/machinery/power/smes) && amas_smes_feeds_grid(terminal.master)))
			. += terminal.powernet

/datum/amas_task/wire_solars/grid_tie/pick_target()
	if(!SSamas.power_recovery || isnull(get_coil()))
		return FALSE
	var/closest_distance = INFINITY
	for(var/obj/machinery/power/site as anything in amas_unserved_generation(brain.body.z))
		if(console_claimed(site))
			continue
		var/list/turf/found_gap = find_gap(site)
		if(!length(found_gap))
			SSamas.power_search_misses["[name]: no cable route to the grid"] += 1
			continue
		// Out over space the unit needs a way across the lattice; on a planet or inside it simply walks there
		var/list/turf/approach = isspaceturf(found_gap[1]) ? amas_catwalk_approach(found_gap[1], unbolt = issilicon(brain.body)) : list()
		if(isnull(approach))
			SSamas.power_search_misses["[name]: no way out to the work"] += 1
			continue
		var/list/turf/found_route = approach + found_gap
		if(!brain.is_reachable(found_route[1]))
			SSamas.power_search_misses["[name]: no way out to the work"] += 1
			continue
		var/distance = get_dist(brain.body, found_route[1])
		if(distance >= closest_distance)
			continue
		closest_distance = distance
		console_ref = WEAKREF(site)
		gap = found_gap
		route = found_route
		target = found_route[1]
	return !isnull(target)

/datum/amas_task/wire_solars/grid_tie/find_gap(obj/machinery/power/site)
	if(isnull(site.powernet) || amas_net_serves_rooms(site.powernet, list()))
		return null
	var/list/to_nets = amas_room_nets(site.z)
	var/list/turf/found_gap = amas_find_cable_gap(site.powernet, to_nets, AMAS_GRID_TIE_MAX, eva = TRUE)
	if(!length(found_gap) && get_rods())
		found_gap = amas_find_cable_gap(site.powernet, to_nets, AMAS_GRID_TIE_MAX, eva = TRUE, bridge = TRUE)
	// The grid's cable often runs just inside the station: then the run may cross bare plating to reach it
	if(!length(found_gap))
		found_gap = amas_find_cable_gap(site.powernet, to_nets, AMAS_GRID_TIE_MAX)
	if(!length(found_gap) || isnull(get_coil()))
		return null
	var/turf/first = found_gap[1]
	if(first.z != brain.body.z)
		return null
	if(isnull(get_rods()))
		for(var/turf/spot as anything in found_gap)
			if(amas_needs_catwalk(spot))
				return null
	return found_gap

/datum/amas_task/wire_solars/grid_tie/finish_wiring(mob/living/worker)
	var/obj/machinery/power/site = console_ref?.resolve()
	if(QDELETED(site) || !amas_net_serves_rooms(site.powernet, list()))
		return
	brain.log_activity("Tied the generation at [get_area_name(site, TRUE)] into the grid.")
	log_game("AMAS: [worker.real_name] tied [site] at [AREACOORD(site)] into the grid.")

/datum/amas_task/wire_solars/grid_tie/describe()
	var/obj/machinery/power/site = console_ref?.resolve()
	return "tying the generation at [site ? get_area_name(site, TRUE) : "nowhere"] into the grid"

/datum/amas_task/wire_solars/grid_tie/callout_line()
	var/obj/machinery/power/site = console_ref?.resolve()
	return site ? "Tying the [get_area_name(site, TRUE)] generation into the grid." : null

#undef AMAS_CABLE_PIECE_COST
#undef AMAS_ROD_COST
#undef AMAS_POWER_HEADROOM
#undef AMAS_POWER_SHORT_WAIT
#undef AMAS_POWER_AVERAGE_WINDOW
#undef AMAS_POWER_ORDER_BELOW
#undef AMAS_POWER_BUDGET_CRATES
#undef AMAS_POWER_RECOVERED_WAIT
#undef AMAS_POWER_RESTART_WAIT
#undef AMAS_SOLAR_CONSOLE_PANELS
#undef AMAS_SOLAR_EXPAND_MAX
#undef AMAS_SOLAR_SPINE_MAX
#undef AMAS_WIND_TURBINES_MAX
#undef AMAS_SOLAR_LOOKAHEAD
#undef AMAS_SOLAR_SEARCH_WAIT
#undef AMAS_SOLAR_BUILD_RANGE
#undef AMAS_SOLAR_MAP_EDGE
#undef AMAS_POWER_CREW_MAX
#undef AMAS_POWER_IDLE_HOLD
#undef AMAS_POWER_STALE_ORDER
#undef AMAS_GRID_TIE_MAX
#undef AMAS_PACMAN_FUEL_LOAD
#undef AMAS_PACMAN_LOW_FUEL
#undef AMAS_PACMAN_SAFE_LEVEL
