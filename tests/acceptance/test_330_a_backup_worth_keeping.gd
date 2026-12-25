extends ColonyTest
## Acceptance tests for specs/330-a-backup-worth-keeping/spec.md, one per requirement.

const SAVE_GOLD: int = 700
const BACKUP_GOLD: int = 400
const FPS: int = 144

var _path: String = save_path()
var _saved_max_fps: int


## A store that counts its writes.
class CountingStore:
	extends SaveStore
	var writes: int = 0

	func write_text(text: String) -> bool:
		writes += 1
		return super(text)


## A store on a disk that keeps the first half of what it is given while it is [member full].
class HalfStore:
	extends SaveStore
	var full: bool = true

	func _put(path: String, text: String) -> int:
		return super(path, text.left(text.length() / 2) if full else text)


## A store that cannot set a file aside while another program [member holds] it.
class HeldStore:
	extends SaveStore
	var holds: bool = true

	func _rename(from: String, to: String) -> Error:
		return FAILED if holds and to.contains(REFUSED_SUFFIX) else super(from, to)


func before_each() -> void:
	_saved_max_fps = Engine.max_fps


func after_each() -> void:
	Engine.max_fps = _saved_max_fps
	super()


# --- Helpers -------------------------------------------------------------------


## The text of a save the game accepts, with [param gold], stamped [param ago] seconds before now.
func _good(gold: int, ago: float = 0.0) -> String:
	var sim := Simulation.new(3)
	run_ticks(sim, 50)
	sim.party.gold = gold
	var data: Dictionary = sim.to_save()
	data[Main.SAVED_AT_KEY] = Time.get_unix_time_from_system() - ago
	return JSON.stringify(data)


func _put_file(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _text(suffix: String = "") -> String:
	return FileAccess.get_file_as_string(_path + suffix)


func _gold_in(suffix: String = "") -> int:
	var data: Dictionary = JSON.parse_string(_text(suffix))
	var gold: float = data.get("gold", -1.0)
	return int(gold)


func _playing_from_the_file(store: SaveStore = null) -> Main:
	var main: Main = make_main()
	main.save_store = SaveStore.new(_path) if store == null else store
	add_child_autofree(main)
	return main


## Half a minute passes: the game saves by itself.
func _autosave(main: Main) -> void:
	main._process(Main.SAVE_SECONDS + 0.1)


## The files beside the save, by what follows its name, in order.
func _beside() -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(_path.get_base_dir()):
		if file.begins_with(_path.get_file()) and file != _path.get_file():
			found.append(file.trim_prefix(_path.get_file()))
	found.sort()
	return found


# --- Tests ---------------------------------------------------------------------


func test_r1_quitting_saves_once() -> void:
	var store := CountingStore.new(_path)
	var main: Main = _playing_from_the_file(store)
	main.simulation.party.gold = BACKUP_GOLD
	_autosave(main)
	assert_eq(store.writes, 1, "setup: one autosave")
	main.simulation.party.gold = SAVE_GOLD
	main.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	main.free()
	assert_eq(store.writes, 2, "closing the window writes once")
	assert_eq(_gold_in(), SAVE_GOLD, "the save is of the closing")
	assert_eq(_gold_in(".bak"), BACKUP_GOLD, "the backup is the last autosave")

	store = CountingStore.new(_path)
	main = _playing_from_the_file(store)
	main.simulation.party.gold = SAVE_GOLD + 1
	main.free()
	assert_eq(store.writes, 1, "leaving the tree with no close request writes once")
	assert_eq(_gold_in(), SAVE_GOLD + 1, "what was played")


func test_r2_a_damaged_file_is_kept() -> void:
	var good: String = _good(BACKUP_GOLD)
	var cut: String = _good(SAVE_GOLD).left(200)
	_put_file(_path, cut)
	_put_file(_path + ".bak", good)
	var main: Main = _playing_from_the_file()
	assert_eq(main.simulation.party.gold, BACKUP_GOLD, "the game goes on from the backup")
	assert_false(FileAccess.file_exists(_path), "the damaged save is out of the way")
	assert_eq(_text(".refused"), cut, "set aside as it was")
	_autosave(main)
	assert_eq(_text(".bak"), good, "the first autosave leaves the backup")
	assert_eq(_gold_in(), BACKUP_GOLD, "and writes the save")
	main.free()
	assert_eq(_text(".refused"), cut, "nothing writes over the damaged one")

	_delete_saved_files()
	var cut_backup: String = good.left(100)
	_put_file(_path, cut)
	_put_file(_path + ".bak", cut_backup)
	main = _playing_from_the_file()
	assert_eq(main.simulation.tick, 0, "both cut short: a new game")
	_autosave(main)
	_autosave(main)
	assert_eq(_text(".refused"), cut, "the save is kept")
	assert_eq(_text(".refused.2"), cut_backup, "and its backup")
	main.free()

	_delete_saved_files()
	_put_file(_path, cut)
	main = _playing_from_the_file()
	assert_eq(main.simulation.tick, 0, "cut short with no backup: a new game")
	_autosave(main)
	_autosave(main)
	assert_eq(_beside(), [".bak", ".refused"] as Array[String], "one file set aside")
	assert_eq(_text(".refused"), cut, "the damaged one")
	main.free()


func test_r2_a_damaged_file_that_cannot_be_moved() -> void:
	var good: String = _good(BACKUP_GOLD)
	var cut: String = _good(SAVE_GOLD).left(200)
	for freed: bool in [false, true]:
		_delete_saved_files()
		_put_file(_path, cut)
		_put_file(_path + ".bak", good)
		var store := HeldStore.new(_path)
		var main: Main = _playing_from_the_file(store)
		assert_eq(main.simulation.party.gold, BACKUP_GOLD, "the game goes on from the backup")
		assert_eq(_text(), cut, "setup: the damaged save could not be moved")
		store.holds = not freed
		main.simulation.party.gold = SAVE_GOLD
		_autosave(main)
		assert_eq(_gold_in(), SAVE_GOLD, "the save is written, freed: %s" % freed)
		assert_eq(_text(".bak"), good, "the good backup stays")
		assert_eq(_text(".refused"), cut if freed else "", "kept if it can be by then")
		var first: String = _text()
		_autosave(main)
		assert_eq(_text(".bak"), first, "from then on the backup is the save before")
		main.free()


func test_r3_no_save_it_would_refuse() -> void:
	var save: String = _good(SAVE_GOLD)
	var backup: String = _good(BACKUP_GOLD)
	_put_file(_path, save)
	_put_file(_path + ".bak", backup)
	var main: Main = _playing_from_the_file()
	main.simulation.party.gold = -5
	_autosave(main)
	assert_push_error("gold: below 0")
	_autosave(main)
	assert_push_error_count(1, "told once, not at every autosave")
	assert_eq(_text(), save, "the save is as it was")
	assert_eq(_text(".bak"), backup, "and so is the backup")
	assert_eq(_beside(), [".bak"] as Array[String], "and nothing is beside them")
	main.simulation.party.gold = SAVE_GOLD + 1
	_autosave(main)
	assert_eq(_gold_in(), SAVE_GOLD + 1, "a sound state is written again")
	assert_eq(_text(".bak"), save, "over the save before it")
	main.simulation.expedition.last_stable_depth = 0
	_autosave(main)
	assert_push_error("last_stable_depth: below 1")
	main.free()


func test_r3_each_problem_is_told_once() -> void:
	var main: Main = _playing_from_the_file()
	var told: Array[String] = [
		"depth: below 1",
		"depth: deeper than deepest_depth",
		"progress: 5 is below 7",
		"progress: 6 is below 7",
		"heroes[0]: not a hero",
		"heroes[1]: not a hero",
	]
	for words: String in told:
		main._tell_trouble(words)
		main._tell_trouble(words)
	assert_push_error("depth: below 1")
	assert_push_error("depth: deeper than")
	assert_push_error("progress: 5")
	assert_push_error("heroes[0]")
	assert_push_error("heroes[1]")
	assert_push_error_count(5, "each once, whatever number it holds")
	main.free()


func test_r3_a_failed_write_is_logged_once() -> void:
	var store := HalfStore.new(_path)
	var main: Main = _playing_from_the_file(store)
	_autosave(main)
	_autosave(main)
	assert_push_error("not written")
	assert_push_error_count(1, "told once")
	store.full = false
	_autosave(main)
	assert_true(FileAccess.file_exists(_path), "a save is written")
	store.full = true
	_autosave(main)
	assert_push_error_count(2, "failing again after it is told again")
	main.free()


func test_r4_half_a_write_is_not_put_in_place() -> void:
	var save: String = _good(SAVE_GOLD)
	var backup: String = _good(BACKUP_GOLD)
	_put_file(_path, save)
	_put_file(_path + ".bak", backup)
	var data: Dictionary = JSON.parse_string(_good(1))
	assert_false(HalfStore.new(_path).write(data), "the write reports failure")
	assert_eq(_text(), save, "the save stays")
	assert_eq(_text(".bak"), backup, "and its backup")
	assert_eq(_beside(), [".bak"] as Array[String], "and no half file is left")
	assert_true(SaveStore.new(_path).write(data), "a whole write goes in place")
	assert_eq(_gold_in(), 1, "the new save")
	assert_eq(_text(".bak"), save, "over the one before")


func test_r5_looking_away_during_the_bar() -> void:
	Engine.max_fps = FPS
	for back: bool in [false, true]:
		_put_file(_path, _good(SAVE_GOLD, 120.0))
		var main: Main = _playing_from_the_file()
		assert_true(main.is_catching_up(), "setup: the bar runs")
		main.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		if back:
			main.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		for i: int in 10_000:
			if not main.is_catching_up():
				break
			main._catch_up()
		assert_not_null(main.driver, "setup: play has begun")
		var limit: int = FPS if back else SimDriver.BACKGROUND_MAX_FPS
		assert_eq(Engine.max_fps, limit, "as play begins, back at the window: %s" % back)
		main.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		assert_eq(Engine.max_fps, FPS, "looked at, it has its own limit again")
		main.free()


func test_r6_one_way_to_read() -> void:
	var store := SaveStore.new(_path)
	assert_false(store.has_method("read"), "no second reader")
	assert_eq(store.read_accepted(Main._is_good_save), {}, "nothing there")
	_put_file(_path, _good(SAVE_GOLD))
	var data: Dictionary = store.read_accepted(Main._is_good_save)
	var gold: float = data.get("gold", -1.0)
	assert_eq(gold, float(SAVE_GOLD), "a good save is read")
