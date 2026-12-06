class_name JournalView
extends WindowContent
## The journal's lines on the UI layer: the content of the Journal window
## ([kbd]J[/kbd]). It lists every line the [Journal] keeps, newest first, the time in
## [code]soft[/code] then the sentence in the colour the journal gives it (gold for a gain,
## [code]soft[/code] for a loss or a miss), the first hero class it names in that class's
## colour, drawn over the same letters; at least
## [constant SHOWN_LINES] show at once and the mouse wheel scrolls through all
## [constant Journal.CAPACITY]. It only reads the journal, which writes its lines in the order the
## events happened however many arrive in a frame. The lines scroll in [member scroll].

## Lines in view at once.
const SHOWN_LINES: int = 20
## UI pixels between two lines; the time's column; the sentence's column.
const LINE_GAP: int = 0
const TIME_WIDTH: int = 52
const TEXT_WIDTH: int = 310
const EMPTY: String = "Nothing yet: the party's deeds will be written here"

## The lines' scrolling view, the content's one child.
var scroll: ScrollContainer

var _journal: Journal
var _rows: Array[HBoxContainer] = []
var _times: Array[Label] = []
var _sentences: Array[Label] = []
## Each line's hero's name, over the sentence's own letters; hidden on a line that names none.
var _names: Array[Label] = []
var _empty: Label
## True when the journal has written since the lines were last shown.
var _dirty: bool = true


func _init() -> void:
	name = "JournalView"
	closes_away = false
	add_theme_constant_override(&"separation", 0)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)
	var lines := VBoxContainer.new()
	lines.name = "Lines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override(&"separation", LINE_GAP)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lines)
	_empty = UiText.label(EMPTY, UiColours.FAINT)
	lines.add_child(_empty)
	for i: int in Journal.CAPACITY:
		var line_row := HBoxContainer.new()
		line_row.name = "Line%d" % i
		line_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line_row.add_theme_constant_override(&"separation", 0)
		line_row.visible = false
		lines.add_child(line_row)
		var time: Label = UiText.label("", UiColours.SOFT)
		time.custom_minimum_size.x = TIME_WIDTH
		line_row.add_child(time)
		var sentence: Label = UiText.label("", UiColours.BONE)
		sentence.custom_minimum_size.x = TEXT_WIDTH
		line_row.add_child(sentence)
		var hero_name: Label = WindowText.label("HeroName", "", UiColours.BONE)
		hero_name.visible = false
		sentence.add_child(hero_name)
		_names.append(hero_name)
		_rows.append(line_row)
		_times.append(time)
		_sentences.append(sentence)
	var tall: int = SHOWN_LINES * UiText.LINE_HEIGHT + (SHOWN_LINES - 1) * LINE_GAP
	scroll.custom_minimum_size = Vector2(TIME_WIDTH + TEXT_WIDTH + 12, tall)


## Call once: the view shows [param journal]'s lines.
func setup(journal: Journal) -> void:
	_journal = journal
	journal.written.connect(func() -> void: _dirty = true)
	_dirty = true
	refresh()


## Brings the list up to date with the journal, as [method refresh] does. Called every frame by
## [UiRoot].
func advance(_delta: float) -> void:
	refresh()


## Brings the list up to date with the journal if it has written since; tests call it.
func refresh() -> void:
	if not _dirty or _journal == null:
		return
	_dirty = false
	var all: Array[String] = _journal.lines()
	var tones: Array[StringName] = _journal.tones()
	_empty.visible = all.is_empty()
	for i: int in _rows.size():
		var has: bool = i < all.size()
		_rows[i].visible = has
		if has:
			_times[i].text = all[i].get_slice("  ", 0)
			_sentences[i].text = all[i].substr(_times[i].text.length() + 2)
			WindowText.set_colour(_sentences[i], tones[i])
			_pick_out_name(_names[i], _sentences[i].text)


## The colour of the sentence at [param index] (0 is the newest), and the label of the hero's
## name over it, for tests to read.
func sentence_colour(index: int) -> Color:
	return _sentences[index].get_theme_color(&"font_color")


func name_label(index: int) -> Label:
	return _names[index]


## Puts [param over] on the first hero class [param text] names, in that class's colour; hidden
## for a line that names none.
func _pick_out_name(over: Label, text: String) -> void:
	var found: Array = ClassTint.named_in(text)
	over.visible = not found.is_empty()
	if found.is_empty():
		return
	var at: int = found[0]
	var named: String = found[1]
	var tint: StringName = found[2]
	WindowText.set_text(over, named)
	WindowText.set_colour(over, tint)
	over.position = Vector2(UiText.width(text.left(at)), 0.0)


## Every line listed, top to bottom, as the journal writes them ("12:04  Mage reached level 4").
func shown_lines() -> Array[String]:
	var shown: Array[String] = []
	for i: int in _rows.size():
		if _rows[i].visible:
			shown.append("%s  %s" % [_times[i].text, _sentences[i].text])
	return shown


## The row of the line at [param index] (0 is the newest), for tests to measure.
func row(index: int) -> Control:
	return _rows[index]
