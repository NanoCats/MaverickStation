/// Once the round has ended there is nothing to respawn into, so say so instead of sending the player to the lobby.
/mob/__gvb_abandon_mob(list/structured_args)
	if(SSticker.current_state >= GAME_STATE_FINISHED)
		to_chat(src, span_boldnotice("Sorry, the round is over! Maybe next time."))
		return
	return ..()
