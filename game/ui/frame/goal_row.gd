class_name GoalRow
extends Button
## One goal on the sharp layer, a row of the goals' plate with no border of its own: a small
## [code]soft[/code] glyph (a tick once achieved), the goal's sentence, the detail at the row's
## right in [code]soft[/code], and along the row's foot a hairline in [code]edge[/code], its
## track: a goal with progress fills it in [code]soft[/code] from the left, the row's whole width
## being the whole way. A goal the player can act on now has no fill: its detail, a price or where
## a click goes, is in gold, and a small gold [code]>[/code] at the row's right edge blinks. The
## row under the mouse is [code]mid[/code]. A left click emits [signal Button.pressed]; a finished
## goal is disabled, so it is neither lit nor clicked, and it flashes then shows its tick and its
## sentence in gold. The row is drawn again only when what it shows changes, its fill by a whole
## pixel.

## A line of text's height, the track's height, and where the sentence's line and the track
## stand in the row, in UI pixels.
const LINE: float = UiText.LINE_HEIGHT
const BAR_HEIGHT: float = 1.0
const TEXT_Y: float = 3.0
const BAR_Y: float = TEXT_Y + LINE + 2.0
## A row's height, its track included.
const HEIGHT: float = BAR_Y + BAR_HEIGHT
## Where the sentence starts, the space inside the row's right side, and the gap between the
## sentence and the detail.
const TEXT_X: float = 14.0
const PAD: float = 7.0
const DETAIL_GAP: float = 8.0
## The glyph before the sentence, and where a tick stands in its place.
const GLYPH: Rect2 = Rect2(3, 5, 7, 8)
const SYMBOLS: Dictionary[Goals.Kind, Array] = {
	Goals.Kind.GUARDIAN:
	[".#####.", "#######", "#..#..#", "#..#..#", "###.###", ".#####.", ".#.#.#."],
	Goals.Kind.DEPTH: ["...#...", "...#...", "...#...", "##.#.##", ".#####.", "..###..", "...#..."],
	Goals.Kind.MICROSKILL:
	["###.###", "#..#..#", "#..#..#", "#..#..#", "#..#..#", "###.###", "...#..."],
	Goals.Kind.TRAINING:
	["...#...", "..###..", ".##.##.", "##...##", "...#...", "..###..", ".##.##."],
	Goals.Kind.UPGRADE:
	[".#####.", "######.", "..##..#", "..##...", "..##...", "..##...", "..##..."],
	Goals.Kind.VISIT: ["..###..", ".#####.", ".##.##.", ".#####.", "..###..", "...#...", ".#####."],
	Goals.Kind.TALENT:
	["...#...", "..###..", "..###..", "#######", "..###..", "..###..", "...#..."],
	Goals.Kind.CAMP: ["...#...", "..###..", ".#####.", "#######", ".##.##.", ".##.##.", ".##.##."],
}
const TICK_AT: Vector2 = Vector2(2, 4)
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
## UI pixels the arrow takes at the row's right, from the row's edge to the gap before it.
const ARROW_ROOM: float = PAD + 8.0

static var _glyphs: Dictionary[Goals.Kind, Texture2D] = {}

var sentence_label: Label
## What the last drawing put where, by kind, in this control's own pixels (for tests).
var drawn: Dictionary[StringName, Array] = {}
## The colour the last drawing gave each kind (for tests).
var drawn_colours: Dictionary[StringName, Color] = {}
var detail_label: Label

var _symbol: Texture2D
var _goal: Goals.Goal
var _bar: Rect2 = Rect2()
var _track: Rect2 = Rect2()
## The track's filled pixels as last shown; 0 for a goal with no progress.
var _filled: int = 0
var _arrow: Rect2 = Rect2()
## What the row was last shown from: [method show_goal] words, lays out and draws only a change.
var _shown: ShownValues = ShownValues.new()


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true
	var bare := StyleBoxEmpty.new()
	for state: Array in UiTheme.BUTTON_BOXES:
		add_theme_stylebox_override(state[0] as StringName, bare)
	add_theme_stylebox_override(&"focus", bare)
	sentence_label = UiText.label("", UiColours.BONE)
	sentence_label.name = "Sentence"
	sentence_label.position = Vector2(TEXT_X, TEXT_Y)
	add_child(sentence_label)
	detail_label = UiText.label("", UiColours.SOFT)
	detail_label.name = "Detail"
	add_child(detail_label)


## The row width [param goal] needs to show on one line, in UI pixels.
static func needed_width(goal: Goals.Goal) -> float:
	var run: float = TEXT_X + ink(goal.sentence)
	if not goal.detail.is_empty():
		run += DETAIL_GAP + ink(goal.detail)
	return ceilf(run + (ARROW_ROOM if is_gold(goal) else PAD))


## How wide [param words] ink in the UI font, in UI pixels.
static func ink(words: String) -> float:
	return FrameInk.of(words)


## True for a goal the player can act on now: talent points, training (with paragon points),
## upgrades (with gold), a thing to build at the Camp once it can be paid for, and a new area until
## it is visited.
static func is_gold(goal: Goals.Goal) -> bool:
	if goal.kind == Goals.Kind.CAMP:
		return CampGoal.is_payable(goal)
	if goal.kind == Goals.Kind.VISIT:
		return goal.celebrate <= 0.0
	return goal.kind in [Goals.Kind.TALENT, Goals.Kind.TRAINING, Goals.Kind.UPGRADE]


## Shows [param goal] across [param width] UI pixels.
func show_goal(goal: Goals.Goal, width: float) -> void:
	_goal = goal
	var finished: bool = goal.celebrate > 0.0
	_filled = filled_of(goal, width)
	_shown.begin()
	_shown.see(goal.kind)
	_shown.see(goal.sentence)
	_shown.see(goal.detail)
	_shown.see(_filled)
	_shown.see(finished)
	_shown.see(goal.flash > 0.0)
	_shown.see(goal.flash > Goals.FLASH_SECONDS / 2.0)
	_shown.see(width)
	if not _shown.changed():
		return
	if not _glyphs.has(goal.kind):
		_glyphs[goal.kind] = _make_glyph(goal.kind)
	_symbol = _glyphs[goal.kind]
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
		_arrow = Rect2(right - 4.0, TEXT_Y + 1.0, 4.0, 7.0)
		right = width - ARROW_ROOM
	detail_label.position = Vector2(right - ink(goal.detail), TEXT_Y)
	_track = Rect2(0.0, BAR_Y, width, BAR_HEIGHT)
	_bar = _track if goal.progress >= 0.0 and not price else Rect2()
	custom_minimum_size = Vector2(width, HEIGHT)
	size = custom_minimum_size
	queue_redraw()


## The goal's progress moved on: drawn again only when its fill is another whole pixel.
func progress_moved() -> void:
	if _goal == null:
		return
	var filled: int = filled_of(_goal, _track.size.x)
	if filled != _filled:
		_filled = filled
		queue_redraw()


## How many whole pixels of a track [param width] wide [param goal]'s progress fills; 0 for a
## goal with none, or one to act on.
static func filled_of(goal: Goals.Goal, width: float) -> int:
	if goal.progress < 0.0 or is_gold(goal):
		return 0
	var filled: int = int(roundf(width * clampf(goal.progress, 0.0, 1.0)))
	return maxi(filled, 1) if goal.progress > 0.0 else filled


## True while the row is lit under the mouse: shown, not finished.
func is_highlighted() -> bool:
	return is_visible_in_tree() and not disabled and is_hovered()


## Where the [code]>[/code] is drawn, in the row's own pixels; empty for others.
func arrow_rect() -> Rect2:
	return _arrow


## The goal's line, the whole track it may fill, in the row's own pixels; empty for a goal with
## no progress and for one to act on.
func bar_rect() -> Rect2:
	return _bar


## The hairline along the row's foot, in the row's own pixels: every row has one.
func track_rect() -> Rect2:
	return _track


## The line's filled part, in the row's own pixels; empty for a goal with no progress.
func fill_rect() -> Rect2:
	return Rect2(_track.position, Vector2(_filled, _track.size.y))


## True while the row's [code]>[/code] blinks: a goal to act on, not yet met.
func blinks() -> bool:
	return _arrow.has_area()


func _draw() -> void:
	drawn.clear()
	drawn_colours.clear()
	if _goal == null:
		return
	var whole := Rect2(0.0, 0.0, size.x, BAR_Y)
	if _goal.flash > 0.0:
		var bright: bool = _goal.flash > Goals.FLASH_SECONDS / 2.0
		var border: Color = UiColours.colour(UiColours.GOLD if bright else UiColours.FAINT)
		draw_rect(whole, border)
		draw_rect(whole.grow(-1.0), UiColours.colour(UiColours.MID))
		drawn[&"flash"] = [whole]
		drawn_colours[&"flash"] = border
	elif is_highlighted():
		draw_rect(whole, UiColours.colour(UiColours.MID))
		drawn[&"plate"] = [whole]
		drawn_colours[&"plate"] = UiColours.colour(UiColours.MID)
	if _arrow.has_area():
		_draw_pixels(ARROW, _arrow.position, FramePiece.blinking(UiColours.GOLD), &"arrow")
	if _goal.celebrate > 0.0:
		_draw_pixels(TICK, TICK_AT, UiColours.colour(UiColours.GOLD), &"tick")
	else:
		draw_texture(_symbol, GLYPH.position)
		drawn[&"glyph"] = [GLYPH]
		drawn_colours[&"glyph"] = UiColours.colour(UiColours.SOFT)
		var x: float = sentence_label.position.x + sentence_label.size.x + 6.0
		var dot: Color = UiColours.colour(UiColours.EDGE)
		while x < detail_label.position.x - 5.0:
			draw_rect(Rect2(x, TEXT_Y + 9, 1, 1), dot)
			x += 4.0
	var edge: Color = UiColours.colour(UiColours.EDGE)
	draw_rect(_track, edge)
	drawn[&"track"] = [_track]
	drawn_colours[&"track"] = edge
	if not _bar.has_area():
		return
	var fill: Color = UiColours.colour(UiColours.SOFT)
	drawn[&"bar"] = [_bar]
	drawn_colours[&"bar"] = fill
	if _filled > 0:
		draw_rect(fill_rect(), fill)
		drawn[&"fill"] = [fill_rect()]


## The arrow blinks and the progress moves. Rasterize each fixed symbol just once.
static func _make_glyph(kind: Goals.Kind) -> Texture2D:
	var picture: Image = Image.create_empty(
		int(GLYPH.size.x), int(GLYPH.size.y), false, Image.FORMAT_RGBA8
	)
	var y: int = 0
	for row: String in SYMBOLS[kind]:
		for x: int in row.length():
			if row[x] == "#":
				picture.set_pixel(x, y + 1, UiColours.colour(UiColours.FILL))
				picture.set_pixel(x, y, UiColours.colour(UiColours.SOFT))
		y += 1
	return ImageTexture.create_from_image(picture)


## Draws [param pixels] ([code]#[/code] in [param colour]) at [param at], with a shadow in the
## plate's fill a pixel below; noted in [member drawn] as [param kind] unless that is empty.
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
