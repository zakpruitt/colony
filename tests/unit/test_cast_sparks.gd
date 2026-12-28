extends HudFixture

const Sparks = preload("res://game/effects/cast_sparks.gd")


func before_each() -> void:
	_sim = Simulation.new(175)
	_build_world()
	_frame(0)


func test_contact_coalesces_a_volley_even_while_an_earlier_hit_is_showing() -> void:
	var sparks: Sparks = _world.class_drawers._sparks
	var drawer: ClassDrawer = _world.class_drawers.drawer(&"mage")
	var event := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, 3, 1, 7)
	sparks.contact(drawer, event, &"star_lance")
	sparks.advance(0.08)
	for pellet: int in 6:
		sparks.contact(drawer, event, &"star_lance")
	assert_eq(sparks.flashes.size(), 2)
	assert_eq(sparks.z_index, World.EFFECTS_Z)
	assert_ne(sparks.visibility_layer & WorldGlow.LAYER, 0)
	sparks.advance(1.0)
	assert_true(sparks.flashes.is_empty())


func test_every_ability_uses_its_own_palette_and_catch_up_clears_contact() -> void:
	var sparks: Sparks = _world.class_drawers._sparks
	var event := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, 3, 2, 7)
	var seen: Array[StringName] = []
	for id: StringName in finished_classes():
		var drawer: ClassDrawer = _world.class_drawers.drawer(id)
		for ability: StringName in Content.hero_class(id).abilities:
			seen.append(ability)
			sparks.contact(drawer, event, ability)
			assert_eq(sparks.flashes.size(), 1, ability)
			if sparks.flashes.size() == 1:
				assert_eq(sparks.flashes[0].palette, drawer._looks[ability].tone())
			_world.class_drawers.advance(0.0, true)
			assert_true(sparks.flashes.is_empty())
	assert_eq(seen.size(), 4 * finished_classes().size())


## Which ability's use the drawers say dealt a blow of fighter 2's on tick [param tick].
func _dealt_at_once(
	tick: int, ability: StringName, later: bool = false, status: int = -1
) -> StringName:
	var blow := SimEvent.new(SimEvent.Kind.HIT, tick, 2, 7, 5)
	blow.ability_id = ability
	blow.later = later
	blow.status = status
	return _world.class_drawers.dealt_at_once(blow)


func test_a_use_has_its_own_blows_and_no_later_ones() -> void:
	var cuts: StringName = &"crossed_fangs"
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, 10, 2, 7)
	used.ability_id = cuts
	_world.sim_event.emit(used)
	assert_eq(_dealt_at_once(10, cuts), cuts, "what it does at once")
	assert_eq(_dealt_at_once(10, cuts, true), cuts, "a first landing that waits for nothing")
	assert_eq(_dealt_at_once(12, cuts, true), &"", "its next")
	assert_eq(_dealt_at_once(10, &"red_thread", true), &"", "another ability's, laid before")
	assert_eq(_dealt_at_once(10, cuts, false, AbilityEffect.Status.BLEEDING), &"", "its bleed's")
	assert_eq(_dealt_at_once(10, &""), &"", "a strike's")


func test_projectiles_arc_with_heals_higher_and_still_intercept_a_moving_target() -> void:
	var start := Vector2(100, 12)
	var target := Vector2(20, 12)
	var hit := SimEvent.new(SimEvent.Kind.PROJECTILE_LAUNCHED, _sim.tick, 3, 1, 4)
	var lift: float = 0.0
	for healing: bool in [false, true]:
		hit.flag = healing
		_world.bolts.launch(hit, 0.0)
		var bolt: Bolt = _world.bolts.flying.back()
		bolt.from = start
		bolt.to = target
		bolt.advance(bolt.duration * 0.5)
		assert_almost_eq(bolt.position.x, 60.0, 0.01)
		assert_gt(start.y - bolt.position.y, lift)
		lift = start.y - bolt.position.y
		bolt.to += Vector2(-5, 3)
		assert_true(bolt.advance(bolt.duration * 0.5))
		assert_eq(bolt.position, bolt.to)


func test_the_first_number_leaves_the_target_silhouette_clear() -> void:
	_fx.numbers.show_number(1, 18, &"damage", &"white", false)
	var number: FxText = _fx.texts().back()
	assert_lt(number.position.y, _world.feet_position(1).y - 32.0)


func test_ordinary_hits_yield_to_crits_in_a_volley() -> void:
	for id: int in [1, 2, 3]:
		for kind: StringName in [&"damage", &"heal"]:
			_fx.numbers.show_number(id, 4, kind, &"white", false)
	assert_eq(_fx.live_numbers(), FightNumbers.BUSY)
	for i: int in CombatEffects.BUSY_PARTICLES:
		_fx.new_particle(&"trail")
	var hit := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, 1, 4, 11)
	_fx._hit(hit)
	var small: FxText = _fx.texts().back()
	assert_eq(small.over_id, 4)
	assert_false(small.pops)
	assert_lt(small.life, CombatEffects.NUMBER_LIFE)
	for particle: FxParticle in _fx.particles():
		if particle.kind == &"spark":
			assert_eq(particle.size, 1)
			assert_null(particle.texture)
	hit.flag = true
	_fx._hit(hit)
	var big: FxText = _fx.texts().back()
	assert_true(big.pops)
	assert_eq(big.scale_factor, CombatEffects.CRIT_SCALE)
	assert_eq(big.life, CombatEffects.CRIT_LIFE)


func test_nearby_cast_names_hold_separate_rows() -> void:
	_world.character(2).position = _world.character(1).position
	var effects: AbilityEffects = _fx.ability_effects
	effects._announce(1, Content.ability(&"cinder_cleave"))
	effects._announce(2, Content.ability(&"star_lance"))
	var names: Array[FxText] = effects._names()
	assert_eq(names.size(), 2)
	for frame: int in 10:
		assert_false(names[0].rect().intersects(names[1].rect()))
		_fx.advance(0.06)
