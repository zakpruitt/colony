extends ShepherdFixture
## Acceptance tests for specs/413-the-shepherd/spec.md of what the walk through its four moves
## (test_413_the_shepherd) goes past: a use the game skipped, a guardian, the first use of a fight,
## to which the figures are still on their way (R3); whatever cuts a move short (R4); its moment in
## the showcase (R6); and that no move makes or reads anything in a fight (R7).

const SHOWCASE: String = "res://game/dev/showcase.tscn"
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, in
## the middle of what it does, and as it is used.
const MOMENTS: Dictionary[StringName, Array] = {
	FLEECE: [-1, 20, 0],
	MILK: [-1, 6, 0],
	COUNT: [-1, 12, 0],
	FLOCK: [-1, 17, 0],
}
## The ticks after a use in which all of it has landed, and after a fight in which it is gone.
const ALL_LANDED: int = 40
const GONE_BY: int = 12
## How far a guardian's figure is moved at most, in pixels, turned over, in radians, and how flat
## it is at least.
const SHUDDERS: float = 6.0
const NODS: float = 0.2
const FLAT: float = 0.8

# --- R3 ------------------------------------------------------------------------


## A move whose use the game skipped, as after a hitch, lands where it would have, bare and with
## its five augments.
func test_r3_what_lands_unannounced_is_in_its_place() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		for ability: StringName in _four:
			await _check_what_lands_unannounced(ability)
			_stand_apart(ability)
			_skip_its_use(ability)
			await _check_what_lands_is_seen("%s, unannounced" % ability)
			_let_it_be()


## As a fight begins the figures are still on their way to the places it has given them, and both
## sides walk on. All the same whoever drinks has the lamb beside it, the fence stands on the floor
## between the first of the party and the enemies, a sheep over it on each beat, and the flock comes
## from behind them all and is at the enemies' feet; and nothing of it is drawn in the rock.
func test_r3_a_fights_first_use_is_where_everybody_is() -> void:
	_fight(_five_of_each())
	for ability: StringName in _four:
		_walk_into_the_next()
		_make_ready(ability)
		var late: float = absf(_feet_of(_user).x - _fighter().x * World.TILE)
		assert_gt(late, 1.5 * World.TILE, "%s: (its figure is on its way in)" % ability)
		if ability == FLOCK:
			await _check_the_first_flock(_cast(FLOCK, STARTED).tick + _winds_up(FLOCK))
			continue
		if ability == COUNT:
			await _check_the_first_sheep(_cast(COUNT, STARTED).tick + _winds_up(COUNT))
			continue
		var used: SimEvent = _cast(ability)
		match ability:
			FLEECE:
				_play_to(used.tick + 3)
				assert_gt(_lit(await _snap(), _about(used.target_id, 12)), 200, "it is in the ball")
			MILK:
				await _check_the_first_bottle(used)


func _winds_up(ability: StringName) -> int:
	return Combatant.seconds_to_ticks(Content.ability(ability).windup)


## The lamb is beside each of the two who drink, as they do.
func _check_the_first_bottle(used: SimEvent) -> void:
	for after: int in [8, 16]:
		_play_into(used.tick + after)
		var drinks: int = _named_at(used.tick + after, SimEvent.Kind.HEALED)[0]
		var off: float = absf(_lamb().at.x - _feet_of(drinks).x)
		assert_lt(off, 14.0, "%d: it is beside who drinks" % after)
		_check_not_in_the_rock(await _snap(), "warm milk, %d" % after)


## Every sheep sets off behind them all, and the fence is between the two sides as it is over that.
func _check_the_first_sheep(from: int) -> void:
	var count := _shape_of(_sole(&"count")) as ShepherdCountingSheep.Count
	var set_off: int = 0
	for after: int in range(-5, 25):
		_play_into(from + after)
		for sheep: int in range(set_off, count.sets_off.size()):
			var starts: float = count.sets_off[sheep] * _way()
			assert_lt(starts, _ends_of(_ally_ids()).x, "sheep %d comes from behind them" % sheep)
		set_off = count.sets_off.size()
		if not after in [4, 9, 14, 19, 24]:
			continue
		var fence: float = count.fence.x
		assert_gt(fence * _way(), _ends_of(_ally_ids()).y, "%d: before the party" % after)
		assert_lt(fence * _way(), _ends_of(_foe_ids()).x, "%d: and the enemies" % after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_lit(drawn, _over(fence, 0, 13, 10)), 40, "%d: a fence" % after)
		assert_gt(_lit(drawn, _over(fence, 15, 34, 9)), 40, "%d: a sheep over it" % after)
		_check_not_in_the_rock(drawn, "counting sheep, %d" % after)
	assert_eq(set_off, 5, "(all of them have)")


func _check_the_first_flock(from: int) -> void:
	var act: ClassDrawer.Act = _sole(&"flock")
	var herd: ShepherdHerd = (_shape_of(act) as ShepherdWholeFlock.Flock).herd
	var seen: bool = false
	var run_over: Dictionary[int, bool] = {}
	for after: int in range(-5, 30):
		_play_into(from + after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		_check_not_in_the_rock(drawn, "the whole flock, %d" % after)
		if not seen and not drawn.is_empty():
			seen = true
			var first: float = _all_round(drawn).get_center().x * _way()
			assert_lt(first, _ends_of(_ally_ids()).x, "they come from behind them all")
		for index: int in ShepherdHerd.ALL:
			for id: int in _foe_ids() if herd.is_here(index, act.age) else ([] as Array[int]):
				if absf(herd.feet(index, act.age).x - _feet_of(id).x) < 12.0:
					run_over[id] = true
	assert_eq(run_over.size(), _foe_ids().size(), "each enemy is run over")


## 1 for a party that walks to the right, -1 to the left.
func _way() -> float:
	return PartyPlaces.world_facing(_sim.expedition)


## The hindmost and the foremost of the figures of [param ids], counted the way the party walks.
func _ends_of(ids: Array[int]) -> Vector2:
	var found := Vector2(INF, -INF)
	for id: int in ids:
		var stands: float = _feet_of(id).x * _way()
		found = Vector2(minf(found.x, stands), maxf(found.y, stands))
	return found


## Nothing of [param drawn] is where the labyrinth is rock.
func _check_not_in_the_rock(drawn: Dictionary[Vector2i, Color], what: String) -> void:
	var in_rock: int = 0
	for place: Vector2i in drawn:
		in_rock += 0 if _world.labyrinth_view.is_open(place / int(World.TILE)) else 1
	assert_eq(in_rock, 0, "%s: in the rock" % what)


## With nobody beside it to hit once the count is lost, one enemy alone boxes its own ears.
func test_r3_one_alone_boxes_its_own_ears() -> void:
	_fight(_five_of_each())
	_stand_apart(COUNT)
	var alone: int = _foremost()[0]
	var from: int = _cast(COUNT).tick
	_play_to(from + 20)
	for other: Combatant in _battle.monsters.slice(1):
		_battle._die(other)
	_play_into(from + 29)
	await _check_seen_at([alone], "counting_sheep, 29")
	var count := _shape_of(_sole(&"count")) as ShepherdCountingSheep.Count
	var sleeper: ShepherdSleeper = count.sleepers[alone]
	var cross: float = sleeper.cross
	var fists: Dictionary[Vector2i, Color] = await _what_goes(
		func() -> void: sleeper.cross = INF, func() -> void: sleeper.cross = cross
	)
	for side: int in [-1, 1]:
		var ear: Rect2i = _over(_feet_of(alone).x + side * 14.0, 2, 40, 13)
		assert_gt(_lit(fists, ear), 8, "a fist on side %d" % side)
	_play_to(from + 29)
	assert_lt(absf(_off_its_place(alone).x), 2.0, "it lunges at nobody")


## Whatever its moves do to the others, a guardian shudders and nods, and stays on its feet.
func test_r3_a_guardian_stays_on_its_feet() -> void:
	_fight(_five_of_each())
	_calm()
	var guardian: Combatant = _battle.monsters[0]
	guardian.def_id = &"slime_king"
	guardian.fury = Content.monster(&"slime_king").fury
	_world.cast.remove(guardian.id)
	_world.guardians.note(_sim)
	for ability: StringName in _four:
		_stand_apart(ability)
		_battle.monsters[0].max_health *= 3  # the strongest, whom the lamb trips up
		_battle.monsters[0].health = _battle.monsters[0].max_health
		var from: int = _cast(ability).tick
		var sprite: CharacterSprite = _world.character(guardian.id)
		var off: float = 0.0
		var over: float = 0.0
		var flat: float = 1.0
		while _sim.tick < from + 60:
			_play_frames()
			off = maxf(off, _off_its_place(guardian.id).length())
			over = maxf(over, _turned(guardian.id))
			flat = minf(flat, sprite.loans.squeezed.y)
		if ability != FLEECE:
			assert_gt(off + over + 1.0 - flat, 0.05, "%s: it shows on it" % ability)
		assert_lt(off, SHUDDERS, "%s: it shudders" % ability)
		assert_lt(over, NODS, "%s: and stays on its feet" % ability)
		assert_gt(flat, FLAT, "%s: as big as it is" % ability)


# --- R4 ------------------------------------------------------------------------


## Cut short in any way, at any moment of a move, it has all its parts and its lamb again at once.
## What it has sent out still lands and is seen there, and a step or a strike of its own ends
## nothing of it.
func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in _four:
		_fight(_five_of_each())
		await _check_what_is_out_still_lands(ability)
		_check_the_rest_goes_along(ability)
		await _check_it_walks_on(ability)
		_fight(_five_of_each())
		_check_it_lets_go(ability, MOMENTS[ability], COUNT if ability == FLEECE else FLEECE)


## What [param ability] still lands after the Shepherd is stunned or has fallen is seen.
func _check_what_is_out_still_lands(ability: StringName) -> void:
	for falls: bool in [false, true]:
		_play_a_move(ability, 0)
		if falls:
			_strike(_battle.monsters[0], _fighter(), ENDLESS)
			_play_tick()
		else:
			_stunned()
		await _check_what_lands_is_seen("%s, %s" % [ability, "fallen" if falls else "stunned"])
		_let_it_be()


## In the middle of [param ability] the fight walks the Shepherd a step and has it strike: the move
## goes on, and so does the lamb if that is out.
func _check_the_rest_goes_along(ability: StringName) -> void:
	_play_a_move(ability, 2)
	var is_out: bool = _world.character(_user).companion.taken
	assert_eq(is_out, ability == MILK, "%s: (the lamb is out)" % ability)
	_fighter().x += 0.5
	_fighter().attack_range = LONGEST  # it strikes from where it stands
	_fighter().state = Combatant.State.IDLE
	_fighter().ready_tick = _battle.tick
	_heard.clear()
	for later: int in 8:
		_play_tick()
		var what: String = "%s, a step and a strike, %d" % [ability, later]
		assert_eq(_acts_of(GOES_ON[ability]).size(), 1, "%s: it goes on" % what)
		if ability == MILK:
			assert_true(_lamb().visible, "%s: and the lamb trots on" % what)
	var strikes := func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.ATTACK_STARTED
	assert_true(_heard.any(strikes), "%s: (it strikes)" % ability)
	_let_it_be()


## The fight is won in the middle of [param ability], the party walks on, and soon nothing of it is
## left where the enemies stood.
func _check_it_walks_on(ability: StringName) -> void:
	_play_a_move(ability, MOMENTS[ability][1] as int)
	for hero: Combatant in _battle.heroes:
		hero.health = hero.max_health
	_fell_all()
	var stood: float = _feet_of(_user).x
	for later: int in GONE_BY:
		_play_tick()
	assert_gt(absf(_feet_of(_user).x - stood), 16.0, "%s: (the party walks on)" % ability)
	await _check_nothing_is_left(String(ability))


# --- R6 ------------------------------------------------------------------------


func test_r6_its_moment_in_the_showcase_shows_all_four() -> void:
	var showcase: Showcase = (load(SHOWCASE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var moment := StringName("shepherd" + Showcase.CLASS_MOMENT)
	showcase.skip_to(moment)
	while showcase.moment() == moment:
		showcase.advance(STEP)
	assert_has(showcase.evidence, moment, "each of its four was used")


# --- R7 ------------------------------------------------------------------------


## What its moves paint with was made as the game began, and what they ask of anybody's sheet was
## read as the fight began: none of the four makes or reads any in it.
func test_r7_a_move_makes_no_picture_and_reads_no_sheet() -> void:
	var kept := KeptReaches.new()
	for cache: Dictionary in [SpriteBounds._reaches, SpriteBounds._bodies, SpriteBounds._regions]:
		cache.clear()
	_fight(_five_of_each())
	while not _world.cast.reach_due.is_empty():
		_frame(0)  # the world measures whoever comes, long before the fight
	var sheets: Dictionary[String, bool] = {}
	for fighter: Combatant in _battle.fighters():
		sheets[_world.character(fighter.id).look.sheet_path] = true
	var known: Array[int] = _made_and_read(sheets)
	assert_does_not_have(known, 0, "(there are some of each)")
	for ability: StringName in _four:
		_stand_apart(ability)
		var used: int = _cast(ability).tick
		while _sim.tick < used + ALL_LANDED:
			_play_tick()
			await get_tree().process_frame
		assert_eq(_made_and_read(sheets), known, String(ability))
	kept.give_back()


## How many pictures there are, bodies measured, and parts of [param sheets] read for their pixels.
func _made_and_read(sheets: Dictionary[String, bool]) -> Array[int]:
	var parts: int = 0
	for part: String in SpriteBounds._regions:
		parts += 1 if sheets.has(part.get_slice(" ", 0)) else 0
	return [ShepherdStamp.made, SpriteBounds._bodies.size(), parts]
