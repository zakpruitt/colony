extends MainFixture
## Acceptance tests for specs/380-tests-that-share/spec.md, R6: showing a game changes nothing in
## it. One with something of everything ([method RecordedGames.busy_colony]) is played on screen,
## every window open on each of its pages in turn, beside its twin that no one sees. A new window
## or page is among them of itself; so is all that the Camp, the world and the frame show.

## Ticks to a frame; frames between two states compared, which is a [constant RecordedGames.LOOK];
## and times the pages are turned: once for each page of the Camp, the most any window has.
const TICKS: int = 4
const FRAMES: int = RecordedGames.LOOK / TICKS
const TURNS: int = 6
## The turn in which the party is lost, so that the note after a defeat shows.
const LOST_TURN: int = 2


func before_each() -> void:
	_frame_parts = [&"effects", &"sound", &"hud", &"milestones", &"moment"]


func test_r6_a_game_watched_plays_as_one_unwatched() -> void:
	var main: Main = _main_of(RecordedGames.busy_colony())
	var saved: Dictionary = _through_json(RecordedGames.busy_colony().to_save())
	var twin: Simulation = Simulation.from_save(saved, Main.STAGE_SHAPE)
	assert_eq(main.simulation.state_hash(), twin.state_hash(), "setup: twins")
	var noted: Array[bool] = [false]
	await _play_beside(main, twin, noted)
	assert_eq(main.simulation.state_hash(), twin.state_hash(), "with every window closed")
	for turn: int in TURNS:
		var benched: Hero = _turn_pages(main, turn)
		if turn == LOST_TURN:
			_lose(main, twin)
		await _play_beside(main, twin, noted)
		assert_eq(main.simulation.state_hash(), twin.state_hash(), "turn %d of the pages" % turn)
		for id: StringName in main.ui.windows.ids():
			# The bench's window closes as the hero in it goes down.
			var gone: bool = (
				id == HeroWindows.BENCH_ID and not main.simulation.party.bench.has(benched)
			)
			assert_ne(main.ui.windows.is_open(id), gone, "turn %d: %s is open" % [turn, id])
	assert_true(noted[0], "setup: the note of a defeat was shown")
	for piece: CampPiece in main.hud.shop.campsite.pieces:
		assert_true(piece.is_visible_in_tree(), "setup: the camp's %s was shown" % piece.name)


## Opens every window [param main] has, a hero's for each of the party and one of the bench, each
## on the page after its last. Returns the benched hero shown.
func _turn_pages(main: Main, turn: int) -> Hero:
	var party: Party = main.simulation.party
	var benched: Hero = party.bench[turn % party.bench.size()]
	main.hud.hero_windows.open_hero(benched.id)
	for id: StringName in main.ui.windows.ids():
		main.ui.windows.open_window(id)
	assert_eq(ShopWindow.Page.size(), TURNS, "a turn for each page of the Camp")
	main.hud.shop.set_page(turn as ShopWindow.Page)
	main.hud.tally.measures.next()
	main.hud.tally.spans.next()
	for hero: Hero in party.heroes:
		main.hud.hero_windows.window_of(hero.id).pages.next()
	return benched


## Both games [constant FRAMES] frames on, their player asking for the same: [param main]'s drawn as
## it is played, and [param noted] told once the note of a defeat shows.
func _play_beside(main: Main, twin: Simulation, noted: Array[bool]) -> void:
	for frame: int in FRAMES:
		RecordedGames.ask_everything(main.simulation)
		RecordedGames.ask_everything(twin)
		_frame(main, TICKS)
		run_ticks(twin, TICKS)
		noted[0] = noted[0] or main.hud.defeat_note.is_shown()
		if frame % 25 == 0:
			await get_tree().process_frame


## Plays both games to a fight and has the party fall in it.
func _lose(main: Main, twin: Simulation) -> void:
	while main.simulation.expedition.battle == null:
		_frame(main, TICKS)
		run_ticks(twin, TICKS)
	for sim: Simulation in [main.simulation, twin]:
		for fighter: Combatant in sim.expedition.battle.heroes:
			fighter.health = 0
