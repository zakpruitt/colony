class_name HeroCharms
extends Control
## The Hero page's charms ([HeroPage]), under its stats and skills and across its whole width:
## an [code]edge[/code] hairline and, with no heading line of its own, one band of
## [constant BAND] pixels: the charm the hero wears, its picture in a slot, then on its first
## line the word [code]Charm[/code] in the headings' [code]soft[/code], its name in bold
## [code]bone[/code] and its rank as five pips ([CharmPips]), and under them what it does at that
## rank in [code]soft[/code] ([method does_text]); with none worn, [code]Charm[/code] and
## [code]No charm worn[/code]. Under it, in a row of its own, the collection: a [CharmCell] per
## charm in [method Content.charm_ids] order, each with its tooltip ([method CharmWords.tip]).
##
## A click on a found cell has the hero wear it ([method Charms.wear]), taking it from whoever
## did; a click on the one it wears takes it off; one not found does nothing. The simulation
## applies it on its next step, and every open page shows it on that frame: [method refresh],
## called every frame the page shows, reads the charms and words only what changed. It draws
## its hairline once; at rest it draws nothing.

## UI pixels under the hairline, between the worn slot and its words, between the word
## [code]Charm[/code] and what follows it, between a name and its pips, and between the band and
## the collection's row.
const RULE_GAP: float = 6.0
const WORDS_GAP: float = 8.0
const HEADING_GAP: float = 12.0
const PIPS_GAP: float = 6.0
const GAP: float = 4.0
## The band: as tall as the worn charm's slot.
const BAND: float = 28.0
const SLOT: Vector2 = Vector2(BAND, BAND)
## Inset of the first and last charm, leaving the rest evenly spaced.
const INSET: float = 12.0
const NONE_WORN: String = "No charm worn"

## The word [code]Charm[/code], and the charm worn: its slot, name, pips and line.
var heading: Label
var worn_icon: UiIcon
var worn_name: Label
var worn_line: Label
var worn_pips: CharmPips
## The collection, in [method Content.charm_ids] order.
var cells: Array[CharmCell] = []
## What the last draw painted, each stroke as [code][rect, colour][/code]. Tests read it.
var painted: Array[Array] = []

var _simulation: Simulation
var _hero_id: int = -1
var _width: float = 0.0
## The charm shown as worn (&"" for none) and the band's top.
var _collection: Label
var _worn: StringName = &"-"
var _band_y: float = 0.0
## What the charms were last shown from.
var _shown_from: ShownValues = ShownValues.new()


## The charms of hero [param hero_id] of [param simulation], [param width] UI pixels wide.
func _init(simulation: Simulation, hero_id: int, width: float) -> void:
	name = "Charms"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simulation = simulation
	_hero_id = hero_id
	_width = width
	_band_y = 1.0 + RULE_GAP
	heading = WindowText.label("CharmHeading", "Charm", UiColours.SOFT)
	add_child(heading)
	worn_icon = UiIcon.new(&"", false)
	worn_icon.name = "WornSlot"
	worn_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	worn_icon.size = SLOT
	worn_icon.custom_minimum_size = SLOT
	worn_icon.picture_rect.position = ((SLOT - UiIcon.PICTURE_SIZE) / 2.0).floor()
	worn_icon.position = Vector2(0, _band_y)
	add_child(worn_icon)
	worn_name = WindowText.label("WornName", NONE_WORN, UiColours.SOFT)
	add_child(worn_name)
	worn_pips = CharmPips.new()
	worn_pips.name = "WornPips"
	add_child(worn_pips)
	worn_line = WindowText.label("WornLine", "", UiColours.SOFT)
	add_child(worn_line)
	_collection = WindowText.label("Found", "", UiColours.SOFT)
	add_child(_collection)
	var ids: Array[StringName] = Content.charm_ids()
	var step: float = (_width - 2 * INSET - CharmCell.SLOT.x) / maxi(1, ids.size() - 1)
	for id: StringName in ids:
		var cell := CharmCell.new(id)
		cell.icon.clicked.connect(_press.bind(id))
		cells.append(cell)
		add_child(cell)
	var row_y: float = _band_y + BAND + GAP
	var row_height: float = 0.0
	for i: int in cells.size():
		cells[i].position = Vector2(INSET + floorf(step * i), row_y)
		row_height = cells[i].size.y
	size = Vector2(_width, row_y + row_height)
	custom_minimum_size = size
	refresh()


## Gives each cell its tooltip from [param tips].
func add_tips(tips: UiTip) -> void:
	if tips == null:
		return
	for cell: CharmCell in cells:
		tips.attach(cell.icon, _tip.bind(cell.charm_id))


## Brings the worn charm and the cells up to date with the simulation, wording only what changed.
func refresh() -> void:
	var hero: Hero = _hero()
	if hero == null:
		return
	var charms: Charms = _simulation.charms
	var class_id: StringName = hero.class_id
	_shown_from.begin()
	_shown_from.see(charms.worn_by(class_id))
	for cell: CharmCell in cells:
		_shown_from.see(charms.finds(cell.charm_id))
		_shown_from.see(charms.wearer(cell.charm_id))
	if not _shown_from.changed():
		return
	var worn: StringName = charms.worn_by(class_id)
	var found: int = 0
	for cell: CharmCell in cells:
		if charms.rank(cell.charm_id) > 0:
			found += 1
		var wearer: StringName = charms.wearer(cell.charm_id)
		var tint: StringName = ClassTint.of_class(wearer) if wearer != &"" else &""
		cell.show_charm(charms.rank(cell.charm_id), tint, wearer == class_id)
	_show_worn(worn, charms.rank(worn))
	WindowText.set_text(_collection, "%d / %d found" % [found, cells.size()])
	_collection.position = Vector2(_width - _collection.size.x, _band_y + 6)


## The cell of charm [param id], or null.
func cell_of(id: StringName) -> CharmCell:
	for cell: CharmCell in cells:
		if cell.charm_id == id:
			return cell
	return null


## What charm [param def] does at [param rank], in one line, its numbers read from its data
## ([method CharmWords.does_text]).
static func does_text(def: CharmDef, rank: int) -> String:
	return CharmWords.does_text(def, rank)


func _draw() -> void:
	painted.clear()
	var edge: Color = UiColours.colour(UiColours.EDGE)
	var rule := Rect2(0, 0, _width, 1)
	draw_rect(rule, edge)
	painted.append([rule, edge])
	for i: int in range(1, cells.size()):
		var x: float = cells[i - 1].position.x + CharmCell.SLOT.x + 4
		var length: float = cells[i].position.x - 4 - x
		var y: float = cells[i].position.y + 12
		draw_rect(Rect2(x, y, length, 1), UiColours.colour(UiColours.MID))
		draw_rect(Rect2(x + floorf(length / 2) - 1, y - 1, 3, 3), edge)


## Shows charm [param id] worn at [param rank], or none for &"".
func _show_worn(id: StringName, rank: int) -> void:
	if id == _worn:
		worn_pips.show_rank(rank)
		if id != &"":
			WindowText.set_text(worn_line, does_text(Content.charm(id), rank))
		return
	_worn = id
	var wearing: bool = id != &""
	worn_icon.visible = wearing
	worn_pips.visible = wearing
	worn_line.visible = wearing
	if not wearing:
		var middle: float = _band_y + floorf((BAND - UiText.LINE_HEIGHT) / 2.0)
		heading.position = Vector2(0, middle)
		worn_name.add_theme_font_override(&"font", UiText.font())
		WindowText.set_text(worn_name, NONE_WORN)
		WindowText.set_colour(worn_name, UiColours.SOFT)
		worn_name.position = Vector2(WindowText.ink(heading) + HEADING_GAP, middle)
		return
	var def: CharmDef = Content.charm(id)
	worn_icon.picture_rect.texture = UiIcon.picture(id)
	var words_x: float = SLOT.x + WORDS_GAP
	heading.position = Vector2(words_x, _band_y)
	worn_name.add_theme_font_override(&"font", UiText.font(true))
	worn_name.text = ""  # measured again in bold
	WindowText.set_text(worn_name, def.display_name)
	WindowText.set_colour(worn_name, UiColours.BONE)
	worn_name.position = Vector2(words_x + WindowText.ink(heading) + HEADING_GAP, _band_y)
	worn_pips.position = Vector2(
		worn_name.position.x + WindowText.ink(worn_name) + PIPS_GAP,
		_band_y + floorf((UiText.ASCENT - CharmPips.PIP) / 2.0) + 1.0
	)
	worn_pips.show_rank(rank)
	WindowText.set_text(worn_line, does_text(def, rank))
	worn_line.position = Vector2(words_x, _band_y + UiText.LINE_HEIGHT)


## A click on charm [param id]'s cell: worn, it comes off; found, the hero wears it.
func _press(id: StringName) -> void:
	var hero: Hero = _hero()
	if hero == null:
		return
	var charms: Charms = _simulation.charms
	if charms.worn_by(hero.class_id) == id:
		charms.wear(hero.class_id, &"")
	elif charms.finds(id) > 0:
		charms.wear(hero.class_id, id)


func _tip(id: StringName) -> String:
	return CharmWords.tip(_simulation.charms, id, _simulation.expedition.travel)


func _hero() -> Hero:
	return _simulation.party.hero(_hero_id) if _simulation != null else null
