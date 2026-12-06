class_name CardTint
extends RefCounted
## The colours of a card tooltip ([UiTip.Card]) of a thing in a window (docs/style-bible.md, "The
## UI in Deepglow"): its name in the colour of whose it is (a hero's class's for an ability, an
## augment or a node; [code]bone[/code] for a camp upgrade), its text [code]soft[/code]. Its kind
## is [code]soft[/code] already, and its last line the colour its card gives:
## [code]gold[/code] for what the player can do, [code]faint[/code] for what stops it.
##
## One tooltip shows every card, so each thing that makes a card says its colours as it makes
## it: a card made without this keeps the colours of the card before.


## Colours the card [param tip] shows next: its name in the UI colour [param named].
static func show(tip: UiTip, named: StringName) -> void:
	if tip == null:
		return
	WindowText.set_colour(tip.card_title, named)
	WindowText.set_colour(tip.card_body, UiColours.SOFT)
