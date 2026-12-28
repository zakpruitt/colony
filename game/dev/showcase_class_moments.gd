class_name ShowcaseClassMoments
extends RefCounted
## The class moments of the [Showcase]: how each begins and how it is known to have been seen,
## for the rows of [method Showcase.rows] that name them (&"x" calls [code]_begin_x[/code] or
## [code]_watch_x[/code] here, before [ShowcaseMoments] is asked), and the stand-in that takes
## the place of the hero of its role. [ShowcaseMoments] hands each call itself and reads
## [member seen] after a watch.

## In a class's moment: the heroes' level, the stage of the fight, and the fewest monsters in it (a
## fight of fewer is ended, so an ability that waits for two enemies is seen).
const CLASS_LEVEL: int = 14
const CLASS_STAGE: int = 2
const CLASS_MONSTERS: int = 2
## What an ability used on a hurt ally waits for ([member AbilityDef.condition]).
const FOR_A_HURT_ALLY: Array[AbilityDef.Condition] = [
	AbilityDef.Condition.ALLY_BELOW, AbilityDef.Condition.OTHER_ALLY_BELOW
]
## The share of its health a hero keeps at each blow on it, until it has used the ability that waits
## for damage kept: the monsters of CLASS_STAGE hit it for next to nothing.
const KEPT_A_BLOW: float = 0.12
## The hero a second cleric takes the place of while two clerics mend a wanderer (the bard).
const SECOND_CLERIC_FOR: int = 3
## The trees' moment: the class of four abilities whose tab it opens, the level its hero stands
## at, the node it takes and the seconds before the click on it and before Learn.
const TREES_CLASS: StringName = &"tinker"
const TREES_LEVEL: int = 6
const TREES_NODE: StringName = &"gadget_lob.cluster"
const TREES_CLICK: float = 0.15
const TREES_LEARN: float = 0.4
## Set by a watch once its moment has been seen.
var seen: bool = false
## The hero a stand-in stands in for, while it does; null otherwise.
var _stood_down: Hero = null
## A class's moment: the class (&"" in the statuses'), and the abilities its hero has used so far.
var _class_shown: StringName = &""
var _abilities_used: Dictionary[StringName, bool] = {}
## The trees' moment: 0 before the click on its node, 1 once clicked, 2 once Learn is pressed.
var _tree_step: int = 0


## Forgets what the last moment saw, as a new one begins.
func clear() -> void:
	_abilities_used.clear()


## A class's moment, or the statuses': every hero at CLASS_LEVEL, the class's own hero holding
## every node at the level that pays for the last.
func _begin_class(moments: ShowcaseMoments, current: StringName) -> void:
	var main: Main = moments.main
	moments.cuts.settle_now()
	moments.cuts.cut_to_area(AreaTravel.first_area())
	_class_shown = Showcase.class_of(current)
	stand_up(main, _class_shown if not Party.STARTING_CLASSES.has(_class_shown) else &"")
	for hero: Hero in main.simulation.party.heroes:
		moments.cuts.set_level(hero, CLASS_LEVEL)
		hero.set_talents([])
		if hero.class_id == _class_shown:
			moments.cuts.set_level(hero, AbilityTree.last_paying_level())
			hero.set_talents(AbilityTree.nodes(hero.def()))
	moments.cuts.cut_to_depth(CLASS_STAGE, CLASS_STAGE)
	moments.cuts.cut_to_fight()


## The trees' moment: the Tinker stands in at TREES_LEVEL holding nothing, its window open on its
## Talents tab, out of a fight.
func _begin_trees(moments: ShowcaseMoments, _current: StringName) -> void:
	var main: Main = moments.main
	moments.cuts.settle_now()
	stand_up(main, TREES_CLASS)
	var hero: Hero = _hero_of(main, TREES_CLASS)
	moments.cuts.set_level(hero, TREES_LEVEL)
	hero.set_talents([])
	_tree_step = 0
	main.hud.hero_windows.close_all()
	main.hud.hero_windows.open(hero.id, HeroWindow.Page.TALENTS)


## The Talents tab of the trees' moment's hero, or null while it has no window.
static func trees_tab(main: Main) -> HeroAbilitiesTab:
	var hero: Hero = _hero_of(main, TREES_CLASS)
	var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id) if hero != null else null
	return shown.abilities if shown != null else null


## A hero of [param class_id], a class the party does not start with, stands in for the hero of its
## role in [param main]'s party, at its level; a second cleric, so that two mend a wanderer, for
## [constant SECOND_CLERIC_FOR]. With &"" the hero stood down is back. The world draws the hero
## again as its class.
func stand_up(main: Main, class_id: StringName) -> void:
	var heroes: Array[Hero] = main.simulation.party.heroes
	if _stood_down != null:
		var back: int = _place_of(heroes, _stood_down.id)
		if back < 0 or heroes[back].class_id == class_id:
			return
		heroes[back] = _stood_down
		_stood_down = null
		_redraw(main, heroes[back].id)
	if class_id == &"":
		return
	var for_id: int = _stands_in_for(class_id)
	var at: int = _place_of(heroes, for_id)
	if at < 0 or heroes[at].class_id == class_id:
		return
	_stood_down = heroes[at]
	var made := Hero.new(for_id, Content.hero_class(class_id))
	made.upgrades = main.simulation.party.upgrades
	made.level = _stood_down.level
	made.xp = _stood_down.xp
	made.health = made.max_health()
	heroes[at] = made
	_redraw(main, for_id)


## The id of the hero a hero of [param class_id] stands in for: the starter who has its role (a new
## party's ids follow [constant Party.STARTING_CLASSES]).
static func _stands_in_for(class_id: StringName) -> int:
	if Party.STARTING_CLASSES.has(class_id):
		return SECOND_CLERIC_FOR
	var role: HeroClassDef.Role = Content.hero_class(class_id).role
	for i: int in Party.STARTING_CLASSES.size():
		if Content.hero_class(Party.STARTING_CLASSES[i]).role == role:
			return i + 1
	return -1


## The hero of [param class_id] going down in [param main]'s party, or null.
static func _hero_of(main: Main, class_id: StringName) -> Hero:
	for hero: Hero in main.simulation.party.heroes:
		if hero.class_id == class_id:
			return hero
	return null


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
		main.world.cast.remove(id)
	var shown: HeroWindow = main.hud.hero_windows.window_of(id)
	var hero: Hero = main.simulation.party.hero(id)
	if shown != null and hero != null:
		shown.show_hero(hero)


## A class's moment: seen once its hero has used each of its four abilities. Until then the party
## is never out of a fight: one of fewer than [constant CLASS_MONSTERS] monsters is ended, and the
## next is cut to at once, with no walk to it.
func _watch_abilities(moments: ShowcaseMoments, _current: StringName, event: SimEvent) -> void:
	var main: Main = moments.main
	var hero: Hero = _hero_of(main, _class_shown)
	if hero == null:
		return
	if event == null:
		var expedition: Expedition = main.simulation.expedition
		var battle: Battle = expedition.battle
		var few: bool = battle != null and battle.monsters.size() < CLASS_MONSTERS
		if not seen and (few or expedition.state != Expedition.State.FIGHTING):
			moments.cuts.settle_now()
			moments.cuts.cut_to_fight()
		elif battle != null:
			_hurt_one_for(hero, battle)
		return
	if event.target_id == hero.id and event.kind in [SimEvent.Kind.HIT, SimEvent.Kind.MISSED]:
		_keep_more(hero, main.simulation.expedition.battle)
	var used: bool = event.kind == SimEvent.Kind.ABILITY_USED and event.source_id == hero.id
	if used and main.world.may_animate(event):
		_abilities_used[event.ability_id] = true
	seen = true
	for id: StringName in hero.def().abilities:
		seen = seen and _abilities_used.has(id)


## Until each ability of [param hero]'s that is for a hurt ally has been used, the first of its
## allies in [param battle] has no more than half its health.
func _hurt_one_for(hero: Hero, battle: Battle) -> void:
	for id: StringName in hero.def().abilities:
		var waits: bool = Content.ability(id).condition in FOR_A_HURT_ALLY
		if waits and not _abilities_used.has(id):
			var first: Combatant = battle.heroes[0]
			if first.id == hero.id:
				first = battle.heroes[1]
			first.health = mini(first.health, first.max_health / 2)


## A blow has come at [param hero] in [param battle]: it keeps [constant KEPT_A_BLOW] more, if one
## of its abilities still waits for that.
func _keep_more(hero: Hero, battle: Battle) -> void:
	var fighter: Combatant = battle.combatant(hero.id) if battle != null else null
	for id: StringName in hero.def().abilities:
		var waits: bool = Content.ability(id).condition == AbilityDef.Condition.KEPT_AT_LEAST
		if fighter != null and waits and not _abilities_used.has(id):
			var kept: int = fighter.memory.kept + roundi(fighter.max_health * KEPT_A_BLOW)
			fighter.memory.kept = mini(kept, fighter.max_health)


## The trees' moment: a click on [constant TREES_NODE] after [constant TREES_CLICK] seconds,
## Learn after [constant TREES_LEARN]; seen once the node is taken and shows so on the tab.
func _watch_trees(moments: ShowcaseMoments, _current: StringName, event: SimEvent) -> void:
	var tab: HeroAbilitiesTab = trees_tab(moments.main)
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
