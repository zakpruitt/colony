class_name HeroAbilitiesTab
extends Control
## A hero window's Talents tab for a hero whose class lists four abilities ([member
## HeroClassDef.abilities], [AbilityTree]): four columns side by side in the class's order, one an
## ability, and around them what every Talents tab has ([TalentPoints]): the points and the reset at
## the top, the paragon medallions in a centred band under the columns once the hero has paragon
## points or ranks. No
## plate stands round a column: each is a quarter of the tab's width, and an [code]edge[/code]
## hairline stands at each quarter between two.
##
## Each column is a cluster ([AbilityNode]s): the ability's icon, large, centred at the top, its
## name centred under it, and under that its augments as smaller icons, those that need nothing in a
## row [member apart] pixels apart about the column's middle in the ability's order, and each that
## needs another straight under it, a row ([constant RANK_GAP]) lower. No augment's name is written
## on the page: it is on the node's card. One-pixel lines join the ability's name down to a bar and
## down to each first augment ([method joins]), and each augment to what needs it. A line is the
## class's colour where both of its ends are the hero's (the ability known, the augment taken),
## [code]edge[/code] otherwise; the stem from the ability shared by its augments' lines is the
## class's colour once the ability is known. Every node shows how it stands (taken, open and
## blinking while the hero has a point, open with none, closed); the first ability is known from the
## start and is no node of [AbilityTree].
##
## A click on an open node while the hero has a point asks [code]Learn <name>?[/code] in the top
## row, answered [code]Learn[/code] (sends [method Training.take_talent]) or [code]Not yet[/code],
## and rings that node's frame in [code]gold_hot[/code] until answered; a click on any other node
## asks nothing. A double click on a node the hero can take learns it at once, with no question
## ([method learn_now]). Pointing at a node shows its card: its picture, name, kind, description
## and how it stands, for a closed node what it needs, and for one the hero can take the soft
## line [code]Double-click to learn[/code]. Every value is read from the simulation at a [method
## refresh] after anything it reads changed, so a still tab formats nothing.

## UI pixels clear between the top row and the heads.
const Landscape = preload("res://game/ui/windows/hero_landscape.gd")
const TOP_GAP: float = 16.0
## UI pixels from the foot of an ability's name to the stem's top, and to the bar it meets; from
## the bar to the first augments; and between a row of augments and the row under it.
const STEM_GAP: float = 68.0
const STEM_FOOT: float = 82.0
const DROP: float = 18.0
const RANK_GAP: float = 28.0
## The least and the most UI pixels between the middles of two first augments side by side.
const APART_LEAST: float = 52.0
const APART_MOST: float = 76.0
## The points line's tooltip.
const POINTS_TIP: String = "A talent point comes with every level until the tree is earned."
## How a node the hero can take now stands on its card, and the soft line under that.
const CLICK_TIP: String = "Click to learn"
const DOUBLE_TIP: String = "Double-click to learn"

## The top row and the paragon medallions, which every Talents tab has; the controls below are
## its.
var points: TalentPoints
var top_row: Control
var points_label: Label
var paragon_label: Label
var paragon_cells: Array[ParagonCell] = []
## How many times the tab has worded what it shows from the hero, ever.
var worded: int = 0
## UI pixels between the middles of two first augments side by side, for the columns' width:
## (a column's width - a head's) / 2, held between [constant APART_LEAST] and
## [constant APART_MOST].
var apart: float = APART_MOST
## What the last draw painted, each stroke as [code][rect, colour][/code]. Tests read it.
var painted: Array[Array] = []

var _simulation: Simulation
var _hero_id: int = -1
var _width: float = 0.0
var _base_height: float = 0.0
## The class's abilities, in its order.
var _abilities: Array[StringName] = []
## Each column's head, in the class's order; each column's rows, in the order shown.
var _heads: Array[AbilityNode] = []
var _rows: Array[Array] = []
var _pointed: AbilityNode
var _parents: Dictionary[AbilityNode,Array] = {}
var _skies: Array[Landscape] = []
var _summaries: Array[Label] = []
## Every node by id (the first ability's head too), and every node in the order built.
var _by_id: Dictionary[StringName, AbilityNode] = {}
var _nodes: Array[AbilityNode] = []
## Each join: the node needed (an ability's head, or an augment), the node needing it and the
## line's parts as rectangles in the tab's pixels (an ability's stem first); and each join's
## colour names, a part each, as the hero stands.
var _joins: Array[Array] = []
var _join_colours: Array[Array] = []
## The strokes of the lines, each [code][rect, colour name][/code], the lit over the unlit.
var _strokes: Array[Array] = []
## Each column's room, in the tab's pixels, and the hairlines between them.
var _columns: Array[Rect2] = []
var _hairlines: Array[Rect2] = []
var _read_from: ShownValues = ShownValues.new()
## The node the tab's own question sent to be learned, until it is shown taken: only that buy
## is felt (its row flashes and the points roll); a node taken any other way shows at once.
var _sent: StringName = &""
## The tooltip that shows the nodes' cards (null for none), and the name of the hero's colour.
var _tip: UiTip
var _tint: StringName = UiColours.BONE


## The tab of hero [param hero_id], [param width] UI pixels wide; [param tip] gives its controls
## their tooltips and its nodes their cards (may be null).
func _init(simulation: Simulation, hero_id: int, width: float, tip: UiTip) -> void:
	name = "TalentsPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simulation = simulation
	_hero_id = hero_id
	_width = width
	_tip = tip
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
	points.build_paragon(_base_height)
	paragon_label = points.paragon_label
	paragon_cells = points.paragon_cells
	size = Vector2(width, _base_height)
	custom_minimum_size = size
	if tip != null:
		_add_tips(tip)


func _draw() -> void:
	painted.clear()
	var edge: Color = UiColours.colour(UiColours.EDGE)
	for line: Rect2 in _hairlines:
		_paint(line, edge)
	for i: int in _heads.size():
		_progress(i)
	for stroke: Array in _strokes:
		var rect: Rect2 = stroke[0]
		var colour: StringName = stroke[1]
		var light: Color = UiColours.colour(colour)
		var groove: Rect2 = (
			rect.grow_individual(1, 0, 1, 0)
			if rect.size.x == 1
			else rect.grow_individual(0, 1, 0, 1)
		)
		draw_rect(groove, UiColours.over(colour, 0.34))
		_paint(rect, light)
	_routes()
	var rule: Rect2 = points.rule()
	if rule.has_area():
		_paint(rule, edge)


## Five marks give the same readout as the corresponding shortcut on Hero.
func _progress(index: int) -> void:
	var head: AbilityNode = _heads[index]
	var held: int = 0
	for child: AbilityNode in _rows[index]:
		if _is_taken(child):
			held += 1
	var mid: float = head.position.x + head.size.x / 2
	var y: float = (
		head.position.y + head.name_label.position.y + head.name_label.size.y + STEM_GAP - 10
	)
	for j: int in _rows[index].size():
		var ink: StringName = _tint if j < held else UiColours.EDGE
		draw_rect(Rect2(mid - 28 + j * 12, y, 9, 4), UiColours.colour(ink))


## Trace the actual prerequisites on hover, including those the hero still lacks.
func _routes() -> void:
	for link: Array in _joins:
		var target: AbilityNode = link[1]
		var from: AbilityNode = link[0]
		var path: Array = link[2]
		var end: Rect2 = path.back()
		var centre := Vector2(end.position.x, end.end.y - 8)
		var ink: StringName = _tint if _is_taken(target) else UiColours.FAINT
		if not from.head:
			centre.y = floorf(end.get_center().y)
		for j: int in 3:
			draw_rect(Rect2(centre.x - 3 + j, centre.y + j, 7 - 2 * j, 1), UiColours.colour(ink))
	var at: AbilityNode = _pointed
	while at != null and _parents.has(at):
		var link: Array = _parents[at]
		for part: Rect2 in link[2]:
			draw_rect(part, UiColours.colour(UiColours.BONE))
		at = link[0]


func _point(shown: AbilityNode, active: bool) -> void:
	if active or _pointed == shown:
		_pointed = shown if active else null
		queue_redraw()


func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	painted.append([rect, colour])


func _notification(what: int) -> void:
	# The tab or its window was hidden: a question asked on it is forgotten, never answered later,
	# and a flash or roll under way ends at once. Taken out of the tree, it ends them too.
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		points.forget()
		if _pointed != null:
			_point(_pointed, false)
		_sent = &""
		_settle()
	elif what == NOTIFICATION_EXIT_TREE:
		_settle()


## The tab's height without the paragon medallions: the top row and the columns, down to the foot
## of the lowest node.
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
			_sent = &""
		var felt: bool = _sent != &"" and is_visible_in_tree() and hero.talents().has(_sent)
		_show_nodes(hero, _sent if felt else &"")
		_show_lines()
		points.show_top(hero, AbilityTree.nodes(hero.def()).size(), felt)
		if felt:
			_sent = &""
		var tall: float = points.show_paragon(hero, _base_height)
		if size.y != tall:
			size = Vector2(_width, tall)
			custom_minimum_size = size
		queue_redraw()
	for each: AbilityNode in _nodes:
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


## What a double click on node [param node_id] does: one the hero can take now is learned at once,
## with no question (the one its first click asked goes); any other is left as that click left it.
func learn_now(node_id: StringName) -> void:
	var hero: Hero = _hero()
	if hero == null or not is_visible_in_tree() or not _by_id.has(node_id):
		return
	if not hero.can_take(node_id):
		return
	points.forget()
	_simulation.training.take_talent(hero.id, node_id)
	_sent = node_id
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
				_simulation.training.take_talent(hero.id, points.asked_node)
				_sent = points.asked_node
		TalentPoints.Ask.RESET:
			if points.reset_still_stands(hero):
				_simulation.training.reset_talents(hero.id)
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


## Asks [param asked] again about [param node_id] (a question the page asked before it was built
## again), if the hero can still answer it; a flash under way ends at rest.
func ask_again(asked: TalentPoints.Ask, node_id: StringName) -> void:
	var hero: Hero = _hero()
	if hero == null:
		return
	if asked == TalentPoints.Ask.LEARN and hero.can_take(node_id):
		points.ask_learn(node_id)
	elif asked == TalentPoints.Ask.RESET and points.reset_reason(hero).is_empty():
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


## Each join drawn: [code][needed, dependant, parts, colours][/code], the two nodes, the line
## between them as rectangles in the tab's pixels and the name of the colour of each. An ability's
## join to a first augment runs down from under the ability's name (the stem, its first part, which
## every such join of the ability shares), across the bar and down into the augment's frame; an
## augment's join to its dependant runs straight down from one frame into the other.
func joins() -> Array[Array]:
	var made: Array[Array] = []
	for i: int in _joins.size():
		var join: Array = _joins[i]
		var parts: Array = join[2]
		made.append([join[0], join[1], parts.duplicate(), _join_colours[i].duplicate()])
	return made


## Each column's room, in the tab's pixels, in the class's order: from its head's top to the
## foot of the tallest column.
func columns() -> Array[Rect2]:
	return _columns.duplicate()


## The hairlines between the columns, in the tab's pixels.
func hairlines() -> Array[Rect2]:
	return _hairlines.duplicate()


## Puts [param count] of the hero's paragon points (as many as it has, up to that) into the stat
## of cell [param index] (0-based).
func spend_paragon(index: int, count: int = 1) -> void:
	points.spend_paragon(index, count)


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
	_read_from.see(hero.paragon.points())
	for cell: ParagonCell in paragon_cells:
		_read_from.see(hero.paragon.rank(Content.training(cell.id).stat))
	# What gold and a fight change here. The reason in words copies the talents, so it is not
	# asked for on every frame.
	_read_from.see(_simulation.expedition.battle != null)
	_read_from.see(_simulation.party.gold < Training.reset_price(hero))
	_read_from.see(points.asked)
	_read_from.see(points.asked_price)
	_read_from.see(points.asked_node)
	_read_from.see(is_visible_in_tree())
	return _read_from.changed()


## Every node's state, and which is asked about; node [param felt], newly taken, flashes.
func _show_nodes(hero: Hero, felt: StringName) -> void:
	var taken: Array[StringName] = hero.talents()
	var open: Array[StringName] = AbilityTree.open(hero.def(), taken)
	var spare: bool = hero.talent_points() > 0
	var asked: StringName = points.asked_node if points.asked == TalentPoints.Ask.LEARN else &""
	for shown: AbilityNode in _nodes:
		var id: StringName = shown.node_id
		shown.set_asked(id == asked)
		if shown == _heads[0] or taken.has(id):
			if id == felt and shown.state() != AbilityNode.State.TAKEN:
				shown.bought()
			shown.show_state(AbilityNode.State.TAKEN)
		elif open.has(id):
			shown.show_state(AbilityNode.State.OPEN if spare else AbilityNode.State.OPEN_NO_POINT)
		else:
			shown.show_state(AbilityNode.State.CLOSED)
	for i: int in _heads.size():
		_skies[i].modulate.a = 1.0 if _is_taken(_heads[i]) else 0.32


## Each line's colour from the nodes at its ends, and the strokes the tab paints: the class's
## colour where both ends are taken (an ability's stem once the ability is), else edge.
func _show_lines() -> void:
	_strokes.clear()
	var lit: Array[Array] = []
	var stems: Dictionary[AbilityNode, bool] = {}
	for i: int in _joins.size():
		var needed: AbilityNode = _joins[i][0]
		var dependant: AbilityNode = _joins[i][1]
		var parts: Array = _joins[i][2]
		var both: bool = _is_taken(needed) and _is_taken(dependant)
		var colours: Array[StringName] = []
		for at: int in parts.size():
			var stem: bool = needed.head and at == 0
			var on: bool = _is_taken(needed) if stem else both
			colours.append(_tint if on else UiColours.EDGE)
			if stem:
				if stems.has(needed):
					continue
				stems[needed] = true
			(lit if on else _strokes).append([parts[at], colours[at]])
		_join_colours[i] = colours
	_strokes.append_array(lit)


static func _is_taken(shown: AbilityNode) -> bool:
	return shown.state() == AbilityNode.State.TAKEN


## Node [param node_id]'s card: its picture (an ability's), name, kind, description and how it
## stands. The name is in the hero's class's colour, the description quieter.
func _card(node_id: StringName) -> UiTip.Card:
	var hero: Hero = _hero()
	if hero == null:
		return null
	CardTint.show(_tip, _tint)
	var made := UiTip.Card.new()
	var ability: AbilityDef = Content.ability(node_id)
	if ability != null:
		made.picture_id = node_id
		made.title = ability.display_name
		made.kind = kind_text(node_id)
		made.body = ability.description
	else:
		var augment: AugmentDef = AbilityTree.augment_of(node_id)
		if augment == null:
			return null
		made.picture_id = AugmentPicture.of(augment)
		made.title = augment.display_name
		made.kind = "Augment of %s" % node_name(AbilityTree.ability_of(node_id))
		made.body = augment.description
	made.stand = _standing(hero, node_id)
	made.stand_colour = _standing_colour(hero, node_id)
	made.note = DOUBLE_TIP if made.stand == CLICK_TIP else ""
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
	for needed: StringName in AbilityTree.still_needs(hero.def(), taken, node_id):
		needs.append("Needs %s" % node_name(needed))
	if not needs.is_empty():
		return "\n".join(PackedStringArray(needs))
	if hero.talent_points() > 0:
		return CLICK_TIP
	if TalentRules.points_at(hero.def(), hero.level) >= TalentPoints.most_points(hero.def()):
		return "No points left"
	return "No points: the next comes at level %d" % TalentPoints.next_paying_level(hero)


## The colour of how a node stands: gold for what the player can do now, quiet for what is
## done, the quietest for what stops it.
func _standing_colour(hero: Hero, node_id: StringName) -> StringName:
	if node_id == _abilities[0] or hero.talents().has(node_id):
		return UiColours.SOFT
	return UiColours.GOLD if hero.can_take(node_id) else UiColours.FAINT


## The name of node [param node_id]: its ability's, or its augment's; its id when it is neither.
static func node_name(node_id: StringName) -> String:
	var ability: AbilityDef = Content.ability(node_id)
	if ability != null:
		return ability.display_name
	var augment: AugmentDef = AbilityTree.augment_of(node_id)
	return augment.display_name if augment != null else String(node_id)


## Ability [param ability_id]'s kind in words: [code]Action, every 8 s[/code] (its cooldown in
## real seconds) or [code]Passive[/code].
static func kind_text(ability_id: StringName) -> String:
	var ability: AbilityDef = Content.ability(ability_id)
	if ability == null:
		return ""
	if ability.is_action():
		return "Action, every %s s" % HeroWindow.tiles(GamePace.real(ability.cooldown))
	return "Passive"


## [param hero]'s title on its window, its frame's tooltip and its roster card: its class.
static func title(hero: Hero) -> String:
	return hero.def().display_name


# --- Building ------------------------------------------------------------------


## The four columns, side by side under the top row, each as wide as the others, a hairline
## between each two, and in each its cluster.
func _build_columns(hero: Hero) -> void:
	var count: int = _abilities.size()
	if count == 0:
		return
	var wide: float = floorf(_width / count)
	var head: float = UiIcon.PICTURE_SIZE.x * AbilityNode.HEAD_TIMES + UiIcon.LARGE_FRAME * 2.0
	apart = clampf(floorf((wide - head) / 2.0), APART_LEAST, APART_MOST)
	_tint = ClassTint.of(hero)
	var top: float = TalentPoints.ROW_HEIGHT + TOP_GAP
	var foot: float = top
	for i: int in count:
		var x: float = i * wide
		var sky := Landscape.new(_tint, i)
		sky.position = Vector2(x + 5, top - 10)
		sky.size = Vector2(wide - 10, 62)
		_skies.append(sky)
		add_child(sky)
		var column: Array[AbilityNode] = []
		foot = maxf(foot, _build_cluster(_abilities[i], x + floorf(wide / 2.0), top, column))
		_rows.append(column)
		_columns.append(Rect2(x, top, wide, 0.0))
	for i: int in _columns.size():
		var room: Rect2 = _columns[i]
		room.size.y = foot - top
		_columns[i] = room
		if i > 0:
			_hairlines.append(Rect2(room.position.x, top, 1, foot - top))


## Ability [param ability_id]'s cluster about the column's middle [param middle], from
## [param top] down: its head, then its augments into [param column] in the order of [method
## _ordered], each joined to what it hangs from. Returns the foot of its lowest node.
func _build_cluster(
	ability_id: StringName, middle: float, top: float, column: Array[AbilityNode]
) -> float:
	var ability: AbilityDef = Content.ability(ability_id)
	var named: String = ability.display_name if ability != null else String(ability_id)
	var made := AbilityNode.new(ability_id, ability_id, named, true, _tint)
	made.position = Vector2(middle - floorf(made.size.x / 2.0), top)
	_add_node(made)
	_heads.append(made)
	var foot: float = made.position.y + made.size.y
	if ability == null:
		return foot
	var name_foot: float = foot + AbilityNode.NAME_GAP + made.name_label.size.y
	var width: float = floorf(_width / _abilities.size()) - 16
	var lines := PackedStringArray(WindowText.wrap(ability.description, width))
	var summary: Label = WindowText.label("Summary", "\n".join(lines), UiColours.SOFT)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.size.x = width
	summary.position = Vector2(middle - floorf(width / 2), name_foot + 5)
	add_child(summary)
	_summaries.append(summary)
	var bar: float = name_foot + STEM_FOOT
	var first_top: float = bar + 1.0 + DROP
	var stem := Rect2(middle, name_foot + STEM_GAP, 1, bar - name_foot - STEM_GAP + 1.0)
	var placed: Array[Array] = _ordered(ability)
	var firsts: int = 0
	for each: Array in placed:
		if each[1] == 0:
			firsts += 1
	var spots: Dictionary[Vector2i, bool] = {}
	var nth: int = 0
	for each: Array in placed:
		var augment: AugmentDef = each[0]
		var id: StringName = AbilityTree.node_of(ability_id, augment.id)
		var picture: StringName = AugmentPicture.of(augment)
		var augment_node := AbilityNode.new(id, picture, augment.display_name, false, _tint)
		var needed: AbilityNode = null
		var centre: float = middle + (nth - (firsts - 1) / 2.0) * apart
		var rank: int = 0
		if each[1] > 0:
			needed = _by_id.get(AbilityTree.node_of(ability_id, augment.needs), null)
		if needed == null:
			nth += 1
		else:
			centre = needed.position.x + floorf(needed.size.x / 2.0)
			rank = roundi((needed.position.y - first_top) / (needed.size.y + RANK_GAP)) + 1
		while spots.has(Vector2i(roundi(centre), rank)):
			rank += 1
		spots[Vector2i(roundi(centre), rank)] = true
		augment_node.position = Vector2(
			centre - floorf(augment_node.size.x / 2.0),
			first_top + rank * (augment_node.size.y + RANK_GAP)
		)
		_add_node(augment_node)
		column.append(augment_node)
		foot = maxf(foot, augment_node.position.y + augment_node.size.y)
		if needed == null:
			_join(made, augment_node, _drop_rects(stem, bar, centre, augment_node.position.y))
		else:
			var from: float = needed.position.y + needed.size.y
			_join(needed, augment_node, [Rect2(centre, from, 1, augment_node.position.y - from)])
	return foot


## The line from an ability's [param stem] along the [param bar] to [param centre] and down to
## the top of a first augment's frame at [param to].
static func _drop_rects(stem: Rect2, bar: float, centre: float, to: float) -> Array[Rect2]:
	var made: Array[Rect2] = [stem]
	var middle: float = stem.position.x
	if centre < middle:
		made.append(Rect2(centre, bar, middle - centre, 1))
	elif centre > middle:
		made.append(Rect2(middle + 1.0, bar, centre - middle, 1))
	made.append(Rect2(centre, bar + 1.0, 1, to - bar - 1.0))
	return made


func _add_node(made: AbilityNode) -> void:
	made.icon.mouse_entered.connect(_point.bind(made, true))
	made.icon.mouse_exited.connect(_point.bind(made, false))
	made.clicked.connect(press_node)
	made.double_clicked.connect(learn_now)
	add_child(made)
	_by_id[made.node_id] = made
	_nodes.append(made)


func _join(needed: AbilityNode, dependant: AbilityNode, parts: Array[Rect2]) -> void:
	var link: Array = [needed, dependant, parts]
	_joins.append(link)
	_parents[dependant] = link
	var colours: Array[StringName] = []
	for part: Rect2 in parts:
		colours.append(UiColours.EDGE)
	_join_colours.append(colours)


## [param ability]'s augments in the order the tab keeps them: each with how deep it stands, an
## augment that needs another directly after it (and after what else hangs under it), the rest in
## the ability's order.
static func _ordered(ability: AbilityDef) -> Array[Array]:
	var ids: Array[StringName] = []
	for each: AugmentDef in ability.augments:
		ids.append(each.id)
	var placed: Array[Array] = []
	var seen: Dictionary[StringName, bool] = {}
	for each: AugmentDef in ability.augments:
		if each.needs == &"" or not ids.has(each.needs):
			_place(ability, each, 0, placed, seen)
	for each: AugmentDef in ability.augments:  # a need that loops: shown anyway, as a first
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


func _add_tips(tip: UiTip) -> void:
	# A head's name stands outside its node, so it shows the same card; it overlaps no node, but it
	# goes first all the same, as UiTip answers the first control attached that holds the point.
	for head: AbilityNode in _heads:
		tip.attach_card(head.name_label, _card.bind(head.node_id))
	for id: StringName in _by_id:
		tip.attach_card(_by_id[id], _card.bind(id))
	points.add_tips(tip, POINTS_TIP)


## Ends a flash and a roll under way at once: the tab hid before they were over.
func _settle() -> void:
	_sent = &""
	for each: AbilityNode in _nodes:
		each.settle()
	points.settle()
