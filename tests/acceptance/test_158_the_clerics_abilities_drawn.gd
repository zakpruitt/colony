extends DrawnAbilitiesFixture
## Acceptance tests for specs/158-the-clerics-abilities-drawn/spec.md, one per requirement (R1 is
## every drawer's, in test_380_every_drawer; R11 was the lane's measurement, R12 Zak's reading of
## the pages). An ally is hurt first where a heal is wanted.

const SEED: int = 158
const JUDGMENT: StringName = &"judgment"
const MEND: StringName = &"mend"
const CONSECRATE: StringName = &"consecrate"
const SUNBURST: StringName = &"sunburst"
## The share of its health the ally a Mend is wanted for is left with.
const HURT: float = 0.3


func before_all() -> void:
	_of_class(&"cleric", SEED)


func _drawer() -> ClericDrawer:
	return super() as ClericDrawer


# --- Helpers -------------------------------------------------------------------


## The hero standing first in the line (not the Cleric), left with [constant HURT] of its health
## so that Mend is wanted. Returns its id.
func _hurt_one() -> int:
	for fighter: Combatant in _battle.heroes:
		if fighter.id != _user and fighter.is_alive():
			fighter.health = roundi(fighter.max_health * HURT)
			return fighter.id
	return -1


## The highest row of [param drawn] in [param box] of one of [param colours], or a big number.
static func _top_row(drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color]) -> int:
	var top: int = 1_000_000
	for place: Vector2i in drawn:
		if box.has_point(place) and colours.has(drawn[place]):
			top = mini(top, place.y)
	return top


## The pixels of [param drawn] in [param box].
static func _within(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> Dictionary[Vector2i, Color]:
	var found: Dictionary[Vector2i, Color] = {}
	for place: Vector2i in drawn:
		if box.has_point(place):
			found[place] = drawn[place]
	return found


func _feet_x(id: int) -> int:
	return roundi(_world.character(id).position.x)


## True if [param strip]'s last flare stands a flame at x [param x] (a fighter's feet).
func _flamed(strip: ClericConsecrate.Strip, x: int) -> bool:
	for i: int in strip.struck_count:
		if roundi(strip.struck_x[i]) == x:
			return true
	return false


func _look_of(id: StringName) -> ClericLook:
	return _drawer()._looks[id]


# --- R2 ------------------------------------------------------------------------


func test_r2_judgment() -> void:
	_fight()
	var started: SimEvent = _cast(JUDGMENT, SimEvent.Kind.ABILITY_STARTED)
	if started == null:
		return
	var windup: int = Combatant.seconds_to_ticks(Content.ability(JUDGMENT).windup)
	_play_to(started.tick + windup - 2)
	var judge: ClassDrawer.Act = _sole(&"judge")
	if judge == null:
		return
	var target: int = judge.target
	var look: ClericJudgment = _look_of(JUDGMENT) as ClericJudgment
	var floor_y: int = _floor_row()
	var x: int = _feet_x(target)
	var winding: Dictionary[Vector2i, Color] = await _snap()
	var outer: Array[Color] = [_tone().colour, _tone().hot]
	var hot: Array[Color] = [_tone().hot]
	var mid: int = floor_y - roundi(ClericJudgment.RING_DOWN)
	assert_gt(_lit(winding, Rect2i(x - 30, floor_y - 9, 61, 10), outer), 12, "rings on the floor")
	var front: int = _lit(winding, Rect2i(x - 30, mid + 1, 61, 4), hot)
	assert_gt(front, _lit(winding, Rect2i(x - 30, mid - 5, 61, 5), hot), "their front edge hot")
	var out_reach: Vector2i = _row_extent(winding, x, mid, outer, 1)
	var inner: int = roundi(out_reach.y * ClericJudgment.INNER)
	var in_ring: int = _lit(winding, Rect2i(x + inner - 2, mid - 1, 4, 3), outer)
	assert_gt(in_ring, 0, "one inside the other")
	var high: float = look.halo_height(judge)
	assert_gt(high, 0.0, "a halo above the target")
	var halo_row: int = floor_y - roundi(high)
	var halo_box := Rect2i(x - 8, halo_row - 2, 17, 5)
	assert_gt(_lit(winding, halo_box, outer), 8, "the halo drawn there, an outline")
	_hold_for(0.05)
	assert_lt(look.halo_height(judge), high, "lower a moment later")
	_play_tick()
	_play_tick()
	var column: ClassDrawer.Act = _sole(&"column")
	if column == null:
		return
	assert_eq(column.target, target, "on the target")
	var stood: Dictionary[Vector2i, Color] = await _snap()
	var head: int = roundi(_drawer().head_of(target).y)
	var core := Rect2i(x, head - 6, 1, floor_y - head + 4)
	var white: Array[Color] = [Color.WHITE]
	assert_gt(_lit(stood, core, white), core.size.y * 0.8, "a column from the floor")
	assert_lte(_top_row(stood, core, white), head - 6, "to above the target")
	var middle: int = roundi(_drawer().middle_of(target).y)
	var any_gilt: Array[Color] = [_tone().colour, _tone().hot, _tone().dim]
	var faded: Array[Color] = [_tone().colour, _tone().dim]
	var wide: Vector2i = _row_extent(stood, x, middle, any_gilt)
	_hold_for(0.25)
	var thinning: Dictionary[Vector2i, Color] = await _snap()
	var thin: Vector2i = _row_extent(thinning, x, middle, any_gilt)
	assert_gte(wide.y, 2, "a column wider than its core")
	assert_lt(thin.y, wide.y, "narrower by 0.4 s")
	var beside := Rect2i(x + 6, floor_y - 40, 20, 38)
	var rise_a: int = _top_row(thinning, beside, faded)
	_hold_for(0.17)
	var gone: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(gone, core, [Color.WHITE]), 0, "and then gone")
	var rise_b: int = _top_row(gone, beside, faded)
	assert_lt(rise_a, floor_y, "rings rise off it")
	assert_lt(rise_b, rise_a, "higher a moment later")


# --- R3 ------------------------------------------------------------------------


func test_r3_judgments_augments() -> void:
	_fight([&"wider_light", &"second_column", &"halo", &"verdict", &"sentence"])
	var used: SimEvent = _cast(JUDGMENT)
	if used == null:
		return
	var column: ClassDrawer.Act = _sole(&"column")
	if column == null:
		return
	var light: ClericJudgment.Light = _drawer().shape_of(column) as ClericJudgment.Light
	var wider: float = _added_effect(JUDGMENT, &"wider_light").radius * World.TILE
	assert_almost_eq(light.reach, wider, 0.5, "Wider Light: rings across the wider radius")
	assert_gt(light.half, roundi(ClericJudgment.COLUMN_HALF), "and a wider column")
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var floor_y: int = _floor_row()
	var x: int = _feet_x(used.target_id)
	var rings: Vector2i = _row_extent(drawn, x, floor_y - 2, [_tone().colour], 3)
	assert_almost_eq(float(rings.y), wider, 2.0, "drawn wider")
	var struck: Array[int] = _named_at(used.tick)
	var beside: int = 0
	var untouched: int = 0
	for id: int in _foe_ids():
		if id == used.target_id:
			continue
		if struck.has(id):
			beside += 1
			assert_has(light.lit, id, "light on %d, struck" % id)
			var at: int = _feet_x(id)
			var box := Rect2i(at, floor_y - 20, 1, 18)
			assert_gt(_lit(drawn, box, [Color.WHITE]), 10, "drawn on %d" % id)
		else:
			untouched += 1
			assert_does_not_have(light.lit, id, "none on %d, out of reach" % id)
	assert_gt(beside, 0, "a second enemy struck")
	assert_gt(untouched, 0, "and one out of reach")
	var halos: ClassDrawer.Act = _sole(&"halos")
	if halos != null:
		var kept: ClericJudgment.Halos = _drawer().shape_of(halos) as ClericJudgment.Halos
		for id: int in _ally_ids():
			assert_has(kept.allies, id, "Halo: a halo over %d" % id)
			var over: Vector2 = _drawer().head_of(id)
			var box := Rect2i(roundi(over.x) - 5, roundi(over.y) - 6, 11, 6)
			assert_gt(_lit(drawn, box), 3, "drawn over %d" % id)
	var due: int = _tick_of(_added_effect(JUDGMENT, &"second_column"), used.tick)
	_play_to(due - 1)
	assert_eq(_acts_of(&"second").size(), 0, "Second Column: nothing before its landing")
	_play_tick()
	var second: ClassDrawer.Act = _sole(&"second")
	if second == null:
		return
	var thin: ClericJudgment.Light = _drawer().shape_of(second) as ClericJudgment.Light
	assert_lt(thin.half, light.half, "a thinner column")
	var later: Dictionary[Vector2i, Color] = await _snap()
	var stand := Rect2i(roundi(second.at.x), floor_y - 30, 1, 28)
	assert_gt(_lit(later, stand, [Color.WHITE]), 20, "standing at its landing")


# --- R4 ------------------------------------------------------------------------


func test_r4_mend() -> void:
	_fight()
	var ally: int = _hurt_one()
	var used: SimEvent = _cast(MEND)
	if used == null:
		return
	assert_eq(used.target_id, ally, "Mend on the hurt ally")
	var mend: ClassDrawer.Act = _sole(&"mend")
	if mend == null:
		return
	var look: ClericMend = _look_of(MEND) as ClericMend
	var feet: Vector2 = _world.character(ally).position
	var first: Vector2 = look.ring_down_at(ally, mend.age)
	var top: float = _drawer().head_of(ally).y
	assert_lt(first.y, top, "the first ring starts over its head")
	assert_eq(first.x, feet.x, "over the ally")
	var start: Dictionary[Vector2i, Color] = await _snap()
	var ring_box := Rect2i(roundi(feet.x) - 12, roundi(first.y) - 3, 25, 7)
	assert_gt(_lit(start, ring_box, [_tone().colour]), 8, "a gold ring drawn")
	var chest: Vector2 = _drawer().middle_of(ally)
	var line := Rect2i(roundi(chest.x) - 6, roundi(chest.y), 13, 1)
	var white: Array[Color] = [Color.WHITE]
	var whole: int = _lit(start, line, white)
	assert_gt(whole, 6, "a bright line across its chest")
	_hold_for(0.15)
	var lower: Vector2 = look.ring_down_at(ally, mend.age)
	assert_gt(lower.y, first.y, "the first ring lower a moment later")
	var second: Vector2 = look.ring_down_at(ally, mend.age - ClericMend.APART)
	assert_false(is_nan(second.x), "a second ring after it")
	var passing: Dictionary[Vector2i, Color] = await _snap()
	var hot_box := Rect2i(roundi(feet.x) - 12, roundi(second.y) - 3, 25, 7)
	assert_gt(_lit(passing, hot_box, [_tone().hot]), 6, "drawn")
	_world.character(ally).position.x += 3.0
	assert_eq(look.ring_down_at(ally, mend.age).x, feet.x + 3.0, "the rings follow the ally")
	_world.character(ally).position.x -= 3.0
	var mending: ClericMend.Mending = _drawer().shape_of(mend) as ClericMend.Mending
	var at_pass: float = mending.passes
	assert_between(at_pass, 0.0, ClericLook.DOWN_LIFE, "the first ring passes its chest")
	_hold_for(maxf(at_pass + 0.05 - mend.age, 0.0))
	var closing: Dictionary[Vector2i, Color] = await _snap()
	var short: int = _lit(closing, line, white)
	assert_lt(short, whole, "the line shortens as the first ring passes")
	_hold_for(0.1)
	var closed: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(closed, line, white), 0, "to nothing")
	_hold_for(0.5 - mend.age + 0.02)
	assert_false(_drawer().acts().has(mend), "gone by 0.5 s")


# --- R5 ------------------------------------------------------------------------


func test_r5_mends_augments() -> void:
	var all: Array[StringName] = [
		&"second_ring", &"lasting_mend", &"ward", &"overflow", &"stand_firm"
	]
	_fight(all)
	var ally: int = _hurt_one()
	var used: SimEvent = _cast(MEND)
	if used == null:
		return
	var ward: ClassDrawer.Act = _sole(&"ward")
	if ward == null:
		return
	assert_eq(ward.target, ally, "Ward: a ring round the ally")
	var shield: int = Combatant.seconds_to_ticks(_added_effect(MEND, &"ward").seconds)
	assert_eq(ward.end_tick, used.tick + shield, "for the shield's ticks")
	var warded: Dictionary[Vector2i, Color] = await _snap()
	var chest: Vector2 = _drawer().middle_of(ally)
	var round_box := Rect2i(roundi(chest.x) - 10, roundi(chest.y) - 4, 21, 9)
	assert_gt(_lit(warded, round_box, [_tone().colour]), 6, "at its chest")
	var due: int = _tick_of(_added_effect(MEND, &"second_ring"), used.tick)
	_play_to(due - 1)
	assert_eq(_acts_of(&"second_pass").size(), 0, "Second Ring: nothing before its landing")
	_play_tick()
	var third: ClassDrawer.Act = _sole(&"second_pass")
	if third != null:
		assert_eq(third.target, ally, "a third ring down over the ally")
	var rings: ClassDrawer.Act = _sole(&"rings")
	if rings != null:
		var allies: ClericMend.Allies = _drawer().shape_of(rings) as ClericMend.Allies
		var mended: Array[int] = _named_at(due, SimEvent.Kind.HEALED)
		assert_gt(mended.size(), 1, "Overflow mends more than one")
		for id: int in mended:
			assert_has(allies.ids, id, "Overflow: a ring over %d" % id)
		_hold_for(0.1)
		var passing: Dictionary[Vector2i, Color] = await _snap()
		var look: ClericLook = _look_of(MEND)
		for id: int in mended:
			var at: Vector2 = look.ring_down_at(id, rings.age)
			var box := Rect2i(roundi(at.x) - 12, roundi(at.y) - 3, 25, 7)
			assert_gt(_lit(passing, box), 6, "drawn over %d" % id)
	var shown: int = 0
	var broke: bool = false
	while _sim.tick < ward.end_tick and not broke:
		shown += 1 if _drawer().acts().has(ward) else 0
		_play_tick()
		broke = _shield_ended(ally)
	assert_gt(shown, 5, "the ring stands while the shield lasts")
	assert_false(_drawer().acts().has(ward), "and goes as it ends (broken: %s)" % broke)


## True when the shield Mend gave fighter [param id] has been heard to end.
func _shield_ended(id: int) -> bool:
	for event: SimEvent in _heard:
		var ended: bool = event.kind == SimEvent.Kind.STATUS_ENDED and event.ability_id == MEND
		if ended and event.status == AbilityEffect.Status.SHIELDED and event.target_id == id:
			return true
	return false


# --- R6 ------------------------------------------------------------------------


func test_r6_consecrate() -> void:
	_fight()
	var used: SimEvent = _cast(CONSECRATE)
	if used == null:
		return
	var strip: ClassDrawer.Act = _sole(&"strip")
	if strip == null:
		return
	var kept: ClericConsecrate.Strip = _drawer().shape_of(strip) as ClericConsecrate.Strip
	var reach: float = _added_effect(CONSECRATE, &"").radius * World.TILE
	var floor_y: int = _floor_row()
	_hold_for(0.2)
	var laid: Dictionary[Vector2i, Color] = await _snap()
	var x: int = roundi(strip.at.x)
	var gold: Array[Color] = [_tone().colour, _tone().hot]
	var white_only: Array[Color] = [Color.WHITE]
	var flame: Array[Color] = [_tone().colour, _tone().hot, Color.WHITE]
	var near: Dictionary[Vector2i, Color] = _within(laid, Rect2i(x - 60, floor_y - 2, 121, 2))
	var across: Vector2i = _row_extent(near, x, floor_y - 1, gold)
	assert_almost_eq(float(across.x), minf(reach, kept.left), 1.5, "a strip across the radius")
	assert_almost_eq(float(across.y), minf(reach, kept.right), 1.5, "both ways")
	assert_gt(kept.left + kept.right, reach * 1.5, "most of the radius in the room")
	var own: AbilityEffect = _added_effect(CONSECRATE, &"")
	var out_of_reach: int = 0
	var stood: Dictionary[int, int] = {}
	for k: int in own.repeats:
		var due: int = _tick_of(own, used.tick, k)
		_play_to(due - 1)
		assert_true(_drawer().acts().has(strip), "it stays until landing %d" % k)
		for monster: Combatant in _battle.monsters:
			stood[monster.id] = _feet_x(monster.id)
			monster.health = 1 if k == own.repeats - 1 else monster.health  # the last flare kills
		_play_tick()
		assert_almost_eq(kept.flared, strip.age, 0.11, "it flares at landing %d" % k)
		var flaring: Dictionary[Vector2i, Color] = await _snap()
		var white: int = _lit(flaring, Rect2i(x - 40, floor_y - 1, 81, 1), white_only)
		assert_gt(white, int(reach), "white at landing %d" % k)
		var struck: Array[int] = _named_at(due)
		for id: int in stood:
			if struck.has(id):
				assert_true(_flamed(kept, stood[id]), "a flame over %d at landing %d" % [id, k])
			else:
				out_of_reach += 1
				assert_false(_flamed(kept, stood[id]), "none over %d, out of reach" % id)
		_hold_for(0.08)
		var flames: Dictionary[Vector2i, Color] = await _snap()
		for i: int in kept.struck_count:
			var box := Rect2i(roundi(kept.struck_x[i]), floor_y - 12, 1, 10)
			assert_gt(_lit(flames, box, flame), 1, "flame drawn at %d" % box.position.x)
		if k == own.repeats - 1:
			var killed: int = 0
			for id: int in struck:
				var sprite: CharacterSprite = _world.character(id)
				killed += 1 if sprite == null or sprite.is_dead() else 0
			assert_gt(killed, 0, "the last flare killed (and its flames stand where they stood)")
	assert_gt(out_of_reach, 0, "one out of reach")
	_hold_for(ClericConsecrate.FLAME_LIFE)
	assert_false(_drawer().acts().has(strip), "gone after its last landing")


# --- R7 ------------------------------------------------------------------------


func test_r7_consecrates_augments() -> void:
	var all: Array[StringName] = [
		&"wider_ground", &"longer_rite", &"blessed_floor", &"pyre", &"sanctified"
	]
	_fight(all)
	var used: SimEvent = _cast(CONSECRATE)
	if used == null:
		return
	var strip: ClassDrawer.Act = _sole(&"strip")
	if strip == null:
		return
	var kept: ClericConsecrate.Strip = _drawer().shape_of(strip) as ClericConsecrate.Strip
	var wider: float = (_added_effect(CONSECRATE, &"").radius + 1.0) * World.TILE
	assert_almost_eq(strip.reach, wider, 0.5, "Wider Ground: the wider radius")
	assert_gt(
		kept.left + kept.right, _added_effect(CONSECRATE, &"").radius * World.TILE * 2.0, "wider"
	)
	var blessing: ClassDrawer.Act = _sole(&"hallows")
	if blessing != null:
		var allies: ClericConsecrate.Blessing = (
			_drawer().shape_of(blessing) as ClericConsecrate.Blessing
		)
		var lit: Dictionary[Vector2i, Color] = await _snap()
		for id: int in _ally_ids():
			assert_has(allies.allies, id, "Blessed Floor: a ring over %d" % id)
			var over: Vector2 = _drawer().head_of(id)
			assert_gt(_lit(lit, Rect2i(roundi(over.x) - 6, roundi(over.y) - 6, 13, 6)), 3, "drawn")
	var own: AbilityEffect = _added_effect(CONSECRATE, &"")
	var rite: AbilityEffect = _added_effect(CONSECRATE, &"longer_rite")
	var flared: int = 0
	for effect: AbilityEffect in [own, rite]:
		for k: int in effect.repeats:
			_play_to(_tick_of(effect, used.tick, k))
			if absf(kept.flared - strip.age) < 0.11 and _drawer().acts().has(strip):
				flared += 1
	assert_eq(flared, own.repeats + rite.repeats, "Longer Rite: seven landings flare")
	var pyre: int = _tick_of(_added_effect(CONSECRATE, &"pyre"), used.tick)
	_play_to(pyre - 1)
	assert_true(_drawer().acts().has(strip), "the strip stays for Pyre")
	_play_tick()
	_hold_for(0.12)
	var flames: Dictionary[Vector2i, Color] = await _snap()
	var floor_y: int = _floor_row()
	var x: int = roundi(strip.at.x)
	var tall := Rect2i(x - roundi(kept.left), floor_y - 16, roundi(kept.left + kept.right) + 1, 8)
	var columns: Dictionary[int, bool] = {}
	for place: Vector2i in flames:
		if tall.has_point(place):
			columns[place.x] = true
	assert_gt(
		columns.size(),
		roundi((kept.left + kept.right) / ClericConsecrate.PYRE_APART) - 3,
		"Pyre: tall flames along the strip"
	)
	_hold_for(ClericConsecrate.PYRE_LIFE)
	assert_false(_drawer().acts().has(strip), "and the strip goes out after")


# --- R8 ------------------------------------------------------------------------


func test_r8_sunburst() -> void:
	_fight()
	var cleric: CharacterSprite = _world.character(_user)
	var stands: float = cleric.position.y
	if _cast(SUNBURST, SimEvent.Kind.ABILITY_STARTED) == null:
		return
	_play_tick()
	_play_tick()
	var sun: ClassDrawer.Act = _sole(&"sun")
	if sun == null:
		return
	var look: ClericSunburst = _look_of(SUNBURST) as ClericSunburst
	var disc: Vector2 = look.disc_at(_user)
	assert_lt(disc.y, _drawer().head_of(_user).y, "a disc over the Cleric's head")
	var held: Dictionary[Vector2i, Color] = await _snap()
	var disc_box := Rect2i(roundi(disc.x) - 3, roundi(disc.y) - 3, 7, 7)
	assert_gt(_lit(held, disc_box, [_tone().hot]), 15, "a hot disc")
	var dim_box := Rect2i(roundi(disc.x) - 7, roundi(disc.y) - 7, 15, 15)
	assert_gt(_lit(held, dim_box, [_tone().dim]), 12, "a dim ring round it")
	var closing: float = look.closing_radius(sun)
	var at: Vector2i = Vector2i(roundi(disc.x), roundi(disc.y))
	var ring: Vector2i = _row_extent(held, at.x, at.y, [_tone().colour], 1)
	assert_almost_eq(float(ring.y), closing, 2.0, "a ring round it from the room")
	_hold_for(0.1)
	assert_lt(look.closing_radius(sun), closing, "closing in on it")
	var used: SimEvent = _cast(SUNBURST)
	if used == null:
		return
	var due: int = _tick_of(_added_effect(SUNBURST, &""), used.tick)
	_play_to(due - 1)
	var kept: ClericSunburst.Sun = _drawer().shape_of(sun) as ClericSunburst.Sun
	assert_eq(kept.throws, 0, "no rays before the landing")
	_play_tick()
	assert_eq(kept.throws, 1, "rays at the landing")
	assert_eq(ClericSunburst.RAYS, 12, "twelve of them")
	var room: Array = ClericDrawer.room_of(_world)
	for i: int in ClericSunburst.RAYS:
		var way: Vector2 = kept.ways[i]
		var end: Vector2 = kept.to[i]
		var inside := Vector2i(((end - way * 2.0) / World.TILE).floor())
		var past := Vector2i(((end + way * 2.0) / World.TILE).floor())
		assert_true(ClericDrawer.open_in(room, inside), "ray %d runs in the room" % i)
		assert_false(ClericDrawer.open_in(room, past), "and ends at its edge")
		var from: Vector2 = kept.from[i]
		assert_almost_eq(
			from.distance_to(disc), float(ClericSunburst.DISC) + 2.0, 1.5, "from the disc"
		)
	var struck: Array[int] = _named_at(due)
	var mended: Array[int] = _named_at(due, SimEvent.Kind.HEALED)
	assert_gt(struck.size(), 1, "every enemy struck")
	assert_gte(_drawer().sparks(), struck.size() * ClericSunburst.SPARKS, "a spark on each")
	for id: int in mended:
		assert_has(Array(kept.allies.slice(0, kept.allies_count)), id, "a ring over %d" % id)
	_hold_for(0.12)
	var rays: Dictionary[Vector2i, Color] = await _snap()
	var reaching: int = 0
	for i: int in ClericSunburst.RAYS:
		var end: Vector2 = kept.to[i]
		var near := Rect2i(roundi(end.x) - 2, roundi(end.y) - 2, 5, 5)
		reaching += 1 if _lit(rays, near) > 0 else 0
	assert_eq(reaching, 12, "each reaches its edge")
	_hold_for(0.32)
	var thinned: Dictionary[Vector2i, Color] = await _snap()
	var near_disc := Rect2i(roundi(disc.x) - 40, roundi(disc.y) - 40, 81, 81)
	assert_lt(_lit(thinned, near_disc), _lit(rays, near_disc), "thinning over 0.4 s")
	assert_eq(cleric.position.y, stands, "the Cleric's figure not lifted")


# --- R9 ------------------------------------------------------------------------


func test_r9_sunbursts_augments() -> void:
	var all: Array[StringName] = [
		&"blinding_rays", &"warm_light", &"second_dawn", &"high_noon", &"rise"
	]
	_fight(all)
	var used: SimEvent = _cast(SUNBURST)
	if used == null:
		return
	var sun: ClassDrawer.Act = _sole(&"sun")
	if sun == null:
		return
	var kept: ClericSunburst.Sun = _drawer().shape_of(sun) as ClericSunburst.Sun
	var look: ClericSunburst = _look_of(SUNBURST) as ClericSunburst
	var dawn: int = _tick_of(_added_effect(SUNBURST, &"second_dawn"), used.tick)
	_play_to(dawn - 1)
	assert_eq(kept.throws, 1, "the first rays thrown")
	assert_lt(kept.gone, 0.0, "Second Dawn: the disc still held")
	var held: Dictionary[Vector2i, Color] = await _snap()
	var disc: Vector2 = look.disc_at(_user)
	var box := Rect2i(roundi(disc.x) - 3, roundi(disc.y) - 3, 7, 7)
	assert_gt(_lit(held, box, [_tone().hot]), 15, "drawn until its landing")
	_play_tick()
	assert_eq(kept.throws, 2, "rays again at it")
	assert_eq(kept.wide[1], 1, "High Noon's")
	assert_eq(kept.wide[0], 0, "the first not")
	_hold_for(0.15)
	var noon: Dictionary[Vector2i, Color] = await _snap()
	var long: int = 0
	for i: int in ClericSunburst.RAYS:
		var k: int = ClericSunburst.RAYS + i
		var way: Vector2 = kept.to[k] - kept.from[k]
		if way.length() < 18.0:
			continue  # a wall is too near for it to show
		long += 1
		var from: Vector2 = kept.from[k] + way * 0.6
		var white: int = _lit_along(noon, from, from + way * 0.3, [Color.WHITE])
		# A line one pixel thick has as many as its longer side is long.
		var plain: float = maxf(absf(way.x), absf(way.y)) * 0.3
		assert_gt(white, plain * 1.5, "ray %d white, and twice as thick" % i)
	assert_gt(long, 5, "and most run far enough to tell")


# --- R10 -----------------------------------------------------------------------


## A landing of Consecrate's reaches whom it heals or strikes wherever they stand, but stands a
## flame only on those in the strip.
func test_r10_no_flame_outside_the_strip() -> void:
	_fight()
	if _cast(CONSECRATE) == null:
		return
	_hold_for(0.05)
	var strip: ClassDrawer.Act = _sole(&"strip")
	if strip == null:
		return
	var kept: ClericConsecrate.Strip = _drawer().shape_of(strip) as ClericConsecrate.Strip
	var ally: int = _ally_ids()[0]
	for hero: int in _ally_ids():
		var off: float = absf(_feet_x(hero) - strip.at.x)
		ally = hero if off > absf(_feet_x(ally) - strip.at.x) else ally
	var far: int = _feet_x(ally)
	assert_true(far < strip.at.x - kept.left - 8 or far > strip.at.x + kept.right + 8, "far off")
	for reached: SimEvent.Kind in [SimEvent.Kind.HEALED, SimEvent.Kind.HIT]:
		var flares: int = kept.flares
		_hear([_landing(CONSECRATE), _by_hero(reached, &"", ally, 3)])
		assert_eq(kept.flares, flares + 1, "a landing that reached one outside it flares it")
		assert_false(_flamed(kept, far), "but stands no flame there")


func test_r10_what_waits_ends_with_the_fight() -> void:
	_waiting_ends(CONSECRATE, [])
	_waiting_ends(SUNBURST, [&"second_dawn"])
	_waiting_ends(MEND, [&"ward"])
	_waiting_ends(JUDGMENT, [])


## The fight ends while [param ability]'s use (with [param augments]) waits on it: the strip, the
## disc held for Second Dawn and Ward's ring end; a column plays out.
func _waiting_ends(ability: StringName, augments: Array[StringName]) -> void:
	_fight(augments)
	if ability == MEND:
		_hurt_one()
	var used: SimEvent = _cast(ability)
	if used == null:
		return
	match ability:
		CONSECRATE:
			_play_to(used.tick + 2)
			_fell_all()
			_play_tick()
			assert_eq(_acts_of(&"strip").size(), 0, "the strip ends with the fight")
		SUNBURST:
			_play_to(_tick_of(_added_effect(SUNBURST, &""), used.tick) + 5)
			var sun: ClassDrawer.Act = _sole(&"sun")
			_fell_all()
			_play_tick()
			assert_false(_drawer().acts().has(sun), "the disc held for Second Dawn ends with it")
		MEND:
			_play_to(used.tick + 2)
			_fell_all()
			_play_tick()
			assert_eq(_acts_of(&"ward").size(), 0, "Ward's ring ends with the fight")
		JUDGMENT:
			var column: ClassDrawer.Act = _sole(&"column")
			_fell_all()
			_play_tick()
			assert_null(_battle, "the fight is over")
			assert_true(_drawer().acts().has(column), "a column plays out")
			_hold_for(0.8)
			assert_false(_drawer().acts().has(column), "and is gone")
