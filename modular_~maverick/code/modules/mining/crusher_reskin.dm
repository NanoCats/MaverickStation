// The Skyrat glaive reskin handler (modular_skyrat/modules/mining_vendor_additions/code/order_mining.dm) treated the
// signal's first argument as the person holding the crusher. It is the crusher itself, so picking the glaive skin
// runtimed on update_held_items(). Same behavior, with the holder looked up properly.
/obj/item/kinetic_crusher/on_reskin(datum/source, skin_name)
	if(icon_state != "crusher_glaive")
		return
	name = "proto-kinetic glaive"
	desc = "A modified proto-kinetic crusher, it is still little more than various mining tools cobbled together \
		into a high-tech knife on a stick with a handguard and goliath-leather grip. While equally as effective as its unmodified compatriots, \
		it still does little to aid any but the most skilled - or suicidal."
	attack_verb_continuous = list("slices", "slashes", "cleaves", "chops", "stabs")
	attack_verb_simple = list("slice", "slash", "cleave", "chop", "stab")
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	if(ismob(loc))
		var/mob/holder = loc
		holder.update_held_items()
