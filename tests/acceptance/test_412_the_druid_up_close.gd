extends DruidFixture
## Acceptance tests for specs/412-the-druid/spec.md, R3, R4 and R8: what the walk through its four
## moves (test_412_the_druid) goes past. Where each stands in a fight that has just begun, and what
## a monster draws on itself as a look has its figure pressed flat.

## The ticks after its use in which an oak heals, and how many of the four it is to be over then.
const HEALS: Array[int] = [8, 18, 28, 38]
const MOST_OF_THEM: int = 3
## How high over the floor the leaves of an oak begin, at the lowest, and end; and how many pixels
## of them are over one who stands under its crown: there are three times as many over its middle.
const LEAVES := Vector2i(30, 80)
const ENOUGH: int = 150
## How far a seed or a nut comes in one frame at most, also while it turns.
const A_FRAMES_WAY: int = 24
## How flat a monster is pressed, and how else a look has one drawn that hangs from a thread:
## smaller, and pulled at.
const PRESSED := Vector2(1.4, 0.3)
const NOT_FLAT: Array[Vector2] = [Vector2(0.8, 0.8), Vector2(0.9, 1.15), Vector2(1.18, 0.78)]
## How high over a spider the ceiling is that its thread hangs from.
const CEILING: float = 70.0

# --- Where it stands ------------------------------------------------------------


## As a fight begins the figures run in behind the places it has given them, and from those the
## party walks on to the enemies. An oak planted at once stands in the room, no leaf of it over the
## rock, and with each of its heals the crown is over most of the party; with its first two where
## the enemies wait at the far wall and the party is on its way all the while.
func test_r3_an_oak_planted_as_a_fight_begins_is_over_the_party() -> void:
	_fight()
	for fight: int in 3:
		_walk_into_the_next()
		var behind: float = absf(_feet_of(_user).x - _fighter().x * World.TILE)
		assert_gt(behind, 1.5 * World.TILE, "(the Druid's figure is on its way in)")
		if fight == 2:
			_wait_at_the_far_wall()
		var from: int = _cast(OAK).tick
		var floors: Vector2i = _sim.expedition.chamber().floor_columns() * World.TILE
		for heal: int in HEALS.slice(0, 2) if fight == 2 else HEALS:
			_play_into(from + heal)
			var drawn: Dictionary[Vector2i, Color] = await _snap()
			var under: int = 0
			for id: int in _ally_ids():
				under += 1 if _lit(drawn, _leaves_over(id)) > ENOUGH else 0
			assert_gte(under, MOST_OF_THEM, "%d: of the party under its crown" % heal)
			var out: int = 0
			for place: Vector2i in drawn:
				var inside: bool = place.x >= floors.x and place.x < floors.y + int(World.TILE)
				out += 1 if not inside and place.y < _floor_row() - LEAVES.x else 0
			assert_eq(out, 0, "%d: pixels of it over the rock" % heal)


## As a fight begins the Druid stands at the edge of the room that the party came in by. The ring
## opens behind it all the same, out in the mouth of the tunnel there, no part of it in the rock,
## and the stag comes out of it from behind the Druid.
func test_r3_a_stag_called_as_a_fight_begins_comes_from_behind() -> void:
	_fight()
	for fight: int in 2:
		_walk_into_the_next()
		_make_wanted(STAG)
		_cast(STAG)
		var druid: int = roundi(_feet_of(_user).x)
		var way: int = roundi(_toward_foes())
		var behind := Rect2i(druid - 40 if way > 0 else druid + 6, _floor_row() - 54, 35, 54)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_lit(drawn, behind), 400, "the ring is behind the Druid")
		assert_lt(_lit(drawn, EVERYWHERE) - _lit(drawn, behind), 10, "all of it")
		var in_rock: int = 0
		for place: Vector2i in drawn:
			in_rock += 0 if _world.labyrinth_view.is_open(place / int(World.TILE)) else 1
		assert_eq(in_rock, 0, "nor in the rock")
		_play_to(_sim.tick + 2)
		var ahead := Rect2i(druid if way > 0 else druid - 60, _floor_row() - 54, 61, 54)
		assert_gt(_lit(await _drawn_behind(), ahead), 200, "the stag comes out past the Druid")


## When the enemy falls that a stag is called for, the ring that is open stays so for the next call
## if that begins at once, and shuts, not all in one frame, if none does.
func test_r3_a_ring_is_left_open_for_the_next_call() -> void:
	_fight()
	for again: bool in [true, false]:
		_stand_apart(STAG)
		var called: SimEvent = _cast(STAG, SimEvent.Kind.ABILITY_STARTED)
		_play_to(called.tick + 4)
		var ring: Rect2i = _ring_of(_sole(&"calling"))
		var whole: int = _lit(await _snap(), ring)
		assert_gt(whole, 400, "(the ring is open)")
		if again:
			_let(STAG)
		var from: int = _heard.size()
		_strike(_battle.heroes[0], _battle.combatant(called.target_id), 3 * ENDLESS)
		var open: Array[int] = []
		for frame: int in 2 * _tick_frames:
			_play_frames()
			open.append(_lit(await _snap(), ring))
		var next: SimEvent = _heard_since(from, STAG, SimEvent.Kind.ABILITY_STARTED)
		assert_eq(next != null, again, "(another call: %s)" % again)
		if again:
			var least: int = open.min()
			assert_gt(least, whole * 9 / 10, "it stays open: %s" % str(open))
			continue
		var shutting: Array[int] = open.filter(
			func(lit: int) -> bool: return lit < whole and lit > 0
		)
		assert_gt(shutting.size(), 3, "it shuts bit by bit: %s" % str(open))
		assert_eq(open[-1], 0, "and is gone")


## Every enemy stands at the end of the room that the party came in farthest from, and stays there.
func _wait_at_the_far_wall() -> void:
	var ends: Vector2i = _sim.expedition.chamber().floor_columns()
	var is_right: bool = _battle.monsters[0].x > _battle.heroes[0].x
	for monster: Combatant in _battle.monsters:
		monster.x = ends.y if is_right else ends.x + 1
		monster.move_speed = 0.0


# --- Whom it is for --------------------------------------------------------------


## A second seed is for whoever needs it most as it lands. It turns on its way to one who is hurt
## meanwhile, and is over the head on which its plant comes up.
func test_r3_a_second_seed_turns_to_whom_it_will_mend() -> void:
	_fight([&"two_seeds"])
	_stand_apart(SEEDLING)
	_play_to(_cast(SEEDLING, SimEvent.Kind.ABILITY_STARTED).tick + 1)
	var hurt: Combatant = _battle.heroes[0]
	var before: Combatant = _battle.heroes[2]
	hurt.health = 100
	await _check_it_turns(-INF, true)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(drawn, _head_of(hurt.id), [Color.WHITE]), 0, "it is over the one just hurt")
	assert_eq(_lit(drawn, _head_of(before.id)), 0, "and not over whom it was for")
	_play_to(_cast(SEEDLING).tick + 5)
	for hero: Combatant in [hurt, before]:
		var there: bool = _lit(await _snap(), _over_head(hero.id)) > 0
		assert_eq(there, hero == hurt, "a plant on %s" % _name_of(hero.id))


## A nut is for the enemy that is nearest as it lands, and turns to that one in the air.
func test_r3_a_nut_turns_to_the_one_it_will_strike() -> void:
	_fight([&"squirrel"])
	_stand_apart(OAK, OFF_THE_OAK)
	var lands: int = _cast(OAK).tick + 12
	_play_to(lands - 2)
	var first: Combatant = _battle.monsters[0]
	var next: Combatant = _battle.monsters[1]
	first.x = _battle.monsters[2].x + 2.0
	_world.character(first.id).position.x = first.x * World.TILE
	await _check_it_turns(_feet_of(_battle.heroes[0].id).x + 16.0, false)
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	assert_gt(_bright(drawn, _about(next.id, 7)), 3, "it is at the one that is nearest now")
	assert_eq(_bright(drawn, _about(first.id, 7)), 0, "and not at whom it left the hand for")


## What flies past [param from], the hindmost of it with [param hindmost], is a little further on in
## each frame of the next tick: it turns, and is not all at once on another way.
func _check_it_turns(from: float, hindmost: bool) -> void:
	var was: Vector2i = await _white_past(from)
	for frame: int in _tick_frames:
		_play_frames()
		var now: Vector2i = await _white_past(from)
		var step: int = now.x - was.x if hindmost else now.y - was.y
		assert_between(step, 1, A_FRAMES_WAY, "frame %d: it turns" % frame)
		was = now


# --- What becomes of it ----------------------------------------------------------


## Once the shield that the bark was is used up, its last layer stays as it is, whatever another
## shield on that ally takes: a leaf of the oak's is one.
func test_r3_used_up_bark_does_not_grow_back() -> void:
	_fight()
	_stand_apart(BARKSKIN)
	var ally: Combatant = _battle.heroes[1]
	var from: int = _cast(BARKSKIN).tick
	_play_to(from + 8)
	var shield: float = ally.statuses[AbilityEffect.Status.SHIELDED].amount
	_strike(_battle.monsters[0], ally, ceili(shield) + 1)
	_play_to(from + 20)
	var coat: Rect2i = _about(ally.id, 18)
	var left: int = _lit(await _snap(), coat)
	assert_gt(left, 20, "(a thin layer is left)")
	for blow: int in 4:
		_shielded(ally, 50)
		_strike(_battle.monsters[0], ally, 10)
		_play_to(from + 21 + blow)
		assert_eq(_lit(await _snap(), coat), left, "blow %d takes and adds nothing" % blow)


# --- R8 ------------------------------------------------------------------------


## A monster that a look has pressed flat is flat whole, from that frame on: what its own script
## draws on it goes with its figure, a skeleton's rags as an imp's flame. Once nobody asks for that
## any more each is as it was.
func test_r8_flat_whole() -> void:
	for id: StringName in Content.monster_ids():
		var sprite: CharacterSprite = _monster_alone(id)
		var stands: float = _highest(await _drawn_on(sprite))
		var stood: Transform2D = sprite.monster.drawn_through
		var tall: float = -SpriteBounds.box_of(sprite).position.y
		sprite.loans.squeeze(PRESSED)
		await wait_process_frames(2)
		assert_ne(sprite.monster.drawn_through, stood, "%s: it is drawn again at once" % id)
		var lies: float = _highest(await _drawn_on(sprite))
		var top: float = sprite.monster.hover() + tall * PRESSED.y
		assert_lte(lies, top + 1.0, "%s: nothing it draws is higher than its figure" % id)
		for frame: int in 2:
			sprite.advance(STEP)
		var after: float = _highest(await _drawn_on(sprite))
		assert_almost_eq(after, stands, 3.0, "%s: it is whole again" % id)


## A spider hangs on by its thread, up to the ceiling, while a look has it smaller or pulls at it.
## It has torn that only once it is pressed flat or thrown over.
func test_r8_a_thread_tears_as_its_spider_is_flat() -> void:
	var sprite: CharacterSprite = _monster_alone(&"spider")
	sprite.monster.body.ceiling = CEILING
	for share: Vector2 in NOT_FLAT:
		sprite.loans.squeeze(share)
		var up_to: float = _highest(await _drawn_on(sprite))
		assert_almost_eq(up_to, CEILING, 2.0, "%s: it hangs from the ceiling" % share)
	var torn: float = CEILING - 20.0
	sprite.loans.squeeze(PRESSED)
	assert_lt(_highest(await _drawn_on(sprite)), torn, "pressed flat it has no thread")
	sprite.loans.squeeze(Vector2.ONE)
	assert_almost_eq(_highest(await _drawn_on(sprite)), CEILING, 2.0, "(it has one again)")
	sprite.loans.move_figure(Vector2.ZERO, PI)
	for at: Vector2 in await _drawn_on(sprite):
		assert_lt(at.length(), torn, "nor has it one as it is thrown")


## Monster [param id] in no world, posed once and moved on by nobody; its clock begins where the
## first sprite's of a process does, whatever other tests made.
func _monster_alone(id: StringName) -> CharacterSprite:
	CharacterSprite._created = 0
	var sprite: CharacterSprite = CharacterSprite.for_monster(id)
	add_child_autofree(sprite)
	sprite.set_process(false)
	sprite.advance(STEP)
	return sprite


## Every pixel that the script of [param sprite] draws, from its feet, in the first frame in which
## it draws something.
func _drawn_on(sprite: CharacterSprite) -> PackedVector2Array:
	var moves: MonsterMoves = sprite.monster.moves
	moves.recording = true
	moves.drawn_at.clear()
	while moves.drawn_at.is_empty():
		sprite.monster.body.t += STEP
		sprite.monster.queue_redraw()
		await wait_process_frames(2)
	return sprite.monster.drawn_through * moves.drawn_at


static func _highest(places: PackedVector2Array) -> float:
	var highest: float = -INF
	for at: Vector2 in places:
		highest = maxf(highest, -at.y)
	return highest


# --- What is drawn --------------------------------------------------------------


## The columns of the first and of the last white pixel over the figures past [param from].
func _white_past(from: float) -> Vector2i:
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	var found := Vector2i(1_000_000, -1_000_000)
	for place: Vector2i in drawn:
		if drawn[place] == Color.WHITE and place.x > from:
			found = Vector2i(mini(found.x, place.x), maxi(found.y, place.x))
	return found


## The box over hero [param id], as wide as a head, that the leaves of an oak are in.
func _leaves_over(id: int) -> Rect2i:
	var left: int = roundi(_feet_of(id).x) - 6
	return Rect2i(left, _floor_row() - LEAVES.y, 13, LEAVES.y - LEAVES.x)
