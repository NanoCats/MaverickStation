// BF-3 workaround. DreamMaker 516.1689 overflows a 16-bit counter at about 65,468 variable definitions and
// then reports "invalid variable" in some unrelated file. Adding or removing one var definition moves the
// count off the bad value. Delete this file once BYOND 516.1690 or later is pinned in dependencies.sh.
/datum/bf3_spare
	var/spare_a
	var/spare_b
	var/spare_c
