// A cyborg model points back at its cyborg and never lets go.
// When the cyborg is deleted, its models can still be waiting in the garbage queue,
// and that pointer kept the cyborg from being collected. Engineering cyborgs hard deleted every time.
/obj/item/robot_model/Destroy()
	. = ..()
	robot = null
