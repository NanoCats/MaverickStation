/**
 * Asked for the turfs on z level 0, an area indexed its list at 0 and threw. Anything inside another object, like a
 * unit in a transit tube pod or a locker, has a z of 0. Meta soak, snapshot 147: officers in tube pods threw this
 * every time they looked for an evidence locker. There are no turfs off the map, so the answer is none.
 */
/area/get_turfs_by_zlevel(zlevel)
	if(zlevel < 1)
		return list()
	return ..()
