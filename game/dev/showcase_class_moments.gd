class_name ShowcaseClassMoments
extends RefCounted
## The class moments of the [Showcase]: how each begins and how it is known to have been seen,
## for the rows of [constant Showcase.ROWS] that name them (&"x" calls [code]_begin_x[/code] or
## [code]_watch_x[/code] here, before [ShowcaseMoments] is asked), and the stand-in that takes
## the mage's place (a recruited healer's, the cleric's). [ShowcaseMoments] hands each call
## itself and reads [member seen] after a watch.

## In a class's moment: the heroes' level, how many different moves
## the class's hero's abilities make (an action's among them) before its moment is seen, and the
## stage of the fight.
const CLASS_LEVEL: int = 14
const CLASS_MOVES_SEEN: int = 2
const CLASS_STAGE: int = 2
## The hero a stand-in takes the place of (the mage): a second cleric while two clerics mend a
## wanderer, and in a class's moment a hero of a class the party does not start with.
const STAND_IN: int = 3
## The hero a recruited healer stands in for in its moment (the cleric), as it goes down in a
## cleric's place.
const HEALER_STAND_IN: int = 4
## The machines the Tinker's moment waits to see arrive and strike, by their summons' ids; the
## totems the Witch Doctor's waits to see arrive and put a status on someone (they never strike).
## The trees' moment: the class of four abilities whose tab it opens, the level its hero stands
## at, the node it takes and the seconds before the click on it and before Learn.
const TREES_CLASS: StringName = &"ranger"
const TREES_LEVEL: int = 6
const TREES_NODE: StringName = &"longshot.split_shaft"
const TREES_CLICK: float = 0.15
const TREES_LEARN: float = 0.4
## A fight of fewer monsters than this is ended in the moment of a class of four abilities, so an
## ability that waits for two enemies is seen.
const TREES_MONSTERS: int = 2
const MACHINES: Array[StringName] = [&"gun_turret", &"flame_turret", &"spark_coil", &"siege_cannon"]
const TOTEMS: Array[StringName] = [
	&"healing_totem", &"hex_totem", &"ward_totem", &"war_totem", &"great_totem"
]

## Set by a watch once its moment has been seen.
var seen: bool = false
## A class's moment: the moves of the abilities its hero has used so far, and whether
## one was an action.
var _moves_used: Dictionary[StringName, bool] = {}
var _actions_used: bool = false
## The hero a stand-in stands in for, while it does; null otherwise.
var _stood_down: Hero = null
## A summons' moment: the summons seen to arrive (their ids to their kinds), and the kinds seen
## acting (striking, or for totems putting on a status).
var _summons_came: Dictionary[int, StringName] = {}
var _summons_struck: Dictionary[StringName, bool] = {}
## The songs' moment: the actions the singer has used.
var _songs_sung: Dictionary[StringName, bool] = {}
## The moment of a class of four abilities: those its hero has used.
var _abilities_used: Dictionary[StringName, bool] = {}
## The trees' moment: 0 before the click on its node, 1 once clicked, 2 once Learn is pressed.
var _tree_step: int = 0


## Forgets what the last moment saw, as a new one begins.
func clear() -> void:
	_moves_used.clear()
	_actions_used = false
	_summons_came.clear()
	_summons_struck.clear()
	_songs_sung.clear()
	_abilities_used.clear()


## A class's moment, or the statuses': every hero at CLASS_LEVEL, the class's own hero holding its
## path's five nodes, or, for a class of four abilities, every node at the level that pays for
## the last.
func _begin_class(moments: ShowcaseMoments, current: StringName) -> void:
	var main: Main = moments.main
	moments.settle_now()
	moments._cut_to_area(AreaTravel.first_area())
	var class_id: StringName = Showcase.CLASS_MOMENTS.get(current, &"")
	stand_up(main, class_id if not Party.STARTING_CLASSES.has(class_id) else &"")
	for hero: Hero in main.simulation.party.heroes:
		moments._set_level(hero, CLASS_LEVEL)
		hero.set_talents([])
		if class_id != hero.class_id:
			continue
		if not hero.def().abilities.is_empty():
			moments._set_level(hero, AbilityTree.last_paying_level())
			hero.set_talents(AbilityTree.nodes(hero.def()))
		else:
			var tree: TalentTreeDef = Content.talent_tree(hero.class_id)
			hero.set_talents(tree.path(Showcase.CLASS_PATHS[hero.class_id]).nodes)
	moments._cut_to_depth(CLASS_STAGE, CLASS_STAGE)
	moments.cut_to_fight()


## The trees' moment: the Ranger stands in at TREES_LEVEL holding nothing, its window open on its
## Talents tab, out of a fight.
func _begin_trees(moments: ShowcaseMoments, _current: StringName) -> void:
	var main: Main = moments.main
	moments.settle_now()
	stand_up(main, TREES_CLASS)
	var hero: Hero = main.simulation.party.hero(STAND_IN)
	moments._set_level(hero, TREES_LEVEL)
	hero.set_talents([])
	_tree_step = 0
	main.hud.hero_windows.close_all()
	main.hud.hero_windows.open(STAND_IN, HeroWindow.Page.TALENTS)


## A hero of [param class_id] stands in for the mage of [param main]'s party (a second cleric, so
## two mend a wanderer; a recruited class, in its moment), or for its cleric if it is a recruited
## healer; with &"" the hero stood down is back. The world draws the hero again as its class.
func stand_up(main: Main, class_id: StringName) -> void:
	var heroes: Array[Hero] = main.simulation.party.heroes
	var for_id: int = _stands_in_for(class_id)
	if _stood_down != null:
		var back: int = _place_of(heroes, _stood_down.id)
		if back < 0 or (_stood_down.id == for_id and heroes[back].class_id == class_id):
			return
		heroes[back] = _stood_down
		_stood_down = null
		_redraw(main, heroes[back].id)
	if class_id == &"":
		return
	var at: int = _place_of(heroes, for_id)
	if at < 0 or heroes[at].class_id == class_id:
		return
	_stood_down = heroes[at]
	var made := Hero.new(for_id, Content.hero_class(class_id))
	made.upgrades = main.simulation.party.upgrades
	heroes[at] = made
	_redraw(main, for_id)


## The id of the hero a hero of [param class_id] stands in for.
static func _stands_in_for(class_id: StringName) -> int:
	var def: HeroClassDef = Content.hero_class(class_id)
	var recruited: bool = def != null and not Party.STARTING_CLASSES.has(class_id)
	return HEALER_STAND_IN if recruited and def.role == HeroClassDef.Role.HEALER else STAND_IN


## The place of the hero [param id] in [param heroes], or -1.
static func _place_of(heroes: Array[Hero], id: int) -> int:
	for i: int in heroes.size():
		if heroes[i].id == id:
			return i
	return -1


## The world draws hero [param id] of [param main] again, as its class now, and its window shows
## that class's tabs.
static func _redraw(main: Main, id: int) -> void:
	if main.world.character(id) != null:
		main.world._remove(id)
	var shown: HeroWindow = main.hud.hero_windows.window_of(id)
	var hero: Hero = main.simulation.party.hero(id)
	if shown != null and hero != null:
		shown.show_hero(hero)


func _watch_class(moments: ShowcaseMoments, current: StringName, event: SimEvent) -> void:
	var main: Main = moments.main
	if event == null or event.kind != SimEvent.Kind.ABILITY_USED:
		return
	var ability: AbilityDef = Content.ability(event.ability_id)
	var hero: Hero = main.simulation.party.hero(event.source_id)
	if ability == null or hero == null or not main.world.may_animate(event):
		return
	if hero.class_id == Showcase.CLASS_MOMENTS[current]:
		_moves_used[ability.move] = true
		_actions_used = _actions_used or ability.is_action()
		if _actions_used and _moves_used.size() >= CLASS_MOVES_SEEN:
			seen = true


## The moment of a class of four abilities: seen once its hero has used each of the four. Until
## then the party is never out of a fight: one of fewer than [constant TREES_MONSTERS] monsters is
## ended, and the next is cut to at once, with no walk to it.
func _watch_abilities(moments: ShowcaseMoments, current: StringName, event: SimEvent) -> void:
	var main: Main = moments.main
	var hero: Hero = main.simulation.party.hero(STAND_IN)
	if hero == null or hero.class_id != Showcase.CLASS_MOMENTS[current]:
		return
	if event == null:
		var expedition: Expedition = main.simulation.expedition
		var battle: Battle = expedition.battle
		var few: bool = battle != null and battle.monsters.size() < TREES_MONSTERS
		if not seen and (few or expedition.state != Expedition.State.FIGHTING):
			moments.settle_now()
			moments.cut_to_fight()
		return
	var used: bool = event.kind == SimEvent.Kind.ABILITY_USED and event.source_id == STAND_IN
	if used and main.world.may_animate(event):
		_abilities_used[event.ability_id] = true
	seen = true
	for id: StringName in hero.def().abilities:
		seen = seen and _abilities_used.has(id)


## The trees' moment: a click on [constant TREES_NODE] after [constant TREES_CLICK] seconds,
## Learn after [constant TREES_LEARN]; seen once the node is taken and shows so on the tab.
func _watch_trees(moments: ShowcaseMoments, _current: StringName, event: SimEvent) -> void:
	var main: Main = moments.main
	var shown: HeroWindow = main.hud.hero_windows.window_of(STAND_IN)
	var tab: HeroAbilitiesTab = shown.abilities if shown != null else null
	if tab == null or event != null:
		return
	if _tree_step == 0 and moments._moment_time >= TREES_CLICK:
		tab.press_node(TREES_NODE)
		_tree_step = 1
	elif _tree_step == 1 and moments._moment_time >= TREES_LEARN:
		tab.confirm()
		_tree_step = 2
	var node: AbilityNode = tab.node(TREES_NODE)
	seen = _tree_step == 2 and node != null and node.state() == AbilityNode.State.TAKEN


## The Tinker's moment: seen once each of [constant MACHINES] has arrived and struck.
func _watch_machines(moments: ShowcaseMoments, _current: StringName, event: SimEvent) -> void:
	_watch_summons(moments, MACHINES, event)


## The Witch Doctor's moment: seen once each of [constant TOTEMS] has arrived and put a status
## on someone.
func _watch_totems(moments: ShowcaseMoments, _current: StringName, event: SimEvent) -> void:
	_watch_summons(moments, TOTEMS, event, SimEvent.Kind.STATUS_BEGAN)


## Seen once a summon of each id in [param wanted] has arrived and sent an event of
## [param acting] (struck, unless told otherwise).
func _watch_summons(
	moments: ShowcaseMoments,
	wanted: Array[StringName],
	event: SimEvent,
	acting: SimEvent.Kind = SimEvent.Kind.HIT
) -> void:
	var main: Main = moments.main
	var battle: Battle = main.simulation.expedition.battle
	if event == null or battle == null or not main.world.may_animate(event):
		return
	if event.kind == SimEvent.Kind.SUMMONED:
		var summon: Combatant = battle.combatant(event.target_id)
		if summon != null:
			_summons_came[summon.id] = summon.def_id
	elif event.kind == acting and _summons_came.has(event.source_id):
		_summons_struck[_summons_came[event.source_id]] = true
	seen = true
	for id: StringName in wanted:
		seen = seen and _summons_struck.has(id)


## The Bard's moment: seen once the singer has used every action of its path, and on one frame
## every hero standing in the fight shows each status those songs put on the party.
func _watch_songs(moments: ShowcaseMoments, current: StringName, event: SimEvent) -> void:
	var main: Main = moments.main
	var battle: Battle = main.simulation.expedition.battle
	var singer: Hero = main.simulation.party.hero(STAND_IN)
	if battle == null or singer == null or singer.class_id != Showcase.CLASS_MOMENTS[current]:
		return
	if event != null:
		var used: bool = event.kind == SimEvent.Kind.ABILITY_USED and event.source_id == STAND_IN
		if used and main.world.may_animate(event):
			_songs_sung[event.ability_id] = true
		return
	var wanted: Dictionary[AbilityEffect.Status, bool] = {}
	for id: StringName in singer.talents():
		var ability: AbilityDef = Content.ability(id)
		if ability.is_action() and not _songs_sung.has(id):
			return
		for effect: AbilityEffect in ability.effects:
			if effect.does == AbilityEffect.Does.STATUS:
				if effect.lands == AbilityEffect.Lands.ALLIES:
					wanted[effect.status] = true
	var marks: StatusMarks = main.effects.ability_effects.marks
	for hero: Combatant in battle.heroes:
		if not hero.is_alive():
			continue
		var shown: Array[int] = marks.shown(hero.id)
		for status: AbilityEffect.Status in wanted:
			if not shown.has(int(status)):
				return
	seen = true


func _watch_statuses(moments: ShowcaseMoments, _current: StringName, event: SimEvent) -> void:
	if event != null:
		return
	var found: Dictionary[int, bool] = {}
	var marks: StatusMarks = moments.main.effects.ability_effects.marks
	for id: int in marks.book.fighters():
		for kind: int in marks.shown(id):
			found[kind] = true
	if found.size() == AbilityEffect.Status.size():
		seen = true
