extends SceneTree
## Plays the main scene headless for some real time, at the game's pace, and prints where each
## frame's script time went, as one JSON object on a line that starts with "[perf] "
## ([PerfMeter] measures it), with the blows and heals its effects were asked to number and those
## shown in no number ("numbers": [member FightNumbers.asked], [member FightNumbers.lost]).
##
## Run: python tools/dev.py perf [--save=<file>] [--seed=7] [--level=60] [--seconds=60]
##      [--slow=8]
## which passes the same options here. With --save the game starts from that file, read and never
## written; without it, from a new winding game of --seed whose party is at --level with every
## node that level pays for taken. A refusal prints a line that starts with "[perf] FAIL" and
## exits 1.
##
## A copied body that has changed ([method PerfSteps.stale]) is timed as one whole, listed under
## "stale", and named on stderr with its new fingerprint. The environment variable
## COLONY_PERF_STALE (body names, comma-separated) makes a body stale whatever its text, so a
## test can see that handled.

const MAIN_SCENE: String = "res://game/main.tscn"
const PERF_MAIN: Script = preload("res://tools/godot/perf_main.gd")
const STALE_VARIABLE: String = "COLONY_PERF_STALE"

var _seconds: float = 60.0
var _started: int = -1
var _meter: PerfMeter
var _main: Main
var _from_save: bool = false


func _initialize() -> void:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			options[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	var forced: PackedStringArray = []
	if not OS.get_environment(STALE_VARIABLE).is_empty():
		forced = OS.get_environment(STALE_VARIABLE).split(",")
	var stale: Array[Dictionary] = PerfSteps.stale(forced)
	for entry: Dictionary in stale:
		printerr(
			(
				(
					"[perf] stale: %s (%s) has changed and is timed whole; copy it again into"
					+ " tools/godot/perf_steps.gd and set its md5 to %s"
				)
				% [entry["name"], entry["script"], entry["md5"]]
			)
		)
	_seconds = _option(options, "seconds", "60").to_float()
	_from_save = options.has("save")
	var start: Simulation = _start(options)
	if start == null:
		return
	_main = (load(MAIN_SCENE) as PackedScene).instantiate() as Main
	_main.set_script(PERF_MAIN)
	_main.set(&"start", start)
	_meter = PerfMeter.new()
	_meter.slow_ms = _option(options, "slow", "8").to_float()
	for entry: Dictionary in stale:
		var body_name: String = entry["name"]
		_meter.stale_bodies.append(body_name)
	root.add_child(_meter)
	root.add_child(_main)


func _process(_delta: float) -> bool:
	if _meter == null:
		return false
	if _started < 0:
		_started = Time.get_ticks_msec()
	if Time.get_ticks_msec() - _started < _seconds * 1000.0:
		return false
	var report: Dictionary = _meter.report()
	report["seconds"] = _seconds
	report["pace"] = GamePace.RATE
	report["fps_cap"] = PerfMeter.FPS
	report["source"] = "save" if _from_save else "new game"
	report["fps"] = snappedf(Engine.get_frames_per_second(), 0.1)
	report["tick"] = _main.simulation.tick
	var numbers: FightNumbers = _main.effects.numbers
	report["numbers"] = {"asked": numbers.asked, "lost": numbers.lost}
	var party: Array[Dictionary] = []
	for hero: Hero in _main.simulation.party.heroes:
		(
			party
			. append(
				{
					"class": String(hero.class_id),
					"level": hero.level,
					"nodes": hero.talents().size(),
					"unspent": hero.talent_points(),
				}
			)
		)
	report["party"] = party
	print("[perf] " + JSON.stringify(report, "", false))
	# Freed here, not left to the engine as it quits: torn down in its own order it now and
	# then reports a resource still in use, which reads as a failed run.
	_meter.free()
	_meter = null
	_main.free()
	_main = null
	quit(0)
	return false


## The simulation the run plays: the save's, or a new game's with its party raised. Null, after
## a refusal, when the game cannot be made.
func _start(options: Dictionary[String, String]) -> Simulation:
	if options.has("save"):
		var text: String = FileAccess.get_file_as_string(options["save"])
		var read: Variant = JSON.parse_string(text) if not text.is_empty() else null
		var loaded: Simulation = null
		if read is Dictionary:
			var saved: Dictionary = read
			loaded = Simulation.from_save(saved, Main.STAGE_SHAPE)
		if loaded == null:
			_fail("no game could be read from %s" % options["save"])
		return loaded
	var level: int = _option(options, "level", "60").to_int()
	var seed_value: int = _option(options, "seed", "7").to_int()
	var data: Dictionary = Simulation.new(seed_value, Main.STAGE_SHAPE).to_save()
	for hero: Dictionary in data["heroes"]:
		hero["level"] = level
		hero["xp"] = Hero.xp_for_level(level)
		var class_id: String = hero["class"]
		var class_def: HeroClassDef = Content.hero_class(StringName(class_id))
		var taken: Array[StringName] = []
		for point: int in AbilityTree.points_at(level):
			var open: Array[StringName] = AbilityTree.open(class_def, taken)
			if open.is_empty():
				break
			taken.append(open[0])
		var names: Array[String] = []
		for node: StringName in taken:
			names.append(String(node))
		hero["talents"] = names
	# A save is read as JSON gives it back (every number a float).
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data))
	var made: Simulation = Simulation.from_save(parsed, Main.STAGE_SHAPE)
	if made == null:
		_fail(
			"no new game of level %d could be made: %s" % [level, Simulation.save_problems(parsed)]
		)
	return made


func _option(options: Dictionary[String, String], key: String, default: String) -> String:
	return options[key] if options.has(key) else default


func _fail(problem: String) -> void:
	print("[perf] FAIL " + problem)
	quit(1)
