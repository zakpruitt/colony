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
## The beasts the Ranger's moment waits to see arrive and strike, and the machines the Tinker's,
## by their summons' ids; the totems the Witch Doctor's waits to see arrive and put a status on
## someone (they never strike).
const BEASTS: Array[StringName] = [&"field_mouse", &"hedgehog", &"hawk", &"old_badger"]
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


## Forgets what the last moment saw, as a new one begins.
func clear() -> void:
	_moves_used.clear()
	_actions_used = false
	_summons_came.clear()
	_summons_struck.clear()
	_songs_sung.clear()


## A class's moment, or the statuses': every hero at CLASS_LEVEL, the class's own hero holding its
## path's five nodes.
func _begin_class(moments: ShowcaseMoments, current: StringName) -> void:
	var main: Main = moments.main
	moments.settle_now()
	moments._cut_to_area(AreaTravel.first_area())
	var class_id: StringName = Showcase.CLASS_MOMENTS.get(current, &"")
	stand_up(main, class_id if not Party.STARTING_CLASSES.has(class_id) else &"")
	for hero: Hero in main.simulation.party.heroes:
		moments._set_level(hero, CLASS_LEVEL)
		hero.set_talents([])
		if Showcase.CLASS_MOMENTS.get(current, &"") == hero.class_id:
			var tree: TalentTreeDef = Content.talent_tree(hero.class_id)
			hero.set_talents(tree.path(Showcase.CLASS_PATHS[hero.class_id]).nodes)
	moments._cut_to_depth(CLASS_STAGE, CLASS_STAGE)
	moments.cut_to_fight()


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


## The world draws hero [param id] of [param main] again, as its class now.
static func _redraw(main: Main, id: int) -> void:
	if main.world.character(id) != null:
		main.world._remove(id)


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


## The Ranger's moment: seen once each of [constant BEASTS] has arrived and struck.
func _watch_beasts(moments: ShowcaseMoments, _current: StringName, event: SimEvent) -> void:
	_watch_summons(moments, BEASTS, event)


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
