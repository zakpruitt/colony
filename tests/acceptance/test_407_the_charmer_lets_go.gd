extends CharmerFixture
## Acceptance tests for R4 and R8 of specs/407-the-charmer/spec.md: whatever cuts a move of the
## Charmer's short, it has its snake and all its parts again at once (R4), and nothing hangs over
## the place of somebody the snake has swallowed (R8). The rest of the spec is test_407_the_charmer.

## The bright point a hero's blow strikes at.
const Contacts := preload("res://game/effects/cast_sparks.gd")
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, in
## the middle of what it does, and just after it is used.
const MOMENTS: Dictionary[StringName, Array] = {
	&"shed_skin": [-1, 19, 3],
	&"big_softy": [-1, 22, 3],
	&"snake_dance": [-1, 15, 3],
	&"swallowed_whole": [-1, 12, 3],
}

## The flashes and sparks of blows seen so far.
var _bits_known: Dictionary[int, bool] = {}

# --- R4 ------------------------------------------------------------------------


## Whatever cuts a move short, the Charmer has its snake and stands in its place in that very
## frame. What is on its way still lands where it is seen.
func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in MOMENTS:
		_fight(_five_of_each())
		await _check_what_is_out_still_lands(ability)
		await _check_a_step_ends_nothing(ability)
		_fight(_five_of_each())
		_check_it_lets_go(ability, MOMENTS[ability], SHED)  # which begins with the figure whole


## What [param ability] still lands after the Charmer is stunned or has fallen is seen on everyone
## it reaches.
func _check_what_is_out_still_lands(ability: StringName) -> void:
	for falls: bool in [false, true]:
		_play_a_move(ability, 0)
		if falls:
			_strike(_battle.monsters[0], _fighter(), ENDLESS)
			_play_tick()
		else:
			_stunned()
		_shown.clear()
		for later: int in 62:
			var before: int = _shown.size()
			_play_tick()
			for shown: Shown in _shown.slice(before):
				var drawn: Dictionary[Vector2i, Color] = await _snap()
				for id: int in shown.reached:
					var what: String = "%s, %s, %d" % [ability, falls, later]
					var there: int = _lit(drawn, _about(id))
					assert_gt(there, 0, "%s: seen at %s" % [what, _name_of(id)])
		assert_gt(_shown.size(), 0, "%s, %s: it lands" % [ability, falls])
		_let_it_be()


## Whether the Charmer is still in the middle of [param ability]: out of its skin, with its snake
## round the party or grown big, or with that out from its hood.
func _goes_on(ability: StringName) -> bool:
	match ability:
		SOFTY, MEAL:
			return _snake().taken
		DANCE:
			return _snake().headless
	return not _is_itself()


## A step and a strike in the middle of [param ability] end nothing of it: it goes along to where
## the fight takes it.
func _check_a_step_ends_nothing(ability: StringName) -> void:
	_play_a_move(ability, 4)
	_fighter().x += 0.5
	_fighter().attack_range = Battle.MELEE_REACH  # with it, from where it stands
	_fighter().state = Combatant.State.IDLE
	_fighter().ready_tick = _battle.tick
	_heard.clear()
	for later: int in range(1, 9):
		_play_tick()
		var what: String = "%s, a step and a strike, %d" % [ability, later]
		assert_true(_goes_on(ability), "%s: it goes on" % what)
		var sprite: CharacterSprite = _world.character(_user)
		var glides: bool = absf(sprite.position.x - _fighter().x * World.TILE) > 0.5
		if glides or sprite.is_attacking():
			assert_eq(sprite.look.pose, &"", "%s: its flute is down" % what)
		if ability == SHED:
			assert_gte(_tall(await _snap()), SKIN_TALL, "%s: the skin stands there" % what)
			assert_eq(_off_its_place(), Vector2(-STEPS_BACK, 0.0), what)
	var strikes := func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.ATTACK_STARTED
	assert_true(_heard.any(strikes), "setup: it strikes")
	_let_it_be()


# --- R8 ------------------------------------------------------------------------


## While the strongest is in the snake there is nothing over the place the fight has it at: none of
## the marks it wore, nor a champion's, nor the name of what it does. A blow that hits it then, the
## snake's or another hero's, flashes at the lump and throws its sparks from there, a bolt and a
## pet's shot fly there, and what a drawer puts on it goes there too, but for what lies round its
## place. In the frame its figure is back so is all of the rest.
func test_r8_nothing_over_an_empty_place() -> void:
	_fight([&"chew_first"])
	_stand_apart(MEAL, AT_TABLE)
	var foe: Combatant = _battle.monsters[2]
	var crowned: ChampionMark = ChampionMark.put_on(_world.character(foe.id), foe, _world)
	var wears: Array[AbilityEffect.Status] = [
		AbilityEffect.Status.STUNNED, AbilityEffect.Status.SLOWED, AbilityEffect.Status.WEAKENED
	]
	for kind: AbilityEffect.Status in wears:
		_under(kind, foe, 60.0)
	_play_to(_cast(MEAL, SimEvent.Kind.ABILITY_STARTED).tick + 4)
	var names := SimEvent.new(SimEvent.Kind.ABILITY_STARTED, _sim.tick, foe.id, _user, 1)
	names.ability_id = &"club_sweep"
	_hear([names])
	var marks: StatusMarks = _fx.ability_effects.marks
	var worn: Array[int] = marks.shown(foe.id)
	assert_eq(worn.size(), wears.size(), "setup: it wears them")
	assert_true(crowned.bar_shown(), "setup: it is a champion")
	assert_eq(_fx.ability_effects.names_over(foe.id).size(), 1, "setup: it is named")
	var place: Vector2 = _mid(foe.id)
	var from: int = _cast(MEAL).tick
	_hold_still()
	assert_eq(_out_of_sight(), [foe.id] as Array[int], "setup: it is swallowed")
	_new_bits()
	var strikes: Array[int] = [from + 8, from + 12]
	var lump := Vector2.INF
	while _out_of_sight().has(foe.id):
		var what: String = "%d ticks after the bite" % (_sim.tick - from)
		assert_eq(marks.shown(foe.id), [] as Array[int], "%s: no mark" % what)
		assert_false(crowned.is_visible_in_tree(), "%s: nor a champion's" % what)
		assert_eq(_fx.ability_effects.names_over(foe.id).size(), 0, "%s: no name" % what)
		var looks_out: Array[Vector2i] = _lumps(await _snap())
		lump = Vector2(looks_out[0]) if not looks_out.is_empty() else lump
		if strikes.has(_sim.tick):
			strikes.erase(_sim.tick)
			_strike_from_all_sides(foe)
		_play_frames()
		_check_blows_go_to(lump, foe, place)
	assert_eq(strikes.size(), 0, "setup: it was struck in there")
	assert_eq(marks.shown(foe.id), worn, "it is out, and its marks are back")
	assert_true(crowned.bar_shown(), "a champion's too")
	assert_eq(Vector2(_mid(foe.id)), place, "and it is struck where it stands")


## The Rogue strikes [param foe] and pushes it, a bolt sets off for it and a pet's shot.
func _strike_from_all_sides(foe: Combatant) -> void:
	var rogue: Combatant = _battle.heroes[1]
	_strike(rogue, foe, 5)
	_fx.ability_effects._dust[foe.id] = AbilityEffects.DUST_SECONDS
	_hear([SimEvent.new(SimEvent.Kind.PROJECTILE_LAUNCHED, _sim.tick, rogue.id, foe.id, 3)])
	assert_eq(_world.bolts.flying.size(), 1, "setup: a bolt is on its way")
	assert_true(PetEffects.play(_world, &"singe", _feet_of(rogue.id), foe.id), "setup: and a shot")


## What strikes [param foe] in this frame strikes it at [param lump], in the snake, and what is on
## its way to it flies there, not to [param place], where it stood.
func _check_blows_go_to(lump: Vector2, foe: Combatant, place: Vector2) -> void:
	for bolt: Bolt in _world.bolts.flying:
		assert_lt(bolt.to.distance_to(lump), 12.0, "a bolt flies to the lump")
	for bit: Node2D in _world.fx.nodes(PetEffects.BUDGET):
		var shot := bit as PetEffects.Shot
		if shot != null:
			var to: Vector2 = shot.to - _world.cast.position
			assert_lt(to.distance_to(lump), 12.0, "and a pet's shot")
	var bits: PackedVector2Array = _new_bits()
	if bits.is_empty():
		return
	for bit: Vector2 in bits:
		assert_lt(bit.distance_to(lump), 12.0, "a blow's flash and sparks are at the lump")
	var rogue: ClassDrawer = _world.class_drawers.drawer(&"rogue")
	assert_lt(rogue.middle_of(foe.id).distance_to(lump), 7.0, "what is drawn on it too")
	assert_lt(rogue.head_of(foe.id).distance_to(lump), 12.0, "and over it")
	var round_it := SimEvent.new(SimEvent.Kind.EFFECT_LANDED, _sim.tick, _user)
	round_it.x = foe.x
	assert_lt(rogue.middle_round(foe.id, round_it).distance_to(place), 2.0, "not what is round it")


## Where the flashes and sparks of blows are that were not there as it was last asked, but for what
## is on its way or left behind by it.
func _new_bits() -> PackedVector2Array:
	var found: PackedVector2Array = []
	for each: Node2D in _world.fx.nodes(&"combat") + _world.fx.nodes(&"ability"):
		var bit := each as FxParticle
		if bit != null and bit.kind != &"trail" and not _bits_known.has(bit.get_instance_id()):
			_bits_known[bit.get_instance_id()] = true
			found.append(bit.position)
	for contact: Contacts.Flash in _world.class_drawers._sparks.flashes:
		if not _bits_known.has(contact.get_instance_id()):
			_bits_known[contact.get_instance_id()] = true
			found.append(contact.at)
	return found
