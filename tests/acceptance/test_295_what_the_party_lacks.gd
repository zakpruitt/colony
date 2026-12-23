extends HudFixture
## Acceptance tests for specs/295-what-the-party-lacks/spec.md, one per requirement.

const KING_STAGE: int = 5
const HIGH: int = 12
const LOW: int = 6


func after_each() -> void:
	super()
	_sim = null
	_world = null
	_fx = null
	_hud = null


## A HUD over a party of level [param level] in reach of the Slime King, no talent spent.
func _near_the_king(level: int) -> Goals:
	var sim := Simulation.new(1)
	set_party_level(sim, level)
	sim.expedition.deepest_depth = KING_STAGE
	_make_hud(sim)
	return _hud.goals


func _points() -> int:
	var points: int = 0
	for hero: Hero in _sim.party.heroes:
		points += hero.talent_points()
	return points


func _spend_all() -> void:
	for hero: Hero in _sim.party.heroes:
		_spend_talents(hero)
	_hud.advance(0.0)


func test_r1_the_goal_counts_what_is_missing() -> void:
	var goals: Goals = _near_the_king(LOW)
	assert_eq(goals.lines()[0], "Beat the Slime King", "setup")
	assert_eq(goals.detail(0), "level %d of about 9" % LOW, "below it: the level")
	set_party_level(_sim, HIGH)
	_hud.advance(0.0)
	var points: int = _points()
	assert_gt(points, 10, "setup: points to spend")
	assert_eq(goals.detail(0), "%d talent points to spend" % points, "over it: the points")
	assert_almost_eq(goals.progress(0), 0.0, 0.001, "none of them spent")
	_spend_talents(_sim.party.heroes[0])
	_hud.advance(0.0)
	assert_eq(goals.detail(0), "%d talent points to spend" % _points(), "fewer")
	assert_almost_eq(goals.progress(0), 0.25, 0.01, "one hero of four has")
	_spend_all()
	assert_eq(goals.detail(0), "level %d" % HIGH, "none left: the level it has")
	assert_almost_eq(goals.progress(0), 1.0, 0.001)


func test_r2_a_click_goes_there() -> void:
	var goals: Goals = _near_the_king(HIGH)
	_spend_talents(_sim.party.heroes[0])
	_hud.advance(0.0)
	assert_string_contains(goals.hint(0), "talents are what they lack")
	var second: Hero = _sim.party.heroes[1]
	var named: String = second.def().display_name
	assert_eq(goals.action(0), "Click to open the %s's talents." % named, "the first with any")
	goals.press(0)
	var opened: HeroWindow = _hud.hero_windows.window_of(second.id)
	assert_true(opened != null and opened.is_open(), "its window")
	assert_eq(opened.pages.chosen(), HeroWindow.Page.TALENTS, "on its talents")
	assert_false(_hud.windows.window(UiRoot.ORDERS).is_open(), "not the Orders")
	_sim.set_guardian_order(Expedition.GuardianOrder.HOLD)
	_sim.step()
	_hud.advance(0.0)
	assert_eq(goals.action(0), "Click to open the Orders.", "held back, the way on is the order")
	assert_false(goals.hint(0).contains("talents"))


func test_r3_the_defeat_note_says_it() -> void:
	_near_the_king(HIGH)
	assert_true(_guardian_wipe(KING_STAGE), "beaten by the Slime King")
	var said: String = "Their level is enough, but %d talent points are not spent" % _points()
	assert_eq(_hud.defeat_note.lines()[1], said)
	assert_has(_hud.defeat_note.suggestions(), "Spend talent points", "and offers it")
	assert_string_contains(_hud.goals.lines()[0], "Beaten by the Slime King.")
	assert_eq(_hud.goals.detail(0), "%d talent points to spend" % _points(), "as the goal says")


func test_r4_the_report_says_it() -> void:
	var sim := Simulation.new(1)
	set_party_level(sim, HIGH)
	var replay := AwayReplay.new(sim, 0.0)
	replay.run(1_000)
	var points: int = PartyLevels.unspent(sim.party)
	assert_eq(points, sim.party.heroes[0].talent_points() * 4, "all four heroes' points")
	var found: AwayStory.Row = null
	for row: AwayStory.Row in AwayStory.rows(replay.report, sim.party):
		if row.label.contains("talent point"):
			found = row
	assert_not_null(found, "a line of its own")
	assert_eq(found.text(), "%d talent points to spend" % points)
	assert_eq(found.tone, UiColours.GOLD, "in gold")
	for hero: Hero in sim.party.heroes:
		_spend_talents(hero)
	var spent := AwayReplay.new(sim, 0.0)
	spent.run(1_000)
	for row: AwayStory.Row in AwayStory.rows(spent.report, sim.party):
		assert_false(row.label.contains("talent point"), "nothing to spend, no line")
