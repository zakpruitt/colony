extends DrawnAbilitiesFixture
## Acceptance tests for specs/151-the-rogues-abilities-drawn/spec.md, one per requirement (R1, and
## that a landing which reached no one draws nothing, are test_380_every_drawer's for every class;
## R11 is the lane's measurement, R12 Zak's reading of the pages).
##
## The Rogue's uses and landings are told by hand, a landing with the blow or status that follows
## it in its tick as the simulation tells it, and frames shown with no tick stepped unless a test
## says so.

const SEED: int = 151
const FANGS: StringName = &"crossed_fangs"
const FAN: StringName = &"fan_of_knives"
const STEP_ID: StringName = &"shadowstep"
const THREAD: StringName = &"red_thread"


func before_all() -> void:
	_of_class(&"rogue", SEED)


func before_each() -> void:
	_fight()


func _drawer() -> RogueDrawer:
	return super() as RogueDrawer


# --- Helpers -------------------------------------------------------------------


## The Rogue uses [param ability] on fighter [param on] (-2: the first monster) and strikes it, as
## the simulation tells it: with a blow, or for Crossed Fangs with the first of its landings.
func _strike(ability: StringName, on: int = -2) -> void:
	var target: int = _foe_ids()[0] if on == -2 else on
	if ability != FANGS:
		_use(ability, target, [target])
		return
	var events: Array[SimEvent] = [_by_hero(SimEvent.Kind.ABILITY_USED, ability, target)]
	events.append_array(_reaching(_landing(FANGS), target))
	_hear(events)


# --- R2 ------------------------------------------------------------------------


func test_r2_crossed_fangs() -> void:
	var rogue: CharacterSprite = _world.character(_user)
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	_hold()
	var used: int = _sim.tick
	_strike(FANGS)
	var dash: ClassDrawer.Act = _sole(&"dash")
	var cross: ClassDrawer.Act = _sole(&"cross")
	if dash == null or cross == null:
		return
	var between: Rect2i = _over_floor(rogue.position.x, target.position.x, 40, -6)
	var early: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(early, between, [_tone().dim]), 10, "afterimages between the Rogue and target")
	var cuts: RogueFangs.Cuts = _shape_of(cross) as RogueFangs.Cuts
	assert_eq(cuts.cuts.size(), 1, "one cut at the use")
	assert_eq(cross.target, _foe_ids()[0], "on the target")
	_play_to(_tick_of(_added_effect(FANGS), used, 1))
	_land(FANGS)
	assert_eq(cuts.cuts.size(), 2, "the second at the second cut")
	if cuts.cuts.size() == 2:
		assert_lt(cuts.cuts[0].x * cuts.cuts[0].y * cuts.cuts[1].x * cuts.cuts[1].y, 0.0, "crossed")
	var crossed: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = _drawer().middle_of(_foe_ids()[0])
	var mx: int = roundi(middle.x)
	var my: int = roundi(middle.y)
	assert_gt(_lit(crossed, Rect2i(mx - 10, my - 8, 7, 5)), 1, "a cut through the top left")
	assert_gt(_lit(crossed, Rect2i(mx + 4, my - 8, 7, 5)), 1, "and one through the top right")
	assert_gt(_bright(crossed, _about(_foe_ids()[0], 10)), 6, "hot")
	var sparks: int = _drawer().sparks()
	_hold_for(0.25)
	assert_gt(_drawer().sparks(), 0, "drops fall from it")
	var middling: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(
		_lit(middling, _about(_foe_ids()[0], 10), [_tone().colour]), 6, "then the class colour"
	)
	_hold_for(0.17)
	var later: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(later, _about(_foe_ids()[0], 10), [_tone().dim]), 6, "then dim")
	var lying := Rect2i(roundi(target.position.x) - 30, _floor_row() - 1, 60, 1)
	assert_gt(_lit(later, lying), 0, "drops lie on the floor")
	assert_gt(sparks, 0, "a spray at the second cut")
	assert_true(_drawer().acts().has(cross), "the cross is there at 0.4 s")
	_hold_for(0.2)
	assert_false(_drawer().acts().has(cross), "and gone after 0.6 s")
	_strike(FANGS, _foe_ids()[1])
	assert_eq(_acts_of(&"cross").size(), 1, "a cross on the second")
	_fell(_foe_ids()[1])
	_hold_for(0.05)
	assert_eq(_acts_of(&"cross").size(), 0, "it goes with the target when it dies")


# --- R3 ------------------------------------------------------------------------


func test_r3_fangs_augments() -> void:
	var twice: AbilityEffect = _added_effect(FANGS)
	var third: AbilityEffect = _added_effect(FANGS, &"third_fang")
	_hold([&"third_fang"])
	var used: int = _sim.tick
	_strike(FANGS)
	_play_to(_tick_of(twice, used, 1))
	_land(FANGS)
	_play_to(_tick_of(third, used))
	var cross: ClassDrawer.Act = _sole(&"cross")
	if cross == null:
		return
	var cuts: RogueFangs.Cuts = _shape_of(cross) as RogueFangs.Cuts
	_land(FANGS, &"third_fang")
	assert_eq(cuts.cuts.size(), 3, "Third Fang: a third cut at its landing")
	if cuts.cuts.size() == 3:
		assert_eq(cuts.cuts[2].y, 0.0, "level")
	var level: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = _drawer().middle_of(_foe_ids()[0])
	var row := Rect2i(roundi(middle.x) - 11, roundi(middle.y), 23, 1)
	assert_gt(_bright(level, row), 15, "through the cross")
	_hold([&"third_fang", &"flurry"])
	used = _sim.tick
	_strike(FANGS)
	cross = _sole(&"cross")
	if cross == null:
		return
	cuts = _shape_of(cross) as RogueFangs.Cuts
	var flurry: AbilityEffect = _added_effect(FANGS, &"flurry")
	_play_to(_tick_of(twice, used, 1))
	_land(FANGS)
	_play_to(_tick_of(third, used))
	_land(FANGS, &"third_fang")
	var angles: Dictionary[float, bool] = {}
	for i: int in flurry.repeats:
		_play_to(_tick_of(flurry, used, i))
		assert_true(_drawer().acts().has(cross), "the cross is there for flurry cut %d" % i)
		var sparks: int = _drawer().sparks()
		var count: int = cuts.cuts.size()
		_land(FANGS, &"flurry")
		assert_gt(_drawer().sparks(), sparks, "a spark with flurry cut %d" % i)
		assert_eq(cuts.cuts.size(), count + 1, "Flurry: a cut at landing %d" % i)
		var cut: Vector4 = cuts.cuts[cuts.cuts.size() - 1]
		angles[snappedf(atan2(cut.y, cut.x), 0.01)] = true
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_bright(drawn, _about(_foe_ids()[0], 8)), 2, "drawn at landing %d" % i)
	assert_eq(cuts.cuts.size(), 7, "Flurry: four cuts at four landings, after three")
	assert_eq(angles.size(), 4, "each at another angle")
	var short: Vector4 = cuts.cuts[cuts.cuts.size() - 1]
	assert_lt(Vector2(short.x, short.y).length(), 7.0, "short")
	_hold([&"deep_cuts"])
	_strike(FANGS)
	cross = _sole(&"cross")
	if cross == null:
		return
	var bleed: float = _added_effect(FANGS, &"deep_cuts").seconds
	var ends: int = _sim.tick + Combatant.seconds_to_ticks(bleed)
	assert_eq(cross.end_tick, ends, "Deep Cuts: the cross lasts the bleed's ticks")
	_play_to(ends - 1)
	assert_true(_drawer().acts().has(cross), "still there as the bleed ends")
	assert_gt(_drawer().sparks(), 0, "still dripping")
	_play_into(ends)
	assert_false(_drawer().acts().has(cross), "and gone with it")


# --- R4 ------------------------------------------------------------------------


func test_r4_fan_of_knives() -> void:
	var rogue: CharacterSprite = _world.character(_user)
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	var toward: float = _toward_foes()
	_hold()
	_use(FAN, -2, [_foe_ids()[0], _foe_ids()[1]])
	var fan: ClassDrawer.Act = _sole(&"fan")
	var floor_act: ClassDrawer.Act = _sole(&"floor")
	if fan == null or floor_act == null:
		return
	var knives: RogueKnives.Fan = _shape_of(fan) as RogueKnives.Fan
	assert_eq(knives.from.size(), 6, "five knives, and one for the second struck")
	var in_target: int = 0
	var in_floor: int = 0
	var in_second: int = 0
	for i: int in knives.from.size():
		assert_almost_eq(knives.from[i].x, rogue.position.x, 10.0, "knife %d leaves the Rogue" % i)
		in_floor += 1 if knives.into[i] == -1 else 0
		in_target += 1 if knives.into[i] == _foe_ids()[0] else 0
		in_second += 1 if knives.into[i] == _foe_ids()[1] else 0
	assert_eq(in_target, 3, "three end in the target")
	assert_eq(in_floor, 2, "two in the floor")
	assert_eq(in_second, 1, "a second enemy struck within the radius takes one")
	_hold_for(0.05)
	var flying: Dictionary[Vector2i, Color] = await _snap()
	var path: Rect2i = _over_floor(rogue.position.x, target.position.x, 40, -4)
	assert_gt(_lit(flying, path, [Color.WHITE]), 1, "short hot streaks in the air")
	_hold_for(0.35)
	var stuck: Dictionary[Vector2i, Color] = await _snap()
	assert_gte(
		_lit(stuck, _about(_foe_ids()[0]), [_tone().hot]), 3, "three hot edges in the target"
	)
	assert_gt(_lit(stuck, _about(_foe_ids()[0]), [_tone().dim]), 3, "with dim hilts")
	var floored: RogueKnives.Floor = _shape_of(floor_act) as RogueKnives.Floor
	assert_eq(floor_act.at.y, _floor_y(), "on the room's floor")
	for x: float in floored.x:
		assert_gt((target.position.x - x) * toward, 0.0, "short of the target")
		assert_gt((x - rogue.position.x) * toward, 0.0, "past the Rogue")
		assert_gt(_lit(stuck, Rect2i(roundi(x) - 4, _floor_row() - 8, 8, 8)), 2, "stuck")
	_hold_for(1.1)
	var late: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(late, _about(_foe_ids()[0]), [_tone().dim]), 3, "still in it at 1.5 s")
	_hold_for(0.4)
	var after: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(after, _about(_foe_ids()[0]), [_tone().dim]), 0, "gone after 1.5 s")
	assert_true(_drawer().acts().has(floor_act), "the floor's knives stay")
	_hold_for(0.4)
	assert_false(_drawer().acts().has(floor_act), "for 2 s")
	_strike(FAN, _foe_ids()[1])
	_hold_for(0.4)
	_fell(_foe_ids()[1])
	_hold_for(0.05)
	var dead: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(
		_lit(dead, _about(_foe_ids()[1], 8), [_tone().dim]), 0, "they go with a target that dies"
	)


# --- R5 ------------------------------------------------------------------------


func test_r5_knives_augments() -> void:
	_hold([&"more_knives"])
	var used: int = _sim.tick
	_strike(FAN)
	_play_to(_tick_of(_added_effect(FAN, &"more_knives"), used))
	var fan: ClassDrawer.Act = _sole(&"fan")
	var floor_act: ClassDrawer.Act = _sole(&"floor")
	if fan == null or floor_act == null:
		return
	_land(FAN, &"more_knives")
	var fans: Array[ClassDrawer.Act] = _acts_of(&"fan")
	assert_eq(fans.size(), 2, "More Knives: a second fan at its landing")
	if fans.size() == 2:
		var second: RogueKnives.Fan = _shape_of(fans[1]) as RogueKnives.Fan
		assert_eq(second.from.size(), 5, "five more knives")
	var floored: RogueKnives.Floor = _shape_of(floor_act) as RogueKnives.Floor
	assert_eq(floored.x.size(), 4, "two more of them in the floor")
	_hold([&"more_knives", &"knives_in_the_floor"])
	_strike(FAN)
	floor_act = _sole(&"floor")
	if floor_act == null:
		return
	var patch: AbilityEffect = _added_effect(FAN, &"knives_in_the_floor")
	var last: int = _tick_of(patch, _sim.tick, patch.repeats - 1)
	assert_eq(floor_act.end_tick, last + RogueLook.PAST_LAST, "Knives in the Floor: the patch's")
	floored = _shape_of(floor_act) as RogueKnives.Floor
	_hold_for(0.5)
	var low := Rect2i(roundi(floor_act.at.x) - 40, _floor_row() - 16, 80, 16)
	var quiet: Dictionary[Vector2i, Color] = await _snap()
	_land(FAN, &"knives_in_the_floor")
	var flash: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_bright(flash, low), _bright(quiet, low) + 6, "hot at a landing, a cut rising")
	_play_to(last)
	assert_true(_drawer().acts().has(floor_act), "the knives stay past their 2 s")
	var still: Dictionary[Vector2i, Color] = await _snap()
	_land(FAN, &"knives_in_the_floor")
	var last_flash: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_bright(last_flash, low), _bright(still, low) + 6, "hot at its last landing too")
	_play_into(floor_act.end_tick)
	assert_false(_drawer().acts().has(floor_act), "and gone with the patch")


# --- R6 ------------------------------------------------------------------------


func test_r6_shadowstep() -> void:
	var rogue: CharacterSprite = _world.character(_user)
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	var toward: float = _toward_foes()
	var place: Vector2 = rogue.position
	_hold()
	_strike(STEP_ID)
	var step: ClassDrawer.Act = _sole(&"step")
	if step == null:
		return
	var smoke: RogueStep.Smoke = _shape_of(step) as RogueStep.Smoke
	_hold_for(0.05)
	var puffing: Dictionary[Vector2i, Color] = await _snap()
	var round_rogue := Rect2i(roundi(place.x) - 10, _floor_row() - 40, 20, 38)
	assert_gt(_lit(puffing, round_rogue), 12, "smoke at the Rogue")
	assert_gt((smoke.streak_to - target.position.x) * toward, 0.0, "the streak ends behind it")
	assert_lt(absf(smoke.streak_to - target.position.x), 20.0, "just behind")
	_hold_for(0.07)
	var running: Dictionary[Vector2i, Color] = await _snap()
	var line: Rect2i = _over_floor(place.x, smoke.streak_to, 1, -4)
	assert_gt(_lit(running, line), line.size.x * 0.6, "a red streak along the floor")
	var there := Rect2i(roundi(smoke.streak_to) - 10, _floor_row() - 40, 20, 38)
	assert_gt(_lit(running, there, [_tone().colour, _tone().dim]), 4, "smoke")
	_hold_for(0.4)
	var sparks: int = _drawer().sparks()
	_land(STEP_ID)
	var stab: ClassDrawer.Act = _sole(&"stab")
	if stab == null:
		return
	assert_gt(_drawer().sparks(), sparks + 4, "drops spray at the stab")
	var stabbed: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = _drawer().middle_of(_foe_ids()[0])
	var behind := Rect2i(
		roundi(middle.x + toward * 3.0) - (0 if toward > 0 else 9), roundi(middle.y) - 6, 9, 8
	)
	var before := Rect2i(
		roundi(middle.x - toward * 12.0) - (0 if toward > 0 else 9), roundi(middle.y) - 6, 9, 8
	)
	assert_gt(_bright(stabbed, behind), 3, "a hot line into the target from behind")
	assert_eq(_bright(stabbed, before), 0, "not from the Rogue's side")
	assert_almost_eq(rogue.position.x, place.x, 2.0, "the Rogue's sprite where it was")
	assert_true(rogue.visible, "and visible")


# --- R7 ------------------------------------------------------------------------


func test_r7_shadowsteps_augments() -> void:
	_hold([&"cull"])
	_strike(STEP_ID)
	_land(STEP_ID)
	_land(STEP_ID, &"cull")
	var stab: ClassDrawer.Act = _sole(&"stab")
	if stab == null:
		return
	var lines: RogueStep.Stab = _shape_of(stab) as RogueStep.Stab
	assert_gte(lines.culled, 0.0, "Cull: a second line")
	_hold_for(0.1)
	var hot: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(hot, _about(_foe_ids()[0], 20), [Color.WHITE]), 0, "hot, its target standing")
	_hold([&"cull"])
	var second: int = _foe_ids()[1]
	_strike(STEP_ID, second)
	_land(STEP_ID, &"", second)
	_battle.combatant(second).health = 0
	var stood: float = _battle.combatant(second).x
	var culled: Array[SimEvent] = _reaching(_landing(STEP_ID, &"cull", stood), second)
	culled.append(SimEvent.new(SimEvent.Kind.DIED, _sim.tick, second, -1))
	_hear(culled)
	_hold_for(0.1)
	var white: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(white, _about(second, 20), [Color.WHITE]), 8, "white when its target died")
	_hold([&"throat_cut", &"twist_the_knife"])
	_strike(STEP_ID)
	_land(STEP_ID)
	assert_gt(await _along_stab(0.0), 9, "the stab's line lies along the target")
	assert_lt(await _along_stab(PI * 0.5), 6, "not down it")
	_hold_for(0.5)
	_land(STEP_ID, &"twist_the_knife")
	_hold_for(0.1)
	assert_gt(await _along_stab(PI * 0.5), 9, "Twist the Knife: turned a quarter at its landing")
	assert_lt(await _along_stab(0.0), 6, "no longer along it")
	_hold([&"slip_away", &"smoke_bomb"])
	_strike(STEP_ID)
	var trail: ClassDrawer.Act = _sole(&"trail")
	var dodge: float = _added_effect(STEP_ID, &"slip_away").seconds
	var ends: int = _sim.tick + Combatant.seconds_to_ticks(dodge)
	if trail != null:
		assert_eq(trail.end_tick, ends, "Slip Away: for the dodge's ticks")
	_land(STEP_ID, &"smoke_bomb")
	var haze: ClassDrawer.Act = _sole(&"haze")
	if haze == null:
		return
	assert_almost_eq(haze.reach, 2.0 * World.TILE, 0.01, "Smoke Bomb: across its radius")
	_hold_for(0.3)
	var hanging: Dictionary[Vector2i, Color] = await _snap()
	var x: int = roundi(haze.at.x)
	var left := Rect2i(x - roundi(haze.reach) - 4, _floor_row() - 12, roundi(haze.reach) - 8, 12)
	var right := Rect2i(x + 12, _floor_row() - 12, roundi(haze.reach) - 8, 12)
	assert_gt(_lit(hanging, left), 4, "smoke low on one side")
	assert_gt(_lit(hanging, right), 4, "and the other")
	var rogue: CharacterSprite = _world.character(_user)
	var off := Rect2i(roundi(rogue.position.x) - 14, roundi(rogue.position.y) - 30, 28, 28)
	assert_gt(_lit(hanging, off), 3, "smoke trails off the Rogue")
	_hold_for(1.0)
	assert_true(_drawer().acts().has(haze), "the smoke hangs")
	_hold_for(0.25)
	assert_false(_drawer().acts().has(haze), "for 1.5 s")
	if trail == null:
		return
	_play_to(ends - 1)
	assert_true(_drawer().acts().has(trail), "the trail lasts the dodge")
	_play_into(ends)
	assert_false(_drawer().acts().has(trail), "and goes with it")


## How many bright pixels lie along the stab's line into the first monster, from 11 pixels behind
## its middle to 2 before it, turned by [param turn] about the middle, away from the Rogue.
func _along_stab(turn: float) -> int:
	var f: float = _toward_foes()
	var middle: Vector2 = _drawer().middle_of(_foe_ids()[0])
	var behind: Vector2 = middle + Vector2(f * 11.0, -3.0).rotated(f * turn)
	var before: Vector2 = middle + Vector2(-f * 2.0, 1.0).rotated(f * turn)
	return _lit_along(await _snap(), behind, before, [_tone().hot, Color.WHITE])


# --- R8 ------------------------------------------------------------------------


func test_r8_red_thread() -> void:
	var rogue: CharacterSprite = _world.character(_user)
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	_hold()
	var tear: int = _tick_of(_added_effect(THREAD), _sim.tick)
	_strike(THREAD)
	var thread: ClassDrawer.Act = _sole(&"thread")
	if thread == null:
		return
	assert_almost_eq(thread.from.x, rogue.position.x, 10.0, "from the Rogue's hand")
	assert_eq(thread.at, _drawer().middle_of(_foe_ids()[0]), "to the target")
	_hold_for(0.3)
	var hooked: Dictionary[Vector2i, Color] = await _snap()
	var between: Rect2i = _over_floor(rogue.position.x, target.position.x, 40, -8)
	assert_gt(_lit(hooked, between, [_tone().colour]), 8, "a line between them")
	assert_gt(_drawer().sparks(), 0, "drops fall from along it")
	var ends: Vector2 = Vector2(thread.from.x, thread.at.x)
	target.position.x += 6.0
	rogue.position.x -= 3.0
	_hold_for(0.02)
	assert_almost_eq(thread.at.x - ends.y, 6.0, 1.5, "its end follows the target")
	assert_almost_eq(thread.from.x - ends.x, -3.0, 1.5, "and the Rogue")
	_hold_for(0.5)
	assert_true(_drawer().acts().has(thread), "it stays to the tearing out")
	_play_to(tear)
	_land(THREAD)
	var torn: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(torn, between, [Color.WHITE]), 8, "taut and white at the landing")
	_hold_for(0.1)
	assert_true(_drawer().acts().has(thread), "whipping back")
	_hold_for(0.27)
	assert_false(_drawer().acts().has(thread), "and gone within 0.4 s")
	_strike(THREAD, _foe_ids()[1])
	assert_eq(_acts_of(&"thread").size(), 1, "a thread to the second")
	_fell(_foe_ids()[1])
	_hold_for(0.05)
	assert_eq(_acts_of(&"thread").size(), 0, "it ends when the target dies")


# --- R9 ------------------------------------------------------------------------


func test_r9_threads_augments() -> void:
	var rogue: CharacterSprite = _world.character(_user)
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	var between: Rect2i = _over_floor(rogue.position.x, target.position.x, 40, -8)
	_hold([&"barbed"])
	_strike(THREAD)
	for i: int in 3:
		_hold_for(0.3)
		var quiet: Dictionary[Vector2i, Color] = await _snap()
		_land(THREAD, &"barbed")
		var barbs: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_bright(barbs, between), _bright(quiet, between) + 5, "Barbed: hot at %d" % i)
	_hold([&"barbed", &"rip"])
	var used: int = _sim.tick
	_strike(THREAD)
	var thread: ClassDrawer.Act = _sole(&"thread")
	if thread == null:
		return
	_play_to(_tick_of(_added_effect(THREAD), used))
	_land(THREAD)
	_play_to(_tick_of(_added_effect(THREAD, &"rip"), used))
	assert_true(_drawer().acts().has(thread), "kept for its Rip")
	_hold_for(1.0)  # the drops of the tearing out are gone
	var sparks: int = _drawer().sparks()
	_land(THREAD, &"rip")
	assert_gt(_drawer().sparks(), sparks + 3, "Rip: a second spray at its landing")
	var tug: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_bright(tug, _about(_foe_ids()[0], 14)), 4, "and a tug")
	_drawer().clear()
	await _check_tangle()
	_hold([&"longer_thread"])
	used = _sim.tick
	_strike(THREAD)
	_play_to(_tick_of(_added_effect(THREAD), used))
	_land(THREAD)
	_land(THREAD, &"longer_thread")
	var bleed: ClassDrawer.Act = _sole(&"bleed")
	if bleed == null:
		return
	var seconds: float = _added_effect(THREAD, &"longer_thread").seconds
	var ends: int = _sim.tick + Combatant.seconds_to_ticks(seconds)
	assert_eq(bleed.end_tick, ends, "Longer Thread: the bleed's ticks")
	_play_to(ends - 1)
	var drops: Dictionary[Vector2i, Color] = await _snap()
	var under := Rect2i(roundi(target.position.x) - 8, _floor_row() - 30, 16, 30)
	assert_gt(_lit(drops, under), 0, "drops at the target to the end")
	_play_into(ends)
	assert_false(_drawer().acts().has(bleed), "then no more")


## Tangle: a thin thread from the target to another enemy it reached, none to one out of reach.
func _check_tangle() -> void:
	var battle: Battle = _battle
	var near: Combatant = battle.combatant(_foe_ids()[1])
	var aimed: Combatant = battle.combatant(_foe_ids()[0])
	for far: float in [1.0, 5.0]:
		near.x = aimed.x + far
		_hold([&"snare", &"tangle"])
		var slowed: SimEvent = _by_hero(SimEvent.Kind.STATUS_BEGAN, THREAD, _foe_ids()[1])
		slowed.status = AbilityEffect.Status.SLOWED
		var own: SimEvent = _by_hero(SimEvent.Kind.STATUS_BEGAN, THREAD)
		own.status = AbilityEffect.Status.SLOWED
		_hear([_by_hero(SimEvent.Kind.ABILITY_USED, THREAD), own, slowed])
		var thread: ClassDrawer.Act = _sole(&"thread")
		if thread == null:
			return
		var tangle: RogueThread.Hooked = _shape_of(thread) as RogueThread.Hooked
		if far < 1.5:
			assert_eq(tangle.tangled, PackedInt32Array([_foe_ids()[1]]), "Tangle: a thread to it")
			var drawn: Dictionary[Vector2i, Color] = await _snap()
			var a: Vector2 = _drawer().middle_of(_foe_ids()[0])
			var b: Vector2 = _drawer().middle_of(_foe_ids()[1])
			var spot: Vector2 = a.lerp(b, 0.5)
			var at := Rect2i(roundi(spot.x) - 2, roundi(spot.y) - 2, 5, 5)
			assert_gt(_lit(drawn, at, [_tone().dim]), 0, "drawn between them")
		else:
			assert_eq(tangle.tangled.size(), 0, "none to one out of reach")
		_drawer().clear()


# --- R10 -----------------------------------------------------------------------


func test_r10_what_waits_ends_with_the_fight() -> void:
	_hold(_every_node(_class))
	for ability: StringName in _four:
		_strike(ability)
	_land(STEP_ID, &"smoke_bomb")
	_hold_for(0.05)
	var cross: ClassDrawer.Act = _sole(&"cross")
	var fan: ClassDrawer.Act = _sole(&"fan")
	var step: ClassDrawer.Act = _sole(&"step")
	for look: StringName in [&"thread", &"floor", &"haze", &"trail"]:
		assert_eq(_acts_of(look).size(), 1, "%s shows" % look)
	_hear_the_end()
	for look: StringName in [&"thread", &"floor", &"haze", &"trail"]:
		assert_eq(_acts_of(look).size(), 0, "%s ends with the fight" % look)
	assert_true(_drawer().acts().has(fan), "a knife in the air plays out")
	assert_true(_drawer().acts().has(cross), "a cut begun plays out")
	assert_true(_drawer().acts().has(step), "a streak begun plays out")
	_hold_for(3.0)
	assert_eq(_drawer().acts().size(), 0, "then all is gone")


## Red Thread's tearing out kills the last monster: it is drawn though the fight is over.
func test_r10_the_landing_that_ends_the_fight_is_drawn() -> void:
	var used: SimEvent = _cast(THREAD)
	var thread: ClassDrawer.Act = _sole(&"thread")
	_play_to(_tick_of(_added_effect(THREAD), used.tick) - 1)
	_last_left(used.target_id)
	_play_into(_sim.tick + 1)
	assert_null(_battle, "the tearing out ended the fight")
	assert_true(_drawer().acts().has(thread), "the thread is still drawn")
	var hooked: RogueThread.Hooked = _shape_of(thread) as RogueThread.Hooked
	assert_gte(hooked.torn if hooked != null else -INF, 0.0, "torn out")
