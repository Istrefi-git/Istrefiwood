extends Node
## Global signal bus (autoload "Events").
## Systems communicate through these signals instead of holding hard references,
## which keeps the player, NPCs and UI decoupled and easy to extend.

## An interactable asked to open a conversation.
signal dialogue_requested(speaker: String, lines: PackedStringArray, source: Node)
## The dialogue window opened.
signal dialogue_started
## The dialogue window closed. `source` is the node that requested it.
signal dialogue_finished(source: Node)
## The closest interactable in range of the player changed (null = none).
signal interactable_changed(interactable: Node)
## The on-screen interact button was pressed (mobile).
signal interact_button_pressed
## Show a short floating message in the HUD.
signal notification_requested(text: String)
