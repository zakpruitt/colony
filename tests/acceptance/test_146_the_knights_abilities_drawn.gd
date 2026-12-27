extends DrawnAbilitiesFixture
## Acceptance tests for specs/146-the-knights-abilities-drawn/spec.md, one per requirement (R1, and
## that a landing which reached no one draws nothing, are test_380_every_drawer's for every class).
##
## The Knight's uses and landings are told by hand, a landing with the blow or status that follows
## it in its tick as the simulation tells it, and frames shown with no tick stepped unless a test
## says so. Where a test reads what an act draws, it first ends the sparks flying.

const SEED: int = 143
const SKYFALL: StringName = &"skyfall"
const GUARD: StringName = &"ember_guard"
const WHIRL: StringName = &"whirl_of_coals"
## Another class's action (the Witch Doctor's drawer draws it), used by the knight for a test.
const UNDRAWN: StringName = &"big_juju"
## Whirl of Coals' own effects: its spins, and the heavy blow they end with.
const SPIN: int = 0
const HEAVY: int = 1


func before_all() -> void:
	_of_class(&"knight", SEED)


func before_each() -> void:
	_fight()


func _drawer() -> KnightDrawer:
	return super() as KnightDrawer


## Whirl of Coals' effect [param index] lands about the Knight, on every fighter of [param reached].
func _whirl_lands(index: int, reached: Array[int]) -> void:
	_land_on(_landing_of(WHIRL, index, _fighter().x), reached)


# --- R2 ------------------------------------------------------------------------


func test_r2_skyfall() -> void:
	_hear([_by_hero(SimEvent.Kind.ABILITY_STARTED, SKYFALL)])
	_hold_for(0.3)
	assert_gt(_drawer().sparks(), 0, "embers rise in the wind-up")
	_no_sparks()
	var rising: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(rising.size(), 0, "(the embers are its only look then)")
	var use_tick: int = _sim.tick
	_use(SKYFALL, -2, [_foe_ids()[0]])
	var columns: ClassDrawer.Act = _sole(&"landing")
	var wave: ClassDrawer.Act = columns  # the landing's one act draws its wave, columns and shards
	var crack: ClassDrawer.Act = _sole(&"crack")
	assert_eq(_acts_of(&"rise").size(), 0, "the wind-up's embers end at the use")
	assert_eq(_drawer().acts().size(), 2, "(one act for the landing, one for the crack)")
	if columns == null or crack == null:
		return
	var landing: float = _feet_of(_foe_ids()[0]).x
	assert_almost_eq(columns.at.x, landing, 1.0, "the columns stand where it lands")
	assert_almost_eq(wave.reach, 1.5 * World.TILE, 0.01, "the wave runs to the held radius")
	assert_eq(crack.at.y, _floor_y(), "the crack lies on the room's floor")
	assert_almost_eq(crack.reach, 1.5 * World.TILE, 0.01, "across the radius")
	assert_eq(crack.end_tick, use_tick + Combatant.seconds_to_ticks(3.0), "for 3 s")
	# The columns, read every 0.05 s: when each is first seen, and how tall it stands. The crown
	# stands among them at first: only what is drawn outside it is theirs.
	var first_seen: Array[int] = []
	var tallest: Array[float] = []
	for index: int in KnightSkyfall.COLUMNS:
		first_seen.append(-1)
		tallest.append(0.0)
	var base: float = _floor_y() - 1.0
	var tips: int = 0
	var shards: int = 0
	for sample: int in 16:
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var crown: Array[Rect2i] = KnightSkyfall.tongues(columns)
		for place: Vector2i in drawn:
			if crown.any(func(box: Rect2i) -> bool: return box.has_point(place)):
				continue
			if drawn[place] == Deepglow.colour(&"fill"):
				shards += 1
			if place.y >= _floor_row() - 2 or drawn[place] == Deepglow.colour(&"fill"):
				continue
			var index: int = _nearest_column(columns, place.x)
			if first_seen[index] < 0:
				first_seen[index] = sample
			tallest[index] = maxf(tallest[index], base - place.y + 1.0)
		if sample == 7:
			tips = _wave_tips(drawn, wave)
		_hold_for(0.05)
	assert_gt(tips, 1, "the wave's tips are at its radius as it ends, both ways")
	assert_gt(shards, 0, "black shards are thrown up")
	var centre: int = -KnightSkyfall.COLUMN_FIRST
	for index: int in KnightSkyfall.COLUMNS:
		assert_gte(first_seen[index], 0, "column %d stood up" % index)
		var inner: int = index + (1 if index < centre else -1)
		if index == centre:
			continue
		assert_gte(first_seen[index], first_seen[inner], "column %d after the one inside" % index)
		assert_lte(tallest[index], tallest[inner] + 1.0, "and no taller")
	var outer: int = KnightSkyfall.COLUMNS - 1
	assert_gt(first_seen[outer], first_seen[centre], "the outermost later than the nearest")
	assert_gt(tallest[centre], tallest[outer] + 4.0, "and shorter")
	assert_between(tallest[centre], 16.0, 27.0, "the nearest stands up to 26 tall")
	_hold_for(0.3)
	assert_eq(_acts_of(&"landing").size(), 0, "the columns are gone by 1 s")
	assert_true(_drawer().acts().has(crack), "the crack is still there")
	_play_to(crack.end_tick)
	assert_false(_drawer().acts().has(crack), "and gone after 3 s")
	_hold([&"crater"])
	_use(SKYFALL, -2, [_foe_ids()[0]])
	var wider: ClassDrawer.Act = _sole(&"landing")
	if wider != null:
		assert_almost_eq(wider.reach, 2.0 * World.TILE, 0.01, "further with Crater")


## Which column of [param columns] stands nearest pixel column [param x].
func _nearest_column(columns: ClassDrawer.Act, x: int) -> int:
	var best: int = 0
	for index: int in KnightSkyfall.COLUMNS:
		var gap: float = absf(KnightSkyfall.column_x(columns, index) - x)
		if gap < absf(KnightSkyfall.column_x(columns, best) - x):
			best = index
	return best


## How many sides of [param wave] show its tip (the class colour, on the floor's row) within
## three pixels of its reach, and none beyond.
func _wave_tips(drawn: Dictionary[Vector2i, Color], wave: ClassDrawer.Act) -> int:
	var row: int = roundi(wave.at.y) - 1
	var sides: Dictionary[int, bool] = {}
	for place: Vector2i in drawn:
		if place.y != row or drawn[place] != _tone().colour:
			continue
		var gap: float = absf(place.x - wave.at.x)
		assert_lte(gap, wave.reach + 1.0, "no wave beyond its radius")
		if gap >= wave.reach - 3.0:
			sides[signi(place.x - roundi(wave.at.x))] = true
	return sides.size()


# --- R3 ------------------------------------------------------------------------


func test_r3_skyfalls_columns_again_and_shockwave() -> void:
	_use(SKYFALL, -2, [_foe_ids()[0]])
	_hold_for(1.5)
	_no_sparks()
	var plain: ClassDrawer.Act = _sole(&"crack")
	var cooled: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(
		_lit(cooled, EVERYWHERE, [_tone().hot]), 0, "a plain crack's specks have cooled by 1.5 s"
	)
	_hold([&"flame_columns"])
	var use_tick: int = _sim.tick
	_use(SKYFALL, -2, [_foe_ids()[0]])
	var crack: ClassDrawer.Act = _sole(&"crack")
	if crack == null or plain == null:
		return
	var patch: AbilityEffect = _added_effect(SKYFALL, &"flame_columns")
	var last: int = _tick_of(patch, use_tick, patch.repeats - 1)
	assert_gte(crack.end_tick, last, "the crack lasts the patch's ticks")
	var landings: int = 0
	for i: int in patch.repeats:
		_hold_for(0.4)
		var before: int = _acts_of(&"columns").size()
		_land(SKYFALL, &"flame_columns")
		var now: Array[ClassDrawer.Act] = _acts_of(&"columns")
		if now.size() > before:
			landings += 1
			var newest: ClassDrawer.Act = now[now.size() - 1]
			assert_almost_eq(newest.reach, patch.radius * World.TILE, 0.01, "across its radius")
	assert_eq(landings, patch.repeats, "columns begin again at each of the patch's landings")
	_hold_for(0.8)
	_no_sparks()
	var hot: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(hot, EVERYWHERE, [_tone().hot]), 0, "its specks are hot while the patch lasts")
	_play_to(last - 1)
	assert_true(_drawer().acts().has(crack), "the crack lasts the patch")
	_hold([&"heavy_landing", &"shockwave"])
	_use(SKYFALL, -2, [_foe_ids()[0]])
	var tall: KnightDrawer.Look = _sole(&"landing") as KnightDrawer.Look
	if tall != null:
		var shock: AbilityEffect = _added_effect(SKYFALL, &"shockwave")
		assert_almost_eq(tall.shock, shock.radius * World.TILE, 0.01, "a second wave to its radius")
		_hold_for(0.2)
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var row: int = _floor_row() - 2
		var high: int = 0
		for place: Vector2i in drawn:
			if place.y == row and absf(place.x - tall.at.x) > 1.5 * World.TILE + 2.0:
				high += 1
		assert_gt(high, 0, "two pixels tall, beyond the first wave")


# --- R4 ------------------------------------------------------------------------


func test_r4_ember_guard() -> void:
	var knight: CharacterSprite = _world.character(_user)
	var use_tick: int = _sim.tick
	_use(GUARD, _user)
	var wall: ClassDrawer.Act = _sole(&"wall")
	if wall == null:
		return
	var toward: float = _toward_foes()
	assert_eq(wall.facing, toward, "facing the enemy")
	assert_gt((wall.at.x - knight.position.x) * toward, 0.0, "in front of the Knight")
	assert_almost_eq(wall.life, 1.5, 0.001, "standing 1.5 s")
	assert_eq(wall.end_tick, use_tick + Combatant.seconds_to_ticks(1.5), "ticks apart too")
	_hold_for(1.0)
	assert_gt(_drawer().sparks(), 0, "embers rise off it")
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(drawn.size(), 40, "it is drawn")
	var top: int = _floor_row()
	var ahead: int = 0
	for place: Vector2i in drawn:
		assert_lte(Vector2(place).distance_to(wall.at), 19.0, "within 19 of its centre")
		assert_lt(place.y, _floor_row(), "none below the floor")
		top = mini(top, place.y)
		if (place.x - wall.at.x) * toward > 15.0:
			ahead += 1
	assert_lt(top, wall.at.y - 15.0, "up over the Knight")
	assert_gt(ahead, 5, "round to the floor ahead")
	assert_gt(_lit(drawn, EVERYWHERE, [_tone().hot]), 0, "glints run along it")
	var cool: int = _lit(drawn, EVERYWHERE, [_tone().hot])
	var sparks: int = _drawer().sparks()
	_use(GUARD, _user, _foe_ids().slice(0, 2))
	var walls: Array[ClassDrawer.Act] = _acts_of(&"wall")
	assert_eq(walls.size(), 2, "(both uses' walls; one act each, flare and ring and all)")
	if walls.size() != 2:
		return
	var older: KnightDrawer.Look = walls[0] as KnightDrawer.Look
	var newest: KnightDrawer.Look = walls[1] as KnightDrawer.Look
	wall = newest  # the second use's, which the blows are credited to
	assert_lt(older.flared, 0.0, "(the first use's wall does not flare)")
	assert_gte(newest.flared, 0.0, "the blow flares the wall")
	_hear([_by_hero(SimEvent.Kind.HIT, GUARD, _foe_ids()[2])])
	assert_eq(_drawer().acts().size(), 2, "once for all it struck")
	var face := Vector2(wall.at.x + toward * 19.0, wall.at.y)
	assert_gte(_drawer().sparks() - sparks, KnightGuard.FACE_SPARKS, "sparks fly from its face")
	_no_sparks()
	_frame(0)
	var flared: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(flared, EVERYWHERE, [_tone().hot]), cool + 20, "the wall is hot")
	var widest: float = 0.0
	var nearest: float = INF
	var ring: int = 0
	for place: Vector2i in flared:
		var distance: float = Vector2(place).distance_to(wall.at)
		if flared[place] == _tone().hot:
			widest = maxf(widest, distance)
			var first: float = Vector2(place).distance_to(older.at)
			if first < 16.5 or first > 19.5:  # not the first wall's glints
				nearest = minf(nearest, distance)
		elif distance > 21.5:
			ring += 1
			assert_lt(Vector2(place).distance_to(face), 19.0, "(the ring is about its face)")
	assert_between(widest, 20.0, 21.5, "its outer edge 2 further out")
	assert_gte(nearest, 16.0, "its inner edge where it was")
	assert_gt(ring, 4, "a ring opens at its face")
	_hold_for(0.3)
	_no_sparks()
	var after: Dictionary[Vector2i, Color] = await _snap()
	assert_lt(
		_lit(after, EVERYWHERE, [_tone().hot]),
		_lit(flared, EVERYWHERE, [_tone().hot]) - 20,
		"for 0.25 s"
	)
	_play_to(wall.end_tick)
	assert_false(_drawer().acts().has(wall), "the wall is gone after 1.5 s")


# --- R5 ------------------------------------------------------------------------


func test_r5_ember_guards_bash_shared_wall_and_coals() -> void:
	_hold([&"bash_back"])
	_use(GUARD, _user)
	var sheet: KnightDrawer.Look = _sole(&"wall") as KnightDrawer.Look
	var push: AbilityEffect = _added_effect(GUARD, &"bash_back")
	if sheet != null:
		assert_almost_eq(sheet.sheet, push.radius * World.TILE, 0.01, "to its radius")
		assert_almost_eq(KnightGuard.SHEET_LIFE, 0.3, 0.001, "in 0.3 s")
		_hold_for(0.27)
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var furthest: float = 0.0
		for place: Vector2i in drawn:
			furthest = maxf(furthest, Vector2(place).distance_to(sheet.at))
		assert_between(furthest, sheet.sheet - 2.0, sheet.sheet + 0.5, "the sheet sweeps out")
		_hold_for(0.1)
		_no_sparks()
		var gone: Dictionary[Vector2i, Color] = await _snap()
		for place: Vector2i in gone:
			assert_lte(Vector2(place).distance_to(sheet.at), 19.5, "and is gone after 0.3 s")
	var standing: Array[int] = _ally_ids()
	standing.erase(_user)
	var dead: Combatant = _battle.combatant(standing.pop_front() as int)
	dead.health = 0
	_hold([&"banked_coals", &"shared_wall"])
	var use_tick: int = _sim.tick
	_use(GUARD, _user)
	var shielded: Array[int] = []
	var shared: KnightDrawer.Look = _sole(&"wall") as KnightDrawer.Look
	if shared == null:
		return
	assert_eq(shared.end_tick, use_tick + Combatant.seconds_to_ticks(1.5), "the same 1.5 s")
	assert_almost_eq(KnightGuard.SHARED_SIZE, 0.6, 0.001, "three fifths the size")
	for i: int in shared.allies.size():
		shielded.append(shared.allies[i])
		var ally: CharacterSprite = _world.character(shared.allies[i])
		var toward: float = _toward_foes(shared.allies[i])
		assert_gt((shared.ally_at[i].x - ally.position.x) * toward, 0.0, "before the ally")
		assert_eq(shared.ally_facing[i], toward, "facing its nearest enemy")
	shielded.sort()
	standing.sort()
	assert_eq(shielded, standing, "one before each living ally")
	assert_false(shielded.has(dead.id), "none before a dead one")
	dead.health = dead.max_health
	var coals: ClassDrawer.Act = _sole(&"coals")
	var mending: AbilityEffect = _added_effect(GUARD, &"banked_coals")
	if coals == null:
		return
	assert_eq(coals.end_tick, use_tick + Combatant.seconds_to_ticks(mending.seconds), "its time")
	_play_to(use_tick + Combatant.seconds_to_ticks(2.0))
	assert_eq(_acts_of(&"wall").size(), 0, "(the walls are gone)")
	_no_sparks()
	_hold_for(2.0)
	assert_gt(_drawer().sparks(), 0, "embers drift up from the Knight while the mending lasts")
	var knight: Vector2 = _feet_of(_user)
	_no_sparks()
	_hold_for(0.5)
	var near: Dictionary[Vector2i, Color] = await _snap()
	for place: Vector2i in near:
		assert_lt(absf(place.x - knight.x), 12.0, "from the Knight itself")
	_play_to(coals.end_tick)
	assert_false(_drawer().acts().has(coals), "they stop when it ends")
	_no_sparks()
	_hold_for(1.0)
	assert_eq(_drawer().sparks(), 0, "none after")


# --- R6 ------------------------------------------------------------------------


func test_r6_whirl_of_coals() -> void:
	var knight: CharacterSprite = _world.character(_user)
	var spin: AbilityEffect = Content.ability(WHIRL).effects[SPIN]
	var use_tick: int = _sim.tick
	_use(WHIRL)
	var ring: ClassDrawer.Act = _sole(&"ring")
	if ring == null:
		return
	var last: int = _tick_of(spin, use_tick, spin.repeats - 1)
	assert_eq(ring.end_tick, last, "turning until the last spin's tick")
	_hold_for(0.1)
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var centre := Vector2(roundf(knight.position.x), _floor_y() - KnightWhirl.RING_ABOVE)
	var outer: int = 0
	var ellipse: int = 0
	for place: Vector2i in drawn:
		var distance: float = Vector2(place).distance_to(centre)
		if place.y >= _floor_row() - 4:
			ellipse += 1
		elif distance > 13.0:
			outer += 1
			assert_between(distance, 16.5, 20.5, "its outer pixels 17 to 20 from the Knight")
	assert_gt(outer, 30, "an outer crescent")
	assert_gt(ellipse, 10, "an ellipse on the floor under it")
	_hold_for(0.06)
	_no_sparks()
	var later: Dictionary[Vector2i, Color] = await _snap()
	assert_ne(later.keys(), drawn.keys(), "it turns")
	var two: Array[int] = _foe_ids().slice(0, 2)
	for i: int in spin.repeats:
		_no_sparks()
		_whirl_lands(SPIN, two)
		assert_gte(_drawer().sparks(), 2 * KnightWhirl.SPIN_SPARKS, "a few sparks from each struck")
		_play_into(_sim.tick + 1)  # one burst a fighter a tick
	_no_sparks()
	_whirl_lands(HEAVY, two)
	var heavy: int = _drawer().sparks()
	assert_gte(heavy, 2 * KnightWhirl.HEAVY_SPARKS, "fourteen from each at the heavy blow")
	assert_lt(heavy, 3 * KnightWhirl.HEAVY_SPARKS, "(and no more)")
	var wave: ClassDrawer.Act = _sole(&"wave")
	if wave != null:
		assert_almost_eq(wave.reach, 2.0 * World.TILE, 0.01, "a wave out to the radius")
		_hold_for(0.35)
		_no_sparks()
		assert_gt(_wave_tips(await _snap(), wave), 1, "reaching it both ways")
	_play_to(ring.end_tick - 1)
	assert_true(_drawer().acts().has(ring), "the ring turns until the last spin")
	_play_into(ring.end_tick)
	assert_false(_drawer().acts().has(ring), "and is gone once it has landed")


# --- R7 ------------------------------------------------------------------------


func test_r7_whirls_augments() -> void:
	_hold(_every_node(_class))
	var use_tick: int = _sim.tick
	_use(WHIRL)
	var ring: ClassDrawer.Act = _sole(&"ring")
	var more: AbilityEffect = _added_effect(WHIRL, &"second_wind")
	var heavy: AbilityEffect = Content.ability(WHIRL).effects[HEAVY]
	assert_eq(_acts_of(&"coals").size(), 1, "Bloodheat shows as Banked Coals does")
	if ring == null:
		return
	var last: int = _tick_of(more, use_tick, more.repeats - 1)
	assert_eq(ring.end_tick, last, "the ring ends at Second Wind's last spin")
	var two: Array[int] = _foe_ids().slice(0, 2)
	var here: float = _fighter().x
	_no_sparks()
	var told: Array[SimEvent] = _reaching(_landing_of(WHIRL, HEAVY, here), two[0])
	told.append_array(_reaching(_landing(WHIRL, &"wave", here), two[0]))
	told.append(_by_hero(SimEvent.Kind.HIT, &"", two[1], 5))
	_hear(told)
	var both: int = _drawer().sparks()
	assert_gte(both, 2 * KnightWhirl.HEAVY_SPARKS, "fourteen from each struck")
	assert_lt(both, 3 * KnightWhirl.HEAVY_SPARKS, "one burst from one struck by both")
	assert_eq(_acts_of(&"wave").size(), 0, "Wave's heavy blow throws no narrow wave")
	var wide: ClassDrawer.Act = _sole(&"wave_tall")
	if wide != null:
		assert_almost_eq(wide.reach, 3.5 * World.TILE, 0.01, "Wave's wave is wider")
	_land(WHIRL, &"ring_of_fire")
	var burn: ClassDrawer.Act = _sole(&"burn")
	if burn != null:
		assert_almost_eq(burn.life, 2.0, 0.001, "Ring of Fire leaves the ellipse 2 s")
		assert_almost_eq(burn.reach, 3.5 * World.TILE, 0.01, "out to its radius")
		_hold_for(0.5)
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var far: int = 0
		for place: Vector2i in drawn:
			if absf(place.x - burn.at.x) > 2.5 * World.TILE and place.y >= roundi(burn.at.y) - 2:
				far += 1
		assert_gt(far, 10, "burning beyond the ring")
	_play_to(_tick_of(heavy, use_tick) + 1)
	assert_true(_drawer().acts().has(ring), "still turning after the heavy blow")
	_land(WHIRL, &"second_wind")
	_land(WHIRL, &"last_ember")
	assert_eq(_acts_of(&"wave_hot").size(), 1, "Last Ember adds a hot wave")
	_play_into(_sim.tick + 1)
	_no_sparks()
	var strike: SimEvent = _by_hero(SimEvent.Kind.ATTACK_STARTED, &"", two[1], 1)
	strike.tick -= 1  # it lands now
	_hear([strike])
	_whirl_lands(SPIN, two)
	var spun: int = _drawer().sparks()
	assert_gte(spun, KnightWhirl.SPIN_SPARKS, "sparks from the one the spin struck")
	assert_lt(spun, 2 * KnightWhirl.SPIN_SPARKS, "none from a strike's blow")
	_play_into(_sim.tick + 1)
	_no_sparks()
	told = _reaching(_landing_of(WHIRL, SPIN, here), two[0])
	told.append(_by_hero(SimEvent.Kind.ABILITY_USED, UNDRAWN))
	told.append(_by_hero(SimEvent.Kind.HIT, &"", two[1], 5))
	_hear(told)
	spun = _drawer().sparks()
	assert_gte(spun, KnightWhirl.SPIN_SPARKS, "(again from the one the spin struck)")
	assert_lt(spun, 2 * KnightWhirl.SPIN_SPARKS, "and none from another action's")
	_play_into(ring.end_tick)
	assert_false(_drawer().acts().has(ring), "and ends at its own last spin")


# --- R8 ------------------------------------------------------------------------


func test_r8_what_waits_ends_with_the_fight() -> void:
	_hold([&"flame_columns"])
	_use(SKYFALL, -2, [_foe_ids()[0]])
	_use(GUARD, _user)
	_use(WHIRL)
	var wall: ClassDrawer.Act = _sole(&"wall")
	var ring: ClassDrawer.Act = _sole(&"ring")
	var crack: ClassDrawer.Act = _sole(&"crack")
	var wave: ClassDrawer.Act = _sole(&"landing")
	_land(SKYFALL, &"flame_columns")
	var columns: ClassDrawer.Act = _sole(&"columns")
	_hear_the_end()
	for waiting: ClassDrawer.Act in [wall, ring, crack]:
		assert_false(_drawer().acts().has(waiting), "%s ends with the fight" % waiting.look)
	for begun: ClassDrawer.Act in [wave, columns]:
		assert_true(_drawer().acts().has(begun), "%s already begun plays out" % begun.look)


## The heavy blow of Whirl of Coals kills the last monster: its wave is drawn, and plays out past
## the fight's end.
func test_r8_the_landing_that_ends_the_fight_is_drawn() -> void:
	var used: SimEvent = _cast(WHIRL)
	_play_to(_tick_of(Content.ability(WHIRL).effects[HEAVY], used.tick) - 1)
	assert_eq(_acts_of(&"wave").size(), 0, "no wave yet")
	_last_left(used.target_id)
	_play_into(_sim.tick + 1)
	assert_null(_battle, "the heavy blow ended the fight")
	var wave: ClassDrawer.Act = _sole(&"wave")
	_hold_for(0.2)
	assert_true(_drawer().acts().has(wave), "its wave playing out past the fight's end")
