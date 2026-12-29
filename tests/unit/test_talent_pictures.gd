extends HudFixture
## Replay the same fight for each branch. Compare each node with just its prerequisites,
## with loose sparks, contact flashes and the shared status marks out of the picture.

const SAMPLES: Array[int] = [
	0, 1, 2, 3, 4, 6, 8, 9, 10, 12, 14, 15, 18, 20, 22, 25, 32, 40, 50, 60, 70
]

var _caster: Hero
var _canvas: ClassDrawer


func test_every_augment_changes_the_drawers_picture() -> void:
	_sim = Simulation.new(175)
	_build_world()
	_frame(0)
	var five: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 5
	assert_true(step_until(_sim, five, 20000))
	_frame(0)
	_frame(1)
	await get_tree().process_frame
	var checked: int = 0
	for id: StringName in finished_classes():
		_caster = stand_in(_sim.party, id)
		_stand_its_own_figure_up()
		_canvas = _world.class_drawers.drawer(id)
		_canvas.recording = true
		for skill: StringName in _caster.def().abilities:
			var ability: AbilityDef = Content.ability(skill)
			var traces: Dictionary[StringName, PackedInt64Array] = {}
			var nodes: Array[StringName] = []
			if skill != _caster.def().abilities[0]:
				nodes.append(skill)
			traces[&""] = await _pictures(ability, nodes)
			assert_lt(traces[&""].count(hash({})), SAMPLES.size(), String(skill))
			assert_eq(await _pictures(ability, nodes), traces[&""], "%s repeats" % skill)
			for aug: AugmentDef in ability.augments:
				var branch: Array[StringName] = nodes.duplicate()
				var part: AugmentDef = aug
				while part != null:
					branch.insert(nodes.size(), AbilityTree.node_of(skill, part.id))
					part = ability.augment(part.needs) if part.needs != &"" else null
				traces[aug.id] = await _pictures(ability, branch)
			for aug: AugmentDef in ability.augments:
				assert_ne(
					traces[aug.id], traces[aug.needs], String(AbilityTree.node_of(skill, aug.id))
				)
				checked += 1
		_canvas.recording = false
	assert_eq(checked, 20 * finished_classes().size())


## The caster has the figure of its own class, and beside it what lives there, which holds still.
func _stand_its_own_figure_up() -> void:
	_world.cast.remove(_caster.id)
	_world.cast._ensure_heroes()
	_world.character(_caster.id).get_node(^"Mirror/Life").set_process(false)


## Targets stay put and cannot die. An injured ally and enemies both in and out of
## reach give heals, piercing shots and wider blasts a chance to show their shapes.
func _arrange(ability: AbilityDef, nodes: Array[StringName]) -> Battle:
	_caster.set_talents(nodes)
	var heroes: Array[Combatant] = []
	for hero: Hero in _sim.party.heroes:
		heroes.append(hero.combatant())
	var monsters: Array[Combatant] = []
	for enemy: Combatant in _sim.expedition.battle.monsters:
		monsters.append(Combatant.from_monster(Content.monster(enemy.def_id), 1, enemy.id))
	var centre: float = _sim.expedition.chamber().rect.get_center().x
	var battle := Battle.new(heroes, monsters, centre - 5, centre + 5, true, SimRng.new(12))
	_sim.expedition.battle = battle
	for fighter: Combatant in battle.fighters():
		fighter.abilities = []
		fighter.move_speed = 0.0
		fighter.max_health = 100000
		fighter.health = 40000
		fighter.ready_tick = 10000
		if fighter.team == Combatant.Team.MONSTERS:
			fighter.x = centre + monsters.find(fighter) * 0.9
			fighter.health -= monsters.find(fighter) * 1000
		elif fighter.id == _caster.id:
			fighter.x = centre - 0.45
		var sprite: CharacterSprite = _world.character(fighter.id)
		sprite.position = Vector2(fighter.x * World.TILE, _canvas.floor_row())
		sprite.set_facing(-1 if fighter.team == Combatant.Team.MONSTERS else 1)
	# A move may ask for a blow that has been: each hero has struck and been struck.
	for hero: Combatant in heroes:
		battle.deal(hero, monsters[0], 100, false, Battle.Via.STRIKE)
		battle.deal(monsters[0], hero, 100, false, Battle.Via.STRIKE)
	battle.drain_events()
	var user: Combatant = battle.combatant(_caster.id)
	var held: AbilityDef = null
	for choice: AbilityDef in _caster.combatant().abilities:
		if choice.id == ability.id:
			held = choice
	assert_not_null(held)
	var target: Combatant = BattleAbilities.aim(battle, user, held)
	_tell_drawer(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick))
	var wind := SimEvent.new(SimEvent.Kind.ABILITY_STARTED, _sim.tick, user.id, target.id)
	wind.ability_id = ability.id
	wind.amount = Combatant.seconds_to_ticks(ability.windup)
	_tell_drawer(wind)
	_canvas.advance(ability.windup / GamePace.RATE, false)
	assert_true(BattleAbilities.use(battle, user, held, target))
	return battle


## The same order as the world listeners, without unrelated effects or the HUD.
func _tell_drawer(event: SimEvent) -> void:
	_canvas._on_sim_event(event)
	_world.class_drawers._on_sim_event(event)


func _pictures(ability: AbilityDef, nodes: Array[StringName]) -> PackedInt64Array:
	_world.class_drawers.advance(0.0, true)
	_canvas.rng().seed = 41
	var battle: Battle = _arrange(ability, nodes)
	var trace := PackedInt64Array()
	for tick: int in SAMPLES[-1] + 1:
		if tick == 0:
			for event: SimEvent in battle.drain_events():
				event.tick = _sim.tick
				_tell_drawer(event)
		else:
			_sim.step()
			for event: SimEvent in _sim.drain_events():
				_tell_drawer(event)
		_world.class_drawers.advance(0.035 / GamePace.RATE, false)
		_canvas._fly_sparks(INF)
		if SAMPLES.has(tick):
			_canvas.queue_redraw()
			await get_tree().process_frame
			trace.append(hash(_canvas.recorded))
		_canvas.advance(0.065 / GamePace.RATE, false)
		for fighter: Combatant in battle.fighters():
			_world.character(fighter.id).loans.end_frame()  # what no look asked for is back
	return trace
