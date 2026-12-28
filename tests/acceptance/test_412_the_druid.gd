extends HeroCardsFixture
## Acceptance tests for specs/412-the-druid/spec.md: what its cards say is so in a fight (R2), each
## move is seen on its beat (R3) and lets go of its figure (R4), and the showcase plays all four
## (R6). The tests over every hero hold R1, R6 and R7, and the tables of `dev.py parties` R5.

## A fight in a wide room, whose party walks right.
const SEED: int = 10
const SEEDLING: StringName = &"seedling"
const BARKSKIN: StringName = &"barkskin"
const STAG: StringName = &"great_stag"
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/druid.gd")
## What its heals are measured by here, and the health of each hero in the order of their roles.
const HEALS_BY: int = 100
const HURT: Array[int] = [600, 400, 500, 600]
## And while the stag is wanted: no ally is below the share under which its healer mends first.
const HARDLY_HURT: int = 850
## While what is drawn is looked at, the Druid stands hindmost, so many tiles from the wall behind
## it, its allies so far from one another in front of it, and the enemies so far from it.
const FROM_THE_WALL: float = 2.0
const BETWEEN: float = 2.0
const IN_FRONT: Array[float] = [8.5, 12.5, 16.5]


func before_all() -> void:
	super()
	_of_class(&"druid", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


func _make_ready(ability: StringName) -> void:
	_fighter().heal_power = HEALS_BY
	for i: int in _battle.heroes.size():
		_battle.heroes[i].health = HARDLY_HURT if ability == STAG else HURT[i]


func _stand_apart(ability: StringName, apart: Array[float] = IN_FRONT) -> void:
	super(ability, apart)
	var behind: float = _sim.expedition.chamber().rect.position.x + FROM_THE_WALL
	for i: int in _battle.heroes.size():
		_battle.heroes[i].x = behind + BETWEEN * (_battle.heroes.size() - 1 - i)
	for i: int in 3:
		_battle.monsters[i].x = behind + apart[i]
	_put_them_there()


## Everybody stands as far from the other wall, and all face about.
func _turn_about() -> void:
	var middle: float = _sim.expedition.chamber().rect.get_center().x
	for fighter: Combatant in _in_sight():
		fighter.x = 2.0 * middle - fighter.x
	_put_them_there()


func _put_them_there() -> void:
	for fighter: Combatant in _in_sight():
		_world.character(fighter.id).position.x = fighter.x * World.TILE
	_frame(0)


func _in_sight() -> Array[Combatant]:
	return _battle.heroes + _battle.monsters.slice(0, 3)


## A blow falls on the one that wears the bark.
func _strike_into(ability: StringName, ticks: int) -> void:
	if ability == BARKSKIN and ticks == 19:
		_strike(_battle.monsters[0], _battle.heroes[1], 100)


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		if all:
			await _check_the_whole_seedling()
		else:
			await _check_seedling()


## A seed flies from the log to the weakest ally's head, and a plant comes up there and on nobody
## else. It is a step higher with each heal, opens into a flower with the last, whose light falls on
## the one below, and is gone.
func _check_seedling() -> void:
	_stand_apart(SEEDLING)
	var bearer: int = _battle.heroes[1].id
	_cast(SEEDLING, SimEvent.Kind.ABILITY_STARTED)
	_play_tick()
	var air := Rect2i(roundi(_feet_of(_user).x) + 8, _floor_row() - 80, 52, 48)
	assert_gt(_lit(await _snap(), air), 3, "a seed is in the air")
	var from: int = _cast(SEEDLING).tick
	var stood: Array[int] = []
	for beat: int in [9, 11, 19, 21, 29]:
		_play_to(from + beat)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		stood.append(_tall_on(drawn, bearer))
		for id: int in _ally_ids():
			var there: bool = _lit(drawn, _over_head(id)) > 0
			assert_eq(there, id == bearer, "%d: a plant on %s" % [beat, _name_of(id)])
	for step: int in [1, 3]:
		assert_gt(stood[step], stood[step - 1] + 1, "a step up at each heal: %s" % str(stood))
	var lights := Rect2i(roundi(_feet_of(bearer).x) - 8, _floor_row() - 20, 17, 16)
	assert_false(_flowers(await _snap(), bearer), "a bud, until its last heal")
	assert_eq(_lit(await _snap(), lights), 0, "and no light falls yet")
	_play_to(from + 32)
	assert_gt(_lit(await _snap(), lights), 3, "its light falls on the one below")
	_play_to(from + 34)
	assert_true(_flowers(await _snap(), bearer), "a flower as big as a head")
	await _check_seen_at([], "the flower")
	_play_to(from + 48)
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## With its augments another ally has a plant that steps with its own mending and opens with the
## last of it, as the first does. The first has jaws: they are at the nearest enemy at 1, 2 and 3
## seconds and back between. At 3 a cloud is at all the enemies, and each of them sneezes. The
## plants open as clocks, whose parachutes are on every head at 3.4; the first closes, and is a
## flower at 4.5.
func _check_the_whole_seedling() -> void:
	_stand_apart(SEEDLING)
	var bearer: int = _battle.heroes[1].id
	var other: int = _battle.heroes[2].id
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	var from: int = _cast(SEEDLING).tick
	for bite: int in [10, 20]:
		_play_to(from + bite - 1)
		var before: int = _tall_on(await _snap(), other)
		_play_into(from + bite)
		await _check_seen_at(enemies.slice(0, 1), "the bite at %d" % bite)
		_play_to(from + bite + 2)
		assert_gt(_tall_on(await _snap(), other), before + 1, "%d: the other steps too" % bite)
		if bite == 10:  # by the second the cloud is on its way
			_play_to(from + 16)
			await _check_seen_at([], "after the bite")
			for id: int in _ally_ids():
				var there: bool = _lit(await _snap(), _over_head(id)) > 0
				assert_eq(there, id == bearer or id == other, "a plant on %s" % _name_of(id))
	_play_to(from + 27)
	assert_gt(_lit(await _snap(), _between(bearer, enemies[1])), 12, "a cloud is on its way")
	_play_into(from + 30)
	assert_eq(_named_at(from + 30, SimEvent.Kind.HEALED), [bearer, other] as Array[int], "healed")
	await _check_seen_at(enemies, "the cloud and the bite")
	_play_to(from + 31)
	for id: int in enemies:
		assert_ne(_off_its_place(id), Vector2.ZERO, "%s sneezes" % _name_of(id))
	for id: int in [bearer, other]:
		assert_gt(_tall_on(await _snap(), id), 15, "%s: a clock on it" % _name_of(id))
		assert_false(_flowers(await _snap(), id), "%s: not a flower" % _name_of(id))
	_play_to(from + 36)
	for id: int in enemies:
		assert_eq(_off_its_place(id), Vector2.ZERO, "%s is done" % _name_of(id))
	for id: int in _ally_ids():
		assert_gt(_lit(await _snap(), _over_head(id)), 4, "%s: a parachute on it" % _name_of(id))
	_play_to(from + 43)
	assert_false(_flowers(await _snap(), bearer), "it has closed")
	assert_eq(_lit(await _snap(), _over_head(other)), 0, "the other's is gone")
	_play_to(from + 48)
	assert_true(_flowers(await _snap(), bearer), "and opens once more")
	_play_to(from + 65)
	assert_eq((await _snap()).size(), 0, "and nothing is left")


# --- What is drawn --------------------------------------------------------------


## The box over the head of hero [param id], horns and hat included, as wide as a flower's.
func _over_head(id: int) -> Rect2i:
	var head: int = roundi(_feet_of(id).y) + _box_over(_world.character(id)).position.y
	return Rect2i(roundi(_feet_of(id).x) - 12, head - 40, 25, 40)


## How far over the floor the topmost pixel of [param drawn] over hero [param id]'s head is, less
## the figure under it; 0 for none.
func _tall_on(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	var over: Rect2i = _over_head(id)
	var top: int = over.end.y
	for place: Vector2i in drawn:
		if over.has_point(place):
			top = mini(top, place.y)
	return over.end.y - top


## True if a flower sits over the head of hero [param id]: six rows of 9 pixels side by side.
func _flowers(drawn: Dictionary[Vector2i, Color], id: int) -> bool:
	var over: Rect2i = _over_head(id)
	var rows: int = 0
	for y: int in range(over.position.y, over.end.y):
		var run: int = 0
		var longest: int = 0
		for x: int in range(over.position.x, over.end.x):
			run = run + 1 if drawn.has(Vector2i(x, y)) else 0
			longest = maxi(longest, run)
		rows += 1 if longest >= 9 else 0
	return rows >= 6


## The box between fighters [param from] and [param to], a hero's height and more, both left out.
func _between(from: int, to: int) -> Rect2i:
	var left: int = roundi(_feet_of(from).x) + 12
	return Rect2i(left, _floor_row() - 60, roundi(_feet_of(to).x) - 12 - left, 55)
