extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/143-a-drawer-for-each-class/spec.md, one per requirement.
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation, steps it into a
## real fight whose monsters cannot fall, and tells the world the events of a use by hand, stamped
## with the simulation's tick, then shows frames with no tick stepped unless a test says so. A
## test drawer ([Stand]) takes a made-up ability, a copy of Cinder Cleave under another id.

const SEED: int = 143
const FIGHT_LIMIT: int = 20_000
const SHOWCASE_SCENE: String = "res://game/dev/showcase.tscn"
const CLEAVE: StringName = &"cinder_cleave"
const MADE_UP: StringName = &"test_cut"
## An ability no drawer takes once the Witch Doctor's drawer stands aside for a stand-in that
## takes nothing ([TakingNothing]): the Witch Doctor's, used by the Knight in these tests.
const UNTAKEN: StringName = &"big_juju"
## The effects of Cinder Cleave as a hero holding every node has them, in order: its own two,
## then Searing Edge's, Backswing's, Third Cut's and Scorched Floor's.
const BACKSWING: int = 3
const THIRD_CUT: int = 4
const SCORCHED: int = 5
const EVERY_NODE: Array[StringName] = [
	&"cinder_cleave.searing_edge",
	&"cinder_cleave.backswing",
	&"cinder_cleave.third_cut",
	&"cinder_cleave.scorched_floor",
]

var _knight: int = -1


## A drawer of the Mage's that takes the made-up ability and notes what it is told.
class Stand:
	extends ClassDrawer
	var told: Array[String] = []
	var effects: Array[AbilityEffect] = []

	func class_id() -> StringName:
		return &"mage"

	func abilities() -> Array[StringName]:
		return [MADE_UP]

	func _started(event: SimEvent, _ability: AbilityDef) -> void:
		told.append("started")
		begin(&"wind", event, 5.0)

	func _used(event: SimEvent, _ability: AbilityDef) -> void:
		told.append("used")
		begin(&"use", event, 0.5)

	func _landed(_event: SimEvent, effect: AbilityEffect) -> void:
		told.append("landed")
		effects.append(effect)

	func _struck(_event: SimEvent, _ability_id: StringName) -> void:
		told.append("struck")


func before_each() -> void:
	var made: AbilityDef = Content.ability(CLEAVE).duplicate(true)
	made.id = MADE_UP
	_put_content(Content.Kind.ABILITIES, MADE_UP, made)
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
	_frame(0)
	_frame(1)


func after_each() -> void:
	_put_content(Content.Kind.ABILITIES, MADE_UP, null)
	super()


# --- Helpers -------------------------------------------------------------------


func _drawer(class_id: StringName = &"knight") -> ClassDrawer:
	return _world.class_drawers.drawer(class_id)


## An event of [param kind] from [param source] at [param target], of [param ability], now.
func _knights(
	kind: SimEvent.Kind, ability: StringName, target: int = -2, source: int = -1, amount: int = 0
) -> SimEvent:
	var from: int = _knight if source < 0 else source
	var at: int = _monster_id(0) if target == -2 else target
	var event := SimEvent.new(kind, _sim.tick, from, at, amount)
	event.ability_id = ability
	return event


## A later landing of the knight's [param ability], its effect [param index], on the first monster.
func _landing(ability: StringName, index: int) -> SimEvent:
	var event: SimEvent = _effect_landed(_sim, _knight, ability, index, _monster_x())
	event.radius = 1.5
	return event


## Tells the world [param events] and shows a frame.
func _hear(events: Array[SimEvent]) -> void:
	_sim._events.append_array(events)
	_frame(0)


## The knight uses [param ability] on the first monster and strikes it.
func _use(ability: StringName = CLEAVE, struck: int = 1) -> void:
	var events: Array[SimEvent] = [_knights(SimEvent.Kind.ABILITY_USED, ability)]
	for i: int in struck:
		events.append(_knights(SimEvent.Kind.HIT, &"", _monster_id(i), -1, 5))
	_hear(events)


## The knight holds [param nodes], as a fight begins.
func _hold(nodes: Array[StringName]) -> void:
	_sim.party.hero(_knight).set_talents(nodes)
	_hear([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])


func _monster_id(index: int) -> int:
	var monsters: Array[Combatant] = _sim.expedition.battle.monsters
	return monsters[mini(index, monsters.size() - 1)].id


func _monster_x() -> float:
	return _sim.expedition.battle.monsters[0].x


## Shows frames for [param seconds], no tick stepped.
func _show_for(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


## The acts of [param look] the knight's drawer shows.
func _acts(look: StringName, drawer: ClassDrawer = null) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in (_drawer() if drawer == null else drawer).acts():
		if act.look == look:
			found.append(act)
	return found


## Puts a stand-in in the Mage's drawer's place and returns it.
func _stand() -> Stand:
	var stand := Stand.new()
	_world.class_drawers.put(stand)
	return stand


## The knight's drawer draws once more and is read: every pixel it put, by place.
func _drawing() -> Dictionary[Vector2i, Color]:
	var drawer: ClassDrawer = _drawer()
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


# --- R1 ------------------------------------------------------------------------


func test_r1_eight_drawers_and_what_each_is_told() -> void:
	var taken_by: Dictionary[StringName, StringName] = {}
	for class_id: StringName in Content.hero_class_ids():
		var drawer: ClassDrawer = _drawer(class_id)
		assert_not_null(drawer, "%s has a drawer" % class_id)
		if drawer == null:
			continue
		assert_eq(drawer.class_id(), class_id, "%s's drawer is its class's" % class_id)
		var script: Script = ClassDrawers.SCRIPTS[class_id]
		var made_by: Script = drawer.get_script()
		assert_eq(made_by, script, "%s's drawer is its script's" % class_id)
		var own: Array[StringName] = Content.hero_class(class_id).abilities
		for ability: StringName in drawer.abilities():
			assert_has(own, ability, "%s's drawer draws only its class's abilities" % class_id)
			assert_false(taken_by.has(ability), "%s is taken by one drawer only" % ability)
			taken_by[ability] = class_id
	assert_eq(
		ClassDrawers.SCRIPTS.keys(), Content.hero_class_ids() as Array, "in the classes' order"
	)
	assert_has(_drawer().abilities(), CLEAVE, "the Knight's draws Cinder Cleave")
	assert_true(_world.class_drawers.takes(CLEAVE), "Cinder Cleave is taken")
	_world.class_drawers.put(TakingNothing.new(&"witch_doctor"))
	assert_false(_world.class_drawers.takes(UNTAKEN), "Big Juju is not")
	var stand: Stand = _stand()
	assert_true(_world.class_drawers.takes(MADE_UP), "the stand-in takes the made-up ability")
	_hold([AbilityTree.node_of(MADE_UP, &"backswing")])
	_hear([_knights(SimEvent.Kind.ABILITY_STARTED, MADE_UP, -2, -1, 4)])
	_hear([_knights(SimEvent.Kind.ABILITY_USED, MADE_UP)])
	_hear([_landing(MADE_UP, 2)])
	_hear([_landing(MADE_UP, 9)])  # an index the hero's nodes do not reach: nothing landed
	_hear(
		[_knights(SimEvent.Kind.ABILITY_USED, MADE_UP), _knights(SimEvent.Kind.HIT, &"", -2, -1, 5)]
	)
	var order: Array[int] = []
	for word: String in ["started", "used", "landed", "struck"]:
		order.append(stand.told.find(word))
		assert_has(stand.told, word, "told %s" % word)
	assert_eq(order, [0, 1, 2, 4] as Array[int], "in that order: %s" % [stand.told])
	var backswing: AugmentDef = Content.ability(MADE_UP).augments[2]
	assert_eq(stand.effects.size(), 1, "one landing told")
	if not stand.effects.is_empty():
		assert_eq(stand.effects[0], backswing.adds[0], "the effect told is the augment's")
	var heard: int = stand.told.size()
	_use(UNTAKEN)
	_use(CLEAVE)
	assert_eq(stand.told.size(), heard, "told of no other ability")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_taken_ability_is_drawn_once() -> void:
	var spells: SpellEffects = _fx.spell_effects
	var abilities: AbilityEffects = _fx.ability_effects
	var bursts_before: int = _world.fx.count(LaterEffects.BUDGET)
	_hear([_knights(SimEvent.Kind.ABILITY_STARTED, CLEAVE, -2, -1, 4)])
	var moving: Array[StringName] = _world.character(_knight).moves.names()
	assert_false(moving.is_empty(), "its move plays")
	_use(CLEAVE, 2)
	assert_has(abilities.names_over(_knight), "Cinder Cleave", "its name over the user")
	assert_eq(spells.live(), 0, "no spell particle")
	assert_eq(abilities.rings().size(), 0, "no ring of AbilityEffects")
	var laid: SimEvent = _knights(SimEvent.Kind.EFFECT_LAID, CLEAVE, BACKSWING, -1, 5)
	laid.x = _monster_x()
	laid.radius = 1.5
	_hear([laid, _landing(CLEAVE, BACKSWING)])
	assert_eq(_world.later_effects.marks(), 0, "no LaterEffects mark")
	assert_eq(_world.fx.count(LaterEffects.BUDGET), bursts_before, "no LaterEffects burst")
	assert_gt(_drawer().drawn(CLEAVE), 0, "the Knight's drawer draws it")
	_show_for(1.0)
	_world.class_drawers.put(TakingNothing.new(&"witch_doctor"))
	_hear([_knights(SimEvent.Kind.ABILITY_STARTED, UNTAKEN, -2, -1, 4)])
	_show_for(0.1)
	_use(UNTAKEN)
	assert_gt(spells.particles(&"juju").size(), 0, "Big Juju's skull")
	var heavy: int = 0
	for particle: FxParticle in abilities.all_particles():
		heavy += 1 if particle.kind == &"heavy" else 0
	assert_gt(heavy, 0, "Big Juju's heavy blow")
	assert_eq(_drawer().drawn(UNTAKEN), 0, "nothing of Big Juju's in the drawer")


# --- R3 ------------------------------------------------------------------------


func test_r3_whole_pixels_in_the_class_colours() -> void:
	var drawer: ClassDrawer = _drawer()
	assert_eq(drawer.get_parent(), _world, "a child of the world")
	assert_lt(drawer.get_index(), _world.effects_layer.get_index(), "beside the effects layer")
	assert_ne(drawer.get_parent(), _world.effects_layer, "not inside it")
	assert_eq(drawer.z_index, World.EFFECTS_Z, "at its height")
	assert_false(drawer.z_as_relative, "absolute")
	assert_true(drawer.visibility_layer & WorldGlow.LAYER != 0, "on the glow's layer")
	_hold(EVERY_NODE)
	_use(CLEAVE, 2)
	_show_for(0.1)
	_hear([_landing(CLEAVE, BACKSWING), _landing(CLEAVE, SCORCHED)])
	var drawn: Dictionary[Vector2i, Color] = await _drawing()
	assert_gt(drawn.size(), 50, "it drew")
	var tone: DeepglowTone = Deepglow.of_class(&"knight")
	var allowed: Array[Color] = [tone.colour, tone.hot, tone.dim, Color.WHITE]
	var strays: Array[Color] = []
	for place: Vector2i in drawn:
		var colour: Color = drawn[place]
		if not allowed.has(colour) and not strays.has(colour):
			strays.append(colour)
		assert_eq(colour.a, 1.0, "opaque")
	assert_eq(strays, [] as Array[Color], "only the Knight's three and white")
	assert_eq(drawer.global_position, Vector2.ZERO, "its pixels are the world's whole pixels")


# --- R4 ------------------------------------------------------------------------


func test_r4_caps_and_a_still_drawer() -> void:
	var drawer: ClassDrawer = _drawer()
	assert_eq(ClassDrawer.MOST_ACTS, 24)
	assert_eq(ClassDrawer.MOST_SPARKS, 160)
	var use: SimEvent = _knights(SimEvent.Kind.ABILITY_USED, CLEAVE)
	var first: ClassDrawer.Act = drawer.begin(&"test", use, 1.0)
	for i: int in ClassDrawer.MOST_ACTS:
		drawer.begin(&"test", use, 1.0)
	assert_eq(drawer.acts().size(), ClassDrawer.MOST_ACTS, "24 acts at most")
	assert_false(drawer.acts().has(first), "the 25th ended the first")
	drawer.spark(Vector2(100, 100), Vector2.ZERO, Color.WHITE, 0.05)
	for i: int in ClassDrawer.MOST_SPARKS:
		drawer.spark(Vector2(100, 100), Vector2.ZERO, Color.WHITE, 1.0)
	assert_eq(drawer.sparks(), ClassDrawer.MOST_SPARKS, "160 sparks at most")
	drawer.advance(0.1, false)
	assert_eq(
		drawer.sparks(), ClassDrawer.MOST_SPARKS, "the 161st ended the first, short-lived one"
	)
	for i: int in 30:
		drawer.advance(0.1, false)
	assert_eq(drawer.acts().size() + drawer.sparks(), 0, "all over")
	var redraws: int = drawer.redraws
	for i: int in 10:
		drawer.advance(0.1, false)
	assert_eq(drawer.redraws, redraws, "with none live it does not redraw")
	drawer.begin(&"test", use, 0.15)
	redraws = drawer.redraws
	drawer.advance(0.1, false)
	drawer.advance(0.1, false)
	assert_eq(drawer.acts().size(), 0, "the act is over")
	assert_eq(drawer.redraws, redraws + 2, "it redrew while it lived, and once more to clear")
	drawer.advance(0.1, false)
	assert_eq(drawer.redraws, redraws + 2, "then not again")


# --- R5 ------------------------------------------------------------------------


func test_r5_nothing_for_stale_events_and_cleared_in_a_stall() -> void:
	var drawer: ClassDrawer = _drawer()
	_frame(World.ANIMATE_TICKS * 3)  # far enough in that an event can be old
	_frame(1)
	var old: SimEvent = _knights(SimEvent.Kind.ABILITY_USED, CLEAVE)
	old.tick = _sim.tick - World.ANIMATE_TICKS - 2
	var drawn: int = drawer.drawn(CLEAVE)
	_hear([old])
	assert_eq(drawer.drawn(CLEAVE), drawn, "an old event begins nothing")
	var clears: Array[SimEvent.Kind] = [
		SimEvent.Kind.PARTY_WIPED,
		SimEvent.Kind.DEPTH_CHANGED,
		SimEvent.Kind.AREA_CHANGED,
	]
	for kind: SimEvent.Kind in clears:
		_use(CLEAVE, 2)
		assert_gt(drawer.acts().size() + drawer.sparks(), 0, "a cleave shows")
		_hear([SimEvent.new(kind, _sim.tick, -1, -1)])
		assert_eq(drawer.acts().size() + drawer.sparks(), 0, "%s leaves nothing" % kind)
	_use(CLEAVE, 2)
	assert_gt(drawer.acts().size() + drawer.sparks(), 0, "a cleave shows")
	for i: int in World.STALL_TICKS + 5:
		_sim.step()
	_world.sync(STEP)
	assert_true(_world.catching_up(), "a stall")
	assert_eq(drawer.acts().size() + drawer.sparks(), 0, "catching up leaves nothing")
	_frame(1)
	var stand: Stand = _stand()
	for kind: SimEvent.Kind in [SimEvent.Kind.STATUS_BEGAN, SimEvent.Kind.DIED]:
		_hear([_knights(SimEvent.Kind.ABILITY_STARTED, MADE_UP, -2, -1, 8)])
		assert_eq(_acts(&"wind", stand).size(), 1, "a wind-up's act")
		var lost: SimEvent = SimEvent.new(kind, _sim.tick, _knight, _knight)
		lost.status = AbilityEffect.Status.STUNNED
		if kind == SimEvent.Kind.STATUS_BEGAN:
			lost.source_id = _monster_id(0)
		_hear([lost])
		assert_eq(_acts(&"wind", stand).size(), 0, "a user lost in its wind-up leaves none")
	_hear([_knights(SimEvent.Kind.ABILITY_STARTED, MADE_UP, -2, -1, 8)])
	_hear([_knights(SimEvent.Kind.ABILITY_USED, MADE_UP)])
	var stunned: SimEvent = SimEvent.new(SimEvent.Kind.STATUS_BEGAN, _sim.tick, -1, _knight)
	stunned.status = AbilityEffect.Status.STUNNED
	_hear([stunned])
	assert_eq(_acts(&"wind", stand).size(), 1, "one stunned after its use keeps it")
	_hear([_knights(SimEvent.Kind.ABILITY_STARTED, MADE_UP, -2, -1, 8)])
	_hold(EVERY_NODE)
	_use(CLEAVE, 1)
	var cut: ClassDrawer.Act = _acts(&"cleave")[0]
	var patch: ClassDrawer.Act = _acts(&"scorch")[0]
	assert_gte(patch.end_tick, 0, "with Scorched Floor the scorch is a patch")
	_hear([SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick, -1, -1, 0, true)])
	assert_true(_drawer().acts().has(cut), "the cleave that ends a fight is still drawn after it")
	assert_false(_drawer().acts().has(patch), "a patch is not")
	assert_eq(_acts(&"wind", stand).size(), 1, "the wind-up's act ends, the one used plays out")


# --- R6 ------------------------------------------------------------------------


func test_r6_at_the_games_speed() -> void:
	var drawer: ClassDrawer = _drawer()
	_world.speed = 3
	var act: ClassDrawer.Act = drawer.begin(
		&"test", _knights(SimEvent.Kind.ABILITY_USED, CLEAVE), 0.9
	)
	drawer.spark(Vector2(100, 100), Vector2(10, 0), Color.WHITE, 0.9)
	_world.sync(0.1)
	_world.sync(0.1)
	assert_true(drawer.acts().has(act), "after 0.2 s of real time it shows")
	assert_almost_eq(act.age, 0.6, 0.001, "aged three times as fast")
	assert_eq(drawer.sparks(), 1, "the spark flies")
	_world.sync(0.1)
	assert_false(drawer.acts().has(act), "after 0.3 s of real time it is gone")
	assert_eq(drawer.sparks(), 0, "so is the spark")


# --- R7 ------------------------------------------------------------------------


func test_r7_cinder_cleave() -> void:
	var knight: CharacterSprite = _world.character(_knight)
	var floor_y: float = WorldPlaces.fight_line(_sim.expedition)
	_use(CLEAVE, 0)
	var cuts: Array[ClassDrawer.Act] = _acts(&"cleave")
	assert_eq(cuts.size(), 1, "one crescent at the use")
	if cuts.is_empty():
		return
	var cut: ClassDrawer.Act = cuts[0]
	var toward: float = signf(_world.character(_monster_id(0)).position.x - knight.position.x)
	assert_eq(cut.facing, toward, "facing the enemy")
	assert_gt((cut.at.x - knight.position.x) * toward, 0.0, "in front of the Knight")
	assert_almost_eq(cut.reach, 1.5 * World.TILE, 0.01, "reaching the ability's radius")
	assert_almost_eq(cut.life, 0.8, 0.001, "hanging for 0.8 s")
	var drawn: Dictionary[Vector2i, Color] = await _drawing()
	var hot: Array[Vector2i] = []
	var top: int = roundi(floor_y)
	for place: Vector2i in drawn:
		if drawn[place] == Color.WHITE:
			hot.append(place)
		top = mini(top, place.y)
	assert_gt(hot.size(), 0, "white-hot somewhere")
	for place: Vector2i in hot:
		assert_gt((place.x - cut.at.x) * toward, 0.0, "the white is at its lead, ahead")
		assert_gt(place.y, cut.at.y, "and low, toward the floor")
	assert_lt(top, knight.position.y - SpriteBounds.canvas_height(knight) * 0.8, "up by its head")
	var scorches: Array[ClassDrawer.Act] = _acts(&"scorch")
	assert_eq(scorches.size(), 1, "a scorch")
	if not scorches.is_empty():
		assert_eq(scorches[0].at.y, floor_y, "on the room's floor")
		assert_gt((scorches[0].at.x - knight.position.x) * toward, 0.0, "under the cut")
	_show_for(0.1)
	var sparks: int = _drawer().sparks()
	_hear(
		[_knights(SimEvent.Kind.ABILITY_USED, CLEAVE), _knights(SimEvent.Kind.HIT, &"", -2, -1, 5)]
	)
	var first: int = _drawer().sparks() - sparks
	assert_between(first, 12, 20, "about sixteen sparks from the one struck")
	_hear([_knights(SimEvent.Kind.HIT, &"", _monster_id(1), -1, 5)])
	var second: int = _drawer().sparks() - sparks - first
	assert_between(second, 12, 20, "and as many from the next")
	_show_for(3.0)
	assert_eq(_acts(&"scorch").size(), 0, "the scorch is gone by 3 s")
	_show_for(1.0)
	assert_eq(_drawer().acts().size() + _drawer().sparks(), 0, "all gone by 4 s")
	var struck: CharacterSprite = _world.character(_monster_id(1))
	_drawer()._struck(_knights(SimEvent.Kind.HIT, &"", _monster_id(1), -1, 5), CLEAVE)
	var flying: Dictionary[Vector2i, Color] = await _drawing()
	assert_false(flying.is_empty(), "the sparks are drawn")
	for place: Vector2i in flying:
		assert_eq(place.x, roundi(struck.position.x), "they begin at the struck fighter's x")
	_drawer().clear()
	_hold([AbilityTree.node_of(CLEAVE, &"wide_arc")])
	_use(CLEAVE, 0)
	var wide: Array[ClassDrawer.Act] = _acts(&"cleave")
	assert_eq(wide.size(), 1, "a crescent")
	if not wide.is_empty():
		assert_almost_eq(wide[0].reach, 2.0 * World.TILE, 0.01, "wider with Wide Arc")


# --- R8 ------------------------------------------------------------------------


func test_r8_its_later_cuts_and_the_scorched_floor() -> void:
	_hold(EVERY_NODE)
	_use(CLEAVE, 1)
	var cut: ClassDrawer.Act = _acts(&"cleave")[0]
	var scorch: ClassDrawer.Act = _acts(&"scorch")[0]
	var patch: AbilityEffect = Content.ability(CLEAVE).augments[4].adds[0]
	var life: int = (
		Combatant.seconds_to_ticks(patch.delay)
		+ (patch.repeats - 1) * Combatant.seconds_to_ticks(patch.every)
	)
	assert_eq(scorch.end_tick, _sim.tick + life, "the scorch lasts the patch's ticks")
	for index: int in [BACKSWING, THIRD_CUT]:
		_show_for(0.3)
		_hear([_landing(CLEAVE, index)])
		var backs: Array[ClassDrawer.Act] = _acts(&"backswing")
		assert_eq(backs.size(), 1, "effect %d: a crescent at its landing" % index)
		if backs.is_empty():
			continue
		assert_almost_eq(backs[0].reach, cut.reach * 0.75, 0.01, "three quarters the size")
		assert_eq(backs[0].facing, -cut.facing, "swept the other way")
		_show_for(0.8)
	_show_for(1.0)
	assert_true(_drawer().acts().has(scorch), "the scorch held past its own seconds")
	var before: Dictionary[Vector2i, Color] = await _drawing()
	_hear([_landing(CLEAVE, SCORCHED)])
	var after: Dictionary[Vector2i, Color] = await _drawing()
	var tone: DeepglowTone = Deepglow.of_class(&"knight")
	assert_lt(_on_floor(before, tone.hot, scorch), _on_floor(after, tone.hot, scorch), "it flares")
	assert_gt(_on_floor(after, tone.hot, scorch), 4, "hot on the floor at the landing")
	var elsewhere: int = _on_floor(after, tone.hot, scorch, false)
	assert_eq(elsewhere, 0, "the scorch itself flares, nothing hot beside it")
	_show_for(4.0)
	assert_true(_drawer().acts().has(scorch), "it lasts while the patch does, ticks apart")
	_frame(life + 1)
	assert_false(_drawer().acts().has(scorch), "and goes with it")


## How many pixels of [param colour] [param drawn] has on the floor rows of [param scorch],
## within its span (or, without [param within], outside it).
func _on_floor(
	drawn: Dictionary[Vector2i, Color], colour: Color, scorch: ClassDrawer.Act, within: bool = true
) -> int:
	var count: int = 0
	var left: int = roundi(scorch.at.x - scorch.reach)
	var right: int = roundi(scorch.at.x + scorch.reach)
	for place: Vector2i in drawn:
		var row: int = place.y - roundi(scorch.at.y)
		var inside: bool = place.x >= left and place.x < right
		if drawn[place] == colour and (row == -1 or row == 0) and inside == within:
			count += 1
	return count


# --- R9 ------------------------------------------------------------------------


func test_r9_the_showcase_shows_it() -> void:
	var showcase: Showcase = (load(SHOWCASE_SCENE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var drawer: ClassDrawer = showcase.main.world.class_drawers.drawer(&"knight")
	showcase.skip_to(&"knight_actions")
	var cut: bool = false
	while showcase.moment() == &"knight_actions" and showcase.elapsed < 60.0:
		showcase.advance(STEP)
		for act: ClassDrawer.Act in drawer.acts():
			cut = cut or (act.ability_id == CLEAVE and act.look == &"cleave")
	assert_true(showcase.evidence.get(&"knight_actions", false) as bool, "the moment was seen")
	assert_true(cut, "a Cinder Cleave act began in it")
