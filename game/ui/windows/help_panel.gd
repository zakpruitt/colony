class_name HelpPanel
extends WindowContent
## Help: what the game is about in a few lines, and every key it answers to, with what each
## does, in two columns, each key in a key cap as a button's is. It is the content of the
## Help window ([kbd]H[/kbd], its button on the button bar); it never pauses the game
## and can be open beside any other window.
##
## The keys list is built from [KeyBook], the one table of keys, so it can be checked against
## what the input code handles.

## What the game is about, one short line each.
const IDEA: Array[String] = [
	"Your party explores on its own, even while the game is closed; skills unlock quests.",
	"A stable (safe) stage leads on; a wipe goes back to the last safe stage.",
	(
		"Gold buys Camp upgrades (fifth ranks: milestones); recruit in its Heroes tab,"
		+ " set who's Going down."
	),
	"Every hero has four abilities; points learn them, then each one's five augments.",
]
const TITLE: String = "Help"
const FOOTER: String = "Click a hero for details. Point at anything for a hint."
## The width of a key's column and of what it does, in UI pixels; the gap between the two halves.
## Every text in [method KeyBook.entries] fits [constant DOES_WIDTH] on one line (a test checks it).
const SHORTCUT_WIDTH: int = 50
const DOES_WIDTH: int = 196
const HALVES_GAP: int = 16
## A key's cap round its letters: the space inside its edge either side of them, and how far
## the cap reaches above the line and its height (an edge all round, two pixels of it below,
## which the letters stand on, so a pixel shows between one line's cap and the next's).
const CAP_PAD: int = 2
const CAP_RISE: int = 1
const CAP_HEIGHT: int = UiText.CAP_HEIGHT + 4

## Every line shown, top to bottom, as [method lines] gives them.
var _lines: Array[String] = []
## Each key's label, and the grid they stand in, which draws their caps under them.
var _keys: Array[Label] = []
var _grid: GridContainer


func _init() -> void:
	name = "HelpPanel"
	closes_away = false
	add_theme_constant_override(&"separation", 2)
	_lines.append(TITLE)
	_heading("The idea")
	for line: String in IDEA:
		add_child(UiText.label(line, UiColours.BONE))
		_lines.append(line)
	_gap()
	_heading("Keys")
	var grid := GridContainer.new()
	grid.name = "Keys"
	grid.columns = 5
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override(&"h_separation", 4)
	grid.add_theme_constant_override(&"v_separation", 1)
	grid.draw.connect(_draw_caps)
	_grid = grid
	add_child(grid)
	var keys: Array[Array] = KeyBook.entries()
	var half: int = ceili(keys.size() / 2.0)
	for row: int in half:
		_key_cells(grid, keys[row])
		var gap := Control.new()
		gap.custom_minimum_size.x = HALVES_GAP
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(gap)
		if row + half < keys.size():
			_key_cells(grid, keys[row + half])
	for entry: Array in keys:
		_lines.append("%s  %s" % [entry[0], entry[1]])
	_gap()
	var footer: Label = UiText.label(FOOTER, UiColours.SOFT)
	add_child(footer)
	_lines.append(FOOTER)


## Every line the panel shows, top to bottom: the title, "The idea" and its lines, "Keys" and one
## line per key as "<key>  <what it does>", then the footer.
func lines() -> Array[String]:
	return _lines.duplicate()


## The cap of key [param index] in the list's order, in the grid's pixels: round its letters,
## an edge all round.
func cap_rect(index: int) -> Rect2:
	var key: Label = _keys[index]
	var at: Vector2 = key.position + Vector2(-CAP_PAD - 1.0, -CAP_RISE)
	return Rect2(at, Vector2(WindowText.ink(key) + 2.0 * (CAP_PAD + 1.0), CAP_HEIGHT))


## How many keys the panel lists.
func key_count() -> int:
	return _keys.size()


## The label of key [param index] in the list's order.
func key_label(index: int) -> Label:
	return _keys[index]


## Draws every key's cap on the grid, under the keys: [code]fill[/code] in an
## [code]edge[/code] border two pixels thick below.
func _draw_caps() -> void:
	var edge: Color = UiColours.colour(UiColours.EDGE)
	var face: Color = UiColours.colour(UiColours.FILL)
	for index: int in _keys.size():
		var cap: Rect2 = cap_rect(index)
		_grid.draw_rect(cap, edge)
		_grid.draw_rect(Rect2(cap.position + Vector2.ONE, cap.size - Vector2(2, 3)), face)


func _heading(text: String) -> void:
	var made: Label = UiText.label(text, UiColours.SOFT, true)
	add_child(made)
	_lines.append(text)


func _gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)


func _key_cells(grid: GridContainer, entry: Array) -> void:
	var key: Label = UiText.label(str(entry[0]), UiColours.SOFT, true)
	key.custom_minimum_size.x = SHORTCUT_WIDTH
	key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.add_child(key)
	_keys.append(key)
	var does: Label = UiText.label(str(entry[1]), UiColours.BONE)
	does.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	does.custom_minimum_size.x = DOES_WIDTH
	grid.add_child(does)
