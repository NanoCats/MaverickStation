// Tools folded away inside an arm implant (the toolset augments) count for crafting, the same as
// tools in your hands or your bag. Without this the crafting menu only sees them while extended.

// Same keys as code/datums/components/crafting/_crafting.dm, which undefines them at its end
#define CONTENTS_TOOL_BEHAVIOUR "tool_behaviour"
#define CONTENTS_POSSIBLE_TOOLS "tool_instances"

/datum/component/personal_crafting/get_surroundings(atom/source, list/blacklist = null)
	. = ..()
	if(!iscarbon(source))
		return
	var/mob/living/carbon/crafter = source
	for(var/obj/item/organ/cyberimp/arm/toolkit/implant in crafter.organs)
		for(var/datum/weakref/tool_ref as anything in implant.items_list)
			var/obj/item/tool = tool_ref.resolve()
			if(!tool?.tool_behaviour || tool.loc != implant)
				continue
			var/current_tool_speed = .[CONTENTS_TOOL_BEHAVIOUR][tool.tool_behaviour]
			if(current_tool_speed < tool.toolspeed)
				.[CONTENTS_TOOL_BEHAVIOUR][tool.tool_behaviour] = tool.toolspeed
			.[CONTENTS_POSSIBLE_TOOLS] += tool

#undef CONTENTS_TOOL_BEHAVIOUR
#undef CONTENTS_POSSIBLE_TOOLS
