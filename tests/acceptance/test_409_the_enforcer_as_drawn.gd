extends EnforcerFixture
## Acceptance tests for specs/409-the-enforcer/spec.md, beside test_409_the_enforcer: how its moves
## are drawn where not all is as in the calm fight (R3): a use that the game skipped, the end of
## the room, a guardian; and that nothing is read for them in the middle of a fight (R7).

## What an augment has at those who are not before the Enforcer, or for longer than a blow, which is
## looked at on its own.
const APART: Array[StringName] = [&"frozen_puck", &"big_hit", &"spare_hat", &"nice_assist"]

# --- R3 ------------------------------------------------------------------------


## A landing of a use that came in a stretch the game skipped is seen where it lands, and none of
## it behind the Enforcer: bare, and with what can be taken.
func test_r3_what_lands_unannounced_is_in_its_place() -> void:
	var rest: Array[StringName] = _five_of_each()
	rest.assign(rest.filter(func(id: StringName) -> bool: return not APART.has(id)))
	var none: Array[StringName] = []
	for augments: Array[StringName] in [none, rest]:
		_fight(augments)
		for ability: StringName in [SLAP, BOARDS, GLOVES]:
			await _check_what_lands_unannounced(ability)
	await _check_goals_unannounced()
	_fight(_five_of_each())
	for ability: StringName in [SLAP, BOARDS, HATS]:
		await _check_all_of_it_is_seen("%s, unannounced" % ability, _skips.bind(ability))


## The goals of a use that the game skipped go through the nearest of them, whichever way the fight
## goes. Its hats come from all sides, the party's from behind the Enforcer.
func _check_goals_unannounced() -> void:
	for way: int in [1, -1]:
		_stand_apart(HATS)
		if way < 0:
			_turn_about()
		var used: int = _skip_its_use(HATS)
		for blow: int in [3, 8, 13]:
			_play_into(used + blow)
			var what: String = "hat_trick, unannounced, facing %d, %d" % [way, blow]
			await _check_a_goal(_first_three()[0], what)
		_let_it_be()


## The calm fight, wide apart, with the use of [param ability] in a stretch the game skipped.
func _skips(ability: StringName) -> void:
	_stand_apart(ability)
	_skip_its_use(ability)


## The rink ends inside the room whichever way it lies, with the last of them at the wall too; and
## past the last of them where the fight has it, its figure still on its way there, as it is when a
## fight begins.
func test_r3_the_rink_ends_inside_the_room() -> void:
	_fight(_five_of_each())
	for ability: StringName in [SLAP, BOARDS, HATS]:
		for way: int in [1, -1]:
			_begin_at_the_end_of_the_room(ability, way, true)
			var said: String = "%s, facing %d" % [ability, way]
			await _check_the_end_of_the_rink(way, "%s, the last at the wall" % said)
			_let_it_be()
			_begin_at_the_end_of_the_room(ability, way, false)
			var near: float = await _check_the_end_of_the_rink(way, said)
			if ability != BOARDS:
				var last: float = _battle.monsters[2].x * World.TILE * way
				assert_gt(near, last + 14.0, "%s: behind the last of them" % said)
			_let_it_be()


## Plays the use of [param ability], facing [param way], with the last enemy at the wall; or with
## all of them well before it, and every figure still four tiles short of where the fight has it.
func _begin_at_the_end_of_the_room(ability: StringName, way: int, at_the_wall: bool) -> void:
	_stand_apart(ability, [1.9, 2.8, 3.5])
	if way < 0:
		_turn_about()
	if at_the_wall:
		var last: Combatant = _battle.monsters[2]
		last.x = _battle._right if way > 0 else _battle._left
		_world.character(last.id).position.x = last.x * World.TILE
	else:
		for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
			_world.character(fighter.id).position.x -= 4.0 * World.TILE * way
	_begins(ability)
	_play_to(_sim.tick + Combatant.seconds_to_ticks(Content.ability(ability).windup))


## What stands at the end of the rink as it lies [param way] is inside the room, and so is the ice.
## How far that way its near side is.
func _check_the_end_of_the_rink(way: int, what: String) -> float:
	var columns: Vector2i = _sim.expedition.chamber().floor_columns()
	var room := Vector2(columns.x, columns.y + 1) * World.TILE
	var over: Dictionary[Vector2i, Color] = await _over_figures()
	var reaches := Vector2(INF, -INF)
	for at: Vector2i in await _snap():
		if not over.has(at) and _floor_row() - at.y >= 18:
			reaches = Vector2(minf(reaches.x, at.x), maxf(reaches.y, at.x + 1.0))
	assert_between(reaches.x, room.x, room.y - 8.0, "%s: from inside the room" % what)
	assert_between(reaches.y, room.x + 8.0, room.y, "%s: to inside the room" % what)
	assert_between(_ice_ends(), room.x, room.y, "%s: with the ice" % what)
	return reaches.x if way > 0 else -reaches.y


## A guardian is thrown by none of them, nor turned over, nor flattened: it only shudders, each time
## it is struck. It is shoved to the glass with the others, and stands at its place else.
func test_r3_a_guardian_stays_on_its_feet() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		var guardian: Combatant = _battle.monsters[0]
		guardian.def_id = &"slime_king"
		_world.cast.remove(guardian.id)
		_world.guardians.note(_sim)
		_play_frames()
		for ability: StringName in _four:
			_stand_apart(ability)
			var from: int = _cast(ability).tick
			var figure := _world.character(guardian.id).get_node(^"Mirror") as Node2D
			var high: float = 0.0
			while _sim.tick < from + ALL_LANDED:
				_play_frames()
				var off: Vector2 = _off_its_place(guardian.id)
				var is_shoved: bool = ability == BOARDS and _sim.tick < from + 30
				high = maxf(high, -off.y + absf(figure.rotation) * 20.0)
				var what: String = "%s, %d" % [ability, _sim.tick - from]
				assert_true(is_shoved or absf(off.x) < 6.0, "%s: it is at its place" % what)
				assert_lt(absf(off.y), 6.0, "%s: on its feet" % what)
				assert_lt(absf(figure.rotation), 0.35, "%s: upright" % what)
				var size: Vector2 = _world.character(guardian.id).loans.squeezed
				assert_almost_eq(size, Vector2.ONE, Vector2.ONE * 0.05, "%s: its size" % what)
			assert_gt(high, 1.0, "%s: it shudders" % ability)
			_let_it_be()


## What comes down on an enemy's head, is pulled over it or flies off it is at that head: not at the
## top of the club or the blade that it holds up, nor over its feet.
func test_r3_a_head_is_where_its_sheet_has_it() -> void:
	# How far before its feet the top of each one's head is, and how high over them.
	const HEADS: Dictionary[StringName, Vector2i] = {
		&"ogre": Vector2i(0, 35), &"skeleton": Vector2i(-3, 29), &"clay_hound": Vector2i(5, 20)
	}
	_fight([&"over_the_head", &"helmet_off"])
	var foe: Combatant = _battle.monsters[0]
	for of_kind: StringName in HEADS:
		foe.def_id = of_kind
		_world.cast.remove(foe.id)
		_play_frames()
		var from: int = _play_its_windup(GLOVES)
		var sprite: CharacterSprite = _world.character(foe.id)
		var feet := Vector2i(sprite.position.round())
		var head: Vector2i = (
			feet - Vector2i(-HEADS[of_kind].x * int(sprite.seat.facing), HEADS[of_kind].y)
		)
		_play_into(from)
		var flies: Dictionary[Vector2i, Color] = await _behind_figures()
		var middle := Vector2.ZERO
		for at: Vector2i in flies:
			middle += Vector2(at) / flies.size()
		assert_almost_eq(middle, Vector2(head), Vector2(3.0, 4.0), "%s: its helmet" % of_kind)
		_play_to(from + 3)
		var held: Vector2i = head + Vector2i(_off_its_place(foe.id).round())
		var over_it := Rect2i(held - Vector2i(3, 60), Vector2i(7, 100))
		var top: int = _floor_row()
		for at: Vector2i in await _over_figures():
			top = mini(top, at.y) if over_it.has_point(at) else top
		assert_almost_eq(top, held.y, 3, "%s: the shirt begins at its head" % of_kind)
		_let_it_be()
		from = _play_its_windup(HATS)
		_play_to(from + 21)
		var on_it := Rect2i(head - Vector2i(5, 8), Vector2i(11, 8))
		assert_gt(_lit(await _over_figures(), on_it), 12, "%s: a hat is on its head" % of_kind)
		_let_it_be()


# --- R7 ------------------------------------------------------------------------


## What its looks ask of the sheets of everyone is read as a fight begins, a hero's in each of its
## poses, and nothing more once it is on.
func test_r7_no_sheet_is_read_in_mid_fight() -> void:
	_forget_what_was_read()
	_sim = full_party([&"shellback", &"enforcer", &"clockmaker", &"cleric"], 1)
	_build_world()
	_frame(0)
	assert_true(step_until(_sim, _fighting, FIGHT_LIMIT), "a fight")
	assert_eq(EnforcerHatTrick._held.size(), 0, "(nothing of it is known yet)")
	_frame(0)
	var poses: int = 0
	for hero: Combatant in _battle.heroes:
		var look: SpriteLook = _world.character(hero.id).look
		for sheet: PixelSheet in HeroPoses.of(look.hero_class, look._sheet).values():
			poses += 1
			assert_true(EnforcerHatTrick._held.has(sheet), "what the %s holds" % hero.def_id)
		assert_true(HeroHat._crowns.has(look.sheet_path), "the crown of the %s" % hero.def_id)
	assert_gt(poses, 6, "(some of them have poses)")
	for foe: Combatant in _battle.monsters:
		var path: String = _world.character(foe.id).look.sheet_path
		assert_true(SpriteBounds._bodies.has(path), "the body of a %s" % foe.def_id)
		assert_true(EnforcerHead._all.has(path), "and its head")
	_forget_what_was_read()
	_fight(_five_of_each())
	await _snap()  # the first frame drawn, in which the room's own things read theirs
	var read: Array[int] = _what_was_read()
	for ability: StringName in _four:
		_play_a_move(ability, 0)
		for tick: int in ALL_LANDED:
			_play_tick()
			await _snap()
		_let_it_be()
	assert_eq(_what_was_read(), read, "and nothing in all four moves")


static func _forget_what_was_read() -> void:
	EnforcerHatTrick._held.clear()
	EnforcerHead._all.clear()
	HeroHat._crowns.clear()
	SpriteBounds._bodies.clear()
	SpriteBounds._regions.clear()


static func _what_was_read() -> Array[int]:
	return [
		EnforcerHatTrick._held.size(),
		EnforcerHead._all.size(),
		HeroHat._crowns.size(),
		SpriteBounds._bodies.size(),
		SpriteBounds._regions.size(),
		PixelSheet._cache.size(),
		HeroPoses.made,
		EnforcerStamp._made.size(),
		EnforcerStamp._sheets.size(),
	]
