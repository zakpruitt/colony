extends HeroCardsFixture
## Acceptance tests for specs/408-the-reaper/spec.md: what its cards say is so in a fight (R2),
## each move is seen on its beat (R3) and lets go of its figure (R4), the showcase plays all four
## (R6), and its mist stands where it stands in every frame (R8). R1 is test_380_every_class with
## the Reaper's table, the rest of R6 and R7 the tests over every hero, and R5 the tables of
## `dev.py parties` in the pull request.

## A fight in a room 24 tiles wide, and who its first three enemies are: all stand on the floor, and
## none is wider than two tiles.
const SEED: int = 387
const KINDS: Array[StringName] = [&"goblin", &"skeleton", &"ghoul"]
const MIST: StringName = &"out_of_the_mist"
const CORN: StringName = &"sow_and_reap"
const STRAW: StringName = &"last_straw"
const MOON: StringName = &"harvest_moon"
## Tiles from the Reaper to each enemy, so far apart that what is drawn at one is at no other. The
## third stands beside the second.
const ROW: Array[float] = [3.0, 6.6, 9.6]
## The same for a crowd, shoulder to shoulder.
const CROWD: Array[float] = [3.0, 4.1, 5.2, 6.3]
## The moments at which each move is cut short, in ticks after the use, -1 for the wind-up; and one
## at which it meets a step and a strike of its own.
const MOMENTS: Dictionary[StringName, Array] = {
	&"out_of_the_mist": [-1, 3, 10, 25],
	&"sow_and_reap": [-1, 3, 19, 35],
	&"last_straw": [-1, 1, 6, 9],
	&"harvest_moon": [-1, 2, 10, 20],
}
const GOES_ON: Dictionary[StringName, int] = {
	&"out_of_the_mist": 3,
	&"sow_and_reap": 17,
	&"last_straw": 5,
	&"harvest_moon": 9,
}
## The ticks after the use of each move at which a blow of it comes later, bare.
const LANDS: Dictionary[StringName, Array] = {
	&"out_of_the_mist": [5, 10, 15],
	&"sow_and_reap": [20],
	&"last_straw": [8],
	&"harvest_moon": [12],
}
## The most a guardian leans back, in radians, and the tiles from the floor to a low roof.
const HEAVY: float = 0.15
const LOW_ROOF: int = 4
## Where the crow of an enemy is, so many ticks after the use ([method _crow_at]).
const CROW_IS: Dictionary[int, String] = {
	3: "over it", 5: "in it", 7: "", 10: "in it", 12: "", 15: "in it"
}
## Frames after a cut by which its line has closed, at 6 a tick.
const LINE_LASTS: int = 27
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/reaper.gd")


func before_all() -> void:
	super()
	_of_class(&"reaper", SEED)


func _fight(augments: Array[StringName] = [], hurt: bool = false) -> void:
	super(augments, hurt)
	for i: int in KINDS.size():
		_make_it(i, KINDS[i])


## Enemy [param i] (from 0) is a [param kind] from here on.
func _make_it(i: int, kind: StringName) -> void:
	_battle.monsters[i].def_id = kind
	_world.cast.remove(_battle.monsters[i].id)
	_world.guardians.note(_sim)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)
	_check_a_whole_one_is_hit_less()


## Enemy 2 is the weakest wherever it stands, with a third beside it and further from the nearest;
## the Reaper is hurt.
func _make_ready(ability: StringName) -> void:
	_fighter().damage = 20
	_fighter().health = 600
	for i: int in 3:
		_battle.monsters[i].x = _fighter().x + [2.0, 5.0, 6.0][i]
	if ability == STRAW:
		_battle.monsters[1].health = roundi(_battle.monsters[1].max_health * 0.3)


## A blow at the Reaper while it is in the mist, and one after, but for a mist that stays.
func _strike_into(ability: StringName, ticks: int) -> void:
	if ability == MIST and (ticks == 9 or ticks == 24):
		_strike(_battle.monsters[0], _fighter(), 100)


## The Last Straw's first cut is far harder near its target's end: on a weakest one with more health
## left it is ×2.2 alone, and so is the one beside it.
func _check_a_whole_one_is_hit_less() -> void:
	_calm()
	_make_ready(&"")
	_battle.monsters[1].health = roundi(_battle.monsters[1].max_health * 0.4)
	_battle.monsters[2].health = roundi(_battle.monsters[2].max_health * 0.45)
	var told: Array[String] = _watched(STRAW)
	assert_has(told, "0.0 reaper hits enemy 2 for 62", "40% left: no harder")
	assert_has(told, "0.3 reaper hits enemy 3 for 36", "nor on the other")


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	var high: Array[float] = []
	var straw: Array[Vector2i] = []
	for all: bool in [false, true]:
		_fight(_five_of_each() if all else ([] as Array[StringName]))
		high.append(await _check_out_of_the_mist(all))
		if all:
			await _check_the_pests()
		else:
			await _check_the_corn(false)
		straw.append(await _check_the_last_straw(all))
		await _check_the_harvest_moon(all)
	assert_eq(high[1], high[0] * 2.0, "Thick as Soup: the mist stands twice as high")
	assert_almost_eq(straw[1].x, straw[0].x * 2, 1, "Straw by Straw: the second cut, twice as tall")
	assert_gt(straw[1].y, straw[0].y + 9, "and more light on the blade")
	await _check_the_fallen_are_spared()
	_fight([&"good_year", &"second_crop"])
	await _check_the_corn(true)


## The tank stands right before the enemies; of these there are as many as [param apart] has places.
func _stand_apart(ability: StringName, apart: Array[float] = ROW) -> void:
	super(ability, apart)
	var tank: Combatant = _battle.heroes[0]
	tank.x = _fighter().x + apart[0] - 1.2
	var placed: Array[Combatant] = [tank]
	for i: int in range(3, apart.size()):
		var more: Combatant = _battle.monsters[i]
		more.x = _fighter().x + apart[i]
		more.state = Combatant.State.IDLE
		more.health = more.max_health
		placed.append(more)
	_frame(0)
	for fighter: Combatant in placed:
		_world.character(fighter.id).position.x = fighter.x * World.TILE


## Its figure comes apart, and mist lies over the enemies. Before each cut two eyes open in it, on
## another side of them each time and clear of the tank; on its tick the cut goes through all of
## them, with the figure there, which is gone again after it. The mist goes, and it stands where it
## stood. Returns how high the mist stood.
func _check_out_of_the_mist(all: bool) -> float:
	_stand_apart(MIST)
	var fog: ReaperFog = (_drawer() as ReaperDrawer).fog
	var began: int = _cast(MIST, SimEvent.Kind.ABILITY_STARTED).tick
	assert_true(_is_out(), "it is there as it begins")
	_play_to(began + 1)
	assert_between(_mist_of_its_own().apart, 0.3, 0.9, "it comes apart")
	assert_gt(await _eyes_in(_tone().hot), 3, "its eyes are the last of it")
	var from: int = _cast(MIST).tick
	_play_to(from + 1)
	assert_false(_is_out(), "it isn't there")
	var near: float = _feet_of(_battle.monsters[0].id).x
	var far: float = _feet_of(_battle.monsters[2].id).x
	assert_true(fog.visible and fog.span.x < near and fog.span.y > far, "mist lies over them")
	var high: float = 0.0
	var turned: Array[int] = [0, 0, 0]
	var cuts: Array[int] = [5, 10, 15]
	if all:
		cuts.append(20)
	for i: int in cuts.size():
		_play_into(from + cuts[i] - 3)
		_play_frames(3)
		high = maxf(high, fog.high)
		_count_turned(turned)
		await _check_two_eyes(i)
		if i == 0:
			await _check_their_eyes(all)
		else:
			await _check_where_it_went(i - 1)
		_play_into(from + cuts[i] - 1)
		var spark: int = _lit(await _snap(), _box_of_the_weapon(_user), [Color.WHITE])
		assert_eq(spark > 9, all, "Whetstone: a spark along the blade: %d" % spark)
		_no_sparks()
		_play_into(from + cuts[i])
		_count_turned(turned)
		await _check_the_cut(all, i)
	_play_into(from + cuts[-1] + 2)
	_play_frames(3)
	assert_false(_is_out(), "and it is gone again")
	await _check_where_it_went(cuts.size() - 1)
	for i: int in 3:
		var both: bool = turned[i] > 0 and turned[i] < 2 * cuts.size()
		assert_eq(both, all, "Lost in It: enemy %d turns round and back" % (i + 1))
	if all:
		_stunned(_battle.monsters[0], 1.0)
		turned = [0, 0, 0]
		while _sim.tick < from + 29:
			_play_tick()
			_count_turned(turned)
		assert_eq([turned[0] > 0, turned[1] > 0], [false, true], "but one that is stunned")
	_play_to(from + (30 if all else 20))
	assert_lt(fog.span.x, _feet_of(_user).x, "the mist rolls back")
	_play_to(from + (31 if all else 21))
	assert_true(_is_out(), "it is there again")
	assert_eq(_off_its_place(), Vector2.ZERO, "where it stood")
	_play_to(from + (34 if all else 24))
	assert_false(fog.visible, "and the mist is gone")
	if all:
		await _check_what_the_mist_leaves(from)
	else:
		assert_eq((await _snap()).size(), 0, "with nothing left")
	return high


## A moment before cut [param index] nothing is there of the Reaper but two eyes: before the
## enemies, behind them, then over them from either side, and never on the tank.
func _check_two_eyes(index: int) -> void:
	var what: String = "cut %d" % index
	assert_false(_is_out(), "%s: nothing of it is there" % what)
	assert_gt(await _eyes_in(Color.WHITE), 3, "%s: but two eyes" % what)
	var at: Vector2 = _feet_of(_user) + _off_its_place()
	var near: float = _feet_of(_battle.monsters[0].id).x
	var far: float = _feet_of(_battle.monsters[2].id).x
	assert_gt(absf(at.x - _feet_of(_battle.heroes[0].id).x), 15.0, "%s: beside the tank" % what)
	match index:
		0:
			assert_lt(at.x, near, "from before them")
		1:
			assert_gt(at.x, far, "from behind them")
		_:
			assert_between(at.x, near, far, "%s: from over them" % what)
			assert_lt(at.y, _feet_of(_user).y - 20.0, "%s: high up" % what)
			assert_eq(at.x < (near + far) / 2.0, index == 2, "%s: on its own side" % what)


## How many pixels of [param colour] are in this frame where the Reaper has its eyes.
func _eyes_in(colour: Color) -> int:
	var at := Vector2i(_feet_of(_user) + _off_its_place())
	return _lit(await _snap(), Rect2i(at - Vector2i(5, 23), Vector2i(11, 5)), [colour])


## Its own mist, which has as much of its figure as that is apart.
func _mist_of_its_own() -> ReaperCompanion:
	return _world.character(_user).companion as ReaperCompanion


## A moment after cut [param index] what is left of its line is at the end that it went to: beyond
## them for the first, on the party's side for the next, and so on.
func _check_where_it_went(index: int) -> void:
	var line: Dictionary[Vector2i, Color] = _only(await _snap(), EVERYWHERE, [_tone().hot])
	var row := Vector2(_feet_of(_battle.monsters[0].id).x, _feet_of(_battle.monsters[2].id).x)
	var beyond: bool = _middle_of(line) > (row.x + row.y) / 2.0
	assert_eq(beyond, index % 2 == 0, "cut %d came from its own side" % index)


## Before the first cut there is nothing but the Reaper's eyes. Lost in It: the light is out of
## those of each enemy.
func _check_their_eyes(lost: bool) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(drawn.size() < 13, not lost, "and nothing else")
	for i: int in 3:
		var feet := Vector2i(_feet_of(_battle.monsters[i].id))
		var body := Rect2i(feet - Vector2i(14, 30), Vector2i(29, 23))
		assert_eq(
			_lit(drawn, body, [_tone().dim]) > 0, lost, "Lost in It: the eyes of %d" % (i + 1)
		)


## In this frame cut [param index] goes through each enemy, the later ones from above, and its
## figure is there: a blade of light, and no face in its hood. At the Ankles: it runs along the
## floor between two of them. Whetstone: it goes on far past the last.
func _check_the_cut(all: bool, index: int) -> void:
	var what: String = "cut %d" % index
	assert_true(_is_out(), "%s: it is there" % what)
	await _check_it_lands(what)
	await _check_it_swings(what, false)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var hood: Rect2i = _box_of_the_hood(_off_its_place()).grow(5)
	assert_gt(_lit(drawn, hood, [_drawer().dark]), 60, "%s: its face is dark" % what)
	assert_gt(_bright(drawn, _box_of_the_weapon(_user)), 9, "%s: its blade is lit" % what)
	var near: float = _feet_of(_battle.monsters[0].id).x
	var begins: float = near - 50.0 if index % 2 == 0 else _feet_of(_battle.monsters[2].id).x
	var high := Rect2i(roundi(begins), _floor_row() - 60, 50, 26)
	assert_eq(_bright(drawn, high) > 0, index > 1, "%s: from above" % what)
	if index > 1:
		return
	var last: Combatant = _battle.monsters[2]
	var ends: float = _feet_of(last.id).x + SpriteBounds.half_width(_world.character(last.id))
	var between := Vector2i((_feet_of(_battle.monsters[1].id) + _feet_of(last.id)) / 2.0)
	var low := Rect2i(between - Vector2i(3, 6), Vector2i(7, 6))
	assert_eq(_bright(drawn, low) > 0, all, "%s: low along the floor" % what)
	var past := Rect2i(roundi(ends) + 24, _floor_row() - 20, 40, 20)
	assert_eq(_bright(drawn, past) > 0, all, "%s: far past them" % what)


## Adds one to [param turned] for each enemy that is drawn the wrong way round in this frame.
func _count_turned(turned: Array[int]) -> void:
	for i: int in 3:
		var sprite: CharacterSprite = _world.character(_battle.monsters[i].id)
		turned[i] += 1 if sprite.loans.squeezed.x < 0.0 else 0


## The mist is gone, and what is still on the enemies stays for as long as it is: cold round their
## feet while they are slow, and the cuts while they bleed, dimmer than when they were made.
func _check_what_the_mist_leaves(from: int) -> void:
	var glints: int = 0
	for step: Vector3i in [Vector3i(40, 1, 1), Vector3i(47, 0, 1), Vector3i(77, 0, 0)]:
		_play_to(from + step.x)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		for i: int in 3:
			var low: Rect2i = _at_the_feet(_battle.monsters[i].id)
			var body := Rect2i(low.position - Vector2i(0, 28), Vector2i(29, 23))
			assert_eq(_lit(drawn, low) > 0, step.y == 1, "%d: cold at enemy %d" % [step.x, i + 1])
			assert_eq(_lit(drawn, body) > 0, step.z == 1, "%d: its cuts" % step.x)
			assert_eq(_lit(drawn, body, [_tone().colour]), 0, "%d: dim ones" % step.x)
			glints += _lit(drawn, body, [_tone().hot])
	assert_gt(glints, 0, "with a glint that runs along them")


## Of three enemies the last has fallen: the next cut goes through the two that stand, and stops. In
## the corn its crow is off before the next peck, and what grew on it falls with it.
func _check_the_fallen_are_spared() -> void:
	_fight()
	_stand_apart(MIST)
	var from: int = _cast(MIST).tick
	_play_to(from + 6)
	_fell(_battle.monsters[2].id)
	_play_into(from + 10)
	var stand: Array[int] = [_battle.monsters[0].id, _battle.monsters[1].id]
	await _check_seen_at(stand, "a cut with one fallen")
	_fight([&"crows"])
	_stand_apart(CORN)
	from = _cast(CORN).tick
	_play_to(from + 12)
	_fell(_battle.monsters[2].id)
	_play_into(from + 15)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_eq([_crow_at(drawn, 1), _crow_at(drawn, 2)], ["in it", "over it"], "a crow flies off")
	_play_into(from + 19)
	assert_gt(_lit(await _snap(), _about(_battle.monsters[2].id, 30), _any()), 9, "straw falls")


## Seeds of light fly to them. Corn comes up on each for two seconds, and on the tick one line goes
## through all of it and it is cut. Good Year ([param good]): it stands over their heads. Second
## Crop: it comes back shorter, and the line comes from the other side.
func _check_the_corn(good: bool) -> void:
	_stand_apart(CORN)
	_play_to(_cast(CORN, SimEvent.Kind.ABILITY_STARTED).tick + 2)
	assert_gt(_bright(await _snap(), _box_of_the_weapon(_user, 10)), 2, "light gathers in its hand")
	var from: int = _cast(CORN).tick
	_play_to(from + 1)
	assert_gt((await _snap()).size(), 9, "seeds are on their way to all three")
	var tall: Array[Vector3i] = []
	for after: int in [6, 12, 19]:
		_play_into(from + after)
		tall.append(_corn_on_each(await _snap()))
	var heads := Vector3i.ZERO
	for i: int in 3:
		heads[i] = roundi(SpriteBounds.body_rect(_world.character(_battle.monsters[i].id)).size.y)
		assert_gt(tall[0][i], 0, "corn comes up on enemy %d" % (i + 1))
		assert_lt(tall[0][i], tall[1][i], "and up on enemy %d" % (i + 1))
		assert_lt(tall[1][i], tall[2][i], "and up, stalk by stalk")
	var over_them: Vector3i = tall[2] - heads
	assert_eq(over_them[over_them.min_axis_index()] > 9, good, "Good Year: over their heads")
	var tips: Vector3i = _corn_on_each(_only(await _snap(), EVERYWHERE, [Color.WHITE]))
	var hang: Vector3i = tall[2] - tips
	assert_eq(hang[hang.min_axis_index()] > 3, good, "with ears so heavy that they hang")
	_play_frames(5)
	var tank: Vector2 = _feet_of(_battle.heroes[0].id)
	var on_its_way: Rect2i = _over_floor(tank.x + 8.0, _feet_of(_battle.monsters[0].id).x, 60)
	assert_gt(_bright(await _snap(), on_its_way), 9, "the line sets out, past the blade's own arc")
	_no_sparks()
	_play_into(from + 20)
	await _check_the_corn_is_cut(tall[2], 1.0)
	if good:
		_play_into(from + 35)
		_no_sparks()
		var second: Vector3i = _corn_on_each(await _snap())
		for i: int in 3:
			assert_between(second[i], 12, tall[2][i] - 5, "Second Crop: shorter corn")
		_play_into(from + 36)
		await _check_the_corn_is_cut(second, -1.0)
	_play_to(from + (46 if good else 30))
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## How many rows over the floor what grows on each of the three enemies stands, of [param drawn].
func _corn_on_each(drawn: Dictionary[Vector2i, Color]) -> Vector3i:
	var tall := Vector3i.ZERO
	for i: int in 3:
		var x: int = roundi(_feet_of(_battle.monsters[i].id).x)
		for place: Vector2i in drawn:
			if absi(place.x - x) < 16:
				tall[i] = maxi(tall[i], _floor_row() - place.y)
	return tall


## In this frame a line goes through the corn, seen on each enemy and between two of them; it closes
## the way it went, [param way], and the corn is lower than the [param tall] it was.
func _check_the_corn_is_cut(tall: Vector3i, way: float) -> void:
	await _check_it_lands("the cut")
	await _check_it_swings("the cut", way > 0.0)
	var closed := Vector2i.ZERO
	for frames: int in LINE_LASTS:
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		if frames == 18:
			var ears: int = _highest(drawn) - tall[tall.max_axis_index()]
			assert_gt(ears, 6, "and the ears fly")
		for i: int in 2:
			var lit: int = _lit(drawn, _gap_after(i), [Color.WHITE])
			if frames == 0:
				assert_gt(lit, 20, "one line through all of it, past enemy %d" % (i + 1))
			elif lit > 0:
				closed[i] = frames
		_play_frames()
	assert_eq(signi(closed.y - closed.x), roundi(way), "from its side: %s" % closed)
	_play_to(_sim.tick + 5)
	var left: Vector3i = _corn_on_each(await _snap())
	for i: int in 3:
		assert_lt(left[i], tall[i] - 4, "it is cut on enemy %d" % (i + 1))


## The box between enemies [param i] and [param i] + 1, clear of both, from the floor up.
func _gap_after(i: int) -> Rect2i:
	var a: Vector2 = _feet_of(_battle.monsters[i].id)
	var b: Vector2 = _feet_of(_battle.monsters[i + 1].id)
	return Rect2i(roundi((a.x + b.x) / 2.0) - 12, _floor_row() - 60, 25, 60)


## Deep Roots: they run down into the floor while they hold somebody. Crows: one on each has its
## beak in the corn for every peck, and is off it between two. Scarecrow: it stands among them while
## they are blind, and shakes at a strike that misses, not at one that a shield takes.
func _check_the_pests() -> void:
	_stand_apart(CORN)
	var from: int = _cast(CORN).tick
	for after: int in CROW_IS:
		_play_into(from + after)
		assert_eq(_drawer().sparks() > 0, after > 3, "%d: grains fly at each peck" % after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		for i: int in 3:
			var body := Rect2i(SpriteBounds.body_rect(_world.character(_battle.monsters[i].id)))
			var what: String = "%d: enemy %d" % [after, i + 1]
			var under := Rect2i(body.position.x - 4, _floor_row() - 3, body.size.x + 8, 3)
			if after > 3:
				assert_eq(_lit(drawn, under) > 9, after < 10, "%s has roots under it" % what)
			assert_eq(_crow_at(drawn, i), CROW_IS[after], "%s, and a crow" % what)
	var field: Rect2i = _gap_after(0)
	if _lit(await _snap(), field, [_drawer().dark]) == 0:
		field = _gap_after(1)
	assert_gt(_lit(await _snap(), field, [_drawer().dark]), 100, "a scarecrow stands in the field")
	field.size.x /= 2  # what sways moves pixels into its left half, or out of it
	var still: int = _lit(await _snap(), field)
	_play_frames(1)
	assert_eq(_lit(await _snap(), field), still, "still")
	_shielded(_battle.heroes[0], 500)
	_strike(_battle.monsters[0], _battle.heroes[0], 50)
	_play_into(_sim.tick + 1)
	assert_eq(_lit(await _snap(), field), still, "at a blow into a shield too")
	_hear([SimEvent.new(SimEvent.Kind.MISSED, _sim.tick, _battle.monsters[0].id, _user)])
	_play_frames(1)
	assert_ne(_lit(await _snap(), field), still, "it shakes at a strike that misses")
	_play_into(from + 19)
	assert_eq(_crow_at(await _snap(), 0), "over it", "the crows fly off")
	_play_to(from + 31)
	assert_eq(_lit(await _snap(), field), 0, "and is gone as they see again")

	_stand_apart(CORN, CROWD)
	from = _cast(CORN).tick
	_play_to(from + 5)
	var last: Rect2 = SpriteBounds.body_rect(_world.character(_battle.monsters[3].id))
	field = Rect2i(roundi(last.end.x) + 1, _floor_row() - 40, 30, 40)
	var seen: int = _lit(await _snap(), field, [_drawer().dark])
	assert_gt(seen, 100, "in a crowd it is past the last of them, in the clear")
	_play_to(from + 46)


## The floor's two lowest rows round the feet of fighter [param id].
func _at_the_feet(id: int) -> Rect2i:
	return Rect2i(roundi(_feet_of(id).x) - 14, _floor_row() - 2, 29, 2)


## Where the crow of enemy [param i] is, in what is [param drawn]: with its beak "in it", high "over
## it", or "" for on its wings right above it or for none.
func _crow_at(drawn: Dictionary[Vector2i, Color], i: int) -> String:
	var body := Rect2i(SpriteBounds.body_rect(_world.character(_battle.monsters[i].id)))
	var beak := Rect2i(body.get_center().x - 12, body.position.y, 25, 3)
	if _lit(drawn, beak, [_drawer().dark]) > 0:
		return "in it"
	var over := Rect2i(body.get_center().x - 40, body.position.y - 60, 80, 42)
	return "over it" if _lit(drawn, over, [_drawer().dark]) > 9 else ""


## The blade lights up as it is drawn back. A line goes over all heads to the weakest: one thin cut,
## and its light runs back along the floor into the blade, which is full of it until one pale cut
## comes down on the nearest, and a wave runs from it. Returns how many rows over the floor that one
## stands, and how many pixels of light the blade had.
func _check_the_last_straw(all: bool) -> Vector2i:
	_stand_apart(STRAW)
	_play_to(_cast(STRAW, SimEvent.Kind.ABILITY_STARTED).tick + 1)
	assert_gt(_bright(await _snap(), _box_of_the_weapon(_user)), 5, "the blade lights up")
	var from: int = _cast(STRAW).tick
	await _check_it_lands("one thin cut")
	await _check_the_arc("one thin cut")
	var nearest := Rect2i(SpriteBounds.body_rect(_world.character(_battle.monsters[0].id)))
	var over := Rect2i(nearest.position - Vector2i(0, 40), Vector2i(nearest.size.x, 36))
	assert_gt(_bright(await _snap(), over), 9, "found by a line over the others' heads")
	var flares: int = _lit(await _snap(), _box_of_the_hood(), [Color.WHITE])
	assert_eq(flares >= 4, all, "Waste Nothing: the eyes flare")
	var light: Array[float] = []
	for after: int in [1, 2]:
		_play_to(from + after)
		light.append(_middle_of(_only(await _snap(), _over_floor(-9e4, 9e4, 3), _any())))
	var row := Vector2(_feet_of(_user).x, _feet_of(_battle.monsters[1].id).x)
	assert_between(light[0], light[1] + 10.0, row.y, "its light runs along the floor")
	assert_gt(light[1], row.x, "back to the blade")
	if all:
		_play_into(from + 3)
		await _check_it_lands("Pick of the Crop: the one beside it")
		assert_eq(_count_leaning(), 0, "nobody leans back yet")
	var round_it: int = await _count_beside_the_blade(from + 7)
	assert_eq(round_it > 5, all, "Straw by Straw: a light goes round the blade")
	assert_eq(_count_leaning(), 3 if all else 0, "Cold Feet: they lean back")
	if all:
		for i: int in 3:
			var frost: Rect2i = _at_the_feet(_battle.monsters[i].id)
			assert_gt(_lit(await _snap(), frost), 3, "with frost at enemy %d's feet" % (i + 1))
	assert_gt(_bright(await _snap(), _box_of_the_weapon(_user)), 12, "the blade is full of it")
	var light_on_it: int = _lit(await _snap(), _box_of_the_weapon(_user, 4), _any())
	_play_frames(3)
	var feet: Rect2i = _at_the_feet(_battle.monsters[0].id)
	assert_eq(_bright(await _snap(), feet), 0, "the second cut isn't down yet")
	_play_to(from + 7)
	var above := Rect2i(feet.position + Vector2i(2, -60), Vector2i(32, 42))
	assert_gt(_lit(await _snap(), above, [Color.WHITE]), 9, "it is in the frame before its blow")
	_no_sparks()
	_play_into(from + 8)
	assert_eq(_named_at(_sim.tick), [_battle.monsters[0].id] as Array[int], "(the nearest)")
	await _check_it_swings("the second cut")
	var stands: Array[int] = []
	for i: int in 3:
		stands.append(_cut_over(await _snap(), _battle.monsters[i].id))
	assert_gt(stands[0], 25, "one huge cut comes down on the nearest")
	assert_eq(stands.slice(1), [0, 0] as Array[int], "and on nobody else")
	_play_into(from + 10)
	_no_sparks()
	var beside := Rect2i(feet.end - Vector2i(0, 2), Vector2i(40, 2))
	assert_gt(_bright(await _snap(), beside), 0, "a wave runs along the floor")
	_play_into(from + 12)
	await _check_it_goes_round(all)
	_play_to(from + 15)
	assert_eq(_count_leaning(), 0, "they stand again")
	assert_eq((await _snap()).size(), 0, "and nothing is left")
	return Vector2i(stands[0], light_on_it)


## In how many frames until [param tick] a light is beside the Reaper's blade. That is white as
## well, so some column holds white twice.
func _count_beside_the_blade(tick: int) -> int:
	var found: int = 0
	while _sim.tick < tick:
		_play_frames()
		var around: Rect2i = _box_of_the_weapon(_user, 6)
		var white: Dictionary[Vector2i, Color] = _only(await _snap(), around, [Color.WHITE])
		var columns: Dictionary[int, bool] = {}
		var twice: bool = false
		for place: Vector2i in white:
			if not white.has(place + Vector2i.UP):
				twice = twice or columns.has(place.x)
				columns[place.x] = true
		found += 1 if twice else 0
	return found


## How many of the three enemies lean back, away from the Reaper.
func _count_leaning() -> int:
	var found: int = 0
	for i: int in 3:
		var mirror := _world.character(_battle.monsters[i].id).get_node(^"Mirror") as Node2D
		found += 1 if mirror.rotation * _toward_foes() > 0.0 else 0
	return found


## Passed Round: the light has jumped from the blade, and runs along the weapon of each ally.
func _check_it_goes_round(all: bool) -> void:
	var seen: Dictionary[int, bool] = {}
	for frames: int in 5:
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		for ally: int in _ally_ids():
			if ally != _user and _bright(drawn, _box_of_the_weapon(ally)) > 0:
				seen[ally] = true
		_play_frames()
	assert_eq(seen.size(), 3 if all else 0, "Passed Round: along each ally's weapon")


## The box round the weapon of hero [param id], as that is held in this frame, and [param around]
## pixels about it.
func _box_of_the_weapon(id: int, around: int = 0) -> Rect2i:
	var weapon := _world.character(id).get_node(^"Mirror/Rig/weapon") as Sprite2D
	var box := Rect2(SpriteBounds.opaque(weapon.texture as AtlasTexture))
	box.position += weapon.offset
	return Rect2i(weapon.global_transform * box).grow(around)


## The box the Reaper's hood is in, its figure drawn [param off] its place.
func _box_of_the_hood(off: Vector2 = Vector2.ZERO) -> Rect2i:
	return Rect2i(Vector2i(_feet_of(_user) + off) - Vector2i(8, 26), Vector2i(17, 11))


## The column that the pixels of [param drawn] have their middle in.
static func _middle_of(drawn: Dictionary[Vector2i, Color]) -> float:
	var sum: float = 0.0
	for place: Vector2i in drawn:
		sum += place.x
	return sum / maxi(drawn.size(), 1)


## How many rows over the floor the cut stands that comes down on fighter [param id], of
## [param drawn]: its highest white pixel over that one's head; 0 for none.
func _cut_over(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	var body: Rect2 = SpriteBounds.body_rect(_world.character(id))
	var high: int = 0
	for place: Vector2i in drawn:
		var over: bool = place.y < body.position.y and absf(place.x - body.get_center().x) < 24.0
		if over and drawn[place] == Color.WHITE:
			high = maxi(high, _floor_row() - place.y)
	return high


## A full moon comes up over the fight while it winds up. From the use on a part of it is gone, and
## the blade is large with that. On its tick one broad cut goes through all of them, and the moon
## goes down.
func _check_the_harvest_moon(all: bool) -> void:
	_stand_apart(MOON)
	var began: int = _cast(MOON, SimEvent.Kind.ABILITY_STARTED).tick
	var high: Array[int] = []
	for after: int in [1, 3, 7]:
		_play_to(began + after)
		high.append(_highest(await _snap()))
	assert_true(high[0] < high[1] and high[1] < high[2], "a moon comes up: %s" % [high])
	assert_between(high[2], 50, 64, "over the fight, under the lowest roof")
	var full: int = await _moon_seen()
	assert_gt(full, 500, "a full one")
	_no_sparks()
	var from: int = _cast(MOON).tick
	await _check_the_arc("its use")
	_play_to(from + 1)
	assert_gt(_drawer().sparks(), 4, "dust falls off it")
	_play_to(from + 2)
	_no_sparks()
	var past := Rect2i(roundi(_feet_of(_battle.monsters[0].id).x) + 9, _floor_row() - 60, 7, 32)
	assert_gt(_lit(await _snap(), past), 5, "in a ring that opens round it")
	if all:
		await _check_they_look_up(from)
	_play_to(from + 4)
	assert_gt(_bright(await _snap(), _box_of_the_weapon(_user, 10)), 100, "its edge is the blade")
	_play_to(from + 10)
	var thin: int = await _moon_seen()
	assert_between(thin, full / 8, full * 2 / 3, "a thinner moon stays")
	_no_sparks()
	_play_into(from + 12)
	await _check_the_huge_swing()
	_play_to(from + 15)
	_no_sparks()
	var last: float = _feet_of(_battle.monsters[2].id).x
	var beyond: Rect2i = _over_floor(last + 14.0, last + 60.0, 2)
	assert_gt(_bright(await _snap(), beyond), 0, "a wave runs past them along the floor")
	if not all:
		_play_to(from + 22)
		assert_eq((await _snap()).size(), 0, "and nothing is left")
		return
	await _check_the_wolf(from)
	assert_almost_eq(await _moon_seen(), full, full / 10, "New Moon: it is full again")
	_no_sparks()
	_play_into(from + 22)
	await _check_the_huge_swing()
	await _check_what_the_moon_leaves(from)


## Of [param drawn], how many rows over the floor the highest pixel is.
func _highest(drawn: Dictionary[Vector2i, Color]) -> int:
	var high: int = 0
	for place: Vector2i in drawn:
		high = maxi(high, _floor_row() - place.y)
	return high


## How much of the moon is in the sky: the pixels over all heads between the Reaper and them, its
## blade and what it holds left out.
func _moon_seen() -> int:
	var hood: float = _feet_of(_user).x + 14.0
	var near: float = _feet_of(_battle.monsters[0].id).x
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	return _lit(drawn, Rect2i(roundi(hood), _floor_row() - 70, roundi(near - hood), 43))


## In this frame one cut goes through each of them, far broader than a line.
func _check_the_huge_swing() -> void:
	await _check_it_lands("one swing")
	await _check_it_swings("one swing")
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for i: int in 2:
		assert_gt(_lit(drawn, _gap_after(i)), 120, "through everyone, past enemy %d" % (i + 1))


## Moonstruck: they look up for as long as they are held, a light in their eyes. Lone Wolf: it sits
## in the thin moon. By Moonlight: that shines down on each ally.
func _check_they_look_up(from: int) -> void:
	_play_to(from + 6)
	assert_eq(_count_leaning(), 3, "Moonstruck: they look up")
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for i: int in 3:
		var body := Rect2i(SpriteBounds.body_rect(_world.character(_battle.monsters[i].id)))
		var bright: int = _bright(drawn, body.grow(4))
		assert_between(bright, 3, 24, "a small moon in each eye of enemy %d" % (i + 1))
	var tank: float = _feet_of(_battle.heroes[0].id).x
	var moon: int = roundi((tank + _feet_of(_battle.monsters[0].id).x) / 2.0)
	var sits := Rect2i(moon - 6, _floor_row() - 45, 8, 14)
	assert_gt(_lit(drawn, sits, [_tone().colour]), 15, "Lone Wolf: it sits in the moon")
	assert_eq(await _lit_from_above(), _ally_ids(), "By Moonlight: on each ally")


## The allies over whose heads light falls in this frame.
func _lit_from_above() -> Array[int]:
	var found: Array[int] = []
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for ally: int in _ally_ids():
		var head := Vector2i(_drawer().head_of(ally))
		if _lit(drawn, Rect2i(head - Vector2i(9, 14), Vector2i(19, 10))) > 3:
			found.append(ally)
	return found


## Lone Wolf: it runs along the floor, and on its tick bites the strongest and nobody else. Cold
## Light: what the swing has left on each is there already.
func _check_the_wolf(from: int) -> void:
	_play_to(from + 16)
	assert_eq(_count_leaning(), 0, "they look at it no more")
	_no_sparks()
	assert_gt(await _shine_on(_battle.monsters[1].id), 15, "Cold Light: a bright one at first")
	var strongest: int = _battle.monsters[2].id
	var low: Rect2i = _over_floor(_feet_of(_user).x + 14.0, _feet_of(strongest).x - 14.0, 12)
	assert_gt(_bright(await _snap(), low), 30, "a wolf of light runs along the floor")
	_play_into(from + 17)
	low = _over_floor(_feet_of(strongest).x - 48.0, _feet_of(strongest).x - 14.0, 12)
	assert_gt(_bright(await _snap(), low), 30, "to the strongest")
	_play_into(from + 18)
	assert_has(_named_at(_sim.tick), strongest, "(it hits; so does a strike of its own, elsewhere)")
	assert_gt(_drawer().sparks(), 4, "bits fly from its bite")
	var bitten: Array[bool] = []
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for i: int in 3:
		bitten.append(_bright(drawn, _about(_battle.monsters[i].id, 10)) > 24)
	assert_eq(bitten, [false, false, true] as Array[bool], "it bites the strongest")


## How many pixels in the Reaper's own colour, not its dim one, lie on fighter [param id].
func _shine_on(id: int) -> int:
	return _lit(await _snap(), _about(id, 8), [HeroLooks.class_tone(&"reaper").colour])


## Cold Light: a shine is on each while it is slow, half as strong once a second is over. The moon
## stays up for as long as the allies hit harder, and shines on them until then.
func _check_what_the_moon_leaves(from: int) -> void:
	for step: Vector2i in [Vector2i(32, 1), Vector2i(43, 1), Vector2i(53, 0)]:
		_play_to(from + step.x)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		for i: int in 3:
			var shines: bool = _lit(drawn, _about(_battle.monsters[i].id, 8)) > 0
			assert_eq(shines, step.y == 1, "%d: a shine on enemy %d" % [step.x, i + 1])
			assert_lt(await _shine_on(_battle.monsters[i].id), 8, "%d: a weak one" % step.x)
		var lit: Array[int] = _ally_ids() if step.y == 1 else ([] as Array[int])
		assert_eq(await _lit_from_above(), lit, "%d: light on each ally" % step.x)
		assert_eq(await _moon_seen() > 0, step.y == 1, "%d: the moon is up" % step.x)
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## In this frame a blow of the Reaper's lands on somebody, is seen on each it lands on and on no
## enemy else.
func _check_it_lands(what: String) -> void:
	var struck: Array[int] = _named_at(_sim.tick)
	assert_gt(struck.size(), 0, "%s lands on somebody" % what)
	await _check_seen_at(struck, what)


## And its scythe swings as it does, bits of light fly, and with [param arc] the blade leaves one in
## the air before the Reaper.
func _check_it_swings(what: String, arc: bool = true) -> void:
	var plays: StringName = _world.character(_user).moves.playing()
	assert_eq(plays, ReaperLook.SWING, "%s: it swings its scythe" % what)
	assert_gt(_drawer().sparks(), 4, "%s: bits fly" % what)
	_no_sparks()
	await _check_the_arc(what, arc)


## Whether the blade has left an arc of light in the air before the Reaper.
func _check_the_arc(what: String, arc: bool = true) -> void:
	var before := Rect2i(Vector2i(_feet_of(_user)) - Vector2i(0, 56), Vector2i(20, 56))
	assert_eq(_lit(await _snap(), before, _any()) > 24, arc, "%s: an arc of light" % what)


## A guardian is too heavy to be thrown about. It leans back a little where the others lean far and
## turns round slower in the mist; and the roof over it, a low one, is over all of the cut on it.
func test_r3_a_guardian_is_heavy() -> void:
	_fight(_five_of_each())
	_calm()
	var guardian: int = _battle.monsters[0].id
	_make_it(0, &"clay_colossus")
	var room: LabyrinthChamber = _sim.expedition.chamber()
	room.rect = room.rect.grow_side(SIDE_TOP, LOW_ROOF - room.rect.size.y)
	for ability: StringName in [STRAW, MOON]:
		_stand_apart(ability)
		var from: int = _cast(ability).tick
		_play_to(from + 6)
		var leans := _world.character(guardian).get_node(^"Mirror") as Node2D
		assert_between(leans.rotation, 0.01, HEAVY, "%s: it leans back a little" % ability)
		assert_eq(_count_leaning(), 3, "%s: with the others" % ability)
		if ability == STRAW:
			_play_into(from + 8)
			var high: int = _cut_over(await _snap(), guardian)
			assert_between(high, 40, LOW_ROOF * World.TILE, "the cut on it is under the roof")
		_let_it_be()
	_stand_apart(MIST)
	var mist: int = _cast(MIST).tick
	var turned: Array[int] = [0, 0, 0]
	var before: Array[float] = [1.0, 1.0, 1.0]
	while _sim.tick < mist + 29:
		_play_frames()
		for i: int in 3:
			var way: float = _world.character(_battle.monsters[i].id).loans.squeezed.x
			turned[i] += 1 if way != before[i] else 0
			before[i] = way
	assert_between(turned[0], 1, mini(turned[1], turned[2]) - 1, "it turns slower: %s" % [turned])
	_hold()
	_use(STRAW)
	_land(STRAW)
	assert_gt(_cut_over(await _snap(), guardian), 0, "a bare cut is over its head too")


## A move whose use the game skipped, as after a hitch, lands where it would have, and from the side
## the Reaper is on.
func test_r3_what_lands_unannounced_is_in_its_place() -> void:
	_fight()
	for ability: StringName in _four:
		await _check_what_lands_unannounced(ability)
	assert_eq(_toward_foes(), -1.0, "(it is turned about)")
	for ability: StringName in _four:
		_hear(_reaching(_landing(ability, &"", _fighter().x)))
		var faces: float = _drawer().acts()[-1].facing
		assert_eq(faces, -1.0, "%s: it faces the way the Reaper does" % ability)


# --- R4 ------------------------------------------------------------------------


## Cut short in any way, at any moment of a move, it has all its parts again at once, and once the
## party walks on nothing of the move is left. A step and a strike of its own in the middle of one
## cut nothing short.
func test_r4_it_lets_go() -> void:
	for ability: StringName in MOMENTS:
		_fight(_five_of_each())
		_check_a_step_in_its_middle(ability)
		_check_it_lets_go(ability, MOMENTS[ability], CORN if ability == MIST else MIST)
		assert_eq((await _snap()).size(), 0, "%s: walking on, with nothing left" % ability)
	await _check_what_it_sent_out_lands()
	_begins(MOON)
	_play_to(_sim.tick + 3)
	_stunned()
	_play_to(_sim.tick + 4)
	assert_eq((await _snap()).size(), 0, "a moon that is broken off goes down")
	_let_it_be()
	_play_a_move(STRAW, 2)
	_fell_all()
	_play_to(_sim.tick + 4)
	assert_eq(_drawer().acts().size(), 0, "a full blade goes out as the fight is won")
	_check_a_mist_told_late()


## A slow frame tells of the use and of the fight won right after it at once: the mist lies where
## the wind-up had it, though nobody is left there, and has no walls about it in a tunnel.
func _check_a_mist_told_late() -> void:
	_fight(_five_of_each())
	_play_a_move(MIST, -1)
	var fog: ReaperFog = (_drawer() as ReaperDrawer).fog
	var row := Vector2(_feet_of(_user).x, _feet_of(_battle.monsters[2].id).x)
	_sim.step()
	_fell_all()
	_frame(1)
	assert_null(_battle, "(it is won in the same frame)")
	assert_true(fog.visible, "the mist thins away")
	for frames: int in 6:
		assert_between(fog.span.x, row.x - 24.0, row.y, "from the Reaper on")
		assert_between(fog.span.y, row.x, row.y + 40.0, "to the last of them")
		_play_frames()
	var in_a_tunnel: Callable = func() -> bool: return _sim.expedition.chamber() == null
	assert_true(step_until(_sim, in_a_tunnel, 400), "(the party walks on into a tunnel)")
	fog.lie(row.x, row.y, 9.0, 1.0)
	assert_true(fog.visible, "it is there while it is asked for")


## All of it is there: its mist has it no more.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	super(what, slack)
	assert_almost_eq(_mist_of_its_own().apart, 0.0, slack, "%s: all of it" % what)


## In the middle of its move the fight walks it a step and has it strike, once: the move has its
## figure still, and alone, and as it ends the figure is where the fight took it.
func _check_a_step_in_its_middle(ability: StringName) -> void:
	_play_a_move(ability, GOES_ON[ability])
	var had: bool = _is_out()
	_fighter().x += 0.5
	_fighter().ready_tick = _battle.tick
	_fighter().attack_interval = NEVER
	_play_to(_sim.tick + 1)
	assert_eq(_is_out(), had, "%s: a step and a strike leave it as it is" % ability)
	var own: HeroStrike = _world.bolts.strike_of(&"reaper")
	assert_eq(own.stage, HeroStrike.Stage.REST, "%s: that has it alone" % ability)
	var lands: int = _sim.tick + _fighter().strike_tick - _battle.tick
	_play_to(_sim.tick + 50)
	assert_eq(_named_at(lands).size(), 1, "%s: (it struck)" % ability)
	assert_eq(_feet_of(_user).x, roundf(_fighter().x * World.TILE), "%s: (it walked)" % ability)
	_check_it_is_whole("%s: it goes along" % ability)


## What is on its way as the Reaper falls is seen as it lands, the cuts of the mist in the mist that
## waits for them and thins away after the last.
func _check_what_it_sent_out_lands() -> void:
	_fight()
	var fog: ReaperFog = (_drawer() as ReaperDrawer).fog
	for ability: StringName in LANDS:
		_play_a_move(ability, 1)
		var used: int = _sim.tick - 1
		_fell(_user)
		for after: int in LANDS[ability]:
			_play_into(used + after)
			await _check_it_lands("%s: it has fallen, and the blow at %d" % [ability, after])
			assert_eq(fog.visible, ability == MIST, "%s, %d: mist lies there" % [ability, after])
		_play_to(_sim.tick + 5)
		assert_false(fog.visible, "%s: and no more" % ability)
		_let_it_be()


# --- R6, R8 --------------------------------------------------------------------


func test_r6_its_moment_in_the_showcase_shows_all_four() -> void:
	_check_its_moment()


## In a frame between two of its beats the figure is elsewhere, as it is every frame while the Camp
## glides: the mist is told so in that same frame, the figure's and its ribbon's, and is a moment
## older only at the beat.
func test_r8_the_mist_stays_with_it() -> void:
	var holder := Node2D.new()
	add_child_autofree(holder)
	var sprite: CharacterSprite = CharacterSprite.for_hero(&"reaper")
	sprite.set_process(false)
	holder.add_child(sprite)
	var life := sprite.get_node("Mirror/Life") as HeroLife
	life.set_process(false)
	life.advance(1.0)
	var worn: Array[ShaderMaterial] = [sprite.look.figure, sprite.look.cloth]
	var glides: Array[Callable] = [
		func(by: float) -> void: sprite.position.x += by,
		func(by: float) -> void: holder.position.x += by,
	]
	for glide: Callable in glides:
		for by: float in [20.0, 67.0]:
			life.advance(RiderBeat.EVERY)
			var clock: float = worn[0].get_shader_parameter(ReaperCompanion.CLOCK)
			glide.call(by)
			life.advance(RiderBeat.EVERY / 3.0)
			var still: float = worn[0].get_shader_parameter(ReaperCompanion.CLOCK)
			assert_eq(still, clock, "(no beat)")
			for each: ShaderMaterial in worn:
				var feet: Vector2 = each.get_shader_parameter(ReaperCompanion.FEET)
				assert_eq(feet, sprite.global_position, "%d pixels on" % by)
