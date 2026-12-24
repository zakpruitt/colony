extends "res://tests/acceptance/frame_061_test_base.gd"
## Acceptance tests for specs/307-a-guardians-move-seen-coming/spec.md, one per requirement.
##
## Each plays the whole main scene in the real fight of the guardian that has the move, a tick a
## frame at the game's pace. Nobody falls and the heroes hold their abilities back, so a wind-up
## runs to its end unless a test ends it. R7 is the reviewer's.

const MOVES: Array[StringName] = [&"royal_slam", &"quake", &"grave_chill", &"ember_breath"]
## Ticks into the fight before a test begins: the heroes are at their places by then.
const SETTLE: int = 40
const FAR: int = 1_000_000

## A tick in seconds on the wall.
var _tick_seconds: float = GamePace.real_of_ticks(1)
## What the world was told since [method _begin_move] last cleared it.
var _told: Array[SimEvent] = []
## The guardian [method _met_with] last put the party before.
var _boss_id: int = -1

# --- Helpers -------------------------------------------------------------------


## The main scene in the fight with the guardian that has [param move], everyone at their places.
func _met_with(move: StringName) -> Main:
	var area: AreaDef = ShowcaseGuardians.area_of(move)
	var main: Main = _main(ROOM_LARGE)
	main.ui.set_process(false)
	var sim: Simulation = main.simulation
	set_party_level(sim, area.level_at(area.guardian_stage) + 2)
	if sim.expedition.place != area.id:
		sim.expedition.travel.open[area.id] = true
		sim.set_destination(area.id, 1)
		var arrived: bool = step_until(
			sim,
			func() -> bool:
				return (
					sim.expedition.place == area.id
					and sim.expedition.state != Expedition.State.JOURNEYING
				),
			LIMIT_TICKS
		)
		assert_true(arrived, "setup: in %s" % area.id)
	before_guardian(sim, area.guardian_stage)
	assert_true(
		_until(main, func() -> bool: return _boss(main) != null), "setup: %s's fight" % move
	)
	_boss_id = _boss(main).id
	main.world.sim_event.connect(func(event: SimEvent) -> void: _told.append(event))
	_play_on(main, SETTLE)
	return main


func _boss(main: Main) -> Combatant:
	return CombatEffects.battle_guardian(main.simulation)


func _guardian_sprite(main: Main) -> CharacterSprite:
	return main.world.character(_boss(main).id)


## Plays [param ticks] frames of a tick, everyone kept whole and every ability held back.
func _play_on(main: Main, ticks: int) -> void:
	for i: int in ticks:
		var battle: Battle = main.simulation.expedition.battle
		if battle != null:
			for fighter: Combatant in battle.heroes + battle.monsters:
				if fighter.is_alive():
					fighter.health = fighter.max_health
				for ability: AbilityDef in fighter.abilities:
					fighter.action_ready_tick[ability.id] = FAR
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		main.world.ambience.advance(_tick_seconds)  # the room comes out of the dark


## Has the guardian of [param main] begin [param move] now; returns the ticks of its wind-up.
func _begin_move(main: Main, move: StringName) -> int:
	var boss: Combatant = _boss(main)
	for i: int in 60:
		if boss.state == Combatant.State.IDLE and boss.statuses.is_empty():
			break
		_play_on(main, 1)
	for i: int in 60:
		_told.clear()
		boss.action_ready_tick[move] = 0
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		boss.action_ready_tick[move] = FAR
		if boss.pending_action != null and boss.pending_action.id == move:
			return ticks_in(Content.ability(move).windup)
	fail_test("setup: %s begins" % move)
	return 0


## Puts [param status] on [param receiver] for a second, as [param source] would.
func _put_on(
	main: Main, source: Combatant, receiver: Combatant, status: AbilityEffect.Status
) -> void:
	var effect := AbilityEffect.new()
	effect.does = AbilityEffect.Does.STATUS
	effect.status = status
	effect.seconds = 1.0
	BattleStatuses.apply(main.simulation.expedition.battle, source, receiver, effect, &"longshot")


## Every piece on the effects layer under [param budget].
func _pieces_of(main: Main, budget: StringName) -> Array[Node2D]:
	return main.world.fx.nodes(budget)


func _gather_of(main: Main) -> FxGather:
	for piece: Node2D in _pieces_of(main, GuardianLook.TELL):
		if piece is FxGather:
			return piece as FxGather
	return null


## The heroes marked now, each with its mark.
func _floor_marks(main: Main) -> Dictionary[int, FxFloorMark]:
	var found: Dictionary[int, FxFloorMark] = {}
	for piece: Node2D in _pieces_of(main, GuardianLook.TELL):
		if piece is FxFloorMark and piece.visible:
			found[(piece as FxFloorMark).hero_id] = piece as FxFloorMark
	return found


func _band_of(main: Main) -> EmberBreathLook.Band:
	for piece: Node2D in _pieces_of(main, GuardianLook.TELL):
		if piece is EmberBreathLook.Band:
			return piece as EmberBreathLook.Band
	return null


## The heroes the guardian's move told of last has reached with [param kind] (and with
## [param status], if it is one), in order.
func _reached(kind: SimEvent.Kind, status: int = -1) -> Array[int]:
	var ids: Array[int] = []
	for event: SimEvent in _told:
		if event.source_id != _boss_id or event.kind != kind:
			continue
		if status >= 0 and event.status != status:
			continue
		if not ids.has(event.target_id):
			ids.append(event.target_id)
	ids.sort()
	return ids


## What the landing shows, each part and how many of it.
func _landing_parts(main: Main) -> Dictionary[String, int]:
	var parts: Dictionary[String, int] = {}
	for piece: Node2D in _pieces_of(main, GuardianLook.LANDING):
		var part: String = "something else"
		if piece is RoyalSlamLook.Burst:
			part = "burst"
		elif piece is QuakeLook.Crack:
			part = "crack"
		elif piece is GraveChillLook.Shaft:
			part = "shaft"
		elif piece is EmberBreathLook.Sweep:
			part = "sweep"
		parts[part] = parts.get(part, 0) + 1
	for piece: Node2D in _pieces_of(main, GuardianLook.CLING):
		var frost: bool = (piece as FxCling).what() == FxCling.Kind.FROST
		var part: String = "frost" if frost else "embers"
		parts[part] = parts.get(part, 0) + 1
	return parts


## The parts [param move]'s landing should show when it hits [param hit] heroes.
static func _parts_due(move: StringName, hit: int) -> Dictionary[String, int]:
	match move:
		&"royal_slam":
			return {"burst": 1}
		&"quake":
			return {"crack": 1}
		&"grave_chill":
			return {"shaft": hit, "frost": hit}
	return {"sweep": 1, "embers": hit}


func _knocked(main: Main) -> Array[int]:
	var ids: Array[int] = []
	for hero: Combatant in main.simulation.expedition.battle.heroes:
		if main.world.character(hero.id).moves.names().has(CharacterMoves.KNOCK):
			ids.append(hero.id)
	ids.sort()
	return ids


## The strokes of the boss bar in the strip under its time line.
func _strip(main: Main) -> Array[Array]:
	var found: Array[Array] = []
	for stroke: Array in await _strokes_of(main.hud.boss_bar):
		var rect: Rect2 = stroke[0]
		if main.hud.boss_bar.count_rect().encloses(rect):
			found.append(stroke)
	return found


## How much of the strip is filled, 0 to 1, below 0 when it is not drawn.
func _strip_share(main: Main) -> float:
	var strokes: Array[Array] = await _strip(main)
	if strokes.is_empty():
		return -1.0
	var fill: Rect2 = strokes[-1][0]
	return fill.size.x / main.hud.boss_bar.count_rect().size.x if strokes.size() > 1 else 0.0


# --- R1 ------------------------------------------------------------------------


func test_r1_the_wind_up_is_seen() -> void:
	for move: StringName in MOVES:
		var main: Main = _met_with(move)
		var sprite: CharacterSprite = _guardian_sprite(main)
		var struck: bool = false
		_told.clear()
		for i: int in 60:
			_play_on(main, 1)
			assert_eq(_pieces_of(main, GuardianLook.TELL).size(), 0, "%s: a plain strike" % move)
			assert_false(sprite.moves.is_moving(), "%s: no swell for a strike" % move)
		for event: SimEvent in _told:
			if event.kind == SimEvent.Kind.ATTACK_STARTED and event.source_id == _boss_id:
				struck = true
		assert_true(struck, "(the guardian struck)")
		var ticks: int = _begin_move(main, move)
		var light: DeepglowTone = Deepglow.of_area(main.simulation.expedition.place)
		var rims: Array[float] = []
		var motes: Array[int] = []
		var sizes: Array[float] = []
		var gone: int = 0
		for mark: int in [ticks / 4, ticks / 2, ticks - 2]:
			_play_on(main, mark - gone)
			gone = mark
			await _frames()
			var gathering: FxGather = _gather_of(main)
			assert_not_null(gathering, "%s: light gathers, %d ticks in" % [move, mark])
			if gathering == null:
				continue
			assert_gt(gathering.rimmed, 0, "%s: the rim follows the figure's parts" % move)
			assert_eq(gathering.rim_colour(), light.colour, "%s: in the area's light" % move)
			assert_eq(gathering.position, sprite.position, "%s: on the guardian" % move)
			assert_lt(sprite.moves.turn, 0.0, "%s: it leans back" % move)
			rims.append(gathering.rim_opacity)
			motes.append(gathering.motes)
			sizes.append(sprite.moves.scale.y)
			await _check_motes_come_in(gathering, move)
		if rims.size() == 3:
			assert_true(rims[0] < rims[1] and rims[1] < rims[2], "%s: the rim grows" % move)
			assert_true(motes[0] < motes[1] and motes[1] < motes[2], "%s: more motes" % move)
			assert_true(1.0 < sizes[0] and sizes[1] < sizes[2], "%s: it swells" % move)
			assert_gt(rims[2], 0.8, "%s: nearly whole at the blow" % move)
		_play_on(main, 4)
		assert_null(_gather_of(main), "%s: gone after the blow" % move)
		main.free()


## The motes of [param gathering], a moment apart: each is nearer the guardian's middle than it
## was, but for the few that came in and began again.
func _check_motes_come_in(gathering: FxGather, move: StringName) -> void:
	var before: PackedFloat32Array = await _mote_distances(gathering)
	gathering.advance(0.05)
	var after: PackedFloat32Array = await _mote_distances(gathering)
	var nearer: int = 0
	var further: int = 0
	for i: int in mini(before.size(), after.size()):
		if after[i] < before[i]:
			nearer += 1
		elif after[i] > before[i] + 1.5:
			further += 1
	assert_gt(nearer, before.size() / 2, "%s: the motes come in" % move)
	assert_lt(further, before.size() / 3, "%s: few begin again at once" % move)


## How far each mote is from the guardian's middle, by a draw made now.
func _mote_distances(gathering: FxGather) -> PackedFloat32Array:
	FxMove.recording = true
	gathering.queue_redraw()
	await _frames()
	FxMove.recording = false
	var middle: Vector2 = gathering.position + gathering._middle
	var found: PackedFloat32Array = []
	for i: int in gathering.strokes.size():
		if gathering.stroke_colours[i] != gathering._light.dim:
			found.append(gathering.strokes[i].get_center().distance_to(middle))
	return found


# --- R2 ------------------------------------------------------------------------


func test_r2_the_floor_says_where() -> void:
	for move: StringName in MOVES:
		var main: Main = _met_with(move)
		var ticks: int = _begin_move(main, move)
		_play_on(main, ticks - 1)
		var marks: Dictionary[int, FxFloorMark] = _floor_marks(main)
		var marked: Array[int] = marks.keys()
		marked.sort()
		var whole: Array[int] = []
		for id: int in marks:
			assert_eq(marks[id].position, main.world.character(id).position, "under its feet")
			assert_gt(marks[id].strength(), 0.85, "%s: nearly full" % move)
			if marks[id].hold == MoveReach.Hold.WHOLE:
				whole.append(id)
		whole.sort()
		var band: EmberBreathLook.Band = _band_of(main)
		var ends: Vector2 = band.ends if band != null else Vector2.ZERO
		_told.clear()
		_play_on(main, 1)
		var hit: Array[int] = _reached(SimEvent.Kind.HIT)
		match move:
			&"royal_slam":
				assert_between(hit.size(), 1, 3, "(some are in reach and some are not)")
				assert_eq(marked, hit, "the slam's marks are under those it hits")
				assert_eq(whole, [], "one weight: it reaches everyone alike")
			&"quake":
				assert_eq(hit.size(), 4, "(the quake hits all)")
				assert_eq(marked, hit, "marks under all")
				var stunned: Array[int] = _reached(
					SimEvent.Kind.STATUS_BEGAN, AbilityEffect.Status.STUNNED
				)
				assert_eq(whole, stunned, "heavier under those it stuns")
			&"grave_chill":
				assert_eq(hit.size(), 4, "(the chill hits all)")
				assert_eq(marked, hit, "marks under all")
			&"ember_breath":
				assert_eq(marked, [], "no mark each")
				assert_not_null(band, "one band")
				var burning: Array[int] = _reached(
					SimEvent.Kind.STATUS_BEGAN, AbilityEffect.Status.BURNING
				)
				assert_eq(burning.size(), 4, "(all burn)")
				for id: int in burning:
					var x: float = main.world.character(id).position.x
					assert_between(x, minf(ends.x, ends.y), maxf(ends.x, ends.y), "in the band")
		main.free()


func test_r2_a_mark_follows_its_hero() -> void:
	var main: Main = _met_with(&"quake")
	_begin_move(main, &"quake")
	_play_on(main, 2)
	var furthest: Combatant = main.simulation.expedition.battle.heroes[0]
	for hero: Combatant in main.simulation.expedition.battle.heroes:
		if absf(hero.x - _boss(main).x) > absf(furthest.x - _boss(main).x):
			furthest = hero
	var mark: FxFloorMark = _floor_marks(main).get(furthest.id)
	assert_not_null(mark, "the furthest hero is marked")
	if mark == null:
		return
	var from: float = mark.position.x
	var held_at: float = furthest.x + signf(furthest.x - _boss(main).x) * 1.5
	for i: int in 6:
		furthest.x = held_at
		_play_on(main, 1)
		var feet: Vector2 = main.world.character(furthest.id).position
		assert_eq(mark.position, feet, "it goes where its hero goes")
	assert_gt(absf(mark.position.x - from), 4.0, "(the hero moved)")


func test_r2_a_mark_is_for_who_is_in_reach_now() -> void:
	var main: Main = _met_with(&"royal_slam")
	_begin_move(main, &"royal_slam")
	_play_on(main, 2)
	var marked: Array[int] = _floor_marks(main).keys()
	assert_gt(marked.size(), 0, "someone is marked")
	if marked.is_empty():
		return
	var hero: Combatant = main.simulation.expedition.battle.combatant(marked[0])
	var away: float = signf(hero.x - _boss(main).x)
	hero.x = _boss(main).x + away * 3.5
	_play_on(main, 1)
	assert_false(_floor_marks(main).has(hero.id), "out of reach: no mark")
	hero.x = _boss(main).x + away * 1.5
	_play_on(main, 1)
	assert_true(_floor_marks(main).has(hero.id), "back in reach: marked again")
	_put_on(main, hero, hero, AbilityEffect.Status.UNTOUCHABLE)
	_play_on(main, 1)
	assert_false(_floor_marks(main).has(hero.id), "nothing reaches an untouchable hero")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_boss_bar_counts_it_in() -> void:
	for move: StringName in MOVES:
		var main: Main = _met_with(move)
		var bar: BossBarView = main.hud.boss_bar
		var plate: Vector2 = bar.size
		var line: Rect2 = bar.time_rect()
		assert_eq(await _strip_share(main), -1.0, "%s: no strip at rest" % move)
		assert_true(bar.name_label.visible, "the guardian's name")
		var ticks: int = _begin_move(main, move)
		assert_true(bar.move_label.visible, "%s is named" % move)
		assert_eq(bar.move_label.text, Content.ability(move).display_name, "by its name")
		assert_false(bar.name_label.visible, "in the guardian's name's place")
		var gone: int = 0
		for mark: int in [ticks / 4, ticks / 2, ticks - 1]:
			_play_on(main, mark - gone)
			gone = mark
			var share: float = await _strip_share(main)
			assert_between(
				share, float(mark) / ticks - 0.01, float(mark + 1) / ticks + 0.01, "its fill"
			)
		assert_eq(bar.size, plate, "the plate does not grow")
		assert_eq(bar.size.y, BossBarView.HEIGHT, "nor is it taller")
		assert_eq(bar.time_rect(), line, "the time line stays where it was")
		assert_gt(bar.count_rect().position.y, line.end.y, "the strip clear of it")
		assert_lt(bar.count_rect().end.y, bar.size.y - 1.0, "inside the plate")
		_play_on(main, 1)
		var strokes: Array[Array] = await _strip(main)
		assert_eq(
			strokes[-1] if not strokes.is_empty() else [],
			[bar.count_rect(), UiColours.colour(UiColours.WHITE)],
			"%s: a white flash at the landing" % move
		)
		_play_on(main, 4)
		assert_eq(await _strip_share(main), -1.0, "%s: then gone" % move)
		assert_true(bar.name_label.visible, "the guardian's name again")
		assert_false(bar.move_label.visible, "and not the move's")
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_each_landing_has_its_own_look() -> void:
	for move: StringName in MOVES:
		var main: Main = _met_with(move)
		var ticks: int = _begin_move(main, move)
		_play_on(main, ticks - 1)
		assert_eq(_landing_parts(main), {} as Dictionary[String, int], "%s: not yet" % move)
		main.world.camera._shake = 0.0
		_told.clear()
		_play_on(main, 1)
		var hit: Array[int] = _reached(
			SimEvent.Kind.STATUS_BEGAN if move == &"ember_breath" else SimEvent.Kind.HIT
		)
		assert_gt(hit.size(), 0, "(%s lands)" % move)
		assert_eq(_landing_parts(main), _parts_due(move, hit.size()), "%s's parts" % move)
		assert_eq(main.effects.ability_effects.rings().size(), 0, "%s: no plain ring" % move)
		assert_eq(main.effects.ability_effects.particles(&"heavy"), 0, "%s: no plain blow" % move)
		var thrown: Array[int] = []
		if move == &"royal_slam":
			thrown = hit
		assert_eq(_knocked(main), thrown, "%s: who is thrown up" % move)
		var shakes: bool = move in [&"royal_slam", &"quake"]
		assert_eq(main.world.camera._shake > 1.0, shakes, "%s: the shake" % move)
		_check_how_long(main, move)
		main.free()


## Plays [param main] on from [param move]'s landing: the shake lasts a stun's length, what clings
## to a hero its status's length, and the rest is over in a second.
func _check_how_long(main: Main, move: StringName) -> void:
	var status: Dictionary[StringName, AbilityEffect.Status] = {
		&"quake": AbilityEffect.Status.STUNNED,
		&"grave_chill": AbilityEffect.Status.WEAKENED,
		&"ember_breath": AbilityEffect.Status.BURNING,
	}
	var seconds: float = 0.0
	for effect: AbilityEffect in Content.ability(move).effects:
		if effect.does == AbilityEffect.Does.STATUS and effect.status == status.get(move, -1):
			seconds = effect.seconds
	var lasts: int = ticks_in(seconds)
	var clings: int = _pieces_of(main, GuardianLook.CLING).size()
	if lasts > 0:
		_play_on(main, lasts - 2)
	if move == &"quake":
		assert_gt(main.world.camera._shake, 1.0, "it shakes for as long as the stun")
	assert_eq(_pieces_of(main, GuardianLook.CLING).size(), clings, "%s: it still clings" % move)
	_play_on(main, maxi(ticks_in(1.5) - maxi(lasts - 2, 0), 8))
	assert_eq(_landing_parts(main), {} as Dictionary[String, int], "%s: all over with it" % move)
	assert_lt(main.world.camera._shake, 1.0, "%s: the shake too" % move)


func test_r4_it_reaches_everyone_it_hit_the_fallen_too() -> void:
	for move: StringName in MOVES:
		var main: Main = _met_with(move)
		_play_on(main, _begin_move(main, move) - 1)
		var furthest: Combatant = _boss(main)
		var marked: Array[int] = _floor_marks(main).keys()
		for hero: Combatant in main.simulation.expedition.battle.heroes:
			var hit_too: bool = marked.is_empty() or marked.has(hero.id)
			if hit_too and absf(hero.x - _boss(main).x) > absf(furthest.x - _boss(main).x):
				furthest = hero
		furthest.health = 1  # the blow kills the one it has to run furthest to
		_told.clear()
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		var burns: bool = move == &"ember_breath"
		var hit: Array[int] = _reached(
			SimEvent.Kind.STATUS_BEGAN if burns else SimEvent.Kind.HIT,
			AbilityEffect.Status.BURNING if burns else -1
		)
		assert_true(hit.has(furthest.id), "(%s hits the furthest)" % move)
		assert_eq(furthest.is_alive(), burns, "(%s: who falls to it)" % move)
		var shafts: Array[int] = []
		for piece: Node2D in _pieces_of(main, GuardianLook.LANDING):
			if piece is GraveChillLook.Shaft:
				shafts.append((piece as GraveChillLook.Shaft).hero_id)
				continue
			for id: int in hit:
				var x: float = main.world.character(id).position.x
				var span: Vector2 = _ground_of(piece)
				assert_between(x, span.x, span.y, "%s reaches hero %d" % [move, id])
		shafts.sort()
		if move == &"grave_chill":
			assert_eq(shafts, hit, "a shaft on each hero hit")
		main.free()


## The floor [param piece] of a landing covers when it is whole, from its left to its right.
static func _ground_of(piece: Node2D) -> Vector2:
	var at := Vector2.ONE * piece.position.x
	if piece is RoyalSlamLook.Burst:
		return at + Vector2(-1.0, 1.0) * (piece as RoyalSlamLook.Burst).reach
	if piece is QuakeLook.Crack:
		return at + Vector2(-1.0, 1.0) * (piece as QuakeLook.Crack).arms
	var ends: Vector2 = (piece as EmberBreathLook.Sweep).covers()
	return Vector2(minf(ends.x, ends.y), maxf(ends.x, ends.y))


func test_r4_the_shake_ends_with_its_guardian() -> void:
	var main: Main = _met_with(&"quake")
	_play_on(main, _begin_move(main, &"quake") + 2)
	assert_eq(_landing_parts(main), _parts_due(&"quake", 4), "(the crack is open)")
	_lose(main, "dead")
	_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
	assert_eq(_landing_parts(main), {} as Dictionary[String, int], "it goes with the guardian")
	main.world.camera._shake = 0.0
	_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
	assert_eq(main.world.camera._shake, 0.0, "and shakes no more")


func test_r4_one_look_put_for_another_is_told_apart() -> void:
	var main: Main = _met_with(&"quake")
	main.world.guardian_looks.put(&"quake", RoyalSlamLook)
	_play_on(main, _begin_move(main, &"quake"))
	assert_eq(_landing_parts(main), _parts_due(&"royal_slam", 4), "the other's parts are seen")
	assert_ne(_landing_parts(main), _parts_due(&"quake", 4), "which are not the quake's")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_lost_move_is_seen_to_fail() -> void:
	for move: StringName in MOVES:
		for how: String in ["stunned", "dead", "its hero fallen", "nobody to hit"]:
			var what: String = "%s, %s" % [move, how]
			var main: Main = _met_with(move)
			var ticks: int = _begin_move(main, move)
			_play_on(main, ticks / 2)
			var showing: int = _pieces_of(main, GuardianLook.TELL).size()
			assert_gt(showing, 1, "%s: told of" % what)
			var most: float = 1.0 if how == "nobody to hit" else 0.5
			_told.clear()
			if how == "nobody to hit":
				_play_on(main, ticks - ticks / 2 - 1)
				assert_false(_gather_of(main).is_lost(), "%s: told of to its end" % what)
			_lose(main, how)
			_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
			for piece: Node2D in _pieces_of(main, GuardianLook.TELL):
				assert_true((piece as FxTelling).is_lost(), "%s: it fades" % what)
				assert_between((piece as FxTelling).strength(), 0.01, most, "from where it was")
			assert_false(_guardian_swings(main), "%s: nor does it swing" % what)
			var left: float = await _strip_share(main)
			assert_between(left, 0.01, most + 0.05, "%s: the strip empties" % what)
			for i: int in 3:
				_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
				assert_lt(await _strip_share(main), left, "%s: on down" % what)
			assert_eq(_pieces_of(main, GuardianLook.TELL).size(), 0, "%s: gone in 0.2 s" % what)
			assert_eq(await _strip_share(main), -1.0, "%s: the strip too" % what)
			for event: SimEvent in _told:
				assert_ne(event.kind, SimEvent.Kind.ABILITY_USED, "(%s: it never lands)" % what)
			assert_eq(
				_landing_parts(main), {} as Dictionary[String, int], "%s: nothing lands" % what
			)
			main.free()


## True while the guardian of [param main] is seen to wind up or strike.
func _guardian_swings(main: Main) -> bool:
	var sprite: CharacterSprite = main.world.character(_boss_id)
	return sprite != null and (sprite.is_attacking() or sprite.moves.is_moving())


## Ends the wind-up under way in [param main] without a landing, [param how].
func _lose(main: Main, how: String) -> void:
	var battle: Battle = main.simulation.expedition.battle
	var boss: Combatant = _boss(main)
	match how:
		"stunned":
			_put_on(main, battle.heroes[0], boss, AbilityEffect.Status.STUNNED)
		"dead":
			battle.deal(battle.heroes[0], boss, boss.health, false, Battle.Via.STRIKE)
		"nobody to hit":
			for hero: Combatant in battle.heroes:
				_put_on(main, hero, hero, AbilityEffect.Status.UNTOUCHABLE)
		_:
			var aimed: Combatant = battle.combatant(boss.target_id)
			battle.deal(boss, aimed, aimed.health * 100, false, Battle.Via.STRIKE)


# --- R6 ------------------------------------------------------------------------


func test_r6_it_holds_a_frame() -> void:
	for move: StringName in MOVES:
		var main: Main = _met_with(move)
		var ticks: int = _begin_move(main, move)
		var tells: Array[Node2D] = _pieces_of(main, GuardianLook.TELL).duplicate()
		assert_between(tells.size(), 2, 5, "%s: a few pieces" % move)
		_play_on(main, ticks - 1)
		assert_eq(_pieces_of(main, GuardianLook.TELL), tells, "%s: none made on the way" % move)
		assert_eq(_made_by(tells), 0, "%s: a frame of its wind-up makes nothing" % move)
		_play_on(main, 1)
		var landed: Array[Node2D] = []
		landed.append_array(_pieces_of(main, GuardianLook.LANDING))
		landed.append_array(_pieces_of(main, GuardianLook.CLING))
		assert_between(landed.size(), 1, 8, "%s: a few pieces of its landing" % move)
		assert_eq(_made_by(landed), 0, "%s: nor does one of its landing" % move)
		main.free()


## How many objects some frames of [param pieces] make and keep.
func _made_by(pieces: Array[Node2D]) -> int:
	var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for i: int in 20:
		for piece: Node2D in pieces:
			(piece as FxNode).advance(0.0001)
	return int(Performance.get_monitor(Performance.OBJECT_COUNT) - before)


func test_r6_a_stall_starts_none() -> void:
	for move: StringName in MOVES:
		var main: Main = _met_with(move)
		var boss: Combatant = _boss(main)
		var ticks: int = ticks_in(Content.ability(move).windup)
		# A frame that catches up on a whole wind-up and its landing.
		boss.action_ready_tick[move] = 0
		_frame(main, ticks + World.STALL_TICKS + 30, _tick_seconds, [&"effects", &"hud"])
		var uses: int = boss.uses.get(move, 0)
		assert_gt(uses, 0, "(%s landed in the stall)" % move)
		assert_eq(_pieces_of(main, GuardianLook.TELL).size(), 0, "%s: no telling" % move)
		assert_eq(_landing_parts(main), {} as Dictionary[String, int], "%s: no landing" % move)
		# And one that comes in the middle of a wind-up being shown.
		boss.action_ready_tick[move] = FAR
		_play_on(main, 30)
		_begin_move(main, move)
		assert_gt(_pieces_of(main, GuardianLook.TELL).size(), 1, "%s: told of" % move)
		_frame(main, ticks + World.STALL_TICKS + 2, _tick_seconds, [&"effects", &"hud"])
		assert_eq(_pieces_of(main, GuardianLook.TELL).size(), 0, "%s: gone in a stall" % move)
		assert_eq(_landing_parts(main), {} as Dictionary[String, int], "%s: none after" % move)
		main.free()
