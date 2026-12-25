extends "res://tests/support/guardian_fixture.gd"
## Acceptance tests for specs/320-what-the-world-leaves-behind/spec.md, one per requirement.

const FRAME: float = 1.0 / 60.0
const NAMES: StringName = &"ability_name"


## A pool that counts how often it is asked for the list of names showing.
class CountingPool:
	extends FxPool
	var lists: int = 0

	func nodes(kind: StringName) -> Array[Node2D]:
		if kind == NAMES:
			lists += 1
		return super(kind)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_word_goes_when_the_party_stands() -> void:
	# At 60 frames a second and at the 10 of a window behind others; and through a stall while the
	# party is down, of which the engine tells the views less than the clock ran.
	for fps: float in [60.0, 10.0]:
		for stalled: bool in [false, true]:
			for late: bool in [false, true]:
				_check_a_defeat(1.0 / fps, stalled, late)


## Plays a defeat (out of time if [param late]) by the driver's own clock, [param delta] a frame.
func _check_a_defeat(delta: float, stalled: bool, late: bool) -> void:
	var what: String = "%.3f s a frame, stalled %s, late %s" % [delta, stalled, late]
	var main: Main = _main()
	var defeat: String = "OUT OF TIME" if late else "WIPED"
	if late:
		var fighting: bool = step_until(
			main.simulation,
			func() -> bool: return main.simulation.expedition.battle != null,
			LIMIT_TICKS
		)
		assert_true(fighting, "setup: a fight")
		main.simulation.expedition.battle.tick = ticks_in(Expedition.BATTLE_LIMIT_SECONDS) - 2
	else:
		_wipe(main.simulation)
	var shown_for: float = 0.0
	for i: int in 2000:
		var clock: float = delta
		if stalled and shown_for > 0.0 and shown_for < delta * 1.5:
			clock = 2.0
		main.driver.advance(roundi(clock * 1_000_000.0))
		main.world.sync(delta)
		main.effects.advance(delta)
		var lit: bool = false
		for particle: FxParticle in main.effects.particles():
			lit = lit or particle.kind == &"light"
		if lit:
			assert_false(_says_word(main, defeat), "%s: gone by the revival's light" % what)
			break
		if _says_word(main, defeat):
			shown_for += clock
	var whole: float = GamePace.real(Expedition.REVIVE_SECONDS)
	assert_between(shown_for, whole - 2.0 * delta, whole + 2.0 * delta, "%s: till then" % what)
	main.free()


func _says_word(main: Main, word: String) -> bool:
	for text: FxText in main.effects.texts():
		if text.text == word:
			return true
	return false


# --- R2 ------------------------------------------------------------------------


func test_r2_a_blow_after_a_skipped_wind_up_lands() -> void:
	for move: StringName in MOVES:
		var main: Main = _met_with(move)
		_play_on(main, _begin_move(main, move) + ticks_in(8.0))
		await _frames()  # what the pool let go of is freed
		assert_eq(_pieces_of(main, GuardianLook.LANDING).size(), 0, "(%s: the first over)" % move)
		var boss: Combatant = _boss(main)
		for i: int in 60:
			if boss.state == Combatant.State.IDLE:
				break
			_play_on(main, 1)
		for i: int in World.STALL_TICKS:
			main.simulation.step()
		boss.action_ready_tick[move] = 0
		for i: int in 60:
			main.simulation.step()
			if boss.pending_action != null and boss.pending_action.id == move:
				break
		_frame(main, 0, _tick_seconds, [&"effects", &"hud"])
		assert_true(main.world.catching_up(), "(a frame of more ticks than are animated)")
		assert_eq(boss.pending_action, Content.ability(move), "(%s: winding up)" % move)
		assert_eq(_pieces_of(main, GuardianLook.TELL).size(), 0, "(%s: not told of)" % move)
		boss.action_ready_tick[move] = FAR
		_told.clear()
		for i: int in ticks_in(Content.ability(move).windup):
			_play_on(main, 1)
			if not _of_kind(_told, SimEvent.Kind.ABILITY_USED).is_empty():
				break
		var seen: Dictionary[String, int] = _landing_parts(main)
		var piece: String = _parts_due(move, 1).keys()[0]
		assert_true(seen.has(piece), "%s: its landing is seen: %s" % [move, seen])
		_strike_late(main, move)
		main.free()
	assert_push_error_count(0)
	assert_engine_error_count(0)


## Has [param move]'s look told of a blow and of a status once its landing is over and freed.
func _strike_late(main: Main, move: StringName) -> void:
	for piece: Node2D in _pieces_of(main, GuardianLook.LANDING):
		main.world.fx.remove(piece)
		piece.free()
	var look: GuardianLook = main.world.guardian_looks._looks[move]
	var hero_id: int = main.simulation.party.heroes[0].id
	look._strike(hero_id)
	for status: int in [AbilityEffect.Status.STUNNED, AbilityEffect.Status.BURNING]:
		var left := SimEvent.new(
			SimEvent.Kind.STATUS_BEGAN, main.simulation.tick, _boss_id, hero_id, 10
		)
		left.status = status
		look._leave(left)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_lost_fight_stills_the_quake() -> void:
	var main: Main = _met_with(&"quake")
	_play_on(main, _begin_move(main, &"quake") + 2)
	var landed: Array[Node2D] = _pieces_of(main, GuardianLook.LANDING)
	var crack: QuakeLook.Crack = landed[0] as QuakeLook.Crack
	var battle: Battle = main.simulation.expedition.battle
	for hero: Combatant in battle.heroes:
		battle.deal(_boss(main), hero, hero.health * 100, false, Battle.Via.STRIKE)
	_frame_of_the_wipe(main, &"quake")
	assert_true(main.world.fx.has(crack), "the crack closes, it is not gone at once")
	# What is left is the shake of the heroes' falls and of the quake until then, dying away at the
	# camera's own rate: anything added would hold it over that.
	var camera: WorldCamera = main.world.camera
	assert_gt(camera._shake, 0.0, "(the falls shook it)")
	var gone_in: float = 0.0
	var decay: float = exp(-WorldCamera.SHAKE_DECAY * _tick_seconds)
	for i: int in ticks_in(2.0):
		var most: float = camera._shake * decay
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		assert_lte(camera._shake, most + 0.001, "no shake is added after the wipe")
		if main.world.fx.has(crack):
			gone_in += _tick_seconds
	assert_eq(camera._shake, 0.0, "the camera comes to rest over the fallen")
	assert_almost_eq(gone_in, QuakeLook.Crack.CLOSES, 2.0 * _tick_seconds, "closed")


func test_r3_the_blow_that_beat_the_party_is_seen() -> void:
	for move: StringName in [&"royal_slam", &"grave_chill", &"ember_breath"] as Array[StringName]:
		var main: Main = _met_with(move)
		# Ember Breath's blow only burns: its party falls a tick into the sweep.
		var burns: bool = move == &"ember_breath"
		_play_on(main, _begin_move(main, move) - (0 if burns else 1))
		var battle: Battle = main.simulation.expedition.battle
		var last: Combatant = battle.combatant(_boss(main).target_id)
		for hero: Combatant in battle.heroes:
			if burns or hero != last:
				battle.deal(_boss(main), hero, hero.health * 100, false, Battle.Via.STRIKE)
		if not burns:
			last.health = 1
		_frame_of_the_wipe(main, move)
		var used: int = _of_kind(_told, SimEvent.Kind.ABILITY_USED).size()
		assert_eq(used, 0 if burns else 1, "(%s landed in that frame)" % move)
		var landed: Array[Node2D] = _pieces_of(main, GuardianLook.LANDING)
		assert_gt(landed.size(), 0, "%s: its landing is shown" % move)
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		assert_eq(_pieces_of(main, GuardianLook.LANDING), landed, "%s: and plays on" % move)
		for i: int in ticks_in(2.0):
			_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		assert_eq(_pieces_of(main, GuardianLook.LANDING).size(), 0, "%s: to its end" % move)
		main.free()


## One frame of [param main], in which the party is beaten.
func _frame_of_the_wipe(main: Main, move: StringName) -> void:
	_told.clear()
	_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
	assert_eq(_of_kind(_told, SimEvent.Kind.PARTY_WIPED).size(), 1, "(%s: beaten)" % move)


# --- R4 ------------------------------------------------------------------------


func test_r4_a_blow_lands_once_when_it_falls() -> void:
	var landed: Dictionary[bool, bool] = {}
	var later: Dictionary[bool, bool] = {}
	for hidden: bool in [false, true]:
		var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(&"clay_colossus"))
		sprite.advance(FRAME)
		sprite.play_attack(0.5, false)
		advance_for(sprite, 0.45)
		sprite.visible = not hidden
		var struck: float = sprite.monster.body.struck
		advance_for(sprite, 0.1)
		landed[hidden] = sprite.monster.body.struck < struck
		sprite.visible = true
		sprite.monster.body.struck = INF
		sprite.monster.bits.clear()
		sprite.advance(FRAME)
		later[hidden] = is_finite(sprite.monster.body.struck)
	assert_true(landed[false], "in sight, it lands as it falls")
	assert_false(landed[true], "out of sight, nothing is played")
	assert_eq(later, {false: false, true: false} as Dictionary[bool, bool], "nor once shown")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_death_frame_reads_no_sheet() -> void:
	SheetColours._kept.clear()
	FxCoin._white = null
	FxCoin._white_parts.clear()
	var before: int = SheetColours.passes
	var main: Main = _met_with(&"royal_slam")
	var king: String = "res://assets/sprites/monsters/slime_king.png"
	assert_true(SheetColours._kept.has(king), "the king's sheet is read before it falls")
	assert_eq(SheetColours.passes - before, SheetColours._kept.size(), "each sheet once")
	assert_not_null(FxCoin._white, "and so is its coins'")
	assert_eq(FxCoin._white_parts.size(), 3, "every frame of their spin")
	var read: Array[int] = _pixels_read()
	var battle: Battle = main.simulation.expedition.battle
	battle.deal(battle.heroes[0], _boss(main), 1, false, Battle.Via.STRIKE)
	_play_on(main, 1)
	main.effects.ability_effects._announce(_boss_id, Content.ability(&"royal_slam"))
	await _frames()
	assert_eq(_pixels_read(), read, "the frame it is first struck in reads nothing")
	battle.deal(battle.heroes[0], _boss(main), FAR, false, Battle.Via.STRIKE)
	_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
	await _frames()
	var colours: Dictionary[Color, int] = {}
	for bit: FxParticle in main.effects.particles():
		if bit.kind == &"guardian":
			colours[bit.color] = colours.get(bit.color, 0) + 1
	assert_gt(colours.size(), 1, "(it bursts)")
	assert_eq(_pixels_read(), read, "nor does the frame it dies in")
	_check_weights(king)


## How many sheets, bodies and regions of sheets have been read so far.
func _pixels_read() -> Array[int]:
	return [SheetColours.passes, SpriteBounds._bodies.size(), SpriteBounds._regions.size()]


## The colours kept of the sheet at [param path] against its pixels.
func _check_weights(path: String) -> void:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	var used: Dictionary[Color, int] = {}
	var total: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a >= 0.5:
				pixel.a = 1.0
				used[pixel] = used.get(pixel, 0) + 1
				total += 1
	var kept: SheetColours = SheetColours.of(load(path) as Texture2D)
	assert_eq(kept.distinct.size(), used.size(), "every colour")
	for colour: Color in used:
		var share: int = maxi(roundi(24.0 * used[colour] / total), 1)
		assert_eq(kept.weighted.count(colour), share, "%s as often as it is used" % colour)


# --- R6 ------------------------------------------------------------------------


func test_r6_later_bursts_wait_in_the_pool() -> void:
	for ended: String in ["", "a stall", "another stage", "another area"]:
		var main: Main = _met_with(&"royal_slam")
		var battle: Battle = main.simulation.expedition.battle
		battle.deal(battle.heroes[0], _boss(main), FAR, false, Battle.Via.STRIKE)
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		var bits: Dictionary[int, bool] = {}
		_note_bits(main, bits)
		assert_eq(bits.size(), CombatEffects.GUARDIAN_WAVE_SIZES[0], "the first at once")
		assert_eq(main.world.fx.count(QuestPayout.WAVES), 2, "two wait as a quest's do")
		var kinds: Dictionary[String, SimEvent.Kind] = {
			"another stage": SimEvent.Kind.DEPTH_CHANGED,
			"another area": SimEvent.Kind.AREA_CHANGED,
		}
		if ended == "a stall":
			_frame(main, World.STALL_TICKS + 1, _tick_seconds, [&"effects", &"hud"])
		elif kinds.has(ended):
			main.world.sim_event.emit(SimEvent.new(kinds[ended], main.simulation.tick))
		var due: int = 2 if ended.is_empty() else 0
		assert_eq(main.world.fx.count(QuestPayout.WAVES), due, "left after %s" % ended)
		for i: int in 60:
			main.effects.advance(FRAME)
			_note_bits(main, bits)
		var all: int = 0
		for size: int in CombatEffects.GUARDIAN_WAVE_SIZES:
			all += size
		var thrown: int = all if ended.is_empty() else CombatEffects.GUARDIAN_WAVE_SIZES[0]
		assert_eq(bits.size(), thrown, "bursts after '%s'" % ended)
		assert_false("_waves" in main.effects, "no list beside the pool's")
		main.free()


## Adds to [param bits] the pieces of a guardian's burst showing now.
func _note_bits(main: Main, bits: Dictionary[int, bool]) -> void:
	for bit: FxParticle in main.effects.particles():
		if bit.kind == &"guardian":
			bits[bit.get_instance_id()] = true


# --- R7 ------------------------------------------------------------------------


func test_r7_no_names_no_work() -> void:
	var main: Main = _main()
	var pool := CountingPool.new()
	pool.setup(main.world.effects_layer)
	main.world.fx = pool
	var shown: AbilityEffects = main.effects.ability_effects
	for names: int in 3:
		if names > 0:
			var hero: Hero = main.simulation.party.heroes[0]
			shown._announce(hero.id, Content.ability(hero.def().abilities[names - 1]))
		assert_eq(pool.count(NAMES), names, "(%d names)" % names)
		pool.lists = 0
		main.effects.advance(FRAME)
		if names < 2:
			assert_eq(pool.lists, 0, "with %d no list is made" % names)
		else:
			assert_gt(pool.lists, 0, "with two they are kept apart")
