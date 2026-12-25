class_name PlacePanel
extends FramePiece
## Where the party is, at the top left, on the sharp layer: one plate of two rows. At its left
## the stage in large digits, standing across both rows. Right of it, the first row: the area's
## name as a quiet button (a click opens the area map; [member area_mark] counts the areas opened
## since the map was last opened) and the safe stage ([code]Safe 3[/code]); at the row's right
## end the target between its [code]-[/code] and [code]+[/code] buttons, a hairline, and the Auto
## switch. The second row says what the party is doing and why ([method Hud.status_text]) from
## the left, and leaves room at its right for the [Countdown]'s note, which the countdown draws
## over the plate. The texts are the HUD's; this only draws them, and the HUD connects the
## buttons. A new safe stage steps [code]Safe N[/code] up in gold ([method step_safe], run on by
## [method run_step]; [Milestones] calls both). It is as wide as the goals' plate under it when
## that is wider ([method match_width]), and says when its width changes ([signal widened]), so
## what stands on it moves in the same frame.

## The plate's width changed: the countdown on its foot, and the goals under it, follow.
signal widened

## The plate's height, and the most it is ever wide.
const HEIGHT: float = 36.0
const MAX_WIDTH: float = 330.0
## The first row's top and height (its buttons are this tall); the second row's top.
const ROW_Y: float = 1.0
const ROW_HEIGHT: float = 20.0
const LINE_Y: float = 20.0
## Where the first row's words stand: their line's top, in the plate.
const WORDS_Y: float = 4.0
## Space inside the plate's sides; between the stage's digits and the rows; between two things
## on a row; between the hairline and the buttons beside it.
const PAD: float = 6.0
const STAGE_GAP: float = 8.0
const GAP: float = 8.0
const RULE_GAP: float = 4.0
## A button's text stands this far in from its sides, and this far down from its top.
const BUTTON_X: int = 4
const BUTTON_TOP: int = 3
## The hairline before the Auto switch: its height and top in the plate.
const RULE_HEIGHT: float = 14.0
const RULE_Y: float = 4.0
## The stage's digits are the bold font at this multiple.
const STAGE_SCALE: int = 2
## The least width of the Auto switch: as wide as "Auto off", so it does not jump.
const AUTO_TEXTS: Array[String] = ["Auto on", "Auto off"]
## What ends a status line cut short.
const CUT: String = "..."
## Each control's tooltip.
const STAGE_TIP: String = "The stage the party is on now."
const STATUS_TIP: String = "What the party is doing right now, and why."
const SAFE_TIP: String = "The last safe stage: a wipe sends the party back there."
const TARGET_TIP: String = "The stage the party is heading for."
const MINUS_TIP: String = "Set the target one stage back."
const PLUS_TIP: String = "Set the target one stage further."
const AUTO_TIP: String = (
	"When on, the party goes a stage further each time it holds its target " + "long enough."
)

## The area's name: a click opens the area map.
var area_button: UiButton
## The number of areas opened since the map was last opened, on the area's name.
var area_mark: UiBadge
var stage_label: Label
var safe_label: Label
var minus_button: UiButton
var target_label: Label
var plus_button: UiButton
var auto_button: UiButton
var status_label: Label
## Seconds left of the safe stage's step up; 0 when still.
var safe_step: float = 0.0
## Where the last draw put the hairline before the Auto switch, in the plate's pixels, and in
## what colour (for tests).
var rule_drawn: Rect2 = Rect2()
var rule_colour: Color = Color()

var _lift: float = 0.0
## The room the countdown's note takes at the second row's right, in UI pixels; 0 for none.
var _note: float = 0.0
## The width of the target's number as last shown: its place between the buttons stays while there
## is no number, a digit's before the first.
var _target_ink: float = FrameInk.of("0", true)
## The whole status line, as handed in; the label may show it cut short.
var _status: String = ""
var _rule: Rect2 = Rect2()
## The width the plate's words need, and the width the column asks of it (the wider is shown).
var _needed: float = 0.0
var _column: float = 0.0
## What the panel was last shown: [method show_place] words and lays out only a change.
var _shown: ShownValues = ShownValues.new()
## The words on the buttons when they were last sized.
var _fitted: ShownValues = ShownValues.new()


func _init() -> void:
	name = "PlacePanel"
	theme_type_variation = UiTheme.FRAME
	mouse_filter = Control.MOUSE_FILTER_STOP
	var room := StyleBoxEmpty.new()
	room.content_margin_left = BUTTON_X
	room.content_margin_right = BUTTON_X
	room.content_margin_top = BUTTON_TOP
	room.content_margin_bottom = ROW_HEIGHT - BUTTON_TOP - UiText.LINE_HEIGHT
	area_button = _row_button("", "AreaButton", room)
	area_mark = UiBadge.new()
	area_mark.name = "AreaMark"
	add_child(area_mark)
	stage_label = UiText.label("1", UiColours.BONE, true)
	stage_label.name = "StageNumber"
	stage_label.add_theme_font_size_override(&"font_size", UiText.SIZE * STAGE_SCALE)
	add_child(stage_label)
	safe_label = UiText.label("", UiColours.FAINT)
	safe_label.name = "Safe"
	add_child(safe_label)
	minus_button = _row_button("-", "Minus", room)
	target_label = UiText.label("", UiColours.BONE, true)
	target_label.name = "Target"
	add_child(target_label)
	plus_button = _row_button("+", "Plus", room)
	auto_button = _row_button("Auto off", "Auto", room)
	status_label = UiText.label("", UiColours.BONE)
	status_label.name = "Status"
	add_child(status_label)


## Shows the place: the area [param area], stage [param stage] (lifted [param lift] UI pixels and
## in [param stage_colour] while it is emphasised), the safe stage [param safe], the target
## [param target] (0 for none: no number, its place kept), Auto [param auto_on], and the
## [param status] line in [param status_colour], leaving [param note] UI pixels at the second row's
## right for the countdown's note; then lays the panel out.
func show_place(
	area: String,
	stage: int,
	stage_colour: StringName,
	lift: float,
	safe: int,
	target: int,
	auto_on: bool,
	status: String,
	status_colour: StringName,
	note: float = 0.0
) -> void:
	_shown.begin()
	_shown.see(area)
	_shown.see(stage)
	_shown.see(stage_colour)
	_shown.see(lift)
	_shown.see(safe)
	_shown.see(target)
	_shown.see(auto_on)
	_shown.see(status)
	_shown.see(status_colour)
	_shown.see(note)
	_shown.see(area_mark.visible)
	if not _shown.changed():
		return
	if area_button.text != area:
		area_button.text = area
	# Sized at 1x here; the label stays big enough at its 2x font because a Control never shrinks
	# below its minimum size.
	WindowText.set_text(stage_label, str(stage))
	WindowText.set_colour(stage_label, stage_colour)
	WindowText.set_text(safe_label, "Safe %d" % safe)
	WindowText.set_text(target_label, str(target) if target > 0 else "")
	auto_button.text = "Auto on" if auto_on else "Auto off"
	auto_button.lit = auto_on
	WindowText.set_colour(status_label, status_colour)
	_status = status
	_note = note
	_lift = lift
	lay_out()


## [code]Safe N[/code] steps up, in gold, for [constant HeroFrameView.STEP_SECONDS].
func step_safe() -> void:
	safe_step = HeroFrameView.STEP_SECONDS
	_show_step()


## Runs the safe stage's step on by [param delta] seconds. [Milestones] calls it every frame,
## before the world syncs, not the HUD.
func run_step(delta: float) -> void:
	if safe_step <= 0.0:
		return
	safe_step = maxf(safe_step - delta, 0.0)
	_show_step()


## Ends the safe stage's step at once (the world is catching up).
func stop_step() -> void:
	if safe_step > 0.0:
		safe_step = 0.0
		_show_step()


## The width the plate's two rows need, at most [constant MAX_WIDTH], in UI pixels.
func needed_width() -> float:
	return _needed


## The plate is at least [param width] wide (never more than [constant MAX_WIDTH]), so the left
## column has one edge; laid out again only on a change.
func match_width(width: float) -> void:
	if width == _column:
		return
	_column = width
	lay_out()


## The area's name tells the area and what a click does; each other control says what it is.
func add_tips(tips: UiTip) -> void:
	tips.attach(area_button, HudFrame.area_tip(), area_button.get_text)
	tips.attach(stage_label, STAGE_TIP)
	tips.attach(status_label, STATUS_TIP)
	tips.attach(safe_label, SAFE_TIP)
	tips.attach(target_label, TARGET_TIP)
	tips.attach(minus_button, MINUS_TIP)
	tips.attach(plus_button, PLUS_TIP)
	tips.attach(auto_button, AUTO_TIP)


## Lays the plate out: the stage at the left, the two rows right of it, the target and Auto at
## the first row's right end, and the plate as wide as both rows need, at most
## [constant MAX_WIDTH]; a status that would run under the note is cut short.
func lay_out() -> void:
	# The buttons are sized again only when a word on one is another, or the theme first reaches
	# them: the status under them changes with every kill.
	_fitted.begin()
	_fitted.see(area_button.text)
	_fitted.see(auto_button.text)
	_fitted.see(is_inside_tree())
	if _fitted.changed():
		var widest: float = 0.0
		for text: String in AUTO_TEXTS:
			widest = maxf(widest, FrameInk.of(text))
		auto_button.custom_minimum_size.x = widest + 2 * BUTTON_X
		for button: UiButton in [area_button, minus_button, plus_button, auto_button]:
			button.reset_size()
			button.size = button.get_combined_minimum_size()
	# The big digits' capitals centred on the two rows: they rise ASCENT - CAP_HEIGHT above
	# the line.
	var caps: float = float(UiText.CAP_HEIGHT * STAGE_SCALE)
	var air: float = float((UiText.ASCENT - UiText.CAP_HEIGHT) * STAGE_SCALE)
	var rows_end: float = HEIGHT - 1.0 - Countdown.LINE - 1.0
	stage_label.position = Vector2(
		PAD, ROW_Y + floorf((rows_end - ROW_Y - caps) / 2.0) - air - _lift
	)
	var column: float = PAD + FrameInk.of(stage_label.text, true) * STAGE_SCALE + STAGE_GAP
	# The first row from the left: the area's name (its words on the column) and Safe N.
	area_button.position = Vector2(column - BUTTON_X, ROW_Y)
	var safe_x: float = area_button.position.x + area_button.size.x - BUTTON_X + GAP
	if area_mark.visible:
		# After the name, at the row's top, with Safe N moved along to clear it.
		area_mark.position = Vector2(safe_x - GAP + 1.0, ROW_Y)
		safe_x += area_mark.size.x + 1.0
	var left_end: float = safe_x + FrameInk.of(safe_label.text)
	# The first row's right end, measured from the minus button to the Auto switch's edge.
	if not target_label.text.is_empty():
		_target_ink = FrameInk.of(target_label.text, true)
	var right_run: float = (
		minus_button.size.x
		+ _target_ink
		+ plus_button.size.x
		+ RULE_GAP * 2.0
		+ 1.0
		+ auto_button.size.x
	)
	var first: float = left_end + GAP + right_run - BUTTON_X + PAD
	var status_ink: float = FrameInk.of(_status)
	var second: float = column + status_ink + PAD
	if _note > 0.0:
		second += GAP + _note
	_needed = minf(ceilf(maxf(first, second)), MAX_WIDTH)
	var width: float = minf(maxf(_needed, _column), MAX_WIDTH)
	# The right end, from the plate's right.
	var x: float = width - PAD + BUTTON_X - auto_button.size.x
	auto_button.position = Vector2(x, ROW_Y)
	x -= RULE_GAP + 1.0
	if _rule.position.x != x:
		_rule = Rect2(x, RULE_Y, 1.0, RULE_HEIGHT)
		queue_redraw()
	x -= RULE_GAP + plus_button.size.x
	plus_button.position = Vector2(x, ROW_Y)
	x -= _target_ink
	target_label.position = Vector2(x, WORDS_Y)
	x -= minus_button.size.x
	minus_button.position = Vector2(x, ROW_Y)
	safe_label.position = Vector2(safe_x, WORDS_Y - HeroFrameView.step_lift(safe_step))
	# The second row: the status from the column, clear of the note.
	var room: float = width - PAD - column
	if _note > 0.0:
		room -= GAP + _note
	WindowText.set_text(status_label, cut_to(_status, room))
	status_label.position = Vector2(column, LINE_Y)
	if size != Vector2(width, HEIGHT):
		size = Vector2(width, HEIGHT)
		widened.emit()


## [param words] as they fit in [param room] UI pixels: whole, or cut short and ended in
## [constant CUT].
static func cut_to(words: String, room: float) -> String:
	if FrameInk.of(words) <= room:
		return words
	var left: float = room - FrameInk.of(CUT) - UiText.SPACING
	var run: float = 0.0
	var kept: int = 0
	while kept < words.length():
		var next: float = run + UiText.advance(words[kept])
		if next - UiText.SPACING > left:
			break
		run = next
		kept += 1
	return words.substr(0, kept).strip_edges(false, true) + CUT


func _draw() -> void:
	rule_drawn = _rule
	rule_colour = UiColours.colour(UiColours.EDGE)
	draw_rect(_rule, rule_colour)
	var end: float = area_button.position.x + BUTTON_X - 4
	draw_rect(Rect2(1, 1, end - 1, HEIGHT - 4), UiColours.colour(UiColours.MID))
	for i: int in 3:
		draw_rect(Rect2(end - 6 + i * 2, HEIGHT - 5 - i * 2, 2, 2), rule_colour)


## A quiet button of the first row called [param called], reading [param text], as tall as the
## row: its padding is [param room].
func _row_button(text: String, called: String, room: StyleBox) -> UiButton:
	var made := UiButton.new(text)
	made.name = called
	made.quiet = true
	for state: Array in UiTheme.BUTTON_BOXES:
		made.add_theme_stylebox_override(state[0] as StringName, room)
	made.custom_minimum_size.y = ROW_HEIGHT
	# Sized by the plain weight it is drawn in, so its words stand where it is put.
	made.add_theme_font_override(&"font", UiText.font())
	add_child(made)
	return made


## The safe stage as its step has it now: gold and raised while stepping, else faint in place.
func _show_step() -> void:
	var colour: StringName = UiColours.GOLD if safe_step > 0.0 else UiColours.FAINT
	WindowText.set_colour(safe_label, colour)
	lay_out()
