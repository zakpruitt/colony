extends HeroCardsFixture
## Acceptance tests for specs/407-the-charmer/spec.md: what its cards say is so in a fight (R2),
## each move is drawn on its beat (R3) and lets go (R4). R1 is test_380_every_class with the
## Charmer's table, R6 and R7 the tests over every hero, and R5 the tables of `dev.py parties` in
## the pull request.

const SEED: int = 407
const SHED: StringName = &"shed_skin"
const SOFTY: StringName = &"big_softy"
const DANCE: StringName = &"snake_dance"
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/charmer.gd")
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, in
## the middle of what it does, and just after it is used.
const MOMENTS: Dictionary[StringName, Array] = {
	&"shed_skin": [-1, 19, 3],
	&"big_softy": [-1, 22, 3],
	&"snake_dance": [-1, 15, 3],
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
		await _check_big_softy(all)
		await _check_snake_dance(all)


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


## The snake leaves the hood and goes round the party, longer and longer. It lies there in loops,
## half of each before the figures and half behind, its head over the end the enemies are at. A blow
## that a shield takes has its scales ripple. As the shields end it draws together, and it is on the
## hood again.
func _check_big_softy(all: bool) -> void:
	_stand_apart(SOFTY)
	_cast(SOFTY, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 1)
	assert_true(_snake().taken, "the snake has left the hood")
	var some: int = (await _snap()).size()
	_play_to(_sim.tick + 2)
	assert_gt((await _snap()).size(), some * 5 / 4, "it grows")
	var from: int = _cast(SOFTY).tick
	_play_into(from + 8)
	await _check_it_lies_round_them(3 if all else 2)
	if all:
		await _check_the_cold([_battle.monsters[0].id], true)
		for lands: int in [10, 20, 30]:
			await _check_it_squeezes(from + lands)
		await _check_its_tail(from + 40)
		await _check_the_cold([], false)
	else:
		await _check_it_ripples()
		_play_into(from + 19)
		assert_gt(_lit(await _over_figures(), _past_the_head(), [_tone().hot]), 2, "its tongue")
		_play_into(from + 23)
		assert_eq(_lit(await _over_figures(), _past_the_head(), [_tone().hot]), 0, "is in again")
	var ends: int = from + (60 if all else 50)
	_play_into(ends - 1)
	var whole: int = (await _snap()).size()
	assert_true(_snake().taken, "it lies there as long as the shields hold")
	_play_into(ends + 3)
	assert_lt((await _snap()).size(), whole / 2, "it draws together")
	_play_into(ends + 6)
	assert_eq((await _snap()).size(), 0, "it is all gone")
	assert_false(_snake().taken, "and is on the hood again")
	if not all:
		_play_a_move(SOFTY, 9)
		for hero: Combatant in _battle.heroes:
			hero.statuses.erase(AbilityEffect.Status.SHIELDED)
		_play_to(_sim.tick + 6)
		assert_false(_snake().taken, "with the last shield broken it goes at once")


## The snake lies before every hero and behind it, in [param loops] loops, and before no enemy. Its
## head is over the end the enemies are at, or beside the Rogue, who is hurt most, while that mends.
func _check_it_lies_round_them(loops: int) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var over: Dictionary[Vector2i, Color] = await _over_figures()
	for hero: Combatant in _battle.heroes:
		var feet := Vector2i(_feet_of(hero.id))
		var legs := Rect2i(feet.x - 5, feet.y - 9, 11, 8)
		assert_gt(_lit(over, legs), 80, "it lies before %s" % hero.def_id)
		var body := Rect2i(feet.x - 5, feet.y - 24, 11, 24)
		assert_gt(_lit(drawn, body) - _lit(over, body), 5, "and behind %s" % hero.def_id)
	var rogue: Combatant = _battle.heroes[1]
	assert_eq(_loops_at(over, int(_feet_of(rogue.id).x) - 9), loops, "in %d loops" % loops)
	for i: int in range(1, 3):
		assert_eq(_lit(drawn, _about(_battle.monsters[i].id)), 0, "it leaves the enemies be")
	var mends: bool = rogue.has_status(AbilityEffect.Status.MENDING)
	var beside := Rect2i(Vector2i(_feet_of(rogue.id)) + Vector2i(2, -26), Vector2i(18, 24))
	assert_eq(_lit(over, _head_box(), [Color.WHITE]) > 0, not mends, "its head is up")
	assert_eq(_lit(over, beside, [Color.WHITE]) > 3, mends, "or on somebody's lap, its eye shut")


## A blow meets the shield of the Charmer: the snake's back goes up and down, and bits fly off it.
func _check_it_ripples() -> void:
	var still: Array[int] = _back_of(await _over_figures())
	_play_tick()
	assert_eq(_back_of(await _over_figures()), still, "it lies still")
	_strike(_battle.monsters[0], _fighter(), 100)
	_play_tick()
	assert_ne(_back_of(await _over_figures()), still, "a blow has it ripple")
	assert_gt(_drawer()._spark_at.size(), 0, "bits fly off its scales")
	_play_to(_sim.tick + 5)
	assert_eq(_back_of(await _over_figures()), still, "and it lies still again")


## Its scales are pale while it has the enemies [param slowed], if [param pale], and cold air is
## round the feet of those and of no other.
func _check_the_cold(slowed: Array[int], pale: bool) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	var bands: Array[Color] = [_tone().colour, CharmerSnake.pale_of(_tone())]
	var loops: Rect2i = _round_them()
	assert_gt(_lit(drawn, loops, [bands[1 if pale else 0]]), 40, "pale: %s" % pale)
	assert_eq(_lit(drawn, loops, [CharmerSnake.pale_shade_of(_tone())]) > 0, pale, "all of it")
	for i: int in 3:
		var id: int = _battle.monsters[i].id
		var feet := Rect2i(Vector2i(_feet_of(id)) - Vector2i(11, 6), Vector2i(22, 6))
		assert_eq(_lit(drawn, feet) > 5, slowed.has(id), "cold air round enemy %d" % (i + 1))


## A loop comes up round the enemy that is near and closes at tick [param lands]: that is pressed
## thin, and no other.
func _check_it_squeezes(lands: int) -> void:
	var foes: Array[Combatant] = _battle.monsters
	_play_to(lands - 1)
	await _check_seen_at([foes[0].id], "a loop closes, %d" % lands)
	assert_eq(_world.character(foes[0].id).loans.squeezed, Vector2.ONE, "it is not shut yet")
	_play_into(lands)
	assert_eq(_named_at(lands), [foes[0].id] as Array[int], "setup: who is near")
	await _check_seen_at([foes[0].id], "it is shut, %d" % lands)
	for i: int in 3:
		var pressed: bool = _world.character(foes[i].id).loans.squeezed.x < 1.0
		assert_eq(pressed, i == 0, "enemy %d is squeezed" % (i + 1))


## The tail shoots out along the floor under the enemy that is near, by tick [param lands]: that
## lies on its back until it is itself again, and no other.
func _check_its_tail(lands: int) -> void:
	var foes: Array[Combatant] = _battle.monsters
	_play_into(lands - 3)
	assert_eq(_laid_over(), [] as Array[int], "they stand")
	_play_into(lands)
	var feet := Rect2i(Vector2i(_feet_of(foes[0].id)) - Vector2i(8, 7), Vector2i(16, 7))
	assert_gt(_lit(await _over_figures(), feet), 12, "the tail is under its feet")
	_play_into(lands + 3)
	assert_eq(_laid_over(), [foes[0].id] as Array[int], "it lies on its back")
	_play_into(lands + 13)
	assert_eq(_laid_over(), [] as Array[int], "and stands again")


## It lifts its flute, and notes float over to every enemy. The snake comes out from the hood and
## sways, and they lean to and fro with it, a spiral before their eyes. On the last note the snake
## shoots along the line and bites every one of them.
func _check_snake_dance(all: bool) -> void:
	# With its augments: one alone, and two side by side.
	var together: Array[float] = [1.9, 5.0, 6.0]
	_stand_apart(DANCE, together if all else _apart)
	var foes: Array[int] = _foe_ids().slice(0, 3)
	_cast(DANCE, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 1)
	assert_eq(_world.character(_user).look.pose, &"play", "it plays")
	assert_true(_snake().headless, "and the snake comes out")
	var from: int = _cast(DANCE).tick
	_hold_still()
	_play_into(from + 2)
	await _check_they_lean(1.0)
	var out: float = _eye_of_the_snake(await _snap())
	assert_gt(_lit(await _snap(), _over_the_way()), 8, "notes fly over to those further off")
	if all:
		await _check_the_notes_burst(from + 4)
	_play_into(from + 5)
	assert_eq(_world.character(_user).look.pose, &"play", "it plays on")
	_play_into(from + 6)
	await _check_they_lean(-1.0)
	assert_lt(_eye_of_the_snake(await _snap()), out - 6.0, "as the snake does")
	if all:
		await _check_they_bump(from + 9)
	_play_into(from + 14)
	assert_eq(_teeth(await _snap()), 0, "nothing bites yet")
	_play_into(from + 15)
	_play_frames(3)
	assert_gt(_lit(await _snap(), _before_it(foes[0]), _any()), 12, "the snake is on its way")
	_play_into(from + 16)
	assert_eq(_named_at(_sim.tick), foes, "setup: it bites them all")
	var bites: Dictionary[Vector2i, Color] = await _snap()
	for id: int in foes:
		var teeth: int = _lit(bites, _about(id, 9), [Color.WHITE])
		assert_eq(teeth > 20, all, "how long the fangs are that bite %d: %d" % [id, teeth])
		assert_gt(teeth, 10, "%d is bitten" % id)
	_play_into(from + 18)
	assert_eq(_thrown(), foes, "it throws them up")
	if all:
		await _check_the_second_verse(from)
	else:
		_play_into(from + 21)
	assert_eq((await _snap()).size(), 0, "it is all gone")
	assert_true(_is_itself(), "it has put its flute away")
	assert_false(_snake().headless, "and its snake is on the hood")


## All three lean, to the right for a [param way] of 1, and each has a spiral before its eyes.
func _check_they_lean(way: float) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for id: int in _foe_ids().slice(0, 3):
		assert_eq(signf(_lean_of(id)), way, "enemy %d leans" % id)
		assert_gt(_lit(drawn, _eyes_of(id, 4), [_tone().colour, _tone().hot]), 5, "and stares")


## With its augments: a bent note is at every head by tick [param lands], and bursts on it: bits of
## it fly, and it is there no more.
func _check_the_notes_burst(lands: int) -> void:
	_play_to(lands - 1)
	var sparks: int = _drawer()._spark_at.size()
	_play_into(lands)
	assert_eq(_named_at(lands), _foe_ids().slice(0, 3), "setup: every note hurts")
	assert_gte(_drawer()._spark_at.size(), sparks + 3, "bits of them fly")
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for id: int in _foe_ids().slice(0, 3):
		var over := Rect2i(_eyes_of(id, 6).position, Vector2i(13, 5))
		assert_gt(_lit(drawn, over, [_tone().hot]), 3, "one bursts on enemy %d" % id)


## With its augments: the two side by side come together and knock into each other at tick
## [param lands]; the one alone lies on its back a moment after that.
func _check_they_bump(lands: int) -> void:
	var foes: Array[int] = _foe_ids().slice(0, 3)
	_play_to(lands - 3)
	var apart: float = _between_bodies(foes[1], foes[2])
	_play_to(lands - 1)
	assert_lt(_between_bodies(foes[1], foes[2]), apart - 2.0, "two come together")
	_play_into(lands)
	assert_eq(_named_at(lands), foes, "setup: all of them are hurt")
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var meet := Rect2i(_mid(foes[1]) + Vector2i(1, -10), Vector2i(14, 16))
	assert_gt(_lit(drawn, meet, [Color.WHITE]), 5, "a star where they knock")
	assert_gt(_lit(drawn, _about(foes[0], 12), [Color.WHITE]), 5, "and where one trips")
	_play_into(lands + 2)
	assert_eq(_laid_over(), [foes[0]] as Array[int], "that one lies on its back")
	assert_gt(_between_bodies(foes[1], foes[2]), apart + 2.0, "the others are thrown apart")


## With its augments: they sway on after the bite, notes round their heads, until the stun is over;
## and long low notes hang round their feet as long as they are slowed.
func _check_the_second_verse(from: int) -> void:
	var foes: Array[int] = _foe_ids().slice(0, 3)
	_play_into(from + 22)
	await _check_they_lean(-1.0)
	assert_true(_snake().headless, "and so does the snake")
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for id: int in foes:
		assert_gt(_lit(drawn, _at_feet_of(id), [_tone().dim, _tone().colour]), 12, "a low note")
		var head := Vector2i(_drawer().head_of(id))
		var over := Rect2i(head - Vector2i(13, 12), Vector2i(27, 12))
		assert_gt(_lit(drawn, over, [_tone().colour, _tone().hot]), 4, "and notes round its head")
	_play_into(from + 30)
	assert_true(_is_itself(), "it has put its flute away")
	drawn = await _snap()
	for id: int in foes:
		assert_eq(_lean_of(id), 0.0, "enemy %d is itself" % id)
		assert_gt(_lit(drawn, _at_feet_of(id)), 12, "but for the notes at its feet")
	_play_into(from + 57)


## How far fighter [param id]'s figure leans, in radians, to the right above 0.
func _lean_of(id: int) -> float:
	return (_world.character(id).get_node(^"Mirror") as Node2D).rotation


## How far it is from the middle of the body of fighter [param left], as it is drawn, to that of
## [param right].
func _between_bodies(left: int, right: int) -> float:
	var faces := CharmerFaces.new(_drawer())
	return faces.body_of(right).get_center().x - faces.body_of(left).get_center().x


## Over the heads from the nearest enemy to the furthest, where nothing is but what flies.
func _over_the_way() -> Rect2i:
	var from := Vector2i(_feet_of(_battle.monsters[0].id)) + Vector2i(13, -46)
	return Rect2i(from, Vector2i(int(_feet_of(_battle.monsters[2].id).x) - from.x - 10, 26))


func _eyes_of(id: int, half: int) -> Rect2i:
	var middle := Vector2i(CharmerFaces.new(_drawer()).eyes_of(id).get_center())
	return Rect2i(middle - Vector2i(half, half), Vector2i(2 * half + 1, 2 * half + 1))


func _at_feet_of(id: int) -> Rect2i:
	return Rect2i(Vector2i(_feet_of(id)) - Vector2i(12, 9), Vector2i(25, 9))


## The column the eye of the snake is in over the Charmer's hood, as [param drawn] has it.
func _eye_of_the_snake(drawn: Dictionary[Vector2i, Color]) -> float:
	var over := Rect2i(Vector2i(_feet_of(_user)) + Vector2i(-4, -44), Vector2i(44, 26))
	for at: Vector2i in _only(drawn, over, [Color.WHITE]):
		return at.x
	return NAN


func _snake() -> CharmerCompanion:
	return _world.character(_user).companion as CharmerCompanion


## What lies behind the figures is none of what is seen on them.
func _over_figures() -> Dictionary[Vector2i, Color]:
	var behind := _drawer().get_node(^"Behind") as CanvasItem
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## From the last of the party to the first, over the floor.
func _round_them() -> Rect2i:
	var last := Vector2i(_feet_of(_battle.heroes[-1].id))
	return Rect2i(last.x, last.y - 24, int(_feet_of(_user).x) - last.x, 24)


## Where the head of the snake is as it looks over its loops, and what is before its snout.
func _head_box() -> Rect2i:
	return Rect2i(Vector2i(_feet_of(_user)) + Vector2i(0, -36), Vector2i(24, 18))


func _past_the_head() -> Rect2i:
	return Rect2i(Vector2i(_feet_of(_user)) + Vector2i(21, -36), Vector2i(12, 18))


## How many loops of the snake lie one over the other in column [param x] of [param drawn]: each has
## a dim edge at its top, and the lowest one more at the floor.
func _loops_at(drawn: Dictionary[Vector2i, Color], x: int) -> int:
	var found: int = -1
	var before: bool = false
	for y: int in range(_floor_row() - 24, _floor_row()):
		var edge: bool = drawn.get(Vector2i(x, y), Color.BLACK) == _tone().dim
		found += 1 if edge and not before else 0
		before = edge
	return found


## The highest row of [param drawn] in every column from the last of the party to the first.
func _back_of(drawn: Dictionary[Vector2i, Color]) -> Array[int]:
	var span: Rect2i = _round_them()
	var rows: Array[int] = []
	rows.resize(span.size.x)
	rows.fill(0)
	for at: Vector2i in drawn:
		if span.has_point(at):
			rows[at.x - span.position.x] = maxi(rows[at.x - span.position.x], span.end.y - at.y)
	return rows


## The enemies whose figures lie on their backs.
func _laid_over() -> Array[int]:
	var found: Array[int] = []
	for id: int in _foe_ids().slice(0, 3):
		if absf((_world.character(id).get_node(^"Mirror") as Node2D).rotation) > 1.0:
			found.append(id)
	return found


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
		await _check_a_step_ends_nothing(ability)
		_fight(_five_of_each())
		_check_it_lets_go(ability, MOMENTS[ability], SHED)  # which begins with the figure whole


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


## Whether the Charmer is still in the middle of [param ability]: out of its skin, with its snake
## round the party, or with that out from its hood.
func _goes_on(ability: StringName) -> bool:
	match ability:
		SOFTY:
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
