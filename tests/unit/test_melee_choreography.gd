extends "res://tests/support/hud_fixture.gd"
## Compare the shapes themselves, without sparks, shared status marks or the hit flash.

var _enemy: int


func before_each() -> void:
	_sim = Simulation.new(151)
	_build_world()
	_frame_ticks = 0
	_frame_seconds = GAME_STEP
	_frame_parts = [_fx.advance]
	_frame(0)
	step_until(_sim, _fighting, 20_000)
	_frame(0)
	_frame(1)
	_enemy = _sim.expedition.battle.monsters[0].id


func _cast_event(kind: SimEvent.Kind, hero: Hero, id: StringName) -> SimEvent:
	var event := SimEvent.new(kind, _sim.tick, hero.id, _enemy)
	event.ability_id = id
	return event


func _melee_pixels(canvas: ClassDrawer, age: float) -> Dictionary[Vector2i, Color]:
	canvas.recording = true
	canvas.advance(age / GamePace.RATE, false)
	canvas._fly_sparks(INF)
	canvas.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return canvas.recorded.duplicate()


func test_interruptible_weapon_preparation() -> void:
	for hero: Hero in _sim.party.heroes:
		if hero.class_id not in [&"knight", &"rogue"]:
			continue
		var canvas: ClassDrawer = _world.class_drawers.drawer(hero.class_id)
		for id: StringName in canvas.abilities():
			if id == &"skyfall":
				continue  # Skyfall's rising embers are sparks.
			canvas.clear()
			_world.sim_event.emit(_cast_event(SimEvent.Kind.ABILITY_STARTED, hero, id))
			var shown: Dictionary = await _melee_pixels(canvas, Content.ability(id).windup * 0.7)
			assert_gt(shown.size(), 5, "%s gathers" % id)
			canvas.lost(hero.id)
			assert_true(canvas.acts().is_empty(), "%s cancels" % id)


func test_status_augments_change_the_picture_at_contact() -> void:
	var examples: Dictionary[StringName, Array] = {
		&"skyfall": [&"heavy_landing", &"afterburn"],
		&"ember_guard": [&"kindle", &"stagger"],
		&"crossed_fangs": [&"opening", &"exposed"],
		&"fan_of_knives": [&"barbed_tips", &"pinning", &"hamstring"],
		&"red_thread": [&"snare"],
	}
	var checked: int = 0
	for hero: Hero in _sim.party.heroes:
		var canvas: ClassDrawer = _world.class_drawers.drawer(hero.class_id)
		for id: StringName in canvas.abilities():
			if not examples.has(id):
				continue
			var pictures: Array[Dictionary] = []
			for augment: StringName in [&""] + examples[id]:
				canvas.clear()
				canvas.rng().seed = 41
				var names: Array[StringName] = [augment]
				var ability: AbilityDef = Content.ability(id).augmented(names)
				canvas._used(_cast_event(SimEvent.Kind.ABILITY_USED, hero, id), ability)
				if augment != &"":
					var began: SimEvent = _cast_event(SimEvent.Kind.STATUS_BEGAN, hero, id)
					began.status = DrawerEffects.added_by(ability, augment).status
					_world.sim_event.emit(began)
					checked += 1
				var picture: Dictionary = await _melee_pixels(canvas, 0.25)
				assert_false(pictures.has(picture), "%s %s changes the geometry" % [id, augment])
				pictures.append(picture)
	assert_eq(checked, 10)
