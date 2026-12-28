extends QuietFightFixture
## FightMemory (spec 403): which of the blows it is told of a fighter keeps, and as what; and when
## an ability asks for them (411's R9 and R10): before it begins, and before any of it lands. What
## an ability makes of them is test_403's.

const PASSIVE := Battle.Via.PASSIVE
const STATUS := Battle.Via.STATUS
const MOST: int = 100

var _memory: FightMemory


func before_each() -> void:
	super()
	_memory = FightMemory.new()


## A blow of [param amount] by hero [param by], of which [param took] came through to its target's
## health.
func _landed(by: int, amount: int, took: int, via := STRIKE) -> Blow:
	var blow := Blow.new(_hero(by), _dummy(11), via, amount)
	blow.took = took
	return blow


func test_its_own_last_and_its_hardest() -> void:
	assert_null(_memory.to_repeat(true), "none dealt")
	var first: Blow = _landed(1, 10, 10)
	var as_hard: Blow = _landed(1, 10, 0, ACTION)
	var light: Blow = _landed(1, 3, 3, PASSIVE)
	for blow: Blow in [first, as_hard, light]:
		_memory.dealt(blow)
	var repeated: Blow = _landed(1, 50, 50)
	repeated.again = true
	for passed: Blow in [repeated, _landed(1, 50, 50, STATUS)]:
		_memory.dealt(passed)
	assert_same(_memory.to_repeat(false), light, "a passive's too, but no status's or repeated one")
	assert_same(_memory.to_repeat(true), first, "the first of two as hard")


func test_what_waits_on_it_is_numbered() -> void:
	var blows: Array[Blow] = [_landed(1, 10, 0), _landed(2, 10, 0), _landed(1, 10, 0)]
	_memory.hold(blows[0])
	_memory.hold(blows[1])
	var first: Blow = _memory.waiting.pop_front()
	assert_same(first, blows[0], "the first to come is the first to land")
	_memory.hold(blows[2])
	assert_eq(_memory.waiting, [blows[1], blows[2]] as Array[Blow])
	var numbers: Array = blows.map(func(blow: Blow) -> int: return blow.waited)
	assert_eq(numbers, [0, 1, 2], "no two of a fight alike, though the first is gone")
	assert_eq(_landed(1, 10, 10).waited, -1, "one that never waited")


func test_who_struck_it_and_what_that_took() -> void:
	assert_null(_memory.take_back(), "none suffered")
	var through: Blow = _landed(2, 10, 6, ACTION)
	for blow: Blow in [through, _landed(3, 10, 0), _landed(4, 10, 10, PASSIVE)]:
		_memory.suffered(blow, MOST)
	_memory.suffered(_landed(5, 10, 10, STATUS), MOST)
	assert_eq(_memory.striker_id, 3, "a strike a shield stopped, and no passive or status after it")
	assert_eq(_memory.hurts.size(), 1, "only a strike's or an action's that took health")
	assert_same(_memory.take_back(), through)
	assert_eq(_memory.striker_id, 2, "whoever dealt the one taken back counts as the last")
	assert_eq(_memory.kept, 40, "every one of them is kept")


# --- When an ability asks for them -------------------------------------------


## An action that has a blow of its target's happen again, or undoes one, is not ready while that
## one has none, whatever else it does.
func test_an_action_waits_for_the_blow_it_goes_by() -> void:
	var haste: AbilityEffect = _st("HASTED", LONG, 0.5, "TARGET")
	for best: bool in [false, true]:
		var again: AbilityDef = _action(
			&"again",
			[haste, _fx("REPEAT", "TARGET", {"best": best, "delay": 0.2})],
			{"aim": "DAMAGE_ALLY"}
		)
		var fight: Battle = _quiet()
		assert_eq(_ready_for(fight, again), -1, "its target has struck nobody")
		_blow(fight, USER, FOE, 5)
		_blow(fight, FOE, FRIEND, 5)
		assert_eq(_ready_for(fight, again), -1, "and another's blow is none of its")
		_blow(fight, FRIEND, FOE, 5)
		assert_eq(_ready_for(fight, again), FRIEND, "until it has")

	var back: AbilityDef = _action(&"back", [haste, _fx("UNDO", "TARGET")], {"aim": "WEAKEST_ALLY"})
	var battle: Battle = _quiet()
	battle.combatant(FRIEND).health = 50
	assert_eq(_ready_for(battle, back), -1, "it is hurt, but by no blow")
	_give_status(battle, USER, FRIEND, _st("SHIELDED", LONG, 0.1, "TARGET", BY_HEALTH))
	_blow(battle, FOE, FRIEND, 5)
	assert_eq(_ready_for(battle, back), -1, "nor by one its shield took")
	_blow(battle, FOE, FRIEND, 10)
	assert_eq(_ready_for(battle, back), FRIEND, "until one takes health")
	_told_by(battle, USER, back, FRIEND)
	assert_eq(_ready_for(battle, back), -1, "and not when that one is undone")

	# Whatever it does to every ally's blow finds whoever has one.
	for does: String in ["REPEAT", "UNDO"]:
		var every: AbilityDef = _action(&"every", [haste, _fx(does, "ALLIES")], {"aim": "SELF"})
		assert_eq(_ready_for(_quiet(), every), USER, "%s for every ally waits for none" % does)


## Whom hero 1 would use [param ability] on now, or -1 while it is not ready.
func _ready_for(battle: Battle, ability: AbilityDef) -> int:
	var user: Combatant = battle.combatant(USER)
	var target: Combatant = BattleAbilities.ready_target(battle, user, ability, false)
	return target.id if target != null else -1


## What an ability does later to who struck its ally, and to the blow before, goes by the fight as
## it was before any of it landed. Whose blow was undone is the one who struck.
func test_whom_an_ability_strikes_back_at_is_settled_before_it_lands() -> void:
	for fallen: bool in [false, true]:
		var battle: Battle = _quiet(2, 3)
		_blow(battle, FOE, FRIEND, 7)
		_blow(battle, FOE_2, FRIEND, 5)
		_give_status(battle, USER, FRIEND, _st("SHIELDED", LONG, 0.01, "TARGET", BY_HEALTH))
		_blow(battle, FOE_3, FRIEND, 1)
		assert_eq(
			_told_by(battle, USER, _turn(), FRIEND).slice(1),
			[
				"HEALED 1 1 2 5 false turn",
				"HIT 1 1 12 5 false turn",
				"EFFECT_LAID 1 1 1 2 false turn at 2.000 within 0.000",
				"EFFECT_LAID 1 1 2 2 false turn at 10.000 within 0.000",
				"STATUS_BEGAN 1 1 12 10 false turn status 8",
			],
			"the last that hurt it, not the one on its shield"
		)
		_blow(battle, FOE_3, FRIEND, 3)
		if fallen:
			_blow(battle, USER, FOE_2, 10_000)
		battle.drain_events()
		var expected: Array[String] = [
			"EFFECT_LANDED 3 1 1 0 false turn at 2.000 within 0.000",
			"HEALED 3 1 2 7 false turn later",
			"HIT 3 1 11 7 false turn later",
			"EFFECT_LANDED 3 1 2 0 false turn at 10.000 within 0.000",
			"HIT 3 1 12 10 false turn later",
		]
		var why: String = "fallen since: nobody, untold" if fallen else "the same enemy"
		assert_eq(event_lines(run_battle(battle, 2)), expected.slice(0, 3 if fallen else 5), why)


## One that its own blow fells, sent back, has nobody in its place, though two more stand beside it:
## neither for what lands with that blow nor for what comes later, the blow it dealt before too.
func test_nobody_stands_in_for_one_that_its_own_blow_fells() -> void:
	var battle: Battle = _quiet(2, 3)
	_blow(battle, FOE_2, FRIEND, 7)
	_blow(battle, FOE_2, FRIEND, 5)
	battle.combatant(FOE_2).health = 5
	assert_eq(
		_told_by(battle, USER, _turn(), FRIEND).slice(1),
		[
			"HEALED 1 1 2 5 false turn",
			"HIT 1 1 12 5 false turn",
			"DIED 1 12 -1 0 false",
			"EFFECT_LAID 1 1 1 2 false turn at 2.000 within 0.000",
			"EFFECT_LAID 1 1 2 2 false turn at 10.000 within 0.000",
		],
		"it falls, and nobody else is weakened"
	)
	assert_eq(
		event_lines(run_battle(battle, 5)),
		[
			"EFFECT_LANDED 3 1 1 0 false turn at 2.000 within 0.000",
			"HEALED 3 1 2 7 false turn later",
		],
		"the ally has back what the blow before took, and nobody is struck"
	)
	assert_eq(battle.combatant(FRIEND).health, 100, "as if neither had been")

	# One that had fallen before the ability landed has the nearest in its place for all of it.
	battle = _quiet(2, 3)
	_blow(battle, FOE_2, FRIEND, 7)
	_blow(battle, FOE_2, FRIEND, 5)
	_blow(battle, USER, FOE_2, 10_000)
	var turn: AbilityDef = _turn()
	BattleAbilities.use(battle, battle.combatant(USER), turn, battle.combatant(FRIEND))
	battle.combatant(FOE_3).x = 4.0
	var struck: Array[SimEvent] = _of_kind(run_battle(battle, 5), SimEvent.Kind.HIT, USER)
	assert_eq(_targets(struck), _ints([FOE_2, FOE, FOE, FOE]), "whoever is nearer since")

	# With no enemy left to feel it, the ally is healed all the same.
	battle = _quiet(2, 1)
	_blow(battle, FOE, FRIEND, 7)
	_blow(battle, FOE, FRIEND, 5)
	_blow(battle, USER, FOE, 10_000)
	assert_eq(
		_told_by(battle, USER, _turn(), FRIEND).slice(1),
		[
			"HEALED 1 1 2 5 false turn",
			"EFFECT_LAID 1 1 1 2 false turn at 2.000 within 0.000",
		],
		"nobody left"
	)


## Of the blows on several allies that an ability undoes later, one on an ally that has fallen since
## stays: nobody feels it, and the others are undone all the same.
func test_nothing_is_undone_on_one_that_has_fallen_since() -> void:
	var battle: Battle = _quiet(2, 2)
	_blow(battle, FOE, FRIEND, 7)
	_blow(battle, FOE_2, USER, 5)
	var every: AbilityDef = _action(
		&"every", [_fx("UNDO", "ALLIES", {"delay": 0.2})], {"aim": "SELF"}
	)
	_told_by(battle, USER, every, USER)
	_blow(battle, FOE, FRIEND, 10_000)
	battle.drain_events()
	assert_eq(
		event_lines(run_battle(battle, 2)).slice(1),
		["HEALED 3 1 1 5 false every later", "HIT 3 1 12 5 false every later"],
		"only the one who stands has its health back, and only its striker pays"
	)


## An action that undoes the last two blows on an ally, the second later, and does more to who
## struck it, at once and later.
func _turn() -> AbilityDef:
	var late: Dictionary = {"delay": 0.2}
	return _action(
		&"turn",
		[
			_fx("UNDO", "TARGET"),
			_fx("UNDO", "TARGET", late),
			_fx("DAMAGE", "ITS_STRIKER", late),
			_st("WEAKENED", 1.0, 0.5, "ITS_STRIKER"),
		],
		{"aim": "WEAKEST_ALLY"}
	)
