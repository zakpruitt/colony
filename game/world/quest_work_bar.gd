class_name QuestWorkBar
extends Node2D
## The work on show: the small bar over a quest or a gate being worked, filled with the work's
## progress, and over a gate the name of the microskill that opens it. [QuestProps] makes one
## ([member QuestProps.work]) and tells it each frame what to show; it is drawn over the
## darkness, like the effects.

## What the last draw painted: its outline, its track and what is done (the name over it too);
## empty with no bar. Tests read it.
var bar_drawn: PackedColorArray = []

## Where the bar's top left is, and the middle of the name's baseline, in world pixels: set
## before [method put].
var bar_at: Vector2 = Vector2.ZERO
var name_at: Vector2 = Vector2.ZERO

## The bar's fraction (-1 when none shows); the name ("" with none) and how wide it is drawn.
var _bar: float = -1.0
var _name: String = ""
var _name_width: int = 0


func _init() -> void:
	name = "WorkOverlay"
	z_index = World.EFFECTS_Z
	z_as_relative = false


## The bar's fraction while the party works (the work's progress), or -1 when no bar shows.
func bar_fraction() -> float:
	return _bar


## The microskill's name over a gate being opened, or "" when none is: a quest's workers are
## named by its story instead.
func worker_label() -> String:
	return _name


## Shows the bar filled to [param fraction] at [member bar_at] and [param words] over it at
## [member name_at]; a [param fraction] under 0 shows neither.
func put(fraction: float, words: String) -> void:
	if fraction < 0.0 and _bar < 0.0:
		return
	_bar = fraction
	if fraction < 0.0:
		words = ""
	if words != _name:
		_name = words
		_name_width = PixelText.width(words)
	queue_redraw()


func _draw() -> void:
	bar_drawn.clear()
	if _bar < 0.0:
		return
	var ink: Color = UiColours.colour(QuestProps.BAR_OUTLINE)
	var gold: Color = UiColours.colour(QuestProps.BAR_COLOUR)
	bar_drawn.append_array([ink, UiColours.colour(QuestProps.BAR_TRACK), gold])
	var box := Rect2(bar_at, QuestProps.BAR_SIZE)
	draw_rect(box, ink)
	var inside: Rect2 = box.grow(-1.0)
	draw_rect(inside, bar_drawn[1])
	var filled: float = roundf(inside.size.x * clampf(_bar, 0.0, 1.0))
	if filled > 0.0:
		draw_rect(Rect2(inside.position, Vector2(filled, inside.size.y)), gold)
	if _name.is_empty():
		return
	var left := Vector2(name_at.x - floorf(_name_width / 2.0), name_at.y)
	var shadow := Vector2(PixelText.SHADOW_OFFSET, PixelText.SHADOW_OFFSET)
	for layer: int in 2:
		var at: Vector2 = left + (shadow if layer == 0 else Vector2.ZERO)
		var colour: Color = ink if layer == 0 else gold
		draw_string(
			PixelText.font(), at, _name, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelText.SIZE, colour
		)
