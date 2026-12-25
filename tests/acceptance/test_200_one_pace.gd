extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/200-one-pace/spec.md, one per requirement (R5a too). R2's hour of
## frames is in tests/unit/test_sim_driver.gd, and the two rules about source text (no speed named
## under game/, the pace said once) are in tools/tests/test_200_one_pace.py.
##
## The tests that watch the world play it at 60 frames a second, a tick every FRAMES_PER_TICK
## frames: the game's pace. A number of ticks is written as real seconds times the pace's ticks
## a second, 15, where the requirement names that number.

const SEED: int = 1
const ROOMS: Array[Vector2i] = [Vector2i(960, 540), Vector2i(1280, 720)]
## The most the button bar may be wide in each room, and tall in the large one (spec 068).
const BAR_WIDEST: Dictionary[Vector2i, float] = {
	Vector2i(960, 540): 317.0, Vector2i(1280, 720): 518.0
}
const BAR_TALLEST: float = 28.0
## What answered to a speed: none is a member, a method, a signal or a constant any more.
const GONE: Array[StringName] = [
	&"speed",
	&"set_speed",
	&"cycle_speed",
	&"speed_changed",
	&"SPEEDS",
	&"show_speed",
	&"speed_button",
	&"step_budget_usec",
	&"STEP_BUDGET_USEC",
	&"QUIET_SPEED",
	&"_speed",
	&"_step_extra",
	&"_extra_usec",
	&"_apply_speed",
]
const WANDERER: StringName = &"hurt_wanderer"
## The pace's ticks in a real second, and in an hour.
const TICKS_A_SECOND: int = 15
const TICKS_AN_HOUR: int = 54_000
const HOUR: float = 3600.0
## A save's fields, as they were before this spec.
const SAVE_FIELDS: Array[String] = [
	"version",
	"seed",
	"tick",
	"gold",
	"heroes",
	"last_stable_depth",
	"deepest_depth",
	"target_depth",
	"auto_push",
	"upgrades",
	"auto_buy",
	"pace",
	"guardian_order",
	"side_paths",
	"area",
	"areas",
	"open_areas",
	"resources",
	"guardians_beaten",
	"bench",
	"artifacts",
]

var _save_path: String = save_path()

# --- Helpers -------------------------------------------------------------------


## True if [param object] has a member, a method, a signal or a constant called [param name].
static func _answers_to(object: Object, member: StringName) -> bool:
	var script: Script = object.get_script()
	return (
		member in object
		or object.has_method(member)
		or object.has_signal(member)
		or (script != null and script.get_script_constant_map().has(member))
	)


## The main scene laid out for [param room] with its frame and its bar settled, played by hand.
func _settled_main(room: Vector2i) -> Main:
	var main: Main = make_main()
	add_child_autofree(main)
	for node: Node in [main.driver, main.world, main.effects, main.hud]:
		node.set_process(false)
	main.ui.set_room_for_test(room)
	main.hud_layer.layer = 129  # above GUT's runner, whose window would take the keys
	main.ui.layer = 130
	main.hud.advance(STEP)
	await _frames()
	main.ui.bar.refresh()
	return main


## Whether a fresh press of [param keycode] is taken by anything in the game.
func _key_is_taken(keycode: Key) -> bool:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	get_viewport().push_input(event)
	return get_viewport().is_input_handled()


## The seconds a line that ends "m:ss" counts.
static func _clock_seconds(text: String) -> int:
	var clock: String = text.get_slice(" ", text.get_slice_count(" ") - 1)
	return clock.get_slice(":", 0).to_int() * 60 + clock.get_slice(":", 1).to_int()


## A stamped save of a new game, written to this test's file.
func _write_stamped() -> void:
	var data: Dictionary = Simulation.new(Main.SIMULATION_SEED).to_save()
	data[Main.SAVED_AT_KEY] = Time.get_unix_time_from_system()
	assert_true(SaveStore.new(_save_path).write(data), "the test's save was written")


## A main scene over this test's save, away for [param away] real seconds.
func _main_after(away: float) -> Main:
	_write_stamped()
	var main: Main = make_main()
	main.save_store = SaveStore.new(_save_path)
	main.away_seconds_override = away
	add_child_autofree(main)
	return main


# --- R1 ------------------------------------------------------------------------


func test_r1_nothing_answers_to_a_speed() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _settled_main(room)
		var purse: Purse = main.hud.purse
		for object: Object in [main, main.world, main.driver, purse, main.world.quest_props]:
			for member: StringName in GONE:
				var what: String = (
					"%s has no %s" % [(object.get_script() as Script).resource_path, member]
				)
				assert_false(_answers_to(object, member), what)

		# The key does nothing, and the help does not list it.
		assert_true(_key_is_taken(KEY_M), "(a key the game answers to is taken)")
		_key_is_taken(KEY_M)
		var tick: int = main.simulation.tick
		assert_false(_key_is_taken(KEY_F), "%s: nothing takes F" % room)
		assert_eq(main.simulation.tick, tick, "and nothing steps for it")
		for entry: Array in KeyBook.entries():
			var key: String = entry[0]
			var does: String = entry[1]
			assert_ne(key, "F", "the help lists no F")
			assert_false(does.to_lower().contains("speed"), "nor a speed: %s" % does)

		# The purse: no button, the coin where the purse begins, inside the room and clear of
		# the frame's other pieces.
		main.simulation.party.gold = 123_456
		for id: StringName in Content.resource_ids():
			main.simulation.party.set_resource(id, 88_888)
		purse.catch_up()
		main.hud.advance(Hud.GOLD_CATCH_UP_SECONDS + 0.1)
		main.hud.advance(STEP)
		await _frames()
		for child: Node in purse.get_children():
			assert_false(
				child is BaseButton, "%s: no button in the purse (%s)" % [room, child.name]
			)
		assert_eq(purse.coin_icon.position.x, Purse.PAD, "%s: the coin at the purse's edge" % room)
		var rect: Rect2 = purse.get_global_rect()
		assert_true(Rect2(Vector2.ZERO, room).encloses(rect), "%s: the purse in the room" % room)
		var others: Array[Control] = [main.hud.place_panel, main.hud.countdown, main.ui.bar]
		for frame: HeroFrameView in main.hud.frames:
			others.append(frame)
		for other: Control in others:
			assert_false(
				other.visible and rect.intersects(other.get_global_rect()),
				"%s: the purse is clear of %s" % [room, other.name]
			)

		# The button bar, as spec 068 bounds it.
		var bar: Rect2 = main.ui.bar.get_global_rect()
		assert_lte(bar.size.x, BAR_WIDEST[room], "%s: the bar no wider than its room" % room)
		if room == ROOMS[1]:
			assert_lte(bar.size.y, BAR_TALLEST, "%s: nor taller" % room)
		main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_an_hour_away_is_an_hour_at_the_pace() -> void:
	var now: float = 1_000_000.0
	var cap: float = 8.0 * HOUR
	assert_eq(Main.time_away({Main.SAVED_AT_KEY: now - HOUR}, now, cap), HOUR, "an hour ago")
	assert_eq(
		Main.time_away({Main.SAVED_AT_KEY: now - 9.0 * HOUR}, now, cap),
		8.0 * HOUR,
		"nine hours ago: eight"
	)

	var hour: Main = _main_after(HOUR)
	assert_true(hour.is_catching_up(), "an hour away is replayed")
	assert_eq(hour.replay.total_ticks, TICKS_AN_HOUR, "as 54,000 ticks")
	var before: int = hour.simulation.tick
	await wait_until(func() -> bool: return not hour.is_catching_up(), 120.0, "the replay ends")
	assert_eq(hour.simulation.tick - before, TICKS_AN_HOUR, "each of them stepped")
	assert_eq(hour.away_report.seconds, HOUR, "the report holds the real time away")
	var rows: Array[AwayStory.Row] = AwayStory.rows(hour.away_report, hour.simulation.party)
	assert_eq(rows[0].text(), "Away 1h 0m", "and says an hour")
	hour.free()

	var nine: Main = _main_after(9.0 * HOUR)
	assert_eq(nine.replay.total_ticks, 8 * TICKS_AN_HOUR, "nine hours away: eight replayed")
	assert_eq(AwayStory.duration(nine.replay.report.seconds), "8h 0m", "and eight told")
	nine.replay = null  # not replayed here: its length is what is asked
	nine.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_move_keeps_its_shape() -> void:
	# A blow: its sprite lets go in the frame the simulation's blow falls.
	_show(Simulation.new(SEED), true)
	var checked: int = 0
	for attempt: int in 40:
		if checked >= 3:
			break
		assert_true(_play_until(SimEvent.Kind.ATTACK_STARTED), "a blow is begun")
		var begun: SimEvent = _events[-1]
		for event: SimEvent in _events:
			if event.kind == SimEvent.Kind.ATTACK_STARTED:
				begun = event
		var sprite: CharacterSprite = _world.character(begun.source_id)
		if sprite == null or begun.tick != _sim.tick:
			continue
		assert_almost_eq(
			sprite._windup,
			float(begun.amount) / TICKS_A_SECOND,
			0.001,
			"its wind-up lasts its ticks at 15 a second"
		)
		var let_go: int = -1
		var fell: int = -1
		for frame: int in range(1, begun.amount * FRAMES_PER_TICK + 2 * FRAMES_PER_TICK):
			for event: SimEvent in _play_frame():
				var blow: bool = (
					event.kind in [SimEvent.Kind.HIT, SimEvent.Kind.PROJECTILE_LAUNCHED]
					and event.source_id == begun.source_id
					and event.tick == begun.tick + begun.amount
				)
				if blow and fell < 0:
					fell = frame
			if let_go < 0 and sprite._released:
				let_go = frame
		if fell < 0:
			continue  # dropped: its target fell first
		checked += 1
		assert_eq(fell, begun.amount * FRAMES_PER_TICK, "the blow falls on its tick")
		assert_almost_eq(let_go, fell, 1, "and the sprite lets go in that frame")
	assert_eq(checked, 3, "three blows watched")

	# An action's move, told by hand: its blow lands as its wind-up's ticks end.
	var foe: int = _monster()
	var knight: int = _sim.party.heroes[0].id
	var started := SimEvent.new(SimEvent.Kind.ABILITY_STARTED, _sim.tick, knight, foe, 6)
	started.ability_id = &"cinder_cleave"
	_sim._events.append(started)
	var mover: CharacterSprite = _world.character(knight)
	var landed: int = -1
	var impacts: int = mover.moves.impacts
	for frame: int in range(1, 60):
		_play_frame(false)
		if landed < 0 and mover.moves.impacts > impacts:
			landed = frame
	assert_almost_eq(landed, 6 * FRAMES_PER_TICK, 1, "a move's blow lands with its ticks")

	# A fallen hero gets up over the simulation's own seconds.
	_show(Simulation.new(SEED), true)
	for i: int in 60:
		_play_frame()
	_wipe(_sim)
	assert_true(_play_until(SimEvent.Kind.PARTY_WIPED), "the party is wiped")
	assert_true(_play_until(SimEvent.Kind.PARTY_REVIVED), "and revived")
	var hero: int = _sim.party.heroes[0].id
	var revived: int = _sim.tick
	assert_true(_world.fallen_party.is_standing(hero), "it is getting up")
	for i: int in 300:
		if not _world.fallen_party.is_standing(hero):
			break
		_play_frame()
	assert_almost_eq(
		_sim.tick - revived,
		roundi(FallenParty.STAND_SECONDS * Simulation.TICKS_PER_SECOND),
		1,
		"on its feet as many ticks later as the story's seconds"
	)

	# A wanderer walks off a tick of the party's walk each tick.
	var sim: Simulation = _party_short_of(WANDERER)
	if sim == null:
		return
	_show(sim, true)
	assert_true(_play_until(SimEvent.Kind.QUEST_DONE), "the wanderer is mended")
	_play_frame()
	var props: QuestProps = _world.quest_props
	assert_eq(props._done.size(), 1, "it stands a while")
	var body: Sprite2D = props._done.values()[0].figure
	var from: float = body.position.x
	for i: int in 600:
		if body.position.x != from:
			break
		_play_frame()
	assert_ne(body.position.x, from, "then walks off")
	from = body.position.x
	var ticks: int = 3
	for i: int in ticks * FRAMES_PER_TICK:
		_play_frame()
	var a_tick: float = World.WALK_SPEED / Simulation.TICKS_PER_SECOND
	assert_almost_eq(absf(body.position.x - from), ticks * a_tick, 0.01, "at the party's walk")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_countdown_is_real_seconds() -> void:
	# The stage's countdown: ten seconds fewer after 150 ticks.
	_make_hud(Simulation.new(SEED), true, Vector2i.ZERO, true)
	_hear_events()
	_frame_parts = [_hud.advance]
	var e: Expedition = _sim.expedition
	for i: int in 30:
		_frame(1)
	assert_gt(e.seconds_to_push(), 20.0 * GamePace.RATE, "(the push is well off)")
	var note: Label = _hud.countdown.note_label
	assert_string_starts_with(note.text, "Further in ", "the countdown to the push")
	var shown: int = _clock_seconds(note.text)
	var left: int = Combatant.seconds_to_ticks(e.seconds_to_push())
	assert_between(shown * TICKS_A_SECOND - left, 0, TICKS_A_SECOND - 1, "seconds shown times 15")
	for i: int in 10 * TICKS_A_SECOND:
		_frame(1)
	assert_eq(_clock_seconds(note.text), shown - 10, "150 ticks on, ten seconds fewer")
	# The goal of reaching the next stage counts the same seconds.
	var counted: String = ""
	for row: int in _hud.goals.count():
		if _hud.goals.detail(row).begins_with("in "):
			counted = _hud.goals.detail(row)
	assert_ne(counted, "", "a goal counts down to the push")
	assert_eq(_clock_seconds(counted), _clock_seconds(note.text), "in the countdown's seconds")

	# A fight's clock: its ticks over 15, to the second.
	var tally: TallyWindow = _hud.tally
	tally.open()
	tally.spans.choose(Tally.Span.LAST_FIGHT)
	assert_true(_step_until(_fighting), "a fight")
	var began: int = tally._fight_start
	assert_gte(began, 0, "the tally saw it begin")
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.max_health *= 50
		monster.health = monster.max_health
	for hero: Hero in _sim.party.heroes:
		hero.health = hero.max_health()
	while _sim.tick - began < 3 * TICKS_A_SECOND and _fighting():
		_frame(1)
	assert_eq(_sim.tick - began, 3 * TICKS_A_SECOND, "45 ticks of a fight")
	assert_string_ends_with(tally.text.fight_text(), ", 3 s", "read three seconds")
	assert_eq(Journal.clock(75 * TICKS_A_SECOND), "1:15", "the journal's clock too")

	# A cooldown in a tip: the seconds shown times 15 are its ticks.
	var actions: int = 0
	for id: StringName in Content.ability_ids():
		var ability: AbilityDef = Content.ability(id)
		if not ability.is_action():
			continue
		actions += 1
		var text: String = HeroAbilitiesTab.kind_text(id)
		assert_string_starts_with(text, "Action, every ", String(id))
		var seconds: float = text.trim_prefix("Action, every ").trim_suffix(" s").to_float()
		assert_almost_eq(
			seconds * TICKS_A_SECOND,
			float(Combatant.seconds_to_ticks(ability.cooldown)),
			1.0,
			"%s: %s is its cooldown's ticks over 15" % [id, text]
		)
	assert_gt(actions, 10, "every action's tip read")

	# A status's seconds left, a journey's and an attack rate.
	var stunned: AbilityEffect.Status = AbilityEffect.Status.STUNNED
	var status := ShownStatus.new(stunned, 100, 100 + 3 * TICKS_A_SECOND)
	assert_string_ends_with(StatusIcons.describe([status], 100), " 3 s", "a status: 45 ticks")
	var journey: int = Combatant.seconds_to_ticks(AreaTravel.JOURNEY_SECONDS)
	var said: int = AreaMapRow.journey_seconds()
	assert_between(said * TICKS_A_SECOND - journey, 0, TICKS_A_SECOND - 1, "a journey's seconds")
	assert_string_contains(AreaMapRow.ON_THE_WAY % said, "%d s" % said)
	var knight: Hero = _sim.party.heroes[0]
	var rate: float = (
		knight.paragon.multiplier(TrainingDef.Stat.QUICKNESS) / knight.def().attack_interval
	)
	var window: HeroWindow = _open(knight.id)
	_hud.advance(STEP)
	var between: int = Combatant.seconds_to_ticks(1.0 / rate)
	between += Combatant.seconds_to_ticks(knight.def().windup)
	var per_second: float = TICKS_A_SECOND / float(between)
	assert_almost_eq(
		window.stats.value_labels[&"stat_attack_speed"].text.to_float(),
		per_second,
		0.06,
		"attacks a real second"
	)

	# The developer clock: the ticks played over 15.
	var main: Main = make_main()
	add_child_autofree(main)
	main.driver.set_process(false)
	main.driver.advance(2_000_000)
	assert_eq(main.simulation.tick, 2 * TICKS_A_SECOND, "(two seconds of ticks)")
	var clock: Label = main.get_node("HUD/ClockLabel")
	assert_string_ends_with(clock.text, "\n2.0 s", "the clock reads two real seconds")


# --- R5a -----------------------------------------------------------------------


func test_r5a_a_hitch_breaks_nothing() -> void:
	var sim := Simulation.new(SEED)
	var driver := SimDriver.new()
	driver.simulation = sim
	autofree(driver)
	var world := World.new()
	world.simulation = sim
	add_child_autofree(world)
	world.set_process(false)
	var fx := CombatEffects.new()
	add_child_autofree(fx)
	fx.set_process(false)
	fx.setup(world, sim)
	var sound := SoundPlayer.new()
	add_child_autofree(sound)
	sound.set_process(false)
	sound.setup(world, fx, sim, null)
	var events: Array[SimEvent] = []
	world.sim_event.connect(func(event: SimEvent) -> void: events.append(event))

	var most_numbers: int = 0
	var fights_ended: int = 0
	var hits: int = 0
	var old: int = 0
	var worst_step: float = 0.0
	var worst_lag: float = 0.0
	var started_at: Dictionary[StringName, float] = {}
	var now: float = 0.0
	var too_soon: int = 0
	var too_many: int = 0
	var most_ticks: int = 0
	# 60 fps frames, and every fourth frame a hitch of 0.2 s: three ticks at once at the pace.
	for frame: int in 60 * 90:
		if fights_ended >= 3:
			break
		var delta: float = 0.2 if frame % 4 == 3 else STEP
		var before: Dictionary[int, Vector2] = {}
		for hero: Hero in sim.party.heroes:
			if world.character(hero.id) != null:
				before[hero.id] = world.feet_position(hero.id)
		events.clear()
		most_ticks = maxi(most_ticks, driver.advance(roundi(delta * 1_000_000.0)))
		world.sync(delta)
		fx.advance(delta)
		sound._process(delta)

		for event: SimEvent in events:
			if not world.is_recent(event):
				old += 1
			if event.kind == SimEvent.Kind.ENCOUNTER_ENDED:
				fights_ended += 1
			if event.kind == SimEvent.Kind.HIT:
				hits += 1
		# The most a sprite may move in a frame: a run for the game time that passed in it.
		var bound: float = World.RUN_SPEED * GamePace.RATE * delta + 0.5
		for id: int in before:
			var step: float = before[id].distance_to(world.feet_position(id))
			worst_step = maxf(worst_step, step / bound)
		var leader: Hero = sim.party.heroes[0]
		var tiles: Vector2 = sim.expedition.hero_position(leader.id)
		var goal := Vector2(tiles.x * World.TILE, (tiles.y + 1.0) * World.TILE)
		# Walking, the leader trails the party as in smooth frames; lining up for a fight is a run.
		if leader.is_alive() and sim.expedition.state == Expedition.State.TRAVELLING:
			worst_lag = maxf(worst_lag, goal.distance_to(world.feet_position(leader.id)))
		most_numbers = maxi(most_numbers, fx.live_numbers())
		assert_lte(fx.live_numbers(), CombatEffects.MAX_NUMBERS, "numbers under their cap")
		assert_lte(
			fx.live_particles(),
			CombatEffects.MAX_PARTICLES + CombatEffects.GUARDIAN_ALLOWANCE,
			"particles under their cap"
		)
		if sound.playing_count() > SoundPlayer.MAX_VOICES:
			too_many += 1
		for started: StringName in sound.drain_started():
			if now - started_at.get(started, -INF) < SoundPlayer.REPEAT_SECONDS - 0.001:
				too_soon += 1
			started_at[started] = now
		now += delta

	assert_gte(most_ticks, 3, "a hitch brought three ticks or more in a frame")
	assert_gte(fights_ended, 3, "three fights were fought through the hitches")
	assert_gt(hits, 0, "with hits")
	assert_gt(most_numbers, 0, "the effects showed numbers")
	assert_gt(started_at.size(), 0, "and sounds played")
	assert_eq(too_many, 0, "never more than the voice limit")
	assert_eq(too_soon, 0, "never the same sound twice too soon")
	assert_eq(old, 0, "no event of a frame is old merely because several ticks ran in it")
	assert_lte(worst_step, 1.0, "no sprite moved further in a frame than a run allows")
	# In smooth frames a walking sprite trails by about WALK_SPEED / FOLLOW_RATE (6 px).
	var trail: float = World.WALK_SPEED / World.FOLLOW_RATE
	assert_lt(worst_lag, 1.5 * trail, "walking, the leader trails the party as in a smooth frame")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_simulation_is_untouched() -> void:
	# A run through the driver is the run stepped by hand.
	var driver := SimDriver.new()
	driver.simulation = Simulation.new(SEED, Main.STAGE_SHAPE)
	autofree(driver)
	for i: int in 3600:
		driver.advance(16_667)
	var ticks: int = driver.simulation.tick
	assert_gt(ticks, 800, "a minute of frames stepped it")
	var by_hand := Simulation.new(SEED, Main.STAGE_SHAPE)
	for i: int in ticks:
		by_hand.step()
	assert_eq(driver.simulation.state_hash(), by_hand.state_hash(), "the same state")
	assert_eq(Simulation.TICKS_PER_SECOND, 10, "a tick is still a tenth of a game second")

	# The save's shape, and a save written by hand as an older game wrote it.
	assert_eq(Simulation.SAVE_VERSION, 13, "the save's version")
	var fields: Array = by_hand.to_save().keys()
	for field: String in SAVE_FIELDS:
		assert_has(fields, field, "a save still holds %s" % field)
	assert_does_not_have(fields, "speed", "and no speed")
	var old: Dictionary = {
		"version": Simulation.SAVE_VERSION,
		"seed": 99,
		"tick": 5000,
		"gold": 321,
		"heroes":
		[
			{"class": "knight", "level": 4, "xp": 300, "talents": [], "used": [], "paragon": {}},
			{"class": "mage", "level": 2, "xp": 60, "talents": [], "used": [], "paragon": {}},
		],
		"last_stable_depth": 3,
		"deepest_depth": 4,
		"target_depth": 4,
		"auto_push": false,
		"upgrades": {},
		"auto_buy": false,
		"pace": "steady",
		"guardian_order": "challenge",
		"side_paths": "explore",
		"area": "mossy_hollow",
		"areas": {},
		"open_areas": ["mossy_hollow"],
		"resources": {},
		"guardians_beaten": [],
		"bench": [],
		"artifacts": [],
		"saved_at": 1_700_000_000.0,
	}
	var loaded: Simulation = Simulation.from_save(_through_json(old), Main.STAGE_SHAPE)
	assert_not_null(loaded, "an old save loads")
	if loaded != null:
		assert_eq(loaded.tick, 5000, "at its tick")
		assert_eq(loaded.party.gold, 321, "with its gold")
		assert_eq(loaded.expedition.last_stable_depth, 3, "and its stable stage")
