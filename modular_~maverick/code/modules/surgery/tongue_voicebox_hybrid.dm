// The animal trait quirks (feline, canine, avian, bovine, murid) swap the player's tongue for a new one.
// Before this, that threw away a robotic voicebox augment, so a character could not have both.
// Now the new tongue keeps the voicebox working underneath: the animal speech verbs and quirks stay,
// the robot speech font is added on top, and Encoded Audio Language stays tied to that tongue.

/// Attached to an animal tongue that was built over a robotic voicebox.
/datum/element/tongue_voicebox
	element_flags = ELEMENT_DETACH_ON_HOST_DESTROY

/datum/element/tongue_voicebox/Attach(obj/item/organ/tongue/target, obj/item/organ/tongue/robot/voicebox)
	. = ..()
	if(!istype(target) || !istype(voicebox) || istype(target, /obj/item/organ/tongue/robot))
		return ELEMENT_INCOMPATIBLE

	target.voice_filter = voicebox.voice_filter
	target.add_organ_trait(TRAIT_SILICON_EMOTES_ALLOWED)
	RegisterSignal(target, COMSIG_ORGAN_IMPLANTED, PROC_REF(on_implanted))
	RegisterSignal(target, COMSIG_ORGAN_REMOVED, PROC_REF(on_removed))

/datum/element/tongue_voicebox/Detach(obj/item/organ/tongue/source, ...)
	UnregisterSignal(source, list(COMSIG_ORGAN_IMPLANTED, COMSIG_ORGAN_REMOVED))
	if(source.owner)
		UnregisterSignal(source.owner, COMSIG_MOB_SAY)
	return ..()

/datum/element/tongue_voicebox/proc/on_implanted(obj/item/organ/tongue/source, mob/living/carbon/receiver)
	SIGNAL_HANDLER
	receiver.grant_language(/datum/language/machine, source = LANGUAGE_TONGUE)
	RegisterSignal(receiver, COMSIG_MOB_SAY, PROC_REF(on_say), override = TRUE)
	to_chat(receiver, span_boldnotice("You gain a new understanding of [/datum/language/machine::name]."))

/datum/element/tongue_voicebox/proc/on_removed(obj/item/organ/tongue/source, mob/living/carbon/old_owner)
	SIGNAL_HANDLER
	UnregisterSignal(old_owner, COMSIG_MOB_SAY)
	if(QDELING(old_owner))
		return
	old_owner.remove_language(/datum/language/machine, source = LANGUAGE_TONGUE)
	to_chat(old_owner, span_boldnotice("You're not really sure what beeps and boops mean anymore."))

/datum/element/tongue_voicebox/proc/on_say(mob/living/carbon/speaker, list/speech_args)
	SIGNAL_HANDLER
	var/obj/item/organ/tongue/tongue = speaker.get_organ_slot(ORGAN_SLOT_TONGUE)
	if(!tongue || !tongue.should_modify_speech(speaker, speech_args))
		return
	speech_args[SPEECH_SPANS] |= SPAN_ROBOT

/// Called by the tongue swapping quirks. If the old tongue is a robotic voicebox, keep it working on this tongue.
/obj/item/organ/tongue/proc/keep_voicebox_from(obj/item/organ/tongue/old_tongue)
	if(!istype(old_tongue, /obj/item/organ/tongue/robot) || istype(src, /obj/item/organ/tongue/robot))
		return
	AddElement(/datum/element/tongue_voicebox, old_tongue)
