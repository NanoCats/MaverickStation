/// The build name players see: the version, plus the short commit when the server can read it.
/proc/maverick_build_text()
	var/commit = GLOB.revdata?.commit
	if(length(commit) >= 7)
		return "[MAVERICK_VERSION] ([copytext(commit, 1, 8)])"
	return MAVERICK_VERSION
