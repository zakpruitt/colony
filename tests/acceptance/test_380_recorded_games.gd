extends ColonyTest
## Acceptance tests for specs/380-tests-that-share/spec.md, R4: the simulation plays as it did when
## its games were last recorded ([RecordedGames]), and a save holds what it held.

## The kinds of event no recorded game meets, and the test that plays each.
const NOT_MET: Dictionary[SimEvent.Kind, String] = {
	SimEvent.Kind.REVIVED: "test_050: no ability of the game's own revives",
	SimEvent.Kind.TRADER_LEFT: "test_279: he stays six hours",
	SimEvent.Kind.BLOW_WAITS: "test_403: no ability of the game's stops anyone",
}
## Those one of them meets only by luck, and the test that plays each.
const BY_LUCK: Dictionary[SimEvent.Kind, String] = {
	SimEvent.Kind.PET_FOUND: "test_239: one guardian in fifteen drops one",
}
## What the save of a new game holds.
const SAVED_ALWAYS: Array[String] = [
	"area",
	"areas",
	"artifacts",
	"auto_buy",
	"auto_push",
	"bench",
	"deepest_depth",
	"forage_kept",
	"gathered",
	"gold",
	"guardian_order",
	"guardians_beaten",
	"heroes",
	"last_stable_depth",
	"mastery",
	"open_areas",
	"pace",
	"pets",
	"resources",
	"seed",
	"side_paths",
	"target_depth",
	"tick",
	"upgrades",
	"version",
	"wardrobe",
]
## What a save holds besides, each only once there is something of it to keep.
const SAVED_ONCE_THERE: Array[String] = [
	"draught", "plans", "requests", "skills", "trader", "trips", "works"
]

## What each game came to and the kinds of event they met: [method _play_all] fills them, once.
var _played: Dictionary[String, Dictionary] = {}
var _met: Dictionary[SimEvent.Kind, bool] = {}


func _play_all() -> void:
	if not _played.is_empty():
		return
	for game: RecordedGames.Game in RecordedGames.all():
		_played[game.name] = RecordedGames.play(game, _met)


func test_r4_every_game_plays_as_recorded() -> void:
	_play_all()
	for game: String in _played:
		assert_as_recorded(game, _played[game])


func test_r4_between_them_they_meet_everything() -> void:
	_play_all()
	for kind_name: String in SimEvent.Kind:
		var kind: SimEvent.Kind = SimEvent.Kind[kind_name]
		if BY_LUCK.has(kind):
			continue
		if NOT_MET.has(kind):
			assert_false(_met.has(kind), "%s is met: take it off NOT_MET" % kind_name)
		else:
			assert_true(_met.has(kind), "%s: no recorded game meets it" % kind_name)


func test_r4_a_save_holds_what_it_held() -> void:
	assert_eq(_fields_of(Simulation.new(1).to_save()), SAVED_ALWAYS, "a new game")
	var busy: Simulation = RecordedGames.busy_colony()
	busy.set_destination(&"ember_deep", 1)
	var saved: Dictionary = _through_json(busy.to_save())
	var everything: Array[String] = SAVED_ALWAYS + SAVED_ONCE_THERE
	everything.sort()
	assert_eq(_fields_of(saved), everything, "a game with something of everything")
	var loaded: Simulation = Simulation.from_save(saved, RecordedGames.WINDING)
	assert_not_null(loaded, "it loads")
	if loaded != null:
		assert_eq(_through_json(loaded.to_save()), saved, "and is saved again the same")


static func _fields_of(saved: Dictionary) -> Array[String]:
	var fields: Array[String] = []
	fields.assign(saved.keys())
	fields.sort()
	return fields
