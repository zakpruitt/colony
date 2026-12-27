extends DrawnAbilitiesFixture
## Acceptance tests for specs/160-one-landing-book/spec.md (R1 and R6, that no drawer has a book of
## its own, are the harness's; R3 is the earlier specs' tests, R7 Zak's reading of the pages; that
## every class's drawer keeps to the rule is test_380_every_drawer's).
##
## R2's and R5's cases tell events to a LandingBook by hand, in the order Battle.step records them
## (echoes, then projectiles landing), over a World standing in a real fight, and read what
## settle hands on. R4 plays real stepped fights, the monsters placed about a landing of the
## Tinker's or the Rogue's so that it reaches all, none or one of them as the hero's own shot or
## blow lands on the same tick.

const SEED: int = 160
const LOB: StringName = &"gadget_lob"
const CLUSTER: StringName = &"cluster"
const KNIVES: StringName = &"fan_of_knives"
const KNIVES_IN_THE_FLOOR: StringName = &"knives_in_the_floor"
## Uses tried for each meeting R4 wants.
const ATTEMPTS: int = 12
## Tiles past a landing's radius a monster is put that it must not reach: within the slack.
const PAST: float = 0.5


## A landing a book handed on, and whom it reached: where each stood, and where a blow strikes it.
class Handed:
	extends RefCounted
	var landing: SimEvent
	var ids: Array[int] = []
	var feet := PackedVector2Array()
	var middles := PackedVector2Array()


## What the book under test handed on in its latest settling.
var _told: Array[Handed] = []
var _book: LandingBook
## The tick being told.
var _tick: int = 0

# --- Helpers -------------------------------------------------------------------


## A new fight and a book of its hero's class, [param slack] tiles of slack, [param whole_side] its
## landings that cannot miss by distance; what it hands on is gathered in [member _told].
func _new_book(slack: float, whole_side: Array[AbilityEffect.Lands]) -> void:
	_of_class(&"mage", SEED)
	_fight()
	_tick = _sim.tick + 10
	_book = LandingBook.new(_world, _class, slack, whole_side)
	_told.clear()


func _gather(landing: SimEvent, _effect: AbilityEffect) -> void:
	var handed := Handed.new()
	handed.landing = landing
	for i: int in _book.reached_count():
		handed.ids.append(_book.reached_id(i))
		handed.feet.append(_book.reached_at(i))
		handed.middles.append(_book.reached_at(i, true))
	_told.append(handed)


func _settle_book() -> void:
	_told.clear()
	_book.settle(_gather)


## The book settles and hands on one landing, which reached [param ids].
func _check_settled(ids: Array[int], what: String) -> void:
	_settle_book()
	assert_eq(_told.size(), 1, what)
	if _told.size() == 1:
		assert_eq(_told[0].ids, ids, "%s: whom it reached" % what)


## An event of [param kind] from [param source] at [param target], on the tick being told.
func _book_event(kind: SimEvent.Kind, source: int, target: int, amount: int = 0) -> SimEvent:
	return SimEvent.new(kind, _tick, source, target, amount)


## A landing of the hero's, landing as [param lands] at [param x] tiles with [param radius],
## heard and opened.
func _book_lands(lands: AbilityEffect.Lands, x: float, radius: float = 0.0) -> SimEvent:
	var landing: SimEvent = _effect_landed(_sim, _user, &"star_lance", 0, x)
	landing.tick = _tick
	landing.radius = radius
	var effect := AbilityEffect.new()
	effect.lands = lands
	effect.radius = radius
	_book.hear(landing)
	_book.open(landing, effect)
	return landing


func _book_hears(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		_book.hear(event)


## The hero's shot at [param target], launched on the tick before the one it lands on, as the
## next tick begins.
func _shot_due(target: int) -> void:
	_book.hear(_book_event(SimEvent.Kind.PROJECTILE_LAUNCHED, _user, target, 1))
	_settle_book()
	_tick += 1


## The size of [param list], an array or a packed array of the book's.
static func _size_of(list: Variant) -> int:
	match typeof(list):
		TYPE_ARRAY:
			var items: Array = list
			return items.size()
		TYPE_PACKED_INT32_ARRAY:
			var ints: PackedInt32Array = list
			return ints.size()
		TYPE_PACKED_BYTE_ARRAY:
			var bytes: PackedByteArray = list
			return bytes.size()
		TYPE_PACKED_VECTOR2_ARRAY:
			var points: PackedVector2Array = list
			return points.size()
	return -1


# --- R4's fights ---------------------------------------------------------------


## A fight whose monsters cannot move, the hero a [param class_id] with [param augments] whose own
## blows are quick; the other heroes strike at nothing.
func _fight_with(class_id: StringName, augments: Array[StringName]) -> void:
	_of_class(class_id, SEED)
	_fight(augments)
	for monster: Combatant in _battle.monsters:
		monster.move_speed = 0.0
	for hero: Combatant in _battle.heroes:
		if hero.id != _user:
			hero.ready_tick = _battle.tick + NEVER
	_fighter().windup_ticks = 1


## The hero's next effect to land on the floor, or null for none to come.
func _floor_echo() -> BattleEchoes.Echo:
	var next: BattleEchoes.Echo = null
	for echo: BattleEchoes.Echo in _battle.echoes:
		var lands: AbilityEffect.Lands = echo.ability.effects[echo.index].lands
		if echo.user.id == _user and lands == AbilityEffect.Lands.GROUND:
			next = echo if next == null or echo.due < next.due else next
	return next


## The fighters the landings of [param ability] the drawer showed for tick [param tick] reached.
func _shown_at(tick: int, ability: StringName) -> Array[int]:
	var found: Array[int] = []
	for each: Shown in _shown:
		if each.landing.tick == tick and each.landing.ability_id == ability:
			found.append_array(each.reached)
	return found


## The fighter the hero's own blow (told by [param told], its shot's launch or its wind-up)
## lands on in the next tick, or -1.
func _blow_lands_next(told: SimEvent.Kind) -> int:
	for i: int in range(_heard.size() - 1, -1, -1):
		var event: SimEvent = _heard[i]
		if event.kind != told or event.source_id != _user or event.flag:
			continue
		if event.tick + event.amount == _sim.tick + 1:
			var target: Combatant = _battle.combatant(event.target_id)
			return event.target_id if target != null and target.is_alive() else -1
	return -1


## The fighters the hero struck at [param tick], once each blow, in order.
func _hits_by_hero(tick: int) -> Array[int]:
	var found: Array[int] = []
	for event: SimEvent in _heard:
		if event.kind == SimEvent.Kind.HIT and event.source_id == _user and event.tick == tick:
			found.append(event.target_id)
	return found


func _landed_at(tick: int, ability: StringName) -> bool:
	for event: SimEvent in _heard:
		var landed: bool = event.kind == SimEvent.Kind.EFFECT_LANDED and event.tick == tick
		if landed and event.source_id == _user and event.ability_id == ability:
			return true
	return false


## Plays uses of [param ability] until a landing of it on the floor meets the hero's own blow
## (told by [param told]) on the same tick, the monsters placed just before it as [param meeting]
## says: "all" within its radius, "none" past it (within the slack), "other" all past it but one
## the blow is not aimed at. Returns (the tick, the blow's target), or (-1, -1).
func _meet(ability: StringName, told: SimEvent.Kind, meeting: StringName) -> Vector2i:
	for attempt: int in ATTEMPTS:
		_fighter().attack_interval = 2 + attempt % 3  # its blows at different paces
		_place_all(_battle.monsters[0].x)
		for i: int in 10 + attempt % 3:  # their pictures come to their places
			_play_tick()
		if _cast(ability) == null:
			return Vector2i(-1, -1)
		while _floor_echo() != null:
			var echo: BattleEchoes.Echo = _floor_echo()
			var tick: int = _sim.tick + 1
			var on: int = _blow_lands_next(told)
			if echo.due != _battle.tick + 1 or on < 0:
				_play_tick()
				continue
			var radius: float = echo.ability.effects[echo.index].radius
			var side: float = 1.0 if echo.place >= _fighter().x else -1.0
			var past: float = echo.place - side * (radius + PAST)
			var kept: int = _foe_ids()[0] if on != _foe_ids()[0] else _foe_ids()[1]
			_place_all(echo.place if meeting == &"all" else past)
			if meeting == &"other":
				_battle.combatant(kept).x = echo.place
			_play_tick()
			_place_all(echo.place)
			if not _landed_at(tick, ability):
				continue
			var struck: Array[int] = _hits_by_hero(tick)
			var met: bool = struck.has(kept) and struck.has(on)
			if meeting == &"all":
				met = struck.count(on) >= 2
			elif meeting == &"none":
				met = struck == ([on] as Array[int])
			if met:
				return Vector2i(tick, on)
	return Vector2i(-1, -1)


## Puts every monster at [param x] tiles.
func _place_all(x: float) -> void:
	for monster: Combatant in _battle.monsters:
		monster.x = x


## R4's three meetings for the hero's [param ability], whose own blow [param blow] tells of.
func _check_meetings(ability: StringName, blow: SimEvent.Kind) -> void:
	var met: Vector2i = _meet(ability, blow, &"all")
	assert_gt(met.x, 0, "%s: a landing met its own blow" % _class)
	assert_gt(_shown_at(met.x, ability).size(), 0, "%s: that landing is drawn" % _class)
	met = _meet(ability, blow, &"none")
	assert_gt(met.x, 0, "%s: a landing that reached no one met its own blow" % _class)
	assert_eq(_shown_at(met.x, ability).size(), 0, "%s: it draws nothing" % _class)
	met = _meet(ability, blow, &"other")
	assert_gt(met.x, 0, "%s: a landing met its own blow on one it did not reach" % _class)
	var reached: Array[int] = _shown_at(met.x, ability)
	assert_gt(reached.size(), 0, "%s: that landing is drawn" % _class)
	assert_false(reached.has(met.y), "%s: the blow's target gets no mark of it" % _class)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_rule() -> void:
	_new_book(1.0, [AbilityEffect.Lands.ALLIES])
	var a: int = _foe_ids()[0]
	var b: int = _foe_ids()[1]
	var a_x: float = _feet_of(a).x / World.TILE
	_book.middle_of = func(id: int) -> Vector2: return _feet_of(id) + Vector2(0.0, -10.0)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_settle_book()
	assert_eq(_told.size(), 0, "a landing with no blow, heal or status after it: nothing")

	_tick += 1
	_world.character(b).position.x = _feet_of(a).x + 4.0
	var b_feet: Vector2 = _feet_of(b)
	var a_feet: Vector2 = _feet_of(a)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _user, a, 5), _book_event(SimEvent.Kind.HIT, _user, b, 5)]
	)
	_world.character(a).position.x += 30.0  # it moves on before the sync settles
	_check_settled([a, b], "with two blows: handed on once, reaching both")
	if _told.size() == 1:
		assert_eq(_told[0].feet[0], a_feet, "where the first stood as told")
		assert_eq(_told[0].feet[1], b_feet, "and the second")
		assert_eq(_told[0].middles[0], a_feet + Vector2(0.0, -10.0), "its middle as told too")
	_world.character(a).position = a_feet

	_tick += 1
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears(
		[
			_book_event(SimEvent.Kind.ABILITY_USED, _user, a),
			_book_event(SimEvent.Kind.HIT, _user, a, 5)
		]
	)
	_settle_book()
	assert_eq(_told.size(), 0, "closed by a use that begins: a later blow is not its reach")

	_shot_due(a)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _user, a, 5), _book_event(SimEvent.Kind.HIT, _user, a, 3)]
	)
	_check_settled([a], "landing and shot on one target: drawn, with its blow and not the shot's")

	_shot_due(a)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _user, a, 5), _book_event(SimEvent.Kind.DIED, a, -1)]
	)
	_check_settled([a], "the landing kills the shot's target: drawn, keeping that target")

	_shot_due(a)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears([_book_event(SimEvent.Kind.HIT, _user, a, 3)])
	_settle_book()
	assert_eq(_told.size(), 0, "only the shot lands: nothing is handed on")

	_world.character(b).position.x = _feet_of(a).x + 6.0 * World.TILE
	_shot_due(b)
	_book_lands(AbilityEffect.Lands.GROUND, a_x, 1.0)
	var hit_a: SimEvent = _book_event(SimEvent.Kind.HIT, _user, a, 5)
	_book_hears(
		[hit_a, _book_event(SimEvent.Kind.HIT, _user, b, 3), _book_event(SimEvent.Kind.DIED, b, -1)]
	)
	_check_settled([a], "the shot kills one the ground landing did not reach")

	_tick += 1
	_book_lands(AbilityEffect.Lands.GROUND, a_x, 1.0)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _user, a, 5), _book_event(SimEvent.Kind.HIT, _user, b, 5)]
	)
	_check_settled([a], "a ground landing leaves out one past radius and slack")

	_tick += 1
	_book_lands(AbilityEffect.Lands.ALLIES, a_x, 1.0)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _user, a, 5), _book_event(SimEvent.Kind.HIT, _user, b, 5)]
	)
	_check_settled([a, b], "a landing on a whole side takes it")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_tinker_and_the_rogue_hold_the_rule() -> void:
	_fight_with(&"tinker", [CLUSTER])
	_check_meetings(LOB, SimEvent.Kind.PROJECTILE_LAUNCHED)
	_fight_with(&"rogue", [KNIVES_IN_THE_FLOOR])
	_check_meetings(KNIVES, SimEvent.Kind.ATTACK_STARTED)


# --- R5 ------------------------------------------------------------------------


func test_r5_nothing_built_at_a_landing() -> void:
	_new_book(1.0, [])
	var a: int = _foe_ids()[0]
	var b: int = _foe_ids()[1]
	var a_x: float = _feet_of(a).x / World.TILE
	var names: Array[String] = []
	for property: Dictionary in _book.get_property_list():
		var type: int = property["type"]
		var called: String = property["name"]
		if called.begins_with("_") and type >= TYPE_ARRAY:
			names.append(called)
	assert_gt(names.size(), 10, "the book's lists are read")
	var first: Array = []
	var sizes: Array[int] = []
	for landing: int in 200:
		if landing == 10:
			for called: String in names:
				first.append(_book.get(called))
				sizes.append(_size_of(_book.get(called)))
		_shot_due(b)
		_book_lands(AbilityEffect.Lands.GROUND, a_x, 2.0)
		_book_hears(
			[
				_book_event(SimEvent.Kind.HIT, _user, a, 5),
				_book_event(SimEvent.Kind.HIT, _user, b, 5)
			]
		)
		_book_hears(
			[_book_event(SimEvent.Kind.DIED, a, -1), _book_event(SimEvent.Kind.HIT, _user, b, 3)]
		)
		_settle_book()
	assert_eq(_told.size(), 1, "the last landing is still handed on")
	for i: int in names.size():
		var now: Variant = _book.get(names[i])
		assert_eq(_size_of(now), sizes[i], "%s keeps its size" % names[i])
		if typeof(now) == TYPE_ARRAY:
			assert_true(is_same(now, first[i]), "%s is the same list" % names[i])
