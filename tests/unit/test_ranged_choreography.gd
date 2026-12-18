extends "res://tests/support/hud_fixture.gd"
## Compare actual drawer pixels at the same age and RNG seed. Each status must
## change the spell on the affected fighter even when no HUD mark is present.

const CLASSES: Array[StringName] = [&"ranger", &"mage", &"tinker"]
var _caster: int
var _prey: int


func before_each() -> void:
	super()
	_sim = Simulation.new(147)
	_build_world()
	_frame(0)
	var group := func() -> bool: return _fighting() and _sim.expedition.battle.monsters.size() >= 2
	step_until(_sim, group, LIMIT_TICKS)
	_frame(0)
	_frame(1)
	_caster = _sim.party.heroes[MAGE_PLACE].id
	_prey = _sim.expedition.battle.monsters[0].id


func _ranged_picture(canvas: ClassDrawer) -> Dictionary[Vector2i, Color]:
	canvas.recording = true
	canvas.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return canvas.recorded.duplicate()


func test_every_ranged_windup_draws_a_shape_and_can_be_interrupted() -> void:
	for hero: StringName in CLASSES:
		var canvas := _world.class_drawers.drawer(hero)
		for id: StringName in canvas.abilities():
			var ability := Content.ability(id)
			var ticks := Combatant.seconds_to_ticks(ability.windup)
			var start := SimEvent.new(
				SimEvent.Kind.ABILITY_STARTED, _sim.tick, _caster, _prey, ticks
			)
			start.ability_id = id
			canvas.clear()
			canvas._started(start, ability)
			canvas.advance(ability.windup * 0.65 / GamePace.RATE, false)
			var picture := await _ranged_picture(canvas)
			assert_gt(picture.size(), 4, String(id))
			canvas.lost(_caster)
			canvas.advance(0.0, false)
			assert_true(canvas.acts().is_empty(), String(id))
			assert_true(canvas._shapes.is_empty(), String(id))


func test_hostile_status_augments_change_their_targets_pixels() -> void:
	var checked: int = 0
	for hero: StringName in CLASSES:
		var canvas := _world.class_drawers.drawer(hero)
		for id: StringName in canvas.abilities():
			var ability := Content.ability(id)
			for talent: AugmentDef in ability.augments:
				for effect: AbilityEffect in talent.adds:
					if effect.does != AbilityEffect.Does.STATUS or effect.is_helpful():
						continue
					await _check_attachment(canvas, ability, talent.id, effect)
					checked += 1
	assert_eq(checked, 18)


func _check_attachment(
	canvas: ClassDrawer, ability: AbilityDef, talent: StringName, effect: AbilityEffect
) -> void:
	var held := ability.augmented([talent])
	var use := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, _caster, _prey)
	use.ability_id = ability.id
	canvas.clear()
	canvas.rng().seed = 31
	canvas._used(use, held)
	var event := SimEvent.new(
		SimEvent.Kind.STATUS_BEGAN,
		_sim.tick,
		_caster,
		_prey,
		Combatant.seconds_to_ticks(effect.seconds)
	)
	event.ability_id = ability.id
	event.status = effect.status
	if talent == &"wide_scan":
		event.target_id = _sim.expedition.battle.monsters[1].id
		_world.character(event.target_id).position.x = _world.character(_prey).position.x + 24
	var centre := canvas.middle_of(event.target_id)
	canvas.advance(maxf(effect.delay, 0.16) / GamePace.RATE, false)
	var plain := await _ranged_picture(canvas)
	if effect.comes_later():
		var landing := _effect_landed(
			_sim, _caster, ability.id, ability.effects.size(), centre.x / World.TILE
		)
		landing.radius = effect.radius
		canvas._on_sim_event(landing)
		canvas._landed(landing, effect)
	canvas._on_sim_event(event)
	canvas.advance(0.0, false)
	var attached := await _ranged_picture(canvas)
	var delta_pixels := 0
	for pixel: Vector2i in attached:
		if (
			attached[pixel] != plain.get(pixel, Color.TRANSPARENT)
			and centre.distance_to(Vector2(pixel)) < 46.0
		):
			delta_pixels += 1
	assert_gt(delta_pixels, 4, String(talent))
	canvas.advance(0.0, true)
	assert_true(canvas._shapes.is_empty(), String(talent))
