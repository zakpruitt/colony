extends HeroCardsFixture
## Acceptance tests for specs/407-the-charmer/spec.md: what its cards say is so in a fight (R2),
## each move is drawn on its beat (R3) and lets go (R4). R1 is test_380_every_class with the
## Charmer's table, R6 and R7 the tests over every hero, and R5 the tables of `dev.py parties` in
## the pull request.

const SEED: int = 407
const SHED: StringName = &"shed_skin"
const SOFTY: StringName = &"big_softy"
const DANCE: StringName = &"snake_dance"
const SWALLOW: StringName = &"swallowed_whole"
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/charmer.gd")
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, in
## the middle of what it does, and just after it is used.
const MOMENTS: Dictionary[StringName, Array] = {
	&"shed_skin": [-1, 19, 3],
}
## How far the Charmer steps back out of its skin, in pixels, and how high that stands.
const STEPS_BACK: float = 8.0
const SKIN_TALL: int = 27


func before_all() -> void:
	super()
	_of_class(&"charmer", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


## Everybody is hurt, the Rogue the most of the others.
func _make_ready(_ability: StringName) -> void:
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle.heroes[1].health = 400


## Enemy 1 strikes at the Charmer while that has slipped out of its skin, and the shield of the
## party while the snake lies round it.
func _strike_into(ability: StringName, ticks: int) -> void:
	var foe: Combatant = _battle.monsters[0]
	if ability == SHED and ticks == 4:
		foe.ready_tick = _battle.tick
		foe.windup_ticks = 3
	elif ability == SHED and ticks == 8:
		_hold_still()
	elif ability == SOFTY and ticks == 9:
		_strike(foe, _fighter(), 100)


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		await _check_shed_skin(all)


## A move whose use the game skipped, as after a hitch, lands where it would have.
func test_r3_what_lands_unannounced_is_in_its_place() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		for ability: StringName in MOMENTS:
			await _check_what_lands_unannounced(ability)


## An outline comes over the Charmer from the top down. As it is used it steps back out of that,
## which goes on standing where the Charmer is in the fight, and shakes at a blow struck at it. It
## falls in, a `?` stands over the nearest enemy, and the snake shoots out and bites who is near.
func _check_shed_skin(all: bool) -> void:
	_stand_apart(SHED)
	var foes: Array[Combatant] = _battle.monsters
	_cast(SHED, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 1)
	var splitting: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(splitting, _over_it(12, 40), _any()), 20, "an outline comes over its head")
	assert_eq(_lit(splitting, _over_it(0, 10)), 0, "and has not come to its feet")
	var from: int = _cast(SHED).tick
	_play_into(from + 4)
	assert_eq(_off_its_place(), Vector2(-STEPS_BACK, 0.0), "it has stepped back out of it")
	assert_gte(_tall(await _snap()), SKIN_TALL, "and the skin stands there")
	if all:
		await _check_as_it_slips_out(from)
	await _check_the_skin_is_struck(from)
	if all:
		await _check_who_stands_by_it(from)
	_play_into(from + 16)
	assert_eq(_word_said(), "?", "somebody wonders")
	var over: float = absf(_word_of(_user).position.x - _feet_of(foes[0].id).x)
	assert_lt(over, 4.0, "the nearest enemy")
	assert_eq(_teeth(await _snap()), 0, "nothing bites yet")
	_play_into(from + 19)
	var out: Dictionary[Vector2i, Color] = await _snap()
	assert_true(_snake().headless, "the snake is on its way")
	assert_gt(_lit(out, _before_it(foes[0].id), _any()), 12, "along the line")
	if all:
		assert_gte(_tall(out), SKIN_TALL, "the skin has not fallen in")
	else:
		assert_lt(_lit(out, _over_it(8, 20)), 6, "the skin has fallen in")
	_play_into(from + 20)
	var bites: Dictionary[Vector2i, Color] = await _snap()
	for i: int in 3:
		var teeth: int = _lit(bites, _about(foes[i].id, 7), [Color.WHITE])
		assert_eq(teeth > 6, i == 0, "it bites enemy %d" % (i + 1))
	_play_into(from + 27)
	assert_true(_is_itself(), "it stands in its place again")
	if all:
		await _check_what_is_left_of_it(from)
	assert_eq((await _snap()).size(), 0, "it is all gone")


## An enemy strikes the skin: that leans over, its feet where they are, and the blow meets nobody.
func _check_the_skin_is_struck(from: int) -> void:
	var foe: Combatant = _battle.monsters[0]
	var before: Dictionary[Vector2i, Color] = await _snap()
	foe.x = _fighter().x + 1.0
	foe.ready_tick = _battle.tick
	foe.windup_ticks = 2
	_play_to(from + 8)
	_hold_still()
	var blows := func(event: SimEvent) -> bool:
		return event.kind == SimEvent.Kind.MISSED and event.target_id == _user
	assert_true(_heard.any(blows), "a blow is struck at it")
	var after: Dictionary[Vector2i, Color] = await _snap()
	assert_ne(_middle_of_row(after, 26), _middle_of_row(before, 26), "its head is knocked over")
	assert_eq(_middle_of_row(after, 1), _middle_of_row(before, 1), "and its feet stay")
	assert_eq(_off_its_place(), Vector2(-STEPS_BACK, 0.0), "the Charmer stands behind it")
	foe.x = _fighter().x + _apart[0]


## With its augments: the stripes of the snake light up one after another, and loose folds hang on
## the arms of every enemy.
func _check_as_it_slips_out(from: int) -> void:
	var stripes: Array[int] = []
	for after: int in [4, 5]:
		_play_into(from + after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		stripes.append(
			_bright(drawn, Rect2i(Vector2i(_feet_of(_user)) + Vector2i(-50, -60), Vector2i(38, 60)))
		)
	assert_gt(stripes[1], stripes[0], "one stripe after another shines")
	for id: int in _foe_ids().slice(0, 3):
		assert_gt(_lit(await _snap(), _about(id, 10), [_tone().dim]), 6, "folds hang on %d" % id)


## Flakes of the skin sting whoever stands by it, and nobody else.
func _check_who_stands_by_it(from: int) -> void:
	for after: int in [10, 15]:
		_play_into(from + after)
		await _check_seen_stung([_battle.monsters[0].id], "%d" % after)


func _check_seen_stung(reached: Array[int], what: String) -> void:
	assert_eq(_named_at(_sim.tick), reached, "setup: %s" % what)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for id: int in _foe_ids().slice(0, 3):
		var middle := Rect2i(_mid(id) - Vector2i(3, 3), Vector2i(7, 7))
		assert_eq(_bright(drawn, middle) > 3, reached.has(id), "%s: %d is stung" % [what, id])


## With its augments: a scrap sticks over the face of whoever was near, a second skin stays round
## the Charmer as long as its shield does, and the folds and the scrap are gone in their time.
func _check_what_is_left_of_it(from: int) -> void:
	var foes: Array[Combatant] = _battle.monsters
	var faces := CharmerFaces.new(_drawer())
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for i: int in 3:
		var eyes := Rect2i(faces.eyes_of(foes[i].id))
		assert_eq(_lit(drawn, eyes, [_tone().dim]) > 2, i == 0, "a scrap over the face of %d" % i)
	assert_gt(_lit(drawn, _over_it(0, 40), [_tone().dim]), 30, "another skin is round it")
	_play_into(from + 41)
	drawn = await _snap()
	assert_eq(_lit(drawn, _about(foes[1].id, 10)), 0, "the folds are gone")
	assert_gt(_lit(drawn, Rect2i(faces.eyes_of(foes[0].id))), 2, "the scrap is not")
	_fighter().statuses.erase(AbilityEffect.Status.SHIELDED)
	_play_into(from + 51)


func _snake() -> CharmerCompanion:
	return _world.character(_user).companion as CharmerCompanion


## The box of what stands where the Charmer does in the fight, from [param low] to [param high]
## pixels over the floor.
func _over_it(low: int, high: int) -> Rect2i:
	var feet := Vector2i(_feet_of(_user))
	return Rect2i(feet.x - 9, feet.y - high, 19, high - low)


## Between the Charmer and fighter [param id], over the floor.
func _before_it(id: int) -> Rect2i:
	var feet := Vector2i(_feet_of(_user))
	var wide: int = int(_feet_of(id).x) - feet.x - 20
	return Rect2i(feet.x + 13, feet.y - 60, wide, 55)


## How many pixels of [param drawn] over the Charmer's place are those of an outline.
func _tall(drawn: Dictionary[Vector2i, Color]) -> int:
	var top: int = 0
	for at: Vector2i in _only(drawn, _over_it(0, 50), [_tone().colour, _tone().hot]):
		top = maxi(top, int(_feet_of(_user).y) - at.y)
	return top


## The white pixels of [param drawn] at the enemies.
func _teeth(drawn: Dictionary[Vector2i, Color]) -> int:
	var found: int = 0
	for id: int in _foe_ids().slice(0, 3):
		found += _lit(drawn, _about(id, 7), [Color.WHITE])
	return found


## The middle, in pixels, of what [param drawn] has of the skin [param high] pixels over the floor.
func _middle_of_row(drawn: Dictionary[Vector2i, Color], high: int) -> int:
	var feet := Vector2i(_feet_of(_user))
	var row := Rect2i(feet.x - 10, feet.y - high - 1, 21, 1)
	var least: int = row.end.x
	var most: int = row.position.x
	for at: Vector2i in _only(drawn, row, [_tone().colour, _tone().hot]):
		least = mini(least, at.x)
		most = maxi(most, at.x)
	return (least + most) / 2


# --- R4 ------------------------------------------------------------------------


## Whatever cuts a move short, the Charmer has its snake and stands in its place in that very
## frame. What is on its way still lands where it is seen.
func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in MOMENTS:
		_fight(_five_of_each())
		await _check_what_is_out_still_lands(ability)
		await _check_it_goes_along(ability)
		_fight(_five_of_each())
		_check_it_lets_go(ability, MOMENTS[ability], DANCE if ability != DANCE else SHED)


## Whole again, it has the head of its snake too.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	super(what, slack)
	assert_false(_snake().headless, "%s: with the head of its snake" % what)


## Out of its skin nothing touches it: it is stunned all the same.
func _stunned() -> void:
	_fighter().statuses.erase(AbilityEffect.Status.UNTOUCHABLE)
	super()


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


## A step and a strike in the middle of [param ability] end nothing of it: it goes along to where
## the fight takes it.
func _check_it_goes_along(ability: StringName) -> void:
	_play_a_move(ability, 4)
	_fighter().x += 0.5
	_fighter().attack_range = Battle.MELEE_REACH  # with it, from where it stands
	_fighter().state = Combatant.State.IDLE
	_fighter().ready_tick = _battle.tick
	_heard.clear()
	for later: int in range(1, 9):
		_play_tick()
		var what: String = "%s, a step and a strike, %d" % [ability, later]
		assert_false(_is_itself(), "%s: it goes on" % what)
		if ability == SHED:
			assert_gte(_tall(await _snap()), SKIN_TALL, "%s: the skin stands there" % what)
			assert_eq(_off_its_place(), Vector2(-STEPS_BACK, 0.0), what)
	var strikes := func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.ATTACK_STARTED
	assert_true(_heard.any(strikes), "setup: it strikes")
	_let_it_be()
