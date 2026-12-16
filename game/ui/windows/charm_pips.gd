class_name CharmPips
extends Control
## A charm's rank as [member count] small square pips in a row, [constant PIP] pixels each and
## [constant GAP] apart: [code]bone[/code] for each rank held, [code]edge[/code] for the rest.
## Drawn again only when what it shows changes.

## A pip's side and the room between two, in UI pixels.
const PIP: float = 2.0
const GAP: float = 1.0
## The colours of a rank held and of one still to come.
const HELD: StringName = UiColours.BONE
const TO_COME: StringName = UiColours.EDGE

## How many ranks are held, and how many there are.
var filled: int = 0
var count: int = CharmDef.HIGHEST_RANK
## What the last draw painted, each pip as [code][rect, colour][/code]. Tests read it.
var painted: Array[Array] = []


func _init() -> void:
	name = "Pips"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(count * (PIP + GAP) - GAP, PIP)
	custom_minimum_size = size


## Shows [param held] ranks of [member count] held.
func show_rank(held: int) -> void:
	if held == filled:
		return
	filled = held
	queue_redraw()


func _draw() -> void:
	painted.clear()
	for i: int in count:
		var pip := Rect2(i * (PIP + GAP), 0.0, PIP, PIP)
		var colour: Color = UiColours.colour(HELD if i < filled else TO_COME)
		draw_rect(pip, colour)
		painted.append([pip, colour])
