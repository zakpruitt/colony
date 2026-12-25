extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/035-party-orders/spec.md, one per requirement.
##
## The HUD tests build a World on a seeded simulation with the CombatEffects and the Hud on it,
## every _process turned off, and step it by hand; the key tests run the main scene. Nothing here
## reads or writes the real save or settings file: saves are dictionaries passed through JSON in
## memory, and the main scene run here has neither.

## State hashes of an untouched simulation every 600 ticks up to 20 minutes, recorded on dev at
## 3f48247, before this spec changed any sim code.
## Re-recorded by spec 036, whose opening (stability, respawn and XP) is quicker.
## Re-recorded by spec 052, whose hash includes the resources the party holds; the game is
## otherwise the same (test_052 R11 checks it against spec 016's hashes from before).
## Re-recorded by spec 104, whose quests take longer and are worked by every able hero.
## Re-recorded by spec 139, whose new party fights with the starters' four abilities.
## Re-recorded by spec 222, whose kills pay by level and whose fallen heroes learn too.
## Re-recorded by spec 224, whose guardians are walls a beaten party keeps from.
## Re-recorded by spec 227, whose kills are counted by area and pay more as its ranks grow.
## Re-recorded by spec 229, whose XP curve, guardians and prices are fitted to the hours.
## Re-recorded by spec 248, whose champions are tougher and pay more where a run meets one.
## Re-recorded by spec 298, whose guardians have a move of their own and lighter strikes.
## Re-recorded by spec 308, whose Spider, Ogre, Wraith and Fire imp have a trick each.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
## Re-recorded by spec 348, whose Shared Wall lasts longer and whose Mend is aimed as it begins.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const RECORDED_HASHES: Dictionary = {
	7:
	[
		584059314,
		4255942883,
		3849194240,
		2737410186,
		1549397438,
		3987930254,
		1708202051,
		1043231753,
		291025735,
		1711817818,
		3141795698,
		1408551687,
		598607766,
		3213018456,
		929750203,
		2225254983,
		683904667,
		449858754,
		754772726,
		1240379054
	],
	29:
	[
		2238474622,
		3913370087,
		1902924116,
		2528794690,
		1282840408,
		2657310471,
		703548845,
		3826993116,
		2255843351,
		3642856119,
		2030025461,
		238786627,
		3088130679,
		1156363042,
		4260696197,
		3891673634,
		3231638511,
		2197897727,
		3120064310,
		646050696
	],
}
const SEED: int = 1
const TOP_BAND: float = 28.0
const STRONG_LEVEL: int = 40
const GUARDIAN_DEPTH: int = 5
const TICKS_PER_SECOND: int = 10
const HOUR_TICKS: int = 36_000
const R6_SEEDS: Array[int] = [1, 2, 3]
## The heroes' level from which a party switched to Challenge should beat the first guardian.
const SWITCH_LEVEL: int = 9
const EPSILON: float = 0.0001
const CAUTIOUS: Expedition.Pace = Expedition.Pace.CAUTIOUS
const STEADY: Expedition.Pace = Expedition.Pace.STEADY
const BOLD: Expedition.Pace = Expedition.Pace.BOLD
const CHALLENGE: Expedition.GuardianOrder = Expedition.GuardianOrder.CHALLENGE
const HOLD: Expedition.GuardianOrder = Expedition.GuardianOrder.HOLD

## The orders panel the tests look at: the main scene's Orders window's content (spec 058 moved
## the panel onto the UI layer), or one made on its own over a loaded save.
var _orders: OrdersPanel
var _main: Main

# --- Helpers -------------------------------------------------------------------


func after_each() -> void:
	super()
	_sim = null
	_world = null
	_fx = null
	_hud = null
	_orders = null
	_main = null


## Runs the main scene with its processing off, laid out for the smallest UI room, and points the
## tests' simulation, world and HUD at its own.
func _make_main() -> Main:
	_main = make_main()
	add_child_autofree(_main)
	_main.driver.set_process(false)
	_main.world.set_process(false)
	_main.effects.set_process(false)
	_main.hud.set_process(false)
	_main.ui.set_room_for_test(Vector2i(960, 540))
	_sim = _main.simulation
	_world = _main.world
	_fx = _main.effects
	_hud = _main.hud
	_frame_parts = [_hud.advance]
	_orders = _main.ui.windows.window(UiRoot.ORDERS).content as OrdersPanel
	_hud.advance(0.0)
	return _main


func _any_names(problems: PackedStringArray, field: String) -> bool:
	for problem: String in problems:
		if problem.contains(field):
			return true
	return false


func _populated(sim: Simulation, depth: int) -> int:
	for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
		if sim.expedition.chambers.is_populated(depth, room.index):
			return room.index
	return -1


## Puts the party on [param depth], just outside chamber [param index], walking into it.
func _approach(sim: Simulation, depth: int, index: int) -> void:
	var e: Expedition = sim.expedition
	sim.set_auto_push(false)
	e.depth = depth
	e.target_depth = depth
	var room: LabyrinthChamber = sim.labyrinth.level(depth).chambers[index]
	e.x = room.rect.position.x - 0.1
	e.facing = 1


## The guardian's chamber at [param depth], and the column just outside it the party turns at.
func _mouth(sim: Simulation, depth: int) -> float:
	var shaft: LabyrinthChamber = FlatRooms.way_on(sim.labyrinth.level(depth))
	return shaft.rect.position.x - 1.0 if shaft.index > 0 else float(shaft.rect.end.x)


func _in_guardian_chamber(sim: Simulation, depth: int) -> bool:
	var e: Expedition = sim.expedition
	if e.depth != depth:
		return false
	var shaft: LabyrinthChamber = FlatRooms.way_on(sim.labyrinth.level(depth))
	return floori(e.x) >= shaft.rect.position.x and floori(e.x) < shaft.rect.end.x


func _fighting_guardian(sim: Simulation) -> bool:
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return false
	for monster: Combatant in battle.monsters:
		var def: MonsterDef = Content.monster(monster.def_id)
		if def != null and def.guardian:
			return true
	return false


## The party fights a chamber on stage 1 at [param pace], every hero at [param share] of its health
## and nobody hurt or healed in the fight; true if it rests afterwards.
func _rests_after_fight_at(pace: Expedition.Pace, share: float) -> bool:
	var sim := Simulation.new(SEED)
	sim.set_pace(pace)
	sim.step()
	assert_eq(sim.expedition.pace, pace, "the pace is set")
	_approach(sim, 1, _populated(sim, 1))
	for i: int in 50:
		sim.step()
		if sim.expedition.state == Expedition.State.FIGHTING:
			break
	var battle: Battle = sim.expedition.battle
	assert_not_null(battle, "a fight starts")
	if battle == null:
		return false
	for fighter: Combatant in battle.heroes:
		fighter.health = roundi(share * fighter.max_health)
		fighter.heal_power = 0
	for monster: Combatant in battle.monsters:
		monster.health = 0  # beaten before anyone strikes
	sim.step()
	assert_eq(battle.result(), Battle.Result.HEROES_WON, "the heroes win at once")
	for hero: Hero in sim.party.heroes:
		assert_eq(hero.health, roundi(share * hero.max_health()), "nobody hurt or healed")
	return sim.expedition.state == Expedition.State.RESTING


# --- R1 ------------------------------------------------------------------------


func test_r1_pace() -> void:
	assert_eq(Simulation.new(SEED).expedition.pace, STEADY, "Steady by default")
	var cases: Array = [[CAUTIOUS, 0.8], [STEADY, 0.6], [BOLD, 0.4]]
	for entry: Array in cases:
		var pace: Expedition.Pace = entry[0]
		var share: float = entry[1]
		var pace_name: String = Expedition.Pace.keys()[pace]
		assert_true(_rests_after_fight_at(pace, share - 0.05), "%s rests just below" % pace_name)
		assert_false(_rests_after_fight_at(pace, share + 0.05), "%s goes on above" % pace_name)


# --- R2 ------------------------------------------------------------------------


func test_r2_guardians() -> void:
	var sim := Simulation.new(SEED)
	var e: Expedition = sim.expedition
	assert_eq(e.guardian_order, CHALLENGE, "Challenge by default")
	raise_party(sim, STRONG_LEVEL)
	e.stable_seconds = 60.0
	sim.set_guardian_order(HOLD)
	sim.step()
	before_guardian(sim, GUARDIAN_DEPTH, 6.0)
	var mouth: float = _mouth(sim, GUARDIAN_DEPTH)
	var turned_at_mouth: bool = false
	var stable: bool = false
	var holding_seen: bool = false
	for i: int in 3000:
		var facing: int = e.facing
		sim.step()
		for event: SimEvent in sim.drain_events():
			if event.kind == SimEvent.Kind.STABLE_DEPTH_REACHED and event.amount == GUARDIAN_DEPTH:
				stable = true
		holding_seen = holding_seen or e.is_holding()
		if e.facing != facing and absf(e.x - mouth) < EPSILON:
			turned_at_mouth = true
		assert_false(_fighting_guardian(sim), "no battle with a living guardian under Hold")
		assert_false(_in_guardian_chamber(sim, GUARDIAN_DEPTH), "never in its chamber")
		if _fighting_guardian(sim) or _in_guardian_chamber(sim, GUARDIAN_DEPTH):
			return
	assert_eq(e.depth, GUARDIAN_DEPTH, "it keeps hunting on the guardian's level")
	assert_true(turned_at_mouth, "it turns back at the chamber's mouth")
	assert_true(holding_seen, "it is holding")
	assert_true(stable, "the level still becomes stable")
	assert_eq(e.last_stable_depth, GUARDIAN_DEPTH, "stable as any other level")

	# Challenge sends it in on its next pass: no more turning at the mouth.
	sim.set_guardian_order(CHALLENGE)
	var met: bool = false
	var turned_again: bool = false
	var pass_ticks: int = roundi(Labyrinth.LEVEL_WIDTH / Expedition.PARTY_SPEED * TICKS_PER_SECOND)
	for i: int in pass_ticks * 4:
		var facing: int = e.facing
		sim.step()
		sim.drain_events()
		if e.facing != facing and absf(e.x - mouth) < EPSILON:
			turned_again = true
		if _fighting_guardian(sim):
			met = true
			break
	assert_true(met, "Challenge sends it in")
	assert_false(e.is_holding(), "no longer holding")
	assert_false(turned_again, "on its next pass")
	var slain: bool = false
	for i: int in 3000:
		sim.step()
		if not _of_kind(sim.drain_events(), SimEvent.Kind.GUARDIAN_SLAIN).is_empty():
			slain = true
			break
	assert_true(slain, "the strong party beats it")

	# A beaten guardian's chamber is crossed under Hold.
	sim.set_guardian_order(HOLD)
	sim.step()
	before_guardian(sim, GUARDIAN_DEPTH, 6.0)
	var crossed: bool = false
	for i: int in 3000:
		sim.step()
		sim.drain_events()
		if e.depth == GUARDIAN_DEPTH + 1:
			crossed = true
			break
	assert_true(crossed, "the empty chamber is crossed under Hold")


# --- R3 ------------------------------------------------------------------------


func test_r3_commands() -> void:
	var sim := Simulation.new(SEED)
	sim.step()
	sim.drain_events()
	sim.set_pace(BOLD)
	sim.set_guardian_order(HOLD)
	assert_eq(sim.expedition.pace, STEADY, "the pace waits for the next step")
	assert_eq(sim.expedition.guardian_order, CHALLENGE, "and so does the guardian order")
	sim.step()
	assert_eq(sim.expedition.pace, BOLD, "the pace from the next step")
	assert_eq(sim.expedition.guardian_order, HOLD, "and the guardian order")
	var changed: Array[SimEvent] = _of_kind(sim.drain_events(), SimEvent.Kind.ORDER_CHANGED)
	assert_eq(changed.size(), 2, "an event for each")
	if changed.size() == 2:
		assert_eq(changed[0].target_id, 0, "0 for the pace")
		assert_eq(changed[0].amount, BOLD, "the new pace")
		assert_eq(changed[1].target_id, 1, "1 for the guardian order")
		assert_eq(changed[1].amount, HOLD, "the new order")
		assert_eq(changed[0].tick, sim.tick, "stamped with the step")
	# Asking for what is already so changes nothing.
	sim.set_pace(BOLD)
	sim.step()
	assert_true(_of_kind(sim.drain_events(), SimEvent.Kind.ORDER_CHANGED).is_empty(), "no event")
	# A value that is no order is ignored.
	var no_pace: int = 7
	var no_order: int = -3
	sim.set_pace(no_pace as Expedition.Pace)
	sim.set_guardian_order(no_order as Expedition.GuardianOrder)
	sim.step()
	assert_eq(sim.expedition.pace, BOLD, "an unknown pace is ignored")
	assert_eq(sim.expedition.guardian_order, HOLD, "an unknown order is ignored")
	assert_true(_of_kind(sim.drain_events(), SimEvent.Kind.ORDER_CHANGED).is_empty(), "no event")


# --- R4 ------------------------------------------------------------------------


func test_r4_saved() -> void:
	var sim := Simulation.new(SEED)
	sim.set_pace(CAUTIOUS)
	sim.set_guardian_order(HOLD)
	run_ticks(sim, 20)
	var data: Dictionary = _through_json(sim.to_save())
	var saved_pace: String = str(data.get("pace"))
	var saved_order: String = str(data.get("guardian_order"))
	assert_eq(saved_pace, "cautious", "the pace by name")
	assert_eq(saved_order, "hold", "the guardian order by name")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads")
	if loaded != null:
		assert_eq(loaded.expedition.pace, CAUTIOUS, "the pace comes back")
		assert_eq(loaded.expedition.guardian_order, HOLD, "and the guardian order")
	var bold: Simulation = Simulation.new(SEED)
	bold.set_pace(BOLD)
	bold.step()
	var bold_loaded: Simulation = Simulation.from_save(_through_json(bold.to_save()))
	assert_eq(bold_loaded.expedition.pace, BOLD, "Bold comes back")
	assert_eq(bold_loaded.expedition.guardian_order, CHALLENGE, "with Challenge")

	# Bad values are refused by name.
	for field: String in ["pace", "guardian_order"]:
		for bad_value: Variant in [null, 1, "fast", "Steady", true, [], {}]:
			var bad: Dictionary = data.duplicate(true)
			if bad_value == null:
				bad.erase(field)
			else:
				bad[field] = bad_value
			var problems: PackedStringArray = Simulation.save_problems(bad)
			assert_true(
				_any_names(problems, field),
				"%s %s refused by name: %s" % [field, bad_value, problems]
			)
			assert_null(Simulation.from_save(bad), "%s %s not loaded" % [field, bad_value])
	assert_push_error_count(0)
	assert_engine_error_count(0)


# --- R5 ------------------------------------------------------------------------


func test_r5_defaults_change_nothing() -> void:
	for seed_value: int in RECORDED_HASHES:
		var sim := Simulation.new(seed_value)
		var hashes: Array = []
		for i: int in 12_000:
			sim.step()
			sim.drain_events()
			if sim.tick % 600 == 0:
				hashes.append(sim.state_hash())
		var recorded: Array = RECORDED_HASHES[seed_value]
		assert_eq(hashes, recorded, "seed %d hashes as before" % seed_value)
	# An order away from its default is part of the state.
	var plain := Simulation.new(7)
	var bold := Simulation.new(7)
	var holding := Simulation.new(7)
	bold.set_pace(BOLD)
	holding.set_guardian_order(HOLD)
	for sim: Simulation in [plain, bold, holding]:
		sim.step()
	assert_ne(bold.state_hash(), plain.state_hash(), "the pace changes the hash")
	assert_ne(holding.state_hash(), plain.state_hash(), "the guardian order changes the hash")


# --- R6 ------------------------------------------------------------------------


## One hour of [param sim] at stable_seconds 120: [rests, wipes].
func _hour_counts(sim: Simulation) -> Array[int]:
	sim.expedition.stable_seconds = 120.0
	var events: Array[SimEvent] = run_ticks(sim, HOUR_TICKS)
	var rests: int = _of_kind(events, SimEvent.Kind.REST_STARTED).size()
	var wipes: int = _of_kind(events, SimEvent.Kind.PARTY_WIPED).size()
	return [rests, wipes]


func _lowest_level(sim: Simulation) -> int:
	var lowest: int = 1_000_000
	for hero: Hero in sim.party.heroes:
		lowest = mini(lowest, hero.level)
	return lowest


func test_r6_they_do_what_they_say() -> void:
	# What the orders do, not the guardian's strength: it is made weak.
	WeakGuardians.lower(gut)
	var cautious_rests: int = 0
	var bold_rests: int = 0
	var cautious_wipes: int = 0
	var bold_wipes: int = 0
	var beaten: int = 0
	for seed_value: int in R6_SEEDS:
		var cautious := Simulation.new(seed_value)
		cautious.set_pace(CAUTIOUS)
		var bold := Simulation.new(seed_value)
		bold.set_pace(BOLD)
		var c: Array[int] = _hour_counts(cautious)
		var b: Array[int] = _hour_counts(bold)
		gut.p(
			(
				"seed %d: cautious rests %d wipes %d, bold rests %d wipes %d"
				% [seed_value, c[0], c[1], b[0], b[1]]
			)
		)
		cautious_rests += c[0]
		cautious_wipes += c[1]
		bold_rests += b[0]
		bold_wipes += b[1]

		# Hold: never a guardian, never past depth 5, and still fighting and earning there.
		var held := Simulation.new(seed_value)
		held.set_guardian_order(HOLD)
		held.expedition.stable_seconds = 120.0
		var deepest: int = 1
		var guardian_fights: int = 0
		var late_fights: int = 0
		var late_gold: int = 0
		for i: int in HOUR_TICKS:
			held.step()
			deepest = maxi(deepest, held.expedition.depth)
			for event: SimEvent in held.drain_events():
				if event.kind == SimEvent.Kind.ENCOUNTER_STARTED and _fighting_guardian(held):
					guardian_fights += 1
				if i < HOUR_TICKS - 6000 or held.expedition.depth != GUARDIAN_DEPTH:
					continue
				if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
					late_fights += 1
				elif event.kind == SimEvent.Kind.GOLD_GAINED:
					late_gold += event.amount
		assert_eq(guardian_fights, 0, "seed %d: Hold never fights a guardian" % seed_value)
		assert_eq(deepest, GUARDIAN_DEPTH, "seed %d: Hold reaches depth 5, never past" % seed_value)
		assert_gt(
			late_fights,
			0,
			"seed %d: fighting on Mossy Hollow 5 in the last ten minutes" % seed_value
		)
		assert_gt(late_gold, 0, "seed %d: and earning" % seed_value)

		# Switched to Challenge as soon as every hero is level 9: the first guardian falls within
		# ten minutes.
		var switched := Simulation.new(seed_value)
		switched.set_guardian_order(HOLD)
		switched.expedition.stable_seconds = 120.0
		for i: int in HOUR_TICKS * 2:
			if _lowest_level(switched) >= SWITCH_LEVEL:
				break
			switched.step()
			switched.drain_events()
		var level: int = _lowest_level(switched)
		assert_gte(level, SWITCH_LEVEL, "seed %d: the heroes reach level 9" % seed_value)
		switched.set_guardian_order(CHALLENGE)
		var slain_at: int = -1
		for event: SimEvent in run_ticks(switched, 6000):
			if event.kind == SimEvent.Kind.GUARDIAN_SLAIN and slain_at < 0:
				slain_at = event.tick
				beaten += 1
		gut.p("seed %d: switched at level %d, slain at tick %d" % [seed_value, level, slain_at])
	gut.p(
		(
			"cautious rests %d wipes %d, bold rests %d wipes %d, beaten %d"
			% [cautious_rests, cautious_wipes, bold_rests, bold_wipes, beaten]
		)
	)
	assert_gt(cautious_rests, bold_rests, "a Cautious party rests more often than a Bold one")
	assert_lte(cautious_wipes, bold_wipes, "and wipes no more often")
	assert_gte(beaten, 2, "the guardian falls within ten minutes on two of three seeds")


# --- R7 ------------------------------------------------------------------------


func _lit_choice(order: int) -> int:
	var lit: int = -1
	var buttons: Array = _orders.choice_buttons[order]
	for i: int in buttons.size():
		var button: UiButton = buttons[i]
		if button.lit:
			assert_eq(lit, -1, "one choice lit in row %d" % order)
			lit = i
	return lit


## Spec 058 R8 moved the panel into a window on the UI layer: opened by O, its button on the
## button bar, closed by Esc when in front, and beside the other panels rather than instead of them.
func test_r7_orders_panel() -> void:
	_make_main()
	var windows: UiWindows = _main.ui.windows
	var orders: OrdersPanel = _orders
	assert_not_null(orders, "the game has an orders window")
	var button: UiButton = _main.ui.bar.buttons[UiRoot.ORDERS]
	assert_true(button.is_visible_in_tree(), "and an Orders button on the bar")
	assert_false(windows.is_open(UiRoot.ORDERS), "closed at first")
	button.pressed.emit()
	assert_true(windows.is_open(UiRoot.ORDERS), "the button opens it")
	assert_true(orders.is_visible_in_tree(), "and it shows")
	_main.ui.bar.refresh()
	assert_true(button.lit, "the button is lit while open")
	button.pressed.emit()
	assert_false(windows.is_open(UiRoot.ORDERS), "and closes it")
	press(KEY_O)
	assert_true(windows.is_open(UiRoot.ORDERS), "O opens it")
	press(KEY_O)
	assert_false(windows.is_open(UiRoot.ORDERS), "O closes it")
	press(KEY_O)
	press(KEY_ESCAPE)
	assert_false(windows.is_open(UiRoot.ORDERS), "Esc closes it")
	press(KEY_ESCAPE)
	assert_false(windows.is_open(UiRoot.ORDERS), "and does not open it")

	# A row per order: its name, the current choice explained, a button per choice.
	windows.open_window(UiRoot.ORDERS)
	_hud.advance(0.0)
	orders.advance(0.0)
	assert_eq(orders.choice_buttons.size(), 3, "three rows (spec 096 adds the side paths')")
	assert_eq(orders.name_labels[0].text, "Pace", "the pace row")
	assert_eq(orders.name_labels[1].text, "Guardians", "the guardian row")
	var pace_texts: Array[String] = []
	for choice: UiButton in orders.choice_buttons[0]:
		pace_texts.append(choice.text)
	assert_eq(pace_texts, ["Cautious", "Steady", "Bold"] as Array[String], "the paces")
	var guardian_texts: Array[String] = []
	for choice: UiButton in orders.choice_buttons[1]:
		guardian_texts.append(choice.text)
	assert_eq(guardian_texts, ["Challenge", "Hold"] as Array[String], "the guardian orders")
	assert_eq(orders.line(0), OrdersPanel.sentence(0, STEADY), "Steady explained")
	assert_string_contains(orders.line(0), "60% health", "Steady's threshold")
	assert_eq(orders.line(1), OrdersPanel.sentence(1, CHALLENGE), "Challenge explained")
	assert_eq(orders.line_labels[0].text, OrdersPanel.ASKS[0], "the line says what it decides")
	assert_eq(_lit_choice(0), STEADY, "Steady lit")
	assert_eq(_lit_choice(1), CHALLENGE, "Challenge lit")

	# A click sends the command; the choice lights at once and the simulation follows.
	(orders.choice_buttons[0][BOLD] as UiButton).pressed.emit()
	assert_eq(_lit_choice(0), BOLD, "Bold lit at once")
	assert_string_contains(orders.line(0), "40% health", "Bold explained")
	_frame(1, 0.0)
	assert_eq(_sim.expedition.pace, BOLD, "the command reached the simulation")
	(orders.choice_buttons[1][HOLD] as UiButton).pressed.emit()
	_frame(1, 0.0)
	orders.advance(0.0)
	assert_eq(_sim.expedition.guardian_order, HOLD, "Hold reached the simulation")
	assert_eq(_lit_choice(1), HOLD, "Hold lit")
	assert_eq(orders.line(1), OrdersPanel.sentence(1, HOLD), "Hold explained")
	orders.choose(0, CAUTIOUS)
	_frame(1, 0.0)
	assert_eq(_sim.expedition.pace, CAUTIOUS, "choose sends it too")
	assert_string_contains(orders.line(0), "80% health", "Cautious explained")

	# A loaded save shows the saved orders.
	_sim.set_pace(BOLD)
	_frame(1, 0.0)
	var loaded: Simulation = Simulation.from_save(_through_json(_sim.to_save()))
	var loaded_orders := OrdersPanel.new()
	add_child_autofree(loaded_orders)
	loaded_orders.setup(loaded, null)
	_orders = loaded_orders
	assert_eq(_lit_choice(0), BOLD, "a loaded save: Bold lit")
	assert_eq(_lit_choice(1), HOLD, "and Hold")
	assert_eq(loaded_orders.line(0), OrdersPanel.sentence(0, BOLD))
	_orders = orders

	# The orders stay open beside the other panels and windows.
	var others: Dictionary = {
		"the shop": [KEY_U, _hud.shop.is_open],
		"a hero window": [KEY_TAB, _hud.hero_windows.is_open],
		"the journal": [KEY_J, windows.is_open.bind(UiRoot.JOURNAL)],
		"help": [KEY_H, windows.is_open.bind(UiRoot.HELP)],
	}
	for what: String in others:
		var keycode: Key = others[what][0]
		var other_open: Callable = others[what][1]
		press(keycode)
		_hud.advance(0.0)
		var was_open: bool = other_open.call()
		assert_true(was_open, "%s opens" % what)
		assert_true(windows.is_open(UiRoot.ORDERS), "beside the orders: %s" % what)
	_hud.hero_windows.close_all()
	_hud.shop.close()

	# The game goes on behind it.
	_main.driver.advance(1_000_000)
	var tick: int = _sim.tick
	_main.driver.advance(2_000_000)
	assert_true(windows.is_open(UiRoot.ORDERS), "orders are open")
	assert_gt(_sim.tick, tick, "and the game runs behind them")


# --- R8 ------------------------------------------------------------------------


func test_r8_status_and_journal() -> void:
	_make_hud(Simulation.new(SEED), false)
	raise_party(_sim, STRONG_LEVEL)
	_sim.set_guardian_order(HOLD)
	_frame(1, 0.0)
	before_guardian(_sim, GUARDIAN_DEPTH, 3.0)
	var guardian: MonsterDef = Content.monster(_sim.expedition.chambers.guardian_of(GUARDIAN_DEPTH))
	var wanted: String = "Holding at the %s" % guardian.display_name
	assert_eq(wanted, "Holding at the Slime King", "the first guardian")
	_hud.advance(0.0)
	assert_eq(_hud.status_text(), wanted, "walking toward its chamber under Hold")
	assert_eq(_hud.place_panel.status_label.text, wanted, "shown in the status line")
	var turned: bool = false
	var hunting_seen: bool = false
	var facing: int = _sim.expedition.facing
	for i: int in 600:
		_frame(1, 0.0)
		if _sim.expedition.state != Expedition.State.TRAVELLING:
			continue
		assert_eq(_hud.status_text(), wanted, "holding while travelling, tick %d" % i)
		if _sim.expedition.facing != facing:
			turned = true
		elif turned:
			hunting_seen = true
		if hunting_seen:
			break
	assert_true(turned, "it turned back")
	assert_true(hunting_seen, "and hunts on, still holding")
	# Challenge: no longer holding. (Spec 040 R4: the party is certainly travelling here.)
	_sim.set_guardian_order(CHALLENGE)
	_frame(1, 0.0)
	assert_eq(_sim.expedition.state, Expedition.State.TRAVELLING, "travelling under Challenge")
	assert_eq(_hud.status_text(), "Heading on to stage 6", "heading on again")
	# With the target here, it only hunts.
	_sim.set_guardian_order(HOLD)
	_sim.set_target_depth(GUARDIAN_DEPTH)
	_frame(1, 0.0)
	assert_eq(_sim.expedition.state, Expedition.State.TRAVELLING, "travelling with the target here")
	assert_eq(_hud.status_text(), "Hunting on stage 5", "not holding with the target here")

	# The journal writes a line for an order change.
	_sim.set_pace(BOLD)
	_frame(1, 0.0)
	assert_eq(_hud.journal.lines()[0].get_slice("  ", 1), "Ordered a Bold pace", "the pace line")
	_sim.set_guardian_order(CHALLENGE)
	_frame(1, 0.0)
	assert_eq(
		_hud.journal.lines()[0].get_slice("  ", 1),
		"Ordered to challenge guardians",
		"the guardian line"
	)
	_sim.set_guardian_order(HOLD)
	_frame(1, 0.0)
	assert_eq(
		_hud.journal.lines()[0].get_slice("  ", 1), "Ordered to hold at guardians", "Hold's line"
	)


# --- R9 ------------------------------------------------------------------------


## The tooltip sentence [param control] has on the UI layer, checking it is one plain sentence.
func _check_tip(what: String, tip: UiTip, control: Control) -> String:
	var text: String = tip.text_for(control)
	assert_ne(text, "", "%s: a sentence" % what)
	assert_true(text.ends_with(".") or text.ends_with(")"), "%s: one sentence: %s" % [what, text])
	assert_false(text.trim_suffix(".").contains(". "), "%s: only one: %s" % [what, text])
	return text


func test_r9_explains_itself() -> void:
	_make_main()
	var seen: Dictionary[String, String] = {}
	var bar: UiButtonBar = _main.ui.bar
	var tips: UiTip = null
	for child: Node in _main.ui.frame.get_children():
		if child is UiTip and child != bar.tip and child != _main.hud.frame_tip:
			tips = child as UiTip
	assert_not_null(tips, "the orders have a tooltip")
	for order: int in _orders.choice_buttons.size():
		for choice: UiButton in _orders.choice_buttons[order]:
			var what: String = "the %s choice" % choice.text
			var text: String = _check_tip(what, tips, choice)
			assert_true(text.ends_with("."), "%s: a sentence" % what)
			assert_false(seen.has(text), "%s says what %s says" % [what, seen.get(text, "")])
			seen[text] = what


# --- R10 -----------------------------------------------------------------------


## Checks the open Orders window against everything it must stay clear of (spec 058: in UI
## pixels, inside the smallest room, above the hero frames and clear of the top band).
func _check_fits(what: String) -> void:
	_hud.advance(0.0)
	var ui: UiRoot = _main.ui
	ui.windows.open_window(UiRoot.ORDERS)
	ui.windows.window(UiRoot.ORDERS).place_at(
		ui.windows.window(UiRoot.ORDERS).default_place, Vector2(ui.room())
	)
	_orders.advance(0.0)
	await get_tree().process_frame
	var room := Rect2(Vector2.ZERO, Vector2(ui.room()))
	var panel: Rect2 = ui.windows.window(UiRoot.ORDERS).get_global_rect()
	var top_band: float = ui.world_to_ui(Vector2(0, TOP_BAND)).y
	assert_true(room.encloses(panel), "%s: the window on screen %s" % [what, panel])
	assert_gte(panel.position.y, top_band, "%s: below the top band %s" % [what, panel])
	assert_lte(
		panel.end.y,
		ui.world_to_ui(Vector2(0, _frames_top())).y,
		"%s: above the frames %s" % [what, panel]
	)
	if _hud.boss_bar.is_showing():
		var boss: Rect2 = _hud.boss_bar.get_global_rect()  # on the UI layer, in its pixels
		assert_false(panel.intersects(boss), "%s: off the boss bar" % what)
	var labels: Array[Label] = []
	_collect_labels(_orders, labels)
	var shown: Array[Control] = []
	for label: Label in labels:
		if (
			label.is_visible_in_tree()
			and not label.text.is_empty()
			and label.get_parent() is not UiButton
		):
			shown.append(label)
	for row: Array in _orders.choice_buttons:
		for choice: UiButton in row:
			shown.append(choice)
	for control: Control in shown:
		var rect: Rect2 = control.get_global_rect()
		assert_true(panel.encloses(rect), "%s: %s inside the window" % [what, control.name])
		for other: Control in shown:
			if other != control and other.get_global_rect().intersects(rect):
				fail_test("%s: %s overlaps %s" % [what, control.name, other.name])


func test_r10_it_fits() -> void:
	_make_main()
	await _check_fits("at the start")
	_sim.party.gold = 9_999_999
	_hud.advance(Hud.GOLD_CATCH_UP_SECONDS + 0.1)
	await _check_fits("with a lot of gold")
	_orders.choose(0, BOLD)
	_orders.choose(1, HOLD)
	_frame(1, 0.0)
	await _check_fits("with the longest lines")
	_orders.choose(1, CHALLENGE)
	raise_party(_sim, STRONG_LEVEL)
	before_guardian(_sim, GUARDIAN_DEPTH)
	var fighting: bool = false
	for i: int in 600:
		_frame(1, 0.0)
		if _hud.boss_bar.is_showing():
			fighting = true
			break
	assert_true(fighting, "a guardian fight")
	await _check_fits("in a guardian fight")
