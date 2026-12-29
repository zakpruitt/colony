extends ShepherdFixture
## Acceptance tests for specs/413-the-shepherd/spec.md: what its cards say is so in a fight (R2),
## and each move is seen on its beat (R3). What that walk through the moves goes past, that they let
## go (R4) and the rest are in test_413_the_shepherd_lets_go. The tests over every hero hold R1, R6
## and R7 as well, and the tables of `dev.py parties` R5.

## What was measured of a bare move, to set beside the same with its augments.
var _bare: Dictionary[String, int] = {}
## How far up each ally was at most since the flock healed it, by its id.
var _hops: Dictionary[int, float] = {}

# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


## Enemy 1 strikes the Rogue twice while it is in the wool.
func _strike_into(ability: StringName, ticks: int) -> void:
	if ability == FLEECE and ticks in [5, 24]:
		_strike(_battle.monsters[0], _battle.heroes[1], 5)


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		await _check_fleece(all)
		await _check_warm_milk(all)
		await _check_counting_sheep(all)
		await _check_whole_flock(all)


# --- Fleece ----------------------------------------------------------------------


## Wool gathers in the crook, goes over to the ally and is a ball round it from the use on, its own
## head over it or, with Winter Coat, no more than its eyes. A blow sinks in and knocks tufts out,
## the ball is the smaller the less there is left of its shield, and on the beat of the heal it
## bursts, tufts everywhere.
func _check_fleece(all: bool) -> void:
	_let_it_be()
	_stand_apart(FLEECE)
	var rogue: Combatant = _battle.heroes[1]
	var foe: Combatant = _battle.monsters[0]
	_cast(FLEECE, STARTED)
	_play_to(_sim.tick)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(drawn, _over_id(_user, 20, 46, 18)), 8, "wool gathers in the crook")
	assert_eq(_lit(drawn, _about(rogue.id)), 0, "and nobody has any yet")
	_play_to(_sim.tick + 1)
	var air: Rect2i = _over_floor(_feet_of(_user).x + 24, _feet_of(rogue.id).x - 24, 60)
	assert_gt(_lit(await _snap(), air), 40, "a ball of it is tossed over")
	var from: int = _cast(FLEECE).tick
	assert_gt(_lit(await _snap(), _about(rogue.id)), 20, "it is on the ally as it is used")
	_play_to(from + 3)
	var whole: Vector2i = await _ball(rogue.id)
	assert_between(
		whole.x, 15 if all else 10, 20 if all else 14, "a ball, and with the coat bigger"
	)
	var face := _drawer().get_node("Face") as ShepherdFace
	assert_true(face.visible and face.of == rogue.id, "its head is over it")
	assert_eq(face.only.has_area(), all, "or no more than its eyes")
	assert_eq(_lit(await _snap(), _over_id(rogue.id, 0, 1, 8)), 0, "and its feet are under it")
	for ally: Combatant in _battle.heroes:
		if ally != rogue:
			var on_it: int = _lit(await _snap(), _over_id(ally.id, 8, 18, 6))
			assert_eq(on_it > 12, all, "a jumper on the %s" % ally.def_id)
	var past := Rect2i(roundi(_feet_of(rogue.id).x) + whole.x + 1, _floor_row() - 28, 7, 28)
	assert_eq(_lit(await _snap(), past, [_tone().hot]), 0, "nothing flies about it")
	_strike(foe, rogue, 2)
	var least: int = whole.x
	for frame: int in _tick_frames:
		_play_frames()
		least = mini(least, (await _ball(rogue.id)).x)
	assert_lt(least, whole.x, "a blow sinks in")
	assert_gt(_lit(await _snap(), past, [_tone().hot]), 6, "and knocks tufts out")
	await _check_what_wool_adds(all, from, whole)
	_strike(foe, rogue, 12 if all else 8)
	_play_to(from + 24)
	assert_lt((await _ball(rogue.id)).x, whole.x, "it is thinner the less is left of it")
	for after: int in [28, 37] if all else []:
		_play_into(from + after)
		await _check_seen_at(_named_at(from + after), "fleece, %d" % after)
	_play_into(from + 39)
	assert_true(face.visible, "it is on until the heal")
	assert_eq(_off_its_place(rogue.id), Vector2.ZERO, "and the ally stands in it")
	_play_into(from + 42)
	assert_false(face.visible, "and has burst with it")
	assert_lt(_off_its_place(rogue.id).y, -2.0, "the ally hops")
	drawn = await _snap()
	for side: int in [-1, 1]:
		var far: Rect2i = _over(_feet_of(rogue.id).x + side * (whole.x + 14), 0, 60, 12)
		assert_gt(_lit(drawn, far, _wool()), 8, "tufts everywhere, on side %d" % side)
	_play_into(from + 60)
	await _check_nothing_is_left("fleece")


## Sparks jump off the wool and one goes over to the nearest enemy at each shock and at no other
## time; a breath rises as the ally mends; and as the enemy is thrown back the wool gives, and
## springs back out.
func _check_what_wool_adds(all: bool, from: int, whole: Vector2i) -> void:
	var rogue: int = _battle.heroes[1].id
	var foe: int = _battle.monsters[0].id
	_play_to(from + 6)
	var sparks: int = _lit(await _snap(), _over_id(rogue, 4, 56, 28), [Color.WHITE])
	assert_eq(sparks > 2, all, "sparks jump off the wool")
	assert_eq(_lit(await _over_figures(), _about(foe, 7)), 0, "and none of them goes over yet")
	_play_to(from + 8)
	var low: int = (await _ball(rogue)).y
	assert_eq(low < whole.y - 4, all, "the wool gives: %d of %d" % [low, whole.y])
	_play_into(from + 10)
	if all:
		await _check_seen_at(_named_at(from + 10), "fleece, 10")
	var high: int = (await _ball(rogue)).y
	assert_eq(high > whole.y + 4, all, "and springs back out: %d of %d" % [high, whole.y])
	_play_to(from + 15)
	var over: Rect2i = _over_id(rogue, whole.y + 3, whole.y + 24, 10)
	assert_eq(_lit(await _snap(), over, _wool()) > 4, all, "a breath of steam")
	_play_to(from + 18)
	if all:
		_play_into(from + 19)
		await _check_seen_at(_named_at(from + 19), "fleece, 19")
		_play_to(from + 23)
		over = _about(_named_at(from + 19)[0], 7)
		assert_eq(_lit(await _over_figures(), over), 0, "no shock between two")


## How far the ball about fighter [param id] goes to either side, x, and up from the floor, y: the
## black of it, which is in no spark and no tuft that flies.
func _ball(id: int) -> Vector2i:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var feet: int = roundi(_feet_of(id).x)
	var dark: Array[Color] = [_drawer().dark]
	var near: Dictionary[Vector2i, Color] = _only(drawn, _over_id(id, 0, 60, 22), dark)
	var each: Vector2i = _row_extent(near, feet, _floor_row() - 14, dark, 2)
	var top: int = 0
	for place: Vector2i in near:
		if absi(place.x - feet) < 5:
			top = maxi(top, _floor_row() - place.y)
	return Vector2i(mini(each.x, each.y), top)


# --- Warm Milk -------------------------------------------------------------------


## The lamb has a bottle before the use, brings it to the ally on the beat of the heal and goes
## home. The ally leans back and drinks it in gulps, and has a white moustache for a while.
func _check_warm_milk(all: bool) -> void:
	_let_it_be()
	_stand_apart(MILK)
	var rogue: int = _battle.heroes[1].id
	var lamb: ShepherdLamb = _lamb()
	_cast(MILK, STARTED)
	_play_to(_sim.tick + 1)
	assert_true(lamb.visible, "the lamb is out")
	var from: int = _cast(MILK).tick
	var off: Array[float] = []
	for after: int in [1, 3, 5, 8]:
		_play_into(from + after)
		off.append(absf(lamb.at.x - _feet_of(rogue).x))
		if after == 5:
			var by_it: Rect2i = Rect2i(Vector2i(lamb.at) + Vector2i(-4, -20), Vector2i(18, 16))
			assert_gt(_lit(await _snap(), by_it), 15, "with a bottle in its mouth")
	assert_gt(off[0], off[1] + 8.0, "it trots over: %s" % [off])
	assert_gt(off[1], off[2] + 8.0, "and on")
	assert_lt(off[3], 14.0, "and is there on the beat")
	assert_gt(_turned(rogue), 0.1, "the ally leans back")
	var bones: Dictionary[Vector2i, Color] = await _bones_of(rogue)
	assert_eq(bones.size() > 20, all, "bones light up as it has the shield")
	assert_eq(_lit(bones, _about(rogue, 12)), bones.size(), "in its outline")
	await _check_the_gulps(all, from)
	await _check_what_milk_adds(all, from)
	_play_into(from + 22)
	var lip: Rect2i = _over_id(rogue, 14, 22, 6)
	var white: int = _lit(await _snap(), lip, [Color.WHITE])
	assert_gt(white, 4, "and a moustache after it")
	if all:
		assert_gt(white, _bare["moustache"] + 4, "a bigger one")
	_bare["moustache"] = white
	assert_eq(_turned(rogue), 0.0, "it stands up straight again")
	_play_into(from + 26)
	assert_false(_world.character(_user).companion.taken, "the lamb is home")
	assert_false(lamb.visible, "and in its place")
	for after: int in [27, 37, 47]:
		_play_into(from + after)
		var gold: Array[Color] = [Deepglow.colour(&"gold")]
		var drop: int = _lit(await _snap(), _over_id(rogue, 14, 46, 6), gold)
		assert_eq(drop > 3, all, "%d: honey before it mends" % after)
		if after == 37:
			assert_gt(_lit(await _snap(), lip, [Color.WHITE]), 3, "it is there for a while")
	_play_into(from + (75 if all else 50))
	await _check_nothing_is_left("warm milk")


## What is to be seen of the bones of fighter [param id], who has the milk.
func _bones_of(id: int) -> Dictionary[Vector2i, Color]:
	var milk := _shape_of(_sole(&"milk")) as ShepherdWarmMilk.Milk
	var drinker: ShepherdDrinker = milk.drinkers[id]
	var lit: float = drinker.lit
	await _snap()  # in which its figure is put back, which is to be the same in both
	return await _what_goes(func() -> void: drinker.lit = -INF, func() -> void: drinker.lit = lit)


## The bottle is at the ally's mouth, it swallows on each beat, and there is less in it after each.
## (With Strong Bones on, more than the milk is white.)
func _check_the_gulps(all: bool, from: int) -> void:
	var rogue: int = _battle.heroes[1].id
	var left: Array[int] = []
	for gulp: int in 2 if all else 3:
		_play_into(from + 8 + gulp * 2)
		var least: float = 1.0
		for frame: int in _tick_frames:
			least = minf(least, _shape(rogue).y)
			_play_frames()
		assert_lt(least, 0.95, "gulp %d: it swallows" % (gulp + 1))
		_no_sparks()
		left.append(_lit(await _snap(), _over_id(rogue, 12, 28, 14), [Color.WHITE]))
	for gulp: int in 0 if all else 2:
		assert_lt(left[gulp + 1], left[gulp] - 2, "there is less in it at each: %s" % [left])


## Those who are strong have big arms, the lamb goes straight on to the second one, and the bottle
## rolls over to the enemies, who slip in what it leaves.
func _check_what_milk_adds(all: bool, from: int) -> void:
	var rogue: int = _battle.heroes[1].id
	var bard: int = _battle.heroes[2].id
	_play_to(from + 13)
	assert_eq(await _behind_in(_about(rogue, 14)) > 12, all, "it has big arms")
	assert_eq(await _behind_in(_about(bard, 14)), 0, "and nobody else")
	_play_to(from + 14)
	var way: Rect2i = _over_floor(_feet_of(rogue).x + 24, _feet_of(_foremost()[0]).x - 14, 14)
	assert_eq(_lit(await _snap(), way) > 12, all, "the bottle rolls over to the enemies")
	_play_into(from + 16)
	var off: float = absf(_lamb().at.x - _feet_of(bard).x)
	assert_eq(off < 14.0, all, "the second one drinks")
	assert_eq(_turned(bard) > 0.1, all, "leaning back")
	_play_to(from + 18)
	for id: int in _foremost():
		assert_eq(_turned(id) > 0.1, all, "%s slips" % _name_of(id))
	_play_into(from + 19)
	assert_eq(await _behind_in(_about(bard, 14)) > 12, all, "and has big arms as well")
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	for id: int in _foremost():
		var under := _over_id(id, 0, 2, 6)
		assert_eq(_lit(drawn, under, [Color.WHITE]) > 8, all, "milk is under %s" % _name_of(id))


# --- Counting Sheep --------------------------------------------------------------


## A fence stands before the party by the use. One sheep after another comes over all their heads
## and is over the fence on the tick it heals, its number over it. The enemies look up at each and
## down again, and sleep after the third, z's over them.
func _check_counting_sheep(all: bool) -> void:
	_let_it_be()
	_stand_apart(COUNT)
	var foes: Array[int] = _foremost()
	var began: int = _cast(COUNT, STARTED).tick
	var fence: float = _feet_of(_battle.heroes[0].id).x + 18.0
	_play_into(began)
	var up: Array[int] = [_lit(await _snap(), _over(fence, 0, 13, 10))]
	var from: int = _cast(COUNT).tick
	up.append(_lit(await _snap(), _over(fence, 0, 13, 10)))
	assert_lt(up[0], up[1] - 20, "a fence comes up")
	assert_gt(up[1], 40, "and stands before the party")
	var overhead: Array[int] = [0, 0, 0, 0]
	for after: int in range(0, 15):
		_play_into(from + after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		for i: int in 4:
			var over: Rect2i = _over_id(_battle.heroes[i].id, 30, 54, 6)
			overhead[i] = maxi(overhead[i], _lit(drawn, over))
		if after in [2, 7, 12]:
			var there: int = _lit(drawn, _over(fence, 15, 34, 9))
			assert_lt(there, 20, "%d: nobody is over it" % after)
			for id: int in foes if after != 2 else ([] as Array[int]):
				assert_lt(_shape(id).y, 1.04, "%d: %s looks down again" % [after, _name_of(id)])
		if after in [4, 9, 14]:
			assert_gt(_lit(drawn, _over(fence, 15, 34, 9)), 40, "%d: one is over it" % after)
			assert_gt(_lit(drawn, _over(fence, 34, 47, 5)), 8, "%d: and its number" % after)
			for id: int in foes:
				assert_gt(_shape(id).y, 1.05, "%d: %s looks up" % [after, _name_of(id)])
	for i: int in 4:
		assert_gt(overhead[i], 20, "over the head of the %s" % _battle.heroes[i].def_id)
	_play_to(from + 21)
	var asleep: Dictionary[Vector2i, Color] = await _snap()
	for id: int in foes:
		assert_lt(_shape(id).y, 0.9, "%s sleeps" % _name_of(id))
		var zeds: int = _zeds(asleep, id)
		assert_gt(zeds, 6, "a z over %s" % _name_of(id))
		if all:
			assert_gt(zeds, _bare["z %d" % id], "a bigger one over %s" % _name_of(id))
		_bare["z %d" % id] = zeds
	for ally: Combatant in _battle.heroes:
		var cloud: int = _lit(asleep, _over_id(ally.id, 38, 72, 9))
		assert_eq(cloud > 60, all, "a cloud over the %s" % ally.def_id)
	if all:
		await _check_what_counting_adds(from, fence)
	_play_into(from + 45)
	for id: int in foes:
		assert_eq(_turned(id) > 0.03, all, "the head of %s hangs" % _name_of(id))
	_play_into(from + (75 if all else 46))
	await _check_nothing_is_left("counting sheep")
	for id: int in foes:
		assert_eq(_shape(id), Vector2.ONE, "%s is awake" % _name_of(id))


## How many pixels of z's are over enemy [param id] in [param drawn].
func _zeds(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	var tall: int = roundi(SpriteBounds.body_rect(_world.character(id)).size.y * 0.6)
	return _lit(drawn, _over_id(id, tall, tall + 50, 18))


## Two more sheep and their numbers, the last of them black: that goes on from the fence and comes
## down on the nearest enemy. A number with a question mark, and all of them hit each other.
func _check_what_counting_adds(from: int, fence: float) -> void:
	var foes: Array[int] = _foremost()
	var over: Rect2i = _over(fence, 15, 32, 9)
	var mark := Rect2i(roundi(fence) + 5, _floor_row() - 50, 5, 14)
	_play_into(from + 22)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(drawn, mark, [_tone().hot]), 0, "a number alone")
	_play_into(from + 24)
	drawn = await _snap()
	assert_gt(_lit(drawn, over), 40, "24: one is over it")
	assert_lt(_lit(drawn, over, _wool()), 6, "and that is black")
	assert_gt(_lit(drawn, _over(fence, 34, 47, 5)), 8, "24: and its number")
	_play_into(from + 27)
	drawn = await _snap()
	assert_gt(_lit(drawn, mark, [_tone().hot]), 12, "and a number with a question mark")
	var air: Rect2i = _over_floor(fence + 14.0, _feet_of(foes[0]).x, 60).grow_side(SIDE_BOTTOM, -14)
	assert_gt(_lit(drawn, air), 40, "it goes on over the fence")
	_play_into(from + 29)
	await _check_seen_at(_named_at(from + 29), "counting_sheep, 29")
	_play_to(from + 29)
	assert_lt(_shape(foes[0]).y, _shape(foes[1]).y - 0.1, "it lands on the nearest")
	_play_into(from + 31)
	for i: int in 2:
		var middle: float = (_feet_of(foes[i]).x + _feet_of(foes[i + 1]).x) * 0.5
		assert_gt(_lit(await _snap(), _over(middle, 0, 20, 9)), 60, "a scuffle between two")


# --- The Whole Flock -------------------------------------------------------------


## A dozen sheep run in from behind the party, bobbing out of step, some of them behind the figures
## and some before them, past the allies' feet, who hop, and over the enemies, who are thrown up at
## each blow, and out at the far side. Dust and tufts hang after them.
func _check_whole_flock(all: bool) -> void:
	_let_it_be()
	_stand_apart(FLOCK)
	var foes: Array[int] = _foremost()
	var winds: int = Combatant.seconds_to_ticks(Content.ability(FLOCK).windup)
	var from: int = _cast(FLOCK, STARTED).tick + winds
	assert_eq((await _snap()).size(), 0, "nothing of it is seen as it is begun")
	var out: Rect2i = _over(_feet_of(foes[2]).x + 42.0, 0, 24, 14)
	var before: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	var behind: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	var most: int = 0
	var beyond: int = 0
	var first: float = INF
	for after: int in range(1 - winds, 22):
		_play_into(from + after)
		_check_the_hops(after)
		if after == 8:
			assert_eq(_of_them_thrown(), foes if all else ([] as Array[int]), "the ram's butt")
		elif after in [10, 13, 16]:
			assert_eq(_of_them_thrown(), foes, "%d: they are trampled" % after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var over: Dictionary[Vector2i, Color] = await _over_figures()
		for i: int in 7:
			var id: int = _battle.heroes[i].id if i < 4 else foes[i - 4]
			var feet: Rect2i = _over_id(id, 1, 13, 5)
			before[i] = maxi(before[i], _lit(over, feet))
			behind[i] = maxi(behind[i], _lit(drawn, feet) - _lit(over, feet))
		if first == INF and not drawn.is_empty():
			first = _all_round(drawn).end.x - _feet_of(_user).x
		beyond = maxi(beyond, _lit(drawn, out))
		most = maxi(most, (await _eyes_seen()).size())
		if after == 5:
			_check_they_bob(over)
		elif after == 18:
			await _check_what_hangs_after_them()
	assert_lt(first, 0.0, "they come from behind the party")
	for i: int in 7:
		var who: String = _name_of(_battle.heroes[i].id if i < 4 else foes[i - 4])
		assert_gt(before[i], 40, "they run past the feet of %s, before it" % who)
		assert_gt(behind[i], 20, "and behind it, past %s" % who)
	assert_gt(beyond, 40, "and out at the far side")
	if all:
		await _check_the_ram_and_the_dog()
		await _check_who_comes_late()
		return
	assert_between(most, 11, 12, "a dozen of them")
	_play_into(from + 24)
	assert_eq(_of_them_thrown(), [] as Array[int], "24: nobody any more")
	_play_into(from + 48)
	await _check_nothing_is_left("the whole flock")


## Each ally hops as it is healed, and stands before that.
func _check_the_hops(after: int) -> void:
	if after < 4 or after > 7:
		return
	for ally: Combatant in _battle.heroes:
		var up: float = _off_its_place(ally.id).y
		if after == 4:
			assert_eq(up, 0.0, "the %s stands" % ally.def_id)
			_hops[ally.id] = 0.0
		_hops[ally.id] = minf(_hops[ally.id], up)
		if after == 7:
			assert_lt(_hops[ally.id], -2.0, "the %s hops as it is healed" % ally.def_id)


## Those before the figures in [param over], which has them alone, are each at another height.
func _check_they_bob(over: Dictionary[Vector2i, Color]) -> void:
	var rows: Dictionary[int, bool] = {}
	for eye: Vector2i in _only(over, EVERYWHERE, [Color.WHITE]):
		rows[eye.y] = true
	assert_gt(rows.size(), 2, "they bob out of step: %s" % [rows.keys()])


## Where the last of them has gone by, dust and flecks of wool are in the air.
func _check_what_hangs_after_them() -> void:
	var hangs: Dictionary[Vector2i, Color] = await _what_goes(_no_sparks, func() -> void: pass)
	var gone_by: Rect2i = _over_floor(_feet_of(_user).x, _feet_of(_foremost()[1]).x, 40)
	assert_gt(_lit(hangs, gone_by, [_tone().dim]), 4, "dust hangs after them")
	assert_gt(_lit(hangs, gone_by, [_tone().hot]), 4, "and flecks of wool")


## One that is bigger and darker comes first. A dog runs along behind the figures to the far side of
## the enemies, before them back and behind them again, and lies there until they are slow no more.
func _check_the_ram_and_the_dog() -> void:
	_let_it_be()
	_stand_apart(FLOCK)
	var ends := Vector2(_feet_of(_foremost()[0]).x, _feet_of(_foremost()[2]).x)
	var from: int = _cast(FLOCK).tick
	var flock := _shape_of(_sole(&"flock")) as ShepherdWholeFlock.Flock
	var at: Dictionary[int, float] = {}
	for after: int in [4, 7, 10, 14, 17, 21, 26, 49]:
		_play_into(from + after)
		at[after] = await _place_of_the_dog(flock, not after in [4, 7, 21], after)
		if after == 7:
			await _check_the_ram(flock)
	assert_lt(at[4], at[7] - 30.0, "it runs along: %s" % [at])
	assert_gt(at[10], ends.y, "past them all")
	assert_lt(at[14], at[10] - 60.0, "back before them")
	assert_lt(at[17], ends.x, "to the near side")
	assert_gt(at[21], at[17] + 60.0, "and on behind them")
	assert_gt(at[26], ends.y, "to the far side")
	assert_eq(at[49], at[26], "where it lies")
	_play_into(from + 56)
	assert_eq((await _dog_of(flock)).size(), 0, "it is off once they are slow no more")


## What there is to be seen of the dog of [param flock].
func _dog_of(flock: ShepherdWholeFlock.Flock) -> Dictionary[Vector2i, Color]:
	var dog: ShepherdDog = flock.dog
	return await _what_goes(func() -> void: flock.dog = null, func() -> void: flock.dog = dog)


## Where the middle of the dog of [param flock] is, which runs [param before] the figures or not.
func _place_of_the_dog(flock: ShepherdWholeFlock.Flock, before: bool, after: int) -> float:
	var seen: Dictionary[Vector2i, Color] = await _dog_of(flock)
	assert_gt(seen.size(), 30, "%d: there is a dog" % after)
	var over: Dictionary[Vector2i, Color] = await _over_figures()
	var found: int = 0
	for place: Vector2i in seen:
		found += int(over.has(place) and over[place] == seen[place])
	assert_eq(found > 30, before, "%d: before the figures" % after)
	return _all_round(seen).get_center().x


func _check_the_ram(flock: ShepherdWholeFlock.Flock) -> void:
	var butts: float = flock.herd.butts
	var dog: ShepherdDog = flock.dog
	var off: Callable = func() -> void: flock.herd.butts = INF
	var ram: Dictionary[Vector2i, Color] = await _what_goes(
		off, func() -> void: flock.herd.butts = butts
	)
	off.call()
	flock.dog = null
	_no_sparks()
	var others: Rect2i = _all_round(await _snap())
	flock.herd.butts = butts
	flock.dog = dog
	assert_gt(_all_round(ram).size.x, 21, "the ram is bigger")
	assert_gt(_all_round(ram).end.x, others.end.x + 4, "and before all others")
	var light: int = _lit(ram, EVERYWHERE, [_tone().hot, _wool()[0]])
	assert_gt(_lit(ram, EVERYWHERE, [_tone().dim]), light, "and darker")


## Three more come late, one of them going the wrong way first, and run over them again. The lamb
## runs in between the feet of the strongest, which goes down for as long as it is stunned.
func _check_who_comes_late() -> void:
	_let_it_be()
	_stand_apart(FLOCK)
	var foes: Array[int] = _foremost()
	var from: int = _cast(FLOCK).tick
	var herd: ShepherdHerd = (_shape_of(_sole(&"flock")) as ShepherdWholeFlock.Flock).herd
	var late: Vector2 = herd.late
	var others: Dictionary[int, int] = {}
	var wrong: Dictionary[int, float] = {}
	for after: int in range(14, 34):
		_play_into(from + after)
		if after in [24, 28]:
			assert_eq(_of_them_thrown(), foes, "%d: they are run over again" % after)
		elif after == 20:
			var off: float = absf(_lamb().at.x - _feet_of(foes[2]).x)
			assert_true(_lamb().visible and off < 14.0, "the lamb is between its feet: %.0f" % off)
		if after in [19, 22, 29, 33]:
			var lies: bool = _turned(foes[2]) > 1.2
			assert_eq(lies, after in [22, 29], "%d: the strongest is down" % after)
		if not after in [14, 16, 18, 21, 25]:
			continue
		var three: Dictionary[Vector2i, Color] = await _what_goes(
			func() -> void: herd.late = Vector2.INF, func() -> void: herd.late = late
		)
		var alone: Dictionary[Vector2i, Color] = await _what_goes(
			func() -> void: herd.late.y = INF, func() -> void: herd.late.y = late.y
		)
		assert_gt(three.size(), alone.size() + 40, "%d: there are more" % after)
		others[after] = _all_round(three).end.x
		wrong[after] = _all_round(alone).get_center().x
	assert_gt(wrong[16], wrong[14] + 10.0, "one runs along: %s" % [wrong])
	assert_lt(wrong[21], wrong[18] - 10.0, "but the wrong way first")
	assert_gt(wrong[25], wrong[21] + 40.0, "and then after them")
	assert_gt(others[21], others[18] + 20, "while the others run on: %s" % [others])
	await _check_wool_lies_on_them(from)


## Wool lies on each ally for as long as its shield lasts. The lamb is home, and nothing is left.
func _check_wool_lies_on_them(from: int) -> void:
	for after: int in [40, 60, 80]:
		_play_into(from + after)
		for ally: Combatant in _battle.heroes:
			var on: int = _lit(await _snap(), _over_id(ally.id, 14, 44, 10))
			assert_eq(on > 30, after < 80, "%d: wool on the %s" % [after, ally.def_id])
	assert_false(_world.character(_user).companion.taken, "the lamb is home")
	_play_into(from + 90)
	await _check_nothing_is_left("the whole flock, and those after it")
