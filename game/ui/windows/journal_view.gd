class_name JournalView
extends WindowContent
## The journal's entries on the UI layer: the content of the Journal window ([kbd]J[/kbd]). It
## lists every entry the [Journal] keeps, newest first, each a row of one sentence: a small icon
## at its left in the colour of the class it names ([method Journal.name_of]), else of its tone
## ([method Journal.tone_of]: gold for a gain, [code]soft[/code] for a loss or a miss); the
## sentence plain, [code]bone[/code] or [code]soft[/code] when that is its tone; when it happened
## in [code]faint[/code] at the right. A hairline parts two entries.
##
## The list is one width whatever it says: a sentence longer than its column goes on to further
## lines, [constant ROW_PITCH] apart, its time level with the first. So every line of text stands a
## whole number of [constant ROW_PITCH] from the first, and the scrolling below counts in lines.
##
## The lines kept from before the game was opened ([method Journal.older_from]) are a step dimmer
## ([constant DIMMER]), under a thin rule that says [constant EARLIER] when there are newer ones.
##
## An open book welcomes the first entry. The list grows up to the room above the button
## bar, then the mouse wheel scrolls through all [constant Journal.CAPACITY]. While it scrolls it
## is a whole number of lines tall, the most that fit, and each turn of the wheel moves it
## [constant WHEEL_ROWS] lines on to a line's top, so no line is cut at either edge; its bar drags
## freely. Scrolled away from its top it holds still: a new entry goes in above and the lines on
## screen stay where they are; at its top a new entry shows. It only reads the journal, which
## writes its entries in the order the events happened however many arrive in a frame, and words
## its rows only when the journal has written. The rows scroll in [member scroll].

## The marker's column, the marker in it at the left; the marker's size.
const MARK_WIDTH: int = 14
const MARK_SIZE: Vector2 = Vector2(9, 9)
## The least width of the time's column, its time at the right, which leaves a gap after the
## sentence; wider, for a late hour, by the widest time showing and [constant TIME_GAP], which
## the sentence's column gives up. The width of the sentence's column beside the least.
const TIME_WIDTH: int = 44
const TIME_GAP: int = 6
const TEXT_WIDTH: int = 304
## UI pixels the scroll bar takes beside the rows when it shows.
const SCROLL_ROOM: int = 12
## UI pixels above and below each hairline.
const RULE_GAP: int = 1
## UI pixels from one line's top to the next, in a row or from the last of one to the first of the
## next: a line, a gap, the hairline and a gap.
const ROW_PITCH: int = UiText.LINE_HEIGHT + 2 * RULE_GAP + 1
const LINE_GAP: int = ROW_PITCH - UiText.LINE_HEIGHT
## Lines a turn of the mouse wheel moves the list.
const WHEEL_ROWS: int = 3
## The word over the lines kept from before the game was opened, and the height of the row it is on,
## which leaves every row after it a whole number of [constant ROW_PITCH] from the first.
const EARLIER: String = "Earlier"
const EARLIER_HEIGHT: int = ROW_PITCH + 1
const EMPTY: String = "Your party's story begins with its first adventure."
## The colour a step dimmer than each a line has, which a kept line takes. A time is already in the
## quietest.
const DIMMER: Dictionary[StringName, StringName] = {
	UiColours.GOLD: &"gold_dim",
	UiColours.BONE: UiColours.SOFT,
	UiColours.SOFT: UiColours.FAINT,
}
const Landscape = preload("res://game/ui/windows/hero_landscape.gd")

## The rows' scrolling view, the content's one child.
var scroll: ScrollContainer
## What parts the kept lines from this session's, seen when both are there: a thin rule and, on it,
## [member earlier_word].
var earlier := HBoxContainer.new()
var earlier_word: Label = UiText.label(EARLIER, UiColours.FAINT)
## How many times a sentence has been measured to break it into lines, for tests.
var measured: int = 0

var _journal: Journal
var _lines: VBoxContainer
var _rows: Array[HBoxContainer] = []
var _rules: Array[ColorRect] = []
var _markers: Array[StoryIcon] = []
var _times: Array[Label] = []
var _sentences: Array[Label] = []
## How many lines of text stand over each row shown and, last, how many there are in all.
var _lines_over: PackedInt32Array = [0]
## Each listed sentence as its column shows it, broken into lines: measuring text is slow, and a
## line written only moves the others down. Emptied when the column's width changes.
var _broken: Dictionary[String, String] = {}
var _cover := Control.new()
var _empty: Label
## True when the journal has written since the rows were last shown.
var _dirty: bool = true
## The row [member earlier] stands before, while it shows.
var _earlier_at: int = 0
## The journal's [member Journal.fresh] when the rows were last shown.
var _fresh_shown: int = 0
## Where the list is being scrolled to while its bar still has its old length; -1 for nowhere.
var _held_at: int = -1
## Lines the wheel has turned that the list has not moved yet, less than one either way: a
## touchpad sends many small parts of a turn.
var _wheel_rows: float = 0.0


class StoryIcon:
	extends Control
	const FLAG: Array[String] = [
		".#####...",
		".######..",
		".########",
		".###.###.",
		".#...##..",
		".#.......",
		".#.......",
		".#.......",
		"###......"
	]
	const SHIELD: Array[String] = [
		"....#....",
		"..#####..",
		"#########",
		"#...#...#",
		"#...#...#",
		".#..#..#.",
		"..#.#.#..",
		"...###...",
		"....#...."
	]
	const HEART: Array[String] = [
		".###..##.",
		"####.####",
		"###.#####",
		"####..###",
		".###.###.",
		"..#.###..",
		"...###...",
		"....#...."
	]
	const STAR: Array[String] = [
		"....#....",
		".#..#....",
		"...###...",
		"..##.##..",
		"###...###",
		"..##.##..",
		"...###...",
		"....#..#.",
		"....#...."
	]
	var color: Color
	var _shape: Array[String] = []

	## Shows the icon of a line of [param tone] that names [param named]; an [param older]
	## line's is a step dimmer, but for a class's, which is always in its colour.
	func tell(tone: StringName, named: Journal.Named, older: bool) -> void:
		var tint: StringName = DIMMER.get(tone, tone) if older else tone
		var ink: Color = UiColours.colour(named.tint if named != null else tint)
		var shape: Array[String] = FLAG
		if named != null:
			shape = SHIELD
		elif tone == UiColours.GOLD:
			shape = STAR
		elif tone == UiColours.SOFT:
			shape = HEART
		if color != ink or _shape != shape:
			color = ink
			_shape = shape
			queue_redraw()

	func _draw() -> void:
		for y: int in _shape.size():
			for x: int in _shape[y].length():
				if _shape[y][x] == "#":
					draw_rect(Rect2(x, y, 1, 1), color)


func _init() -> void:
	name = "JournalView"
	closes_away = false
	add_theme_constant_override(&"separation", 0)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)
	_lines = VBoxContainer.new()
	_lines.name = "Lines"
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override(&"separation", RULE_GAP)
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_lines)
	_cover.custom_minimum_size.y = 44
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_child(_cover)
	var scene := Landscape.new(UiColours.GOLD, 2)
	scene.show_behind_parent = true
	_cover.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.draw.connect(_book)
	_empty = UiText.label(EMPTY, UiColours.SOFT)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lines.add_child(_empty)
	for i: int in Journal.CAPACITY:
		_add_row(i)
	_make_earlier()
	_lines.add_child(earlier)
	var wide: int = MARK_WIDTH + TEXT_WIDTH + TIME_WIDTH + SCROLL_ROOM
	scroll.custom_minimum_size = Vector2(wide, UiText.LINE_HEIGHT)
	_lines.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	scroll.gui_input.connect(_on_wheel)
	scroll.get_v_scroll_bar().gui_input.connect(_on_wheel)
	scroll.get_v_scroll_bar().changed.connect(_on_bar_changed)


## Call once: the view shows [param journal]'s entries.
func setup(journal: Journal) -> void:
	_journal = journal
	journal.written.connect(func() -> void: _dirty = true)
	_dirty = true
	refresh()


## Brings the rows up to date with the journal, as [method refresh] does, while the window is
## open: a closed one waits, and catches up on the frame it opens. Called every frame by [UiRoot].
func advance(_delta: float) -> void:
	_held_at = -1
	if _dirty and is_visible_in_tree():
		refresh()


## Brings the rows up to date with the journal if it has written since; tests call it.
func refresh() -> void:
	if not _dirty or _journal == null:
		return
	_dirty = false
	var kept: int = _journal.count()
	var older: int = _journal.older_from()
	var at: int = scroll.scroll_vertical
	var held: int = _row_at(at)
	var under: float = at - _top_of(held)
	earlier.visible = older > 0 and older < kept
	if earlier.visible:
		_earlier_at = older
		_place_earlier(_rules[older].get_index())
	_empty.visible = kept == 0
	_cover.visible = kept == 0
	for i: int in _rows.size():
		var has: bool = i < kept
		_rows[i].visible = has
		_rules[i].visible = has and i > 0 and not (earlier.visible and i == older)
		if has:
			_show_entry(i)
	_widen_times(kept)
	_word_sentences(kept)
	var written: int = maxi(_journal.fresh - _fresh_shown, 0)
	_fresh_shown = _journal.fresh
	if at > 0 and written > 0:
		_scroll_to(int(_top_of(held + written) + under))


## Where the top of row [param index] stands in the list, as it is shown now; past the last row,
## where the next would.
func _top_of(index: int) -> float:
	var after_word: bool = earlier.visible and index >= _earlier_at
	var over: int = _lines_over[mini(index, _lines_over.size() - 1)]
	return float((over + int(after_word)) * ROW_PITCH)


## The first row any of whose text shows with the list scrolled to [param at].
func _row_at(at: int) -> int:
	var last: int = _lines_over.size() - 2
	var row_index: int = 0
	while row_index < last and _top_of(row_index) + _height_of(row_index) <= at:
		row_index += 1
	return row_index


## How tall row [param index]'s text is, from its first line's top to its last line's foot.
func _height_of(index: int) -> int:
	var lines: int = _lines_over[index + 1] - _lines_over[index]
	return lines * ROW_PITCH - LINE_GAP


## Scrolls to [param place], or as near as the rows shown let it. The bar learns of rows just added
## only as the list is laid out, and until then may stop at its old end: the place is held for it
## ([method _on_bar_changed]) until the next frame.
func _scroll_to(place: int) -> void:
	_held_at = place
	scroll.scroll_vertical = place


func _on_bar_changed() -> void:
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	if _held_at >= 0 and bar.value < _held_at and bar.max_value - bar.page >= _held_at:
		scroll.scroll_vertical = _held_at


## Every entry listed, top to bottom, as the journal writes them ("12:04  Mage reached level 4").
func shown_lines() -> Array[String]:
	var shown: Array[String] = []
	for i: int in _rows.size():
		if _rows[i].visible:
			shown.append("%s  %s" % [_times[i].text, _sentences[i].text.replace("\n", " ")])
	return shown


## The row of the entry at [param index] (0 is the newest), its marker, its sentence, its time
## and the hairline over it; and the line shown while there is none. For tests to read.
func row(index: int) -> Control:
	return _rows[index]


func marker(index: int) -> StoryIcon:
	return _markers[index]


func sentence_label(index: int) -> Label:
	return _sentences[index]


func time_label(index: int) -> Label:
	return _times[index]


func rule_above(index: int) -> ColorRect:
	return _rules[index]


func empty_label() -> Label:
	return _empty


func _shown() -> void:
	_fit()


## Shows row [param index] as the journal's entry has it, all but its sentence's words
## ([method _word_sentences]), setting only what changed.
func _show_entry(index: int) -> void:
	var tone: StringName = _journal.tone_of(index)
	var named: Journal.Named = _journal.name_of(index)
	var older: bool = index >= _journal.older_from()
	_markers[index].tell(tone, named, older)
	var ink: StringName = UiColours.SOFT if tone == UiColours.SOFT else UiColours.BONE
	WindowText.set_colour(_sentences[index], DIMMER[ink] if older else ink)
	WindowText.set_text(_times[index], _journal.time_of(index))


## Makes the time's column as wide as the widest of the [param kept] times needs, and a gap, so no
## sentence runs into its time, and the sentence's column what that leaves of the row.
func _widen_times(kept: int) -> void:
	var widest: float = TIME_WIDTH
	for i: int in kept:
		widest = maxf(widest, WindowText.ink(_times[i]) + TIME_GAP)
	if _times[0].custom_minimum_size.x == widest:
		return
	_broken.clear()
	for i: int in _rows.size():
		_times[i].custom_minimum_size.x = widest
		_sentences[i].custom_minimum_size.x = TEXT_WIDTH + TIME_WIDTH - widest


## Words the [param kept] sentences, each broken into lines its column holds, and counts them:
## only one not listed before is measured, and one no longer listed is forgotten.
func _word_sentences(kept: int) -> void:
	# A label is as wide as its line and the spacing after its last letter.
	var room: float = _sentences[0].custom_minimum_size.x - UiText.SPACING
	var listed: Dictionary[String, String] = {}
	_lines_over.resize(kept + 1)
	for i: int in kept:
		var sentence: String = _journal.sentence_of(i)
		var words: String = _broken.get(sentence, "")
		if words.is_empty():
			measured += 1
			words = sentence
			if UiText.width(sentence) > room + UiText.SPACING:
				words = "\n".join(WindowText.wrap(sentence, room))
		listed[sentence] = words
		if _sentences[i].text != words:
			# Not by set_text, which measures the text for a size: the row gives the label its own.
			_sentences[i].text = words
			WindowText.changes += 1
		_lines_over[i + 1] = _lines_over[i] + words.count("\n") + 1
	_broken = listed


## As tall as the rows, up to the room above the button bar; where they need more, as many
## whole lines as fit in it.
func _fit() -> void:
	var tall: float = _lines.get_combined_minimum_size().y
	var room: float = _room_for(scroll)
	if tall > room:
		var lines: int = maxi(floori((room + LINE_GAP) / ROW_PITCH), 1)
		tall = lines * ROW_PITCH - LINE_GAP
	_fit_scroll(scroll, tall)


## Paints the open book over a journal with no line in it yet.
func _book() -> void:
	var mid: float = floorf(_cover.size.x / 2)
	var light: Color = UiColours.colour(UiColours.GOLD)
	var page: Color = UiColours.colour(UiColours.BONE)
	var line: Color = UiColours.colour(UiColours.FAINT)
	var dark: Color = UiColours.colour(UiColours.FILL)
	for side: int in [-1, 1]:
		_cover.draw_set_transform(Vector2(mid, 26), 0, Vector2(side * 2, 2))
		_cover.draw_rect(Rect2(0, -4, 11, 10), dark)
		_cover.draw_rect(Rect2(0, -3, 10, 8), light)
		_cover.draw_rect(Rect2(0, -4, 9, 8), page)
		_cover.draw_rect(Rect2(1, -5, 6, 8), page)
		_cover.draw_rect(Rect2(0, -4, 1, 8), line)
		for y: int in [-3, -1, 1]:
			_cover.draw_rect(Rect2(2, y, 5 if y < 0 else 3, 1), line)
	_cover.draw_set_transform(Vector2.ZERO)
	_cover.draw_rect(Rect2(mid + 8, 28, 4, 10), light)
	_cover.draw_rect(Rect2(mid - 1, 4, 2, 8), light)
	_cover.draw_rect(Rect2(mid - 4, 7, 8, 2), light)


## Takes a turn of the mouse wheel over the rows or their bar: [constant WHEEL_ROWS] lines on,
## from the line at the top edge, to a line's top, within the list's ends. A part of a turn (its
## event's [member InputEventMouseButton.factor]) adds up, and the list moves once it makes a line.
func _on_wheel(event: InputEvent) -> void:
	var turn: InputEventMouseButton = event as InputEventMouseButton
	if turn == null or not turn.pressed:
		return
	var way: int = 0
	match turn.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			way = -1
		MOUSE_BUTTON_WHEEL_DOWN:
			way = 1
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	var end: int = int(bar.max_value - bar.page)
	if way == 0 or end <= 0:
		return
	scroll.accept_event()
	if signf(_wheel_rows) == -way:
		_wheel_rows = 0.0
	var part: float = turn.factor if turn.factor > 0.0 else 1.0
	_wheel_rows += way * part * WHEEL_ROWS
	var rows: int = int(_wheel_rows)
	if rows == 0:
		return
	_wheel_rows -= rows
	var at: int = scroll.scroll_vertical
	var from: int = at / ROW_PITCH if way > 0 else ceili(float(at) / ROW_PITCH)
	scroll.scroll_vertical = clampi((from + rows) * ROW_PITCH, 0, end)


## Moves [member earlier] to stand just before the child of the list now at [param at].
func _place_earlier(at: int) -> void:
	# Taken from above, it leaves every child after it one place up.
	var to: int = at - 1 if earlier.get_index() < at else at
	if earlier.get_index() != to:
		_lines.move_child(earlier, to)


## The word over the kept lines, in the sentences' column, with a rule to each side of it.
func _make_earlier() -> void:
	earlier.name = "Earlier"
	earlier.visible = false
	earlier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	earlier.custom_minimum_size.y = EARLIER_HEIGHT
	earlier.add_theme_constant_override(&"separation", 4)
	for wide: int in [MARK_WIDTH - 4, 0]:
		var rule := ColorRect.new()
		rule.color = UiColours.colour(UiColours.FAINT)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rule.custom_minimum_size = Vector2(wide, 1)
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if wide == 0:
			rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			earlier.add_child(earlier_word)
		earlier.add_child(rule)


func _add_row(index: int) -> void:
	var rule := ColorRect.new()
	rule.name = "Rule%d" % index
	rule.color = UiColours.colour(UiColours.EDGE)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	rule.visible = false
	_lines.add_child(rule)
	_rules.append(rule)
	var line_row := HBoxContainer.new()
	line_row.name = "Line%d" % index
	line_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_row.add_theme_constant_override(&"separation", 0)
	line_row.visible = false
	_lines.add_child(line_row)
	_rows.append(line_row)
	var column := Control.new()
	column.name = "Mark"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size = Vector2(MARK_WIDTH, UiText.LINE_HEIGHT)
	line_row.add_child(column)
	var mark := StoryIcon.new()
	mark.name = "Marker"
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.size = MARK_SIZE
	mark.position = Vector2(0.0, floorf((UiText.LINE_HEIGHT - MARK_SIZE.y) / 2.0))
	column.add_child(mark)
	_markers.append(mark)
	var sentence: Label = UiText.label("", UiColours.BONE)
	sentence.name = "Sentence"
	sentence.custom_minimum_size.x = TEXT_WIDTH
	sentence.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sentence.add_theme_constant_override(&"line_spacing", LINE_GAP)
	line_row.add_child(sentence)
	_sentences.append(sentence)
	var time: Label = UiText.label("", UiColours.FAINT)
	time.name = "Time"
	time.custom_minimum_size.x = TIME_WIDTH
	time.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line_row.add_child(time)
	_times.append(time)
