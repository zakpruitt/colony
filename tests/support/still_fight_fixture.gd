class_name StillFightFixture
extends HudFixture
## A test of what one use of an ability paints, read pixel by pixel and by place: one hero against
## five monsters that stand still and cannot fall, nobody else doing anything ([method _face_off]),
## the drawers following a hundredth of a second at a time ([method _play_on]). The hero stands to
## the left of the monster it aims at, so "behind the target" is to its right.

const Sparks = preload("res://game/effects/cast_sparks.gd")
## A step of the play, and the simulation's tick, in seconds of the game.
const FRAME: float = 0.01
const TICK: float = 0.1

var _hero: Hero
var _drawer: ClassDrawer
var _sparks: Sparks
var _battle: Battle
## The hero and the monster it aims at, as the battle has them, and the tiles between them.
var _user: Combatant
var _aim: Combatant
var _apart: float = 1.6
## Game seconds played into the tick under way.
var _into: float = 0.0


func before_each() -> void:
	super()
	_sim = Simulation.new(175)
	_build_world()
	_frame(0)
	var five: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 5
	assert_true(step_until(_sim, five, 20000))
	_frame(0)
	_frame(1)
	_sparks = _world.class_drawers._sparks
	_into = 0.0
	_apart = 1.6


## Puts [param class_id]'s hero, holding [param skill] and [param augments] of it, in the fight,
## [member _apart] tiles left of the first monster that flies or not, by [param flying]; the other
## monsters stand to its right, the other heroes far to the left. The play starts on a whole tick,
## so two casts one after the other are told alike.
func _face_off(
	class_id: StringName, skill: StringName, flying: bool, augments: Array[StringName] = []
) -> void:
	_hero = stand_in(_sim.party, class_id)
	var nodes: Array[StringName] = []
	if skill != _hero.def().abilities[0]:
		nodes.append(skill)
	for augment: StringName in augments:
		nodes.append(AbilityTree.node_of(skill, augment))
	_hero.set_talents(nodes)
	_drawer = _world.class_drawers.drawer(class_id)
	_drawer.clear()
	_drawer.recording = true
	_drawer.rng().seed = 41
	_sparks.clear()
	_sparks.recording = true
	_into = 0.0
	_stand_still(flying)
	_tell_drawers(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick))


func _stand_still(flying: bool) -> void:
	var heroes: Array[Combatant] = []
	for hero: Hero in _sim.party.heroes:
		heroes.append(hero.combatant())
	var monsters: Array[Combatant] = []
	for enemy: Combatant in _sim.expedition.battle.monsters:
		monsters.append(Combatant.from_monster(Content.monster(enemy.def_id), 1, enemy.id))
	var centre: float = _sim.expedition.chamber().rect.get_center().x
	_battle = Battle.new(heroes, monsters, centre - 5, centre + 5, true, SimRng.new(12))
	_sim.expedition.battle = _battle
	_user = _battle.combatant(_hero.id)
	_aim = null
	var row: int = 1
	for fighter: Combatant in _battle.fighters():
		fighter.abilities = []
		fighter.move_speed = 0.0
		fighter.max_health = 100000
		fighter.health = 40000
		fighter.ready_tick = 10000
		var floats: bool = SpriteBounds.hover(_world.character(fighter.id)) > 0.0
		if fighter.team == Combatant.Team.HEROES:
			fighter.x = centre - (_apart if fighter == _user else 4.9)
		elif _aim == null and floats == flying:
			_aim = fighter
			fighter.x = centre
		else:
			fighter.x = centre + 1.2 + row * 0.9
			row += 1
		_world.character(fighter.id).position = Vector2(fighter.x * World.TILE, _drawer.floor_row())
		_world.character(fighter.id).loans.let_go()  # no frame of the world gives a figure back
	assert_not_null(_aim, "a monster to aim at")


## [param skill] as the hero holds it, or null.
func _held_skill(skill: StringName) -> AbilityDef:
	for choice: AbilityDef in _hero.combatant().abilities:
		if choice.id == skill:
			return choice
	return null


## The hero uses [param skill], and the drawers are told what it does at once.
func _use_now(skill: StringName) -> void:
	assert_true(BattleAbilities.use(_battle, _user, _held_skill(skill), _aim))
	for event: SimEvent in _battle.drain_events():
		event.tick = _sim.tick
		_tell_drawers(event)


func _tell_drawers(event: SimEvent) -> void:
	_drawer._on_sim_event(event)
	_world.class_drawers._on_sim_event(event)


## Plays [param seconds] of the game, the drawers following each [constant FRAME].
func _play_on(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_into += FRAME
		if _into >= TICK - 0.001:
			_into = 0.0
			_sim.step()
			for event: SimEvent in _sim.drain_events():
				_tell_drawers(event)
		_world.class_drawers.advance(FRAME / GamePace.RATE, false)


## Plays on until [param done] holds, 4 s at most.
func _play_till(done: Callable) -> void:
	for frame: int in roundi(4.0 / FRAME):
		if done.call():
			return
		_play_on(FRAME)
	fail_test("it never came")


## What [param canvas] draws now, the loose sparks of the class's drawer let go first.
func _picture(canvas: DrawerCanvas) -> Dictionary[Vector2i, Color]:
	_drawer._fly_sparks(INF)
	canvas.queue_redraw()
	await _frames()
	return canvas.recorded.duplicate()
