extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/149-drawers-paint-in-one-go/spec.md, one per requirement.
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation, steps it into a
## real fight whose monsters cannot fall and whose heroes use no ability of their own, and tells
## the world the events of a Knight's use by hand, then shows frames with no tick stepped. R1's
## fingerprints were captured on the drawer that put each pixel with a canvas command of its own.

const SEED: int = 143
const FIGHT_LIMIT: int = 20_000
const CLEAVE: StringName = &"cinder_cleave"
const SKYFALL: StringName = &"skyfall"
const GUARD: StringName = &"ember_guard"
const WHIRL: StringName = &"whirl_of_coals"
const NEVER: int = 1_000_000
const FOUR: Array[StringName] = [WHIRL, SKYFALL, CLEAVE, GUARD]
## The ages each use is read at, in seconds after it.
const AGES: Array[float] = [0.0, 0.15, 0.35, 0.6, 1.0]
## The later effects each use lands, by index as a hero holding every node has them.
const LANDINGS: Dictionary[StringName, Array] = {
	CLEAVE: [3, 4, 5],
	SKYFALL: [1, 2],
	GUARD: [],
	WHIRL: [0, 1, 3, 5],
}
## For each ability, at each of [constant AGES]: the pixels' count and their fingerprint.
const FINGERPRINTS: Dictionary[StringName, Array] = {
	CLEAVE:
	[
		[446, 2092996845],
		[427, 2729378765],
		[355, 563754296],
		[203, 2614954761],
		[100, 1491257004],
	],
	SKYFALL:
	[
		[157, 2060252436],
		[279, 894062447],
		[221, 2818437568],
		[74, 3799539148],
		[70, 935297901],
	],
	GUARD:
	[
		[367, 282630861],
		[595, 185493121],
		[346, 1583721992],
		[228, 1359639750],
		[234, 75596739],
	],
	WHIRL:
	[
		[290, 2987451012],
		[267, 2396769401],
		[321, 2314215602],
		[326, 806444893],
		[276, 3342399140],
	],
}

var _knight: int = -1


## A drawer of the Mage's whose one look puts [member pixels] pixels in a row, then its first
## one again in white.
class Rows:
	extends ClassDrawer
	var pixels: int = 1

	func class_id() -> StringName:
		return &"mage"

	func _draw_act(act: Act) -> void:
		for i: int in pixels:
			px(act.at + Vector2(i % 40, -floorf(i / 40.0)), tone().colour)
		px(act.at, Color.WHITE)


func before_each() -> void:
	_sim = Simulation.new(SEED)
	for hero: Hero in _sim.party.heroes:
		if hero.class_id == &"knight":
			_knight = hero.id
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	step_until(_sim, _fighting, FIGHT_LIMIT)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
		monster.damage = 0
		monster.abilities.clear()
		monster.pending_action = null
	for hero: Combatant in _sim.expedition.battle.heroes:
		hero.pending_action = null
		for ability: AbilityDef in hero.abilities:
			hero.action_ready_tick[ability.id] = NEVER
	_frame(0)
	_frame(1)


# --- Helpers -------------------------------------------------------------------


func _knight_drawer() -> ClassDrawer:
	return _world.class_drawers.drawer(&"knight")


## An event of [param kind] from the knight at [param target], of [param ability], now.
func _from_knight(kind: SimEvent.Kind, ability: StringName, target: int) -> SimEvent:
	var event := SimEvent.new(kind, _sim.tick, _knight, target, 5)
	event.ability_id = ability
	return event


func _first_foes(count: int) -> Array[int]:
	var ids: Array[int] = []
	var monsters: Array[Combatant] = _sim.expedition.battle.monsters
	for i: int in count:
		ids.append(monsters[mini(i, monsters.size() - 1)].id)
	return ids


## Tells the world [param events] and shows a frame.
func _say(events: Array[SimEvent]) -> void:
	_sim._events.append_array(events)
	_frame(0)


## The knight, holding every node of [param ability], winds it up, uses it on the first monster
## (itself for Ember Guard), strikes two, and its later effects land with a blow each.
func _use_whole(ability: StringName) -> void:
	var nodes: Array[StringName] = []
	for augment: AugmentDef in Content.ability(ability).augments:
		nodes.append(AbilityTree.node_of(ability, augment.id))
	_sim.party.hero(_knight).set_talents(nodes)
	_say([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])
	var foes: Array[int] = _first_foes(2)
	var target: int = _knight if ability == GUARD else foes[0]
	_say([_from_knight(SimEvent.Kind.ABILITY_STARTED, ability, target)])
	_frames(0.2)
	var events: Array[SimEvent] = [_from_knight(SimEvent.Kind.ABILITY_USED, ability, target)]
	for foe: int in foes:
		events.append(_from_knight(SimEvent.Kind.HIT, &"", foe))
	_say(events)
	var x: float = _sim.expedition.battle.monsters[0].x
	for index: int in LANDINGS[ability]:
		var landing: SimEvent = _effect_landed(_sim, _knight, ability, index, x)
		landing.radius = 2.0
		_say([landing, _from_knight(SimEvent.Kind.HIT, &"", foes[0])])


## Shows frames for [param seconds], no tick stepped.
func _frames(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


## [param drawer] draws once more with [member ClassDrawer.recording] on: every pixel it put.
func _recorded_by(drawer: ClassDrawer) -> Dictionary[Vector2i, Color]:
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


## A fingerprint of [param drawn] in whole numbers: each place and its colour's 8-bit channels,
## in order of place.
static func _fingerprint(drawn: Dictionary[Vector2i, Color]) -> int:
	var places: Array[Vector2i] = drawn.keys()
	places.sort()
	var numbers := PackedInt32Array()
	for place: Vector2i in places:
		var colour: Color = drawn[place]
		numbers.append_array(
			[place.x, place.y, colour.r8, colour.g8, colour.b8, colour.a8] as PackedInt32Array
		)
	return hash(numbers)


## Begins an act of [param drawer]'s at the knight's place, lasting [param life] seconds.
func _begin_on(drawer: ClassDrawer, life: float) -> ClassDrawer.Act:
	return drawer.begin(&"rows", _from_knight(SimEvent.Kind.ABILITY_USED, &"", _knight), life)


## Fills the knight's drawer with [constant ClassDrawer.MOST_ACTS] acts of its four abilities
## and [constant ClassDrawer.MOST_SPARKS] sparks.
func _fill_knights() -> void:
	var drawer: ClassDrawer = _knight_drawer()
	while drawer.acts().size() < ClassDrawer.MOST_ACTS:
		for ability: StringName in FOUR:
			_use_whole(ability)
	var at: Vector2 = _world.character(_knight).position
	for i: int in ClassDrawer.MOST_SPARKS:
		drawer.spark(at + Vector2(i % 30, -floorf(i / 30.0)), Vector2.ZERO, Color.WHITE, 60.0)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_same_pixels() -> void:
	var drawer: ClassDrawer = _knight_drawer()
	var captured: Dictionary[StringName, Array] = {}
	for ability: StringName in FINGERPRINTS:
		drawer.clear()
		_use_whole(ability)
		var seen: Array = []
		var shown: float = 0.0
		for age: float in AGES:
			_frames(age - shown)
			shown = age
			var drawn: Dictionary[Vector2i, Color] = await _recorded_by(drawer)
			seen.append([drawn.size(), _fingerprint(drawn)])
		captured[ability] = seen
		assert_gt(seen[0][0] as int, 40, "%s draws" % ability)
		assert_eq(seen, FINGERPRINTS[ability], "%s paints the same pixels at each age" % ability)
	gut.p("fingerprints: %s" % captured)
	var rows := Rows.new()
	_world.class_drawers.put(rows)
	var act: ClassDrawer.Act = _begin_on(rows, 5.0)
	var twice: Dictionary[Vector2i, Color] = await _recorded_by(rows)
	var place := Vector2i(roundi(act.at.x), roundi(act.at.y))
	assert_eq(
		twice.get(place, Color.BLACK) as Color, Color.WHITE, "a pixel painted twice shows the later"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_few_commands_however_many_pixels() -> void:
	var drawer: ClassDrawer = _knight_drawer()
	_fill_knights()
	assert_eq(drawer.acts().size(), ClassDrawer.MOST_ACTS, "(a full drawer's acts)")
	assert_eq(drawer.sparks(), ClassDrawer.MOST_SPARKS, "(and sparks)")
	var full: int = (await _recorded_by(drawer)).size()
	var full_commands: int = drawer._commands
	drawer.clear()
	_use_whole(CLEAVE)
	while drawer.acts().size() > 1:
		drawer._acts.remove_at(1)
	_fly_none(drawer)
	var one: int = (await _recorded_by(drawer)).size()
	var one_commands: int = drawer._commands
	assert_gt(full, one * 4, "(the full drawer paints many more pixels)")
	assert_gt(one_commands, 0, "one act is painted")
	assert_lte(full_commands, one_commands, "no more commands for many more pixels")
	assert_lte(full_commands, 4, "and at most 4")


## Ends every spark [param drawer] has flying.
static func _fly_none(drawer: ClassDrawer) -> void:
	drawer._fly_sparks(INF)


# --- R3 ------------------------------------------------------------------------


func test_r3_buffers_are_kept() -> void:
	var drawer: ClassDrawer = _knight_drawer()
	_fill_knights()
	await _recorded_by(drawer)
	drawer.recording = false
	var quads: PackedFloat32Array = drawer._quads
	var sized: PackedInt32Array = drawer._sized
	var multimesh: MultiMesh = drawer._multimesh
	var capacities: Array[int] = []
	for i: int in 60:
		_frame(0)
		if drawer.acts().size() < ClassDrawer.MOST_ACTS - 4:
			_use_whole(FOUR[i % 4])
		drawer.queue_redraw()
		await get_tree().process_frame
		assert_true(is_same(drawer._quads, quads), "redraw %d paints into the same quads" % i)
		assert_true(is_same(drawer._sized, sized), "and notes sizes in the same list")
		assert_same(drawer._multimesh, multimesh, "and hands the same multimesh")
		capacities.append(drawer._quads.size() / ClassDrawer.QUAD_FLOATS)
	assert_gt(capacities[0], 1000, "(they hold a full drawer's pixels)")
	assert_eq(capacities[59], capacities[29], "their capacity stops growing: %s" % [capacities])


# --- R5 ------------------------------------------------------------------------


func test_r5_what_tests_read() -> void:
	var rows := Rows.new()
	_world.class_drawers.put(rows)
	rows.pixels = 30
	_begin_on(rows, 0.5)
	rows.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(rows.recorded.size(), 0, "nothing is noted while recording is off")
	var drawn: Dictionary[Vector2i, Color] = await _recorded_by(rows)
	assert_eq(drawn.size(), 30, "every pixel painted is noted while it is on")
	rows.recording = false
	var before: int = rows.redraws
	var live: int = 0
	for frame: int in roundi(1.5 / STEP):
		if not rows.acts().is_empty():
			live += 1
		_frame(0)
	assert_eq(rows.acts().size(), 0, "(its act has ended)")
	assert_gt(live, 20, "(it lived for frames)")
	assert_eq(rows.redraws, before + live, "a redraw a frame while it lived, the last to clear")
