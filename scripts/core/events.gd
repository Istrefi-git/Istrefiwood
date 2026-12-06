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
## Like dialogue_requested, but the last line ends with answer buttons.
signal dialogue_choice_requested(speaker: String, lines: PackedStringArray, choices: PackedStringArray, source: Node)
## An answer was picked (sent right before dialogue_finished).
signal dialogue_choice_made(source: Node, index: int)
## A quest was handed in: show the reward screen. `report` comes from
## GameState.turn_in_quest().
signal quest_reward_requested(report: Dictionary)
## A shopkeeper was asked to trade: open the shop window
## (shop_catalog.gd id, the keeper's name).
signal shop_requested(shop_id: String, keeper: String)

## The player did something the tutorial waits for (phase 8):
## "quests", "battle", "inventory", "shop", "craft", "map".
signal tutorial_event(id: String)
