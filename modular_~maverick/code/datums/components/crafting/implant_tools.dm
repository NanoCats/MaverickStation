// Keys of the list get_surroundings() returns. The upstream defines are undefined after the crafting files.
#define IMPLANT_CRAFT_TOOL_BEHAVIOUR "tool_behaviour"
#define IMPLANT_CRAFT_POSSIBLE_TOOLS "tool_instances"

/**
 * Tools in your arm implants count for crafting.
 *
 * A recipe that wants a screwdriver, multitool and wirecutters should be happy with a toolset implant,
 * without the crafter pulling each tool out of their arm and dropping it on the floor first.
 * Tools already out in a hand are counted by the base proc, since they are in the crafter's contents.
 */
/datum/component/personal_crafting/get_surroundings(atom/source, list/blacklist = null)
	. = ..()
	if(!iscarbon(source))
		return
	var/mob/living/carbon/crafter = source
	var/list/implant_tools = list()
	for(var/obj/item/organ/cyberimp/arm/toolkit/implant in crafter.organs)
		for(var/datum/weakref/tool_ref as anything in implant.items_list)
			var/obj/item/tool = tool_ref.resolve()
			if(isnull(tool) || tool.loc != implant) // out in a hand already, or gone
				continue
			implant_tools += tool
	if(!length(implant_tools))
		return
	for(var/obj/item/tool as anything in implant_tools)
		if(!tool.tool_behaviour)
			continue
		var/current_tool_speed = .[IMPLANT_CRAFT_TOOL_BEHAVIOUR][tool.tool_behaviour]
		if(current_tool_speed < tool.toolspeed)
			.[IMPLANT_CRAFT_TOOL_BEHAVIOUR][tool.tool_behaviour] = tool.toolspeed
	.[IMPLANT_CRAFT_POSSIBLE_TOOLS] += implant_tools

#undef IMPLANT_CRAFT_TOOL_BEHAVIOUR
#undef IMPLANT_CRAFT_POSSIBLE_TOOLS
