class_name MainFixture
extends ColonyTest
## A test of the played game: the main scene laid out for a chosen room, its own processing off,
## and played by hand a frame at a time ([method _frame]); the mouse and keys pushed into the
## viewport as the window would send them.
##
## Mouse events are at the world's 640x360 coordinates ([method UiRoot.ui_to_world] turns a UI
## point into one). Nothing here touches the real settings or save file: each test that needs one
## has a file of its own under user://, named for this process, deleted after.

const ROOM_SMALL: Vector2i = Vector2i(960, 540)
const ROOM_LARGE: Vector2i = Vector2i(1280, 720)

## Files for a test's settings and save (used by the tests that extend this).
@warning_ignore("unused_private_class_variable")
var _settings_path: String = save_path("", "settings")
@warning_ignore("unused_private_class_variable")
var _save_path: String = save_path()
## What [method _frame] moves on after the world, in order, unless a call names others: any of
## &"effects", &"sound", &"hud", &"milestones" and &"moment" (the UI layer's).
var _frame_parts: Array[StringName] = [&"hud"]

# --- Helpers -------------------------------------------------------------------


## A main scene, its own processing off, laid out for [param room]; [param settings] keeps its
## windows' places.
func _main(room: Vector2i = ROOM_SMALL, settings: SoundSettings = null) -> Main:
	return _laid_out(make_main(), room, settings)


## A main scene playing [param simulation] (saved to this test's file and loaded from it, as a
## played game would be), its own processing off, laid out for [param room]. A recruited hero's
## artifact counts as found: the game refuses a save where it is not.
func _main_of(simulation: Simulation, room: Vector2i = ROOM_SMALL) -> Main:
	var found: Array[StringName] = simulation.party.artifacts
	for hero: Hero in simulation.party.heroes:
		if not Party.STARTING_CLASSES.has(hero.class_id) and not found.has(hero.class_id):
			found.append(hero.class_id)
	var saved: Dictionary = simulation.to_save()
	var problems: PackedStringArray = Simulation.save_problems(saved)
	assert_eq(problems, PackedStringArray(), "setup: a save the game accepts")
	assert_true(SaveStore.new(_save_path).write(saved), "the game is saved")
	var main: Main = make_main()
	main.save_store = SaveStore.new(_save_path)
	return _laid_out(main, room)


## [param main] put in the tree with [param settings], its own processing off, laid out for
## [param room].
func _laid_out(main: Main, room: Vector2i, settings: SoundSettings = null) -> Main:
	main.settings = settings
	add_child_autofree(main)
	main.driver.set_process(false)
	main.world.set_process(false)
	main.effects.set_process(false)
	main.hud.set_process(false)
	main.ui.set_room_for_test(room)
	# Above GUT's runner (canvas layer 128), whose window would otherwise take the mouse; the two
	# keep their order.
	main.hud_layer.layer = 129
	main.ui.layer = 130
	return main


## Opens the windows of the first [param count] of [param main]'s heroes. The Camp first opened over
## them stands under their title bars, its tabs that much lower: over two in the smallest room its
## shelves scroll.
static func _open_hero_windows(main: Main, count: int) -> void:
	for hero: Hero in main.simulation.party.heroes.slice(0, count):
		main.hud.hero_windows.open(hero.id)


## One frame of [param main]: [param ticks] ticks stepped, the world synced, then each of
## [param parts] (none named: [member _frame_parts]) moved on, all by [param delta] seconds.
func _frame(main: Main, ticks: int = 1, delta: float = STEP, parts: Array[StringName] = []) -> void:
	for i: int in ticks:
		main.simulation.step()
	main.world.sync(delta)
	var named: Array[StringName] = _frame_parts if parts.is_empty() else parts
	var calls: Array[Callable] = frame_calls(main, named)
	for i: int in calls.size():
		if not calls[i].is_valid():
			fail_test("no part of a frame is called %s" % named[i])
			continue
		calls[i].call(delta)


## Plays [param main] a tick a frame until [param done] returns true (true), or for [param ticks]
## ticks (false).
func _until(main: Main, done: Callable, ticks: int = LIMIT_TICKS) -> bool:
	for i: int in ticks:
		if done.call():
			return true
		_frame(main)
	return done.call()


## Plays [param main] until a fight is under way, and returns it: null, if none came.
func _into_fight(main: Main) -> Battle:
	var fighting: Callable = func() -> bool:
		var run: Expedition = main.simulation.expedition
		return run.battle != null and run.state == Expedition.State.FIGHTING
	return main.simulation.expedition.battle if _until(main, fighting) else null


## [param main]'s next frame comes [param seconds] after its last, as when the machine slept.
func _sleep(main: Main, seconds: float) -> void:
	main.driver.advance(roundi(seconds * 1_000_000.0))
	await get_tree().process_frame


## Waits for the time away to be played, then lays the game out to be played by hand again.
## Returns the tick the replay ended on (-1 if it had ended before).
func _awake(main: Main) -> int:
	var ended: Array[int] = []
	main.caught_up.connect(
		func(_report: AwayReport) -> void: ended.append(main.simulation.tick), CONNECT_ONE_SHOT
	)
	# A short time away can fit in one slice. Waiting after it has ended lets a frame be played live.
	if main.is_catching_up():
		await wait_until(func() -> bool: return not main.is_catching_up(), 60.0, "the bar fills")
	main.driver.set_process(false)
	main.world.set_process(false)
	main.effects.set_process(false)
	main.hud.set_process(false)
	main.hud_layer.layer = 129
	main.ui.layer = 130
	return ended[0] if ended.size() == 1 else -1


## Has class [param class_id] of [param sim] put on colourway [param id] at its next step, the
## colony given the gold and buying it first if it has not; with [param on] false, take it off.
static func wear_colourway(
	sim: Simulation, class_id: StringName, id: StringName, on: bool = true
) -> void:
	if not on:
		sim.wardrobe.take_off(class_id, id)
		return
	if not sim.wardrobe.owns(id):
		sim.party.gold += Content.cosmetic(id).price
		sim.wardrobe.buy(id)
	sim.wardrobe.wear(class_id, id)


## What moves on in a frame of [param main] for each of [param parts], in their order: an invalid
## Callable for a name that is no part.
static func frame_calls(main: Main, parts: Array[StringName]) -> Array[Callable]:
	var calls: Array[Callable] = []
	for part: StringName in parts:
		match part:
			&"effects":
				calls.append(main.effects.advance)
			&"sound":
				calls.append(main.sound._process)  # its clock: a voice is free once its sound ends
			&"hud":
				calls.append(main.hud.advance)
			&"milestones":
				calls.append(main.milestones.advance)
			&"moment":
				calls.append(main.ui.moment.advance)
			_:
				calls.append(Callable())
	return calls


## A left click at [param at], a point in UI pixels on [param ui]. A click that nothing of the
## layer stops (through the banner, onto the world) reaches GUT's own output panel under the game,
## which takes the keyboard focus and so eats Tab in every later test of the process: that focus
## is let go.
func _click_ui(ui: UiRoot, at: Vector2) -> void:
	click(ui.ui_to_world(at))
	var held: Control = ui.get_viewport().gui_get_focus_owner()
	if held != null and not ui.is_ancestor_of(held):
		held.release_focus()


## A real click in the middle of [param control], a control on [param main]'s UI layer.
func _click_on(main: Main, control: Control) -> void:
	_click_ui(main.ui, control.get_global_rect().get_center())


## [param label] shows [param text] in [param colour], and is seen.
func _says(label: Label, text: String, colour: StringName, what: String) -> void:
	assert_true(label.is_visible_in_tree(), "%s: shows" % what)
	assert_eq(label.text, text, "%s: its words" % what)
	assert_eq(_colour(label), UiColours.colour(colour), "%s: in %s" % [what, colour])


## Where [param label]'s text inks, in global pixels.
static func _ink_rect(label: Label) -> Rect2:
	var at: Rect2 = label.get_global_rect()
	var wide: float = WindowText.ink(label)
	var left: float = at.position.x
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		left = at.end.x - wide
	return Rect2(left, at.position.y, wide, UiText.LINE_HEIGHT)


## A real click on [param control], a control on the UI layer, then a frame of the HUD.
func _click(main: Main, control: Control) -> void:
	_click_on(main, control)
	main.hud.advance(STEP)


## [method ColonyTest.press], then a frame of the HUD.
func _press(main: Main, keycode: Key, shift: bool = false) -> void:
	press(keycode, shift)
	main.hud.advance(STEP)


## Drags [param window] by its title bar by [param by] UI pixels, in [param steps] moves, calling
## [param between] after each move (a frame of the game).
func _drag(
	ui: UiRoot, window: UiWindow, by: Vector2, steps: int = 8, between: Callable = Callable()
) -> void:
	var grip: Vector2 = window.title_bar.get_global_rect().position + Vector2(12, 6)
	mouse_move(ui.ui_to_world(grip))
	mouse_button(ui.ui_to_world(grip), true)
	for step: int in range(1, steps + 1):
		mouse_move(ui.ui_to_world(grip + by * float(step) / steps), true)
		if between.is_valid():
			between.call()
	mouse_button(ui.ui_to_world(grip + by), false)


## Every control on [param node]'s branch.
func _controls(node: Node, into: Array[Control]) -> void:
	for child: Node in node.get_children():
		if child is Control:
			into.append(child as Control)
		_controls(child, into)


## The Heroes tab's card of benched hero [param id], or null.
static func bench_card(tab: RosterTab, id: int) -> RosterCard:
	for card: RosterCard in tab.bench_cards:
		if card.hero_id == id:
			return card
	return null


## Asserts that each of [param shown] (open windows on [param ui]'s layer) has at least
## [param clear] pixels of its title bar's height not under a window in front of it.
func _assert_titles_shown(
	ui: UiRoot, shown: Array[UiWindow], what: String, clear: float = 20.0
) -> void:
	var order: Array[UiWindow] = ui.windows.order()
	for back: UiWindow in shown:
		var title: Rect2 = back.title_bar.get_global_rect()
		assert_true(
			Rect2(Vector2.ZERO, Vector2(ui.room())).encloses(title),
			"%s: %s's title in the room" % [what, back.window_id]
		)
		for front: UiWindow in shown:
			if order.find(front) <= order.find(back):
				continue  # not in front of it
			var under: Rect2 = title.intersection(front.get_rect())
			var left: float = title.size.y - (under.size.y if under.has_area() else 0.0)
			assert_gte(
				left,
				clear,
				(
					"%s: %s's title %s under %s at %s"
					% [what, back.window_id, title, front.window_id, front.get_rect()]
				)
			)
