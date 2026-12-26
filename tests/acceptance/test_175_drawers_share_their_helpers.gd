extends DrawnAbilitiesFixture
## Acceptance tests for specs/175-drawers-share-their-helpers/spec.md (R3, R4 and R6 are shown by
## R1 and the suite; R5 by its rule's test in tools/tests/). Each class's hero holds every node and
## uses its four abilities in turn, a frame a tick.

const SEED: int = 175
## Ticks each use is watched for in R1: the longest-lasting look (Consecrate's pyre) is over by
## then.
const WATCH_TICKS: int = 100
## A hash of each class's trace ([method _trace]). A class whose looks are changed on purpose is
## recorded again; a new one is added here.
const PRINTS: Dictionary[StringName, int] = {
	&"knight": 1187527570,
	&"ranger": 2311231816,
	&"rogue": 1687531533,
	&"mage": 4292169915,
	&"tinker": 3251611925,
	&"cleric": 2495818834,
	&"bard": 2566211593,
	&"witch_doctor": 1319338771,
}


func before_each() -> void:
	_tick_frames = 1


## What the drawer draws as the hero uses each of its abilities in turn: by tick, the acts showing,
## the sparks flying and each ability's acts begun so far.
func _trace() -> String:
	var drawer: ClassDrawer = _drawer()
	var lines := PackedStringArray()
	for ability: StringName in _four:
		var from: int = _heard.size()
		_make_wanted(ability)
		_let(ability)
		lines.append("use %s" % ability)
		for t: int in WATCH_TICKS:
			_play_tick()
			if _heard_since(from, ability, SimEvent.Kind.ABILITY_USED) != null:
				_hush()
			var counts := PackedStringArray()
			for each: StringName in _four:
				counts.append(str(drawer.drawn(each)))
			lines.append(
				"%d %d %d %s" % [t, drawer.acts().size(), drawer.sparks(), ",".join(counts)]
			)
		var used: SimEvent = _heard_since(from, ability, SimEvent.Kind.ABILITY_USED)
		assert_not_null(used, "the %s used %s" % [_class, ability])
	return "\n".join(lines)


## With [code]COLONY_175_TRACES[/code] naming a folder, each trace is written there, to compare.
func test_r1_every_drawer_draws_as_before() -> void:
	var folder: String = OS.get_environment("COLONY_175_TRACES")
	for class_id: StringName in PRINTS:
		_of_class(class_id, SEED)
		_fight(_every_node(class_id))
		var trace: String = _trace()
		if folder != "":
			var file := FileAccess.open("%s/%s.txt" % [folder, class_id], FileAccess.WRITE)
			file.store_string(trace)
			file.close()
		assert_eq(hash(trace), PRINTS[class_id], "%s's drawer draws as it did" % class_id)


## For an undelayed and a delayed repeating effect: the tick the shared function gives is that of
## the effect's last EFFECT_LANDED.
func test_r2_the_last_landing_is_the_simulations() -> void:
	var cases: Dictionary[StringName, StringName] = {
		&"rogue": &"crossed_fangs", &"cleric": &"consecrate"
	}
	for class_id: StringName in cases:
		var ability: StringName = cases[class_id]
		_of_class(class_id, SEED)
		_fight(_every_node(class_id))
		_make_wanted(ability)
		var used: SimEvent = _cast(ability)
		var effect: AbilityEffect = _as_held(ability).effects[0]
		_play_to(_tick_of(effect, used.tick, effect.repeats) + 10)
		var last: int = -1
		for event: SimEvent in _heard:
			var ours: bool = event.source_id == _user and event.ability_id == ability
			if ours and event.kind == SimEvent.Kind.EFFECT_LANDED and event.target_id == 0:
				last = event.tick
		assert_gt(last, used.tick - 1, "%s's first effect landed" % ability)
		assert_eq(DrawerEffects.last_landing(effect, used.tick), last, "%s: its last" % ability)
