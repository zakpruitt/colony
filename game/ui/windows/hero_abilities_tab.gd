class_name HeroAbilitiesTab
extends Control
## A hero window's Talents tab for a hero whose class lists four abilities
## ([member HeroClassDef.abilities], [AbilityTree]): four columns side by side in the class's
## order, one an ability, each with its five augments under it, and around them what every
## Talents tab has ([TalentPoints]): the points and the reset at the top, the paragon medallions
## under the columns once the hero has paragon points or ranks.
##
## A column's head ([AbilityNode]) is the ability's picture, its name and one line under the name:
## [code]Known[/code] for the first ability and any taken, [code]Learn: 1 point[/code] for one not
## yet. Under it each augment is a row; one that needs another stands directly under it, a step
## further right, joined to it by a line ([method joins]), so a column reads as a tree from the
## top down; the rows keep the ability's order otherwise. Every node shows how it stands (taken,
## open and pulsing while the hero has a point, open with none, closed); the first ability is
## known from the start and is no node.
##
## A click on an open node while the hero has a point asks [code]Learn <name>?[/code] in the top
## row, answered [code]Learn[/code] (sends [method Simulation.take_talent]) or [code]Not yet[/code];
## a click on any other node asks nothing. Pointing at a node shows its card: its name, its
## description and how it stands, for a closed node what it needs. Every value is read from the
## simulation at a [method refresh] after anything it reads changed, so a still tab formats nothing.

## UI pixels between two columns, inside a column's frame, under a column's head, between two rows,
## and the step a row needing another stands to the right of it.
const COLUMN_GAP: float = 8.0
const PAD: float = 4.0
const HEAD_GAP: float = 8.0
const ROW_GAP: float = 3.0
const INDENT: float = 10.0
## The points line's tooltip.
const POINTS_TIP: String = "A talent point comes with every level until the tree is earned."

## The top row and the paragon medallions, which every Talents tab has; the controls below are
## its.
var points: TalentPoints
var top_row: Control
var points_label: Label
var paragon_label: Label
var paragon_cells: Array[ParagonCell] = []
## How many times the tab has worded what it shows from the hero, ever.
var worded: int = 0

var _simulation: Simulation
var _hero_id: int = -1
var _width: float = 0.0
var _base_height: float = 0.0
## The class's abilities, in its order.
var _abilities: Array[StringName] = []
## Each column's head, in the class's order; each column's rows, in the order shown.
var _heads: Array[AbilityNode] = []
var _rows: Array[Array] = []
## Every node by id (the first ability's head too).
var _by_id: Dictionary[StringName, AbilityNode] = {}
## Each join: the row needed and the row needing it.
var _joins: Array[Array] = []
## Each column's frame, in the tab's pixels.
var _columns: Array[Rect2] = []
var _read_from: ShownValues = ShownValues.new()


## The tab of hero [param hero_id], [param width] UI pixels wide; [param tip] gives its controls
## their tooltips and its nodes their cards (may be null).
func _init(simulation: Simulation, hero_id: int, width: float, tip: UiTip) -> void:
	name = "TalentsPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simulation = simulation
	_hero_id = hero_id
	_width = width
	points = TalentPoints.new(simulation, hero_id, width, self)
	top_row = points.top_row
	points_label = points.points_label
	points.reset_button.pressed.connect(press_reset)
	points.choose_button.pressed.connect(confirm)
	points.not_yet_button.pressed.connect(cancel)
	var hero: Hero = _hero()
	if hero != null:
		_abilities = hero.def().abilities.duplicate()
		_build_columns(hero)
	_base_height = TalentPoints.ROW_HEIGHT
	for column: Rect2 in _columns:
		_base_height = maxf(_base_height, column.end.y)
	points.build_paragon(_base_height + TalentPoints.PARAGON_GAP)
	paragon_label = points.paragon_label
	paragon_cells = points.paragon_cells
	size = Vector2(width, _base_height)
	custom_minimum_size = size
	if tip != null:
		_add_tips(tip)


func _draw() -> void:
	var frame: Color = Palette.color(&"dusk")
	for column: Rect2 in _columns:
		draw_rect(column, frame, false, 1.0)
	for join: Array in _joins:
		var needed: AbilityNode = join[0]
		var dependant: AbilityNode = join[1]
		var lit: bool = needed.state() == AbilityNode.State.TAKEN
		var colour: Color = Palette.color(&"amber" if lit else &"slate")
		for part: Rect2 in _join_rects(needed, dependant):
			draw_rect(part, colour)
	points.draw_rule()


func _notification(what: int) -> void:
	# The tab or its window was hidden: a question asked on it is forgotten, never answered later.
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		points.forget()


## The tab's height without the paragon medallions: the top row and the columns.
func base_height() -> float:
	return _base_height


## Brings everything up to date with the hero, when anything it reads changed, and runs the
## pulses on by [param delta] seconds. The window calls it on every advance.
func refresh(delta: float) -> void:
	var hero: Hero = _hero()
	if hero == null:
		return
	if _hero_changed(hero):
		worded += 1
		if points.asked == TalentPoints.Ask.RESET and not points.reset_still_stands(hero):
			points.forget()  # in a fight, too poor, or the price is not the one asked
		if points.asked == TalentPoints.Ask.LEARN and not hero.can_take(points.asked_node):
			points.forget()  # taken, shut again by a reset, or no point left
		if not is_visible_in_tree():
			points.forget()
		_show_nodes(hero)
		var text: String = TalentPoints.points_text(hero, AbilityTree.nodes(hero.def()).size())
		points.show_top(hero, text, &"yellow" if hero.talent_points() > 0 else &"steel")
		var tall: float = points.show_paragon(hero, _base_height)
		if size.y != tall:
			size = Vector2(_width, tall)
			custom_minimum_size = size
		queue_redraw()
	for each: AbilityNode in _by_id.values():
		each.advance(delta)
	points.advance(delta)


## What a click on node [param node_id] does: one the hero can take now asks before it is
## learned; any other asks nothing.
func press_node(node_id: StringName) -> void:
	var hero: Hero = _hero()
	if hero == null or not is_visible_in_tree():
		return
	points.forget()
	if _by_id.has(node_id) and hero.can_take(node_id):
		points.ask_learn(node_id)
	refresh(0.0)


## The question's first answer: learns the node asked about, or sends the fresh start asked
## about, if either still can be had.
func confirm() -> void:
	var hero: Hero = _hero()
	if hero == null or not is_visible_in_tree():
		points.forget()
		return
	match points.asked:
		TalentPoints.Ask.LEARN:
			if hero.can_take(points.asked_node):
				_simulation.take_talent(hero.id, points.asked_node)
		TalentPoints.Ask.RESET:
			if points.reset_still_stands(hero):
				_simulation.reset_talents(hero.id)
	points.forget()
	refresh(0.0)


## The question's [code]Not yet[/code] answer: nothing is sent.
func cancel() -> void:
	points.forget()
	refresh(0.0)


## The Reset button: asks before a fresh start, if one can be had now.
func press_reset() -> void:
	var hero: Hero = _hero()
	if hero == null or not is_visible_in_tree() or not points.reset_reason(hero).is_empty():
		return
	points.ask_reset(hero)
	refresh(0.0)


## What the top row is asking.
func asking() -> TalentPoints.Ask:
	return points.asked


## The node of [param node_id] (an ability's id for its head, the first's too), or null.
func node(node_id: StringName) -> AbilityNode:
	return _by_id.get(node_id, null)


## The four heads, in the class's order.
func heads() -> Array[AbilityNode]:
	return _heads.duplicate()


## The rows under the head of ability [param ability_id], top to bottom.
func rows(ability_id: StringName) -> Array[AbilityNode]:
	var found: Array[AbilityNode] = []
	var at: int = _abilities.find(ability_id)
	if at >= 0:
		found.assign(_rows[at])
	return found


## Each join drawn: [code][needed, dependant, parts][/code], the two rows and the lines between
## them as rectangles in the tab's pixels, down from under the needed row's mark and across into
## the dependant's.
func joins() -> Array[Array]:
	var made: Array[Array] = []
	for join: Array in _joins:
		var needed: AbilityNode = join[0]
		var dependant: AbilityNode = join[1]
		made.append([needed, dependant, _join_rects(needed, dependant)])
	return made


## Each column's frame, in the tab's pixels, in the class's order.
func columns() -> Array[Rect2]:
	return _columns.duplicate()


## Puts one of the hero's paragon points into the stat of cell [param index] (0-based).
func spend_paragon(index: int) -> void:
	points.spend_paragon(index)


## Starts the flash of the cell of stat position [param index] (a point just went in).
func flash_paragon(index: int) -> void:
	points.flash_paragon(index)


# --- Reading and showing -------------------------------------------------------


func _hero() -> Hero:
	return _simulation.party.hero(_hero_id) if _simulation != null else null


## True when anything the tab words itself from has changed since it last did.
func _hero_changed(hero: Hero) -> bool:
	_read_from.begin()
	_read_from.see(hero.level)
	_read_from.see(hero.talent_points())
	_read_from.see(hero.talents_changed)
	_read_from.see(hero.paragon_points())
	for cell: ParagonCell in paragon_cells:
		_read_from.see(hero.paragon_rank(Content.training(cell.id).stat))
	_read_from.see(_simulation.party.gold)
	_read_from.see(_simulation.expedition.battle != null)
	_read_from.see(points.asked)
	_read_from.see(points.asked_price)
	_read_from.see(points.asked_node)
	_read_from.see(is_visible_in_tree())
	return _read_from.changed()


## Every node's state, and each head's line.
func _show_nodes(hero: Hero) -> void:
	var taken: Array[StringName] = hero.talents()
	var open: Array[StringName] = AbilityTree.open(hero.def(), taken)
	var spare: bool = hero.talent_points() > 0
	for i: int in _heads.size():
		var known: bool = i == 0 or taken.has(_heads[i].node_id)
		if known:
			_heads[i].set_status("Known", &"green")
		else:
			_heads[i].set_status("Learn: 1 point", &"yellow" if spare else &"steel")
	for id: StringName in _by_id:
		var shown: AbilityNode = _by_id[id]
		if shown == _heads[0] or taken.has(id):
			shown.show_state(AbilityNode.State.TAKEN)
		elif open.has(id):
			shown.show_state(AbilityNode.State.OPEN if spare else AbilityNode.State.OPEN_NO_POINT)
		else:
			shown.show_state(AbilityNode.State.CLOSED)


## Node [param node_id]'s card: its picture (an ability's), name, kind, description and how it
## stands.
func _card(node_id: StringName) -> UiTip.Card:
	var hero: Hero = _hero()
	if hero == null:
		return null
	var made := UiTip.Card.new()
	var ability: AbilityDef = Content.ability(node_id)
	if ability != null:
		made.picture_id = node_id
		made.title = ability.display_name
		made.kind = HeroTalentsTab.kind_text(node_id)
		made.body = ability.description
	else:
		var parent: AbilityDef = Content.ability(_ability_of(node_id))
		var augment: AugmentDef = _augment(node_id)
		if parent == null or augment == null:
			return null
		made.title = augment.display_name
		made.kind = "Augment of %s" % parent.display_name
		made.body = augment.description
	made.stand = _standing(hero, node_id)
	made.stand_colour = _standing_colour(hero, node_id)
	return made


## How node [param node_id] stands for [param hero], in words: [code]Known[/code] for the first
## ability, [code]Learned[/code], [code]Click to learn[/code], what a closed node needs
## ([code]Needs Fireball[/code], [code]Needs Kindling[/code], one a line), or with no point when
## the next comes.
func _standing(hero: Hero, node_id: StringName) -> String:
	if node_id == _abilities[0]:
		return "Known"
	var taken: Array[StringName] = hero.talents()
	if taken.has(node_id):
		return "Learned"
	var needs: Array[String] = []
	var ability_id: StringName = _ability_of(node_id)
	if node_id != ability_id:
		if ability_id != _abilities[0] and not taken.has(ability_id):
			needs.append("Needs %s" % Content.ability(ability_id).display_name)
		var augment: AugmentDef = _augment(node_id)
		if augment != null and augment.needs != &"":
			var needed: StringName = StringName("%s.%s" % [ability_id, augment.needs])
			var before: AugmentDef = _augment(needed)
			if before != null and not taken.has(needed):
				needs.append("Needs %s" % before.display_name)
	if not needs.is_empty():
		return "\n".join(PackedStringArray(needs))
	if hero.talent_points() > 0:
		return "Click to learn"
	if TalentRules.points_at(hero.def(), hero.level) >= TalentPoints.most_points(hero.def()):
		return "No points left"
	return "No points: the next comes at level %d" % TalentPoints.next_paying_level(hero)


func _standing_colour(hero: Hero, node_id: StringName) -> StringName:
	if node_id == _abilities[0] or hero.talents().has(node_id):
		return &"green"
	return &"yellow" if hero.can_take(node_id) else &"steel"


## The ability node [param node_id] belongs to: itself for an ability.
static func _ability_of(node_id: StringName) -> StringName:
	return StringName(String(node_id).get_slice(".", 0))


## The augment node [param node_id] stands for, or null for an ability.
static func _augment(node_id: StringName) -> AugmentDef:
	var parts: PackedStringArray = String(node_id).split(".")
	if parts.size() != 2:
		return null
	var ability: AbilityDef = Content.ability(StringName(parts[0]))
	if ability == null:
		return null
	for each: AugmentDef in ability.augments:
		if each.id == StringName(parts[1]):
			return each
	return null


# --- Building ------------------------------------------------------------------


## The four columns, side by side under the top row, each as wide as the others.
func _build_columns(hero: Hero) -> void:
	var count: int = _abilities.size()
	if count == 0:
		return
	var wide: float = floorf((_width - COLUMN_GAP * (count - 1)) / count)
	var fill: StringName = _class_colour(hero)
	var top: float = TalentPoints.ROW_HEIGHT
	for i: int in count:
		var ability_id: StringName = _abilities[i]
		var ability: AbilityDef = Content.ability(ability_id)
		var x: float = i * (wide + COLUMN_GAP)
		var inner: float = wide - PAD * 2.0
		var title: String = ability.display_name if ability != null else String(ability_id)
		var made := AbilityNode.new(ability_id, title, true, inner, fill)
		made.position = Vector2(x + PAD, top + PAD)
		made.clicked.connect(press_node)
		add_child(made)
		_heads.append(made)
		_by_id[ability_id] = made
		var y: float = made.position.y + made.size.y + HEAD_GAP
		var column: Array[AbilityNode] = []
		if ability != null:
			for placed: Array in _ordered(ability):
				var augment: AugmentDef = placed[0]
				var depth: int = placed[1]
				var id: StringName = StringName("%s.%s" % [ability_id, augment.id])
				var step: float = INDENT * depth
				var row := AbilityNode.new(id, augment.display_name, false, inner - step)
				row.position = Vector2(x + PAD + step, y)
				row.clicked.connect(press_node)
				add_child(row)
				column.append(row)
				_by_id[id] = row
				y += row.size.y + ROW_GAP
		_rows.append(column)
		_join_column(ability_id, column)
		_columns.append(Rect2(x, top, wide, y - ROW_GAP + PAD - top))
	var tallest: float = 0.0
	for frame: Rect2 in _columns:
		tallest = maxf(tallest, frame.size.y)
	for i: int in _columns.size():
		var frame: Rect2 = _columns[i]
		frame.size.y = tallest
		_columns[i] = frame


## [param ability]'s augments as rows: each with how deep it stands, an augment that needs another
## directly under it (and under what else stands under it), the rest in the ability's order.
static func _ordered(ability: AbilityDef) -> Array[Array]:
	var ids: Array[StringName] = []
	for each: AugmentDef in ability.augments:
		ids.append(each.id)
	var placed: Array[Array] = []
	var seen: Dictionary[StringName, bool] = {}
	for each: AugmentDef in ability.augments:
		if each.needs == &"" or not ids.has(each.needs):
			_place(ability, each, 0, placed, seen)
	for each: AugmentDef in ability.augments:  # a need that loops: shown anyway, at the end
		if not seen.has(each.id):
			_place(ability, each, 0, placed, seen)
	return placed


static func _place(
	ability: AbilityDef,
	augment: AugmentDef,
	depth: int,
	placed: Array[Array],
	seen: Dictionary[StringName, bool]
) -> void:
	if seen.has(augment.id):
		return
	seen[augment.id] = true
	placed.append([augment, depth])
	for each: AugmentDef in ability.augments:
		if each.needs == augment.id:
			_place(ability, each, depth + 1, placed, seen)


## Joins each row of [param column] that needs another to the row it needs.
func _join_column(ability_id: StringName, column: Array[AbilityNode]) -> void:
	for row: AbilityNode in column:
		var augment: AugmentDef = _augment(row.node_id)
		if augment == null or augment.needs == &"":
			continue
		var needed: AbilityNode = _by_id.get(StringName("%s.%s" % [ability_id, augment.needs]))
		if needed != null:
			_joins.append([needed, row])


## The line from [param needed]'s mark down and across into [param dependant]'s, as rectangles in
## the tab's pixels: down from the middle of the mark's foot to the level of the dependant's mark,
## then right to it.
static func _join_rects(needed: AbilityNode, dependant: AbilityNode) -> Array[Rect2]:
	var from: Rect2 = needed.mark_rect()
	from.position += needed.position
	var to: Rect2 = dependant.mark_rect()
	to.position += dependant.position
	var x: float = from.position.x + floorf(from.size.x / 2.0)
	var mid: float = to.position.y + floorf(to.size.y / 2.0)
	return [
		Rect2(x, from.end.y, 1, mid - from.end.y + 1),
		Rect2(x + 1, mid, to.position.x - x - 1, 1),
	]


## The palette colour of [param hero]'s class, as its tally bars show it.
static func _class_colour(hero: Hero) -> StringName:
	var class_id: StringName = hero.class_id
	if not TallyWindow.CLASS_BARS.has(class_id):
		class_id = hero.def().look()
	var colours: Array = TallyWindow.CLASS_BARS.get(class_id, TallyWindow.OTHER_BAR)
	return colours[0]


func _add_tips(tip: UiTip) -> void:
	for id: StringName in _by_id:
		tip.attach_card(_by_id[id], _card.bind(id))
	points.add_tips(tip, POINTS_TIP)
