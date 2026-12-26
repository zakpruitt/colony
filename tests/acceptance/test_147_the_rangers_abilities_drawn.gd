extends DrawnAbilitiesFixture
## Acceptance tests for specs/147-the-rangers-abilities-drawn/spec.md, one per requirement (R1, and
## that a landing which reached no one draws nothing, are test_380_every_drawer's for every class;
## R11 is the lane's measurement, R12 Zak's reading of the pages).
##
## The Ranger's uses and landings are told by hand, a landing with the blow or status that follows
## it in its tick as the simulation tells it, and frames shown with no tick stepped unless a test
## says so.

const SEED: int = 147
const LONGSHOT: StringName = &"longshot"
const VOLLEY: StringName = &"skyward_volley"
const POUNCE: StringName = &"pounce"
const SNARE: StringName = &"thornsnare"
## A fighter's shoulder, as a share of its picture's height above its feet (and a floating
## monster's hover).
const SHOULDER: float = 0.75


func before_all() -> void:
	_of_class(&"ranger", SEED)


func before_each() -> void:
	_fight()


func _drawer() -> RangerDrawer:
	return super() as RangerDrawer


# --- Helpers -------------------------------------------------------------------


## [param places] has one over each living ally's body, and no more.
func _check_over_allies(places: PackedVector2Array, what: String) -> void:
	assert_eq(places.size(), _ally_ids().size(), "%s over each living ally" % what)
	for id: int in _ally_ids():
		var feet: Vector2 = _feet_of(id)
		var over: bool = false
		for at: Vector2 in places:
			over = over or (absf(at.x - feet.x) < 4.0 and at.y < feet.y - 10.0)
		assert_true(over, "%s over hero %d" % [what, id])


# --- R2 ------------------------------------------------------------------------


func test_r2_longshot() -> void:
	var ranger: CharacterSprite = _world.character(_user)
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	_hold()
	_hear([_by_hero(SimEvent.Kind.ABILITY_STARTED, LONGSHOT, -2, 8)])
	assert_eq(_acts_of(&"nock").size(), 1, "a point at the bow in the wind-up")
	var box := Rect2i(roundi(ranger.position.x) - 16, roundi(ranger.position.y) - 28, 32, 28)
	var early: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_bright(early, box), 0, "hot at the bow")
	_hold_for(0.6)
	var late: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_bright(late, box), _bright(early, box), "and it grows")
	_use(LONGSHOT)
	assert_eq(_acts_of(&"nock").size(), 0, "the point leaves the string at the use")
	var shot: ClassDrawer.Act = _sole(&"shot")
	if shot == null:
		return
	assert_almost_eq(shot.from.x, ranger.position.x, 14.0, "a streak from the Ranger's bow")
	assert_almost_eq(shot.at.x, target.position.x, 6.0, "to the target")
	assert_lt(shot.from.y, ranger.position.y, "off the ground")
	var short: Vector2 = shot.at.move_toward(shot.from, 14.0)  # clear of the arrow in the target
	var hot: Array[Color] = [_tone().hot, Color.WHITE]
	_hold_for(0.05)
	var crossing: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit_along(crossing, shot.from, short, hot), 10, "it crosses in under 0.1 s")
	var leaves: RangerLongshot.Shot = _shape_of(shot) as RangerLongshot.Shot
	assert_eq(leaves.leaves.size(), 12, "a dozen leaves")
	for leaf: Vector4 in leaves.leaves:
		var along: float = (leaf.x - shot.from.x) / (shot.at.x - shot.from.x)
		assert_between(along, 0.0, 1.0, "each begins along the path")
	var arrow: ClassDrawer.Act = _sole(&"arrow")
	_hold_for(0.25)
	var after: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit_along(after, shot.from, short, hot), 0, "the streak is gone in 0.3 s")
	var sparks: int = _drawer().sparks()
	_use(LONGSHOT, -2, [_foe_ids()[0]])
	assert_gt(_drawer().sparks(), sparks + 5, "sparks fly from the target")
	for again: ClassDrawer.Act in _acts_of(&"shot").slice(1) + _acts_of(&"arrow").slice(1):
		_drawer().end(again)
	if arrow == null:
		return
	assert_eq(arrow.target, _foe_ids()[0], "the arrow is the target's")
	var stuck: Dictionary[Vector2i, Color] = await _snap()
	var near: Rect2i = _about(_foe_ids()[0], 15)
	assert_gt(_lit(stuck, near, [_tone().dim]), 0, "a dim shaft at the target")
	assert_gt(_lit(stuck, near, [_tone().hot]), 0, "a short hot head")
	_hold_for(1.0)
	assert_true(_drawer().acts().has(arrow), "still there after 1.3 s")
	_hold_for(0.3)
	assert_false(_drawer().acts().has(arrow), "gone after 1.5 s")
	_use(LONGSHOT, _foe_ids()[1])
	assert_eq(_acts_of(&"arrow").size(), 1, "an arrow in the second")
	_fell(_foe_ids()[1])
	_hold_for(0.05)
	assert_eq(_acts_of(&"arrow").size(), 0, "it goes with the target when it dies")


# --- R3 ------------------------------------------------------------------------


func test_r3_longshots_augments() -> void:
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	var toward: float = _toward_foes()
	_hold([&"split_shaft"])
	_use(LONGSHOT)
	_hold_for(0.3)
	_land(LONGSHOT, &"split_shaft")
	var shot: ClassDrawer.Act = _sole(&"shot")
	var arrow: ClassDrawer.Act = _sole(&"arrow")
	if shot == null or arrow == null:
		return
	var split: RangerLongshot.Shot = _shape_of(shot) as RangerLongshot.Shot
	assert_gte(split.split_at, 0.0, "Split Shaft: a second streak at its landing")
	var arrows: RangerLongshot.Arrows = _shape_of(arrow) as RangerLongshot.Arrows
	assert_eq(arrows.places.size(), 2, "and a second arrow")
	if arrows.places.size() == 2:
		assert_ne(arrows.places[0], arrows.places[1], "beside the first")
		assert_almost_eq(arrows.places[0].y, arrows.places[1].y, 4.0, "close by")
	_hold_for(0.05)
	var both: Dictionary[Vector2i, Color] = await _snap()
	var near: Rect2i = _about(_foe_ids()[0], 15)
	assert_gt(_lit(both, near, [_tone().hot]), 4, "two hot heads")
	_hold([&"pierce"])
	_use(LONGSHOT)
	var pierced: ClassDrawer.Act = _sole(&"shot")
	if pierced != null:
		var past: float = (pierced.at.x - target.position.x) * toward
		assert_almost_eq(past, 1.5 * World.TILE, 2.0, "Pierce: on past the target to its radius")
	var sparks: int = _drawer().sparks()
	_hear([_by_hero(SimEvent.Kind.HIT, &"", _foe_ids()[1], 5)])
	assert_gt(_drawer().sparks(), sparks, "a fighter it passes throws sparks")
	_hold([&"split_shaft", &"thorn_burst"])
	_use(LONGSHOT)
	_land(LONGSHOT, &"thorn_burst")
	var thorns: ClassDrawer.Act = _sole(&"thorns")
	if thorns != null:
		assert_eq(thorns.at.y, _floor_y(), "Thorn Burst: on the room's floor")
		assert_almost_eq(thorns.reach, 2.0 * World.TILE, 0.01, "across its radius")
		_hold_for(0.2)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var span: Rect2i = _across(thorns, 10)
		assert_gt(_lit(drawn, span, [_tone().colour]), 20, "thorns standing up from the floor")
		_hold_for(0.5)
		assert_eq(_acts_of(&"thorns").size(), 0, "gone after their 0.65 s")
	_hold([&"pierce", &"leaf_whirl"])
	_use(LONGSHOT)
	var whirl: ClassDrawer.Act = _sole(&"whirl")
	if whirl == null:
		return
	var patch: AbilityEffect = _added_effect(LONGSHOT, &"leaf_whirl")
	var last: int = _tick_of(patch, _sim.tick, patch.repeats - 1)
	assert_eq(whirl.end_tick, last + RangerLook.PAST_LAST, "Leaf Whirl: past the patch's last")
	_hold_for(0.5)
	var low: Rect2i = _across(whirl, 12, 2)
	var before: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(before, low), 8, "leaves circle low over the floor")
	_land(LONGSHOT, &"leaf_whirl")
	var after: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_bright(after, low), _bright(before, low) + 4, "hot at a landing")
	_play_to(last)
	var quiet: Dictionary[Vector2i, Color] = await _snap()
	_land(LONGSHOT, &"leaf_whirl")
	var flared: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_bright(flared, low), _bright(quiet, low) + 4, "hot at its last landing too")
	_play_into(whirl.end_tick)
	assert_false(_drawer().acts().has(whirl), "and gone with the patch")


# --- R4 ------------------------------------------------------------------------


func test_r4_skyward_volley() -> void:
	var ranger: CharacterSprite = _world.character(_user)
	_hold()
	_use(VOLLEY)
	assert_eq(_acts_of(&"up").size(), 1, "a streak up at the use")
	_hold_for(0.05)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var above := Rect2i(roundi(ranger.position.x) - 60, roundi(ranger.position.y) - 200, 120, 160)
	assert_gt(_lit(drawn, above), 5, "going up into the dark")
	var radius: float = _as_held(VOLLEY).effects[0].radius * World.TILE
	var centre: float = _feet_of(_foe_ids()[0]).x
	var marks: ClassDrawer.Act = _sole(&"marks")
	var arrows: ClassDrawer.Act = _sole(&"arrows")
	if marks == null or arrows == null:
		return
	assert_eq(marks.at.y, _floor_y(), "marks on the room's floor")
	var rain: RangerVolley.Rain = _shape_of(marks) as RangerVolley.Rain
	assert_eq(rain.spots.size(), 6, "two marks for each of its three landings")
	for x: float in rain.spots:
		assert_lte(absf(x - centre), radius, "within the radius held")
	_hold_for(0.3)
	var shown: int = await _marks_shown(rain.spots)
	assert_eq(shown, 6, "the marks blink before the first landing")
	var spots: Array[float] = [rain.spots[0], rain.spots[1]]
	_land(VOLLEY)
	assert_eq(rain.heard, 1, "the landing heard")
	var coming: Dictionary[Vector2i, Color] = await _snap()
	for x: float in spots:
		var high := Rect2i(roundi(x) - 16, _floor_row() - 80, 32, 60)
		assert_gt(_lit(coming, high), 0, "an arrow coming down from above at %d" % x)
	_hold_for(0.3)
	var fresh: Dictionary[Vector2i, Color] = await _snap()
	for x: float in spots:
		assert_gt(_lit(fresh, _shaft_box(x), [_tone().colour]), 0, "a bright shaft at its mark")
	_hold_for(RangerVolley.SHAFT_BRIGHT)
	var stuck: Dictionary[Vector2i, Color] = await _snap()
	for x: float in spots:
		assert_gt(_lit(stuck, _shaft_box(x), [_tone().dim]), 0, "a dim shaft a moment later")
		assert_gt(_lit(stuck, _shaft_box(x), [_tone().hot]), 0, "with a hot nock")
		var streak := Rect2i(roundi(x) - 16, _floor_row() - 80, 32, 50)
		assert_eq(_lit(stuck, streak), 0, "nothing left coming down")
	assert_eq(await _marks_shown(spots), 0, "the landing's marks give way to its arrows")
	_hold_for(1.4 - RangerVolley.SHAFT_BRIGHT)
	var later: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(later, _shaft_box(spots[0]), [_tone().dim]), 0, "the shafts stay")
	_hold_for(0.6)
	var gone: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(gone, _shaft_box(spots[0]), [_tone().dim]), 0, "for 2 s")


## How many of the marks at [param spots] are drawn, over the frames of a blink.
func _marks_shown(spots: Array) -> int:
	var seen: Dictionary[int, bool] = {}
	for i: int in 3:
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		for x: float in spots:
			var at := Vector2i(roundi(x), _floor_row() - 1)
			if drawn.get(at, Color(0, 0, 0, 0)) == _tone().colour:
				seen[roundi(x)] = true
		_hold_for(0.05)
	return seen.size()


## The box an arrow stuck in the floor at [param x] is drawn in, its nock and shaft.
func _shaft_box(x: float) -> Rect2i:
	return Rect2i(roundi(x) - 5, _floor_row() - 11, 11, 9)


# --- R5 ------------------------------------------------------------------------


func test_r5_volleys_augments() -> void:
	_hold([&"second_flight"])
	_use(VOLLEY)
	var flight: ClassDrawer.Act = _sole(&"marks")
	if flight == null:
		return
	var rain: RangerVolley.Rain = _shape_of(flight) as RangerVolley.Rain
	assert_eq(rain.spots.size(), 12, "Second Flight: marks for six landings")
	for augment: StringName in [&"", &"second_flight"]:
		for i: int in 3:
			_land(VOLLEY, augment)
	assert_eq(rain.heard, 6, "six landings drawn")
	assert_false(rain.landed.has(-1.0), "every mark's arrow down")
	_drawer().clear()
	var centre: float = _feet_of(_foe_ids()[0]).x
	_use(VOLLEY)
	var narrow: float = _furthest_mark(centre)
	_hold([&"wide_sky"])
	_use(VOLLEY)
	var wide: float = _furthest_mark(centre)
	assert_lte(narrow, 3.0 * World.TILE, "without Wide Sky, within 3 tiles")
	assert_gt(wide, 3.0 * World.TILE, "Wide Sky: marks further out")
	assert_lte(wide, 4.5 * World.TILE, "within its wider radius")
	_hold([&"second_flight", &"last_arrow"])
	_use(VOLLEY)
	_land(VOLLEY)
	_hold_for(0.8)  # as long as the thick one below has stood, its leaf as far off
	var one: Dictionary[Vector2i, Color] = await _snap()
	var first: RangerVolley.Rain = _shape_of(_acts_of(&"arrows")[0]) as RangerVolley.Rain
	var thin: int = _lit(one, _shaft_box(first.spots[0]))
	_drawer().clear()
	_land(VOLLEY, &"last_arrow")
	assert_eq(_acts_of(&"last").size(), 1, "Last Arrow: one arrow")
	_hold_for(0.3)
	var big: Dictionary[Vector2i, Color] = await _snap()
	var x: float = _battle.monsters[0].x * World.TILE
	var room := Rect2i(roundi(x) - 40, _floor_row() - 12, 80, 16)
	assert_gt(_lit(big, room, [_tone().colour]), 6, "a ring of the class colour opening")
	_hold_for(0.5)
	var thick: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(thin, 0, "a plain arrow was drawn")
	assert_gte(_lit(thick, _shaft_box(x)), thin * 2 - 2, "twice as thick as a plain arrow")
	_hold([&"barbed_heads"])
	_use(VOLLEY)
	var barbs: AbilityEffect = _added_effect(VOLLEY, &"barbed_heads")
	var life: int = Combatant.seconds_to_ticks(barbs.delay + barbs.seconds)
	var barbed: ClassDrawer.Act = _sole(&"arrows")
	if barbed == null:
		return
	assert_eq(barbed.end_tick, _sim.tick + life, "Barbed Heads: shafts last the patch's ticks")
	var spot: float = (_shape_of(barbed) as RangerVolley.Rain).spots[0]
	_land(VOLLEY)
	_hold_for(0.3)
	_land(VOLLEY, &"barbed_heads")
	var flared: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(flared, _shaft_box(spot), [Color.WHITE]), 0, "hot at the nock at a landing")
	_hold_for(3.0)
	var held: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(held, _shaft_box(spot), [_tone().dim]), 0, "past their own 2 s")
	_play_into(barbed.end_tick)
	assert_false(_drawer().acts().has(barbed), "and gone with the patch")


## How far from [param centre] the furthest volley mark showing is, in pixels.
func _furthest_mark(centre: float) -> float:
	var furthest: float = 0.0
	for mark: ClassDrawer.Act in _acts_of(&"marks"):
		for x: float in (_shape_of(mark) as RangerVolley.Rain).spots:
			furthest = maxf(furthest, absf(x - centre))
	return furthest


# --- R6 ------------------------------------------------------------------------


func test_r6_pounce() -> void:
	var ranger: CharacterSprite = _world.character(_user)
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	var pet: Sprite2D = ranger._parts.get(&"pet", null)
	assert_not_null(pet, "the Ranger has its beast")
	var pet_at: Vector2 = pet.position if pet != null else Vector2.ZERO
	var toward: float = _toward_foes()
	_hold()
	_use(POUNCE)
	var pounce: ClassDrawer.Act = _sole(&"pounce")
	if pounce == null:
		return
	_hold_for(0.15)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var head := Rect2i(roundi(ranger.position.x) - 10, roundi(ranger.position.y) - 48, 20, 30)
	assert_gt(_lit(drawn, head), 4, "two rings rise over the Ranger: the whistle")
	var behind: float = (ranger.position.x - pounce.from.x) * toward
	assert_between(behind, 2.0, 16.0, "the streak leaves from the Ranger's heel")
	assert_almost_eq(pounce.at.x, target.position.x, 6.0, "for the target")
	var low: Rect2i = _over_floor(pounce.from.x, target.position.x, 30)
	assert_gt(_lit(drawn, low, [_tone().colour]), 3, "along the floor toward it")
	var claws: RangerPounce.Claws = _shape_of(pounce) as RangerPounce.Claws
	assert_eq(claws.marks.size(), 1, "a claw mark at the use")
	_land(POUNCE)
	assert_eq(claws.marks.size(), 2, "a second at the second bite")
	if claws.marks.size() == 2:
		assert_eq(claws.marks[0].z, -claws.marks[1].z, "crossing the first")
	var bite: float = Content.ability(POUNCE).effects[1].delay
	var waits: float = pounce.life - RangerPounce.HOME_LIFE
	assert_gt(waits, bite, "the way home after the bites")
	_hold_for(waits - pounce.age - 0.05)
	var gap: Rect2i = _over_floor(ranger.position.x, target.position.x, 20)
	var before: Dictionary[Vector2i, Color] = await _snap()
	_hold_for(0.2)
	var going: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(going, gap, [_tone().dim]), _lit(before, gap, [_tone().dim]), "bounding home")
	_hold_for(1.0)
	assert_eq(_drawer().acts().size(), 0, "all over")
	if pet != null:
		assert_eq(pet.position, pet_at, "the beast at the heel where it was")


# --- R7 ------------------------------------------------------------------------


func test_r7_pounces_augments() -> void:
	_hold([&"third_claw"])
	_use(POUNCE)
	_land(POUNCE)
	_land(POUNCE, &"third_claw")
	var pounce: ClassDrawer.Act = _sole(&"pounce")
	if pounce != null:
		var claws: RangerPounce.Claws = _shape_of(pounce) as RangerPounce.Claws
		assert_eq(claws.marks.size(), 3, "Third Claw: a third mark")
	_hold([&"third_claw", &"second_beast"])
	_use(POUNCE)
	var other: int = _foe_ids()[1]
	_land(POUNCE, &"second_beast", other)
	var second: ClassDrawer.Act = _sole(&"second")
	if second != null:
		assert_eq(second.target, other, "Second Beast: a second streak to another enemy")
		assert_almost_eq(second.at.x, _feet_of(other).x, 6.0, "reaching it")
		_land(POUNCE, &"second_beast", other)
		var claws: RangerPounce.Claws = _shape_of(second) as RangerPounce.Claws
		assert_eq(claws.marks.size(), 2, "clawing it twice")
		for mark: Vector4 in claws.marks:
			assert_almost_eq(mark.x, _feet_of(other).x, 6.0, "on it")
	_drawer().clear()
	_use(POUNCE)
	_land(POUNCE, &"second_beast", _foe_ids()[0])
	assert_eq(_acts_of(&"second").size(), 0, "none when the pounce's target is the only enemy")
	_hold([&"rend", &"howl"])
	_use(POUNCE)
	_land_on(_landing(POUNCE, &"howl", _fighter().x), _ally_ids())
	var howl: ClassDrawer.Act = _sole(&"howl")
	if howl == null:
		return
	var ranger: CharacterSprite = _world.character(_user)
	var behind: float = (ranger.position.x - howl.at.x) * _toward_foes()
	assert_between(behind, 2.0, 16.0, "Howl: a ring at the Ranger's heel")
	var notes: RangerPounce.Notes = _shape_of(howl) as RangerPounce.Notes
	_check_over_allies(notes.over, "a rising ring")


# --- R8 ------------------------------------------------------------------------


func test_r8_thornsnare() -> void:
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	var up: float = SpriteBounds.canvas_height(target) * SHOULDER + SpriteBounds.hover(target)
	var shoulder: float = target.position.y - up
	_hold()
	_use(SNARE)
	var snare: ClassDrawer.Act = _sole(&"vines")
	if snare == null:
		return
	var vines: RangerSnare.Vines = _shape_of(snare) as RangerSnare.Vines
	assert_between(vines.vines.size(), 4, 6, "four to six vines")
	assert_eq(snare.target, _foe_ids()[0], "holding the target")
	assert_eq(snare.at.y, _floor_y(), "out of the floor")
	for vine: Vector4 in vines.vines:
		assert_lte(absf(vine.x - target.position.x), float(World.TILE), "round it")
	_hold_for(0.5)
	var grown: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(grown.size(), 20, "grown")
	var top: float = INF
	var stems: Dictionary[int, bool] = {}
	for place: Vector2i in grown:
		top = minf(top, place.y)
		if grown[place] == _tone().colour and place.y == _floor_row() - 1:
			stems[place.x] = true
	assert_eq(stems.size(), vines.vines.size(), "each vine out of the floor")
	assert_gte(top, floorf(shoulder), "their tops no higher than its shoulder")
	assert_lt(top, _floor_y() - 8.0, "standing tall")
	var tops: int = _lit(grown, EVERYWHERE, [_tone().hot])
	_hold_for(0.75)
	assert_true(_drawer().acts().has(snare), "held")
	var bloomed: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(bloomed, EVERYWHERE, [_tone().hot]), tops, "the tips bloom before the landing")
	_land(SNARE)
	assert_gte(vines.bitten, 0.0, "the thorns bite at it")
	var bitten: Dictionary[Vector2i, Color] = await _snap()
	var lines: int = _bright(bitten, EVERYWHERE)
	assert_gt(lines, vines.vines.size() * 2, "short hot lines from each vine")
	_hold_for(0.15)
	assert_true(_drawer().acts().has(snare), "the vines sink")
	_hold_for(0.2)
	assert_false(_drawer().acts().has(snare), "gone 0.3 s after")


# --- R9 ------------------------------------------------------------------------


func test_r9_thornsnares_augments() -> void:
	var target: CharacterSprite = _world.character(_foe_ids()[0])
	_hold([&"spreading_roots"])
	_use(SNARE)
	var furthest: float = 0.0
	var wide: ClassDrawer.Act = _sole(&"vines")
	if wide != null:
		for vine: Vector4 in (_shape_of(wide) as RangerSnare.Vines).vines:
			furthest = maxf(furthest, absf(vine.x - target.position.x))
	var radius: float = _as_held(SNARE).effects[0].radius * World.TILE
	assert_gt(furthest, World.TILE * 1.2, "Spreading Roots: vines across the wider radius")
	assert_lte(furthest, radius, "within it")
	_hold([&"second_bloom"])
	_use(SNARE)
	var snare: ClassDrawer.Act = _sole(&"vines")
	if snare != null:
		var vines: RangerSnare.Vines = _shape_of(snare) as RangerSnare.Vines
		_hold_for(1.5)
		_land(SNARE)
		var first: float = vines.bitten
		assert_gte(first, 0.0, "Second Bloom: a first bite")
		_hold_for(0.5)
		assert_true(_drawer().acts().has(snare), "the vines outlast it")
		_hold_for(0.5)
		_land(SNARE, &"second_bloom")
		assert_gt(vines.bitten, first, "and bite again")
		_hold_for(0.35)
		assert_false(_drawer().acts().has(snare), "then sink")
	_hold([&"spreading_roots", &"briar_patch"])
	_use(SNARE)
	var briar: ClassDrawer.Act = _sole(&"briar")
	if briar != null:
		var patch: AbilityEffect = _added_effect(SNARE, &"briar_patch")
		var last: int = _tick_of(patch, _sim.tick, patch.repeats - 1)
		var past: int = last + RangerLook.PAST_LAST
		assert_eq(briar.end_tick, past, "Briar Patch: briars past the patch's last landing")
		assert_almost_eq(briar.reach, 3.5 * World.TILE, 0.01, "across its radius")
		var span: Rect2i = _across(briar, 6)
		var still: Dictionary[Vector2i, Color] = await _snap()
		_land(SNARE, &"briar_patch")
		var biting: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_bright(biting, span), _bright(still, span) + 10, "biting at each landing")
		_play_to(last)
		var quiet: Dictionary[Vector2i, Color] = await _snap()
		_land(SNARE, &"briar_patch")
		var bit: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_bright(bit, span), _bright(quiet, span) + 10, "biting at its last landing")
		_play_into(briar.end_tick)
		assert_eq(_acts_of(&"briar").size(), 0, "gone with the patch")
	_hold([&"second_bloom", &"healing_blossom"])
	_use(SNARE)
	_land_on(_landing(SNARE, &"healing_blossom", _fighter().x), _ally_ids())
	var blossom: ClassDrawer.Act = _sole(&"blossom")
	if blossom == null:
		return
	var blooms: RangerSnare.Blooms = _shape_of(blossom) as RangerSnare.Blooms
	_check_over_allies(blooms.over, "Healing Blossom: a bloom")


# --- R10 -----------------------------------------------------------------------


func test_r10_what_waits_ends_with_the_fight() -> void:
	_hold(_every_node(_class))
	for ability: StringName in [LONGSHOT, VOLLEY, SNARE, POUNCE]:
		_use(ability)
	_hold_for(0.3)
	_land(VOLLEY)
	var shot: ClassDrawer.Act = _sole(&"shot")
	var pounce: ClassDrawer.Act = _sole(&"pounce")
	var arrows: ClassDrawer.Act = _sole(&"arrows")
	for look: StringName in [&"marks", &"vines", &"whirl", &"briar"]:
		assert_eq(_acts_of(look).size(), 1, "%s shows" % look)
	_hear_the_end()
	for look: StringName in [&"marks", &"vines", &"whirl", &"briar"]:
		assert_eq(_acts_of(look).size(), 0, "%s ends with the fight" % look)
	assert_true(_drawer().acts().has(shot), "a streak begun plays out")
	assert_true(_drawer().acts().has(pounce), "a claw mark begun plays out")
	assert_true(_drawer().acts().has(arrows), "an arrow coming down plays out")
	_hold_for(3.0)
	assert_eq(_drawer().acts().size(), 0, "then all is gone")
	_hold([&"barbed_heads"])
	_use(VOLLEY)
	_land(VOLLEY)
	_hold_for(0.3)
	assert_eq(_acts_of(&"arrows").size(), 1, "a patch's shafts")
	_hear_the_end()
	assert_eq(_acts_of(&"arrows").size(), 0, "stuck shafts of a patch end with the fight")


## Thornsnare's thorns kill the last monster: they bite though the fight is over.
func test_r10_the_landing_that_ends_the_fight_is_drawn() -> void:
	var used: SimEvent = _cast(SNARE)
	var snare: ClassDrawer.Act = _sole(&"vines")
	_play_to(_tick_of(_added_effect(SNARE), used.tick) - 1)
	_last_left(used.target_id)
	_play_into(_sim.tick + 1)
	assert_null(_battle, "the thorns ended the fight")
	assert_true(_drawer().acts().has(snare), "the snare is still drawn")
	var vines: RangerSnare.Vines = _shape_of(snare) as RangerSnare.Vines
	assert_gte(vines.bitten if vines != null else -INF, 0.0, "its thorns biting")
