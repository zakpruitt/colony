extends ColonyTest
## Spec 250: a save the game refuses gives way to its backup, and stays on disk.

const SAVE_GOLD: int = 700
const BACKUP_GOLD: int = 400
const AWAY: float = 7200.0

var _path: String = save_path()


## A save the game accepts, with [param gold], stamped [param ago] seconds before now.
func _good(gold: int, ago: float = 0.0) -> Dictionary:
	var sim := Simulation.new(3)
	run_ticks(sim, 50)
	sim.party.gold = gold
	var data: Dictionary = sim.to_save()
	data[Main.SAVED_AT_KEY] = Time.get_unix_time_from_system() - ago
	return data


## A save that is whole but of version [param version], which the game refuses.
func _refused(version: int) -> Dictionary:
	var data: Dictionary = _good(SAVE_GOLD)
	data["version"] = version
	return data


func _write_save_file(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _main_on_the_files() -> Main:
	var main: Main = make_main()
	main.save_store = SaveStore.new(_path)
	add_child(main)
	return main


## The files set aside beside the save, by name after the save's own, in order.
func _aside() -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(_path.get_base_dir()):
		if file.begins_with(_path.get_file() + ".refused"):
			found.append(file.trim_prefix(_path.get_file()))
	found.sort()
	return found


func test_r1_the_backup_is_tried() -> void:
	_write_save_file(_path, JSON.stringify(_refused(12)))
	_write_save_file(_path + ".bak", JSON.stringify(_good(BACKUP_GOLD, AWAY)))
	var main: Main = _main_on_the_files()
	assert_true(main.is_catching_up(), "the backup's time away is played")
	if main.replay != null:
		assert_almost_eq(main.replay.report.seconds, AWAY, 60.0, "from the backup's own stamp")
	assert_gte(main.simulation.party.gold, BACKUP_GOLD, "the colony is the backup's")
	assert_gte(main.simulation.tick, 50, "and no new game")
	main.free()
	_delete_saved_files()
	_write_save_file(_path, JSON.stringify(_refused(12)))
	_write_save_file(_path + ".bak", JSON.stringify(_refused(11)))
	main = _main_on_the_files()
	assert_eq(main.simulation.tick, 0, "neither accepted: a new game")
	assert_eq(main.simulation.party.gold, 0, "with no gold")
	main.free()


func test_r2_a_refused_file_is_kept() -> void:
	var first: String = JSON.stringify(_refused(12))
	_write_save_file(_path, first)
	var main: Main = _main_on_the_files()
	for i: int in 3:
		main.save_now()
	main.free()
	assert_eq(_aside(), [".refused"] as Array[String], "set aside")
	assert_eq(FileAccess.get_file_as_string(_path + ".refused"), first, "no save writes over it")
	var second: String = JSON.stringify(_refused(Simulation.SAVE_VERSION + 1))
	var third: String = JSON.stringify(_refused(11))
	_write_save_file(_path, second)
	_write_save_file(_path + ".bak", third)
	main = _main_on_the_files()
	main.save_now()
	main.free()
	assert_eq(_aside(), [".refused", ".refused.2", ".refused.3"] as Array[String], "each its own")
	assert_eq(FileAccess.get_file_as_string(_path + ".refused"), first, "the first still whole")
	assert_eq(FileAccess.get_file_as_string(_path + ".refused.2"), second, "then the save")
	assert_eq(FileAccess.get_file_as_string(_path + ".refused.3"), third, "then its backup")


func test_r3_good_and_damaged_saves_load() -> void:
	_write_save_file(_path, JSON.stringify(_good(SAVE_GOLD)))
	_write_save_file(_path + ".bak", JSON.stringify(_refused(12)))
	var main: Main = _main_on_the_files()
	assert_eq(main.simulation.party.gold, SAVE_GOLD, "a good save loads whatever its backup")
	assert_eq(_aside(), [] as Array[String], "and nothing is renamed")
	main.free()
	_delete_saved_files()
	var damaged: String = "{half a fi"
	_write_save_file(_path, damaged)
	_write_save_file(_path + ".bak", JSON.stringify(_good(BACKUP_GOLD)))
	main = _main_on_the_files()
	assert_eq(main.simulation.party.gold, BACKUP_GOLD, "a damaged one falls back")
	# Spec 330's R2 has a damaged file kept as a refused one is.
	assert_eq(_aside(), [".refused"] as Array[String], "and is set aside")
	assert_eq(FileAccess.get_file_as_string(_path + ".refused"), damaged, "as it was")
	main.free()
