class_name FramePiece
extends Panel
## A panel of the frame of the screen, on the sharp layer. The [Hud] holds its pieces in one list
## ([member Hud.pieces]) and drives each the same way: [method advance] every frame,
## [method catch_up] after a stall, [method add_tips] once as it joins. What a piece shows is
## handed to it in its own setup; the [Hud] places it.
##
## The frame says a state in words, brightness and blinking, never in a colour
## (docs/style-bible.md, "The UI in Deepglow"). What blinks does so in two steps, whole and dim,
## on the bars' clock ([method UiBar.step]), so everything blinking blinks together and a piece
## that draws again as the bands slide draws again for its blink too.

## How much of a colour is left in the dim half of a blink, as [UiBadge] pulses.
const DIM_SHARE: float = UiBadge.DIM_SHARE
## Steps of the bars' clock in one blink, and the first of them that is dim.
const BLINK_STEPS: int = 4
const DIM_FROM: int = 2


## True in the dim half of the frame's blink.
static func blink_dim() -> bool:
	return UiBar.step() % BLINK_STEPS >= DIM_FROM


## The colour called [param colour_name] as a thing that blinks shows it now: whole, or in the
## dim half at [constant DIM_SHARE] over the colour called [param under].
static func blinking(colour_name: StringName, under: StringName = UiColours.FILL) -> Color:
	if blink_dim():
		return UiColours.over(colour_name, DIM_SHARE, under)
	return UiColours.colour(colour_name)


## Moves the piece on by delta seconds. Called every frame; does work only when what it shows
## changed.
func advance(_delta: float) -> void:
	pass


## Shows the present at once, after a stall or a fast-forward.
func catch_up() -> void:
	pass


## Gives the piece the frame's tooltip for its controls.
func add_tips(_tips: UiTip) -> void:
	pass
