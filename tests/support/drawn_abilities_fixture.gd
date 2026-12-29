class_name DrawnAbilitiesFixture
extends HudFixture
## A test of what a class's drawer ([ClassDrawer]) shows of its four abilities: a World with its
## CombatEffects (no HUD) on a seeded simulation, a hero of the class ([method _of_class], called
## in before_all) in a real fight of five monsters that cannot fall and barely hurt, every other
## hero quieted ([method _fight]).
##
## The hero then uses one ability at a time in that fight ([method _cast]), its frames as long
## together as the tick they show, so each landing comes at the tick the data gives it and the
## drawer's acts age by the simulation's seconds; or its uses and landings are told by hand, stamped
## with the simulation's tick ([method _use], [method _land]). What shows is read as acts
## ([method _sole]), sparks and pixels ([method _snap]). What every class's drawer holds is one test
## over all of them (test_380_every_drawer); a script on this fixture tests the looks its own class
## has.

const FIGHT_LIMIT: int = 20_000
## Ticks played as a fight begins: a use already begun, its later landings too, comes and goes.
const SETTLE_TICKS: int = 90
## The most ticks an ability let be used is waited for, and a party's way to its next fight.
const USE_LIMIT: int = 200
const WALK_LIMIT: int = 2000
## Health that no blow of a test gets through.
const ENDLESS: int = 1_000_000
## Far enough off that nothing set to it comes ready in a test.
const NEVER: int = 100_000
## What an ability that is used only on or for a hurt ally waits for.
const WAITS_FOR_THE_HURT: Array[AbilityDef.Condition] = [
	AbilityDef.Condition.ALLY_BELOW, AbilityDef.Condition.OTHER_ALLY_BELOW
]
## A box with every pixel a drawer puts in it.
const EVERYWHERE := Rect2i(-100_000, -100_000, 200_000, 200_000)


## A later landing the drawer handed to its look, the effect it was read as and the fighters it had
## reached.
class Shown:
	extends RefCounted
	var landing: SimEvent
	var effect: AbilityEffect
	var reached: Array[int] = []


## The fight going on; null once it is over.
var _battle: Battle:
	get:
		return _sim.expedition.battle
## The hero whose abilities are drawn, and its class's four in the class's order.
var _user: int = -1
var _four: Array[StringName] = []
## Every event the world told, and every later landing the drawer handed its look, since the fight
## was built.
var _heard: Array[SimEvent] = []
var _shown: Array[Shown] = []
## The frames a tick is shown in. A test that only counts what shows takes one, set before its
## fight; the next test has them all again.
var _tick_frames: int = GAME_STEPS_PER_TICK
## The next frame's place in its tick: at 0 it steps one.
var _tick_frame: int = 0

var _class: StringName
var _fight_seed: int


## The script draws [param class_id]'s abilities, its fights on [param seed_value].
func _of_class(class_id: StringName, seed_value: int) -> void:
	_class = class_id
	_fight_seed = seed_value
	_four = Content.hero_class(class_id).abilities.duplicate()


func before_each() -> void:
	super()
	_tick_frames = GAME_STEPS_PER_TICK


## Two real frames, in which the particles the fights retired are freed: GUT lists every one that
## still waits, and there are tens of thousands.
func after_each() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	super()


# --- The fight -----------------------------------------------------------------


## A new fight of five or more monsters, the hero holding its four abilities and
## [param augments] of them ([method _nodes]) and using none until told; every hero whole, or
## with [param hurt] at half its health.
func _fight(augments: Array[StringName] = [], hurt: bool = false) -> void:
	_sim = Simulation.new(_fight_seed)
	var hero: Hero = hero_of(_sim.party, _class)
	if hero == null:
		hero = stand_in(_sim.party, _class)
		_sim.party.artifacts.assign([_class])
	_user = hero.id
	hero.set_talents(_nodes(augments))
	CharacterSprite._created = 0  # each figure's phase, where a bat's wings are, is the same
	_build_world()
	_tick_frame = 0
	_frame_ticks = 0
	_frame_seconds = GAME_STEP * GAME_STEPS_PER_TICK / _tick_frames
	_frame_parts = [_fx.advance]
	_frame(0)
	var five: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 5
	assert_true(step_until(_sim, five, FIGHT_LIMIT), "a fight of five")
	_none_falls(2 if hurt else 1)
	_frame(0)
	for i: int in SETTLE_TICKS:
		_hush()  # each tick, as a use sets its ability's cooldown
		_frame(1)
	_hush()
	_drawer().clear()
	_heard.clear()
	_world.sim_event.connect(func(event: SimEvent) -> void: _heard.append(event))
	_shown.clear()
	var show: Callable = _drawer()._draw_landing
	_drawer()._draw_landing = func(landing: SimEvent, effect: AbilityEffect) -> void:
		var shown := Shown.new()
		shown.landing = landing
		shown.effect = effect
		for i: int in _drawer().reached_count():
			shown.reached.append(_drawer().reached(i))
		_shown.append(shown)
		show.call(landing, effect)


## The party wins the fight and walks on into its next, played up to the tick that begins it: the
## figures are still two or three tiles behind the places that has given them, and run after. In it
## too nobody falls, every hero is at half its health and the hero uses nothing until told.
func _walk_into_the_next() -> void:
	_fell_all()
	_play_tick()
	for walked: int in WALK_LIMIT:
		_play_tick()
		if _battle != null:
			_none_falls(2)
			_hush()
			return
	fail_test("the party comes to its next fight")


## From now on no blow fells anybody in the fight, only the hero has abilities, and every hero has
## its health, or one part of [param parts] of it.
func _none_falls(parts: int = 1) -> void:
	# At the start of its level, no hero reaches the next by a kill and loses the health below.
	for each: Hero in _sim.party.heroes:
		each.xp = Hero.xp_for_level(each.level)
	for monster: Combatant in _battle.monsters:
		monster.max_health = ENDLESS
		monster.health = ENDLESS
		monster.damage = 1
		monster.abilities = []
		monster.pending_action = null
	for fighter: Combatant in _battle.heroes:
		fighter.max_health = ENDLESS
		fighter.health = ENDLESS / parts
		if fighter.id != _user:
			fighter.abilities = []
			fighter.pending_action = null


func _fighter() -> Combatant:
	return _battle.combatant(_user)


## The hero's four abilities and [param augments] of them, each by its own id or its node's.
func _nodes(augments: Array[StringName]) -> Array[StringName]:
	var nodes: Array[StringName] = _four.duplicate()
	for ability: StringName in _four:
		for each: AugmentDef in Content.ability(ability).augments:
			var node: StringName = AbilityTree.node_of(ability, each.id)
			if augments.has(each.id) or augments.has(node):
				nodes.append(node)
	return nodes


## The hero uses none of its four abilities from now on.
func _hush() -> void:
	if _battle != null:
		for id: StringName in _four:
			_fighter().action_ready_tick[id] = _battle.tick + NEVER


## Of the hero's four abilities, only [param ability] may be used, from now on and whether or not
## it has struck since its last.
func _let(ability: StringName) -> void:
	_hush()
	_fighter().ready_tick = _battle.tick
	_fighter().swung_since_action = true
	_fighter().action_ready_tick[ability] = _battle.tick


## The heroes are at half their health if [param ability] heals or waits for a hurt ally, so that it
## is wanted, and whole if not, so that the hero puts nothing else first. One that heals and is used
## on an enemy has them hardly hurt: with an ally in need a hero whose strikes mend uses none of
## those. For one that waits for an enemy near, the nearest monster stands well inside that
## distance; for one that waits until it has kept something, it has just enough.
func _make_wanted(ability: StringName) -> void:
	var def: AbilityDef = Content.ability(ability)
	var hurt: bool = def.condition in WAITS_FOR_THE_HURT
	for effect: AbilityEffect in def.effects:
		hurt = hurt or effect.does == AbilityEffect.Does.HEAL
	for fighter: Combatant in _battle.heroes:
		fighter.health = fighter.max_health / (2 if hurt else 1)
	if hurt and _fighter().strikes_mend and not def.aims_at_ally():
		for fighter: Combatant in _battle.heroes:
			fighter.health = fighter.max_health / 10 * 9
	if def.condition == AbilityDef.Condition.ENEMY_WITHIN:
		var user: Combatant = _fighter()
		var near: Combatant = _battle.aim.nearest_enemy(user)
		var apart: float = minf(absf(near.x - user.x), def.condition_tiles / 2.0)
		near.x = user.x + signf(near.x - user.x) * apart
	if def.condition == AbilityDef.Condition.KEPT_AT_LEAST:
		_fighter().memory.kept = ceili(def.condition_share * _fighter().max_health)


## The ids of the monsters in the fight, dead or alive.
func _foe_ids() -> Array[int]:
	var found: Array[int] = []
	for monster: Combatant in _battle.monsters:
		found.append(monster.id)
	return found


## The ids of the living heroes in the fight.
func _ally_ids() -> Array[int]:
	var found: Array[int] = []
	for hero: Combatant in _battle.heroes:
		if hero.is_alive():
			found.append(hero.id)
	return found


## Every monster falls now: the fight ends on the next tick, as the battle finds them gone.
func _fell_all() -> void:
	for monster: Combatant in _battle.monsters:
		monster.health = 0


## The hero's next blow or landing on [param target], or on the monster nearest to it for one it
## uses on a hero, kills that and ends the fight: every other monster is dead, and no other hero
## strikes first.
func _last_left(target: int) -> void:
	var last: Combatant = _battle.combatant(target)
	if not _battle.monsters.has(last):
		last = _battle.aim.nearest_enemy(_fighter())
	for monster: Combatant in _battle.monsters:
		monster.health = 1 if monster == last else 0
		if monster != last:
			monster.state = Combatant.State.DEAD
	for hero: Combatant in _battle.heroes:
		if hero.id != _user:
			hero.ready_tick = _battle.tick + NEVER


# --- Playing -------------------------------------------------------------------


## Frames as the game plays them, [param count] of them: the first of each tick steps it.
func _play_frames(count: int = 1) -> void:
	for i: int in count:
		_frame(1 if _tick_frame == 0 else 0)
		_tick_frame = (_tick_frame + 1) % _tick_frames


## The frames left of the tick being shown, none if it is shown whole.
func _end_tick() -> void:
	while _tick_frame != 0:
		_play_frames()


## The next tick, whole.
func _play_tick() -> void:
	_end_tick()
	_play_frames(_tick_frames)


## Plays on until tick [param tick] is shown, whole.
func _play_to(tick: int) -> void:
	while _sim.tick < tick:
		_play_tick()
	_end_tick()


## Plays on to the first frame of tick [param tick], the one that steps it.
func _play_into(tick: int) -> void:
	if _sim.tick < tick:
		_play_to(tick - 1)
		_play_frames()


## A frame's seconds of game time.
func _frame_of_game() -> float:
	return 1.0 / Simulation.TICKS_PER_SECOND / _tick_frames


## Shows frames for [param seconds], no tick stepped.
func _hold_for(seconds: float) -> void:
	for i: int in roundi(seconds * Simulation.TICKS_PER_SECOND * _tick_frames):
		_frame(0)


## The hero uses [param ability]: played into the tick its [param kind] is heard in, which is not
## shown whole yet. That event; null, and a failed test, when it does not come.
func _cast(ability: StringName, kind: SimEvent.Kind = SimEvent.Kind.ABILITY_USED) -> SimEvent:
	if kind == SimEvent.Kind.ABILITY_STARTED or _fighter().pending_action == null:
		_let(ability)
	var from: int = _heard.size()
	for i: int in USE_LIMIT * _tick_frames:
		_play_frames()
		var told: SimEvent = _heard_since(from, ability, kind)
		if told != null:
			_hush()
			return told
	fail_test("the %s used %s" % [_class, ability])
	return null


## The first [param kind] event of the hero's [param ability] among those told since the
## [param from]th; null for none yet.
func _heard_since(from: int, ability: StringName, kind: SimEvent.Kind) -> SimEvent:
	for event: SimEvent in _heard.slice(from):
		if event.kind == kind and event.ability_id == ability and event.source_id == _user:
			return event
	return null


## The fighters the hero's [param kind] events named at tick [param tick], in the order told.
func _named_at(tick: int, kind: SimEvent.Kind = SimEvent.Kind.HIT) -> Array[int]:
	var found: Array[int] = []
	for event: SimEvent in _heard:
		var ours: bool = event.kind == kind and event.source_id == _user
		if ours and event.tick == tick and not found.has(event.target_id):
			found.append(event.target_id)
	return found


## Whom the hero's ability gave a [param kind] in tick [param tick], and how much of it: no status's
## burn or bleeding.
func _got(kind: SimEvent.Kind, tick: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for event: SimEvent in _heard:
		var its: bool = event.source_id == _user and event.ability_id != &"" and event.status < 0
		if its and event.kind == kind and event.tick == tick:
			found.append(Vector2i(event.target_id, event.amount))
	return found


## The tick landing [param k] (from 0) of [param effect] is due on, used at tick [param used].
static func _tick_of(effect: AbilityEffect, used: int, k: int = 0) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay) if effect.delay > 0.0 else 0
	return used + wait + k * Combatant.seconds_to_ticks(effect.every)


## The first effect [param augment] adds to [param ability] (&"": its own first that comes later).
static func _added_effect(ability: StringName, augment: StringName = &"") -> AbilityEffect:
	var def: AbilityDef = Content.ability(ability)
	if augment == &"":
		return _first_later(def)
	for each: AugmentDef in def.augments:
		if each.id == augment:
			return each.adds[0]
	return null


static func _first_later(ability: AbilityDef) -> AbilityEffect:
	for each: AbilityEffect in ability.effects:
		if each.comes_later():
			return each
	return null


# --- Told by hand --------------------------------------------------------------


## An event of [param kind] of the hero's at fighter [param target] (-2: the first monster), of
## [param ability], now.
func _by_hero(
	kind: SimEvent.Kind, ability: StringName = &"", target: int = -2, amount: int = 0
) -> SimEvent:
	var at: int = _foe_ids()[0] if target == -2 else target
	var event := SimEvent.new(kind, _sim.tick, _user, at, amount)
	event.ability_id = ability
	return event


## The hero uses [param ability] on fighter [param target] (-2: the first monster), and the blows
## it lands with it on [param struck].
func _use(ability: StringName, target: int = -2, struck: Array[int] = []) -> void:
	var events: Array[SimEvent] = [_by_hero(SimEvent.Kind.ABILITY_USED, ability, target)]
	for id: int in struck:
		events.append(_by_hero(SimEvent.Kind.HIT, ability, id, 5))
	_hear(events)


## The hero's later landing of [param ability] ([method _landing]) reaches fighter [param on], where
## it stands (-2: as [method _reaching] has it, at the first monster).
func _land(ability: StringName, augment: StringName = &"", on: int = -2) -> void:
	var x: float = NAN if on == -2 else _battle.combatant(on).x
	_hear(_reaching(_landing(ability, augment, x), on))


## [param landing] ([method _landing]'s) reaches every fighter of [param reached].
func _land_on(landing: SimEvent, reached: Array[int]) -> void:
	var events: Array[SimEvent] = [landing]
	for id: int in reached:
		events.append(_reaching(landing, id)[1])
	_hear(events)


## Fighter [param id] dies.
func _fell(id: int) -> void:
	_battle.combatant(id).health = 0
	_hear([SimEvent.new(SimEvent.Kind.DIED, _sim.tick, id, -1)])


## The hero holds its four abilities and [param augments] ([method _nodes]) from now on, as a
## fight begins, and nothing shows. For what is told by hand: the fighter in this fight goes on
## with the abilities it began it with ([method _fight]).
func _hold(augments: Array[StringName] = []) -> void:
	_drawer().clear()
	_sim.party.hero(_user).set_talents(_nodes(augments))
	_hush()
	_hear([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])


## The fight is won, as the simulation tells it, though it goes on.
func _hear_the_end() -> void:
	_hear([SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick, -1, -1, 0, true)])


## [param ability] as the hero holds it now.
func _as_held(ability: StringName) -> AbilityDef:
	var def: AbilityDef = Content.ability(ability)
	var taken: Array[StringName] = _sim.party.hero(_user).talents()
	var augments: Array[StringName] = []
	for each: AugmentDef in def.augments:
		if taken.has(AbilityTree.node_of(ability, each.id)):
			augments.append(each.id)
	return def.augmented(augments)


## A later landing of the hero's [param ability], the effect [param augment] adds (&"": its own
## first that comes later), at [param x] tiles (NAN: the first monster's place), as wide as the
## hero holds it.
func _landing(ability: StringName, augment: StringName = &"", x: float = NAN) -> SimEvent:
	var held: AbilityDef = _as_held(ability)
	var effect: AbilityEffect = DrawerEffects.added_by(held, augment)
	if augment == &"":
		effect = _first_later(held)
	return _landing_of(ability, held.effects.find(effect), x)


## A landing of the [param index]th effect of [param ability], as [method _landing] has it.
func _landing_of(ability: StringName, index: int, x: float = NAN) -> SimEvent:
	var at: float = _battle.monsters[0].x if is_nan(x) else x
	var event: SimEvent = _effect_landed(_sim, _user, ability, index, at)
	event.radius = _as_held(ability).effects[index].radius
	return event


## [param landing] ([method _landing]'s), then what its effect does to fighter [param on] (-2: the
## hero for what helps, the first monster for what hurts): a blow, a heal or a status beginning.
func _reaching(landing: SimEvent, on: int = -2) -> Array[SimEvent]:
	var effect: AbilityEffect = _as_held(landing.ability_id).effects[landing.target_id]
	var reached: int = _user if on == -2 and effect.is_helpful() else on
	match effect.does:
		AbilityEffect.Does.HEAL:
			return [landing, _by_hero(SimEvent.Kind.HEALED, &"", reached, 5)]
		AbilityEffect.Does.STATUS:
			var begun: SimEvent = _by_hero(
				SimEvent.Kind.STATUS_BEGAN, landing.ability_id, reached, 5
			)
			begun.status = effect.status
			return [landing, begun]
	return [landing, _by_hero(SimEvent.Kind.HIT, &"", reached, 5)]


# --- What shows ----------------------------------------------------------------


## The class's drawer. A script overrides it to give its own class's.
func _drawer() -> ClassDrawer:
	return _world.class_drawers.drawer(_class)


func _tone() -> DeepglowTone:
	return Deepglow.of_class(_class)


## The acts of [param look] the drawer shows.
func _acts_of(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _drawer().acts():
		if act.look == look:
			found.append(act)
	return found


## The one act of [param look] showing, or null (and a failed assert) for none or more.
func _sole(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _acts_of(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


## What the drawer worked out for [param act]; null for none.
func _shape_of(act: ClassDrawer.Act) -> RefCounted:
	return _drawer().shape_of(act) if act != null else null


## The small words showing, oldest first, and hero [param id]'s, or null.
func _small_words() -> Array[SmallWord]:
	var found: Array[SmallWord] = []
	for node: Node2D in _world.fx.nodes(SmallWord.BUDGET):
		if node is SmallWord:
			found.append(node as SmallWord)
	return found


func _word_of(id: int) -> SmallWord:
	for word: SmallWord in _small_words():
		if word.hero_id == id:
			return word
	return null


## The word the hero is saying, or nothing.
func _word_said() -> String:
	var word: SmallWord = _word_of(_user)
	return word.text if word != null else ""


## How far fighter [param id]'s figure is washed in another colour, 0 to 1.
func _washed(id: int) -> float:
	return _world.character(id).look.shown_tint()


## The drawer draws once more and is read: every pixel it put, by place.
func _snap() -> Dictionary[Vector2i, Color]:
	var drawer: ClassDrawer = _drawer()
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


## How many pixels of [param drawn] lie in [param box], of one of [param colours] (any, when none
## is given).
static func _lit(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color] = []
) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		if box.has_point(place) and (colours.is_empty() or colours.has(drawn[place])):
			found += 1
	return found


## How many hot or white pixels of [param drawn] lie in [param box].
func _bright(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> int:
	return _lit(drawn, box, [_tone().hot, Color.WHITE])


## How many pixels of [param drawn] lie within two of the line from [param from] to [param to], of
## one of [param colours].
static func _lit_along(
	drawn: Dictionary[Vector2i, Color], from: Vector2, to: Vector2, colours: Array[Color]
) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		var at := Vector2(place)
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, from, to)
		found += 1 if at.distance_to(near) <= 2.0 and colours.has(drawn[place]) else 0
	return found


## How far from [param x] the farthest pixel of [param drawn] on row [param y] (or within
## [param rows] of it) lies, of one of [param colours], each way: Vector2i(left, right).
static func _row_extent(
	drawn: Dictionary[Vector2i, Color], x: int, y: int, colours: Array[Color], rows: int = 0
) -> Vector2i:
	var reach := Vector2i.ZERO
	for place: Vector2i in drawn:
		if absi(place.y - y) <= rows and colours.has(drawn[place]):
			if place.x < x:
				reach.x = maxi(reach.x, x - place.x)
			else:
				reach.y = maxi(reach.y, place.x - x)
	return reach


## The pixel a blow on fighter [param id] strikes, and the box [param half] pixels round it.
func _mid(id: int) -> Vector2i:
	return Vector2i(_drawer().middle_of(id).round())


func _about(id: int, half: int = 14) -> Rect2i:
	return Rect2i(_mid(id) - Vector2i(half, half), Vector2i(half * 2 + 1, half * 2 + 1))


## Ends every spark flying, the acts left as they are.
func _no_sparks() -> void:
	_drawer()._fly_sparks(INF)


## 1 if the first monster stands to the right of fighter [param id] (-1: the hero), -1 if to its
## left.
func _toward_foes(id: int = -1) -> float:
	return signf(_feet_of(_foe_ids()[0]).x - _feet_of(_user if id == -1 else id).x)


## The box [param tall] pixels up from the floor, from x [param a] to [param b] and [param spare]
## pixels further out at each end.
func _over_floor(a: float, b: float, tall: int, spare: int = 0) -> Rect2i:
	var left: int = roundi(minf(a, b)) - spare
	return Rect2i(left, _floor_row() - tall, roundi(absf(b - a)) + spare * 2, tall)


## The floor's line in the fight.
func _floor_y() -> float:
	return WorldPlaces.fight_line(_sim.expedition)


func _floor_row() -> int:
	return roundi(_floor_y())


## Where fighter [param id] stands, in the world's pixels.
func _feet_of(id: int) -> Vector2:
	return _world.character(id).position
