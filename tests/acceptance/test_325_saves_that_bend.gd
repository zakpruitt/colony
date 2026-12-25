extends ColonyTest
## Acceptance tests for specs/325-saves-that-bend-and-less-in-the-simulation/spec.md.

const SEEDS: Array[int] = [1, 2, 3]
## How many times each board, visit and room is drawn for a seed.
const ROUNDS: int = 3
## What each of the four weighted draws gives, a line a seed. Content decides them: a request, a
## trade, a find or a monster added, or a weight moved, changes them, and nothing else may.
const REQUESTS_DRAWN: Array[String] = [
	(
		"hunt_the_marked@mossy_hollow best_it_again@mossy_hollow "
		+ "break_the_bold@mossy_hollow empty_the_caches@mossy_hollow "
		+ "count_the_hoards@mossy_hollow lend_a_hand@mossy_hollow "
		+ "hunt_the_marked@mossy_hollow break_the_bold@old_crypt cull_the_nests@claypits"
	),
	(
		"empty_the_caches@mossy_hollow prove_it_twice@claypits "
		+ "hunt_the_marked@mossy_hollow cull_the_nests@mossy_hollow "
		+ "best_it_again@mossy_hollow break_the_bold@mossy_hollow lend_a_hand@mossy_hollow "
		+ "hunt_the_marked@claypits do_the_rounds@mossy_hollow"
	),
	(
		"break_the_bold@mossy_hollow count_the_hoards@mossy_hollow "
		+ "hunt_the_marked@old_crypt cull_the_nests@claypits do_the_rounds@mossy_hollow "
		+ "empty_the_caches@mossy_hollow do_the_rounds@mossy_hollow "
		+ "hunt_the_marked@ember_deep prove_it_twice@mossy_hollow"
	),
]
const TRADES_DRAWN: Array[String] = [
	(
		"bones_for_caps clay_for_embers embers_for_tonics bones_for_clay "
		+ "gold_for_firebrick caps_for_embers gold_for_tonics clay_for_tonics "
		+ "caps_for_embers"
	),
	(
		"caps_for_gold embers_for_clay clay_for_tonics clay_for_tonics bones_for_gold "
		+ "gold_for_firebrick firebrick_for_tonics embers_for_tonics gold_for_tonics"
	),
	(
		"bones_for_firebrick caps_for_firebrick clay_for_tonics embers_for_tonics "
		+ "gold_for_firebrick caps_for_bones embers_for_tonics caps_for_gold "
		+ "gold_for_tonics"
	),
]
const FINDS_DRAWN: Array[String] = [
	"windfall purse salvage purse purse salvage purse purse windfall purse purse " + "purse 211778",
	(
		"purse purse purse salvage salvage windfall purse purse windfall windfall purse "
		+ "purse 56878"
	),
	(
		"windfall windfall windfall purse purse salvage purse purse purse windfall "
		+ "windfall purse 444535"
	),
]
const MONSTERS_DRAWN: Array[String] = [
	(
		"cave_bat goblin goblin clay_hound clay_hound clay_hound skeleton ghoul ghoul "
		+ "deep_horror deep_horror 932533"
	),
	"goblin goblin mud_golem mud_golem wraith wraith crystal_beetle deep_horror 56878",
	(
		"cave_bat goblin mud_golem mud_golem clay_hound wraith ghoul fire_imp fire_imp "
		+ "deep_horror 440967"
	),
]

# --- Helpers -------------------------------------------------------------------


## A game of [param seed_value] with every area open and its guardian beaten, every workshop built
## and the Beacon begun: nothing keeps a request or a trade from being drawn.
static func _all_open(seed_value: int) -> Simulation:
	var sim := Simulation.new(seed_value)
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.note_beaten(area, Content.area(area).guardian_stage)
	for id: StringName in Content.workshop_ids():
		sim.works.restore_workshop(id, 1, 0, 0, 0)
	sim.works.great.restore(&"beacon", 1)
	return sim


# --- R4: the four weighted draws -----------------------------------------------


func test_r4_the_requests_drawn() -> void:
	var none: Array[SimEvent] = []
	for i: int in SEEDS.size():
		var sim: Simulation = _all_open(SEEDS[i])
		var drawn := PackedStringArray()
		for tick: int in range(1, ROUNDS + 1):
			for place: int in Requests.PLACES:
				sim.requests.restore(place, &"", &"", 0, 0)
			sim.requests.apply(tick, none)
			for place: int in Requests.PLACES:
				drawn.append(
					"%s@%s" % [sim.requests.request_at(place), sim.requests.area_at(place)]
				)
		assert_eq(" ".join(drawn), REQUESTS_DRAWN[i], "seed %d" % SEEDS[i])


func test_r4_the_trades_drawn() -> void:
	var offers: Array[StringName] = [&"", &"", &""]
	var taken: Array[bool] = [false, false, false]
	for i: int in SEEDS.size():
		var sim: Simulation = _all_open(SEEDS[i])
		var drawn := PackedStringArray()
		for tick: int in range(1, ROUNDS + 1):
			sim.trader.restore(false, 1, offers, taken)
			sim.trader.apply(tick)
			for place: int in Trader.PLACES:
				drawn.append(String(sim.trader.offer_at(place)))
		assert_eq(" ".join(drawn), TRADES_DRAWN[i], "seed %d" % SEEDS[i])


## With a workshop built and with none; the last number is the stream's next, so a draw that took
## more or fewer numbers shows.
func test_r4_the_finds_drawn() -> void:
	for i: int in SEEDS.size():
		var rng := SimRng.new(SEEDS[i])
		var drawn := PackedStringArray()
		for open: bool in [true, false]:
			for n: int in 6:
				drawn.append(String(FindDef.draw(rng, open)))
		drawn.append(str(rng.next_int(0, 999_999)))
		assert_eq(" ".join(drawn), FINDS_DRAWN[i], "seed %d" % SEEDS[i])


func test_r4_the_monsters_drawn() -> void:
	var room := LabyrinthChamber.new()
	room.index = 1
	room.kind = LabyrinthChamber.Kind.VAULT
	room.rect = Rect2i(0, 0, 20, 5)
	for i: int in SEEDS.size():
		var rng := SimRng.new(SEEDS[i])
		var drawn := PackedStringArray()
		for area: StringName in Content.area_ids():
			for fighter: Combatant in EncounterRoll.roll(room, Content.area(area), 12, 0, &"", rng):
				drawn.append(String(fighter.def_id))
		drawn.append(str(rng.next_int(0, 999_999)))
		assert_eq(" ".join(drawn), MONSTERS_DRAWN[i], "seed %d" % SEEDS[i])
