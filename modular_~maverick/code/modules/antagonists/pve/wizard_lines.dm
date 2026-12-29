/**
 * Everything the AI space wizard says, in one place. Add lines to any pool and they are used at once; add a pool and
 * give it a hook in wizard.dm. Most lines are Aeri's. The voice: an incandescently malicious shitposter who has
 * somehow mastered the arcane arts, with no dignity befitting his profession.
 *
 * Pools: announce (the Wizard Federation's warning before he comes aboard, for every wizard), announce_centcom (the rare
 * Central Command version that replaces it), arrival, cast (any attack spell, plus fake spell names), cast_fireball and
 * cast_lightning (just those spells, on top of cast), taunt (in a fight and now and then out of one), officer (security
 * comes at him), rival (another wizard), antimagic (magic stops working on or for him), hurt, last_words, and the
 * small ones: excuse_me, flee, rune, ritual, lost.
 */
GLOBAL_LIST_INIT(amas_pve_wizard_lines, list(
	"announce" = list(
		"GREETINGS, WE ARE THE WIZARDS OF THE WIZARD FEDERATION!",
		"WE OF THE WIZARD FEDERATION COME IN PEACE! (THIS IS A LIE!)",
		"THE WIZARD FEDERATION HAS ELECTED TO TORMENT YOUR STATION FOR SICK KICKS!",
		"BY UNANIMOUS DECISION OF THE HIGH COUNCIL, GET FUCKED!",
		"PLEASE PREPARE YOUR FACILITY FOR **WIZARD TIME** MOTHERFUCKERS!",
		"WE HAVE NO DEMANDS! WE ARE HERE TO CAUSE PROBLEMS!",
		"THE WIZARD FEDERATION WOULD LIKE TO EXTEND ITS FORMAL CONDOLENCES IN ADVANCE!",
		"YOUR STATION HAS BEEN SELECTED FOR AN INVOLUNTARY DEMONSTRATION OF WIZARDRY!",
	),
	"announce_centcom" = list(
		"Central Command has received a declaration of hostilities against your installation from the Wizard Federation. Their stated casus belli is, and we quote, 'fuck you.' Security personnel are advised to prepare accordingly.",
	),
	"arrival" = list(
		"Attention, wage slaves! Your day is about to become substantially worse!",
		"Guess who just got released from prism!",
		"I HAVE COME TO LOWER THE PROPERTY VALUE!",
		"Abraca-fuck-you!",
		"Greetings, inhabitants of Shitfuck Station!",
		"By the authority vested in me by absolutely fucking nobody, I sentence you all to wizard!",
	),
	"cast" = list(
		"Behold! The consequences of my unrestricted access to magic!",
		"Testicular torsion! GREATER TESTICULAR TORSION!",
		"SHIT YOURSELF, CONJURATION STYLE!",
		"I cast GO FUCK YOURSELF!",
		"Power word: Hemorrhoid!",
		"I invoke the ancient and terrible art of making it your problem!",
		"Uninstall your skeleton! BONE BLAST!",
		"By the nine hells, get bent!",
		"Explode your dick and small your ass!  get bent losers! Penis blast!",
		// Spells of dubious legitimacy
		"POWER WORD: DECAPESTRATE!",
		"EVARD'S UNCOMFORTABLE RECTANGLE!",
		"GREATER INCONVENIENCE!",
		"INFLICT TAX LIABILITY!",
		"CONJURE SECOND, ANGRIER WIZARD!",
		"TRANSMUTE PANTS TO BEES!",
		"POWER WORD: FECULENCE!",
		"DISPEL HEALTH INSURANCE!",
		"GREATER DEBONING!",
		"SUMMON CONCRETE MAN!",
		// Arcane criminality, for the spells he is not supposed to cast
		"That's a banned spell in eleven systems. Observe!",
		"The Federation specifically told me not to do this one.",
	),
	"cast_fireball" = list(
		"Counterspell this, dickhead! FIREBALL!",
		"It's wizard time, motherfucker. Fireball!",
	),
	"cast_lightning" = list(
		"Bureau of Magical Affairs, suck my entire ass! CHAIN LIGHTNING!",
	),
	"taunt" = list(
		"Your employer doesn't pay you enough to fight a wizard!",
		"Call the fucking wizard police! See if I care!",
		"I've been banned from seventeen dimensions for this exact shit!",
		"This is a completely recreational act of malice!",
		"Nobody put me up to this! I just fucking hate you people!",
		"Your suffering is nonessential to my plans, but enormously entertaining!",
		"There is no greater purpose! I woke up like this!",
		// Arcane criminality
		"I HAVE LOST MY LICENSE TO CONJURE!",
		"My familiar is not a registered familiar!",
		"I have outstanding warrants in dimensions you haven't discovered yet!",
		"Legally speaking, I shouldn't have this staff.",
		"I AM NO LONGER PERMITTED TO PRACTICE MEDICINAL NECROMANCY!",
		// Criminal history
		"I DID FOUR HUNDRED YEARS IN PRISM! YOU DON'T FUCKING SCARE ME!",
		"THIS IS TECHNICALLY A PAROLE VIOLATION!",
		"My probation officer specifically mentioned this station.",
		"I'm a registered hex offender!",
		"THEY REVOKED MY WIZARDING LICENSE! THAT DIDN'T UNLEARN THE SPELLS!",
		"I'm currently wanted in three dimensions and the state of Nebraska!",
		"I have seventeen consecutive life sentences! Fortunately, I am immortal!",
	),
	"officer" = list(
		"Oh no! A man with a stun baton! My one weakness, allegedly!",
	),
	// Raging Mages: another wizard is spotted
	"rival" = list(
		"I'M THE ONE WHO CASTS MAGIC AROUND HERE BUSTER",
		"THIS STATION IS MINE, ASSHOLE!",
		"I CAST BETTER SPELLS THAN YOU!",
		"YOUR SCHOOL OF MAGIC IS A DIPLOMA MILL!",
		"I CHALLENGE YOU TO UNREASONABLE WIZARD VIOLENCE!",
		"Oh, hi Mark",
	),
	// A null rod, an iconoclast slug or any other antimagic, on them or in him
	"antimagic" = list(
		"WHO THE FUCK TURNED OFF MY WIZARD?",
		"OH, YOU CHEAP MUNDANE BITCH!",
		"MY WIZARDRY! MY FUCKING WIZARDRY!",
		"THAT'S A PROHIBITED ANTIMAGICAL MUNITION!",
		"YOU FIGHT LIKE A YOU'RE AFRAID OF MAGIC!",
		"I DID NOT CONSENT TO BECOMING A REGULAR GUY!",
		"TACTICAL WIZARD WITHDRAWAL!",
		"THIS IS EXACTLY WHY I HATE TECHNOLOGY!",
		"Oh, hi Mark",
	),
	"hurt" = list(
		"OW! YOU FUCK!",
		"STOP THAT! I'M A HISTORICALLY SIGNIFICANT WIZARD!",
		"You're going on my fucking scroll of grudges!",
		"MY ARCANE MEAT!",
		"VIOLENCE AGAINST THE ELDERLY!",
	),
	"last_words" = list(
		"Fuck! Tell the Federation I died doing something incredibly stupid!",
		"I curse this station with intermittent plumbing issues!",
		"My only regret is that I wasn't more of a cunt!",
		"Remember me as I lived: a tremendous fucking problem.",
		"YOU HAVEN'T SEEN THE LAST OF MY BULLSHIT!",
	),
	// These few are Claude's, in the same voice, for moments Aeri's lists do not cover
	"excuse_me" = list(
		"Move, or become a newt!", "Out of the way, meat!", "Make way for the dumbest man in the Federation!",
	),
	"flee" = list(
		"Strategic retreat! I'm not scared, I'm busy!", "This isn't over, you absolute walnuts!",
		"I'll be back, and I'll be WORSE!",
	),
	"rune" = list(
		"Time for some extremely illegal ritual magic!", "Don't mind me, just ruining the fabric of reality!",
	),
	"ritual" = list(
		"Hey station, catch!", "Oh, you're going to HATE this one!",
	),
	"lost" = list(
		"Too much blink. FAR too much blink.", "Whose idea was space?!",
	),
))

/// Chance the Central Command version replaces the Wizard Federation's own announcement
#define AMAS_WIZARD_CENTCOM_ANNOUNCE_CHANCE 10

/**
 * The Wizard Federation warns the station that a wizard is coming. Rarely, Central Command passes the warning on
 * instead. A line can be given (a player's pick); otherwise one is picked at random.
 */
/proc/amas_wizard_federation_announce(line, mob/announcer)
	var/list/lines = GLOB.amas_pve_wizard_lines
	if(isnull(line) && prob(AMAS_WIZARD_CENTCOM_ANNOUNCE_CHANCE))
		priority_announce(pick(lines["announce_centcom"]), "Central Command Update", has_important_message = TRUE)
	else
		var/text = html_encode(line || pick(lines["announce"]))
		// **like this** is bold, as Aeri wrote it
		var/static/regex/bold = new(@"\*\*(.+?)\*\*", "g")
		text = bold.Replace(text, "<b>$1</b>")
		priority_announce(
			text = text,
			title = "Incoming Transmission",
			sound = 'sound/effects/magic/castsummon.ogg',
			has_important_message = TRUE,
			sender_override = "Wizard Federation",
			encode_text = FALSE,
			color_override = "purple",
		)
	log_game("The Wizard Federation announced a wizard[announcer ? " for [key_name(announcer)]" : ""].")

#undef AMAS_WIZARD_CENTCOM_ANNOUNCE_CHANCE

/// A player wizard can have the Federation announce them, once. Skipping it is their choice; an AI wizard always does.
/datum/action/cooldown/wizard_federation_announce
	name = "Federation Announcement"
	desc = "Have the Wizard Federation warn the station that you are coming. You can only do this once, and you do not have to."
	button_icon = 'icons/obj/scrolls.dmi'
	button_icon_state = "scroll"
	check_flags = NONE

/datum/action/cooldown/wizard_federation_announce/Activate(atom/target)
	var/random_choice = "Let the Federation pick"
	var/list/choices = list(random_choice) + GLOB.amas_pve_wizard_lines["announce"]
	var/picked = tgui_input_list(owner, "The Wizard Federation will announce you to the station. Pick the message, or close this to keep quiet for now.", "Federation Announcement", choices)
	if(isnull(picked) || QDELETED(src) || QDELETED(owner))
		return FALSE
	amas_wizard_federation_announce(picked == random_choice ? null : picked, owner)
	qdel(src)
	return TRUE

/datum/antagonist/wizard/on_gain()
	. = ..()
	// Only a full wizard of the Federation: not an apprentice, an academy wizard or the AI one, which announces itself
	if(type != /datum/antagonist/wizard || isnull(owner?.current))
		return
	var/datum/action/cooldown/wizard_federation_announce/announce = new(owner)
	announce.Grant(owner.current)
