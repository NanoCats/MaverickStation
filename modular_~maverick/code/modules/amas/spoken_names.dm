/**
 * How AMAS lines name a mob in a sentence. Radio calls and spoken lines put names into templates, and English wants an
 * article before a common noun but not before a name:
 * * Alyssia Whirlow spotted in the bar. A person, a cyborg or a named pet stays bare.
 * * The killer tomato spotted in the bar. A creature gets "the", and a title cased species name like "Killer Tomato" is
 *   spoken in lower case, since it is a kind of thing and not a name.
 * * A name that already starts with an article keeps it, so nothing doubles up.
 *
 * Returns the name in lower case where it is a common noun. Pass capital to start a sentence with it.
 */
/proc/amas_spoken_name(thing, capital = FALSE)
	var/name
	var/own_name = TRUE
	if(istext(thing))
		name = thing
	else if(ismob(thing))
		var/mob/target = thing
		// The name people see, which is the one a pen or a disguise changes
		name = target.name || target.real_name
		own_name = amas_has_own_name(target)
	else if(isatom(thing))
		var/atom/target = thing
		name = target.name
		own_name = FALSE
	if(!name)
		return name
	name = trim(format_text(name))
	if(amas_starts_with_article(name))
		name = LOWER_TEXT(copytext(name, 1, 2)) + copytext(name, 2)
	else
		// BYOND's own rule: a name starting in a capital is a proper noun
		var/first = copytext(name, 1, 2)
		var/proper = first != LOWER_TEXT(first)
		if(!proper || !own_name)
			name = "the [amas_lower_title_case(name)]"
	return capital ? capitalize(name) : name

/// Whether a mob's name is a name of its own, like a person's or Ian's, rather than what kind of creature it is
/proc/amas_has_own_name(mob/target)
	if(!isanimal_or_basicmob(target))
		return TRUE
	// A creature someone named, or a player who picked a name
	if(target.name != initial(target.name))
		return TRUE
	// Station pets like Ian, Runtime and Poly are named, though their names are set in code
	if(istype(target, /mob/living/basic/pet) || istype(target, /mob/living/basic/parrot))
		return TRUE
	return FALSE

/// Whether a name already starts with "the", "a", "an" or "some"
/proc/amas_starts_with_article(name)
	var/lowered = LOWER_TEXT(name)
	for(var/article in list("the ", "a ", "an ", "some "))
		if(findtext(lowered, article) == 1)
			return TRUE
	return FALSE

/// "Killer Tomato" becomes "killer tomato". Anything with capitals inside a word, like "SolFed Marine", or an all
/// capitals word like "ERT", stays as it is.
/proc/amas_lower_title_case(name)
	for(var/word in splittext(name, " "))
		if(!length(word))
			continue
		var/rest = copytext(word, 2)
		if(rest != LOWER_TEXT(rest))
			return name
	return LOWER_TEXT(name)

/**
 * How AMAS lines name a room, so calls read "spotted in the Science Break Room" and "secure the Bar", but "in Medbay",
 * "in Engineering" and "adrift in space near Lavaland". A room name ending in a common noun (room, office, bay, lab
 * and so on), or one that belongs to someone ("Captain's Quarters"), gets "the". A department or place name on its own
 * stays bare. Takes a room name or anything in a room. Pass capital to start a sentence with it.
 */
/proc/amas_spoken_place(where, capital = FALSE)
	var/place = isatom(where) ? get_area_name(where, TRUE) : where
	if(!place)
		return place
	place = trim(format_text(place))
	if(amas_starts_with_article(place))
		place = LOWER_TEXT(copytext(place, 1, 2)) + copytext(place, 2)
	else if(amas_place_takes_article(place))
		place = "the [place]"
	return capital ? capitalize(place) : place

/// Whether a room name wants "the" in front of it in a sentence
/proc/amas_place_takes_article(place)
	var/static/list/common_nouns = list(
		"airlock", "annex", "arcade", "archive", "archives", "area", "armory", "armoury", "auditorium", "bar", "base", "bathroom",
		"bathrooms", "bay", "booth", "bridge", "brig", "bunker", "cabin", "cafe", "cafeteria", "cage", "canteen", "cell",
		"cells", "center", "centre", "chamber", "chapel", "checkpoint", "clinic", "closet", "cockpit", "core", "corridor",
		"court", "courtroom", "deck", "depot", "diner", "dock", "docks", "dorm", "dorms", "dormitories", "dormitory",
		"engine", "entrance", "facility", "factory", "foyer", "gallery", "garage", "garden", "gardens", "generator",
		"gym", "hall", "hallway", "hangar", "holodeck", "kitchen", "lab", "laboratory", "library", "lobby", "locker",
		"lockers", "lounge", "mine", "morgue", "museum", "nursery", "observatory", "office", "outpost", "pen", "pharmacy",
		"pit", "platform", "pod", "pool", "post", "pub", "quarters", "range", "reception", "refinery", "restroom",
		"restrooms", "ring", "room", "rooms", "ruin", "ruins", "satellite", "sector", "shop", "showers", "shuttle",
		"stage", "station", "storage", "studio", "surgery", "terminal", "theater", "theatre", "toilets", "tower",
		"tunnel", "vault", "ward", "warehouse", "wing", "workshop", "yard",
	)
	if(findtext(place, "'s "))
		return TRUE
	var/list/words = splittext(LOWER_TEXT(place), " ")
	var/last = words[length(words)]
	// "Escape Shuttle (Docked)" and "Lab 2" name their noun before the tag
	while(length(words) > 1 && (copytext(last, 1, 2) == "(" || isnum(text2num(last))))
		words.len--
		last = words[length(words)]
	return (last in common_nouns)
