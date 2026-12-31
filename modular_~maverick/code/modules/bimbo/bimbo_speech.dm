GLOBAL_DATUM_INIT(bimbo_has_digit, /regex, new /regex(@"\d"))
GLOBAL_LIST_INIT(bimbo_negations, list("not", "no", "never", "don't", "can't", "won't", "isn't", "aren't", "didn't", "doesn't", "wasn't", "nothing", "nobody"))

/**
 * Bimbo speech.
 *
 * Works on whole lines, not just single words: contractions, a mannerism that fits the mood of the line,
 * the odd "like," and drawn-out word, and pet names next to (never instead of) people's names.
 * It never changes facts. Names, numbers, negation, department and emergency words stay as said, and
 * a line that sounds like an emergency only gets contractions and maybe a frightened "Omg,".
 * How much happens scales with intensity, see the tier notes on bimbofy_message().
 */

/// Words a bimbo never changes, however far gone: she can always call for help and name a department.
GLOBAL_LIST_INIT(bimbo_kept_words, list(
	"help", "security", "medical", "engineering", "science", "cargo", "service", "command",
	"medbay", "brig", "bridge", "captain", "doctor", "paramedic", "officer", "warden",
	"emergency", "evacuate", "shuttle", "maintenance", "atmospherics", "chemistry", "virology",
	"robotics", "genetics", "kitchen", "botany", "library", "chapel", "janitor", "quartermaster",
	"syndicate", "changeling", "traitor", "cultist", "fire", "plasma", "bleeding", "breach",
	"not", "no", "never", "nothing", "nobody", "none",
))

/// Any of these in a line makes it an emergency. It keeps its words and gets no cute mannerisms.
GLOBAL_LIST_INIT(bimbo_emergency_words, list(
	"help", "emergency", "evacuate", "fire", "plasma", "breach", "bleeding", "dying", "dead", "died",
	"syndicate", "syndie", "nukie", "nukies", "changeling", "ling", "traitor", "cult", "cultist", "heretic",
	"bomb", "explosion", "murder", "murderer", "killed", "killing", "shot", "stabbed", "attack", "attacking",
	"singularity", "singulo", "tesla", "supermatter", "delam", "delaminating", "meteor", "meteors",
	"blob", "xeno", "xenos", "spider", "spiders", "carp", "hostage", "arrest", "medic", "crit",
))

/// The bimbo accent: everyday words swapped for ditzier ones with the same meaning. Applied per word, more often at higher intensity.
GLOBAL_LIST_INIT(bimbo_accent, list(
	"yes" = "totally",
	"yeah" = "totally",
	"yep" = "uh-huh",
	"nope" = "nuh-uh",
	"very" = "super",
	"really" = "literally",
	"so" = "sooo",
	"great" = "amazing",
	"nice" = "cute",
	"bad" = "icky",
	"terrible" = "sooo gross",
	"awful" = "gross",
	"hello" = "hiii",
	"hi" = "hiii",
	"hey" = "heyyy",
	"bye" = "byeee",
	"goodbye" = "byeee",
	"thanks" = "thank youuu",
	"friend" = "bestie",
	"friends" = "besties",
	"buddy" = "bestie",
	"dude" = "babe",
	"okay" = "kay",
	"ok" = "kay",
	"sure" = "for sure",
	"beautiful" = "gorgeous",
	"strange" = "weird",
	"suspicious" = "sketchy",
	"interesting" = "cool",
	"excellent" = "amazing",
	"important" = "super important",
	"wow" = "omg",
	"absolutely" = "totes",
	"approximately" = "about",
	"complicated" = "super confusing",
	"extremely" = "super",
	"immediately" = "right now",
	"irritating" = "so annoying",
	"presumably" = "I guess",
	"ridiculous" = "literally insane",
	"adorable" = "sooo cute",
	"malfunctioning" = "acting all weird",
	"definitely" = "totally",
	"perfect" = "literally perfect",
))

/// Contractions, longest first. Case-sensitive pairs, so a capital at the start of a line stays a capital.
GLOBAL_LIST_INIT(bimbo_contractions, list(
	"I am" = "I'm",
	"I will" = "I'll",
	"I would" = "I'd",
	"I have" = "I've",
	"you are" = "you're",
	"You are" = "You're",
	"you will" = "you'll",
	"You will" = "You'll",
	"we are" = "we're",
	"We are" = "We're",
	"they are" = "they're",
	"They are" = "They're",
	"it is" = "it's",
	"It is" = "It's",
	"that is" = "that's",
	"That is" = "That's",
	"what is" = "what's",
	"What is" = "What's",
	"there is" = "there's",
	"There is" = "There's",
	"do not" = "don't",
	"Do not" = "Don't",
	"does not" = "doesn't",
	"Does not" = "Doesn't",
	"did not" = "didn't",
	"Did not" = "Didn't",
	"is not" = "isn't",
	"are not" = "aren't",
	"was not" = "wasn't",
	"were not" = "weren't",
	"cannot" = "can't",
	"can not" = "can't",
	"will not" = "won't",
	"would not" = "wouldn't",
	"should not" = "shouldn't",
	"could not" = "couldn't",
	"have not" = "haven't",
	"has not" = "hasn't",
))

/// Bimbo tier contractions: sound casual, still mean the same thing.
GLOBAL_LIST_INIT(bimbo_casual_contractions, list(
	"want to" = "wanna",
	"Want to" = "Wanna",
	"kind of" = "kinda",
	"sort of" = "sorta",
))

/// Lines that open with one of these already sound ditzy enough, so no opener goes in front.
/// Interjections count too, since "Omg, god that's hot" reads like a typo.
GLOBAL_LIST_INIT(bimbo_openers, list(
	"um", "uh", "so", "sooo", "okay", "ok", "kay", "like", "hey", "heyyy", "oh", "omg", "well", "hmm", "wait", "hi", "hiii", "hello",
	"god", "gosh", "omfg", "wow", "ugh", "ew", "eww", "aw", "aww", "ah", "yay", "yes", "yeah", "yep", "yup", "no", "nope",
	"oops", "jeez", "geez", "damn", "fuck", "shit", "holy", "dude", "girl", "lol", "babe", "hun", "bestie", "ooh", "totally",
))

/// Words that suggest a happy or excited line
GLOBAL_LIST_INIT(bimbo_happy_words, list(
	"love", "cute", "yay", "amazing", "awesome", "hot", "pretty", "gorgeous", "fun", "nice", "great", "happy", "thanks", "thank", "kiss", "sexy",
))

/// Words that suggest a sad or worried line
GLOBAL_LIST_INIT(bimbo_sad_words, list(
	"sad", "sorry", "scared", "afraid", "hurt", "hurts", "ow", "ouch", "bad", "broken", "lost", "lonely", "tired", "confused", "worried", "miss",
))

/// Openers and closers for each mood. A closer starting with a letter gets a space in front of it.
GLOBAL_LIST_INIT(bimbo_mannerisms, list(
	BIMBO_MOOD_NEUTRAL = list(
		"openers" = list("Um,", "Like,", "Okay so,", "Sooo,", "Okay, like,"),
		"closers" = list(", you know?", ", right?", ", like, totally", " hehe", "?", ", or whatever"),
	),
	BIMBO_MOOD_HAPPY = list(
		"openers" = list("Omg,", "Oh my god,", "Yay,", "Ooh,", "Eee,"),
		"closers" = list("!!", " hehe", "~", ", like, sooo much", "!"),
	),
	BIMBO_MOOD_SAD = list(
		"openers" = list("Um,", "Aw,", "Ugh,", "Like,"),
		"closers" = list("...", ", like, seriously", ", kinda", "..."),
	),
	BIMBO_MOOD_QUESTION = list(
		"openers" = list("Wait,", "Um, so", "Okay but", "Like,", "Hold on,"),
		"closers" = list(),
	),
	BIMBO_MOOD_EMERGENCY = list(
		"openers" = list("Omg,", "Oh my god,", "Omg omg,"),
		"closers" = list(),
	),
))

/// Words a bimbo drags out, and how
GLOBAL_LIST_INIT(bimbo_drawn_out, list(
	"please" = "pleeease",
	"so" = "sooo",
	"cute" = "cuuute",
	"love" = "loooove",
	"omg" = "omggg",
	"totally" = "tooootally",
	"hi" = "hiii",
	"yes" = "yesss",
	"wait" = "waaait",
	"hot" = "sooo hot",
	"pretty" = "sooo pretty",
))

/datum/component/bimbo
	/// The last few openers and closers used, so lines don't keep starting and ending the same way
	var/list/recent_mannerisms = list()

/// Hooked on treat_message, like slurring, so spoken lines and console announcements both come out bimbo.
/// Radio keys and say modes are stripped before this runs, so they never get touched.
/datum/component/bimbo/proc/handle_speech(datum/source, list/message_args)
	SIGNAL_HANDLER
	var/message = message_args[TREAT_MESSAGE_ARG]
	var/intensity = is_brainmelted() ? BIMBO_MAX_INTENSITY : get_effective_intensity()
	if(!message || intensity <= 0)
		return
	message_args[TREAT_MESSAGE_ARG] = bimbofy_message(message, intensity)

/**
 * Runs a full line through the accent.
 *
 * Every tier: contractions.
 * Airhead (25+): word swaps, and an opener that fits the mood now and then.
 * Bimbo (50+): casual contractions, one "like," at most, one drawn-out word, closers like "you know?".
 * Bubbleheaded (75+): pet names next to names, hesitating over long words, all of it more often.
 * Emergencies stop at contractions plus maybe a frightened opener.
 */
/datum/component/bimbo/proc/bimbofy_message(message, intensity)
	// A shouted line stays shouted, whatever the accent adds to it
	var/shouting = message == uppertext(message) && message != LOWER_TEXT(message)
	message = bimbofy_line(message, intensity)
	return shouting ? uppertext(message) : message

/// The accent itself. bimbofy_message wraps it so emphasis survives.
/datum/component/bimbo/proc/bimbofy_line(message, intensity)
	// Keep a direct refusal unequivocal, including its punctuation.
	var/static/regex/firm_answer = new(@"^\s*(no|nope|stop|don't|do not|leave me alone|back off)\b", "i")
	if(intensity <= 0 || !length(trimtext(message)) || firm_answer.Find(message))
		return message
	var/static/regex/identifier_only = new(@"^[\d\W_]+$")
	if(identifier_only.Find(message))
		return message
	message = apply_bimbo_contractions(message, GLOB.bimbo_contractions)
	var/mood = get_bimbo_mood(message)
	if(mood == BIMBO_MOOD_EMERGENCY)
		if(intensity >= BIMBO_BIMBO_INTENSITY && prob(intensity / 3))
			message = add_bimbo_opener(message, mood)
		return message
	if(intensity >= BIMBO_BIMBO_INTENSITY)
		message = bimbo_casual_phrasing(message)
	if(intensity < BIMBO_AIRHEAD_INTENSITY)
		return message
	if(intensity >= BIMBO_BUBBLEHEADED_INTENSITY && prob(intensity))
		message = bimbo_vanity_phrasing(message)

	var/list/words = splittext(message, " ")
	var/word_cap = get_word_length_cap(intensity)
	var/list/nearby_names = intensity >= BIMBO_BUBBLEHEADED_INTENSITY ? get_nearby_names() : null
	var/drawn_out = intensity < BIMBO_BIMBO_INTENSITY // TRUE once a word got dragged out, or when this tier doesn't do it
	for(var/i in 1 to length(words))
		var/sentence_start = (i == 1) || bimbo_ends_sentence(words[i - 1])
		var/new_word = bimbofy_word(words[i], intensity, word_cap, nearby_names, sentence_start)
		if(!drawn_out && new_word == words[i] && words[i] == LOWER_TEXT(words[i]) && prob(intensity / 3))
			var/dragged = bimbo_drag_out(words[i])
			if(dragged != words[i])
				new_word = dragged
				drawn_out = TRUE
		words[i] = new_word

	// One "like," at most, somewhere in the middle, never next to a number or a negation
	if(intensity >= BIMBO_BIMBO_INTENSITY && length(words) > 3 && !findtext(message, "like,") && prob(intensity / 3))
		var/spot = rand(2, length(words) - 1)
		if(bimbo_like_fits(words, spot))
			words.Insert(spot, "like,")
	message = jointext(words, " ")

	// Give a line one flourish. A filler already in the sentence counts.
	if(findtext(message, "like,"))
		return message
	if(prob(intensity / 2))
		message = add_bimbo_opener(message, mood)
	else if(intensity >= BIMBO_BIMBO_INTENSITY && prob(intensity / 4))
		message = add_bimbo_closer(message, mood)
	return message

/// First-person phrases only. Neither a body in the morgue nor someone else's medical chart qualifies.
/proc/bimbo_vanity_phrasing(message)
	var/static/regex/clinical = new(@"\b(patient|medical|doctor|surgery|injury|wound|pain|bleed|hurts?|corpse|scan|morgue|bruise|damage|burn|chest|poison|blood|broken|exam|cancer|remove)\b", "i")
	if(clinical.Find(message))
		return message
	var/static/list/phrases = list(
		"my outfit" = "my whole look",
		"my lipstick" = "my fave lipstick",
		"my high heels" = "my killer heels",
		"my figure" = "my pornbody",
		"my breast implants" = "my pumpjugs",
		"my breasts" = "my milkers",
		"my butt" = "my clapcakes",
		"my makeup" = "my glam",
		"my reflection" = "my best angle",
	)
	// Handle sentence-initial "My" without changing proper nouns elsewhere.
	if(findtextEx(message, "My ") == 1)
		var/rewritten = apply_bimbo_contractions("m[copytext(message, 2)]", phrases)
		return "M[copytext(rewritten, 2)]"
	return apply_bimbo_contractions(message, phrases)

/// "Going to fix it" can shorten. "Going to Engineering" and "got to work late" stay intact.
/proc/bimbo_casual_phrasing(message)
	var/static/regex/future = new(@"\bgoing to (?=(?:be|do|get|go|take|make|check|see|ask|call|find|fix|try|tell|bring|send|need|have|help|look|start|finish|grab|leave|meet|wear|change|open|close)\b)", "g")
	message = future.Replace(message, "gonna ")
	return apply_bimbo_contractions(message, GLOB.bimbo_casual_contractions)

/// Which mood a line is in, so its mannerisms fit. Emergencies win over everything.
/datum/component/bimbo/proc/get_bimbo_mood(message)
	var/static/regex/non_letters = new(@"[^a-z' ]", "g")
	var/lower = LOWER_TEXT(message)
	var/list/line_words = splittext(non_letters.Replace(lower, " "), " ")
	var/letters = length(replacetext(message, regex(@"[^A-Za-z]", "g"), ""))
	if(letters > 3 && message == uppertext(message))
		return BIMBO_MOOD_EMERGENCY // shouting
	if(findtext(message, "!!"))
		return BIMBO_MOOD_EMERGENCY
	var/happy = 0
	var/sad = 0
	for(var/word in line_words)
		if(!word)
			continue
		if(word in GLOB.bimbo_emergency_words)
			return BIMBO_MOOD_EMERGENCY
		if(word in GLOB.bimbo_happy_words)
			happy++
		else if(word in GLOB.bimbo_sad_words)
			sad++
	if(copytext_char(trimtext(message), -1) == "?")
		return BIMBO_MOOD_QUESTION
	if(sad > happy)
		return BIMBO_MOOD_SAD
	if(happy > 0)
		return BIMBO_MOOD_HAPPY
	return BIMBO_MOOD_NEUTRAL

/// Swaps word pairs for their contractions, whole words only
/proc/apply_bimbo_contractions(message, list/pairs)
	var/static/list/finders = list()
	for(var/long_form in pairs)
		var/regex/finder = finders[long_form]
		if(!finder)
			finder = new("\\b[long_form]\\b", "g")
			finders[long_form] = finder
		message = finder.Replace(message, pairs[long_form])
	return message

/// Does this word end a sentence
/proc/bimbo_ends_sentence(word)
	var/last_char = copytext_char(word, -1)
	return last_char == "." || last_char == "!" || last_char == "?"

/// Is it fine to put "like," in front of words[spot]
/proc/bimbo_like_fits(list/words, spot)
	for(var/word in list(words[spot - 1], words[spot]))
		if(!length(word) || GLOB.bimbo_has_digit.Find(word) || bimbo_looks_like_name(word))
			return FALSE
		var/bare = LOWER_TEXT(replacetext(word, regex(@"[^A-Za-z']", "g"), ""))
		if((bare in GLOB.bimbo_negations) || bare == "like")
			return FALSE
	// Not straight after the end of a sentence, or a comma, which would read "Yes. like, ..."
	var/last_char = copytext_char(words[spot - 1], -1)
	return !(last_char in list(".", "!", "?", ","))

/// Drags out one word, keeping its punctuation. Returns the word unchanged if it isn't one she drags out.
/proc/bimbo_drag_out(word)
	var/static/regex/word_parts = new(@"^(\W*)([A-Za-z]+)(\W*)$")
	if(!word_parts.Find(word))
		return word
	var/core = word_parts.group[2]
	var/dragged = GLOB.bimbo_drawn_out[LOWER_TEXT(core)]
	if(!dragged)
		return word
	if(core != LOWER_TEXT(core))
		dragged = "[uppertext(copytext_char(dragged, 1, 2))][copytext_char(dragged, 2)]"
	return "[word_parts.group[1]][dragged][word_parts.group[3]]"

/// Picks a mannerism from a list, skipping the ones used last, and remembers it
/datum/component/bimbo/proc/pick_bimbo_mannerism(list/options, avoid_like = FALSE)
	// One "like" per line is plenty
	if(avoid_like)
		var/list/without_like = list()
		for(var/option in options)
			if(!findtext(option, "like"))
				without_like += option
		options = without_like
	var/list/fresh = options - recent_mannerisms
	if(!length(fresh))
		fresh = length(recent_mannerisms) ? options - recent_mannerisms[length(recent_mannerisms)] : options
	if(!length(fresh))
		return null
	var/choice = pick(fresh)
	recent_mannerisms += choice
	while(length(recent_mannerisms) > 4)
		recent_mannerisms.Cut(1, 2)
	return choice

/// Puts a mood opener in front of a line that doesn't already open with one
/datum/component/bimbo/proc/add_bimbo_opener(message, mood)
	var/list/words = splittext(message, " ")
	var/first_word = LOWER_TEXT(replacetext(words[1], regex(@"[^A-Za-z]", "g"), ""))
	if(first_word in GLOB.bimbo_openers)
		return message
	var/list/options = GLOB.bimbo_mannerisms[mood]["openers"]
	var/opener = pick_bimbo_mannerism(options, findtext(message, "like"))
	if(!opener)
		return message
	// Lowercase the old first letter, except for "I" and its contractions, and names (anything capitalised after the first letter of the line is kept)
	var/keep_capital = words[1] == uppertext(words[1]) || first_word == "i" || findtext(words[1], "I'") == 1 || bimbo_looks_like_name(words[1])
	var/rest = keep_capital ? message : "[LOWER_TEXT(copytext_char(message, 1, 2))][copytext_char(message, 2)]"
	return "[opener] [rest]"

/// Hangs a mood closer on the end of a statement
/datum/component/bimbo/proc/add_bimbo_closer(message, mood)
	var/list/options = GLOB.bimbo_mannerisms[mood]["closers"]
	if(!length(options))
		return message
	var/last_char = copytext_char(message, -1)
	if(last_char == "?" || last_char == "~" || last_char == ",")
		return message
	var/closer = pick_bimbo_mannerism(options, findtext(message, "like"))
	if(!closer)
		return message
	var/body = message
	var/end = ""
	if(last_char == "." || last_char == "!")
		body = copytext_char(message, 1, -1)
		end = last_char
	if(closer == "?")
		return "[body]?"
	// A closer brings its own ending, unless it is only a giggle
	if(closer == " hehe" || closer == ", kinda" || closer == ", or whatever")
		return "[body][closer][end]"
	return "[body][closer]"

/// Proper names start with a capital and aren't a plain everyday word. Only a guess, used to keep a capital.
/proc/bimbo_looks_like_name(word)
	var/static/regex/capitalised = new(@"^\W*[A-Z][a-z]")
	if(!capitalised.Find(word))
		return FALSE
	var/bare = LOWER_TEXT(replacetext(word, regex(@"[^A-Za-z']", "g"), ""))
	var/static/list/common_openers = list(
		"the", "a", "an", "and", "but", "can", "could", "do", "does", "did", "is", "are", "was", "we", "you", "they", "he", "she", "it", "this",
		"that", "there", "what", "where", "when", "why", "how", "who", "if", "my", "our", "your", "go", "get", "come", "stop", "let", "please", "just",
	)
	return !(bare in common_openers) && !(bare in GLOB.bimbo_accent) && !(bare in GLOB.bimbo_openers)

/// Runs one word through the accent. Punctuation around the word and a leading capital are kept.
/datum/component/bimbo/proc/bimbofy_word(word, intensity, word_cap, list/nearby_names, sentence_start)
	var/static/regex/word_parts = new(@"^(\W*)([\w'\-]+)(\W*)$")
	if(!word_parts.Find(word))
		return word
	var/lead = word_parts.group[1]
	var/core = word_parts.group[2]
	var/tail = word_parts.group[3]
	var/lower = LOWER_TEXT(core)

	// Numbers, codes, kept words and anything capitalised mid-sentence (names, places) stay as said
	if(GLOB.bimbo_has_digit.Find(core) || (lower in GLOB.bimbo_kept_words))
		return word
	var/capitalised = core != lower
	if(capitalised && !sentence_start && lower != "i")
		// A pet name after a name she's talking to, like "Maya babe,"
		if(nearby_names && (lower in nearby_names) && (copytext_char(tail, 1, 2) in list(",", "!", "?")) && prob(30))
			return "[lead][core] [pick("babe", "hun", "sweetie", "bestie")][tail]"
		return word
	if(nearby_names && (lower in nearby_names))
		if((copytext_char(tail, 1, 2) in list(",", "!", "?")) && prob(30))
			return "[lead][core] [pick("babe", "hun", "sweetie", "bestie")][tail]"
		return word

	if(GLOB.bimbo_accent[lower] && prob(intensity * 0.8))
		var/swapped = GLOB.bimbo_accent[lower]
		// A word said in capitals keeps all of them, so "YES!" becomes "TOTALLY!" and not "Totally!"
		if(capitalised && length_char(core) > 1 && core == uppertext(core))
			core = uppertext(swapped)
		else
			core = capitalised ? "[uppertext(copytext_char(swapped, 1, 2))][copytext_char(swapped, 2)]" : swapped
	else if(intensity >= BIMBO_BUBBLEHEADED_INTENSITY && length_char(core) > word_cap && prob(BIMBO_FORGET_WORD_CHANCE))
		// She stumbles over long words but still says them
		if(prob(50))
			return "[lead]um, [core][tail]"
		return "[lead][core] thingy[tail]"
	return "[lead][core][tail]"

/// Words longer than this make her stumble. 14 letters at the airhead tier, 10 at full intensity.
/datum/component/bimbo/proc/get_word_length_cap(intensity)
	if(intensity < BIMBO_AIRHEAD_INTENSITY)
		return INFINITY
	return round(14 - 4 * (intensity - BIMBO_AIRHEAD_INTENSITY) / (BIMBO_MAX_INTENSITY - BIMBO_AIRHEAD_INTENSITY))

/// First names of the people we can see, lowercase, for adding pet names after them.
/datum/component/bimbo/proc/get_nearby_names()
	var/list/names = list()
	for(var/mob/living/carbon/human/other in view(7, parent))
		if(other == parent)
			continue
		names |= LOWER_TEXT(first_name(other.name))
	return names

/// Words before the reader loses their place. The entire paper remains readable.
/datum/component/bimbo/proc/get_reading_limit()
	if(is_brainmelted())
		return 1
	var/intensity = get_effective_intensity()
	if(intensity < BIMBO_AIRHEAD_INTENSITY)
		return 0
	return round(150 - 120 * (intensity - BIMBO_AIRHEAD_INTENSITY) / (BIMBO_MAX_INTENSITY - BIMBO_AIRHEAD_INTENSITY))
