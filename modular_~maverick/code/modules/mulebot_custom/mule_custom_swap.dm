/**
 * Swaps every stock MULEbot for a custom one, so maps, cargo orders and the exosuit fabricator
 * need no changes. Only the exact stock type is swapped. Subtypes like the paranormal mule stay as they are.
 */
SUBSYSTEM_DEF(mule_custom)
	name = "Custom MULEbots"
	ss_flags = SS_NO_FIRE
	dependencies = list(
		/datum/controller/subsystem/atoms,
	)
	/// Set to FALSE to leave stock mules alone
	var/enabled = TRUE

/datum/controller/subsystem/mule_custom/Initialize()
	RegisterSignal(SSdcs, COMSIG_GLOB_MOB_CREATED, PROC_REF(on_mob_created))
	if(enabled)
		for(var/mob/living/basic/bot/mulebot/stock in GLOB.mob_list)
			if(stock.type == /mob/living/basic/bot/mulebot)
				swap(stock)
	return SS_INIT_SUCCESS

/datum/controller/subsystem/mule_custom/proc/on_mob_created(datum/source, mob/created)
	SIGNAL_HANDLER
	if(!enabled || created.type != /mob/living/basic/bot/mulebot)
		return
#ifdef UNIT_TESTS
	// Tests spawn and delete mules on purpose. The swap test calls swap() itself.
	return
#endif
	// The signal fires at the very start of Initialize, so let the stock mule finish setting up first
	addtimer(CALLBACK(src, PROC_REF(swap), created), 1)

/// Replaces a stock mule with a custom one in the same spot and state. Returns the new mule.
/datum/controller/subsystem/mule_custom/proc/swap(mob/living/basic/bot/mulebot/stock)
	if(QDELETED(stock) || stock.type != /mob/living/basic/bot/mulebot)
		return null
	// Someone is driving it. Swapping would boot them out, so leave this one alone.
	if(stock.client || stock.mind || stock.paicard)
		return null
	var/turf/spot = get_turf(stock)
	if(!spot)
		return null

	var/mob/living/basic/bot/mulebot/custom/mule = new(spot)
	mule.name = stock.name
	mule.set_id(stock.id)
	mule.dir = stock.dir
	mule.mulebot_delivery_flags = stock.mulebot_delivery_flags
	mule.bot_access_flags = stock.bot_access_flags
	mule.ai_controller.set_blackboard_key(BB_MULEBOT_HOME_BEACON, stock.ai_controller.blackboard[BB_MULEBOT_HOME_BEACON])
	mule.ai_controller.set_blackboard_key(BB_MULEBOT_DESTINATION_BEACON, stock.ai_controller.blackboard[BB_MULEBOT_DESTINATION_BEACON])

	// Wires: copy the layout and which ones are cut
	mule.wires.wires = stock.wires.wires.Copy()
	mule.wires.colors = stock.wires.colors.Copy()
	for(var/wire in stock.wires.cut_wires)
		mule.wires.cut(wire)

	// Cell
	QDEL_NULL(mule.cell)
	if(stock.cell)
		var/obj/item/stock_parts/power_store/moved_cell = stock.cell
		stock.cell = null
		moved_cell.forceMove(mule)
		mule.assign_cell(moved_cell)
	else
		mule.assign_cell(null)

	// Damage
	if(stock.health < stock.maxHealth)
		mule.adjust_brute_loss(stock.maxHealth - stock.health)

	// Cargo: drop it off the old mule and load it on the new one. A rider rides the new one.
	var/atom/movable/cargo = stock.load
	if(cargo)
		stock.unload(0)
		if(isliving(cargo))
			mule.load(cargo)
		else if(isturf(cargo.loc))
			mule.load(cargo)

	if(!(stock.bot_mode_flags & BOT_MODE_ON))
		mule.turn_off()

	qdel(stock)
	mule.update_appearance()
	return mule
