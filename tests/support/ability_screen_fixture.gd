class_name AbilityScreenFixture
extends HudFixture
## A test of what the screen shows of abilities: a World on a seeded simulation with the
## CombatEffects that listen to it and, where asked, the Hud ([method _build]); a battle's events
## or some of the test's own told to them; and what then shows, measured.

const SEED: int = 56
const KNIGHT: int = 1
const ROGUE: int = 2
const MAGE: int = 3
const CLERIC: int = 4
const HERO_IDS: Array[int] = [KNIGHT, ROGUE, MAGE, CLERIC]
const TPS: int = Simulation.TICKS_PER_SECOND
## The most ticks these tests wait for a fight, or for one to end.
const FIGHT_LIMIT_TICKS: int = 20_000
## The heroes' level in the fights of full trees: every node of each class's four abilities.
const TREE_LEVEL: int = 24
## How many times their health the monsters of a watched fight have, so it lasts.
const TOUGHER: int = 8
## A shield as Bulwark puts it on (its real effect, so its strength can be known).
const BULWARK_SHIELD: int = 1
## Abilities no class has that these tests use as examples ([StandInAbilities]).
const STAND_INS: Array[StringName] = [
	&"shield_bash",
	&"ignite",
	&"chain_spark",
	&"wildfire",
	&"bulwark",
	&"frost_nova",
	&"whirlwind",
	&"meteor",
	&"taunt",
	&"smoke_step",
	&"prayer",
	&"mark_for_death",
	&"guardian_angel",
	&"battle_hymn",
	&"fireball",
	&"inferno",
	&"ice_lance",
	&"smite",
	&"blessing",
	&"backstab",
	&"bloodthirst",
	&"blizzard",
]
## The longest a name or number may cover a health bar, in seconds: a moment.
const MOMENT: float = 0.1
const BY: Dictionary[Tally.Measure, String] = {
	Tally.Measure.DAMAGE: "damage", Tally.Measure.HEALING: "healing"
}

## The simulation tick a test's battle began on: its events are stamped from it.
var _base: int = 0
## Every event the world told of, oldest first.
var _heard: Array[SimEvent] = []
## Ticks added to the events a test makes, so each part of a test is on ticks of its own.
var _at: int = 0
## Game seconds owed to the simulation by [method _play_frame].
var _owed: float = 0.0


func before_all() -> void:
	StandInAbilities.install(STAND_INS)


func after_all() -> void:
	StandInAbilities.remove(STAND_INS)
	super()


## Each sprite's phase comes from how many were made before it, and a pose read twice a moment
## apart is the same or not by that phase: start every test from the first.
func before_each() -> void:
	_heard.clear()
	_hud = null
	_at = 0
	_owed = 0.0
	CharacterSprite._created = 0
	_build(Simulation.new(SEED))


func after_each() -> void:
	super()
	mouse_move(Vector2(-1000, -1000))


# --- Helpers -------------------------------------------------------------------


func _build(simulation: Simulation, with_hud: bool = false) -> void:
	_sim = simulation
	_build_world()
	_world.sim_event.connect(func(event: SimEvent) -> void: _heard.append(event))
	_frame_ticks = 0
	_frame_seconds = STEP
	_frame_parts = [_fx.advance]
	if with_hud:
		_add_hud(true)
		_add_ui()
		_frame_parts = [_fx.advance, _hud.advance]
		_hud.advance(0.0)


func _abilities() -> AbilityEffects:
	return _fx.ability_effects


func _marks() -> StatusMarks:
	return _fx.ability_effects.marks


## A battle of the party's fighters and the shown monster [param monster_id] (the simulation's own
## combatant, left standing where it waits), begun on this tick.
func _battle(monster_id: int) -> Battle:
	var heroes: Array[Combatant] = []
	for hero: Hero in _sim.party.heroes:
		heroes.append(hero.combatant())
	var monster: Combatant = _world.cast.monsters[monster_id]
	var x: float = monster.x
	var battle := Battle.new(heroes, [monster], x - 8.0, x + 8.0, true, SimRng.new(SEED))
	monster.x = x
	_base = _sim.tick
	return battle


## The status effect [param kind] for [param seconds], strong enough to show.
func _status(kind: int, seconds: float = 6.0) -> AbilityEffect:
	var effect := AbilityEffect.new()
	effect.does = AbilityEffect.Does.STATUS
	effect.status = kind as AbilityEffect.Status
	effect.seconds = seconds
	effect.scale = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
	match kind:
		AbilityEffect.Status.SHIELDED:
			effect.amount = 0.5
		AbilityEffect.Status.BURNING, AbilityEffect.Status.BLEEDING:
			effect.amount = 0.01
		AbilityEffect.Status.CHILLED, AbilityEffect.Status.MENDING:
			effect.amount = 0.01
		AbilityEffect.Status.HASTED, AbilityEffect.Status.WEAKENED:
			effect.amount = 0.7
		AbilityEffect.Status.NIMBLE:
			effect.amount = 1.0
		_:
			effect.amount = 1.3
	return effect


## Hands [param battle]'s events to the simulation, stamped from [member _base], and shows a frame.
func _deliver(battle: Battle) -> Array[SimEvent]:
	var events: Array[SimEvent] = battle.drain_events()
	for event: SimEvent in events:
		event.tick = _base + event.tick
	_sim._events.append_array(events)
	_frame()
	return events


## Hands [param events] (made here) to the simulation as they are, and shows a frame.
func _tell(events: Array[SimEvent]) -> void:
	_sim._events.append_array(events)
	_frame()


func _event(
	kind: SimEvent.Kind, source: int, target: int, amount: int = 0, ability: StringName = &""
) -> SimEvent:
	var event := SimEvent.new(kind, _sim.tick + _at, source, target, amount)
	event.ability_id = ability
	return event


## Plays frames for [param seconds] of game time: the wait for something counted in ticks.
func _wait_game(seconds: float) -> void:
	_wait(GamePace.real(seconds))


func _wait(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		_frame(0, minf(STEP, left))
		left -= STEP


## The damage numbers showing, oldest first.
func _numbers() -> Array[FxText]:
	var found: Array[FxText] = []
	for text: FxText in _fx.texts():
		if text.kind == &"damage" or text.kind == &"heal":
			found.append(text)
	return found


## Every hero at [constant TREE_LEVEL] holding every node of its class, full health.
func _full_trees() -> void:
	_full_trees_of(_sim)


## As [method _full_trees], the heroes of [param simulation].
static func _full_trees_of(simulation: Simulation) -> void:
	for hero: Hero in simulation.party.heroes:
		hero.gain_xp(Hero.xp_for_level(TREE_LEVEL) - hero.xp)
		hero.set_talents(AbilityTree.nodes(hero.def()))
		hero.health = hero.max_health()


## Steps the simulation, a frame of [param ticks] ticks at a time, until a fight starts with at
## least [param monsters] monsters; others on the way are ended at once. The monsters of the fight
## found get [param tougher] times their health. True if one was found.
func _find_fight(monsters: int, ticks: int = 1, sync: bool = true, tougher: int = TOUGHER) -> bool:
	for i: int in FIGHT_LIMIT_TICKS:
		_sim.step()
		if sync and i % ticks == 0:
			_frame()
		if not _fighting():
			continue
		var battle: Battle = _sim.expedition.battle
		if battle.tick <= 1 and battle.monsters.size() >= monsters:
			for monster: Combatant in battle.monsters:
				monster.max_health *= tougher
				monster.health = monster.max_health
			return true
		for monster: Combatant in battle.monsters:
			monster.health = mini(monster.health, 1)
	return false


## One real frame of play at the game's pace: the simulation steps as many ticks as it owes.
func _play_at_pace() -> void:
	_owed += STEP * GamePace.RATE
	while _owed >= 1.0 / TPS:
		_owed -= 1.0 / TPS
		_sim.step()
	_frame()


## Every part of [param sprite]'s pose, to tell whether it moved.
func _pose_of(sprite: CharacterSprite) -> Array:
	var pose: Array = []
	for node: Node in sprite.find_children("*", "Node2D", true, false):
		var part: Node2D = node as Node2D
		pose.append([part.position, part.rotation, part.scale])
	return pose


## Hero [param id] is up: alive on screen, upright, neither lying nor rising.
func _assert_up(id: int, why: String) -> void:
	var sprite: CharacterSprite = _world.character(id)
	assert_false(sprite.is_dead(), "%s: on its feet" % why)
	assert_true(sprite.visible, "%s: seen" % why)
	assert_eq(sprite.rotation, 0.0, "%s: upright" % why)
	assert_false(_world.fallen_party.is_lying(id), "%s: not lying" % why)
	assert_false(_world.fallen_party.is_standing(id), "%s: risen" % why)


## Bulwark's shield effect.
func _bulwark_shield() -> AbilityEffect:
	return Content.ability(&"bulwark").effects[BULWARK_SHIELD]


## The share of its tint [param sprite] is drawn with, and its opacity, as the screen has them.
func _tint_of(sprite: CharacterSprite) -> float:
	var material: ShaderMaterial = sprite.look.figure
	return material.get_shader_parameter("tint_share")


func _opacity_of(sprite: CharacterSprite) -> float:
	return (sprite.get_node("Mirror") as Node2D).modulate.a


## The world point drawn at [param screen].
func _to_world(screen: Vector2) -> Vector2:
	var camera: WorldCamera = _world.camera
	var view: Vector2 = camera.get_viewport_rect().size
	return (screen - view / 2.0) / camera.zoom + camera.position + camera.offset


## [param rect] (world pixels) on the screen, through the world's camera.
func _on_screen(rect: Rect2) -> Rect2:
	var camera: WorldCamera = _world.camera
	var view: Vector2 = camera.get_viewport_rect().size
	var at: Vector2 = (rect.position - camera.position - camera.offset) * camera.zoom + view / 2.0
	return Rect2(at, rect.size * camera.zoom)
