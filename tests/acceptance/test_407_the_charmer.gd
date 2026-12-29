extends CharmerFixture
## Acceptance tests for specs/407-the-charmer/spec.md: what its cards say is so in a fight (R2), and
## each move is drawn on its beat (R3), with nothing read for it in a fight (R7). That it lets go (R4)
## and leaves nothing over an empty place (R8) is test_407_the_charmer_lets_go; R1 is
## test_380_every_class with the Charmer's table, R6 and the rest of R7 the tests over every hero,
## and R5 the tables of `dev.py parties` in the pull request.

## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/charmer.gd")
## The ticks after the bite at which what the snake has eaten goes on a step, and is hurt by that with
## an augment.
const STEPS: Array[int] = [5, 10, 15, 20]
## How far a guardian may be from its place, in pixels, and lean, in radians, as it shudders.
const SHUDDERS: float = 2.0
const LEANS: float = 0.1
## The bits that a skin which bursts goes to pieces in, at the least.
const SCRAPS: int = 12

# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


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
		await _check_swallowed_whole(all)


## A move whose use the game skipped, as after a hitch, lands where it would have.
func test_r3_what_lands_unannounced_is_in_its_place() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		for ability: StringName in _four:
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
	var stands: Dictionary[Vector2i, Color] = await _snap()
	assert_gte(_tall(stands), SKIN_TALL, "and the skin stands there")
	assert_eq(_eye_holes(stands), 2, "a hole in it for each eye")
	if all:
		await _check_as_it_slips_out(from)
	await _check_the_skin_is_struck(from)
	if all:
		assert_gt(_bright(await _behind_figures(), _tail_box()), 12, "light is on its tail as well")
		await _check_who_stands_by_it(from)
	_play_into(from + 16)
	assert_eq(_word_said(), "?", "somebody wonders")
	var over: float = absf(_word_of(_user).position.x - _feet_of(foes[0].id).x)
	assert_lt(over, 4.0, "the nearest enemy")
	assert_eq(_teeth(await _snap()), 0, "nothing bites yet")
	assert_eq(_drawer()._spark_at.is_empty(), all, "bits fly off one that falls in")
	_play_into(from + 18)
	assert_lt(_outline(await _snap()), _outline(stands) - 4, "it is worn thin, or falls in")
	_play_into(from + 19)
	var out: Dictionary[Vector2i, Color] = await _snap()
	assert_true(_snake().headless, "the snake is on its way")
	assert_gt(_lit(out, _before_it(foes[0].id), _any()), 12, "along the line")
	if all:
		assert_gte(_tall(out), SKIN_TALL, "the skin has not fallen in")
		assert_eq(_eye_holes(out), 2, "it looks at them yet")
	else:
		assert_lt(_lit(out, _over_it(8, 20)), 6, "the skin has fallen in")
	_play_into(from + 20)
	var bites: Dictionary[Vector2i, Color] = await _snap()
	for i: int in 3:
		var teeth: int = _lit(bites, _about(foes[i].id, 7), [Color.WHITE])
		assert_eq(teeth > 6, i == 0, "it bites enemy %d" % (i + 1))
	assert_eq(_eye_holes(bites), 0, "the skin is gone")
	assert_eq(_drawer()._spark_at.size() >= SCRAPS, all, "in scraps: %s" % all)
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
	assert_false(_drawer()._spark_at.is_empty(), "bits fly off it")
	var after: Dictionary[Vector2i, Color] = await _snap()
	assert_ne(_middle_of_row(after, 26), _middle_of_row(before, 26), "its head is knocked over")
	assert_eq(_middle_of_row(after, 1), _middle_of_row(before, 1), "and its feet stay")
	assert_eq(_off_its_place(), Vector2(-STEPS_BACK, 0.0), "the Charmer stands behind it")
	foe.x = _fighter().x + _apart[0]


## With its augments: the stripes of the snake light up one after another, from its head down to the
## end of its tail, and loose folds hang on the arms of every enemy.
func _check_as_it_slips_out(from: int) -> void:
	var tail: Rect2i = _tail_box()
	var stripes: Array[int] = []
	var down: Array[int] = []
	for after: int in [4, 5]:
		_play_into(from + after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		stripes.append(_bright(drawn, tail))
		down.append(tail.position.y)
		for at: Vector2i in _only(drawn, tail, [Color.WHITE, _tone().hot]):
			down[-1] = maxi(down[-1], at.y)
	assert_gt(stripes[1], stripes[0], "one stripe after another shines")
	assert_gt(down[1], down[0] + 3, "each lower than the one before")
	assert_eq(_bright(await _behind_figures(), tail), 0, "and none yet of those behind it")
	for id: int in _foe_ids().slice(0, 3):
		assert_gt(_lit(await _snap(), _about(id, 10), [_tone().dim]), 6, "folds hang on %d" % id)


## Where the snake hangs down behind the Charmer.
func _tail_box() -> Rect2i:
	return Rect2i(Vector2i(_feet_of(_user)) + Vector2i(-50, -60), Vector2i(38, 60))


## Flakes of the skin fly at whoever stands by it and sting, and nobody else.
func _check_who_stands_by_it(from: int) -> void:
	var foe: int = _battle.monsters[0].id
	_play_into(from + 10)
	await _check_seen_stung([foe], "the second time")
	var skin: Array[Color] = [_tone().colour, _tone().hot]
	_play_into(from + 14)
	assert_gt(_lit(await _snap(), _before_it(foe), skin), 3, "flakes are on their way")
	_play_into(from + 15)
	assert_eq(_lit(await _snap(), _before_it(foe), skin), 0, "and have come")
	await _check_seen_stung([foe], "the third time")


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
	_stand_apart(SOFTY, [2.8 if all else 1.9, 4.6, 6.0])  # so far, the cold has floor to cross
	_cast(SOFTY, SimEvent.Kind.ABILITY_STARTED)
	_play_into(_sim.tick + 1)
	assert_true(_snake().taken, "the snake has left the hood")
	var some: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(some.values().count(Color.WHITE), 0, "its head is on its way round")
	assert_eq((await _over_figures()).values().count(Color.WHITE), 0, "behind them")
	_play_to(_sim.tick + 2)
	assert_gt((await _snap()).size(), some.size() * 5 / 4, "it grows")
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
	assert_eq(_lit(await _over_figures(), _round_them(), [Color.WHITE]), 0, "no light is on it")
	_strike(_battle.monsters[0], _fighter(), 100)
	_play_tick()
	assert_ne(_back_of(await _over_figures()), still, "a blow has it ripple")
	assert_gt(_lit(await _over_figures(), _round_them(), [Color.WHITE]), 2, "light runs over it")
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
	# But for the end where its head lies on a lap, its eye shut.
	loops.size.x = int(_feet_of(_battle.heroes[1].id).x) - loops.position.x - 10
	assert_eq(_lit(drawn, loops, [Color.WHITE]) > 0, pale, "and ice glints on it: %s" % pale)
	var near: Rect2i = _before_it(_battle.monsters[0].id)
	var low := Rect2i(near.position.x + 8, _floor_row() - 6, near.size.x - 16, 6)
	assert_eq(_lit(drawn, low, _any()) > 0, not slowed.is_empty(), "cold air goes out to them")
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
	await _check_it_goes_round(foes[0].id, "as it closes")
	assert_eq(_world.character(foes[0].id).loans.squeezed, Vector2.ONE, "it is not shut yet")
	_play_into(lands)
	assert_eq(_named_at(lands), [foes[0].id] as Array[int], "setup: who is near")
	await _check_seen_at([foes[0].id], "it is shut, %d" % lands)
	await _check_it_goes_round(foes[0].id, "shut")
	for i: int in 3:
		var pressed: bool = _world.character(foes[i].id).loans.squeezed.x < 1.0
		assert_eq(pressed, i == 0, "enemy %d is squeezed" % (i + 1))


## Half of the loop round enemy [param id] lies before it and half behind.
func _check_it_goes_round(id: int, what: String) -> void:
	var over: int = _lit(await _over_figures(), _about(id), _any())
	assert_gt(over, 40, "%s: it lies before it" % what)
	assert_gt(_lit(await _snap(), _about(id), _any()), over + 20, "%s: and behind it" % what)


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
	var played: Dictionary[Vector2i, Color] = await _snap()
	var out: float = _eye_of_the_snake(played)
	assert_gt(_lit(played, _over_the_way()), 8, "notes fly over to those further off")
	assert_eq(_notes_like(CharmerNotes.PLAIN, played) > 0, not all, "in tune: %s" % (not all))
	assert_eq(_notes_like(CharmerNotes.BENT, played) > 0, all, "or bent: %s" % all)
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
	var last: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_teeth(last), 0, "nothing bites yet")
	assert_eq(
		_notes_like(CharmerNotes.LONG, last) > 0, all, "the last note is a long one: %s" % all
	)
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


## The snake leaves the hood, grows and closes its jaws over the strongest enemy: nobody stands
## there any more, and a lump with two eyes goes down the snake, a step every half second. Then it
## comes up again and flies out of the jaws, and as the blow lands whoever is near where it stood is
## thrown off its feet, and nobody else.
func _check_swallowed_whole(all: bool) -> void:
	_stand_apart(MEAL, AT_TABLE)
	var foes: Array[int] = _foe_ids().slice(0, 3)
	var inside: Array[int] = foes.slice(1 if all else 2)
	_cast(MEAL, SimEvent.Kind.ABILITY_STARTED)
	assert_true(_snake().taken, "the snake has left the hood")
	var some: int = (await _snap()).size()
	_play_to(_sim.tick + 3)
	assert_gt((await _snap()).size(), some * 2, "it grows")
	assert_eq(_out_of_sight(), [] as Array[int], "everybody stands there yet")
	var from: int = _cast(MEAL).tick
	_hold_still()
	assert_eq(_word_said(), "GULP", "it swallows")
	assert_eq(_word_of(_user).position.x, _feet_of(foes[2]).x, "the strongest")
	assert_eq(_out_of_sight(), inside, "and that is out of sight")
	var gone: float = -INF
	for step: int in STEPS:
		_play_to(from + step - 2)
		var lumps: Array[Vector2i] = _lumps(await _snap())
		assert_eq(lumps.size(), inside.size(), "a lump for each, %d" % step)
		assert_gt(_down_the_snake(lumps), gone + 2.0, "a step further down, %d" % step)
		gone = _down_the_snake(lumps)
		await _check_it_is_chewed(from, step, foes[2] if all else -1)
	assert_eq(_out_of_sight(), inside, "it is in there yet")
	_play_into(from + 24)
	assert_eq(_out_of_sight(), [] as Array[int], "it has come out")
	assert_eq(_thrown(), inside, "and flies")
	assert_eq(_lumps(await _snap()).size(), 0, "no lump is left")
	_play_into(from + 25)
	assert_eq(_named_at(_sim.tick), foes.slice(1), "setup: who is near")
	await _check_seen_at(foes.slice(1), "slime bursts on them")
	_play_to(from + 26)
	assert_eq(_thrown(), foes.slice(1), "they are thrown off their feet")
	if all:
		await _check_what_comes_out_with_it(from)
	_play_into(from + (66 if all else 31))
	assert_eq((await _snap()).size(), 0, "it is all gone")
	assert_true(_is_itself(), "it has its snake again")
	assert_false(_snake().taken, "on its hood")
	for id: int in foes:
		assert_eq(_off_its_place(id), Vector2.ZERO, "%s stands in its place" % _name_of(id))


## With its augments whoever is in the snake is squeezed as it goes on, [param step] ticks after the
## bite at tick [param from]: its eyes are shut, bits of slime fly off it and off nobody else, and
## by the last step, far down the tail, light has run up the stripes from it to the hood. Without
## them ([param id] is -1) nothing is.
func _check_it_is_chewed(from: int, step: int, id: int) -> void:
	var lands: int = from + step
	_play_to(lands - 1)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	if id == -1 or step == STEPS[-1]:
		var light: int = _lit(drawn, _over_its_back(), [_tone().hot])
		assert_eq(light > 20, id != -1, "light goes up its stripes: %s" % (id != -1))
	var lumps: Array[Vector2i] = _lumps(drawn)
	var had: int = _drawer()._spark_at.size()
	_play_into(lands)
	var chewed: Array[int] = []
	if id != -1:
		chewed.append(id)
	assert_eq(_named_at(lands), chewed, "setup: who is hurt inside")
	assert_eq(_lumps(await _snap()).is_empty(), id != -1, "it is squeezed: %s" % (id != -1))
	var bits: PackedVector2Array = _drawer()._spark_at.slice(had)
	assert_eq(bits.is_empty(), id == -1, "bits fly: %s" % (id != -1))
	for bit: Vector2 in bits:
		var near: float = INF
		for lump: Vector2i in lumps:
			near = minf(near, bit.distance_to(lump))
		assert_lt(near, 16.0, "off the one in there")


## With its augments: a ring of bubbles goes out as far as the burp stuns; two rows of tooth marks
## stay on the strongest as long as it bleeds, and on nobody else; and light goes up the stripes of
## the scarf from its tail to the hood as long as that mends.
func _check_what_comes_out_with_it(from: int) -> void:
	var foes: Array[int] = _foe_ids().slice(0, 3)
	var middle: Vector2i = _mid(foes[2])
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for side: int in [-1, 1]:
		var far := Rect2i(middle + Vector2i(32 * side - 9, -26), Vector2i(18, 40))
		assert_gt(_lit(drawn, far, _any()), 12, "bubbles go out to the side %d" % side)
	for after: int in [36, 39]:
		_play_into(from + after)
		drawn = await _snap()
		var hood: int = _lit(await _over_figures(), _over_its_back(), [_tone().hot])
		var all: int = _lit(drawn, _over_its_back(), [_tone().hot])
		assert_gt(all - hood, 15, "light goes up its tail, %d" % after)
		assert_eq(hood > 0, after == 39, "and comes to the hood, %d" % after)
	for after: int in [40, 64]:
		_play_to(from + after)
		drawn = await _snap()
		for i: int in 3:
			var marks: int = _lit(drawn, _about(foes[i], 9), _any())
			assert_eq(marks > 10, i == 2, "tooth marks on enemy %d, %d: %d" % [i + 1, after, marks])
			assert_eq(marks > 0, i == 2, "and nothing on the others")


## One too big for it stays where it stands. The snake winds round it, half of each loop before it
## and half behind, presses it at every step and lets go with a slap. A stun that did not take has
## the snake bite into it instead.
func test_r3_a_guardian_is_too_big_to_swallow() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		_calm()
		var guardian: Combatant = _battle.monsters[2]
		guardian.def_id = &"slime_king"
		guardian.fury = 0.3
		_world.cast.remove(guardian.id)
		_world.guardians.note(_sim)
		await _check_it_holds(guardian.id, all)
		if all:
			await _check_it_bites_into(guardian.id)


## The snake winds round guardian [param id], its head behind it and before it again. The loops
## press at each step, and at the blow they spring open and its tail slaps that one. With its
## augments light runs up the stripes, round behind it too.
func _check_it_holds(id: int, all: bool) -> void:
	var from: int = _alone_with(id)
	assert_eq(_word_said(), "", "nobody is swallowed")
	var most: Vector2 = _shudders_until(id, from + 3)
	assert_gt((await _snap()).values().count(Color.WHITE), 0, "its head goes round it")
	assert_eq((await _over_figures()).values().count(Color.WHITE), 0, "behind it")
	most = most.max(_shudders_until(id, from + 7))
	var body := Rect2i(CharmerFaces.new(_drawer()).body_of(id))
	var over: Dictionary[Vector2i, Color] = await _over_figures()
	var behind: Dictionary[Vector2i, Color] = await _behind_figures()
	assert_gt(_lit(over, body), body.get_area() / 3, "half of its loops lie before it")
	assert_gt(_lit(behind, body), body.get_area() / 5, "and half behind")
	for part: Dictionary[Vector2i, Color] in [over, behind]:
		assert_eq(_lit(part, body, [_tone().hot]) > 40, all, "light goes along them: %s" % all)
	for step: int in STEPS.slice(1) if not all else []:
		most = most.max(_shudders_until(id, from + step - 1))
		var wide: int = await _loops_wide(id)
		most = most.max(_shudders_until(id, from + step))
		assert_lt(await _loops_wide(id), wide - 2, "they press it, %d" % step)
	most = most.max(_shudders_until(id, from + 24))
	var shut: int = await _loops_wide(id)
	assert_true(_snake().taken, "until the blow")
	assert_eq(await _slap_on(id), 0, "nothing has struck it yet")
	_play_into(from + 25)
	assert_gt(await _loops_wide(id), shut + 20, "they spring open")
	assert_gt(await _slap_on(id), 20, "and it is slapped")
	_check_it_keeps_its_feet(id, most, from)


## The snake bites into guardian [param id], which shook its stun off: no loop lies round that, its
## head goes to and fro on it, and slime flies.
func _check_it_bites_into(id: int) -> void:
	var from: int = _alone_with(id, true)
	assert_eq(_word_said(), "", "nobody is swallowed")
	var most: Vector2 = _shudders_until(id, from + 4)
	assert_lt(await _loops_wide(id), 10, "no loop lies round it")
	most = most.max(_shudders_until(id, from + STEPS[1] + 1))
	_no_sparks()  # those of that step
	var heads: Dictionary[int, bool] = {}
	for tick: int in range(_sim.tick, from + STEPS[2]):
		most = most.max(_shudders_until(id, tick))
		for at: Vector2i in _only(await _snap(), _covered_by(id).grow(10), [Color.WHITE]):
			heads[at.x] = true
	assert_gt(heads.size(), 3, "the snake shakes its head")
	_play_to(from + STEPS[2] - 1)
	assert_false(_drawer()._spark_at.is_empty(), "slime flies")
	assert_true(_snake().taken, "until the blow")
	_play_into(from + 25)
	assert_lt(await _slap_on(id), 12, "nobody slaps it")
	_check_it_keeps_its_feet(id, most, from)


## The Charmer uses the ability on guardian [param id], which fights alone, as they do, and shakes
## its stun off if it was stunned a moment ago ([param before]): on which tick.
func _alone_with(id: int, before: bool = false) -> int:
	_stand_apart(MEAL, [1.0, 1.9, 2.9])
	if before:
		_stunned(_battle.combatant(id), 0.1)
	for other: Combatant in _battle.monsters:
		if other.id != id:
			other.state = Combatant.State.DEAD
			other.health = 0
	var from: int = _cast(MEAL).tick
	_hold_still()
	return from


## Plays on until [param tick]: how far guardian [param id] was from its place on the way at the
## most, in pixels, and how far it leaned. It is in sight all the while.
func _shudders_until(id: int, tick: int) -> Vector2:
	var most := Vector2.ZERO
	while _sim.tick < tick:
		_play_frames()
		assert_eq(_out_of_sight(), [] as Array[int], "it stays in sight")
		most = most.max(Vector2(_off_its_place(id).length(), absf(_lean_of(id))))
	return most


## Guardian [param id], which was as far from its place as [param most] says up to the blow of the
## use at tick [param from], and is not thrown by that, has only shuddered, and the snake is home.
func _check_it_keeps_its_feet(id: int, most: Vector2, from: int) -> void:
	for off: Vector2 in [most, _shudders_until(id, from + 32)]:
		assert_between(off.x, 0.5, SHUDDERS, "it shudders")
		assert_lt(off.y, LEANS, "and stays on its feet")
	assert_false(_snake().taken, "the snake is on the hood again")
	_play_to(from + 70)


## How far it is, by the floor, from one end of the loops round fighter [param id] to the other.
func _loops_wide(id: int) -> int:
	var low := Rect2i(Vector2i(_feet_of(id)) - Vector2i(50, 8), Vector2i(100, 6))
	var ends: Vector2i = _ends_of(await _over_figures(), low, [_drawer().dark, _tone().dim])
	return maxi(ends.y - ends.x, 0)


## How much is seen of a slap over the shoulder of guardian [param id].
func _slap_on(id: int) -> int:
	var shoulder := Rect2i(Vector2i(_feet_of(id)) - Vector2i(10, 36), Vector2i(30, 14))
	return _lit(await _over_figures(), shoulder, [_tone().hot, Color.WHITE])


## Whoever dies in the snake looks out of it no more. A ball of slime flies out in its place, and
## the blow lands on those round it.
func test_r3_one_may_die_inside() -> void:
	_fight()
	_stand_apart(MEAL, AT_TABLE)
	var foes: Array[int] = _foe_ids().slice(0, 3)
	var from: int = _cast(MEAL).tick
	_hold_still()
	_play_to(from + 9)
	assert_eq(_lumps(await _snap()).size(), 1, "setup: it is in there")
	_strike(_battle.heroes[1], _battle.combatant(foes[2]), ENDLESS * 2)
	_play_to(from + 14)
	assert_eq(_lumps(await _snap()).size(), 0, "its eyes are shut")
	var there := Rect2i(_mid(foes[1]) - Vector2i(20, 26), Vector2i(44, 40))
	assert_eq(_lit(await _snap(), there), 0, "nothing is where it stood")
	_play_to(from + 24)
	assert_gt(_lit(await _snap(), there, [_tone().colour]), 8, "slime flies there")
	_play_into(from + 25)
	assert_eq(_named_at(_sim.tick), [foes[1]] as Array[int], "setup: who is near")
	await _check_seen_at([foes[1]], "it bursts on that one")
	_play_into(from + 31)
	assert_eq((await _snap()).size(), 0, "it is all gone")


## What an ability before it has hung on an enemy (folds of skin, cold air, low notes) is not seen
## where that stood while it is in the snake, and what lands of one meanwhile does not hold its
## figure: it flies out of the mouth in its time.
func test_r3_nothing_hangs_where_nobody_stands() -> void:
	_fight(_five_of_each())
	for before: StringName in [SHED, SOFTY, DANCE]:
		_stand_apart(before, [1.0, 1.9, 2.9])
		var gone: Combatant = _battle.monsters[2]
		_play_to(_cast(before).tick + 18)
		_hold_still()
		var there := Rect2i(_mid(gone.id) - Vector2i(10, 30), Vector2i(21, 44))
		var from: int = _cast(MEAL).tick
		_play_to(from + 8)
		assert_has(_out_of_sight(), gone.id, "setup: it is inside")
		var bears: Array = gone.statuses.keys()
		assert_gt(bears.size(), 1, "setup: %s does something to it yet" % before)
		assert_eq(_lit(await _snap(), there), 0, "%s: nothing hangs there" % before)
		_play_to(from + 24)
		assert_lt(_off_its_place(gone.id).x, -8.0, "%s: it flies out of the mouth" % before)


## How far down the snake [param lumps] are, over the hood and down its hero's back.
func _down_the_snake(lumps: Array[Vector2i]) -> float:
	var sum: float = 0.0
	for at: Vector2i in lumps:
		sum += (at.y - at.x * _toward_foes()) / lumps.size()
	return sum


## The box fighter [param id]'s figure covers, in the world.
func _covered_by(id: int) -> Rect2i:
	var box: Rect2i = _box_over(_world.character(id))
	return Rect2i(box.position + Vector2i(_feet_of(id)), box.size)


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


## Between the Charmer and fighter [param id], over the floor.
func _before_it(id: int) -> Rect2i:
	var feet := Vector2i(_feet_of(_user))
	var wide: int = int(_feet_of(id).x) - feet.x - 20
	return Rect2i(feet.x + 13, feet.y - 60, wide, 55)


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
	var ends: Vector2i = _ends_of(drawn, row, [_tone().colour, _tone().hot])
	return (ends.x + ends.y) / 2


## The first column and the last that [param drawn] has one of [param colours] in within
## [param box]; the wrong way round when there is none.
func _ends_of(drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color]) -> Vector2i:
	var ends := Vector2i(box.end.x, box.position.x)
	for at: Vector2i in _only(drawn, box, colours):
		ends = Vector2i(mini(ends.x, at.x), maxi(ends.y, at.x))
	return ends


## How much [param drawn] has of the outline of the skin, up to where the snake is over it.
func _outline(drawn: Dictionary[Vector2i, Color]) -> int:
	return _lit(drawn, _over_it(0, 26), [_tone().colour, _tone().hot])


## For how many of the Charmer's eyes there is a hole in the skin as it stands upright.
func _eye_holes(drawn: Dictionary[Vector2i, Color]) -> int:
	var sheet: PixelSheet = PixelSheet.load_sheet(_world.looks.sheet_of(&"charmer"))
	var found: int = 0
	for eye: Vector2i in sheet.eyes(&"head"):
		var at: Vector2i = Vector2i(_feet_of(_user)) + eye - sheet.pivot - Vector2i(0, 1)
		found += 1 if drawn.get(at) == _drawer().dark else 0
	return found


## How many notes with [param rows] of pixels, as [CharmerNotes] has them, [param drawn] shows by
## themselves in the air.
func _notes_like(rows: Array[String], drawn: Dictionary[Vector2i, Color]) -> int:
	var found: int = 0
	for at: Vector2i in drawn:
		var is_one: bool = drawn[at] == _tone().hot
		for y: int in rows.size() if is_one else 0:
			for x: int in rows[y].length():
				var spot: Vector2i = at + Vector2i(x - rows[0].find("h"), y)
				var colour: Color = drawn.get(spot, Color.TRANSPARENT)
				is_one = is_one and (colour.a > 0.0) == (rows[y][x] != ".")
				is_one = is_one and (rows[y][x] != "h" or colour == _tone().hot)
		found += 1 if is_one else 0
	return found


## Round the Charmer's hood and its scarf down its back.
func _over_its_back() -> Rect2i:
	return Rect2i(Vector2i(_feet_of(_user)) + Vector2i(-40, -50), Vector2i(60, 50))


# --- R7 ------------------------------------------------------------------------


## How large the others are and where they have their eyes is read from their sheets as a fight
## begins, not in the middle of it.
func test_r7_no_sheet_is_read_in_a_fight() -> void:
	_fight(_five_of_each())
	_play_frames()
	# The world reads each sheet it sees as well, over the frames after: that is done before this asks.
	var due: Array[String] = _world.cast.reach_due
	SpriteBounds.measure_ahead(due, SpriteBounds.REACH_STEPS * due.size())
	var faces: Dictionary[int, CharmerFaces.Face] = (_drawer() as CharmerDrawer).faces._faces
	faces.clear()
	SpriteBounds._bodies.clear()
	SpriteBounds._regions.clear()
	for hero: Combatant in _battle.heroes:  # the party's, which it has read before any fight
		SpriteBounds.box_of(_world.character(hero.id))
	var read: int = SpriteBounds._regions.size()
	_drawer()._on_sim_event(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick))
	assert_gt(SpriteBounds._regions.size(), read, "their sheets are read")
	assert_eq(faces.size(), _battle.monsters.size(), "and where each has its eyes")
	var known: Array[String] = SpriteBounds._regions.keys()
	for ability: StringName in _four:
		_play_a_move(ability, 30)
	assert_eq(SpriteBounds._regions.keys(), known, "and nothing more in it")
	assert_eq(faces.size(), _battle.monsters.size(), "nobody's eyes")
