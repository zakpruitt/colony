extends HudFixture
## Acceptance tests for specs/350-a-pushed-fighter-kicks-dust/spec.md: a push an augment adds
## kicks dust under each fighter it throws, and nobody else. R2 is read by the reviewer; R3 is
## the older tests.

const SEED: int = 1
const KNIGHT: StringName = &"knight"
const GUARD: StringName = &"ember_guard"
const SKYFALL: StringName = &"skyfall"
const FIGHT_LIMIT: int = 60_000
const FOES: int = 3
## Frames of play a tick, and the ticks an ability has to land and its dust to fall.
const FRAMES: int = 4
const LAND_TICKS: int = 60
const DUST_TICKS: int = 10
## The puffs one push's dust makes, a puff either way for where the frames fall.
const PUFFS: int = 21
## How near its fighter's feet a puff starts, in pixels: its scatter, and a frame of easing.
const NEAR: float = 8.0
## Where the foe that runs in starts, in tiles ahead of the knight: a Clay Hound's run through
## Skyfall's wind-up short of the push's edge.
const WALKER_FROM: float = 5.26

## What the last [method _land] saw: whom the push threw, the puffs that began under each fighter,
## and those that began under nobody.
var _thrown: Array[int] = []
var _puffs: Dictionary[int, int] = {}
var _strays: int = 0
## The tiles a second the second foe walks in at from the wind-up on (0: it stands), and how far
## from the first it, and its picture, were in tiles as the ability landed.
var _walks_in: float = 0.0
var _walker_at: float = 0.0
var _picture_at: float = 0.0

# --- Helpers -------------------------------------------------------------------


## Plays a fight in which a Knight holding [param augments] lands [param ability], foes standing
## [param places] tiles ahead of it, until the dust of a push would have fallen.
func _land(ability: StringName, augments: Array[StringName], places: Array[float]) -> void:
	_sim = Simulation.new(SEED)
	var nodes: Array[StringName] = [ability]
	for augment: StringName in augments:
		nodes.append(AbilityTree.node_of(ability, augment))
	for hero: Hero in _sim.party.heroes:
		raise(hero, 30)
	var knight: int = hero_of(_sim.party, KNIGHT).id
	_sim.party.hero(knight).set_talents(nodes)
	_build_world()
	_frame_parts = [_fx.advance]
	_frame(0)
	var enough: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= FOES
	step_until(_sim, enough, FIGHT_LIMIT)
	var battle: Battle = _sim.expedition.battle
	_hold_fight_for(battle, knight, ability, places)
	_frame(0)
	for i: int in 2 * FRAMES:
		_frame(1 if i % FRAMES == 0 else 0)
	battle.combatant(knight).action_ready_tick[ability] = 0
	_hear_events()
	var landed: Callable = func() -> bool:
		return _events.any(
			func(event: SimEvent) -> bool:
				return event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == ability
		)
	_thrown.clear()
	_puffs.clear()
	_strays = 0
	var known: Dictionary[int, bool] = {}
	var after: int = 0
	for tick: int in LAND_TICKS:
		var before: Dictionary[int, float] = {}
		for fighter: Combatant in battle.fighters():
			before[fighter.id] = fighter.x
		var walker: Combatant = battle.monsters[1]
		if after == 0 and _walks_in > 0.0 and battle.combatant(knight).pending_action != null:
			walker.move_speed = _walks_in
			walker.attack_range = 1.0
		if after == 0:
			var target: float = battle.monsters[0].x
			_walker_at = absf(walker.x - target)
			_picture_at = absf(_world.character(walker.id).position.x / World.TILE - target)
		for frame: int in FRAMES:
			_frame(1 if frame == 0 else 0)
			for node: Node2D in _world.fx.nodes(&"ability"):
				var puff := node as FxParticle
				if puff.kind != &"dust" or known.has(puff.get_instance_id()):
					continue
				known[puff.get_instance_id()] = true
				var under: int = _nearest(battle, puff.position.x)
				if under < 0:
					_strays += 1
				else:
					_puffs[under] = _puffs.get(under, 0) + 1
		if after == 0 and landed.call():
			for fighter: Combatant in battle.fighters():
				if absf(fighter.x - before[fighter.id]) > 0.5:  # no walk is as long in a tick
					_thrown.append(fighter.id)
		if landed.call():
			after += 1
			walker.move_speed = 0.0  # it stays where it was thrown, apart from the other's dust
		if after > DUST_TICKS:
			break
	assert_gt(after, DUST_TICKS, "(%s landed)" % ability)


## Sets the fight out: nobody walks, falls or uses an ability but the knight its
## [param ability], and foes stand [param places] tiles ahead of the knight.
func _hold_fight_for(
	battle: Battle, knight: int, ability: StringName, places: Array[float]
) -> void:
	var ahead: float = battle._hero_forward
	var door: float = battle._left if ahead > 0.0 else battle._right
	for fighter: Combatant in battle.fighters():
		fighter.max_health = 1_000_000_000
		fighter.health = fighter.max_health
		fighter.damage = 1
		fighter.move_speed = 0.0
		fighter.pending_action = null
		var kept: Array[AbilityDef] = []
		if fighter.id == knight:
			for held: AbilityDef in fighter.abilities:
				if held.id == ability:
					kept.append(held)
			fighter.action_ready_tick[ability] = 1_000_000
			fighter.x = door + ahead * 2.0
		elif fighter.team == Combatant.Team.HEROES:
			fighter.x = door
		fighter.abilities = kept
	for i: int in battle.monsters.size():
		battle.monsters[i].x = door + ahead * (2.0 + places[mini(i, places.size() - 1)])
	assert_lt(2.0 + places[-1], battle._right - battle._left, "(there is room for them)")
	for i: int in 60:
		_world.sync(0.1)  # their pictures come to their places


## The fighter whose feet pixel column [param x] is nearest, within [constant NEAR], or -1.
func _nearest(battle: Battle, x: float) -> int:
	var found: int = -1
	var least: float = NEAR
	for fighter: Combatant in battle.fighters():
		var gap: float = absf(_world.character(fighter.id).position.x - x)
		if gap <= least:
			least = gap
			found = fighter.id
	return found


func _check_dust(ability: StringName, augments: Array[StringName], places: Array[float]) -> void:
	_land(ability, augments, places)
	assert_eq(_thrown.size(), 2, "%s with %s throws the two near" % [ability, augments])
	for id: int in _thrown:
		var under: int = _puffs.get(id, 0)
		assert_between(under, PUFFS - 1, PUFFS + 1, "%s: dust under fighter %d" % [ability, id])
	for id: int in _puffs:
		assert_has(_thrown, id, "%s: no dust under fighter %d, not thrown" % [ability, id])
	assert_eq(_strays, 0, "%s: nor anywhere else" % ability)


func _check_none(ability: StringName, augments: Array[StringName], places: Array[float]) -> void:
	_land(ability, augments, places)
	assert_eq(_thrown.size(), 0, "%s with %s throws nobody" % [ability, augments])
	assert_eq(_puffs.size(), 0, "%s: so no dust" % ability)
	assert_eq(_strays, 0, "%s: none anywhere" % ability)


## Two real frames, so what the frames played by hand freed is gone before GUT counts orphans.
func after_each() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	super()


# --- R1 ------------------------------------------------------------------------


func test_r1_bash_back_kicks_dust() -> void:
	var places: Array[float] = [0.7, 1.8, 6.0]
	_check_dust(GUARD, [&"bash_back"], places)


## Its other augments shield the allies and set foes alight, which is no push.
func test_r1_bash_back_among_the_others_dusts_only_the_thrown() -> void:
	var places: Array[float] = [0.7, 1.8, 6.0]
	_check_dust(
		GUARD, [&"banked_coals", &"bash_back", &"kindle", &"stagger", &"shared_wall"], places
	)


func test_r1_ember_guard_without_it_raises_none() -> void:
	var places: Array[float] = [0.7, 1.8, 6.0]
	_check_none(GUARD, [], places)
	_check_none(GUARD, [&"banked_coals", &"kindle", &"shared_wall"], places)


## The second foe stands outside the blow (1.5 tiles) and inside the push (2.5).
func test_r1_shockwave_kicks_dust() -> void:
	var places: Array[float] = [1.0, 3.0, 7.0]
	_check_dust(SKYFALL, [&"heavy_landing", &"shockwave"], places)


## The second foe is running in at a Clay Hound's speed: it is inside the push as Skyfall lands,
## its picture, which trails it, still well outside.
func test_r1_shockwave_dusts_a_foe_still_running_in() -> void:
	_walks_in = Content.monster(&"clay_hound").move_speed
	var places: Array[float] = [1.0, WALKER_FROM, 10.0]
	_check_dust(SKYFALL, [&"heavy_landing", &"shockwave"], places)
	assert_between(_walker_at, 2.2, 2.5, "(inside the push's edge)")
	assert_gt(_picture_at, 2.75, "(its picture past the edge)")


func test_r1_skyfall_without_it_raises_none() -> void:
	var places: Array[float] = [1.0, 3.0, 7.0]
	_check_none(SKYFALL, [], places)
	_check_none(SKYFALL, [&"heavy_landing"], places)
