class_name StageList
extends FramePiece
## The stage list on the sharp layer: the stages of this area as a column of [constant RUNGS] rows
## at the right edge, under the purse, shallow at the top, with the party's stage always among
## them. What each stage is comes from [DepthLadder]; this draws it and hears the mouse.
##
## The rows hang on one spine, a vertical edge line, and each row has a tick across it: a held
## stage's long and bone, any other's short and faint. A row shows its number, plain bone for a
## stage within reach and soft for any other ([method risk]), and bold bone on the party's
## stage (a gold diamond on the spine that bobs) and the target's (a gold arrow before the
## number). A dangerous stage has a bone tick before its number, which blinks; a guardian's stage
## a skull and the guardian's name right of the spine, struck through while it is beaten. No
## number has a frame round it, and no colour says a state: the words of a row's line do. A click
## on a row asks for that target ([method click_depth]); resting the mouse on one shows a line in
## words beside the list ([member hint]). The wheel scrolls it ([member scroll]); while scrolled
## away a quiet arrow points toward the party, and a click on it, or [constant RETURN_SECONDS]
## without the mouse over the list, brings it back to following the party; where each thing is
## drawn is [member layout]'s. [kbd]L[/kbd] hides and shows it; windows are drawn over it. A
## goal's click shows it and flashes a row ([method flash]).
## It moves only in [method advance], so a test can step it.

## A click asked for a new target (the HUD mirrors it on its own target number at once).
signal target_asked(depth: int)

## Rows on show at a time.
const RUNGS: int = 12
## UI pixels from one row to the next.
const PITCH: float = 20.0
## The widest the list grows for its guardians' names ([method width]).
const MAX_WIDTH: float = 150.0
## The padding above and below the rows, where the rows start, and the padding right of the
## longest name.
const PADDING: float = 4.0
const RUNGS_TOP: float = PADDING
const NAME_PAD: float = 6.0
## Rows shown above the party's: the rest are below, where it is heading.
const ABOVE: int = 4
## How fast the list scrolls to a new stage: the share of the way left covered per second, as a
## rate (higher is faster).
const SCROLL_RATE: float = 8.0
## Seconds of one bob of the party's diamond (half up, half down).
const BOB_SECONDS: float = 0.8
## Columns inside a row, in UI pixels from the row's left edge: the right edge of the number, the
## spine, the skull and the guardian's name.
const NUMBER_RIGHT: float = 36.0
const SPINE_X: float = 44.0
const SKULL_X: float = 51.0
const NAME_X: float = 60.0
## The tick across the spine of a held stage's row, and of any other's.
const HELD_TICK: Vector2 = Vector2(8, 1)
const RUNG_TICK: Vector2 = Vector2(4, 1)
## Columns between the target's arrow and what follows it (the number, or its dangerous tick).
const ARROW_GAP: float = 2.0
## How a guardian's name too long for the list ends.
const CUT: String = "..."
## A dangerous stage's tick in 2x9 pixels, as tall as a digit: [code]#[/code] is bone. It stands
## [constant TICK_GAP] pixels before the number.
const TICK: Array[String] = ["##", "##", "##", "##", "##", "##", "..", "##", "##"]
const TICK_GAP: float = 2.0
## Seconds a row flashes after [method flash], and one blink of it (half lit, half not).
const FLASH_SECONDS: float = 1.0
const BLINK_SECONDS: float = 0.25
## A skull in 5x5 pixels, drawn in code: [code]#[/code] is bone.
const SKULL: Array[String] = [
	".#####.", "#######", "#######", "#..#..#", "###.###", ".#####.", ".#.#.#."
]
## Rows the list can scroll below the furthest stage ever reached.
const BELOW_DEEPEST: int = 6
## Seconds without the mouse over the list before a scrolled list follows the party again.
const RETURN_SECONDS: float = 5.0
## The arrow toward the party while scrolled away: the size of the box it is drawn in and clicked.
const ARROW_SIZE: Vector2 = Vector2(17, 10)
## Seconds the mouse rests on a row before its line shows, as for every tooltip.
const DELAY: float = UiTip.DELAY

## The line beside the list while the mouse rests on a row.
var hint: PanelContainer
## What the last drawing put where, by kind, in this control's own pixels (for tests).
var drawn: Dictionary[StringName, Array] = {}
## The colour the last drawing gave each kind (for tests).
var drawn_colours: Dictionary[StringName, Color] = {}
## The stage whose row is outlined as under the mouse, or 0. The list sets it; others read it.
var hovered: int = 0
## What each stage is.
var ladder: DepthLadder
## How many times the rows were worded and placed: a frame where nothing they show changed adds
## none.
var worded: int = 0
## Where the list is scrolled, and where things are on it.
var scroll: StageScroll
var layout: StageLayout

var _simulation: Simulation
## The list's width: worked out once, as it is set up ([method width]).
var _width: float = MAX_WIDTH
var _hint_text: Label
var _hint_risk: Label
## The drawn rows, clipped to the panel so a part row shows while scrolling.
var _rungs: Control
var _numbers: Array[Label] = []
var _names: Array[Label] = []
## Each guardian label's whole name (its text may be cut), and whether each number is bold.
var _whole_names: Array[String] = []
var _bold: Array[bool] = []
## Whether the player wants the list (L); the shop can still hide it.
var _wanted: bool = true
## The party's stage, as the world shows it.
var _party_at: float = 1.0
var _time: float = 0.0
## Seconds the mouse has rested on that row.
var _rested: float = 0.0
## The stage whose row flashes, and seconds of its flash left.
var _flash_depth: int = 0
var _flash: float = 0.0
## True while the mouse is over the list, from its enter and exit notifications only.
var _mouse_in: bool = false
## Where the last mouse event over the list put the mouse (the list's own coordinates), and
## whether it is still there: the row under it is read again whenever the rows move.
var _pointer: Vector2 = Vector2.ZERO
var _has_pointer: bool = false
## Drawn over the rows and unclipped: the arrow back to the party.
var _arrow_layer: Control
## Drawn over that, clipped to the rows: the strike through a beaten guardian's name and the
## party's diamond, so nothing covers them.
var _marker_layer: Control
## What the rows, the arrow and the marker layer showed when last drawn: each is drawn again only
## when what it shows changes.
var _rungs_shown: Array = []
var _arrow_shown: Array = []
var _marker_shown: Array = []
## True while a dangerous stage is on show: its tick blinks, so the rows are drawn again as the
## blink turns.
var _risky: bool = false
## What the rows were last worded, placed and drawn from.
var _rows_from: ShownValues = ShownValues.new()
## The half of its bob the party's diamond was last drawn in.
var _bob_up: bool = false
## The guardians' stages among the rows on show, and the room each guardian holds: read again
## when the rows or the area change, so a frame asks only whether each still stands there.
var _guardians: Array[Vector2i] = []
var _guardians_from: ShownValues = ShownValues.new()


func _init() -> void:
	name = "StageList"
	scroll = StageScroll.new(self)
	layout = StageLayout.new(self, scroll)
	theme_type_variation = UiTheme.FRAME
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size = Vector2(MAX_WIDTH, RUNGS_TOP + RUNGS * PITCH + PADDING)


func _unhandled_input(event: InputEvent) -> void:
	if not KeyBook.pressed(event, KEY_L):
		return
	_wanted = not _wanted
	advance(0.0)
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not is_shown():
		return
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse == null:
		return
	# An event here says where the mouse is, not that it is over the list (a press
	# dragged off it keeps sending them); only the enter and exit notifications say that.
	_pointer = mouse.position
	_has_pointer = true
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				if layout.on_arrow(button.position):
					scroll.follow()
				else:
					var depth: int = layout.depth_at(button.position)
					if depth > 0:
						click_depth(depth)
			MOUSE_BUTTON_WHEEL_UP:
				scroll.by(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				scroll.by(1)
			_:
				return
		accept_event()
	elif button != null:
		accept_event()  # a release here goes no further either
	_hover(mouse.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_mouse_in = true
		scroll.stay()
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse_in = false
		_has_pointer = false
		if hint != null:
			hovered = 0
			_show_hint()


## The spine, under the rows' ticks: it never changes, so the list itself is drawn once.
func _draw() -> void:
	var spine := Rect2(SPINE_X, RUNGS_TOP, 1.0, RUNGS * PITCH)
	draw_rect(spine, UiColours.colour(UiColours.EDGE))
	drawn[&"spine"] = [spine]
	drawn_colours[&"spine"] = UiColours.colour(UiColours.EDGE)


## Call once, before the first advance: the list shows [param simulation]'s stages; [param journal]
## hears a dangerous target (may be null).
func setup(simulation: Simulation, journal: Journal) -> void:
	_simulation = simulation
	ladder = DepthLadder.new(simulation, journal)
	_width = _widest()
	size.x = _width
	_rungs = Control.new()
	_rungs.name = "Rungs"
	_rungs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rungs.clip_contents = true
	_rungs.position = Vector2(0.0, RUNGS_TOP)
	_rungs.size = Vector2(_width, RUNGS * PITCH)
	_rungs.draw.connect(_draw_rungs)
	add_child(_rungs)
	for i: int in RUNGS + 1:
		var number: Label = UiText.label("", UiColours.SOFT)
		number.name = "Number%d" % i
		_rungs.add_child(number)
		_numbers.append(number)
		_bold.append(false)
		var guardian: Label = UiText.label("", UiColours.SOFT)
		guardian.name = "Guardian%d" % i
		_rungs.add_child(guardian)
		_names.append(guardian)
		_whole_names.append("")
	_arrow_layer = Control.new()
	_arrow_layer.name = "ArrowLayer"
	_arrow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow_layer.size = size
	_arrow_layer.draw.connect(_draw_arrow_layer)
	add_child(_arrow_layer)
	_marker_layer = Control.new()
	_marker_layer.name = "MarkerLayer"
	_marker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker_layer.clip_contents = true
	_marker_layer.position = _rungs.position
	_marker_layer.size = _rungs.size
	_marker_layer.draw.connect(_draw_marker_layer)
	add_child(_marker_layer)
	_build_hint()
	_party_at = _party_depth()
	scroll.start()
	advance(0.0)


## Follows the simulation and moves the scroll and the diamond on by [param delta] seconds.
## Called every frame by the HUD; tests call it. The rows are worded, placed and drawn again only
## in a frame where what they show changed ([method _rows_changed]).
func advance(delta: float) -> void:
	if _simulation == null:
		return
	visible = _wanted  # windows, the shop's too, are drawn over it
	if not visible:
		hovered = 0
	_time = fmod(_time + delta, BOB_SECONDS)
	_flash = maxf(_flash - delta, 0.0)
	_rested += delta
	_party_at = _party_depth()
	scroll.advance(delta, _mouse_in)
	# The rows may have moved under a still mouse; the outline and the line go to the
	# row under it now, on the frame the rows are drawn there.
	if _has_pointer and visible:
		hovered = _under(_pointer)
	if _rows_changed():
		_place_labels()
		_show_hint()
		_redraw_changed()
	var bob_up: bool = _time < BOB_SECONDS / 2.0
	if bob_up != _bob_up:
		_bob_up = bob_up
		_marker_layer.queue_redraw()


## The list's width: room for the longest name among every area's guardian beside its stage, at
## most [constant MAX_WIDTH]. Worked out once, as the list is set up.
func width() -> float:
	return _width


## True while the list is on screen.
func is_shown() -> bool:
	return visible


## How the stage at [param level_depth] looks for this party: see [method DepthLadder.risk].
func risk(level_depth: int) -> DepthLadder.Risk:
	return ladder.risk(level_depth) if ladder != null else DepthLadder.Risk.SAFE


## What the row at [param depth] shows: see [method DepthLadder.marks].
func marks(depth: int) -> Array[StringName]:
	return ladder.marks(depth) if ladder != null else [] as Array[StringName]


## The row's line in words: see [method DepthLadder.hover_text].
func hover_text(depth: int) -> String:
	return ladder.hover_text(depth)


## The target as shown: see [method DepthLadder.shown_target].
func shown_target() -> int:
	return ladder.shown_target()


## What a click on the row at [param depth] does: asks for that target (see
## [method DepthLadder.ask]). Nothing while hidden or for a stage the simulation does not take.
func click_depth(depth: int) -> void:
	if _simulation == null or not is_shown() or not ladder.ask(depth):
		return
	target_asked.emit(depth)
	_rungs.queue_redraw()


## Shows the list if L hid it and flashes the row of [param level_depth] for
## [constant FLASH_SECONDS] (a goal's click points at its stage). A row off the list is scrolled
## onto it first, at once, so it is on show while it blinks.
func flash(level_depth: int) -> void:
	_wanted = true
	_flash_depth = level_depth
	_flash = FLASH_SECONDS
	scroll.bring(level_depth)
	advance(0.0)


## True while the row of [param level_depth] flashes.
func is_flashing(level_depth: int) -> bool:
	return _flash > 0.0 and level_depth == _flash_depth


## The text of the line beside the list, as [method hover_text] gives it; "" when none shows.
func hint_text() -> String:
	if not hint.visible:
		return ""
	var text: String = _hint_text.text
	if _hint_risk.visible:
		text = "%s\n%s" % [text, _hint_risk.text]
	return text


# --- Reading -------------------------------------------------------------------


## True when anything the rows, their numbers and names, the line beside them or the arrow are
## made from has changed since they were last shown: where the party is and has been, the target,
## the heroes' lowest level, each guardian on show, the scroll, the mouse's row, a flash and the
## blink of a dangerous stage's tick.
func _rows_changed() -> bool:
	var e: Expedition = _simulation.expedition
	var top: int = floori(scroll.top)
	_guardians_from.begin()
	_guardians_from.see(top)
	_guardians_from.see(e.place)
	_guardians_from.see(_simulation.labyrinth)
	if _guardians_from.changed():
		_find_guardians(top)
	_rows_from.begin()
	_rows_from.see(visible)
	_rows_from.see(scroll.top)
	_rows_from.see(_party_at)
	_rows_from.see(e.place)
	_rows_from.see(e.depth)
	_rows_from.see(e.last_stable_depth)
	_rows_from.see(e.deepest_depth)
	_rows_from.see(ladder.shown_target())
	_rows_from.see(PartyLevels.lowest(_simulation.party))
	_rows_from.see(e.battle != null)
	_rows_from.see(e.state)
	for held: Vector2i in _guardians:
		_rows_from.see(e.chambers.is_populated(held.x, held.y))
	_rows_from.see(hovered)
	_rows_from.see(hovered > 0 and _rested >= DELAY)
	scroll.note(_rows_from)
	var blink: bool = fmod(FLASH_SECONDS - _flash, BLINK_SECONDS) < BLINK_SECONDS / 2.0
	_rows_from.see(_flash_depth if is_flashing(_flash_depth) and blink else 0)
	_rows_from.see(_risky and FramePiece.blink_dim())
	return _rows_from.changed()


## Notes each guardian's stage among the rows from [param top] down, with the room it holds.
func _find_guardians(top: int) -> void:
	_guardians.clear()
	var e: Expedition = _simulation.expedition
	for depth: int in range(maxi(top, 1), top + RUNGS + 1):
		if e.chambers.guardian_of(depth) == &"":
			continue
		var room: int = ChamberRules.way_on_room(_simulation.labyrinth.level(depth).course)
		if room >= 0:
			_guardians.append(Vector2i(depth, room))


## The mouse at [param at] (the list's own coordinates): the row under it, none over the arrow. A
## move of the mouse restarts the line's rest; rows moving under a still mouse do not.
func _hover(at: Vector2) -> void:
	var under: int = _under(at)
	if under != hovered:
		hovered = under
		_rested = 0.0
	_show_hint()


## The row at [param at] (the list's own coordinates) as drawn now, or 0 on the arrow or off the
## rows.
func _under(at: Vector2) -> int:
	return 0 if layout.on_arrow(at) else layout.depth_at(at)


## The party's stage: the one the world shows, so the diamond moves a whole row when the
## stage changes in the dark of a crossing.
func _party_depth() -> float:
	return float(ZoneCrossing.stage_shown(_simulation))


## Where a line of text sits in a row, from the row's top.
func _text_y() -> float:
	return floorf((PITCH - UiText.LINE_HEIGHT) / 2.0)


# --- Drawing -------------------------------------------------------------------


func _build_hint() -> void:
	hint = PanelContainer.new()
	hint.name = "Hint"
	hint.theme_type_variation = UiTheme.TIP
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.visible = false
	hint.z_index = 1  # over the pieces beside the list
	add_child(hint)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override(&"separation", 1)
	hint.add_child(lines)
	_hint_text = UiText.label("", UiColours.BONE)
	_hint_text.name = "Text"
	lines.add_child(_hint_text)
	_hint_risk = UiText.label("", UiColours.BONE)
	_hint_risk.name = "Risk"
	lines.add_child(_hint_risk)


## Shows the line for the row under the mouse, to the left of the list and level with it.
func _show_hint() -> void:
	if hint == null:
		return
	var showing: bool = hovered > 0 and is_shown() and _rested >= DELAY
	hint.visible = showing
	if not showing:
		return
	var parts: PackedStringArray = ladder.hover_parts(hovered)
	var text: String = parts[0] if parts[1].is_empty() else "%s. %s" % [parts[0], parts[1]]
	if _hint_text.text != text:
		_hint_text.text = text
	_hint_risk.visible = not parts[2].is_empty()
	if _hint_risk.visible:
		_hint_risk.text = parts[2]
		var colour: StringName = DepthLadder.RISK_COLOURS[risk(hovered)]
		WindowText.set_colour(_hint_risk, colour)
	var panel: StyleBox = hint.get_theme_stylebox(&"panel")
	var inner_width: float = GoalRow.ink(text)
	var lines: int = 1
	if _hint_risk.visible:
		inner_width = maxf(inner_width, GoalRow.ink(parts[2]))
		lines = 2
	var inner := Vector2(inner_width + 1.0, lines * UiText.LINE_HEIGHT + (lines - 1))
	hint.reset_size()
	hint.size = (inner + panel.get_minimum_size()).ceil()
	var row: Rect2 = layout.rung_rect(hovered)
	var y: float = clampf(
		row.get_center().y - hint.size.y / 2.0, RUNGS_TOP, size.y - hint.size.y - PADDING
	)
	hint.position = Vector2(-hint.size.x - 4.0, floorf(y))


## Each number's and guardian's name's text, colour and place, for the rows on show now.
func _place_labels() -> void:
	worded += 1
	var top: int = floori(scroll.top)
	var e: Expedition = _simulation.expedition
	_risky = false
	for i: int in _numbers.size():
		var depth: int = top + i
		var number: Label = _numbers[i]
		var text: String = str(depth)
		if number.text != text:
			number.text = text
			number.reset_size()
		var looks: DepthLadder.Risk = risk(depth)
		var dangerous: bool = looks == DepthLadder.Risk.DANGEROUS
		_risky = _risky or dangerous
		# The party's stage and the target's are bold bone; any other plain, by its risk.
		var bold: bool = depth == e.depth or depth == ladder.shown_target()
		if bold != _bold[i]:
			_bold[i] = bold
			number.add_theme_font_override(&"font", UiText.font(bold))
			number.reset_size()
		WindowText.set_colour(number, UiColours.BONE if bold else DepthLadder.RISK_COLOURS[looks])
		var row: float = floorf(layout.rung_rect(depth).position.y - RUNGS_TOP)
		var ink: float = FrameInk.of(text, bold)
		number.position = Vector2(NUMBER_RIGHT - ink, row + _text_y())
		# The row below the last is drawn only while it scrolls into view.
		var on_show: bool = row < RUNGS * PITCH
		number.visible = on_show
		var guardian: Label = _names[i]
		var named: String = ladder.guardian_name(depth)
		guardian.visible = on_show and not named.is_empty()
		if _whole_names[i] != named:
			_whole_names[i] = named
			guardian.text = _cut(named)
			guardian.reset_size()
		# A guardian's name is quiet, loud on a dangerous stage, and faint once it is beaten.
		var name_colour: StringName = UiColours.BONE if dangerous else UiColours.SOFT
		if guardian.visible and ladder.guardian_beaten(depth):
			name_colour = UiColours.FAINT
		WindowText.set_colour(guardian, name_colour)
		guardian.position = Vector2(NAME_X, row + _text_y())


## Redraws each layer whose picture has changed since it was last drawn.
func _redraw_changed() -> void:
	var top: int = floori(scroll.top)
	var rows: Array = []
	for depth: int in range(top, top + RUNGS + 1):
		rows.append(marks(depth))
		rows.append(ladder.guardian_name(depth))
	var blink: bool = fmod(FLASH_SECONDS - _flash, BLINK_SECONDS) < BLINK_SECONDS / 2.0
	var lit: int = _flash_depth if is_flashing(_flash_depth) and blink else 0
	var rungs: Array = [scroll.top, hovered, lit, rows, _risky and FramePiece.blink_dim()]
	if rungs != _rungs_shown:
		_rungs_shown = rungs
		_rungs.queue_redraw()
	var arrow: Array = [layout.arrow_rect(), scroll.points_up()]
	if arrow != _arrow_shown:
		_arrow_shown = arrow
		_arrow_layer.queue_redraw()
	var marker: Array = [scroll.top, _party_at, rows]
	if marker != _marker_shown:
		_marker_shown = marker
		_marker_layer.queue_redraw()


## Draws every row on show over the spine; the arrow, the strikes and the diamond are on layers
## over it.
func _draw_rungs() -> void:
	var canvas: Control = _rungs
	for kind: StringName in [&"arrow", &"held", &"rung", &"tick", &"skull", &"hover", &"flash"]:
		drawn[kind] = []
	var top: int = floori(scroll.top)
	for depth: int in range(top, top + RUNGS + 1):
		var row: float = floorf(layout.rung_rect(depth).position.y - RUNGS_TOP)
		_draw_rung(canvas, depth, row)


## The arrow back to the party, over the rows and outside them.
func _draw_arrow_layer() -> void:
	drawn[&"return"] = []
	var arrow: Rect2 = layout.arrow_rect()
	if arrow.has_area():
		_draw_party_arrow(_arrow_layer, arrow)


## A strike through each beaten guardian's name, then the party's diamond, over everything else on
## the rows.
func _draw_marker_layer() -> void:
	drawn[&"strike"] = []
	var top: int = floori(scroll.top)
	for depth: int in range(top, top + RUNGS + 1):
		var shown: Array[StringName] = marks(depth)
		if shown.has(&"guardian_beaten"):
			var name_box: Rect2 = layout.mark_rect(depth, &"name")
			var y: float = name_box.position.y - RUNGS_TOP + UiText.ASCENT - 4.0
			var line := Rect2(name_box.position.x - 1.0, y, name_box.size.x + 2.0, 1.0)
			_paint(_marker_layer, &"strike", line, UiColours.colour(UiColours.SOFT))
	var bob: float = 1.0 if _time < BOB_SECONDS / 2.0 else 0.0
	_draw_marker(_marker_layer, _marker_at() - Vector2(0.0, bob))


## The centre of the party's diamond before its bob, in the rows' coordinates: on the spine.
func _marker_at() -> Vector2:
	var party_y: float = floorf((_party_at - scroll.top) * PITCH + PITCH / 2.0)
	return Vector2(SPINE_X, party_y)


## The arrow toward the party while scrolled away: a quiet soft triangle pointing up or down, in
## the middle of its box, with no border and no plate.
func _draw_party_arrow(canvas: Control, box: Rect2) -> void:
	var up: bool = scroll.points_up()
	var middle: float = box.position.x + floorf(box.size.x / 2.0)
	for row: int in 5:
		var half: int = row if up else 4 - row
		var line := Rect2(middle - half, box.position.y + 2.0 + row, half * 2.0 + 1.0, 1.0)
		_paint(canvas, &"return", line, UiColours.colour(UiColours.SOFT))


func _draw_rung(canvas: Control, depth: int, row: float) -> void:
	var shown: Array[StringName] = marks(depth)
	var middle: float = row + floorf(PITCH / 2.0)
	if shown.has(&"guardian"):
		_draw_keep(canvas, row, shown.has(&"guardian_beaten"))
	elif shown.has(&"target"):
		canvas.draw_rect(
			Rect2(2, row + 1, SPINE_X - 3, PITCH - 2), UiColours.over(UiColours.GOLD, 0.09)
		)
	if depth == hovered:
		var under := Rect2(1.0, row + 1.0, _width - 2.0, PITCH - 2.0)
		_outline(canvas, under, UiColours.colour(UiColours.SOFT), &"hover")
	if is_flashing(depth) and fmod(FLASH_SECONDS - _flash, BLINK_SECONDS) < BLINK_SECONDS / 2.0:
		var lit := Rect2(1.0, row + 1.0, _width - 2.0, PITCH - 2.0)
		_outline(canvas, lit, UiColours.colour(UiColours.GOLD), &"flash")
		_outline(canvas, lit.grow(-1.0), UiColours.over(UiColours.GOLD, FramePiece.DIM_SHARE))
	# The party descends through hollow stops. Held stages have a solid centre.
	var edge: Color = UiColours.colour(UiColours.EDGE)
	canvas.draw_rect(Rect2(SPINE_X - 2, middle - 2, 5, 5), edge)
	canvas.draw_rect(Rect2(SPINE_X - 1, middle - 1, 3, 3), UiColours.colour(UiColours.FILL))
	if shown.has(&"held"):
		canvas.draw_rect(Rect2(SPINE_X - 1, middle - 1, 3, 3), UiColours.colour(UiColours.SOFT))
	var held: bool = shown.has(&"held")
	var tick: Vector2 = HELD_TICK if held else RUNG_TICK
	var across := Rect2(Vector2(SPINE_X - tick.x / 2.0, middle), tick)
	var colour: StringName = UiColours.BONE if held else UiColours.FAINT
	_paint(canvas, &"held" if held else &"rung", across, UiColours.colour(colour))
	var dangerous: bool = risk(depth) == DepthLadder.Risk.DANGEROUS
	if dangerous:
		_draw_tick(canvas, depth, row)
	if shown.has(&"guardian"):
		_draw_skull(canvas, Vector2(SKULL_X, middle - 3.0), shown.has(&"guardian_beaten"))
	if shown.has(&"target"):
		_draw_arrow(canvas, Vector2(_arrow_x(depth, dangerous), middle))


## Where the target's arrow on the row of [param depth] starts: left of its number, and of the
## number's tick when it is [param dangerous].
func _arrow_x(depth: int, dangerous: bool) -> float:
	var index: int = depth - floori(scroll.top)
	if index < 0 or index >= _numbers.size():
		return 0.0
	var before: float = _numbers[index].position.x - ARROW_GAP
	if dangerous:
		before -= TICK[0].length() + TICK_GAP
	return before - 5.0


## A dangerous stage's tick before the number of the row at [param depth], whose top is
## [param row]: bone, dim in the dim half of the frame's blink. Noted in [member drawn] as one
## box.
func _draw_tick(canvas: Control, depth: int, row: float) -> void:
	var index: int = depth - floori(scroll.top)
	if index < 0 or index >= _numbers.size():
		return
	var colour: Color = FramePiece.blinking(UiColours.BONE)
	var wide: float = TICK[0].length()
	var top: float = row + _text_y() + UiText.ASCENT - UiText.CAP_HEIGHT
	var at := Vector2(_numbers[index].position.x - TICK_GAP - wide, top)
	for y: int in TICK.size():
		if TICK[y][0] == "#":
			canvas.draw_rect(Rect2(at.x, at.y + y, wide, 1.0), colour)
	_record(canvas, &"tick", Rect2(at, Vector2(wide, TICK.size())))
	drawn_colours[&"tick"] = colour


## A 1-pixel edge round [param rect]; noted in [member drawn] as [param kind] unless that is empty.
func _outline(canvas: Control, rect: Rect2, colour: Color, kind: StringName = &"") -> void:
	if kind != &"":
		_record(canvas, kind, rect)
		drawn_colours[kind] = colour
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1.0)), colour)
	canvas.draw_rect(Rect2(rect.position.x, rect.end.y - 1.0, rect.size.x, 1.0), colour)
	canvas.draw_rect(Rect2(rect.position, Vector2(1.0, rect.size.y)), colour)
	canvas.draw_rect(Rect2(rect.end.x - 1.0, rect.position.y, 1.0, rect.size.y), colour)


## The party's diamond: gold with an edge in the panel's fill and a glint of gold's hot,
## centred on [param at] (a column of the spine).
func _draw_marker(canvas: Control, at: Vector2) -> void:
	var around: Color = UiColours.colour(UiColours.FILL)
	var gold: Color = UiColours.colour(UiColours.GOLD)
	for dy: int in range(-5, 6):
		var half: int = 5 - absi(dy)
		canvas.draw_rect(Rect2(at.x - half - 1.0, at.y + dy, half * 2.0 + 3.0, 1.0), around)
	for dy: int in range(-4, 5):
		var half: int = 4 - absi(dy)
		canvas.draw_rect(Rect2(at.x - half, at.y + dy, half * 2.0 + 1.0, 1.0), gold)
	canvas.draw_rect(Rect2(at.x - 1.0, at.y - 2.0, 1.0, 1.0), UiColours.colour(&"gold_hot"))
	drawn_colours[&"diamond"] = gold


## The target's arrow: a gold triangle pointing right, its tip toward the number.
func _draw_arrow(canvas: Control, at: Vector2) -> void:
	for column: int in 5:
		var half: int = 4 - column
		_paint(
			canvas,
			&"arrow",
			Rect2(at.x + column, at.y - half, 1.0, half * 2.0 + 1.0),
			UiColours.colour(UiColours.GOLD)
		)


## Fills [param rect] on [param canvas] in [param colour] and notes it in [member drawn].
func _paint(canvas: Control, kind: StringName, rect: Rect2, colour: Color) -> void:
	canvas.draw_rect(rect, colour)
	_record(canvas, kind, rect)
	drawn_colours[kind] = colour


## Notes in [member drawn] that a [param kind] was drawn at [param rect] on [param canvas] (one of
## the list's own layers), in the list's coordinates.
func _record(canvas: Control, kind: StringName, rect: Rect2) -> void:
	var at: Array = drawn.get(kind, [])
	at.append(Rect2(rect.position + canvas.position, rect.size))
	drawn[kind] = at


## A crenellated gate across the route. The windows go dark when the party wins.
func _draw_keep(canvas: Control, row: float, beaten: bool) -> void:
	var stone: Color = UiColours.colour(UiColours.MID)
	var edge: Color = UiColours.colour(UiColours.EDGE)
	var light: Color = edge if beaten else UiColours.colour(UiColours.FAINT)
	canvas.draw_rect(Rect2(SPINE_X + 1, row + 2, _width - SPINE_X - 3, 16), stone)
	canvas.draw_rect(Rect2(SPINE_X, row + 17, _width - SPINE_X - 2, 1), edge)
	for i: int in 3:
		var x: float = _width - 12 - i * 10
		var top: float = row - (14 if i == 1 else 6)
		canvas.draw_rect(Rect2(x, top, 8, row + 2 - top), stone)
		for tooth: int in 3:
			canvas.draw_rect(Rect2(x + tooth * 3, top - 2, 2, 2), stone)
		canvas.draw_rect(Rect2(x + 3, top + 2, 2, 3), light)


## A guardian's skull at [param at] (its top-left), dim when beaten.
func _draw_skull(canvas: Control, at: Vector2, beaten: bool) -> void:
	var bone: Color = UiColours.colour(UiColours.FAINT if beaten else UiColours.BONE)
	_record(canvas, &"skull", Rect2(at, Vector2(SKULL[0].length(), SKULL.size())))
	for y: int in SKULL.size():
		for x: int in SKULL[y].length():
			if SKULL[y][x] == "#":
				canvas.draw_rect(Rect2(at.x + x, at.y + y, 1.0, 1.0), bone)


## The width every area's guardian's name needs beside its stage, at most [constant MAX_WIDTH].
func _widest() -> float:
	var longest: float = 0.0
	for id: StringName in Content.area_ids():
		var guardian: MonsterDef = Content.monster(Content.area(id).guardian)
		if guardian != null:
			longest = maxf(longest, FrameInk.of(guardian.display_name))
	return minf(NAME_X + longest + NAME_PAD, MAX_WIDTH)


## The guardian's name on the row at [param depth] as shown: its label's text, already cut, while
## the row is on show and labelled; cut here otherwise.
func _shown_name(depth: int) -> String:
	var named: String = ladder.guardian_name(depth)
	var i: int = depth - floori(scroll.top)
	if i >= 0 and i < _names.size() and _whole_names[i] == named:
		return _names[i].text
	return _cut(named)


## [param named] as it fits between the skull and the list's right padding: whole, or cut short
## and ended with [constant CUT]. Worked out only as a row's guardian changes.
func _cut(named: String) -> String:
	var room: float = _width - NAME_PAD - NAME_X
	if FrameInk.of(named) <= room:
		return named
	var kept: String = named
	while not kept.is_empty() and UiText.width(kept.strip_edges() + CUT) - UiText.SPACING > room:
		kept = kept.left(-1)
	return kept.strip_edges() + CUT
