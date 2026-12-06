class_name GoalRow
extends Button
## One goal on the sharp layer: a button drawn by the theme with a
## dot (a tick once achieved), the goal's sentence and, under it, a bar with the count at its
## right: a gold tube for a goal of reaching, the thin bone line for one of learning. A goal with
## no bar shows its count (a price, in gold) at the sentence's right, and a goal the player can
## act on now a small gold [code]>[/code] at the row's right edge, which blinks. A left click
## emits [signal Button.pressed]; a finished goal is disabled, so it is neither lit nor clicked,
## and it flashes then shows its tick and its sentence in gold.

## A line of text's height, the bar's height and the gap under the sentence, in UI pixels.
const LINE: float = UiText.LINE_HEIGHT
const BAR_HEIGHT: float = 6.0
## Space inside the row's edge, and where the sentence starts after the dot.
const PAD: float = 5.0
const TEXT_X: float = 16.0
## UI pixels between the bar and the count after it, and between the sentence and a price.
const DETAIL_GAP: float = 6.0
## The bar's least width.
const MIN_BAR: float = 90.0
## The goals of learning (levels and experience): their bar is the thin line. Every other bar
## is a tube.
const LEARNING: Array[Goals.Kind] = [Goals.Kind.GUARDIAN, Goals.Kind.MICROSKILL]
## A tick in 9x7 pixels, drawn in code: [code]#[/code] is gold.
const TICK: Array[String] = [
	"........#",
	".......##",
	"#.....##.",
	"##...##..",
	".##.##...",
	"..###....",
	"...#.....",
]
## The [code]>[/code] in 4x7 pixels, drawn in code: [code]#[/code] is gold.
const ARROW: Array[String] = ["#...", "##..", ".##.", "..##", ".##.", "##..", "#..."]
## UI pixels the arrow takes at the row's right, with the gap before it.
const ARROW_ROOM: float = 10.0

var sentence_label: Label
## What the last drawing put where, by kind, in this control's own pixels (for tests).
var drawn: Dictionary[StringName, Array] = {}
## The colour the last drawing gave each kind (for tests).
var drawn_colours: Dictionary[StringName, Color] = {}
var detail_label: Label

var _goal: Goals.Goal
var _bar: Rect2 = Rect2()
var _arrow: Rect2 = Rect2()
## What the row was last shown from: [method show_goal] words, lays out and draws only a change.
var _shown: ShownValues = ShownValues.new()


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true
	sentence_label = UiText.label("", UiColours.BONE)
	sentence_label.name = "Sentence"
	sentence_label.position = Vector2(TEXT_X, PAD - 2.0)
	add_child(sentence_label)
	detail_label = UiText.label("", UiColours.SOFT)
	detail_label.name = "Detail"
	add_child(detail_label)


## The row width [param goal] needs to show on one line, in UI pixels.
static func needed_width(goal: Goals.Goal) -> float:
	var run: float = TEXT_X + ink(goal.sentence)
	if goal.progress < 0.0:
		run += DETAIL_GAP + ink(goal.detail)
		if is_gold(goal):
			run += ARROW_ROOM
	else:
		run = maxf(run, TEXT_X + MIN_BAR + DETAIL_GAP + ink(goal.detail))
	return ceilf(run + PAD)


## How wide [param words] ink in the UI font, in UI pixels.
static func ink(words: String) -> float:
	return maxf(UiText.width(words) - UiText.SPACING, 0.0)


## True for a goal the player can act on now: talent points, training (with paragon points) and
## upgrades (with gold).
static func is_gold(goal: Goals.Goal) -> bool:
	return goal.kind in [Goals.Kind.TALENT, Goals.Kind.TRAINING, Goals.Kind.UPGRADE]


## Shows [param goal] across [param width] UI pixels, a bar ending [param detail_column] pixels
## (and a gap) before the right edge, so every bar on the panel ends in the same place.
func show_goal(goal: Goals.Goal, width: float, detail_column: float) -> void:
	_goal = goal
	var finished: bool = goal.celebrate > 0.0
	_shown.begin()
	_shown.see(goal.kind)
	_shown.see(goal.sentence)
	_shown.see(goal.detail)
	_shown.see(goal.progress)
	_shown.see(finished)
	_shown.see(goal.flash > 0.0)
	_shown.see(goal.flash > Goals.FLASH_SECONDS / 2.0)
	_shown.see(width)
	_shown.see(detail_column)
	if not _shown.changed():
		return
	disabled = finished
	mouse_default_cursor_shape = (
		Control.CURSOR_ARROW if finished else Control.CURSOR_POINTING_HAND
	)
	# Bone through the flash's bright half, then gold with the tick.
	var met: bool = finished and goal.flash <= Goals.FLASH_SECONDS / 2.0
	_show(sentence_label, goal.sentence, UiColours.GOLD if met else UiColours.BONE)
	var price: bool = is_gold(goal)
	_show(detail_label, goal.detail, UiColours.GOLD if price else UiColours.SOFT)
	var right: float = width - PAD
	_arrow = Rect2()
	if price:
		_arrow = Rect2(right - 4.0, PAD + 1.0, 4.0, 7.0)
		right -= ARROW_ROOM
	var detail_width: float = ink(goal.detail)
	if goal.progress >= 0.0:
		size = Vector2(width, PAD + LINE + BAR_HEIGHT + PAD)
		var bar_y: float = PAD + LINE
		detail_label.position = Vector2(
			right - detail_width, bar_y + floorf((BAR_HEIGHT - LINE) / 2.0) - 1.0
		)
		var bar_right: float = right
		if detail_column > 0.0:
			bar_right -= detail_column + DETAIL_GAP
		_bar = Rect2(TEXT_X, bar_y, maxf(bar_right - TEXT_X, MIN_BAR), BAR_HEIGHT)
	else:
		size = Vector2(width, PAD + LINE + PAD - 2.0)
		detail_label.position = Vector2(right - detail_width, PAD - 2.0)
		_bar = Rect2()
	custom_minimum_size = size
	queue_redraw()


## True while the row is lit under the mouse: shown, not finished.
func is_highlighted() -> bool:
	return is_visible_in_tree() and not disabled and is_hovered()


## Where the [code]>[/code] is drawn, in the row's own pixels; empty for others.
func arrow_rect() -> Rect2:
	return _arrow


## The goal's bar, in the row's own pixels; empty for a goal with none.
func bar_rect() -> Rect2:
	return _bar


## True while the row's [code]>[/code] blinks: a goal to act on, not yet met.
func blinks() -> bool:
	return _arrow.has_area()


## True while the row's bar is a tube with something in it: its bands slide.
func slides() -> bool:
	return _bar.has_area() and _goal.progress > 0.0 and not _is_line()


func _draw() -> void:
	drawn.clear()
	drawn_colours.clear()
	if _goal == null:
		return
	if _goal.flash > 0.0:
		var bright: bool = _goal.flash > Goals.FLASH_SECONDS / 2.0
		draw_rect(
			Rect2(Vector2.ZERO, size),
			UiColours.colour(UiColours.GOLD if bright else UiColours.FAINT)
		)
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), UiColours.colour(UiColours.MID))
	if _arrow.has_area():
		_draw_pixels(ARROW, _arrow.position, FramePiece.blinking(UiColours.GOLD), &"arrow")
	var dot_y: float = PAD + 1.0
	if _goal.celebrate > 0.0:
		_draw_pixels(TICK, Vector2(4, dot_y), UiColours.colour(UiColours.GOLD), &"tick")
	else:
		draw_rect(Rect2(6, dot_y + 2.0, 5, 5), UiColours.colour(UiColours.SOFT))
		draw_rect(Rect2(6, dot_y + 2.0, 5, 1), UiColours.colour(UiColours.BONE))
	if not _bar.has_area():
		return
	var at: Rect2 = _bar
	var colour: Color = UiColours.colour(UiColours.GOLD)
	if _is_line():
		var down: float = floorf((_bar.size.y - UiBar.THIN_HEIGHT) / 2.0)
		at = Rect2(_bar.position.x, _bar.position.y + down, _bar.size.x, UiBar.THIN_HEIGHT)
		colour = UiColours.colour(UiColours.BONE)
	UiBar.draw_bar(self, at, _goal.progress, colour, colour, colour)
	drawn[&"bar"] = [at]
	drawn_colours[&"bar"] = colour


## True for a goal of learning still being worked toward: its bar is the thin line. Once met
## it is a gold tube like any other.
func _is_line() -> bool:
	return _goal.kind in LEARNING and _goal.celebrate <= 0.0


## Draws [param pixels] ([code]#[/code] in [param colour]) at [param at], with a shadow in the
## panel's fill a pixel below; noted in [member drawn] as [param kind] unless that is empty.
func _draw_pixels(
	pixels: Array[String], at: Vector2, colour: Color, kind: StringName = &""
) -> void:
	if kind != &"":
		drawn[kind] = [Rect2(at, Vector2(pixels[0].length(), pixels.size() + 1))]
		drawn_colours[kind] = colour
	var shadow: Color = UiColours.colour(UiColours.FILL)
	for y: int in pixels.size():
		for x: int in pixels[y].length():
			if pixels[y][x] == "#":
				draw_rect(Rect2(at + Vector2(x, y + 1), Vector2.ONE), shadow)
	for y: int in pixels.size():
		for x: int in pixels[y].length():
			if pixels[y][x] == "#":
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), colour)


## Shows [param words] on [param label], sized to them, in the UI colour [param colour].
static func _show(label: Label, words: String, colour: StringName) -> void:
	WindowText.set_text(label, words)
	WindowText.set_colour(label, colour)
