class_name HeroCharms
extends Control
## The Hero page's charms ([HeroPage]), under its stats and skills and across its whole width:
## an [code]edge[/code] hairline, a heading [code]Charm[/code] in [code]soft[/code], and under it
## one band of [constant BAND] pixels. At its left the charm the hero wears: its picture in a
## slot, its name in bold [code]bone[/code] with its rank as five pips ([CharmPips]) beside, and
## what it does at that rank in [code]soft[/code] ([method does_text]); with none worn,
## [code]No charm worn[/code]. At its right the collection: a [CharmCell] per charm in
## [method Content.charm_ids] order, each with its tooltip ([method CharmWords.tip]).
##
## A click on a found cell has the hero wear it ([method Charms.wear]), taking it from whoever
## did; a click on the one it wears takes it off; one not found does nothing. The simulation
## applies it on its next step, and every open page shows it on that frame: [method refresh],
## called every frame the page shows, reads the charms and words only what changed. It draws
## its hairline once; at rest it draws nothing.

## UI pixels under the hairline, under the heading, between the worn slot and its words, between
## a name and its pips, and between the worn charm's words and the collection.
const RULE_GAP: float = 8.0
const HEADING_GAP: float = 6.0
const WORDS_GAP: float = 8.0
const PIPS_GAP: float = 6.0
const GAP: float = 12.0
## The band under the heading: as tall as the worn charm's slot.
const BAND: float = 28.0
const SLOT: Vector2 = Vector2(BAND, BAND)
## UI pixels between two cells of the collection.
const CELL_GAP: float = 4.0
const NONE_WORN: String = "No charm worn"

## The heading, and the charm worn: its slot, name, pips and line.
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
	heading = WindowText.label("CharmHeading", "Charm", UiColours.SOFT)
	heading.position = Vector2(0, 1.0 + RULE_GAP)
	add_child(heading)
	_band_y = heading.position.y + UiText.LINE_HEIGHT + HEADING_GAP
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
	var ids: Array[StringName] = Content.charm_ids()
	var step: float = 0.0
	for id: StringName in ids:
		var cell := CharmCell.new(id)
		cell.icon.clicked.connect(_press.bind(id))
		cells.append(cell)
		add_child(cell)
		step = cell.size.x + CELL_GAP
	var left: float = _width - (step * ids.size() - CELL_GAP)
	for i: int in cells.size():
		var cell: CharmCell = cells[i]
		cell.position = Vector2(
			floorf(left + step * i), _band_y + floorf((BAND - cell.size.y) / 2.0)
		)
	size = Vector2(_width, _band_y + BAND)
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
	for cell: CharmCell in cells:
		var wearer: StringName = charms.wearer(cell.charm_id)
		var tint: StringName = ClassTint.of_class(wearer) if wearer != &"" else &""
		cell.show_charm(charms.rank(cell.charm_id), tint, wearer == class_id)
	_show_worn(worn, charms.rank(worn))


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
		worn_name.add_theme_font_override(&"font", UiText.font())
		WindowText.set_text(worn_name, NONE_WORN)
		WindowText.set_colour(worn_name, UiColours.SOFT)
		worn_name.position = Vector2(0, _band_y + floorf((BAND - UiText.LINE_HEIGHT) / 2.0))
		return
	var def: CharmDef = Content.charm(id)
	worn_icon.picture_rect.texture = UiIcon.picture(id)
	var words_x: float = SLOT.x + WORDS_GAP
	worn_name.add_theme_font_override(&"font", UiText.font(true))
	worn_name.text = ""  # measured again in bold
	WindowText.set_text(worn_name, def.display_name)
	WindowText.set_colour(worn_name, UiColours.BONE)
	worn_name.position = Vector2(words_x, _band_y)
	worn_pips.position = Vector2(
		words_x + WindowText.ink(worn_name) + PIPS_GAP,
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
