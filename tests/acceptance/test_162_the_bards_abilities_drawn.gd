extends DrawnAbilitiesFixture
## Acceptance tests for specs/162-the-bards-abilities-drawn/spec.md, one per requirement (R1 is
## every drawer's, in test_380_every_drawer; R11 was the lane's measurement, R12 Zak's reading of
## the pages).

const SEED: int = 162
const BALLAD: StringName = &"ballad"
const CRESCENDO: StringName = &"crescendo"
const EARWORM: StringName = &"earworm"
const BASSLINE: StringName = &"bassline"


func before_all() -> void:
	_of_class(&"bard", SEED)


func _drawer() -> BardDrawer:
	return super() as BardDrawer


# --- Helpers -------------------------------------------------------------------


## The farthest x of [param drawn] in [param box] from [param x], the way [param way] says.
static func _farthest(drawn: Dictionary[Vector2i, Color], box: Rect2i, x: int, way: int) -> int:
	var far: int = -1
	for place: Vector2i in drawn:
		if box.has_point(place):
			far = maxi(far, (place.x - x) * way)
	return far


## How many notes in the air stand within [param box].
func _notes_in(box: Rect2) -> int:
	var notes: BardNotes = _drawer().notes()
	var found: int = 0
	for i: int in notes.count():
		found += 1 if box.has_point(notes.place(i)) else 0
	return found


## A note over each living ally's head, other than the Bard's own.
func _note_over_allies(what: String) -> void:
	for id: int in _ally_ids():
		var head: Vector2 = _drawer().head_of(id)
		var box := Rect2(head.x - 4.0, head.y - 14.0, 8.0, 14.0)
		assert_gt(_notes_in(box), 0, "%s: a note over %d" % [what, id])


func _sparks_near(at: Vector2, within: float) -> int:
	var drawer: BardDrawer = _drawer()
	var found: int = 0
	for i: int in drawer.sparks():
		found += 1 if drawer._spark_at[i].distance_to(at) <= within else 0
	return found


# --- R2 ------------------------------------------------------------------------


func test_r2_ballad() -> void:
	_fight()
	var used: SimEvent = _cast(BALLAD)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"song")
	if act == null:
		return
	var song: BardBallad.Song = _drawer().shape_of(act) as BardBallad.Song
	var target: int = used.target_id
	var from: Vector2 = BardDrawer.instrument(_feet_of(_user), act.facing)
	var way: int = roundi(act.facing)
	var long: int = absi(roundi(song.aim.x - from.x))
	var box := Rect2i(
		mini(roundi(from.x), roundi(song.aim.x)) - 12, _floor_row() - 50, long + 24, 48
	)
	# The arcs alone: the haste on the allies before the Bard is test_394's.
	song.pulses.clear()
	_drawer().notes().clear()
	var leaving: Dictionary[Vector2i, Color] = await _snap()
	var near: int = _farthest(leaving, box, roundi(from.x), way)
	assert_gt(near, -1, "an arc between the Bard and the target from the use")
	assert_lt(near, long / 2, "near the Bard at first")
	for i: int in 3:
		_play_tick()
	var later: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_farthest(later, box, roundi(from.x), way), long * 2 / 3, "nearer the target")
	var own: AbilityEffect = _added_effect(BALLAD)
	var last: int = _tick_of(own, used.tick, own.repeats - 1)
	for k: int in own.repeats:
		var due: int = _tick_of(own, used.tick, k)
		_play_to(due - 1)
		var halos: int = song.halos
		if k == own.repeats - 1:
			assert_gte(song.launched, floori((act.age - 0.05) / BardBallad.APART), "still leaving")
		_play_tick()
		assert_eq(song.halos, halos + 1, "a halo at landing %d" % k)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var middle: Vector2 = _drawer().middle_of(target)
		var halo_box := Rect2i(roundi(middle.x) - 11, roundi(middle.y) - 6, 23, 13)
		assert_gt(_lit(drawn, halo_box), 4, "drawn on the target")
	var launched: int = song.launched
	assert_eq(launched, floori(song.last / BardBallad.APART) + 1, "arcs left until the last")
	_play_to(last + 3)
	assert_eq(song.launched, launched, "none after")
	_hold_for(1.0)
	assert_false(_drawer().acts().has(act), "and the song is gone")


# --- R3 ------------------------------------------------------------------------


func test_r3_ballads_augments() -> void:
	_fight([&"third_verse", &"encore", &"marching_beat", &"rousing_chorus"])
	var used: SimEvent = _cast(BALLAD)
	if used == null:
		return
	_note_over_allies("Rousing Chorus")
	var act: ClassDrawer.Act = _sole(&"song")
	if act == null:
		return
	var song: BardBallad.Song = _drawer().shape_of(act) as BardBallad.Song
	assert_true(song.verse, "Third Verse held")
	_hold_for(0.6)
	var from: Vector2 = BardDrawer.instrument(_feet_of(_user), act.facing)
	var lo: float = minf(from.x, song.aim.x) + 4.0
	var between := Rect2(lo, _floor_row() - 50.0, absf(song.aim.x - from.x) - 8.0, 48.0)
	assert_gt(_notes_in(between), 0, "Third Verse: notes among the arcs")
	var encore: AbilityEffect = _added_effect(BALLAD, &"encore")
	var last: int = _tick_of(encore, used.tick, encore.repeats - 1)
	for k: int in encore.repeats:
		var due: int = _tick_of(encore, used.tick, k)
		_play_to(due - 1)
		var halos: int = song.halos
		_play_tick()
		assert_eq(song.halos, halos + 1, "Encore: a halo at its landing %d" % k)
	assert_almost_eq(song.last, BardLook.last_after(encore), 0.001, "until Encore's last")
	assert_gte(act.age, song.last, "the song has reached Encore's last")
	assert_gt(song.launched * BardBallad.APART, song.last, "arcs left until Encore's last")
	assert_eq(_sim.tick, last, "the loop ran to Encore's last landing")


# --- R4 ------------------------------------------------------------------------


func test_r4_crescendo() -> void:
	_fight()
	var used: SimEvent = _cast(CRESCENDO)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"waves")
	if act == null:
		return
	var waves: BardCrescendo.Waves = _drawer().shape_of(act) as BardCrescendo.Waves
	assert_eq(waves.count, 3, "three waves")
	var distance: float = absf(waves.aim.x - waves.from.x)
	for k: int in waves.count:
		assert_eq(waves.thick[k], k + 1, "wave %d is %d deep" % [k, k + 1])
		if k > 0:
			assert_gt(waves.starts[k], waves.starts[k - 1] + 0.1, "wave %d starts after" % k)
			assert_gt(waves.speeds[k], waves.speeds[k - 1], "and faster")
		var reaches: float = waves.starts[k] + (distance - 4.0) / waves.speeds[k]
		var due: float = _effect_of(k).delay
		assert_between(reaches, due - 0.1, due + 0.001, "wave %d reaches the target as due" % k)
	var notes: int = _drawer().notes().count()
	_hold_for(waves.starts[1] - act.age + 0.03)
	assert_gte(_drawer().notes().count(), notes + 1, "notes off the Bard as a wave starts")
	for k: int in waves.count:
		var due: int = used.tick + Combatant.seconds_to_ticks(_effect_of(k).delay)
		_play_to(due - 1)
		_frame(1)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var at := Rect2i(roundi(waves.aim.x) - 4, roundi(waves.from.y) - 4, 9, 9)
		assert_gt(_lit(drawn, at), 0, "wave %d at the target in its landing's tick" % k)
		_end_tick()
		if k < waves.count - 1:
			assert_eq(waves.burst_since, -INF, "no burst at wave %d" % k)
	assert_gt(waves.burst_since, -INF, "the loudest bursts")
	assert_gte(_drawer().notes().count(), BardCrescendo.BURST_NOTES, "notes thrown up")
	_hold_for(0.1)
	var burst: Dictionary[Vector2i, Color] = await _snap()
	var floor_y: int = _floor_row()
	var wave_box := Rect2i(roundi(waves.burst_x) - 20, floor_y - 2, 41, 2)
	assert_gt(_lit(burst, wave_box), 2, "a wave along the floor under the target")
	# A second Crescendo whose loudest wave's landing reaches no one: its target falls first.
	_hold_for(1.0)
	_fight()
	used = _cast(CRESCENDO)
	act = _sole(&"waves")
	if act == null:
		return
	waves = _drawer().shape_of(act) as BardCrescendo.Waves
	var second: int = used.tick + Combatant.seconds_to_ticks(_effect_of(1).delay)
	_play_to(second - 1)
	_battle.combatant(used.target_id).health = 1
	_play_to(used.tick + Combatant.seconds_to_ticks(_effect_of(2).delay) + 3)
	assert_not_null(_battle, "the fight goes on")
	assert_eq(waves.burst_since, -INF, "a wave whose landing reached no one makes no burst")


## The blow of wave [param k]: the ability's own, then Fortissimo's.
func _effect_of(k: int) -> AbilityEffect:
	var blows: Array[AbilityEffect] = []
	for effect: AbilityEffect in Content.ability(CRESCENDO).effects:
		if effect.does == AbilityEffect.Does.DAMAGE:
			blows.append(effect)
	return blows[k] if k < blows.size() else _added_effect(CRESCENDO, &"fortissimo")


# --- R5 ------------------------------------------------------------------------


func test_r5_crescendos_augments() -> void:
	var all: Array[StringName] = [
		&"fortissimo", &"resonance", &"deafen", &"standing_ovation", &"echo"
	]
	_fight(all)
	var used: SimEvent = _cast(CRESCENDO)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"waves")
	if act == null:
		return
	var waves: BardCrescendo.Waves = _drawer().shape_of(act) as BardCrescendo.Waves
	assert_eq(waves.count, 4, "Fortissimo: four waves")
	assert_eq(waves.thick[3], 4, "the fourth the thickest")
	var resonance: AbilityEffect = _added_effect(CRESCENDO, &"resonance")
	var ring: int = _tick_of(resonance, used.tick)
	_play_to(ring - 1)
	var stood: Dictionary[int, Vector2] = {}
	for monster: Combatant in _battle.monsters:
		stood[monster.id] = _drawer().middle_of(monster.id)
	_frame(1)
	assert_eq(waves.burst_since, -INF, "no burst at the third wave")
	var struck: Array[int] = _named_at(ring)
	var beside: int = 0
	var away: int = 0
	for id: int in stood:
		if id == used.target_id:
			continue
		if struck.has(id):
			beside += 1
			assert_gt(_sparks_near(stood[id], 4.0), 0, "Resonance: a spark on %d, struck" % id)
			continue
		var clear: bool = true
		for other: int in struck:
			clear = clear and absf(stood[other].x - stood[id].x) > 12.0
		if clear:
			away += 1
			assert_eq(_sparks_near(stood[id], 4.0), 0, "none on %d, out of reach" % id)
	assert_gt(beside, 0, "a second enemy struck")
	assert_gt(away, 0, "and one out of reach")
	_play_to(_tick_of(_effect_of(3), used.tick))
	assert_gt(waves.burst_since, -INF, "the burst at the fourth")
	assert_almost_eq(waves.burst_half, resonance.radius * World.TILE, 0.5, "across the radius")
	var ovation: int = _tick_of(_added_effect(CRESCENDO, &"standing_ovation"), used.tick)
	assert_eq(_sim.tick, ovation, "Standing Ovation lands with the fourth wave")
	_note_over_allies("Standing Ovation")
	_play_to(_tick_of(_added_effect(CRESCENDO, &"echo"), used.tick))
	assert_gt(waves.echo_since, -INF, "Echo's wave at its landing")
	assert_gt(waves.echo_half, waves.burst_half, "wider than the burst's")
	_hold_for(0.4)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var wide := Rect2i(roundi(waves.echo_x) - 40, _floor_row() - 2, 81, 2)
	var far: int = _farthest(drawn, wide, roundi(waves.echo_x), 1)
	assert_gt(far, roundi(waves.burst_half), "drawn past the burst's reach")


# --- R6 ------------------------------------------------------------------------


func test_r6_earworm() -> void:
	_fight()
	var used: SimEvent = _cast(EARWORM)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"staff")
	if act == null:
		return
	var target: int = used.target_id
	var stands: Vector2 = _feet_of(target)
	var look: BardEarworm = _drawer()._looks[EARWORM] as BardEarworm
	var staff: BardEarworm.Staff = _drawer().shape_of(act) as BardEarworm.Staff
	var short: float = look.reach(staff, act.age).y
	_hold_for(0.2)
	assert_gt(look.reach(staff, act.age).y, short, "the staff longer a moment later")
	_hold_for(0.3)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var mid: int = roundi((staff.from.x + staff.to.x) * 0.5)
	var rows: Dictionary[int, Color] = {}
	for place: Vector2i in drawn:
		if place.x == mid and place.y > staff.from.y - 12 and place.y < staff.from.y + 12:
			rows[place.y] = drawn[place]
	var middles: int = 0
	for y: int in rows:
		if rows[y] == _tone().colour and rows.get(y - 3, Color.BLACK) == _tone().dim:
			middles += 1 if rows.get(y + 3, Color.BLACK) == _tone().dim else 0
	assert_eq(middles, 1, "three lines across the way, the middle brighter: %s" % [rows])
	var head: Vector2 = _drawer().head_of(target)
	var head_box := Rect2i(roundi(head.x) - 15, roundi(head.y) - 12, 31, 16)
	assert_gt(_lit(drawn, head_box), 8, "notes circling the target's head")
	var own: AbilityEffect = _added_effect(EARWORM)
	for k: int in own.repeats:
		_play_to(_tick_of(own, used.tick, k) - 1)
		var rings: int = staff.rings
		var notes: int = _drawer().notes().count()
		_play_tick()
		assert_eq(staff.rings, rings + 1, "a ring under the target at landing %d" % k)
		assert_gt(_drawer().notes().count(), notes, "a note off it")
		if k < own.repeats - 1:
			assert_eq(staff.pulled, INF, "the staff stands")
	var halo: Dictionary[Vector2i, Color] = await _snap()
	assert_lt(staff.pulled, INF, "pulled back at the last")
	var feet := Rect2i(roundi(stands.x) - 12, _floor_row() - 10, 25, 10)
	assert_gt(_lit(halo, feet), 4, "a halo and a ring at the target's feet")
	assert_gte(_drawer().notes().count(), BardEarworm.END_NOTES, "notes thrown out")
	_hold_for(BardEarworm.PULL + 0.03)
	var gone: Dictionary[Vector2i, Color] = await _snap()
	var along := Rect2i(mid - 20, roundi(staff.from.y) - 8, 41, 16)
	assert_eq(_lit(gone, along, [_tone().dim]), 0, "the staff gone")
	assert_eq(_feet_of(target), stands, "the target's sprite not moved")


# --- R7 ------------------------------------------------------------------------


func test_r7_earworms_augments() -> void:
	_fight([&"stuck_in_the_head", &"catchy"])
	var used: SimEvent = _cast(EARWORM)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"staff")
	if act == null:
		return
	var staff: BardEarworm.Staff = _drawer().shape_of(act) as BardEarworm.Staff
	var weakened: Array[int] = []
	for event: SimEvent in _heard:
		var weak: bool = event.kind == SimEvent.Kind.STATUS_BEGAN and event.source_id == _user
		weak = weak and event.status == AbilityEffect.Status.WEAKENED
		if weak and event.target_id != used.target_id:
			weakened.append(event.target_id)
	var beside: int = 0
	var away: int = 0
	for monster: Combatant in _battle.monsters:
		var feet: Vector2 = _feet_of(monster.id)
		var box := Rect2(feet.x - 5.0, feet.y - 24.0, 10.0, 10.0)
		if weakened.has(monster.id):
			beside += 1
			assert_gt(_notes_in(box), 0, "Catchy: a note off %d, weakened" % monster.id)
		elif monster.id != used.target_id:
			var clear: bool = absf(feet.x - _feet_of(used.target_id).x) > 12.0
			for other: int in weakened:
				clear = clear and absf(_feet_of(other).x - feet.x) > 12.0
			if clear:
				away += 1
				assert_eq(_notes_in(box), 0, "none off %d, out of reach" % monster.id)
	assert_gt(beside, 0, "a second enemy weakened")
	assert_gt(away, 0, "and one out of reach")
	var catchy: AbilityEffect = _added_effect(EARWORM, &"catchy")
	assert_almost_eq(staff.ring_half, catchy.radius * World.TILE, 0.5, "Catchy: a wider ring")
	var stuck: AbilityEffect = _added_effect(EARWORM, &"stuck_in_the_head")
	var sixth: int = _tick_of(stuck, used.tick, stuck.repeats - 1)
	assert_eq(staff.last_tick, sixth, "Stuck in the Head: until the sixth landing")
	var notes: int = 0
	while _sim.tick < sixth - 1:
		_play_tick()
		notes = maxi(notes, _drawer().notes().count())
	assert_true(_drawer().acts().has(act), "the staff stands at the fifth")
	assert_eq(staff.pulled, INF, "not pulled back")
	assert_eq(staff.rings, 5, "a ring at each of five")
	_play_tick()
	assert_lt(staff.pulled, INF, "pulled back at the sixth")
	notes = maxi(notes, _drawer().notes().count())
	assert_between(notes, 1, BardNotes.MOST / 3, "the longest tune leaves room for others' notes")


# --- R8 ------------------------------------------------------------------------


func test_r8_bassline() -> void:
	_fight()
	var used: SimEvent = _cast(BASSLINE)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"bars")
	if act == null:
		return
	var bars: BardBassline.Bars = _drawer().shape_of(act) as BardBassline.Bars
	var floor_y: int = _floor_row()
	var way: int = roundi(bars.way)
	var row := Rect2i(
		mini(roundi(bars.x0), roundi(bars.x1)) - 4,
		floor_y - 18,
		absi(roundi(bars.x1 - bars.x0)) + 16,
		17
	)
	_hold_for(0.1)
	var early: Dictionary[Vector2i, Color] = await _snap()
	var first: int = _tallest(early, row, floor_y)
	_hold_for(0.2)
	var later: Dictionary[Vector2i, Color] = await _snap()
	var second: int = _tallest(later, row, floor_y)
	assert_gt((second - first) * way, 4, "the tallest bar moves toward the target")
	for place: Vector2i in later:
		if row.has_point(place) and _bar_high(later, place.x, floor_y) > 0:
			assert_lt(place.y, floor_y, "on the floor")
	var highest: int = 0
	for i: int in bars.count:
		highest = maxi(highest, BardBassline.bar_height(bars, i, act.age))
	assert_between(highest, 13, roundi(BardBassline.BAR_HIGH), "the front's bars up to 15 tall")
	var top: int = floor_y - _bar_high(later, second, floor_y)
	assert_lte(floor_y - top, highest + 1, "as drawn (a kicked spark may sit on one)")
	var top_colour: Color = later.get(Vector2i(second, top), Color.BLACK)
	assert_eq(top_colour, _tone().hot, "its top hot")
	var due: int = _tick_of(_added_effect(BASSLINE), used.tick)
	_play_to(due)
	assert_gt(bars.boom_since, -INF, "a wave at the landing")
	assert_gte(_drawer().notes().count(), BardBassline.BOOM_NOTES, "notes thrown up")
	_hold_for(0.1)
	var boom: Dictionary[Vector2i, Color] = await _snap()
	var wave := Rect2i(roundi(bars.boom_x) - 30, floor_y - 2, 61, 2)
	assert_gt(_lit(boom, wave), 2, "drawn on the floor at the target")
	_hold_for(BardBassline.FALL - 0.1)
	var fallen: Dictionary[Vector2i, Color] = await _snap()
	var upper := Rect2i(row.position.x, floor_y - 18, row.size.x, 15)
	assert_eq(_lit(fallen, upper), 0, "the bars gone 0.6 s later")
	# A Bassline told by hand whose landing reaches no one: the bars fall with no wave.
	var foe: int = used.target_id
	var told := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, _user, foe)
	told.ability_id = BASSLINE
	_world.sim_event.emit(told)
	_frame(0)
	var alone: ClassDrawer.Act = _drawer().find(&"bars", _user)
	var empty: BardBassline.Bars = _drawer().shape_of(alone) as BardBassline.Bars
	_hold_for(0.5)
	var landing: SimEvent = _effect_landed(_sim, _user, BASSLINE, 0, _battle.combatant(foe).x)
	landing.radius = 1.5
	_world.sim_event.emit(landing)
	_frame(0)
	_frame(0)
	assert_eq(empty.boom_since, -INF, "no wave when the landing reached no one")
	_hold_for(BardBassline.FALL + 0.15)
	assert_false(_drawer().acts().has(alone), "and the bars fell")


## The column of the tallest bar of [param drawn] in [param box], standing on [param floor_y]
## (a run of pixels up from the floor, so a spark over it is not counted).
static func _tallest(drawn: Dictionary[Vector2i, Color], box: Rect2i, floor_y: int) -> int:
	var best: int = -1
	var tallest: int = 0
	for x: int in range(box.position.x, box.end.x):
		var high: int = _bar_high(drawn, x, floor_y)
		if high > tallest:
			tallest = high
			best = x
	return best


## How tall the bar standing on [param floor_y] in column [param x] of [param drawn] is.
static func _bar_high(drawn: Dictionary[Vector2i, Color], x: int, floor_y: int) -> int:
	var high: int = 0
	while drawn.has(Vector2i(x, floor_y - 1 - high)):
		high += 1
	return high


# --- R9 ------------------------------------------------------------------------


func test_r9_basslines_augments() -> void:
	_fight([&"sub_bass", &"reverb", &"groove"])
	var used: SimEvent = _cast(BASSLINE)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"bars")
	if act == null:
		return
	var bars: BardBassline.Bars = _drawer().shape_of(act) as BardBassline.Bars
	var own: AbilityEffect = _added_effect(BASSLINE)
	_play_to(_tick_of(own, used.tick))
	assert_almost_eq(bars.boom_half, (own.radius + 1.0) * World.TILE, 0.5, "Sub Bass: wider")
	_note_over_allies("Groove")
	var reverb: AbilityEffect = _added_effect(BASSLINE, &"reverb")
	_play_to(_tick_of(reverb, used.tick) - 1)
	assert_eq(bars.reverb_since, -INF, "no Reverb before its landing")
	_play_tick()
	assert_gt(bars.reverb_since, -INF, "Reverb at its landing")
	_hold_for(0.2)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var floor_y: int = _floor_row()
	var half: int = roundi(bars.reverb_half)
	var round_boom := Rect2i(roundi(bars.reverb_x) - half, floor_y - 12, half * 2 + 1, 10)
	var columns: Dictionary[int, bool] = {}
	for place: Vector2i in drawn:
		if round_boom.has_point(place):
			columns[place.x] = true
	assert_gt(columns.size(), half, "bars rise round the boom's place")


# --- R10 -----------------------------------------------------------------------


func test_r10_the_landing_that_ends_the_fight_is_drawn() -> void:
	_killing_landing()
	await _killing_bassline()


func test_r10_what_waits_ends_with_the_fight() -> void:
	for ability: StringName in [EARWORM, BALLAD, BASSLINE]:
		await _ends_with_fight(ability)


## Crescendo's loudest wave kills the last monster and ends the fight: its burst is drawn.
func _killing_landing() -> void:
	_fight()
	var used: SimEvent = _cast(CRESCENDO)
	if used == null:
		return
	var waves: BardCrescendo.Waves = _drawer().shape_of(_sole(&"waves")) as BardCrescendo.Waves
	_play_to(used.tick + Combatant.seconds_to_ticks(_effect_of(2).delay) - 1)
	_last_left(used.target_id)
	_play_tick()
	assert_null(_battle, "the landing ended the fight")
	assert_gt(waves.burst_since, -INF, "and its burst is drawn")


## Bassline's landing kills the last monster and ends the fight: its bars still fall.
func _killing_bassline() -> void:
	_fight()
	var used: SimEvent = _cast(BASSLINE)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"bars")
	var bars: BardBassline.Bars = _drawer().shape_of(act) as BardBassline.Bars
	_play_to(_tick_of(Content.ability(BASSLINE).effects[0], used.tick) - 1)
	_last_left(used.target_id)
	_play_tick()
	assert_null(_battle, "Bassline's landing ended the fight")
	assert_gt(bars.boom_since, -INF, "and its boom is drawn")
	_hold_for(0.1)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var floor_y: int = _floor_row()
	var lo: int = mini(roundi(bars.x0), roundi(bars.x1))
	var row := Rect2i(lo, floor_y - 12, absi(roundi(bars.x1 - bars.x0)) + 1, 8)
	assert_true(_drawer().acts().has(act), "the bars are kept")
	assert_gt(_lit(drawn, row), 0, "its bars still fall 0.1 s after, under its notes")


## The fight ends while [param ability]'s use waits on it.
func _ends_with_fight(ability: StringName) -> void:
	_fight()
	var used: SimEvent = _cast(ability)
	if used == null:
		return
	match ability:
		EARWORM:
			_play_to(used.tick + 2)
			_fell_all()
			_play_tick()
			assert_eq(_acts_of(&"staff").size(), 0, "the staff ends with the fight")
		BALLAD:
			_play_to(used.tick + 2)
			var song: BardBallad.Song = _drawer().shape_of(_sole(&"song")) as BardBallad.Song
			_fell_all()
			_play_tick()
			var launched: int = song.launched
			_hold_for(0.3)
			assert_eq(song.launched, launched, "the arcs stop leaving with the fight")
			_hold_for(0.3)
			assert_eq(_acts_of(&"song").size(), 0, "and those in the air play out")
		BASSLINE:
			var act: ClassDrawer.Act = _sole(&"bars")
			var bars: BardBassline.Bars = _drawer().shape_of(act) as BardBassline.Bars
			_fell_all()
			_play_tick()
			assert_null(_battle, "the fight is over")
			assert_true(_drawer().acts().has(act), "the wave at the Bard's feet plays out")
			var drawn: Dictionary[Vector2i, Color] = await _snap()
			var floor_y: int = _floor_row()
			var lo: int = mini(roundi(bars.x0), roundi(bars.x1))
			var upper := Rect2i(lo, floor_y - 18, absi(roundi(bars.x1 - bars.x0)), 15)
			assert_eq(_lit(drawn, upper), 0, "but the racing bars end")
			var feet := Rect2i(roundi(bars.feet_x) - 14, floor_y - 2, 29, 2)
			assert_gt(_lit(drawn, feet), 0, "the wave at the Bard's feet is drawn")
			_hold_for(BardBassline.SMALL_LIFE)
			assert_false(_drawer().acts().has(act), "and is gone")
