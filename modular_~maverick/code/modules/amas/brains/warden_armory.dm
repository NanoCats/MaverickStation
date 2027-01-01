/**
 * The warden keeps the armory.
 *
 * It opens the armory shutters when the alert level reaches amber and shuts them again once it drops. It unpacks weapon
 * crates that cargo delivers to Security, and racks what off-duty officers leave on the armory desk. And when it is not busy, it walks the armory and puts things where they belong:
 * weapons with weapons, ammo with ammo, armor with armor, tactical gear with tactical gear. Each rack or table holds one
 * kind of thing. A shelf keeps the kind most of its items already are, so a mapped armory keeps its layout, and an empty
 * shelf takes whatever kind needs room, preferring a rack for guns and armor and a table for ammo and small gear, next to
 * shelves of the same kind. Whatever the map put on a shelf stays where the map put it, so mixed racks keep their look.
 * Items on a shelf it touched are laid out the way mapped armories are: copies of one thing stacked a few pixels apart
 * on a diagonal, different things on a rack spread side by side, and small gear on a table in a neat grid.
 *
 * It moves one item at a time, by hand, and only items lying loose: nothing out of lockers, nothing from someone's hands.
 */

/// Which armory shelf an item belongs on, or null for things the warden leaves alone
/proc/amas_armory_category(obj/item/item)
	if(!istype(item) || item.anchored || HAS_TRAIT(item, TRAIT_NODROP))
		return null
	if(istype(item, /obj/item/gun) || istype(item, /obj/item/melee) || istype(item, /obj/item/storage/toolbox/guncase))
		return AMAS_ARMORY_WEAPONS
	if(istype(item, /obj/item/ammo_box) || istype(item, /obj/item/ammo_casing) || istype(item, /obj/item/stock_parts/power_store))
		return AMAS_ARMORY_AMMO
	if(istype(item, /obj/item/clothing/suit/armor) || istype(item, /obj/item/clothing/head/helmet))
		return AMAS_ARMORY_ARMOR
	if(istype(item, /obj/item/storage/belt/military/assault) || istype(item, /obj/item/clothing/gloves/tackler/combat) || istype(item, /obj/item/grenade) || istype(item, /obj/item/shield) || istype(item, /obj/item/restraints) \
		|| istype(item, /obj/item/assembly/flash) || istype(item, /obj/item/storage/box) || istype(item, /obj/item/storage/belt/security) \
		|| istype(item, /obj/item/clothing/mask/gas) || istype(item, /obj/item/clothing/glasses/hud/security))
		return AMAS_ARMORY_TACTICAL
	return null

/// Whether this turf is in an armory
/proc/amas_is_armory(turf/spot)
	return istype(get_area(spot), /area/station/security/armory)

/// The rack or table on a turf, if any
/proc/amas_shelf_on(turf/spot)
	return (locate(/obj/structure/rack) in spot) || amas_plain_table(spot)

/**
 * A table on this turf that things may be set down on: not an operating table or a field repair bench.
 * Snapshot 189: a research cyborg kept stocking Robotics' surgery table with parts.
 */
/proc/amas_plain_table(turf/spot)
	for(var/obj/structure/table/table in spot)
		if(!istype(table, /obj/structure/table/optable))
			return table
	return null

/// Items on a turf that belong in the armory
/proc/amas_armory_items_on(turf/spot)
	var/list/items = list()
	for(var/obj/item/item in spot)
		if(amas_armory_category(item))
			items += item
	return items

/// Whether a kind of armory gear belongs on a rack rather than a table
/proc/amas_armory_kind_wants_rack(kind)
	return kind == AMAS_ARMORY_WEAPONS || kind == AMAS_ARMORY_ARMOR

/**
 * Every armory item the map put on a shelf, keyed by its weakref, with the turf it sat on. Taken once at roundstart,
 * so the warden leaves the mapped layout alone and only sorts what was moved or brought in.
 */
/datum/amas_globals/var/list/armory_mapped_items = list()

/// Notes where the map put the armory's gear
/proc/amas_note_armory_layout()
	GLOB.amas.armory_mapped_items.Cut()
	for(var/area/station/security/armory/armory in GLOB.areas)
		for(var/turf/spot as anything in armory.get_turfs_from_all_zlevels())
			if(!amas_shelf_on(spot))
				continue
			for(var/obj/item/item as anything in amas_armory_items_on(spot))
				GLOB.amas.armory_mapped_items[WEAKREF(item)] = spot

/// Whether an item still sits on the shelf the map put it on
/proc/amas_armory_where_mapped(obj/item/item)
	return GLOB.amas.armory_mapped_items[WEAKREF(item)] == item.loc

/**
 * Lays out the items on a shelf the way mapped armories are, with copies of one thing together. On a rack, copies stack
 * on a diagonal 4 pixels apart, like a row of racked disablers. Armor and helmets share the diagonal, like a mapped armor
 * rack. Different weapons on one rack spread side by side, like a mapped shotgun rack. On a table, each kind of thing
 * gets its own spot in a small grid, with copies piled a little apart.
 */
/proc/amas_arrange_shelf(turf/spot, preview = FALSE)
	var/list/items = amas_armory_items_on(spot)
	if(!length(items))
		return
	items = sortTim(items, GLOBAL_PROC_REF(cmp_amas_shelf_item))
	var/category = amas_armory_category(items[1])
	var/on_rack = !isnull(locate(/obj/structure/rack) in spot)
	var/list/groups = list()
	for(var/obj/item/item as anything in items)
		LAZYADD(groups[item.type], item)
	var/group_count = length(groups)
	var/group_index = 0
	for(var/item_type in groups)
		group_index++
		var/list/copies = groups[item_type]
		for(var/copy_index in 1 to length(copies))
			var/obj/item/item = copies[copy_index]
			if(amas_armory_where_mapped(item))
				continue
			var/step = min(copy_index - 1, 3)
			var/offset_x
			var/offset_y
			if(on_rack && (group_count == 1 || category == AMAS_ARMORY_ARMOR))
				offset_x = step * 4
				offset_y = step * 4
			else if(on_rack)
				offset_x = round((group_index - 1) * 16 / (group_count - 1)) - 8 + step * 2
				offset_y = step * 2
			else
				var/column = (group_index - 1) % 3
				var/row = round((group_index - 1) / 3)
				offset_x = -8 + column * 8 + step * 2
				offset_y = 4 - row * 8 - step * 2
			if(item.pixel_x == offset_x && item.pixel_y == offset_y && item.dir == SOUTH)
				continue
			if(preview)
				return TRUE
			item.setDir(SOUTH)
			item.pixel_x = offset_x
			item.pixel_y = offset_y
	return FALSE

/proc/cmp_amas_shelf_item(obj/item/a, obj/item/b)
	return sorttext("[b.type]", "[a.type]")

/datum/amas_brain/security/warden
	/// The kind of thing each armory shelf holds, keyed by the shelf's turf
	var/list/shelf_kinds = list()
	/// world.time of the next look over the armory
	var/next_armory_check = 0
	/// Actual unpacked items and their last known loose positions, independent of the empty crate.
	var/list/unpacked_items = list()
	/// Whether we opened the armory shutters for the alert
	var/opened_armory = FALSE

/// Every rack and table turf in the armories on our level
/datum/amas_brain/security/warden/proc/armory_shelves()
	var/list/shelves = list()
	for(var/area/station/security/armory/armory in GLOB.areas)
		for(var/turf/spot as anything in armory.get_turfs_by_zlevel(body.z))
			if(amas_shelf_on(spot))
				shelves += spot
	return shelves

/// Decides which kind of thing a shelf holds: whatever most of its items are. Empty shelves stay open.
/datum/amas_brain/security/warden/proc/read_shelf(turf/spot)
	if(shelf_kinds[spot])
		if(length(amas_armory_items_on(spot)))
			return shelf_kinds[spot]
		shelf_kinds -= spot
	var/list/counts = list()
	for(var/obj/item/item as anything in amas_armory_items_on(spot))
		counts[amas_armory_category(item)] += 1
	var/best
	for(var/kind in counts)
		if(isnull(best) || counts[kind] > counts[best])
			best = kind
	if(best)
		shelf_kinds[spot] = best
	return best

/// Whether an item is somewhere it does not belong
/datum/amas_brain/security/warden/proc/out_of_place(obj/item/item)
	var/kind = amas_armory_category(item)
	if(isnull(kind) || !isturf(item.loc))
		return FALSE
	var/turf/spot = item.loc
	if(!amas_is_armory(spot))
		// Outside the armory we only fetch what came out of a crate we unpacked, or what an officer turned in
		if(SSamas.is_turned_in(item))
			return TRUE
		return unpacked_items[WEAKREF(item)] == spot
	if(!amas_shelf_on(spot))
		return TRUE
	if(amas_armory_where_mapped(item))
		return FALSE
	var/shelf_kind = read_shelf(spot)
	return shelf_kind && shelf_kind != kind

/// The shelf an item of this kind should go on: one of its kind with room, else an empty one next to its kind
/datum/amas_brain/security/warden/proc/shelf_for(kind, obj/item/incoming)
	var/list/shelves = armory_shelves()
	var/turf/best
	var/best_score = INFINITY
	for(var/turf/spot as anything in shelves)
		if(!is_reachable(spot) || in_danger_zone(spot))
			continue
		var/shelf_kind = read_shelf(spot)
		var/filled = length(amas_armory_items_on(spot))
		var/score
		if(shelf_kind == kind && filled < AMAS_ARMORY_SHELF_SPACE)
			score = filled
			if(incoming && (locate(incoming.type) in spot))
				score -= AMAS_ARMORY_SHELF_SPACE
		else if(isnull(shelf_kind) && !filled)
			score = 100
			for(var/turf/neighbour as anything in shelves)
				if(get_dist(neighbour, spot) == 1 && read_shelf(neighbour) == kind)
					score = 50
					break
			// Guns and armor go on racks, ammo and small gear on tables, when there is a choice
			if(amas_armory_kind_wants_rack(kind) != !isnull(locate(/obj/structure/rack) in spot))
				score += 30
		else
			continue
		score += get_dist(body, spot) / 100
		if(score < best_score)
			best_score = score
			best = spot
	return best

/// Something in the armory out of place that we can put away, or null
/datum/amas_brain/security/warden/proc/find_stray()
	var/list/spots = list()
	for(var/area/station/security/armory/armory in GLOB.areas)
		spots += armory.get_turfs_by_zlevel(body.z)
	for(var/datum/weakref/key as anything in unpacked_items.Copy())
		var/obj/item/item = key.resolve()
		if(!item || item.loc != unpacked_items[key])
			unpacked_items -= key
			continue
		if(item.z == body.z)
			spots |= item.loc
	for(var/obj/item/turned_in as anything in SSamas.turned_in_items())
		if(turned_in.z == body.z)
			spots |= get_turf(turned_in)
	for(var/turf/spot as anything in spots)
		for(var/obj/item/item in spot)
			if(item.anchored || item.pulledby || !out_of_place(item) || !is_reachable(item))
				continue
			if(!shelf_for(amas_armory_category(item), item))
				supply_hold = "No available shelf for [item] in the armory"
				continue
			supply_hold = null
			return item
	return null

/// A closed crate in Security full of armory gear, waiting to be unpacked
/datum/amas_brain/security/warden/proc/find_delivery()
	var/datum/job_department/security = SSjob.get_department_type(/datum/job_department/security)
	for(var/area_type in security.department_delivery_areas)
		var/area/place = GLOB.areas_by_type[area_type]
		if(isnull(place))
			continue
		for(var/turf/spot as anything in place.get_turfs_by_zlevel(body.z))
			for(var/obj/structure/closet/crate/crate in spot)
				if(!crate.opened && amas_is_armory_crate(crate) && is_reachable(crate))
					return crate
	return null

/// Whether most of what is in a crate belongs in the armory
/proc/amas_is_armory_crate(obj/structure/closet/crate/crate)
	var/armory_gear = 0
	var/total = 0
	for(var/obj/item/item in crate)
		total++
		if(amas_armory_category(item))
			armory_gear++
	return total && armory_gear * 2 >= total

/// The shutters and buttons of the armory: button = list of the shutters it works
/datum/amas_brain/security/warden/proc/armory_buttons()
	var/list/found = list()
	for(var/obj/machinery/button/door/button as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/button/door))
		if(button.z != body.z || !button.id || button.panel_open || !amas_is_armory(get_turf(button)))
			continue
		var/list/shutters = list()
		for(var/obj/machinery/door/poddoor/shutter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/poddoor))
			if(shutter.id == button.id && shutter.z == button.z)
				shutters += shutter
		if(length(shutters))
			found[button] = shutters
	return found

/// Whether the armory shutters should be open now
/proc/amas_armory_should_open()
	return SSsecurity_level.get_current_level_as_number() >= AMAS_ARMORY_OPEN_LEVEL

/// A button to press to put the armory shutters where the alert level wants them, or null
/datum/amas_brain/security/warden/proc/armory_button_to_press()
	var/want_open = amas_armory_should_open()
	if(!want_open && !opened_armory)
		return null
	var/list/buttons = armory_buttons()
	for(var/obj/machinery/button/door/button as anything in buttons)
		var/obj/machinery/door/poddoor/shutter = buttons[button][1]
		if(!shutter.is_operational)
			continue
		if(want_open == !!shutter.density && is_reachable(button))
			return button
	return null

/// Armory work cuts in on watching the crew monitor: the shutters at once, crates and tidying now and then
/datum/amas_brain/security/warden/check_urgent()
	. = ..()
	if(!ishuman(body) || leaving)
		return
	if(current_task && !istype(current_task, /datum/amas_task/man_post) && !istype(current_task, /datum/amas_task/patrol))
		return
	var/obj/machinery/button/door/button = armory_button_to_press()
	if(button)
		var/datum/amas_task/armory_shutters/shutter_task = new(src)
		shutter_task.target = button
		give_task(shutter_task)
		return
	if(world.time < next_armory_check)
		return
	next_armory_check = world.time + AMAS_ARMORY_CHECK_INTERVAL
	var/obj/structure/closet/crate/crate = find_delivery()
	if(crate)
		var/datum/amas_task/unpack_crate/unpack = new(src)
		unpack.target = crate
		give_task(unpack)
		return
	var/obj/item/stray = find_stray()
	if(stray)
		var/datum/amas_task/put_away/put_away = new(src)
		put_away.target = stray
		give_task(put_away)
		return
	// A warden at the desk rarely reaches the patrol fallback.
	var/datum/amas_task/supply = supply_work()
	if(supply)
		give_task(supply)
		return
	for(var/turf/spot as anything in armory_shelves())
		if(is_reachable(spot) && !in_danger_zone(spot) && amas_arrange_shelf(spot, preview = TRUE))
			var/datum/amas_task/straighten_shelf/tidy = new(src)
			tidy.target = spot
			give_task(tidy)
			return

/// Straighten one display during downtime. Never touch the mapper's original arrangement.
/datum/amas_task/straighten_shelf
	name = "Straightening an armory shelf"
	work_time = 2 SECONDS

/datum/amas_task/straighten_shelf/needs_job(turf/spot)
	return amas_shelf_on(spot) && amas_arrange_shelf(spot, preview = TRUE)

/datum/amas_task/straighten_shelf/do_job(mob/living/worker)
	if(worker.Adjacent(target) && amas_shelf_on(target))
		amas_arrange_shelf(target)
		worker.visible_message(span_notice("[worker] straightens the display on [amas_shelf_on(target)]."))

/// Presses the armory shutter button: open on amber alert or higher, shut again after
/datum/amas_task/armory_shutters
	name = "Working the armory shutters"

/datum/amas_task/armory_shutters/pick_target()
	var/datum/amas_brain/security/warden/warden = brain
	target = warden.armory_button_to_press()
	return !isnull(target)

/datum/amas_task/armory_shutters/still_needed()
	var/datum/amas_brain/security/warden/warden = brain
	return !QDELETED(target) && warden.armory_button_to_press() == target

/datum/amas_task/armory_shutters/describe()
	return amas_armory_should_open() ? "opening the armory for the alert" : "closing the armory after the alert"

/datum/amas_task/armory_shutters/do_job(mob/living/worker)
	var/obj/machinery/button/door/button = target
	var/datum/amas_brain/security/warden/warden = brain
	var/opening = amas_armory_should_open()
	if(!button.attempt_press(worker))
		warden.log_activity("Could not work the armory shutters in [get_area_name(button, TRUE)].")
		return
	warden.opened_armory = opening
	SSamas.security_radio(worker, opening ? "Armory is open for the alert." : "Alert's down. Armory is closed.")

/// Opens a crate of armory gear delivered to Security, so its contents can go on the shelves
/datum/amas_task/unpack_crate
	name = "Unpacking a delivery"
	work_time = 2 SECONDS

/datum/amas_task/unpack_crate/still_needed()
	var/obj/structure/closet/crate/crate = target
	return !QDELETED(crate) && !crate.opened

/datum/amas_task/unpack_crate/describe()
	return "unpacking a delivery in [get_area_name(target, TRUE)]"

/datum/amas_task/unpack_crate/do_job(mob/living/worker)
	var/obj/structure/closet/crate/crate = target
	var/datum/amas_brain/security/warden/warden = brain
	if(crate.locked)
		if(!crate.allowed(worker))
			return
		crate.togglelock(worker, silent = TRUE)
	var/list/delivered = list()
	for(var/obj/item/item in crate)
		if(amas_armory_category(item))
			delivered += item
	if(crate.open(worker))
		var/datum/amas_receipt/ticket = SSamas.receiving[WEAKREF(crate)]
		if(ticket)
			ticket.unpacked_at = get_turf(crate)
		for(var/obj/item/item as anything in delivered)
			if(isturf(item.loc))
				warden.unpacked_items[WEAKREF(item)] = item.loc
		warden.next_armory_check = 0
		warden.log_activity("Unpacked [crate.name] in [get_area_name(crate, TRUE)].")

/// Carries one item to the right armory shelf and sets the shelf straight
/datum/amas_task/put_away
	name = "Putting away armory gear"
	continuous = TRUE
	/// What we are carrying
	var/obj/item/carried
	/// Set once the item is on its shelf
	var/done = FALSE

/datum/amas_task/put_away/Destroy()
	carried = null
	return ..()

/datum/amas_task/put_away/still_needed()
	if(done || QDELETED(target))
		return FALSE
	if(carried)
		return !QDELETED(carried) && (carried in brain.body.held_items)
	var/datum/amas_brain/security/warden/warden = brain
	return warden.out_of_place(target)

/datum/amas_task/put_away/describe()
	if(carried)
		return "putting \a [carried] away in [get_area_name(target, TRUE)]"
	return "picking up \a [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/put_away/do_job(mob/living/worker)
	var/datum/amas_brain/security/warden/warden = brain
	if(isnull(carried))
		var/obj/item/item = target
		var/turf/shelf = warden.shelf_for(amas_armory_category(item), item)
		if(isnull(shelf) || !warden.take_supply(item))
			done = TRUE
			return
		carried = item
		target = shelf
		return
	var/turf/shelf = target
	var/kind = amas_armory_category(carried)
	var/shelf_kind = warden.read_shelf(shelf)
	if(!amas_shelf_on(shelf) || (shelf_kind && shelf_kind != kind) || length(amas_armory_items_on(shelf)) >= AMAS_ARMORY_SHELF_SPACE)
		done = TRUE
		return
	if(!worker.transferItemToLoc(carried, shelf))
		done = TRUE
		return
	if(!warden.shelf_kinds[shelf])
		warden.shelf_kinds[shelf] = kind
	amas_arrange_shelf(shelf)
	warden.unpacked_items -= WEAKREF(carried)
	SSamas.armory_turn_ins -= WEAKREF(carried)
	warden.log_activity("Put \a [carried] on the [kind] shelf in [get_area_name(shelf, TRUE)].")
	carried = null
	done = TRUE
	// More to put away goes straight on
	warden.next_armory_check = 0

/datum/amas_task/put_away/on_end(mob/living/worker)
	if(carried && (carried in worker.held_items))
		worker.dropItemToGround(carried)
		if(isturf(carried.loc))
			var/datum/amas_brain/security/warden/warden = brain
			warden.unpacked_items[WEAKREF(carried)] = carried.loc
	carried = null
