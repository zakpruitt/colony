extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/160-one-landing-book/spec.md, one per requirement (R3 is the
## earlier specs' tests run unedited, R7 Zak's reading of the pages, R6 a harness rule tried in
## tools/tests/).
##
## R2's and R5's cases tell events to a LandingBook by hand, in the order Battle.step records them
## (echoes, then projectiles landing), over a World standing in a real fight, and read what
## settle hands on. R4 plays real stepped fights, the monsters placed about a landing of the
## Ranger's or the Rogue's so that it reaches all, none or one of them as the hero's own arrow or
## blow lands on the same tick.

const SEED: int = 160
const FIGHT_LIMIT: int = 20_000
const DRAWERS: Array[StringName] = [&"knight", &"ranger", &"rogue", &"mage", &"tinker", &"cleric"]
const NOT_DECLARED: Array[String] = ["_landings", "_reach", "_settle", "_due"]
const CLASSES_DIR: String = "res://game/effects/classes/"
const RANGER: StringName = &"ranger"
const ROGUE: StringName = &"rogue"
const VOLLEY: StringName = &"skyward_volley"
const KNIVES: StringName = &"fan_of_knives"
const KNIVES_IN_THE_FLOOR: StringName = &"knives_in_the_floor"
## Frames a tick, at 60 frames a second.
const FRAMES_A_TICK: int = 6
## Uses tried for each meeting R4 wants.
const ATTEMPTS: int = 12
## Tiles past a landing's radius a monster is put that it must not reach: within the slack.
const PAST: float = 0.5


## A Ranger's Skyward Volley look that also notes each landing it is handed: (tick, reached).
class VolleySpy:
	extends RangerVolley
	var told: Array[Vector2i] = []

	func landed(event: SimEvent, effect: AbilityEffect, augment: StringName, reached: int) -> void:
		told.append(Vector2i(event.tick, reached))
		super(event, effect, augment, reached)


## A Rogue's Fan of Knives look that also notes each landing it is handed: (tick, reached).
class KnivesSpy:
	extends RogueKnives
	var told: Array[Vector2i] = []

	func landed(
		event: SimEvent, effect: AbilityEffect, augment: StringName, reached: int, felled: bool
	) -> void:
		told.append(Vector2i(event.tick, reached))
		super(event, effect, augment, reached, felled)


var _hero: int = -1
## What a book under test handed on: each landing and the ids it reached, places as told.
var _told: Array[SimEvent] = []
var _told_ids: Array[PackedInt32Array] = []
var _told_feet: Array[PackedVector2Array] = []
var _told_middles: Array[PackedVector2Array] = []
var _book: LandingBook
## Every event the world told since R4's fight was built.
var _heard: Array[SimEvent] = []
var _tick: int = 0

# --- Helpers -------------------------------------------------------------------


## A World over a real fight of two or more monsters that cannot fall, nothing stepped after.
func _stand_in_a_fight() -> void:
	_sim = Simulation.new(SEED)
	_hero = _sim.party.heroes[MAGE_PLACE].id
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	var two: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 2
	step_until(_sim, two, FIGHT_LIMIT)
	_frame(0)
	_tick = _sim.tick + 10


## A book of the Mage's place's class, [param slack] tiles of slack, [param whole_side] its
## landings that cannot miss by distance; what it hands on is gathered in [member _told].
func _new_book(slack: float, whole_side: Array[AbilityEffect.Lands]) -> void:
	var hero_class: StringName = _sim.party.heroes[MAGE_PLACE].class_id
	_book = LandingBook.new(_world, hero_class, slack, whole_side)
	_told.clear()
	_told_ids.clear()
	_told_feet.clear()
	_told_middles.clear()


func _gather(landing: SimEvent, _effect: AbilityEffect) -> void:
	var ids := PackedInt32Array()
	var feet := PackedVector2Array()
	var middles := PackedVector2Array()
	for i: int in _book.reached_count():
		ids.append(_book.reached_id(i))
		feet.append(_book.reached_at(i))
		middles.append(_book.reached_at(i, true))
	_told.append(landing)
	_told_ids.append(ids)
	_told_feet.append(feet)
	_told_middles.append(middles)


func _settle_book() -> void:
	_told.clear()
	_told_ids.clear()
	_told_feet.clear()
	_told_middles.clear()
	_book.settle(_gather)


## An event of [param kind] from [param source] at [param target], on the tick being told.
func _book_event(kind: SimEvent.Kind, source: int, target: int, amount: int = 0) -> SimEvent:
	return SimEvent.new(kind, _tick, source, target, amount)


## A landing of the hero's, landing as [param lands] at [param x] tiles with [param radius],
## heard and opened.
func _book_lands(lands: AbilityEffect.Lands, x: float, radius: float = 0.0) -> SimEvent:
	var landing: SimEvent = _effect_landed(_sim, _hero, &"star_lance", 0, x)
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
	_book.hear(_book_event(SimEvent.Kind.PROJECTILE_LAUNCHED, _hero, target, 1))
	_settle_book()
	_tick += 1


func _foe(index: int) -> int:
	return _sim.expedition.battle.monsters[index].id


func _feet_now(id: int) -> Vector2:
	return _world.character(id).position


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


## The source of the drawer [param class_id]'s script.
static func _drawer_source(class_id: StringName) -> String:
	return FileAccess.get_file_as_string(CLASSES_DIR + "%s_drawer.gd" % class_id)


# --- R4's fights ---------------------------------------------------------------


## A real fight of two or more monsters that cannot fall or move, [param class_id] in the Mage's
## place holding its four abilities and [param augments]; the other heroes strike at nothing and
## hold no ability, every hero whole; the hero's own blows quick.
func _fight_with(class_id: StringName, augments: Array[StringName]) -> void:
	_sim = Simulation.new(SEED)
	var hero: Hero = stand_in(_sim.party, class_id, MAGE_PLACE)
	_sim.party.artifacts.assign([class_id])
	var nodes: Array[StringName] = []
	for ability_id: StringName in Content.hero_class(class_id).abilities:
		nodes.append(ability_id)
		for each: AugmentDef in Content.ability(ability_id).augments:
			if augments.has(each.id):
				nodes.append(AbilityTree.node_of(ability_id, each.id))
	hero.set_talents(nodes)
	_hero = hero.id
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	var two: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 2
	step_until(_sim, two, FIGHT_LIMIT)
	var battle: Battle = _sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
		monster.damage = 1
		monster.move_speed = 0.0
	for fighter: Combatant in battle.heroes:
		fighter.max_health = 1_000_000
		fighter.health = fighter.max_health
		if fighter.id != _hero:
			fighter.abilities = []
			fighter.ready_tick = 1_000_000_000  # strikes at nothing: nothing begins between
	var own: Combatant = battle.combatant(_hero)
	own.windup_ticks = 1
	_quiet()
	_frame(0)
	_frame(1)
	for i: int in 60:  # a use already begun comes and goes, its later landings too
		_play_tick()
		_quiet()
	_heard.clear()
	if not _world.sim_event.is_connected(_note_heard):
		_world.sim_event.connect(_note_heard)


func _note_heard(event: SimEvent) -> void:
	_heard.append(event)


## The hero uses none of its abilities from now on.
func _quiet() -> void:
	var battle: Battle = _sim.expedition.battle
	var fighter: Combatant = battle.combatant(_hero)
	for ability_id: StringName in Content.hero_class(_sim.party.hero(_hero).class_id).abilities:
		fighter.action_ready_tick[ability_id] = battle.tick + 100_000


## One tick, as the game shows it: six frames.
func _play_tick() -> void:
	_frame(1)
	for i: int in FRAMES_A_TICK - 1:
		_frame(0)


## The hero uses [param ability] in the fight: played on until its ABILITY_USED is heard.
## Returns that event, or null.
func _use_ability(ability: StringName) -> SimEvent:
	var battle: Battle = _sim.expedition.battle
	var fighter: Combatant = battle.combatant(_hero)
	_quiet()
	fighter.action_ready_tick[ability] = battle.tick
	var from: int = _heard.size()
	for i: int in 200:
		_play_tick()
		if _sim.expedition.battle == null:
			return null
		for k: int in range(from, _heard.size()):
			var event: SimEvent = _heard[k]
			if event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == ability:
				_quiet()
				return event
	return null


## The hero's first effect still to land on the floor, or null.
func _floor_echo() -> BattleEchoes.Echo:
	for echo: BattleEchoes.Echo in _sim.expedition.battle.echoes:
		var lands: AbilityEffect.Lands = echo.ability.effects[echo.index].lands
		if echo.user.id == _hero and lands == AbilityEffect.Lands.GROUND:
			return echo
	return null


## True if an effect of the hero's on the floor lands on the next tick.
func _floor_lands_next() -> bool:
	var battle: Battle = _sim.expedition.battle
	for echo: BattleEchoes.Echo in battle.echoes:
		var lands: AbilityEffect.Lands = echo.ability.effects[echo.index].lands
		if echo.user.id == _hero and lands == AbilityEffect.Lands.GROUND:
			if echo.due == battle.tick + 1:
				return true
	return false


## The fighter the hero's own blow (told by [param told], its arrow's launch or its wind-up)
## lands on in the next tick, or -1.
func _blow_lands_next(told: SimEvent.Kind) -> int:
	for i: int in range(_heard.size() - 1, -1, -1):
		var event: SimEvent = _heard[i]
		if event.kind != told or event.source_id != _hero or event.flag:
			continue
		if event.tick + event.amount == _sim.tick + 1:
			var target: Combatant = _sim.expedition.battle.combatant(event.target_id)
			return event.target_id if target != null and target.is_alive() else -1
	return -1


## The fighters the hero struck at [param tick], once each blow, in order.
func _hits_by_hero(tick: int) -> Array[int]:
	var found: Array[int] = []
	for event: SimEvent in _heard:
		if event.kind == SimEvent.Kind.HIT and event.source_id == _hero and event.tick == tick:
			found.append(event.target_id)
	return found


func _landed_at(tick: int, ability: StringName) -> bool:
	for event: SimEvent in _heard:
		var landed: bool = event.kind == SimEvent.Kind.EFFECT_LANDED and event.tick == tick
		if landed and event.source_id == _hero and event.ability_id == ability:
			return true
	return false


## Plays uses of [param ability] until a landing of it on the floor meets the hero's own blow
## (told by [param told]) on the same tick, the monsters placed just before it as [param meeting]
## says: "all" within its radius, "none" past it (within the slack), "other" all past it but one
## the blow is not aimed at. Returns (the tick, the blow's target), or (-1, -1).
func _meet(ability: StringName, told: SimEvent.Kind, meeting: StringName) -> Vector2i:
	var fighter: Combatant = _sim.expedition.battle.combatant(_hero)
	for attempt: int in ATTEMPTS:
		fighter.attack_interval_ticks = 2 + attempt % 3  # its blows at different paces
		var gather_at: float = _sim.expedition.battle.monsters[0].x
		_place_all(gather_at, -1, gather_at)
		for i: int in 10 + attempt % 3:  # their pictures come to their places
			_play_tick()
		if _use_ability(ability) == null:
			return Vector2i(-1, -1)
		for t: int in 60:
			var echo: BattleEchoes.Echo = _floor_echo()
			if _sim.expedition.battle == null or echo == null:
				break
			var tick: int = _sim.tick + 1
			var on: int = _blow_lands_next(told)
			if not _floor_lands_next() or on < 0:
				_play_tick()
				continue
			var radius: float = echo.ability.effects[echo.index].radius
			var side: float = 1.0 if echo.place >= fighter.x else -1.0
			var near: float = echo.place - side * (radius + PAST)
			var kept: int = -1
			for monster: Combatant in _sim.expedition.battle.monsters:
				kept = monster.id if kept < 0 and monster.id != on else kept
			match meeting:
				&"all":
					_place_all(echo.place, -1, echo.place)
				&"none":
					_place_all(near, -1, near)
				_:
					_place_all(near, kept, echo.place)
			_play_tick()
			if _sim.expedition.battle != null:
				_place_all(echo.place, -1, echo.place)
			if not _landed_at(tick, ability):
				continue
			var struck: Array[int] = _hits_by_hero(tick)
			var met: bool = false
			match meeting:
				&"all":
					met = struck.count(on) >= 2
				&"none":
					met = struck.size() == 1 and struck[0] == on
				_:
					met = kept >= 0 and struck.has(kept) and struck.has(on)
			if met:
				return Vector2i(tick, on)
	return Vector2i(-1, -1)


## Puts every monster at [param x] tiles, but monster [param kept] at [param kept_at].
func _place_all(x: float, kept: int, kept_at: float) -> void:
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.x = kept_at if monster.id == kept else x


## The fighters [param told] (a spy's) says were reached by landings of [param tick].
static func _told_at(told: Array[Vector2i], tick: int) -> Array[int]:
	var found: Array[int] = []
	for each: Vector2i in told:
		if each.x == tick:
			found.append(each.y)
	return found


## R4's three meetings for the hero's [param ability], its landings noted in [param told].
func _check_meetings(
	who: String, ability: StringName, blow: SimEvent.Kind, told: Array[Vector2i]
) -> void:
	var met: Vector2i = _meet(ability, blow, &"all")
	assert_gt(met.x, 0, "%s: a landing met its own blow" % who)
	if met.x > 0:
		assert_gt(_told_at(told, met.x).size(), 0, "%s: that landing is drawn" % who)
	met = _meet(ability, blow, &"none")
	assert_gt(met.x, 0, "%s: a landing that reached no one met its own blow" % who)
	if met.x > 0:
		var drawn: Array[int] = _told_at(told, met.x)
		assert_eq(drawn, [] as Array[int], "%s: it draws nothing though the blow follows" % who)
	met = _meet(ability, blow, &"other")
	assert_gt(met.x, 0, "%s: a landing met its own blow on one it did not reach" % who)
	if met.x > 0:
		var drawn: Array[int] = _told_at(told, met.x)
		assert_gt(drawn.size(), 0, "%s: that landing is drawn" % who)
		assert_false(drawn.has(met.y), "%s: the blow's target gets no mark of it" % who)


# --- R1 ------------------------------------------------------------------------


func test_r1_every_drawer_holds_one_book() -> void:
	_stand_in_a_fight()
	var declared := RegEx.create_from_string(
		"(?m)^(?:static\\s+)?(?:var|func|const)\\s+(%s)\\b" % "|".join(NOT_DECLARED)
	)
	for class_id: StringName in DRAWERS:
		var drawer: ClassDrawer = _world.class_drawers.drawer(class_id)
		assert_true(drawer.get(&"_book") is LandingBook, "the %s's drawer holds a book" % class_id)
		var found: RegExMatch = declared.search(_drawer_source(class_id))
		var declares: String = found.get_string(1) if found != null else ""
		assert_eq(declares, "", "the %s's drawer declares none of the book's own" % class_id)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_rule() -> void:
	_stand_in_a_fight()
	_new_book(1.0, [AbilityEffect.Lands.ALLIES])
	var a: int = _foe(0)
	var b: int = _foe(1)
	var a_x: float = _feet_now(a).x / World.TILE
	_book.middle_of = func(id: int) -> Vector2: return _feet_now(id) + Vector2(0.0, -10.0)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_settle_book()
	assert_eq(_told.size(), 0, "a landing with no blow, heal or status after it: nothing")

	_tick += 1
	_world.character(b).position.x = _feet_now(a).x + 4.0
	var b_feet: Vector2 = _feet_now(b)
	var a_feet: Vector2 = _feet_now(a)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _hero, a, 5), _book_event(SimEvent.Kind.HIT, _hero, b, 5)]
	)
	_world.character(a).position.x += 30.0  # it moves on before the sync settles
	_settle_book()
	assert_eq(_told.size(), 1, "with two blows: handed on once")
	if _told.size() == 1:
		assert_eq(_told_ids[0], PackedInt32Array([a, b]), "reaching both")
		assert_eq(_told_feet[0][0], a_feet, "where the first stood as told")
		assert_eq(_told_feet[0][1], b_feet, "and the second")
		assert_eq(_told_middles[0][0], a_feet + Vector2(0.0, -10.0), "its middle as told too")
	_world.character(a).position = a_feet

	_tick += 1
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears(
		[
			_book_event(SimEvent.Kind.ABILITY_USED, _hero, a),
			_book_event(SimEvent.Kind.HIT, _hero, a, 5)
		]
	)
	_settle_book()
	assert_eq(_told.size(), 0, "closed by a use that begins: a later blow is not its reach")

	_shot_due(a)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _hero, a, 5), _book_event(SimEvent.Kind.HIT, _hero, a, 3)]
	)
	_settle_book()
	assert_eq(_told.size(), 1, "landing and shot on one target: the landing is drawn")
	if _told.size() == 1:
		assert_eq(_told_ids[0], PackedInt32Array([a]), "keeping its blow, the shot's dropped")

	_shot_due(a)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _hero, a, 5), _book_event(SimEvent.Kind.DIED, a, -1)]
	)
	_settle_book()
	assert_eq(_told.size(), 1, "the landing kills the shot's target: it is drawn")
	if _told.size() == 1:
		assert_eq(_told_ids[0], PackedInt32Array([a]), "keeping that target")

	_shot_due(a)
	_book_lands(AbilityEffect.Lands.TARGET, a_x)
	_book_hears([_book_event(SimEvent.Kind.HIT, _hero, a, 3)])
	_settle_book()
	assert_eq(_told.size(), 0, "only the shot lands: nothing is handed on")

	_world.character(b).position.x = _feet_now(a).x + 6.0 * World.TILE
	_shot_due(b)
	_book_lands(AbilityEffect.Lands.GROUND, a_x, 1.0)
	var hit_a: SimEvent = _book_event(SimEvent.Kind.HIT, _hero, a, 5)
	_book_hears(
		[hit_a, _book_event(SimEvent.Kind.HIT, _hero, b, 3), _book_event(SimEvent.Kind.DIED, b, -1)]
	)
	_settle_book()
	assert_eq(_told.size(), 1, "the shot kills one the ground landing did not reach")
	if _told.size() == 1:
		assert_eq(_told_ids[0], PackedInt32Array([a]), "and that one is not its reach")

	_tick += 1
	_book_lands(AbilityEffect.Lands.GROUND, a_x, 1.0)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _hero, a, 5), _book_event(SimEvent.Kind.HIT, _hero, b, 5)]
	)
	_settle_book()
	assert_eq(_told_ids.size(), 1, "a ground landing")
	if _told_ids.size() == 1:
		assert_eq(_told_ids[0], PackedInt32Array([a]), "leaves out one past radius and slack")
	_tick += 1
	_book_lands(AbilityEffect.Lands.ALLIES, a_x, 1.0)
	_book_hears(
		[_book_event(SimEvent.Kind.HIT, _hero, a, 5), _book_event(SimEvent.Kind.HIT, _hero, b, 5)]
	)
	_settle_book()
	assert_eq(_told_ids.size(), 1, "a whole-side landing")
	if _told_ids.size() == 1:
		assert_eq(_told_ids[0], PackedInt32Array([a, b]), "takes it")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_ranger_and_the_rogue_gain_the_rule() -> void:
	_fight_with(RANGER, [])
	var ranger: RangerDrawer = _world.class_drawers.drawer(RANGER) as RangerDrawer
	var volley := VolleySpy.new(ranger)
	ranger._looks[VOLLEY] = volley
	_check_meetings("the Ranger", VOLLEY, SimEvent.Kind.PROJECTILE_LAUNCHED, volley.told)

	_fight_with(ROGUE, [KNIVES_IN_THE_FLOOR])
	var rogue: RogueDrawer = _world.class_drawers.drawer(ROGUE) as RogueDrawer
	var knives := KnivesSpy.new(rogue)
	rogue._looks[KNIVES] = knives
	_check_meetings("the Rogue", KNIVES, SimEvent.Kind.ATTACK_STARTED, knives.told)


# --- R5 ------------------------------------------------------------------------


func test_r5_nothing_built_at_a_landing() -> void:
	_stand_in_a_fight()
	_new_book(1.0, [])
	var a: int = _foe(0)
	var b: int = _foe(1)
	var a_x: float = _feet_now(a).x / World.TILE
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
				_book_event(SimEvent.Kind.HIT, _hero, a, 5),
				_book_event(SimEvent.Kind.HIT, _hero, b, 5)
			]
		)
		_book_hears(
			[_book_event(SimEvent.Kind.DIED, a, -1), _book_event(SimEvent.Kind.HIT, _hero, b, 3)]
		)
		_settle_book()
	assert_eq(_told.size(), 1, "the last landing is still handed on")
	for i: int in names.size():
		var now: Variant = _book.get(names[i])
		assert_eq(_size_of(now), sizes[i], "%s keeps its size" % names[i])
		if typeof(now) == TYPE_ARRAY:
			assert_true(is_same(now, first[i]), "%s is the same list" % names[i])
	var resized: Array[String] = []
	for file: String in DirAccess.get_files_at(CLASSES_DIR):
		if file.ends_with(".gd"):
			if FileAccess.get_file_as_string(CLASSES_DIR + file).contains("resize(0)"):
				resized.append(file)
	assert_eq(resized, [] as Array[String], "no list under the drawers is resized to nothing")
