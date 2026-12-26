extends ColonyTest
## Spec 140, R3: a save is version 13, and one of any other version, or with a field of the paths
## that version left behind, is refused and kept beside the new game's.

## What the refused saves hold that a new game does not.
const SAVED_GOLD: int = 777
const SAVED_TICKS: int = 50


func test_r3_a_save_is_version_13() -> void:
	assert_eq(Simulation.SAVE_VERSION, 13, "the save's version")
	var sim := Simulation.new(5)
	var grown: Hero = sim.party.heroes[0]
	raise(grown, 12)
	_spend_talents(grown)
	assert_true(grown.paragon.spend(TrainingDef.Stat.POWER) > 0 or grown.paragon.points() == 0)
	var saved: Dictionary = _through_json(sim.to_save())
	var version: float = saved["version"]
	assert_eq(version, 13.0, "a new game's save is version 13")
	for field: String in ["heroes", "bench"]:
		for hero: Variant in saved.get(field, []) as Array:
			assert_false((hero as Dictionary).has("paths"), "a saved hero has no paths field")
	assert_false((saved["heroes"][0]["talents"] as Array).is_empty(), "the grown hero's nodes")
	assert_eq(Simulation.save_problems(saved), PackedStringArray(), "it loads")
	var loaded: Simulation = Simulation.from_save(saved)
	assert_not_null(loaded, "the save loads")
	if loaded == null:
		return
	var again: Simulation = Simulation.from_save(_through_json(loaded.to_save()))
	assert_not_null(again, "and loads again")
	if again == null:
		return
	assert_eq(_through_json(again.to_save()), saved, "the same save after a round trip")
	assert_eq(again.state_hash(), loaded.state_hash(), "the same state hash after a round trip")
	assert_eq(loaded.party.heroes[0].talents(), grown.talents(), "the nodes came back")


func test_r3_an_older_save_is_refused() -> void:
	# Gold, time and a seed no new game has, so a loaded file shows.
	var played := Simulation.new(3)
	played.party.gold = SAVED_GOLD
	for i: int in SAVED_TICKS:
		played.step()
	var good: Dictionary = _through_json(played.to_save())
	assert_not_null(Simulation.from_save(good), "the version 13 save loads")
	var loaded: Main = _main_on(good)
	assert_eq(loaded.simulation.party.gold, SAVED_GOLD, "a Main loads the version 13 save")
	assert_eq(loaded.simulation.tick, SAVED_TICKS, "at its time")
	loaded.free()
	_delete_saved_files()
	for version: int in [0, 1, 9, 12, 14]:
		var data: Dictionary = good.duplicate(true)
		data["version"] = version
		_check_refused(data, "version %d" % version, ["version", str(version)])
	var with_paths: Dictionary = good.duplicate(true)
	(with_paths["heroes"][0] as Dictionary)["paths"] = [0, 0, 0]
	_check_refused(with_paths, "a version 13 save with paths", ["paths"])


## Checks [param data] is refused with a problem naming every word of [param named], and that a
## [Main] given it as its save starts a new game and keeps the file.
func _check_refused(data: Dictionary, what: String, named: Array) -> void:
	assert_null(Simulation.from_save(data), "%s is refused" % what)
	var naming: bool = false
	for problem: String in Simulation.save_problems(data):
		var all: bool = true
		for word: Variant in named:
			all = all and problem.contains(word as String)
		naming = naming or all
	assert_true(naming, "%s: a problem names it: %s" % [what, Simulation.save_problems(data)])
	var path: String = save_path()
	var text: String = JSON.stringify(data)
	var main: Main = _main_on(data)
	assert_eq(main.simulation.tick, 0, "%s: a new game starts" % what)
	assert_eq(main.simulation.party.gold, 0, "%s: with no gold" % what)
	var seed_value: int = main.simulation.to_save()["seed"]
	assert_eq(seed_value, Main.SIMULATION_SEED, "%s: from a new game's seed" % what)
	main.save_now()
	var kept: String = FileAccess.get_file_as_string(path + SaveStore.REFUSED_SUFFIX)
	assert_eq(kept, text, "%s: the file is kept, though the new game saves" % what)
	main.free()
	_delete_saved_files()


## A [Main] in the tree whose save file holds [param data].
func _main_on(data: Dictionary) -> Main:
	var path: String = save_path()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var main: Main = make_main()
	main.save_store = SaveStore.new(path)
	add_child(main)
	return main
