/**
 * A machine with both of its sides on one pipe net, like a pump whose outlet loops back round to its own intake, is
 * moved to the new pipe net on only its first side when two pipe nets merge. TG's version replaces the first match
 * alone. The other side keeps the old, deleted pipe net until the garbage collector hard deletes it, and then the
 * machine reads a null pipe net every tick. On Meta that is the arrivals airlock pump at (55,117), once a blast and
 * the rebuild after it join its two sides. Every side on the old pipe net moves to the new one here.
 */
/obj/machinery/atmospherics/components/replace_pipenet(datum/pipeline/Old, datum/pipeline/New)
	for(var/index in 1 to length(parents))
		if(parents[index] == Old)
			parents[index] = New
