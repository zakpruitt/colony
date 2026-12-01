extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/147-the-rangers-abilities-drawn/spec.md, one per requirement (R11
## is the lane's measurement, R12 Zak's reading of the pages).
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation with a Ranger in
## the Mage's place, steps it into a real fight of two or more monsters that cannot fall, and
## tells the world the Ranger's uses and landings by hand, stamped with the simulation's tick, then
## shows frames with no tick stepped unless a test says so. A later landing is told with the blow
## or status that follows it in its tick, as the simulation tells it: one with none reached no
## one. R1 and R10 let the Ranger use its abilities in the fight itself.

const SEED: int = 147
const FIGHT_LIMIT: int = 20_000
const RANGER: StringName = &"ranger"
const LONGSHOT: StringName = &"longshot"
const VOLLEY: StringName = &"skyward_volley"
const POUNCE: StringName = &"pounce"
const SNARE: StringName = &"thornsnare"
const FOUR: Array[StringName] = [LONGSHOT, VOLLEY, POUNCE, SNARE]
## Ticks a use is watched for in R1: its later landings are all in by then.
const WATCH_TICKS: int = 40
## A fighter's shoulder, as a share of its picture's height above its feet (and a floating
## monster's hover).
const SHOULDER: float = 0.75

var _ranger: int = -1


func before_each() -> void:
	_sim = Simulation.new(SEED)
	var hero: Hero = stand_in(_sim.party, RANGER, MAGE_PLACE)
	_sim.party.artifacts.assign([RANGER])
	hero.set_talents(_every_node(RANGER))
	_ranger = hero.id
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	var two: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 2
	step_until(_sim, two, FIGHT_LIMIT)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
	_frame(0)
	_frame(1)
	_quiet_ranger()
	_tick_by(WATCH_TICKS)  # a use already winding up comes and goes
	_drawer().clear()


# --- Helpers -------------------------------------------------------------------


func _drawer() -> RangerDrawer:
	return _world.class_drawers.drawer(RANGER) as RangerDrawer


## An event of [param kind] from the Ranger at [param target] (-2: the first monster), of
## [param ability], now.
func _rangers(
	kind: SimEvent.Kind, ability: StringName, target: int = -2, amount: int = 0
) -> SimEvent:
	var at: int = _monster_id(0) if target == -2 else target
	var event := SimEvent.new(kind, _sim.tick, _ranger, at, amount)
	event.ability_id = ability
	return event


## Tells the world [param events] and shows a frame.
func _ranger_hears(events: Array[SimEvent]) -> void:
	_sim._events.append_array(events)
	_frame(0)


## The Ranger uses [param ability] on [param target] (-2: the first monster).
func _use(ability: StringName, target: int = -2) -> void:
	_ranger_hears([_rangers(SimEvent.Kind.ABILITY_USED, ability, target)])


## The Ranger holds its four abilities and [param augments] (as "ability.augment" node ids), as
## a fight begins.
func _hold(augments: Array[StringName]) -> void:
	var nodes: Array[StringName] = FOUR.duplicate()
	nodes.append_array(augments)
	_sim.party.hero(_ranger).set_talents(nodes)
	_ranger_hears([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])


## [param ability] as the Ranger holds it now.
func _held(ability: StringName) -> AbilityDef:
	var def: AbilityDef = Content.ability(ability)
	var held: Array[StringName] = _sim.party.hero(_ranger).talents()
	var augments: Array[StringName] = []
	for each: AugmentDef in def.augments:
		if held.has(AbilityTree.node_of(ability, each.id)):
			augments.append(each.id)
	return def.augmented(augments)


## The index, among [param ability]'s effects as the Ranger holds it, of [param augment]'s first
## added effect; for &"" its own first effect that comes later.
func _index(ability: StringName, augment: StringName) -> int:
	var def: AbilityDef = Content.ability(ability)
	if augment == &"":
		for i: int in def.effects.size():
			if def.effects[i].comes_later():
				return i
		return -1
	var index: int = def.effects.size()
	var held: Array[StringName] = _sim.party.hero(_ranger).talents()
	for each: AugmentDef in def.augments:
		if each.id == augment:
			return index
		if held.has(AbilityTree.node_of(ability, each.id)):
			index += each.adds.size()
	return -1


## A later landing of the Ranger's [param ability], the effect [param augment] adds (&"": its
## own), at [param x] tiles (NAN: the first monster's place), its radius as the Ranger holds it.
func _lands(ability: StringName, augment: StringName, x: float = NAN) -> SimEvent:
	var index: int = _index(ability, augment)
	var at: float = _x_of(0) if is_nan(x) else x
	var event: SimEvent = _effect_landed(_sim, _ranger, ability, index, at)
	var effects: Array[AbilityEffect] = _held(ability).effects
	event.radius = effects[index].radius if index >= 0 and index < effects.size() else 0.0
	return event


## A later landing as [method _lands] has it, then what it does to fighter [param on] (-2: the
## first monster): a blow, or for an effect that puts on a status, the status beginning.
func _landing_on(
	ability: StringName, augment: StringName, x: float = NAN, on: int = -2
) -> Array[SimEvent]:
	var landing: SimEvent = _lands(ability, augment, x)
	var effects: Array[AbilityEffect] = _held(ability).effects
	var effect: AbilityEffect = effects[landing.target_id]
	var kind: SimEvent.Kind = SimEvent.Kind.HIT
	if effect.does == AbilityEffect.Does.STATUS:
		kind = SimEvent.Kind.STATUS_BEGAN
	var named: StringName = ability if kind == SimEvent.Kind.STATUS_BEGAN else &""
	var reached: SimEvent = _rangers(kind, named, on, 5)
	reached.status = effect.status if kind == SimEvent.Kind.STATUS_BEGAN else -1
	return [landing, reached]


## The Ranger's later landing reaches the first monster (or [param on]), heard now.
func _land(ability: StringName, augment: StringName, x: float = NAN, on: int = -2) -> void:
	_ranger_hears(_landing_on(ability, augment, x, on))


## A howl or blossom of the Ranger's lands on every living ally, heard now.
func _land_on_allies(ability: StringName, augment: StringName) -> void:
	var x: float = _sim.expedition.battle.combatant(_ranger).x
	var events: Array[SimEvent] = []
	for hero: Combatant in _living_heroes():
		var told: Array[SimEvent] = _landing_on(ability, augment, x, hero.id)
		if events.is_empty():
			events.append(told[0])
		events.append(told[1])
	_ranger_hears(events)


## The Ranger uses none of its four abilities for the rest of the fight.
func _quiet_ranger() -> void:
	var fighter: Combatant = _sim.expedition.battle.combatant(_ranger)
	for id: StringName in FOUR:
		fighter.action_ready_tick[id] = _sim.tick + 100_000


## Steps [param ticks] ticks, one a frame, so no frame is a stall.
func _tick_by(ticks: int) -> void:
	for i: int in ticks:
		_frame(1)


## What the Ranger's drawer worked out for [param act].
func _shape(act: ClassDrawer.Act) -> RefCounted:
	return _drawer().shape_of(act)


## The one act of [param look] showing, or null (and a failed assert) for none or more.
func _one(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _acts(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


func _monster_id(index: int) -> int:
	var monsters: Array[Combatant] = _sim.expedition.battle.monsters
	return monsters[mini(index, monsters.size() - 1)].id


func _x_of(index: int) -> float:
	var monsters: Array[Combatant] = _sim.expedition.battle.monsters
	return monsters[mini(index, monsters.size() - 1)].x


## The Ranger's facing: 1 toward the monsters' side.
func _facing() -> float:
	var ranger: CharacterSprite = _world.character(_ranger)
	return signf(_world.character(_monster_id(0)).position.x - ranger.position.x)


func _floor_y() -> float:
	return WorldPlaces.fight_line(_sim.expedition)


## Shows frames for [param seconds], no tick stepped.
func _show_for_seconds(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


## The acts of [param look] the Ranger's drawer shows.
func _acts(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _drawer().acts():
		if act.look == look:
			found.append(act)
	return found


## The drawer draws once more and is read: every pixel it put, by place.
func _drawing() -> Dictionary[Vector2i, Color]:
	var drawer: RangerDrawer = _drawer()
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


## How many pixels of [param drawn] lie in [param box], of [param colour] (any, when transparent).
static func _pixels(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colour: Color = Color(0, 0, 0, 0)
) -> int:
	var count: int = 0
	for place: Vector2i in drawn:
		if box.has_point(place) and (colour.a == 0.0 or drawn[place] == colour):
			count += 1
	return count


## The box round fighter [param id]'s middle, where an arrow stands in it.
func _round(id: int) -> Rect2i:
	var middle: Vector2 = _drawer().middle_of(id)
	return Rect2i(roundi(middle.x) - 16, roundi(middle.y) - 15, 32, 30)


## The box [param tall] pixels over the floor across [param act]'s reach and [param spare] more.
func _over_floor(act: ClassDrawer.Act, spare: int, tall: int) -> Rect2i:
	var left: int = roundi(act.at.x - act.reach) - spare
	return Rect2i(left, roundi(_floor_y()) - tall, roundi(act.reach * 2.0) + 1 + spare * 2, tall)


## The box [param tall] pixels over the floor from x [param a] to [param b], [param spare] wider.
func _between(a: float, b: float, tall: int, spare: int) -> Rect2i:
	var left: int = roundi(minf(a, b))
	return Rect2i(left, roundi(_floor_y()) - tall, roundi(absf(b - a)) + spare, tall)


## The tick a patch laid now lands for the last time.
func _last_landing(patch: AbilityEffect) -> int:
	var every: int = Combatant.seconds_to_ticks(patch.every)
	return _sim.tick + Combatant.seconds_to_ticks(patch.delay) + (patch.repeats - 1) * every


## The living fighters of the heroes' side.
func _living_heroes() -> Array[Combatant]:
	var found: Array[Combatant] = []
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.is_alive():
			found.append(hero)
	return found


func _tone() -> DeepglowTone:
	return Deepglow.of_class(RANGER)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_drawer_takes_all_four() -> void:
	assert_eq(_drawer().abilities(), FOUR, "the Ranger's drawer takes its four")
	for id: StringName in FOUR:
		assert_true(_world.class_drawers.takes(id), "%s is taken" % id)
	var battle: Battle = _sim.expedition.battle
	var fighter: Combatant = battle.combatant(_ranger)
	for hero: Combatant in battle.heroes:
		if hero.id != _ranger:
			hero.abilities = []
	for monster: Combatant in battle.monsters:
		monster.damage = 1
	var spells: SpellEffects = _fx.spell_effects
	var rings: AbilityEffects = _fx.ability_effects
	for each: StringName in FOUR:
		fighter.action_ready_tick[each] = battle.tick + 100_000
	_tick_by(WATCH_TICKS)
	_show_for_seconds(1.0)
	assert_eq(spells.live(), 0, "no other hero's spell still to come")
	for id: StringName in FOUR:
		for other: StringName in FOUR:
			fighter.action_ready_tick[other] = battle.tick + (0 if other == id else 100_000)
		var drawn: int = _drawer().drawn(id)
		var bursts: int = 0
		var particles: int = 0
		var ringed: int = 0
		var marked: int = 0
		var most: int = 0
		for i: int in WATCH_TICKS:
			_frame(1)
			particles += spells.live()
			ringed += rings.rings().size()
			for node: Node2D in _world.fx.nodes(LaterEffects.BUDGET):
				var flash: bool = node is FxParticle and (node as FxParticle).kind == &"later_flash"
				bursts += 1 if node is FxRing or flash else 0
			for mark: LaterEffects.Mark in _world.later_effects.shown():
				marked += 1 if mark.ability_id == id else 0
			var live: int = 0
			for act: ClassDrawer.Act in _drawer().acts():
				live += 1 if act.ability_id == id else 0
			most = maxi(most, live)
		assert_gt(_drawer().drawn(id), drawn, "%s: the drawer drew it" % id)
		assert_eq(particles, 0, "%s: no spell particle" % id)
		assert_eq(ringed, 0, "%s: no use ring" % id)
		assert_eq(marked, 0, "%s: no plain mark" % id)
		assert_eq(bursts, 0, "%s: no plain burst" % id)
		assert_between(most, 1, 4, "%s: a few acts at once with every node" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_longshot() -> void:
	var ranger: CharacterSprite = _world.character(_ranger)
	var target: CharacterSprite = _world.character(_monster_id(0))
	_hold([])
	_ranger_hears([_rangers(SimEvent.Kind.ABILITY_STARTED, LONGSHOT, -2, 8)])
	assert_eq(_acts(&"nock").size(), 1, "a point at the bow in the wind-up")
	var box := Rect2i(roundi(ranger.position.x) - 16, roundi(ranger.position.y) - 28, 32, 28)
	var early: Dictionary[Vector2i, Color] = await _drawing()
	var hot_early: int = _pixels(early, box, _tone().hot) + _pixels(early, box, Color.WHITE)
	assert_gt(hot_early, 0, "hot at the bow")
	_show_for_seconds(0.6)
	var late: Dictionary[Vector2i, Color] = await _drawing()
	var hot_late: int = _pixels(late, box, _tone().hot) + _pixels(late, box, Color.WHITE)
	assert_gt(hot_late, hot_early, "and it grows")
	_use(LONGSHOT)
	assert_eq(_acts(&"nock").size(), 0, "the point leaves the string at the use")
	var shot: ClassDrawer.Act = _one(&"shot")
	if shot == null:
		return
	assert_almost_eq(shot.from.x, ranger.position.x, 14.0, "a streak from the Ranger's bow")
	assert_almost_eq(shot.at.x, target.position.x, 6.0, "to the target")
	assert_lt(shot.from.y, ranger.position.y, "off the ground")
	var path := Rect2i(
		roundi(minf(shot.from.x, shot.at.x)) + 4,
		roundi(minf(shot.from.y, shot.at.y)) - 2,
		roundi(absf(shot.at.x - shot.from.x)) - 16,
		roundi(absf(shot.at.y - shot.from.y)) + 4
	)
	_show_for_seconds(0.05)
	var crossing: Dictionary[Vector2i, Color] = await _drawing()
	var lit: int = _pixels(crossing, path, Color.WHITE) + _pixels(crossing, path, _tone().hot)
	assert_gt(lit, 10, "the streak crosses in under 0.1 s")
	var leaves: RangerLongshot.Shot = _shape(shot) as RangerLongshot.Shot
	assert_eq(leaves.leaves.size(), 12, "a dozen leaves")
	for leaf: Vector4 in leaves.leaves:
		var along: float = (leaf.x - shot.from.x) / (shot.at.x - shot.from.x)
		assert_between(along, 0.0, 1.0, "each begins along the path")
	var arrow: ClassDrawer.Act = _one(&"arrow")
	_show_for_seconds(0.25)
	var after: Dictionary[Vector2i, Color] = await _drawing()
	var still: int = _pixels(after, path, Color.WHITE) + _pixels(after, path, _tone().hot)
	assert_eq(still, 0, "the streak is gone in 0.3 s")
	var sparks: int = _drawer().sparks()
	_ranger_hears(
		[_rangers(SimEvent.Kind.ABILITY_USED, LONGSHOT), _rangers(SimEvent.Kind.HIT, &"", -2, 5)]
	)
	assert_gt(_drawer().sparks(), sparks + 5, "sparks fly from the target")
	for again: ClassDrawer.Act in _acts(&"shot").slice(1) + _acts(&"arrow").slice(1):
		_drawer().end(again)
	if arrow == null:
		return
	assert_eq(arrow.target, _monster_id(0), "the arrow is the target's")
	var stuck: Dictionary[Vector2i, Color] = await _drawing()
	var near: Rect2i = _round(_monster_id(0))
	assert_gt(_pixels(stuck, near, _tone().dim), 0, "a dim shaft at the target")
	assert_gt(_pixels(stuck, near, _tone().hot), 0, "a short hot head")
	_show_for_seconds(1.0)
	assert_true(_drawer().acts().has(arrow), "still there after 1.3 s")
	_show_for_seconds(0.3)
	assert_false(_drawer().acts().has(arrow), "gone after 1.5 s")
	_use(LONGSHOT, _monster_id(1))
	assert_eq(_acts(&"arrow").size(), 1, "an arrow in the second")
	_sim.expedition.battle.combatant(_monster_id(1)).health = 0
	_ranger_hears([SimEvent.new(SimEvent.Kind.DIED, _sim.tick, _monster_id(1), -1)])
	_show_for_seconds(0.05)
	assert_eq(_acts(&"arrow").size(), 0, "it goes with the target when it dies")


# --- R3 ------------------------------------------------------------------------


func test_r3_longshots_augments() -> void:
	var target: CharacterSprite = _world.character(_monster_id(0))
	var toward: float = _facing()
	_hold([AbilityTree.node_of(LONGSHOT, &"split_shaft")])
	_use(LONGSHOT)
	_show_for_seconds(0.3)
	_land(LONGSHOT, &"split_shaft")
	var shot: ClassDrawer.Act = _one(&"shot")
	var arrow: ClassDrawer.Act = _one(&"arrow")
	if shot == null or arrow == null:
		return
	var split: RangerLongshot.Shot = _shape(shot) as RangerLongshot.Shot
	assert_gte(split.split_at, 0.0, "Split Shaft: a second streak at its landing")
	var arrows: RangerLongshot.Arrows = _shape(arrow) as RangerLongshot.Arrows
	assert_eq(arrows.places.size(), 2, "and a second arrow")
	if arrows.places.size() == 2:
		assert_ne(arrows.places[0], arrows.places[1], "beside the first")
		assert_almost_eq(arrows.places[0].y, arrows.places[1].y, 4.0, "close by")
	_show_for_seconds(0.05)
	var both: Dictionary[Vector2i, Color] = await _drawing()
	var near: Rect2i = _round(_monster_id(0))
	assert_gt(_pixels(both, near, _tone().hot), 4, "two hot heads")
	_drawer().clear()
	_hold([AbilityTree.node_of(LONGSHOT, &"pierce")])
	_use(LONGSHOT)
	var pierced: ClassDrawer.Act = _one(&"shot")
	if pierced != null:
		var past: float = (pierced.at.x - target.position.x) * toward
		assert_almost_eq(past, 1.5 * World.TILE, 2.0, "Pierce: on past the target to its radius")
	var sparks: int = _drawer().sparks()
	_ranger_hears([_rangers(SimEvent.Kind.HIT, &"", _monster_id(1), 5)])
	assert_gt(_drawer().sparks(), sparks, "a fighter it passes throws sparks")
	_drawer().clear()
	_hold(
		[
			AbilityTree.node_of(LONGSHOT, &"split_shaft"),
			AbilityTree.node_of(LONGSHOT, &"thorn_burst")
		]
	)
	_use(LONGSHOT)
	_land(LONGSHOT, &"thorn_burst")
	var thorns: ClassDrawer.Act = _one(&"thorns")
	if thorns != null:
		assert_eq(thorns.at.y, _floor_y(), "Thorn Burst: on the room's floor")
		assert_almost_eq(thorns.reach, 2.0 * World.TILE, 0.01, "across its radius")
		_show_for_seconds(0.2)
		var drawn: Dictionary[Vector2i, Color] = await _drawing()
		var span: Rect2i = _over_floor(thorns, 0, 10)
		assert_gt(_pixels(drawn, span, _tone().colour), 20, "thorns standing up from the floor")
		_show_for_seconds(0.5)
		assert_eq(_acts(&"thorns").size(), 0, "gone after their 0.65 s")
	_drawer().clear()
	_hold([AbilityTree.node_of(LONGSHOT, &"pierce"), AbilityTree.node_of(LONGSHOT, &"leaf_whirl")])
	_use(LONGSHOT)
	var whirl: ClassDrawer.Act = _one(&"whirl")
	if whirl == null:
		return
	var patch: AbilityEffect = Content.ability(LONGSHOT).augments[4].adds[0]
	var last: int = _last_landing(patch)
	assert_eq(whirl.end_tick, last + RangerLook.PAST_LAST, "Leaf Whirl: past the patch's last")
	_show_for_seconds(0.5)
	var low: Rect2i = _over_floor(whirl, 2, 12)
	var before: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(_pixels(before, low), 8, "leaves circle low over the floor")
	_land(LONGSHOT, &"leaf_whirl")
	var after: Dictionary[Vector2i, Color] = await _drawing()
	var hot_before: int = _pixels(before, low, _tone().hot) + _pixels(before, low, Color.WHITE)
	var hot_after: int = _pixels(after, low, _tone().hot) + _pixels(after, low, Color.WHITE)
	assert_gt(hot_after, hot_before + 4, "hot at a landing")
	_tick_by(last - _sim.tick)
	_show_for_seconds(0.4)  # past the flare of the landing before
	var quiet: Dictionary[Vector2i, Color] = await _drawing()
	_land(LONGSHOT, &"leaf_whirl")
	var flared: Dictionary[Vector2i, Color] = await _drawing()
	var hot_quiet: int = _pixels(quiet, low, _tone().hot) + _pixels(quiet, low, Color.WHITE)
	var hot_last: int = _pixels(flared, low, _tone().hot) + _pixels(flared, low, Color.WHITE)
	assert_gt(hot_last, hot_quiet + 4, "hot at its last landing too")
	_tick_by(RangerLook.PAST_LAST + 1)
	assert_false(_drawer().acts().has(whirl), "and gone with the patch")


# --- R4 ------------------------------------------------------------------------


func test_r4_skyward_volley() -> void:
	var ranger: CharacterSprite = _world.character(_ranger)
	_hold([])
	_use(VOLLEY)
	assert_eq(_acts(&"up").size(), 1, "a streak up at the use")
	_show_for_seconds(0.05)
	var drawn: Dictionary[Vector2i, Color] = await _drawing()
	var above := Rect2i(roundi(ranger.position.x) - 60, roundi(ranger.position.y) - 200, 120, 160)
	assert_gt(_pixels(drawn, above), 5, "going up into the dark")
	var radius: float = _held(VOLLEY).effects[0].radius * World.TILE
	var centre: float = _world.character(_monster_id(0)).position.x
	var marks: ClassDrawer.Act = _one(&"marks")
	var arrows: ClassDrawer.Act = _one(&"arrows")
	if marks == null or arrows == null:
		return
	assert_eq(marks.at.y, _floor_y(), "marks on the room's floor")
	var rain: RangerVolley.Rain = _shape(marks) as RangerVolley.Rain
	assert_eq(rain.spots.size(), 6, "two marks for each of its three landings")
	for x: float in rain.spots:
		assert_lte(absf(x - centre), radius, "within the radius held")
	_show_for_seconds(0.3)
	var shown: int = await _marks_shown(rain.spots)
	assert_eq(shown, 6, "the marks blink before the first landing")
	var spots: Array[float] = [rain.spots[0], rain.spots[1]]
	_land(VOLLEY, &"")
	assert_eq(rain.heard, 1, "the landing heard")
	var coming: Dictionary[Vector2i, Color] = await _drawing()
	for x: float in spots:
		var high := Rect2i(roundi(x) - 16, roundi(_floor_y()) - 80, 32, 60)
		assert_gt(_pixels(coming, high), 0, "an arrow coming down from above at %d" % x)
	_show_for_seconds(0.3)
	var stuck: Dictionary[Vector2i, Color] = await _drawing()
	for x: float in spots:
		assert_gt(_pixels(stuck, _shaft_box(x), _tone().dim), 0, "a dim shaft at its mark")
		assert_gt(_pixels(stuck, _shaft_box(x), _tone().hot), 0, "with a hot nock")
		var streak := Rect2i(roundi(x) - 16, roundi(_floor_y()) - 80, 32, 50)
		assert_eq(_pixels(stuck, streak), 0, "nothing left coming down")
	assert_eq(await _marks_shown(spots), 0, "the landing's marks give way to its arrows")
	_show_for_seconds(1.4)
	var later: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(_pixels(later, _shaft_box(spots[0]), _tone().dim), 0, "the shafts stay")
	_show_for_seconds(0.6)
	var gone: Dictionary[Vector2i, Color] = await _drawing()
	assert_eq(_pixels(gone, _shaft_box(spots[0]), _tone().dim), 0, "for 2 s")


## How many of the marks at [param spots] are drawn, over the frames of a blink.
func _marks_shown(spots: Array) -> int:
	var seen: Dictionary[int, bool] = {}
	for i: int in 3:
		var drawn: Dictionary[Vector2i, Color] = await _drawing()
		for x: float in spots:
			var at := Vector2i(roundi(x), roundi(_floor_y()) - 1)
			if drawn.get(at, Color(0, 0, 0, 0)) == _tone().colour:
				seen[roundi(x)] = true
		_show_for_seconds(0.05)
	return seen.size()


## The box an arrow stuck in the floor at [param x] is drawn in, its nock and shaft.
func _shaft_box(x: float) -> Rect2i:
	return Rect2i(roundi(x) - 5, roundi(_floor_y()) - 11, 8, 9)


# --- R5 ------------------------------------------------------------------------


func test_r5_volleys_augments() -> void:
	_hold([AbilityTree.node_of(VOLLEY, &"second_flight")])
	_use(VOLLEY)
	var flight: ClassDrawer.Act = _one(&"marks")
	if flight == null:
		return
	var rain: RangerVolley.Rain = _shape(flight) as RangerVolley.Rain
	assert_eq(rain.spots.size(), 12, "Second Flight: marks for six landings")
	for augment: StringName in [&"", &"second_flight"]:
		for i: int in 3:
			_land(VOLLEY, augment)
	assert_eq(rain.heard, 6, "six landings drawn")
	assert_false(rain.landed.has(-1.0), "every mark's arrow down")
	_drawer().clear()
	var centre: float = _world.character(_monster_id(0)).position.x
	_use(VOLLEY)
	var narrow: float = _furthest_mark(centre)
	_drawer().clear()
	_hold([AbilityTree.node_of(VOLLEY, &"wide_sky")])
	_use(VOLLEY)
	var wide: float = _furthest_mark(centre)
	assert_lte(narrow, 3.0 * World.TILE, "without Wide Sky, within 3 tiles")
	assert_gt(wide, 3.0 * World.TILE, "Wide Sky: marks further out")
	assert_lte(wide, 4.5 * World.TILE, "within its wider radius")
	_drawer().clear()
	_hold(
		[AbilityTree.node_of(VOLLEY, &"second_flight"), AbilityTree.node_of(VOLLEY, &"last_arrow")]
	)
	_use(VOLLEY)
	_land(VOLLEY, &"")
	_show_for_seconds(0.3)
	var one: Dictionary[Vector2i, Color] = await _drawing()
	var first: RangerVolley.Rain = _shape(_acts(&"arrows")[0]) as RangerVolley.Rain
	var thin: int = _pixels(one, _shaft_box(first.spots[0]))
	_drawer().clear()
	_land(VOLLEY, &"last_arrow")
	assert_eq(_acts(&"last").size(), 1, "Last Arrow: one arrow")
	_show_for_seconds(0.3)
	var big: Dictionary[Vector2i, Color] = await _drawing()
	var x: float = _x_of(0) * World.TILE
	var room := Rect2i(roundi(x) - 40, roundi(_floor_y()) - 12, 80, 16)
	assert_gt(_pixels(big, room, _tone().colour), 6, "a ring of the class colour opening")
	_show_for_seconds(0.5)
	var thick: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(thin, 0, "a plain arrow was drawn")
	assert_gte(_pixels(thick, _shaft_box(x)), thin * 2 - 2, "twice as thick as a plain arrow")
	_drawer().clear()
	_hold([AbilityTree.node_of(VOLLEY, &"barbed_heads")])
	_use(VOLLEY)
	var barbs: AbilityEffect = Content.ability(VOLLEY).augments[2].adds[0]
	var life: int = Combatant.seconds_to_ticks(barbs.delay + barbs.seconds)
	var barbed: ClassDrawer.Act = _one(&"arrows")
	if barbed == null:
		return
	assert_eq(barbed.end_tick, _sim.tick + life, "Barbed Heads: shafts last the patch's ticks")
	var spot: float = (_shape(barbed) as RangerVolley.Rain).spots[0]
	_land(VOLLEY, &"")
	_show_for_seconds(0.3)
	_land(VOLLEY, &"barbed_heads")
	var flared: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(_pixels(flared, _shaft_box(spot), Color.WHITE), 0, "hot at the nock at a landing")
	_show_for_seconds(3.0)
	var held: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(_pixels(held, _shaft_box(spot), _tone().dim), 0, "past their own 2 s")
	_tick_by(life + 1)
	assert_false(_drawer().acts().has(barbed), "and gone with the patch")


## How far from [param centre] the furthest volley mark showing is, in pixels.
func _furthest_mark(centre: float) -> float:
	var furthest: float = 0.0
	for mark: ClassDrawer.Act in _acts(&"marks"):
		for x: float in (_shape(mark) as RangerVolley.Rain).spots:
			furthest = maxf(furthest, absf(x - centre))
	return furthest


# --- R6 ------------------------------------------------------------------------


func test_r6_pounce() -> void:
	var ranger: CharacterSprite = _world.character(_ranger)
	var target: CharacterSprite = _world.character(_monster_id(0))
	var pet: Sprite2D = ranger._parts.get(&"pet", null)
	assert_not_null(pet, "the Ranger has its beast")
	var pet_at: Vector2 = pet.position if pet != null else Vector2.ZERO
	var toward: float = _facing()
	_hold([])
	_use(POUNCE)
	var pounce: ClassDrawer.Act = _one(&"pounce")
	if pounce == null:
		return
	_show_for_seconds(0.15)
	var drawn: Dictionary[Vector2i, Color] = await _drawing()
	var head := Rect2i(roundi(ranger.position.x) - 10, roundi(ranger.position.y) - 48, 20, 30)
	assert_gt(_pixels(drawn, head), 4, "two rings rise over the Ranger: the whistle")
	var behind: float = (ranger.position.x - pounce.from.x) * toward
	assert_between(behind, 2.0, 16.0, "the streak leaves from the Ranger's heel")
	assert_almost_eq(pounce.at.x, target.position.x, 6.0, "for the target")
	var low: Rect2i = _between(pounce.from.x, target.position.x, 30, 1)
	assert_gt(_pixels(drawn, low, _tone().colour), 3, "along the floor toward it")
	var claws: RangerPounce.Claws = _shape(pounce) as RangerPounce.Claws
	assert_eq(claws.marks.size(), 1, "a claw mark at the use")
	_land(POUNCE, &"")
	assert_eq(claws.marks.size(), 2, "a second at the second bite")
	if claws.marks.size() == 2:
		assert_eq(claws.marks[0].z, -claws.marks[1].z, "crossing the first")
	var bite: float = Content.ability(POUNCE).effects[1].delay
	var waits: float = pounce.life - RangerPounce.HOME_LIFE
	assert_gt(waits, bite, "the way home after the bites")
	_show_for_seconds(waits - pounce.age - 0.05)
	var gap: Rect2i = _between(ranger.position.x, target.position.x, 20, 0)
	var before: Dictionary[Vector2i, Color] = await _drawing()
	_show_for_seconds(0.2)
	var going: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(_pixels(going, gap, _tone().dim), _pixels(before, gap, _tone().dim), "bounding home")
	_show_for_seconds(1.0)
	assert_eq(_drawer().acts().size(), 0, "all over")
	if pet != null:
		assert_eq(pet.position, pet_at, "the beast at the heel where it was")


# --- R7 ------------------------------------------------------------------------


func test_r7_pounces_augments() -> void:
	_hold([AbilityTree.node_of(POUNCE, &"third_claw")])
	_use(POUNCE)
	_land(POUNCE, &"")
	_land(POUNCE, &"third_claw")
	var pounce: ClassDrawer.Act = _one(&"pounce")
	if pounce != null:
		var claws: RangerPounce.Claws = _shape(pounce) as RangerPounce.Claws
		assert_eq(claws.marks.size(), 3, "Third Claw: a third mark")
	_drawer().clear()
	_hold(
		[AbilityTree.node_of(POUNCE, &"third_claw"), AbilityTree.node_of(POUNCE, &"second_beast")]
	)
	_use(POUNCE)
	var other: int = _monster_id(1)
	_land(POUNCE, &"second_beast", _x_of(1), other)
	var second: ClassDrawer.Act = _one(&"second")
	if second != null:
		assert_eq(second.target, other, "Second Beast: a second streak to another enemy")
		assert_almost_eq(second.at.x, _world.character(other).position.x, 6.0, "reaching it")
		_land(POUNCE, &"second_beast", _x_of(1), other)
		var claws: RangerPounce.Claws = _shape(second) as RangerPounce.Claws
		assert_eq(claws.marks.size(), 2, "clawing it twice")
		for mark: Vector4 in claws.marks:
			assert_almost_eq(mark.x, _world.character(other).position.x, 6.0, "on it")
	_drawer().clear()
	_use(POUNCE)
	_land(POUNCE, &"second_beast", _x_of(0), _monster_id(0))
	assert_eq(_acts(&"second").size(), 0, "none when the pounce's target is the only enemy")
	_drawer().clear()
	_hold([AbilityTree.node_of(POUNCE, &"rend"), AbilityTree.node_of(POUNCE, &"howl")])
	_use(POUNCE)
	_land_on_allies(POUNCE, &"howl")
	var howl: ClassDrawer.Act = _one(&"howl")
	if howl == null:
		return
	var ranger: CharacterSprite = _world.character(_ranger)
	var behind: float = (ranger.position.x - howl.at.x) * _facing()
	assert_between(behind, 2.0, 16.0, "Howl: a ring at the Ranger's heel")
	var notes: RangerPounce.Notes = _shape(howl) as RangerPounce.Notes
	var living: Array[Combatant] = _living_heroes()
	assert_eq(notes.over.size(), living.size(), "a rising ring over each living ally")
	for hero: Combatant in living:
		var over: bool = false
		for at: Vector2 in notes.over:
			over = over or absf(at.x - _world.character(hero.id).position.x) < 4.0
		assert_true(over, "over hero %d" % hero.id)


# --- R8 ------------------------------------------------------------------------


func test_r8_thornsnare() -> void:
	var target: CharacterSprite = _world.character(_monster_id(0))
	var up: float = SpriteBounds.canvas_height(target) * SHOULDER + SpriteBounds.hover(target)
	var shoulder: float = target.position.y - up
	_hold([])
	_use(SNARE)
	var snare: ClassDrawer.Act = _one(&"vines")
	if snare == null:
		return
	var vines: RangerSnare.Vines = _shape(snare) as RangerSnare.Vines
	assert_between(vines.vines.size(), 4, 6, "four to six vines")
	assert_eq(snare.target, _monster_id(0), "holding the target")
	assert_eq(snare.at.y, _floor_y(), "out of the floor")
	for vine: Vector4 in vines.vines:
		assert_lte(absf(vine.x - target.position.x), float(World.TILE), "round it")
	_show_for_seconds(0.5)
	var grown: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(grown.size(), 20, "grown")
	var top: float = INF
	var stems: Dictionary[int, bool] = {}
	for place: Vector2i in grown:
		top = minf(top, place.y)
		if grown[place] == _tone().colour and place.y == roundi(_floor_y()) - 1:
			stems[place.x] = true
	assert_eq(stems.size(), vines.vines.size(), "each vine out of the floor")
	assert_gte(top, floorf(shoulder), "their tops no higher than its shoulder")
	assert_lt(top, _floor_y() - 8.0, "standing tall")
	var everywhere := Rect2i(-1000, -1000, 4000, 4000)
	var tops: int = _pixels(grown, everywhere, _tone().hot)
	_show_for_seconds(0.75)
	assert_true(_drawer().acts().has(snare), "held")
	var bloomed: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(_pixels(bloomed, everywhere, _tone().hot), tops, "the tips bloom before the landing")
	_land(SNARE, &"")
	assert_gte(vines.bitten, 0.0, "the thorns bite at it")
	var bitten: Dictionary[Vector2i, Color] = await _drawing()
	var inward: int = (
		_pixels(bitten, everywhere, Color.WHITE) + _pixels(bitten, everywhere, _tone().hot)
	)
	assert_gt(inward, vines.vines.size() * 2, "short hot lines from each vine")
	_show_for_seconds(0.15)
	assert_true(_drawer().acts().has(snare), "the vines sink")
	_show_for_seconds(0.2)
	assert_false(_drawer().acts().has(snare), "gone 0.3 s after")


# --- R9 ------------------------------------------------------------------------


func test_r9_thornsnares_augments() -> void:
	var target: CharacterSprite = _world.character(_monster_id(0))
	_hold([AbilityTree.node_of(SNARE, &"spreading_roots")])
	_use(SNARE)
	var furthest: float = 0.0
	var wide: ClassDrawer.Act = _one(&"vines")
	if wide != null:
		for vine: Vector4 in (_shape(wide) as RangerSnare.Vines).vines:
			furthest = maxf(furthest, absf(vine.x - target.position.x))
	var radius: float = _held(SNARE).effects[0].radius * World.TILE
	assert_gt(furthest, World.TILE * 1.2, "Spreading Roots: vines across the wider radius")
	assert_lte(furthest, radius, "within it")
	_drawer().clear()
	_hold([AbilityTree.node_of(SNARE, &"second_bloom")])
	_use(SNARE)
	var snare: ClassDrawer.Act = _one(&"vines")
	if snare != null:
		var vines: RangerSnare.Vines = _shape(snare) as RangerSnare.Vines
		_show_for_seconds(1.5)
		_land(SNARE, &"")
		var first: float = vines.bitten
		assert_gte(first, 0.0, "Second Bloom: a first bite")
		_show_for_seconds(0.5)
		assert_true(_drawer().acts().has(snare), "the vines outlast it")
		_show_for_seconds(0.5)
		_land(SNARE, &"second_bloom")
		assert_gt(vines.bitten, first, "and bite again")
		_show_for_seconds(0.35)
		assert_false(_drawer().acts().has(snare), "then sink")
	_drawer().clear()
	_hold(
		[AbilityTree.node_of(SNARE, &"spreading_roots"), AbilityTree.node_of(SNARE, &"briar_patch")]
	)
	_use(SNARE)
	var briar: ClassDrawer.Act = _one(&"briar")
	if briar != null:
		var patch: AbilityEffect = Content.ability(SNARE).augments[3].adds[0]
		var last: int = _last_landing(patch)
		var past: int = last + RangerLook.PAST_LAST
		assert_eq(briar.end_tick, past, "Briar Patch: briars past the patch's last landing")
		assert_almost_eq(briar.reach, 3.5 * World.TILE, 0.01, "across its radius")
		var span: Rect2i = _over_floor(briar, 0, 6)
		var still: Dictionary[Vector2i, Color] = await _drawing()
		_land(SNARE, &"briar_patch")
		var biting: Dictionary[Vector2i, Color] = await _drawing()
		var hot: int = _pixels(biting, span, _tone().hot) + _pixels(biting, span, Color.WHITE)
		assert_gt(hot, _pixels(still, span, _tone().hot) + 10, "biting at each landing")
		_tick_by(last - _sim.tick)
		_show_for_seconds(0.4)
		var quiet: Dictionary[Vector2i, Color] = await _drawing()
		_land(SNARE, &"briar_patch")
		var bit: Dictionary[Vector2i, Color] = await _drawing()
		var hot_last: int = _pixels(bit, span, _tone().hot) + _pixels(bit, span, Color.WHITE)
		assert_gt(hot_last, _pixels(quiet, span, _tone().hot) + 10, "biting at its last landing")
		_tick_by(RangerLook.PAST_LAST + 1)
		assert_eq(_acts(&"briar").size(), 0, "gone with the patch")
	_drawer().clear()
	_hold(
		[
			AbilityTree.node_of(SNARE, &"second_bloom"),
			AbilityTree.node_of(SNARE, &"healing_blossom")
		]
	)
	_use(SNARE)
	_land_on_allies(SNARE, &"healing_blossom")
	var blossom: ClassDrawer.Act = _one(&"blossom")
	if blossom == null:
		return
	var blooms: RangerSnare.Blooms = _shape(blossom) as RangerSnare.Blooms
	var living: Array[Combatant] = _living_heroes()
	assert_eq(blooms.over.size(), living.size(), "Healing Blossom: a bloom over each living ally")
	for hero: Combatant in living:
		var sprite: CharacterSprite = _world.character(hero.id)
		var over: bool = false
		for at: Vector2 in blooms.over:
			var above: bool = at.y < sprite.position.y - 10.0
			over = over or (absf(at.x - sprite.position.x) < 4.0 and above)
		assert_true(over, "over hero %d" % hero.id)


# --- R10 -----------------------------------------------------------------------


func test_r10_nothing_for_no_one_and_ended_with_the_fight() -> void:
	var nodes: Array[StringName] = []
	for node: StringName in _every_node(RANGER):
		if not FOUR.has(node):
			nodes.append(node)
	_hold(nodes)
	_use(LONGSHOT)
	_use(VOLLEY)
	_use(SNARE)
	_use(POUNCE)
	_show_for_seconds(0.3)
	_land(VOLLEY, &"")
	var shot: ClassDrawer.Act = _one(&"shot")
	var pounce: ClassDrawer.Act = _one(&"pounce")
	var arrows: ClassDrawer.Act = _one(&"arrows")
	for look: StringName in [&"marks", &"vines", &"whirl", &"briar"]:
		assert_eq(_acts(look).size(), 1, "%s shows" % look)
	_ranger_hears([SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick, -1, -1, 0, true)])
	for look: StringName in [&"marks", &"vines", &"whirl", &"briar"]:
		assert_eq(_acts(look).size(), 0, "%s ends with the fight" % look)
	assert_true(_drawer().acts().has(shot), "a streak begun plays out")
	assert_true(_drawer().acts().has(pounce), "a claw mark begun plays out")
	assert_true(_drawer().acts().has(arrows), "an arrow coming down plays out")
	_show_for_seconds(3.0)
	assert_eq(_drawer().acts().size(), 0, "then all is gone")
	_hold(nodes)
	_use(VOLLEY)
	_land(VOLLEY, &"")
	_show_for_seconds(0.3)
	assert_eq(_acts(&"arrows").size(), 1, "a patch's shafts")
	_ranger_hears([SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick, -1, -1, 0, true)])
	assert_eq(_acts(&"arrows").size(), 0, "stuck shafts of a patch end with the fight")
	_drawer().clear()
	_hold(nodes)
	_use(LONGSHOT)
	_use(VOLLEY)
	_use(SNARE)
	var whirl: RangerLongshot.Whirl = _shape(_one(&"whirl")) as RangerLongshot.Whirl
	var rain: RangerVolley.Rain = _shape(_one(&"marks")) as RangerVolley.Rain
	var vines: RangerSnare.Vines = _shape(_one(&"vines")) as RangerSnare.Vines
	var briars: RangerSnare.Briars = _shape(_one(&"briar")) as RangerSnare.Briars
	var acts: int = _drawer().acts().size()
	_ranger_hears(
		[
			_lands(LONGSHOT, &"thorn_burst"),
			_lands(LONGSHOT, &"leaf_whirl"),
			_lands(VOLLEY, &""),
			_lands(VOLLEY, &"last_arrow"),
			_lands(SNARE, &""),
			_lands(SNARE, &"briar_patch"),
		]
	)
	assert_eq(_drawer().acts().size(), acts, "landings that reach no one begin nothing")
	assert_eq(whirl.flared, -INF, "flare nothing")
	assert_eq(rain.heard, 0, "bring no arrow down")
	assert_eq(vines.bitten, -INF, "and bite no one")
	assert_eq(briars.bitten, -INF, "nor stir the briars")
	var hero: int = _living_heroes()[0].id
	var snared: SimEvent = _rangers(SimEvent.Kind.STATUS_BEGAN, LONGSHOT, -2, 5)
	var away: float = _sim.expedition.battle.combatant(hero).x + 20.0
	var others: Array[SimEvent] = [
		_lands(VOLLEY, &""), _rangers(SimEvent.Kind.ABILITY_USED, LONGSHOT)
	]
	others.append_array([_rangers(SimEvent.Kind.HIT, &"", -2, 5), _lands(SNARE, &""), snared])
	others.append_array(
		[_lands(SNARE, &"briar_patch", away), _rangers(SimEvent.Kind.HIT, &"", hero, 5)]
	)
	_ranger_hears(others)
	assert_eq(rain.heard, 0, "a blow after another use is not the landing's")
	assert_eq(vines.bitten, -INF, "nor another ability's status")
	assert_eq(briars.bitten, -INF, "nor a blow on a fighter out of its reach")
	_drawer().clear()
	_check_the_last_landing_drawn()


## A real fight that ends on a later landing (Thornsnare's thorns killing the last monster): the
## landing is heard after the fight is over, and still drawn.
func _check_the_last_landing_drawn() -> void:
	var battle: Battle = _sim.expedition.battle
	var fighter: Combatant = battle.combatant(_ranger)
	for hero: Combatant in battle.heroes:
		if hero.id != _ranger:
			hero.abilities = []
	for other: StringName in FOUR:
		fighter.action_ready_tick[other] = battle.tick + (0 if other == SNARE else 100_000)
	var used: Array[int] = []
	var watch: Callable = func(event: SimEvent) -> void:
		if event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == SNARE:
			used.append(event.tick)
	_world.sim_event.connect(watch)
	for i: int in WATCH_TICKS:
		if not used.is_empty():
			break
		_frame(1)
	assert_false(used.is_empty(), "the Ranger snares in the fight")
	if used.is_empty():
		_world.sim_event.disconnect(watch)
		return
	var thorns: int = used[0] + Combatant.seconds_to_ticks(_held(SNARE).effects[1].delay)
	var snare: ClassDrawer.Act = _one(&"vines")
	while _sim.tick < thorns - 1:
		_frame(1)
	for monster: Combatant in battle.monsters:
		monster.health = 1 if monster.id == snare.target else 0
	var ended: Array[bool] = [false]
	var end_watch: Callable = func(event: SimEvent) -> void:
		ended[0] = ended[0] or event.kind == SimEvent.Kind.ENCOUNTER_ENDED
	_world.sim_event.connect(end_watch)
	_frame(1)
	_world.sim_event.disconnect(watch)
	_world.sim_event.disconnect(end_watch)
	assert_true(ended[0], "the thorns end the fight")
	assert_null(_sim.expedition.battle, "the fight is over as its last landing is heard")
	assert_true(_drawer().acts().has(snare), "the snare is still drawn")
	var vines: RangerSnare.Vines = _shape(snare) as RangerSnare.Vines
	if vines != null:
		assert_gte(vines.bitten, 0.0, "its thorns bite, the bite that ended the fight")
