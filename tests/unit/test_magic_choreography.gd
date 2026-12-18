extends "res://tests/support/hud_fixture.gd"
## The appearance of a party buff is tied to who received it. Abilities that hit
## several fighters together must still fit the drawer's small act budget.


func before_each() -> void:
	super()
	_sim = Simulation.new(431)
	_build_world()
	_frame(0)


func test_a_chord_composes_three_distinct_shapes_on_each_recipient() -> void:
	var bard: ClassDrawer = _world.class_drawers.drawer(&"bard")
	var singer: int = _sim.party.heroes[0].id
	var first: int = _sim.party.heroes[1].id
	var second: int = _sim.party.heroes[2].id
	_world.character(first).position.x = 120.0
	_world.character(second).position.x = 180.0
	var patterns: Array[Dictionary] = []
	for kind: int in [
		AbilityEffect.Status.HASTED, AbilityEffect.Status.MENDING, AbilityEffect.Status.MIGHTY
	]:
		bard.clear()
		var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, 0, singer, singer)
		used.ability_id = &"ballad"
		bard._used(used, Content.ability(used.ability_id))
		var given := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, 0, singer, first)
		given.status = kind
		given.ability_id = &"ballad"
		for id: int in [first, second, first]:
			given.target_id = id
			bard._looks[&"ballad"].status(given)
		assert_eq(bard.acts().size(), 1, "one act holds all recipients")
		var song := bard.shape_of(bard.acts()[0]) as BardBallad.Song
		assert_eq(song.pulses.size(), 1)
		assert_eq(song.pulses[0].ids, PackedInt32Array([first, second]))
		bard.recording = true
		bard.advance(0.2, false)
		(bard as BardDrawer).notes().clear()
		bard._fly_sparks(INF)
		await get_tree().process_frame
		await get_tree().process_frame
		var isolated: Dictionary[Vector2i, Color] = {}
		for x: int in [120, 180]:
			var count: int = 0
			for pixel: Vector2i in bard.recorded:
				if absi(pixel.x - x) < 17:
					count += 1
					isolated[pixel] = bard.recorded[pixel]
			assert_gt(count, 10, "a figure at the recipient, beyond the shared note")
		assert_does_not_have(patterns, isolated)
		patterns.append(isolated)
	bard.advance(0.0, true)
	assert_eq(bard.acts().size(), 0)
	assert_eq(bard._shapes.size(), 0)


func test_windups_light_the_target_or_instrument_and_cancel_at_stun() -> void:
	var source: int = _sim.party.heroes[0].id
	var recipient: int = _sim.party.heroes[1].id
	for hero: StringName in [&"bard", &"cleric", &"witch_doctor"]:
		var canvas: ClassDrawer = _world.class_drawers.drawer(hero)
		canvas.recording = true
		for id: StringName in canvas.abilities():
			var begun := SimEvent.new(SimEvent.Kind.ABILITY_STARTED, 0, source, recipient)
			begun.ability_id = id
			var ability: AbilityDef = Content.ability(id)
			canvas._started(begun, ability)
			canvas.advance(ability.windup * 0.6 / GamePace.RATE, false)
			await get_tree().process_frame
			await get_tree().process_frame
			assert_gt(canvas.recorded.size(), 4, String(id))
			canvas.lost(source)
			assert_eq(canvas.acts().size(), 0, String(id))
			canvas.clear()
