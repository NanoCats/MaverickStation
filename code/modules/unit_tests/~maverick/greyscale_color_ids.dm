/// Every GAGS config numbers its colours 1, 2, 3 and so on with no gap. A gap only shows as a runtime while the
/// greyscale subsystem starts, which a test run does not count (Aeri, Jan 1: the industrial RCD's inhand, worn and belt
/// configs skipped colours their sprites had no pixels for).
/datum/unit_test/greyscale_color_ids

/datum/unit_test/greyscale_color_ids/Run()
	for(var/config_key in SSgreyscale.configurations)
		var/datum/greyscale_config/config = SSgreyscale.configurations[config_key]
		var/list/used = list()
		var/largest = 0
		for(var/datum/greyscale_layer/layer as anything in config.flat_all_layers)
			for(var/id in layer.color_ids)
				if(!isnum(id))
					continue
				used["[id]"] = TRUE
				largest = max(largest, id)
		for(var/i in 1 to largest)
			if(!used["[i]"])
				TEST_FAIL("[config.DebugName()] uses colours up to [largest] but never colour [i].")
