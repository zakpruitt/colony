extends MainFixture
## Spec 344, a rule asked of its owner: an area's mastery says how far it has come toward its next
## rank and the map's bar shows it, the talent rules take a level and no class, and the Tally's
## open line keeps its labels and bars. Nothing a player sees moves: the pixels, words and shares
## here are written out, not worked out from the code they check.
##
## The map and the Tally are those of the main scene, its processing off (MainFixture).

const MOSSY: StringName = &"mossy_hollow"
## The mastery bar's width, in UI pixels.
const WIDE: int = 156
## Kills in an area, the share of the way to its next rank they are, and the pixels of the bar
## they fill: none, part way through rank 0, the first kill of rank 1 and the next, part way
## through rank 1, its last kill, the first of rank 2, part way through rank 5, the last kill
## before the top rank, the top rank and past it.
const SHARES: Array[Array] = [
	[0, 0.0, 0],
	[37, 37.0 / 75.0, 76],
	[75, 0.0, 0],
	[76, 1.0 / 225.0, 0],
	[187, 112.0 / 225.0, 77],
	[299, 224.0 / 225.0, 155],
	[300, 0.0, 0],
	[2200, 325.0 / 825.0, 61],
	[29_999, 2924.0 / 2925.0, 155],
	[30_000, 1.0, 156],
	[45_000, 1.0, 156],
]

# --- Helpers -------------------------------------------------------------------


## The window with id [param id] open in [param main], laid out and drawn.
func _open_drawn(main: Main, id: StringName) -> void:
	main.ui.windows.open_window(id)
	_frame(main, 0)
	await _frames()


## The Tally hears [param amount] of damage by hero [param hero_id] on tick [param tick], by
## ability [param ability_id], or a strike with none.
func _deal(
	tally: TallyWindow, tick: int, hero_id: int, amount: int, ability_id: StringName = &""
) -> void:
	var foe: int = Expedition.FIRST_MONSTER_ID
	if ability_id != &"":
		var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, tick, hero_id, foe, 0)
		used.ability_id = ability_id
		tally.text.observe(used)
	tally.text.observe(SimEvent.new(SimEvent.Kind.HIT, tick, hero_id, foe, amount))


## The open hero's ability lines as they stand in the window: "<name> <number> <bar's percent>".
func _lines_shown(tally: TallyWindow) -> Array[String]:
	var shown: Array[String] = []
	for line: Control in tally.ability_lines:
		var words: PackedStringArray = []
		for label: Node in line.find_children("*", "Label", true, false):
			words.append((label as Label).text)
		for bar: Node in line.find_children("*", "UiBar", true, false):
			words.append("%d%%" % roundi((bar as UiBar).fraction * 100.0))
		shown.append(" ".join(words))
	return shown


# --- R1 ------------------------------------------------------------------------


func test_r1_the_maps_bar_fills_as_it_did() -> void:
	var main: Main = _main(ROOM_LARGE)
	await _open_drawn(main, AreaMapWindow.ID)
	var bar: MasteryBar = main.hud.area_map.row(MOSSY).mastery_bar
	assert_eq(bar.wide, WIDE, "setup: the bar's width")
	for each: Array in SHARES:
		var killed: int = each[0]
		main.simulation.expedition.mastery.restore(MOSSY, killed)
		_frame(main, 0)
		var filled: int = each[2]
		assert_eq(bar.filled, filled, "%d kills: the pixels filled" % killed)
		var share: float = main.simulation.expedition.mastery.share(MOSSY)
		assert_almost_eq(share, each[1] as float, 0.000001, "%d kills: the share" % killed)
		assert_eq(bar.pixels_of(share), filled, "%d kills: the share is the bar's" % killed)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_points_line_words_the_levels_that_pay() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hero: Hero = main.simulation.party.heroes[0]
	var said: Dictionary[int, String] = {
		1: "Next point at level 2",
		5: "Next point at level 6",
		23: "Next point at level 24",
		24: "No points left",
		60: "36 paragon points to spend, below",
	}
	for level: int in said:
		set_level_keeping_health(hero, level)
		assert_eq(TalentPoints.points_text(hero, 23, 0), said[level], "level %d" % level)
		assert_eq(hero.talent_points(), mini(level - 1, 23), "level %d: its points" % level)
		assert_eq(TalentPoints.earned_all(hero), level >= 24, "level %d: all earned" % level)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_refresh_leaves_the_same_words_and_bars() -> void:
	var main: Main = _main(ROOM_LARGE)
	await _open_drawn(main, TallyWindow.ID)
	var tally: TallyWindow = main.hud.tally
	var knight: int = main.simulation.party.heroes[0].id
	tally.spans.choose(Tally.Span.SESSION)
	tally.open_hero(knight)
	_deal(tally, 1, knight, 1000, &"whirl_of_coals")
	_deal(tally, 2, knight, 250)
	_frame(main, 0)
	var first: Array[String] = ["Whirl of Coals 1,000 100%", "Strikes 250 25%"]
	assert_eq(_lines_shown(tally), first, "each ability's name, number and bar")
	var said: Array[String] = ["Damage by ability", "Whirl of Coals 1,000", "Strikes 250"]
	assert_eq(tally.text.breakdown(), said, "and as the Tally reads them back")
	var kept: Array[Control] = tally.ability_lines.duplicate()
	tally._refresh()
	assert_eq(_lines_shown(tally), first, "a refresh with nothing new leaves them")
	assert_eq(tally.text.breakdown(), said, "read back the same")
	# New numbers go on the lines that stand, in their new order.
	_deal(tally, 3, knight, 1750)
	_frame(main, 0)
	assert_eq(tally.ability_lines, kept, "the same lines")
	var second: Array[String] = ["Strikes 2,000 100%", "Whirl of Coals 1,000 50%"]
	assert_eq(_lines_shown(tally), second, "filled in again")
	# Lines made afresh (another tab, then this one) are the ones filled in and read back.
	tally.measures.choose(Tally.Measure.TAKEN)
	assert_eq(_lines_shown(tally), [] as Array[String], "none on the Taken tab")
	var note: Array[String] = ["Taken by ability", TallyWindow.TAKEN_NOTE]
	assert_eq(tally.text.breakdown(), note, "its note alone")
	tally.measures.choose(Tally.Measure.DAMAGE)
	assert_eq(_lines_shown(tally), second, "back on Damage")
	said = ["Damage by ability", "Strikes 2,000", "Whirl of Coals 1,000"]
	assert_eq(tally.text.breakdown(), said, "read back from the new lines")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_fight_heard_late_is_named_for_the_area_the_events_told() -> void:
	var main: Main = _main(ROOM_LARGE)
	await _open_drawn(main, TallyWindow.ID)
	var tally: TallyWindow = main.hud.tally
	var ids: Array[StringName] = Content.area_ids()
	tally.spans.choose(Tally.Span.LAST_FIGHT)
	# An index no area has leaves the area as it was. The party itself has not moved, so only the
	# events name the place.
	var told: Array[Vector2i] = []
	for i: int in ids.size():
		told.append_array([Vector2i(i, i), Vector2i(-1, i), Vector2i(ids.size(), i)])
	for step: Vector2i in told:
		tally._on_sim_event(SimEvent.new(SimEvent.Kind.AREA_CHANGED, 0, -1, -1, step.x))
		tally._on_sim_event(SimEvent.new(SimEvent.Kind.DEPTH_CHANGED, 0, -1, -1, 2))
		tally._on_sim_event(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, 900_000, -1, -1, 0))
		var named: String = PlaceText.of(ids[step.y], 2)
		assert_string_contains(tally.text.fight_text(), named)


func test_r4_the_away_report_keeps_a_rank_under_its_areas_id() -> void:
	var away := Simulation.new(1)
	var ids: Array[StringName] = Content.area_ids()
	# Told as the simulation tells them, and moved into its events by the replay's first step.
	for told: int in [-1, ids.size()]:
		away.expedition._emit(SimEvent.Kind.MASTERY_GAINED, -1, told, 9)
	for i: int in ids.size():
		away.expedition._emit(SimEvent.Kind.MASTERY_GAINED, -1, i, i + 1)
	var replay := AwayReplay.new(away, 1.0)
	while not replay.run(1_000_000):
		pass
	var wanted: Dictionary[StringName, int] = {}
	for i: int in ids.size():
		wanted[ids[i]] = i + 1
	assert_eq(replay.report.mastery_ranks, wanted, "each area's rank, and nothing for no area")
