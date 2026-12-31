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
		name = target.real_name || target.name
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
