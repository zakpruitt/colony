class_name HeroTalentsTab
extends Control
## A hero window's Talents tab: the hero's talent tree as a [TalentTreeView], the strip at its foot
## that shows one node in full ([NextStrip]), and the paragon medallions ([ParagonCell]) once the
## hero has paragon points or ranks.
##
## From the top: the unspent talent points in large letters ([code]2 points to spend[/code]), or the
## level that brings the next ([code]Next point at level 6[/code]), with the [code]Reset[/code]
## button at the right (its price on it, and why it cannot be used beside it when it cannot); while
## the question before a reset is asked it takes the place of the points and the button, with its
## two answers. The top row is its own control ([member top_row]): a hero window stands it above
## the part that scrolls, so the question and its answers show however far the tree is scrolled.
##
## Pointing at a node shows its card ([method UiTip.attach_card]): picture, name, kind,
## the whole description and how it stands in words ([method standing]); pointing at a path's rank
## bar tells its XP to the next rank ([method bar_tip]). A click on a node that can
## be taken takes it ([method Simulation.take_talent]), as does the strip's [code]Learn[/code]. A
## reset asks first, at its price, and the question goes when the price changes, a fight starts or
## the tab is hidden, so a reset is never charged at a price the player did not read. Every value is
## read from the simulation at a [method refresh] after anything it reads changed, so nothing goes
## stale across level-ups, commands or a crowded frame, and a still tab formats nothing.

## What the top row is asking, if anything.
enum Asking { NOTHING, RESET }

## How path XP is earned, as a rank bar's tooltip says after its numbers.
const BAR_TIP: String = (
	"Won fights give path XP: one for each node held here, and one each time one of its"
	+ " abilities acts."
)
## The top row's height, and how far down the tree starts: right under the top row.
const TOP_HEIGHT: float = TalentPoints.TOP_HEIGHT
const ROW_HEIGHT: float = TalentPoints.ROW_HEIGHT
## UI pixels between the tree and the strip, the strip and the paragon medallions.
const STRIP_GAP: float = 3.0
const PARAGON_GAP: float = TalentPoints.PARAGON_GAP

## The top row and the paragon medallions, which every Talents tab has; the controls below are
## its.
var points: TalentPoints
## The tree shown: the hero's class's.
var tree: TalentTreeView
## The strip at the foot of the tree.
var strip: NextStrip
## The top row (the points and the reset, or the question and its answers), at the tab's top until
## a hero window moves it above what scrolls.
var top_row: Control
## The line of unspent talent points, or the level of the next, in large letters.
var points_label: Label
## The fresh start's button, its price on it, and why it cannot be used.
var reset_button: UiButton
var reset_reason_label: Label
## The question asked, and its two answers.
var ask_label: Label
var choose_button: UiButton
var not_yet_button: UiButton
## The paragon points waiting ([code]3 paragon points[/code], or when they come), and one
## medallion per stat.
var paragon_label: Label
var paragon_cells: Array[ParagonCell] = []
## How many times the tab has worded what it shows from the hero, ever: a frame where nothing it
## reads changed adds nothing.
var worded: int = 0

var _simulation: Simulation
var _hero_id: int = -1
var _width: float = 0.0
var _base_height: float = 0.0
var _tip: UiTip
## What the tab last worded itself from.
var _read_from: ShownValues = ShownValues.new()


## The tab of hero [param hero_id], [param width] UI pixels wide; [param tip] gives its controls
## their tooltips and its nodes their cards (may be null).
func _init(simulation: Simulation, hero_id: int, width: float, tip: UiTip) -> void:
	name = "TalentsPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simulation = simulation
	_hero_id = hero_id
	_width = width
	_build_top_row()
	var hero: Hero = _hero()
	var tree_def: TalentTreeDef = Content.talent_tree(hero.class_id) if hero != null else null
	if tree_def == null and hero != null and not hero.def().abilities.is_empty():
		# A class that lists abilities has no talent tree: an empty view stands in, so the
		# window's calls on its tree find one.
		tree_def = TalentTreeDef.new()
	var top: float = ROW_HEIGHT
	if tree_def != null:
		tree = TalentTreeView.new(tree_def, width)
		tree.position = Vector2(0, top)
		for each: TalentNode in tree.nodes():
			each.clicked.connect(press_node)
		add_child(tree)
		top += tree.size.y
	var ids: Array[StringName] = []
	if tree != null:
		for each: TalentNode in tree.nodes():
			ids.append(each.ability_id)
	strip = NextStrip.new(width, ids)
	strip.position = Vector2(0, top + STRIP_GAP)
	strip.learn_button.pressed.connect(press_learn)
	add_child(strip)
	_base_height = strip.position.y + strip.size.y
	points.build_paragon(_base_height + PARAGON_GAP)
	paragon_label = points.paragon_label
	paragon_cells = points.paragon_cells
	size = Vector2(width, _base_height)
	custom_minimum_size = size
	_tip = tip
	if tip != null:
		add_tips(tip)


func _draw() -> void:
	points.draw_rule()


func _notification(what: int) -> void:
	# The tab or its window was hidden: a question asked on it is forgotten, never answered later
	# at a price or a choice the player cannot see.
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		points.forget()


## The tab's height without the paragon medallions: the top row, the tree and the strip. A hero
## window is made this tall; once medallions show, the tab scrolls in a room too short for them.
func base_height() -> float:
	return _base_height


## Brings everything up to date with the hero, when anything it reads changed, and runs the
## pulses and flashes on by [param delta] seconds. The window calls it on every advance.
func refresh(delta: float) -> void:
	var hero: Hero = _hero()
	if hero == null or tree == null:
		return
	if _hero_changed(hero):
		worded += 1
		tree.show_hero(hero)
		if points.asked == TalentPoints.Ask.RESET and not points.reset_still_stands(hero):
			points.forget()  # in a fight, too poor, or the price is not the one asked
		if not is_visible_in_tree():
			points.forget()
		_refresh_top(hero)
		_refresh_strip(hero)
		_refresh_paragon(hero)
	tree.advance(delta)
	strip.advance(delta)
	points.advance(delta)


## What a click on node [param ability_id] does: one the hero can take now is taken; any other
## does nothing (its card says why).
func press_node(ability_id: StringName) -> void:
	var hero: Hero = _hero()
	if hero == null or tree == null or not tree.has_ability(ability_id) or not is_visible_in_tree():
		return
	tree.refresh(hero, 0.0)  # what the simulation says now, not at the last frame
	points.forget()
	if tree.state_of(ability_id) == TalentNode.State.AVAILABLE:
		_simulation.take_talent(hero.id, ability_id)
	refresh(0.0)


## The strip's [code]Learn[/code]: as a click on the node it shows.
func press_learn() -> void:
	if strip.ability_id != &"":
		press_node(strip.ability_id)


## The question's [code]Reset[/code] answer: sends the fresh start asked about.
func confirm() -> void:
	var hero: Hero = _hero()
	if hero == null or not is_visible_in_tree():
		points.forget()
		return
	if points.asked == TalentPoints.Ask.RESET and points.reset_still_stands(hero):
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
	if hero == null or not is_visible_in_tree() or not reset_reason(hero).is_empty():
		return
	points.ask_reset(hero)
	refresh(0.0)


## Puts one of the hero's paragon points into the stat of cell [param index] (0-based), if it has
## one and the tab shows. A click on the medallion and the number keys call it.
func spend_paragon(index: int) -> void:
	points.spend_paragon(index)


## Starts the flash of the cell of stat position [param index] (a point just went in).
func flash_paragon(index: int) -> void:
	points.flash_paragon(index)


## What the top row is asking.
func asking() -> Asking:
	return Asking.RESET if points.asked == TalentPoints.Ask.RESET else Asking.NOTHING


## The node of [param ability_id], or null.
func node(ability_id: StringName) -> TalentNode:
	return tree.node(ability_id) if tree != null else null


## The tree's view.
func tree_view() -> TalentTreeView:
	return tree


## Why the hero cannot have a fresh start now ([code]Nothing to reset[/code],
## [code]In a fight[/code], [code]Not enough gold[/code]), or "" when it can.
func reset_reason(hero: Hero) -> String:
	return points.reset_reason(hero)


## How node [param ability_id] stands for [param hero], in words: [code]Learned[/code],
## [code]Click to learn[/code], or each thing it waits for, one a line, in this order: the node
## above it ([code]Take Whirlwind first[/code]; for a tier-3 node,
## [code]Take Bloodthirst or Reckless Swing first[/code]), its path's rank
## ([code]Rank 5 in Guardian opens this (now rank 3)[/code]) and a point
## ([code]No points: the next comes at level 12[/code]).
static func standing(hero: Hero, ability_id: StringName) -> String:
	var tree_def: TalentTreeDef = Content.talent_tree(hero.class_id)
	if tree_def == null or not tree_def.has_node(ability_id):
		return ""
	var taken: Array[StringName] = hero.talents()
	if taken.has(ability_id):
		return "Learned"
	if hero.can_take(ability_id):
		return "Click to learn"
	var waits: Array[String] = []
	if not tree_def.open_nodes(taken).has(ability_id):
		var names: Array[String] = []
		for before: StringName in tree_def.needs(ability_id):
			names.append(Content.ability(before).display_name)
		waits.append("Take %s first" % " or ".join(PackedStringArray(names)))
	var needed: int = RankStanding.short_of(hero, ability_id, tree_def)
	if needed > 0:
		var path: int = tree_def.path_of(ability_id)
		var named: String = tree_def.path(path).display_name
		var rank: int = hero.ranks.rank(path, tree_def)
		waits.append("Rank %d in %s opens this (now rank %d)" % [needed, named, rank])
	if hero.talent_points() <= 0:
		var earned: int = TalentRules.talent_points_at(hero.level)
		if earned >= Hero.TALENT_POINTS:
			waits.append("No points left")
		else:
			var next: int = (earned + 1) * Hero.TALENT_EVERY
			waits.append("No points: the next comes at level %d" % next)
	return "\n".join(PackedStringArray(waits))


## True when the only thing [param hero] waits for before it can take [param ability_id] is its
## path's rank: the node above it is taken and a point waits.
static func held_by_rank(hero: Hero, ability_id: StringName) -> bool:
	var tree_def: TalentTreeDef = Content.talent_tree(hero.class_id)
	if tree_def == null or not tree_def.has_node(ability_id) or hero.talent_points() <= 0:
		return false
	if not tree_def.open_nodes(hero.talents()).has(ability_id):
		return false
	return RankStanding.short_of(hero, ability_id, tree_def) > 0


## How far [param hero]'s path of [param ability_id] has come toward its next rank, as the rank
## bar says it ([method RankStanding.progress]): [code]6 of 28 XP to rank 4[/code].
static func rank_progress(hero: Hero, ability_id: StringName) -> String:
	var tree_def: TalentTreeDef = Content.talent_tree(hero.class_id)
	if tree_def == null or not tree_def.has_node(ability_id):
		return ""
	return RankStanding.of(hero, tree_def.path_of(ability_id), tree_def).progress()


## The tooltip of path [param path]'s rank bar for [param hero]: [code]Guardian rank 3: 6 of 28
## XP to rank 4.[/code], or at the top [code]Guardian rank 10, the top rank.[/code], then how path
## XP is earned ([constant BAR_TIP]).
static func bar_tip(hero: Hero, path: int) -> String:
	var tree_def: TalentTreeDef = Content.talent_tree(hero.class_id)
	if tree_def == null or tree_def.path(path) == null:
		return ""
	var stood: RankStanding = RankStanding.of(hero, path, tree_def)
	var named: String = tree_def.path(path).display_name
	var where: String = "%s rank %d, the top rank." % [named, stood.rank]
	if not stood.top:
		where = "%s rank %d: %s." % [named, stood.rank, stood.progress()]
	return "%s %s" % [where, BAR_TIP]


## The palette colour [method standing] is shown in for [param hero]'s node [param ability_id].
static func standing_colour(hero: Hero, ability_id: StringName) -> StringName:
	if Content.talent_tree(hero.class_id) == null:
		return &"silver"
	if hero.talents().has(ability_id):
		return &"green"
	if hero.can_take(ability_id):
		return &"yellow"
	return &"steel"


## Ability [param ability_id]'s kind in words: [code]Action, every 8 s[/code] or
## [code]Passive[/code].
static func kind_text(ability_id: StringName) -> String:
	var ability: AbilityDef = Content.ability(ability_id)
	if ability == null:
		return ""
	if ability.is_action():
		return "Action, every %s s" % HeroWindow.tiles(ability.cooldown)
	return "Passive"


## The path that names [param hero]: the one where it holds the most nodes (a tie goes to the
## earlier path), or -1 with no node and for a class that lists abilities, which has no paths.
static func path_index(hero: Hero) -> int:
	if not hero.def().abilities.is_empty():
		return -1
	var tree_def: TalentTreeDef = Content.talent_tree(hero.class_id)
	return tree_def.main_path(hero.talents()) if tree_def != null else -1


## The name of the path that names [param hero] ([method path_index]), or "" with no node.
static func path_name(hero: Hero) -> String:
	var tree_def: TalentTreeDef = Content.talent_tree(hero.class_id)
	var on: int = path_index(hero)
	return tree_def.path(on).display_name if tree_def != null and on >= 0 else ""


## [param hero]'s class, and the path that names it once it holds a node
## ([code]Knight, Berserker[/code]).
static func title(hero: Hero) -> String:
	var walked: String = path_name(hero)
	var name_text: String = hero.def().display_name
	return name_text if walked.is_empty() else "%s, %s" % [name_text, walked]


## Gives every control of the tab its tooltip, one plain sentence each, and every node its card.
func add_tips(tip: UiTip) -> void:
	if tree != null:
		for each: TalentNode in tree.nodes():
			tip.attach_card(each.slot, _card.bind(each.ability_id))
		for i: int in tree.banners.size():
			var text: String = (
				"The %s path: its nodes open from the top down." % tree.tree.path(i).display_name
			)
			tip.attach(tree.banners[i], text)
			tip.attach(tree.path_labels[i], text)
			tip.attach(tree.banners[i].rank_bar, _bar_tip.bind(i))
	tip.attach(strip.learn_button, "Learn it now.")
	points.add_tips(tip, "Talent points come with every second level: spend them here.")


# --- Reading and showing -------------------------------------------------------


func _hero() -> Hero:
	return _simulation.party.hero(_hero_id) if _simulation != null else null


## True when anything the tab words itself from has changed since it last did: the hero's level,
## nodes, points, path ranks and paragon ranks, the gold and a fight (a reset's price and reason),
## the question asked, the node under the mouse and whether the tab shows.
func _hero_changed(hero: Hero) -> bool:
	_read_from.begin()
	_read_from.see(hero.level)
	_read_from.see(hero.talent_points())
	_read_from.see(hero.talents_changed)
	_read_from.see(hero.paragon_points())
	for path: int in tree.banners.size():
		_read_from.see(hero.ranks.xp(path))
	for cell: ParagonCell in paragon_cells:
		_read_from.see(hero.paragon_rank(Content.training(cell.id).stat))
	_read_from.see(_simulation.party.gold)
	_read_from.see(_simulation.expedition.battle != null)
	_read_from.see(points.asked)
	_read_from.see(points.asked_price)
	_read_from.see(tree.hovered())
	_read_from.see(is_visible_in_tree())
	return _read_from.changed()


## The tooltip of path [param path]'s rank bar, read as it shows.
func _bar_tip(path: int) -> String:
	var hero: Hero = _hero()
	return bar_tip(hero, path) if hero != null else ""


## Node [param ability_id]'s card: its picture, name, kind, description and standing.
func _card(ability_id: StringName) -> UiTip.Card:
	var made := UiTip.Card.new()
	var ability: AbilityDef = Content.ability(ability_id)
	var hero: Hero = _hero()
	if ability == null or hero == null:
		return null
	made.picture_id = ability_id
	made.title = ability.display_name
	made.kind = kind_text(ability_id)
	made.body = ability.description
	made.stand = standing(hero, ability_id)
	made.stand_colour = standing_colour(hero, ability_id)
	return made


func _build_top_row() -> void:
	points = TalentPoints.new(_simulation, _hero_id, _width, self)
	top_row = points.top_row
	points_label = points.points_label
	reset_button = points.reset_button
	reset_reason_label = points.reset_reason_label
	ask_label = points.ask_label
	choose_button = points.choose_button
	not_yet_button = points.not_yet_button
	reset_button.pressed.connect(press_reset)
	choose_button.pressed.connect(confirm)
	not_yet_button.pressed.connect(cancel)


## The top row: the points and the reset, or the question and its answers.
func _refresh_top(hero: Hero) -> void:
	var text: String = TalentPoints.points_text(hero, tree.nodes().size())
	points.show_top(hero, text, &"yellow" if hero.talent_points() > 0 else &"steel")


## The strip: the node under the mouse; with none, the first the hero can take now; with none of
## those, the first held shut only by its path's rank, with how far the rank has to go; with none
## of those either, the first not yet taken. It says the first thing a node waits for (its card
## says them all).
func _refresh_strip(hero: Hero) -> void:
	var shown: StringName = tree.hovered()
	var stand: String = ""
	if shown == &"":
		shown = _first(hero.can_take)
	if shown == &"":
		shown = _first(func(id: StringName) -> bool: return held_by_rank(hero, id))
		if shown != &"":
			stand = rank_progress(hero, shown)
	if shown == &"":
		shown = _next_on_the_way(hero)
	if stand.is_empty():
		stand = standing(hero, shown).get_slice("\n", 0)
	var showing: TalentNode = tree.node(shown)
	strip.show_node(
		shown,
		stand,
		standing_colour(hero, shown),
		showing.slot.state() if showing != null else UiIcon.State.LOCKED,
		hero.can_take(shown) and is_visible_in_tree()
	)


## The first node of the tree, path by path, for which [param test] (given its id) is true, or &"".
func _first(test: Callable) -> StringName:
	for each: TalentNode in tree.nodes():
		if test.call(each.ability_id):
			return each.ability_id
	return &""


## The first node of the tree, path by path, that [param hero] has not taken, or the last node when
## it holds them all.
func _next_on_the_way(hero: Hero) -> StringName:
	var all: Array[TalentNode] = tree.nodes()
	var taken: Array[StringName] = hero.talents()
	for each: TalentNode in all:
		if not taken.has(each.ability_id):
			return each.ability_id
	return all[all.size() - 1].ability_id if not all.is_empty() else &""


func _refresh_paragon(hero: Hero) -> void:
	var tall: float = points.show_paragon(hero, _base_height)
	if size.y != tall:
		size = Vector2(_width, tall)
		custom_minimum_size = size
		queue_redraw()
