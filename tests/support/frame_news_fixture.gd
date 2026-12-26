class_name FrameNewsFixture
extends FrameFixture
## A test of the goals, the stages and the news in the frame of the screen: the party put on a
## stage with goals of its own, a fight or a guardian lost, a game come back to after a while
## away, and a probe for clicks that go through.

const RICH: int = 1_000_000
const GOAL_LEVEL: int = 40
const GUARDIAN_DEPTH: int = 5
## Where the mouse rests when it is on nothing, in the world's screen pixels.
const NOWHERE_WORLD: Vector2 = Vector2(-50, -50)

var _away_save: String = save_path("away")
var _away_settings: String = save_path("away", "settings")

# --- Situations ----------------------------------------------------------------


## Puts the party on [param depth] with [param deepest] and [param stable], auto-push on, and lets
## any goal finished by the jump have its moment and go.
func _situation(main: Main, depth: int, deepest: int, stable: int) -> void:
	put_on_stage(main.simulation, depth, deepest, stable)
	main.simulation.expedition.auto_push = true
	main.hud.advance(STEP)
	main.hud.advance(STEP)
	main.hud.advance(Goals.CELEBRATE_SECONDS + 0.1)


## Leaves [param main] with three goals: Reach Mossy Hollow 2, Train a hero, Buy an upgrade.
func _gold_situation(main: Main) -> void:
	for hero: Hero in main.simulation.party.heroes:
		raise_spent(hero, GOAL_LEVEL, true)
	HudFixture.master_skills(main.simulation)  # or a skill's next rank is a goal too
	main.simulation.party.gold = RICH
	_situation(main, 1, 1, 1)


## Plays until the next fight starts, then loses it: the party is wiped. True once it is.
func _lose_next_fight(main: Main) -> bool:
	if _into_fight(main) == null:
		return false
	for fighter: Combatant in main.simulation.expedition.battle.heroes:
		fighter.health = 0
	return _until(
		main, func() -> bool: return main.simulation.expedition.state == Expedition.State.REVIVING
	)


## A wipe by the guardian of stage 5, the party weak, holding a fortune.
func _guardian_wipe(main: Main) -> bool:
	main.simulation.party.gold = RICH
	before_guardian(main.simulation, GUARDIAN_DEPTH, 0.0, false, true)
	return _lose_next_fight(main)


## Writes a stamped save of a game that has played a while, and settings with the Journal left
## open; returns the settings.
func _away_files(main_room: Vector2i) -> SoundSettings:
	var first: Main = _main(main_room, SoundSettings.new(_away_settings))
	first.ui.windows.open_window(UiRoot.JOURNAL)
	first.free()
	var played := Simulation.new(Main.SIMULATION_SEED)
	for i: int in 600:
		played.step()
	played.drain_events()
	var data: Dictionary = played.to_save()
	data[Main.SAVED_AT_KEY] = Time.get_unix_time_from_system()
	assert_true(SaveStore.new(_away_save).write(data), "the test's save was written")
	return SoundSettings.new(_away_settings)


## A main scene loading the save after [param seconds] away, with [param settings].
func _main_after_away(seconds: float, settings: SoundSettings) -> Main:
	var main: Main = make_main()
	main.settings = settings
	main.save_store = SaveStore.new(_away_save)
	main.away_seconds_override = seconds
	add_child_autofree(main)
	return main


# --- Seeing --------------------------------------------------------------------


## True when [param top] is drawn over [param below] on their layer.
func _is_over(layer: CanvasLayer, top: CanvasItem, below: CanvasItem) -> bool:
	var order: Array[CanvasItem] = []
	_in_draw_order(layer, order)
	if _z_of(top) != _z_of(below):
		return _z_of(top) > _z_of(below)
	return order.find(top) > order.find(below)


## Rests the real mouse on [param at] (UI pixels) and runs the HUD on by [param seconds].
func _rest_at(main: Main, at: Vector2, seconds: float) -> void:
	mouse_move(NOWHERE_WORLD)
	main.hud.advance(STEP)
	mouse_move(main.ui.ui_to_world(at))
	main.hud.advance(seconds)


## The stage list's label drawing the guardian named [param guardian], or null when none shows it.
func _guardian_label(list: StageList, guardian: String) -> Label:
	for node: Node in list.find_children("Guardian*", "Label", true, false):
		var label: Label = node as Label
		if label.is_visible_in_tree() and label.text == guardian:
			return label
	return null


## The font [param label] draws in.
func _font_of(label: Label) -> Font:
	return label.get_theme_font(&"font")


## The rectangle of every label of [param piece] that shows text, in UI pixels, must lie inside the
## piece: nothing cut.
func _assert_not_cut(piece: Control, what: String) -> void:
	for label: Label in _shown_labels(piece):
		assert_true(
			piece.get_global_rect().grow(0.5).encloses(_ink(label)),
			"%s: '%s' not cut" % [what, label.text]
		)
