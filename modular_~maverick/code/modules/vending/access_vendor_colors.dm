/// Access-based vendors (the department outfitting stations) rebuild their product list to hide what your ID can't buy,
/// and that rebuild dropped the GAGS color button and the dynamic uniform previews. Put both back.
/obj/machinery/vending/access/ui_static_data(mob/user)
	. = ..()
	for(var/list/static_record as anything in .["product_records"])
		var/datum/data/vending_product/record = locate(static_record["ref"])
		if(!istype(record))
			continue
		static_record["colorable"] = record.colorable
		if(!ispath(record.product_path, /obj/item))
			continue
		var/obj/item/printed_item = record.product_path
		if(!initial(printed_item.greyscale_component_style_type))
			continue
		static_record["image"] = get_component_style_vending_preview_image(printed_item)
		static_record -= "icon"
		static_record -= "icon_state"
