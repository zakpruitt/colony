extends CampFixture
## Acceptance tests for specs/345-a-building-says-what-the-next-rank-gives/spec.md, one per
## requirement.

const ROOMS: Array[Vector2i] = [ROOM_LARGE, ROOM_SMALL]
const DRILL: StringName = &"drill_yard"
const FORAGERS: StringName = &"foragers"
const PROVISIONS: StringName = &"provisions"
const RICH: int = 100_000_000
const BENCH: Array[StringName] = [&"knight", &"cleric", &"ranger", &"mage"]


## The Buildings tab with every guardian beaten and enough of each resource for any rank.
func _buildings(room: Vector2i) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.guardians_beaten[area] = true
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, RICH)
	sim.party.gold = RICH
	await _camp_on(main, ShopWindow.Page.COLONY)
	return main


## The labels of [param row]'s second line that show, left to right.
static func _second_line_labels(row: ShopRow) -> Array[Label]:
	var found: Array[Label] = []
	for label: Label in [row.gives_label, row.now_label, row.arrow_label, row.next_label]:
		if label.is_visible_in_tree():
			found.append(label)
	return found


## The second line of [param id]'s row as it reads.
func _row_reads(main: Main, id: StringName) -> String:
	await _play_still(main)
	var words: PackedStringArray = []
	for label: Label in _second_line_labels(Shelves.row_of(main.hud.shop, id)):
		words.append(label.text)
	return " ".join(words)


func _next_colour(main: Main, id: StringName) -> Color:
	return _colour(Shelves.row_of(main.hud.shop, id).next_label)


# --- R1 ------------------------------------------------------------------------


func test_r1_now_an_arrow_next() -> void:
	var main: Main = await _buildings(ROOM_LARGE)
	var sim: Simulation = main.simulation
	assert_eq(sim.party.bench.size(), 0, "setup: an empty bench")
	sim.upgrades.set_rank(FORAGERS, 4)
	assert_eq(await _row_reads(main, FORAGERS), "Nobody benched", "no arrow, nothing to give")
	_bench_classes(sim, BENCH.slice(0, 1))
	assert_eq(await _row_reads(main, FORAGERS), "1 benched: resources +8% > +10%", "one benched")
	_bench_classes(sim, BENCH.slice(1))
	var lines: Dictionary[StringName, String] = {
		DRILL: "Benched heroes' XP 0% > 9%",
		FORAGERS: "4 benched: resources +32% > +40%",
		PROVISIONS: "Away time kept 10 h > 12 h",
	}
	sim.upgrades.set_rank(PROVISIONS, 1)
	for id: StringName in lines:
		sim.party.gold = RICH
		assert_eq(await _row_reads(main, id), lines[id], "%s: now, an arrow, next" % id)
		assert_eq(_next_colour(main, id), UiColours.colour(UiColours.GOLD), "%s: to take" % id)
		sim.party.gold = 0
		assert_eq(await _row_reads(main, id), lines[id], "%s: the same without the gold" % id)
		assert_eq(_next_colour(main, id), UiColours.colour(UiColours.SOFT), "%s: not yet" % id)
	sim.upgrades.set_rank(DRILL, 1)
	assert_eq(await _row_reads(main, DRILL), "Benched heroes' XP 9% > 18%", "a rank rewords it")
	var last: Dictionary[StringName, String] = {
		DRILL: "Benched heroes' XP 45%",
		FORAGERS: "4 benched: resources +80%",
		PROVISIONS: "Away time kept 24 h",
	}
	for id: StringName in last:
		sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
		assert_eq(await _row_reads(main, id), last[id], "%s: the value alone at its last rank" % id)
	sim.party.bench.clear()
	assert_eq(await _row_reads(main, FORAGERS), "Nobody benched", "the last rank, an empty bench")


func test_r1_every_line_fits_its_column() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _buildings(room)
		var sim: Simulation = main.simulation
		_bench_classes(sim, BENCH)
		var column: float = ShopRow.text_column(ShopRow.EACH_BUTTON_WIDE).size.x
		for id: StringName in [DRILL, FORAGERS, PROVISIONS] as Array[StringName]:
			var row: ShopRow = Shelves.row_of(main.hud.shop, id)
			for rank: int in Content.upgrade(id).max_rank + 1:
				sim.upgrades.set_rank(id, rank)
				var said: String = await _row_reads(main, id)
				var numbers := row.gives_label.get_parent() as Control
				var wide: float = numbers.get_combined_minimum_size().x
				assert_lte(wide, column, "%s rank %d: '%s' fits" % [room, rank, said])


# --- R2 ------------------------------------------------------------------------


func test_r2_hours_as_the_camp_writes_them() -> void:
	var provisions: UpgradeDef = Content.upgrade(PROVISIONS)
	assert_eq(ShopRow.percent(provisions, 3), "+6 h", "what three ranks give")
	assert_eq(ShopRow.milestone_line(provisions, 5), "+10 h time away", "the banner's line")
	assert_eq(
		ShopRow.sentence(provisions),
		"Each rank gives +2 hours of time away played back.",
		"the tooltip's sentence keeps its word"
	)
	var main: Main = await _buildings(ROOM_LARGE)
	for rank: int in provisions.max_rank + 1:
		main.simulation.upgrades.set_rank(PROVISIONS, rank)
		var said: String = await _row_reads(main, PROVISIONS)
		assert_string_contains(said, "%d h" % roundi(main.simulation.upgrades.away_hours()))
		assert_false(said.contains("hour"), "rank %d: '%s'" % [rank, said])


# --- R3 ------------------------------------------------------------------------


func test_r3_the_other_rows_are_as_they_are() -> void:
	var main: Main = await _buildings(ROOM_LARGE)
	var lines: Dictionary[StringName, String] = {
		&"colony_banner": "Damage and healing +0% > +2%",
		&"colony_rampart": "Maximum health +0% > +2%",
		&"trade_post": "Swaps 4 for 1 > 3 for 1",
		&"deep_lore": "XP +0% > +4%",
	}
	for id: StringName in lines:
		assert_eq(await _row_reads(main, id), lines[id], "%s's line" % id)
	for row: ShopRow in main.hud.shop.rows:
		if row.is_visible_in_tree():
			assert_eq(row.size.y, 48.0, "%s: no taller" % row.id)
