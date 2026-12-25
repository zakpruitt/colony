class_name HelpPanel
extends WindowContent
## Help: what the game is about in a few lines, and every key it answers to, with what each
## does. "The idea" and "Keys" are headings in bold [code]soft[/code] with a hairline after; the
## idea is a line a topic, its topic in bold [code]soft[/code] in a column as wide as the widest
## and one plain [code]bone[/code] sentence after it; each key stands in a key cap as a
## button's does ([method UiButton.paint_cap]) with what it does after it in plain
## [code]bone[/code], two columns of rows a button's height less four, each column's caps as wide
## as its widest; the closing line is [code]soft[/code]. It is the content of the Help window
## ([kbd]H[/kbd], its button on the button bar); it never pauses the game and can be open beside
## any other window. It is whole at 960x540; past the room above the button bar it scrolls.
##
## The keys list is built from [KeyBook], the one table of keys, so it can be checked against
## what the input code handles.

## What the game is about, a short sentence a topic, and each topic's word before it, in order.
const IDEA: Array[String] = [
	"Explores on its own, even while the game is closed. Skills you pick unlock quests.",
	"A stage held a while turns stable; a wipe returns to the last safe stage.",
	"Gold buys upgrades, every fifth rank a milestone; new areas open works to build.",
	"Recruit in the Camp's Heroes tab, and choose who's Going down. Skills rank up with use.",
	"Each hero has four abilities; points learn them, then their augments.",
]
const TOPICS: Array[String] = ["Party", "Stages", "Camp", "Heroes", "Abilities"]
const TITLE: String = "Help"
const FOOTER: String = (
	"Click a hero for its stats and talents, and to pick its skill and looks."
	+ " Point at anything for a hint."
)
## The least width of a key's column (wider to hold the widest cap and a gap after it) and the
## width of what it does, in UI pixels; the gap between the two halves.
## Every text in [method KeyBook.entries] fits [constant DOES_WIDTH] on one line (a test checks it).
const SHORTCUT_WIDTH: int = 34
const DOES_WIDTH: int = 180
const HALVES_GAP: int = 16
## A key row's height.
const ROW_HEIGHT: int = UiTheme.BUTTON_HEIGHT - 4
## A key's cap round its letters: its height, the edge two pixels thick below.
const CAP_HEIGHT: int = UiText.LINE_HEIGHT + 2
## UI pixels between parts, and between a topic of the idea and its sentence.
const PART_GAP: int = 1
const TOPIC_GAP: int = 8

## The panel's one child, which scrolls past the room above the button bar.
var scroll: ScrollContainer
## What the last draw painted: each key's cap in the key list's pixels, its key, and its letter's
## colour, in the list's order. Tests read them.
var caps_drawn: Array[Rect2] = []
var keys_drawn: Array[String] = []
var key_colours: Array[Color] = []
## Each cap's face and where its letters ink, in the key list's pixels, as the last draw painted
## them.
var faces_drawn: Array[Rect2] = []
var letters_drawn: Array[Rect2] = []
## Each key's row and what it does; the idea's sentences and their topics; the closing line.
var key_rows: Array[Control] = []
var does_labels: Array[Label] = []
var idea_labels: Array[Label] = []
var topic_labels: Array[Label] = []
var footer_label: Label

## Every line shown, top to bottom, as [method lines] gives them.
var _lines: Array[String] = []
var _body: VBoxContainer
## The key list, which draws every cap; each key's cap cell, its key and how wide it inks.
var _grid: HBoxContainer
var _cells: Array[Control] = []
var _keys: Array[String] = []
var _inks: Array[float] = []
var _headings: Array[Label] = []
var _rules: Array[ColorRect] = []


func _init() -> void:
	name = "HelpPanel"
	closes_away = false
	add_theme_constant_override(&"separation", 0)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# One pixel between parts: with the idea a line a topic, help is whole at 960x540 only so.
	_body.add_theme_constant_override(&"separation", 1)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	_lines.append(TITLE)
	_heading("The idea")
	var idea := VBoxContainer.new()  # its lines a line apart, so help is whole at 960x540
	idea.name = "Idea"
	idea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	idea.add_theme_constant_override(&"separation", 0)
	_body.add_child(idea)
	var topic_wide: float = 0.0
	for topic: String in TOPICS:
		topic_wide = maxf(topic_wide, UiText.width(topic, true))
	for i: int in IDEA.size():
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", TOPIC_GAP)
		idea.add_child(row)
		var topic: Label = UiText.label(TOPICS[i], UiColours.SOFT, true)
		topic.custom_minimum_size.x = topic_wide
		row.add_child(topic)
		topic_labels.append(topic)
		var said: Label = UiText.label(IDEA[i], UiColours.BONE)
		row.add_child(said)
		idea_labels.append(said)
		_lines.append("%s  %s" % [TOPICS[i], IDEA[i]])
	_gap()
	_heading("Keys")
	_build_keys()
	_gap()
	footer_label = UiText.label(FOOTER, UiColours.SOFT)
	_body.add_child(footer_label)
	_lines.append(FOOTER)
	_body.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)


## Every line the panel shows, top to bottom: the title, "The idea" and its lines as "<topic>
## <sentence>", "Keys" and one line per key as "<key>  <what it does>", then the footer.
func lines() -> Array[String]:
	return _lines.duplicate()


## The cap of key [param index] in the list's order, in the key list's pixels.
func cap_rect(index: int) -> Rect2:
	var cell: Control = _cells[index]
	var at: Vector2 = cell.global_position - _grid.global_position
	var top: float = floorf((ROW_HEIGHT - CAP_HEIGHT) / 2.0)
	var wide: float = _inks[index] + 2.0 * (UiButton.CAP_PAD + 1)
	return Rect2(at + Vector2(0.0, top), Vector2(wide, CAP_HEIGHT))


## How many keys the panel lists.
func key_count() -> int:
	return _keys.size()


## The heading reading [param text], or null.
func heading(text: String) -> Label:
	for made: Label in _headings:
		if made.text == text:
			return made
	return null


## The hairline after heading [param label], or null.
func rule_after(label: Label) -> ColorRect:
	var at: int = _headings.find(label)
	return _rules[at] if at >= 0 else null


func _shown() -> void:
	_fit()


## As tall as what it says, up to the room above the button bar.
func _fit() -> void:
	_fit_scroll(scroll, _body.get_combined_minimum_size().y)


## Paints every key's cap on the key list: [code]mid[/code] in an [code]edge[/code] border two
## pixels thick below, the key in [code]soft[/code]; and records them.
func _draw_caps() -> void:
	caps_drawn.clear()
	keys_drawn.clear()
	key_colours.clear()
	faces_drawn.clear()
	letters_drawn.clear()
	var letter: Color = UiColours.colour(UiColours.SOFT)
	var colours := PackedColorArray(
		[UiColours.colour(UiColours.EDGE), UiColours.colour(UiColours.MID), letter]
	)
	for index: int in _keys.size():
		var cap: Rect2 = cap_rect(index)
		faces_drawn.append(UiButton.paint_cap(_grid, cap, UiButton.CAP_PAD, _keys[index], colours))
		caps_drawn.append(cap)
		letters_drawn.append(_letters_in(cap, _inks[index]))
		keys_drawn.append(_keys[index])
		key_colours.append(letter)


## Where [method UiButton.paint_cap] inks a key [param ink] pixels wide in [param cap]: from its
## pad, capitals [constant UiText.CAP_HEIGHT] tall over the baseline three pixels above the cap's
## foot.
static func _letters_in(cap: Rect2, ink: float) -> Rect2:
	var baseline: Vector2 = cap.position + Vector2(UiButton.CAP_PAD + 1, cap.size.y - 3)
	return Rect2(baseline.x, baseline.y - UiText.CAP_HEIGHT, ink, UiText.CAP_HEIGHT)


## Keep the public rows in KeyBook order even though related actions stand together.
func _build_keys() -> void:
	_grid = HBoxContainer.new()
	_grid.name = "Keys"
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override(&"separation", HALVES_GAP)
	_grid.draw.connect(_draw_caps)
	_grid.sort_children.connect(_grid.queue_redraw)
	_body.add_child(_grid)
	var groups: Array[Array] = [[], [], [], []]
	var sections: Dictionary[String, int] = {}
	for action: StringName in [&"zoom", &"sound", &"full_screen", &"clock"]:
		sections[KeyBook.label(action)] = 1
	for action: StringName in [&"target", &"auto", &"stage_list", &"goals"]:
		sections[KeyBook.label(action)] = 2
	for action: StringName in [
		&"shop", &"auto_buy", &"buy", &"paragon", &"tabs", &"next_hero", &"close_hero"
	]:
		sections[KeyBook.label(action)] = 3
	for entry: Array in KeyBook.entries():
		var key: String = str(entry[0])
		var section: int = sections.get(key, 0)
		groups[section].append(key_rows.size())
		_keys.append(key)
		_inks.append(maxf(UiText.width(key) - UiText.SPACING, 0.0))
		_lines.append("%s  %s" % [key, entry[1]])
		var row: Control = _key_row(entry)
		key_rows.append(row)
		_cells.append(row.get_child(0) as Control)
		does_labels.append(row.get_child(1) as Label)
	_column("Windows", groups[0], "Display and sound", groups[1])
	_column("Expedition", groups[2], "Camp and heroes", groups[3])


func _column(first: String, upper: Array, second: String, lower: Array) -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 0)
	column.sort_children.connect(_grid.queue_redraw)
	_grid.add_child(column)
	var wide: float = SHORTCUT_WIDTH
	for i: int in upper + lower:
		wide = maxf(wide, _inks[i] + 2 * (UiButton.CAP_PAD + 1) + UiButton.CAP_GAP)
	for title: String in [first, second]:
		var heading_label: Label = UiText.label(title, UiColours.SOFT, true)
		column.add_child(heading_label)
		heading_label.draw.connect(_section_rule.bind(heading_label))
		for i: int in upper if title == first else lower:
			_cells[i].custom_minimum_size.x = wide
			column.add_child(key_rows[i])


func _section_rule(label: Label) -> void:
	var start: float = FrameInk.of(label.text, true) + 6
	label.draw_rect(Rect2(start, 6, label.size.x - start, 1), UiColours.colour(UiColours.EDGE))


func _heading(text: String) -> void:
	var made: Label = UiText.label(text, UiColours.SOFT, true)
	_body.add_child(made)
	_headings.append(made)
	_lines.append(text)
	var rule := ColorRect.new()
	rule.color = UiColours.colour(UiColours.EDGE)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	_body.add_child(rule)
	_rules.append(rule)


func _gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = PART_GAP
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(gap)


## A row of the key list: a cell its cap is painted in, then what the key does.
func _key_row(entry: Array) -> Control:
	var made := HBoxContainer.new()
	made.name = "Key_%s" % str(entry[0])
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"separation", 0)
	made.custom_minimum_size.y = ROW_HEIGHT
	var cell := Control.new()
	cell.name = "Cap"
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.custom_minimum_size = Vector2(SHORTCUT_WIDTH, ROW_HEIGHT)
	made.add_child(cell)
	var does: Label = UiText.label(str(entry[1]), UiColours.BONE)
	does.custom_minimum_size.x = DOES_WIDTH
	does.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.add_child(does)
	return made
