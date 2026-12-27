extends DarkStageFixture
## Acceptance tests for specs/194-a-still-frame-costs-less/spec.md. Its bars on the `perf` tables
## (R1 to R4, R7) are measured, not tested; what is tested is that each piece works on a change
## and still shows the change in the frame it is heard.

## Frames a still screen is watched for, and how many seconds of play they are.
const WATCHED_FRAMES: int = 120
const WATCHED_SECONDS: int = 2
## The stage a party far along stands on, and the row a click asks for.
const DEEP: int = 30
const ASKED: int = 33

## How many times the goals said they were read again, the journal that its ticker may have
## changed, and a watched node that it drew.
var _refreshes: int = 0
var _tickers: int = 0
var _draws: int = 0


func _on_refreshed() -> void:
	_refreshes += 1


func _on_ticker() -> void:
	_tickers += 1


func _on_drawn() -> void:
	_draws += 1


## The HUD over [param sim] with its UI layer, its goals and its journal's ticker counted.
func _watch_hud(sim: Simulation) -> void:
	_make_hud(sim)
	_hud.goals.refreshed.connect(_on_refreshed)
	_hud.journal.ticker_changed.connect(_on_ticker)
	_settle()
	_refreshes = 0
	_tickers = 0


## The number on the stage list's row [param index], top first, as its label has it.
func _row_number(index: int) -> String:
	return (_hud.ladder.get_node("Rungs/Number%d" % index) as Label).text


## A level-60 party resting on a winding stage, the world, its ambience and the HUD over it.
func _resting_party() -> void:
	var sim: Simulation = _arrived(SEED, STAGE, STAGE)
	set_party_level(sim, 60)
	_watch_rooms(sim)
	_add_hud()
	_add_ui()
	_frame_parts = [_ambience.advance, _hud.advance]
	for i: int in 30:
		_play_frame()
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in 90:
		_play_frame()


# --- R1 ------------------------------------------------------------------------


func test_r1_the_stage_list_and_goals_word_on_a_change() -> void:
	var sim: Simulation = winding_simulation(SEED)
	sim.set_auto_push(false)
	_watch_hud(sim)
	var list: StageList = _hud.ladder
	var e: Expedition = sim.expedition
	var worded: int = list.worded
	var built: int = Goals.built
	var counted: int = _hud.shop.counted
	for i: int in WATCHED_FRAMES:
		_hud.advance(STEP)
	assert_eq(list.worded - worded, 0, "the stage list words nothing on a still frame")
	assert_eq(Goals.built - built, 0, "no goal is built on a still frame")
	assert_eq(_refreshes, 0, "the goals are not read on a still frame")
	assert_eq(_tickers, 0, "the journal's ticker is not shown again on a still frame")
	assert_eq(_hud.shop.counted - counted, 0, "a closed shop counts nothing on a still frame")
	# The simulation's clock alone moves nothing either: the party walks on, ticks pass.
	worded = list.worded
	for i: int in 10:
		sim.step()
		_hud.advance(STEP)
	assert_eq(e.state, Expedition.State.TRAVELLING, "the party walks its first room")
	assert_eq(list.worded - worded, 0, "a tick that changes nothing words no stage")
	assert_eq(_refreshes, 0, "a tick that changes nothing reads no goal")
	# A stage gained.
	worded = list.worded
	e.depth = DEEP
	e.deepest_depth = DEEP
	e.target_depth = DEEP
	_hud.advance(STEP)
	assert_gt(list.worded - worded, 0, "a stage gained words the list in its frame")
	assert_eq(_row_number(0), str(DEEP - StageList.ABOVE), "the rows are the new stage's")
	var reach: String = "Reach " + PlaceText.here(sim, DEEP + 1)
	assert_has(_hud.goals.lines(), reach, "and the goals name the next stage")
	assert_eq(_hud.goals.detail(_line(reach)), "Auto is off", "with what holds it")
	# A target asked: the list shows it at once, the goals once the simulation has it.
	worded = list.worded
	list.click_depth(ASKED)
	_hud.advance(STEP)
	assert_gt(list.worded - worded, 0, "a target asked words the list in its frame")
	assert_eq(list.shown_target(), ASKED, "the list shows the target asked for")
	assert_has(list.marks(ASKED), &"target", "on its row")
	sim.step()
	_refreshes = 0
	_hud.advance(STEP)
	assert_gt(_refreshes, 0, "the target, once applied, is read in its frame")
	assert_eq(_hud.goals.detail(_line(reach)), "on the way", "the goal follows the target")
	# A goal met: it shows its tick in the frame the stage is reached.
	e.depth = DEEP + 1
	e.deepest_depth = DEEP + 1
	_hud.advance(STEP)
	var met: int = _line(reach)
	assert_gte(met, 0, "the goal met still shows")
	assert_true(_hud.goals.is_finished(met), "with its tick, in the frame it is met")
	assert_eq(_hud.goals_view.rows[met].sentence_label.text, reach, "and its row says so")
	# Gold for an upgrade: the closed shop's tag counts it in the frame of the next step.
	counted = _hud.shop.counted
	sim.party.gold = 1_000_000
	sim.step()
	_hud.advance(STEP)
	assert_gt(_hud.shop.counted - counted, 0, "gold is counted by the closed shop")
	assert_gt(_hud.shop.affordable_count(), 0, "which can now pay for an upgrade")
	# A line written: the ticker shows it in its frame.
	_tickers = 0
	_hud.journal.announce("A line for the ticker")
	_hud.advance(STEP)
	assert_gt(_tickers, 0, "a line written is shown")
	assert_eq(_hud.ticker.label.text, "A line for the ticker", "in the ticker")


func test_r1_a_loaded_game_shows_its_state() -> void:
	var played: Simulation = winding_simulation(SEED)
	raise_party(played, DEEP + 4)
	played.set_auto_push(false)
	Arrival.from_save(played.expedition, played.tick, DEEP, DEEP, DEEP, false)
	# A save is read as JSON gives it back.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(played.to_save()))
	var sim: Simulation = Simulation.from_save(saved, Labyrinth.Shape.WINDING)
	assert_not_null(sim, "the game loads")
	if sim == null:
		return
	_sim = sim
	_build_hud()
	# Nothing but the first frame, which the HUD shows as it is set up.
	var list: StageList = _hud.ladder
	assert_eq(sim.expedition.depth, DEEP, "the loaded party is deep")
	assert_eq(_row_number(0), str(DEEP - StageList.ABOVE), "the list's rows are the party's")
	assert_eq(_row_number(StageList.ABOVE), str(DEEP), "with the party's own among them")
	var guardian: Label = list.get_node("Rungs/Guardian%d" % StageList.ABOVE) as Label
	assert_true(guardian.visible, "the guardian of its stage is named")
	assert_eq(guardian.text, _guardian_name(DEEP), "by its name")
	var reach: String = "Reach " + PlaceText.here(sim, DEEP + 1)
	assert_has(_hud.goals.lines(), reach, "the goals name the next stage")
	var who: String = sim.party.heroes[0].def().display_name
	var spend: String = "Spend the %s's talent points" % who
	assert_has(_hud.goals.lines(), spend, "and the points its heroes already have")
	var row: int = _line(spend)
	assert_eq(_hud.goals_view.rows[row].sentence_label.text, spend, "its row says so")
	assert_true(_hud.goals_view.rows[row].visible, "and shows")
	assert_eq(_hud.place_panel.stage_label.text, str(DEEP), "the place panel has the stage")


## The count to the next push: its bar moves with every tick and its row is drawn again in that
## frame; its words are those a fresh reading would give, tick by tick.
func test_r1_the_countdown_moves_with_each_tick() -> void:
	var sim: Simulation = winding_simulation(SEED)
	_watch_hud(sim)
	var e: Expedition = sim.expedition
	var reach: String = "Reach " + PlaceText.here(sim, e.deepest_depth + 1)
	var row: int = _line(reach)
	assert_gte(row, 0, "the way on is a goal")
	if row < 0:
		return
	assert_string_starts_with(_hud.goals.detail(row), "in ", "counted down")
	var moved: Array[int] = []
	_hud.goals.progressed.connect(func(index: int) -> void: moved.append(index))
	_hud.goals_view.rows[row].draw.connect(_on_drawn)
	await get_tree().process_frame
	await get_tree().process_frame
	_draws = 0
	var before: float = _hud.goals.progress(row)
	sim.step()
	_hud.advance(STEP)
	assert_gt(_hud.goals.progress(row), before, "a tick moves the bar on")
	assert_has(moved, row, "and its row is told in that frame")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(_draws, 0, "and drawn again")
	var worded: Array[String] = [_hud.goals.detail(row)]
	for i: int in 25:
		sim.step()
		_hud.advance(STEP)
		if not _counts_down(e):
			break
		var words: String = "in " + UiFormat.clock(GamePace.real(e.seconds_to_push()))
		assert_eq(_hud.goals.detail(row), words, "tick %d: the words are the second's" % i)
		assert_eq(_hud.goals_view.rows[row].detail_label.text, words, "on the row too")
		if not worded.has(words):
			worded.append(words)
	assert_gt(worded.size(), 1, "the words changed as a whole second passed")


## True while [param e]'s party stands on its furthest stage counting down to the next.
func _counts_down(e: Expedition) -> bool:
	return e.auto_push and e.depth == e.target_depth and e.depth >= e.deepest_depth


## A save with gold for an upgrade: the closed shop's tag counts it on the first frame.
func test_r1_a_loaded_shop_counts_its_gold() -> void:
	var played: Simulation = winding_simulation(SEED)
	played.party.gold = 1_000_000
	var saved: Dictionary = JSON.parse_string(JSON.stringify(played.to_save()))
	var sim: Simulation = Simulation.from_save(saved, Labyrinth.Shape.WINDING)
	assert_not_null(sim, "the game loads")
	if sim == null:
		return
	_sim = sim
	_build_hud()
	_hud.advance(STEP)
	var tag: UiBadge = _ui.bar.badges.get(ShopWindow.ID, null)
	assert_not_null(tag, "the shop's button has a tag")
	if tag == null:
		return
	assert_gt(_hud.shop.affordable_count(), 0, "the gold pays for an upgrade")
	assert_eq(tag.count, _hud.shop.affordable_count(), "and the tag counts it on the first frame")
	assert_true(tag.is_visible_in_tree(), "showing")


## A line in the ticker fades: its colour steps in the frame its age passes each step.
func test_r1_the_ticker_fades_in_its_frame() -> void:
	_watch_hud(winding_simulation(SEED))
	_hud.journal.announce("A line for the ticker")
	_hud.advance(STEP)
	var label: Label = _hud.ticker.label
	assert_eq(label.get_theme_color(&"font_color"), UiColours.colour(UiColours.BONE), "fresh")
	_hud.advance(Journal.TICKER_SECONDS - STEP * 2.0)
	assert_eq(label.get_theme_color(&"font_color"), UiColours.colour(UiColours.BONE), "held")
	_tickers = 0
	_hud.advance(STEP * 2.0 + Journal.FADE_STEP)
	assert_gt(_tickers, 0, "past its time, the ticker is told")
	assert_eq(_hud.journal.ticker_colour(), Journal.FADE_COLOURS[1], "a step quieter")
	assert_eq(
		label.get_theme_color(&"font_color"),
		UiColours.colour(Journal.FADE_COLOURS[1]),
		"and shown so in that frame"
	)
	_hud.advance(Journal.FADE_STEP * Journal.FADE_COLOURS.size())
	assert_eq(_hud.journal.ticker_text(), "", "then the line is over")
	assert_false(_hud.ticker.visible, "and the ticker goes in that frame")


## The frame's pieces lay themselves out from kept widths: a button's new word and a longer
## count are still given their room.
func test_r1_the_frame_lays_out_on_a_new_word() -> void:
	var sim: Simulation = winding_simulation(SEED)
	_watch_hud(sim)
	var panel: PlacePanel = _hud.place_panel
	var auto: UiButton = panel.auto_button
	var area: UiButton = panel.area_button
	assert_eq(auto.text, "Auto on", "auto-push starts on")
	sim.set_auto_push(false)
	sim.step()
	_hud.advance(STEP)
	assert_eq(auto.text, "Auto off", "the switch says so")
	assert_eq(auto.size.x, auto.get_combined_minimum_size().x, "and is as wide as its word needs")
	var width: float = area.size.x
	var stage_x: float = panel.safe_label.position.x
	panel.show_place(
		"A Far Longer Name", 1, UiColours.BONE, 0.0, 1, 1, false, "Walking", UiColours.SOFT
	)
	assert_gt(area.size.x, width, "a longer area name widens its button")
	assert_eq(area.size.x, area.get_combined_minimum_size().x, "to what the name needs")
	assert_gt(panel.safe_label.position.x, stage_x, "and what follows it moves along")
	assert_gte(panel.size.x, auto.position.x + auto.size.x, "inside the panel")
	# A button grows by itself and never shrinks: a shorter name shows the panel fitted it.
	var long: float = area.size.x
	panel.show_place("Den", 1, UiColours.BONE, 0.0, 1, 1, false, "Walking", UiColours.SOFT)
	assert_lt(area.size.x, long, "a shorter area name narrows its button")
	assert_eq(area.size.x, area.get_combined_minimum_size().x, "to what the name needs")
	assert_lt(panel.safe_label.position.x, stage_x + long - width, "and what follows moves back")
	# The purse: a longer count of gold.
	var purse: Purse = _hud.purse
	sim.party.gold = 7
	for i: int in 240:
		_hud.advance(STEP)
	var narrow: float = purse.size.x
	assert_eq(purse.gold_label.text, "7", "seven coins")
	sim.party.gold = 123_456
	for i: int in 240:
		_hud.advance(STEP)
	assert_ne(purse.gold_label.text, "7", "many more")
	var ink: float = WindowText.ink(purse.gold_label)
	assert_gt(purse.size.x, narrow, "the purse widens with its count")
	assert_gte(purse.size.x, purse.gold_label.position.x + ink, "to hold all of it")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_level_is_painted_on_a_change() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	for i: int in 30:
		_play_frame(false)
	var level: AmbienceLevel = _ambience.level(_world.shown_stage())
	assert_not_null(level, "the stage shown is decorated")
	if level == null:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	level.draw.connect(_on_drawn)
	_draws = 0
	var asked: int = level.repaints
	var motes: int = 0
	for i: int in WATCHED_FRAMES:
		_play_frame(false)
		motes = maxi(motes, level.motion.motes.size())
		await get_tree().process_frame
	assert_eq(_draws, 0, "the level is not drawn while nothing it paints changes")
	assert_eq(level.repaints - asked, 0, "nor asked to be")
	assert_gt(motes, 0, "though things drift on it")
	# The party walks into the next room, which is dark: its torches catch one after another.
	var from: int = _party_room()
	var next: int = from + 1
	var walked: int = _frames_played
	_walk_until(func() -> bool: return level.repaints != asked, "a torch catches")
	assert_gt(_frames_played - walked, 30, "the walk through the lit room paints nothing")
	assert_eq(_party_room(), next, "until the party is in the dark one")
	_walk_until(func() -> bool: return _settled_in(next), "its torches catch", 30.0)
	var lamps: int = 0
	for prop: AmbienceProp in level.torches + level.props:
		if prop.chamber == next and prop.unlit != null:
			lamps += 1
	assert_gt(lamps, 0, "the room has a torch")
	assert_gt(level.repaints - asked, 0, "the level is painted as the room lights")
	assert_lte(level.repaints - asked, lamps, "once for each lamp that catches, at most")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(_draws, 0, "and drawn")
	assert_lte(_draws, lamps, "no more often")


## Each mote of dust is moved every frame, to the pixel as the level moved it before the layers
## were split: by its drift, then by its sway, both for that one frame's time.
func test_r2_the_dust_drifts_every_frame() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	for i: int in 30:
		_play_frame(false)
	var level: AmbienceLevel = _ambience.level(_world.shown_stage())
	assert_not_null(level, "the stage shown is decorated")
	if level == null:
		return
	var compared: int = 0
	var wrong: int = 0
	var still: int = 0
	for i: int in WATCHED_FRAMES:
		var before: Dictionary[AmbienceMote, Vector2] = {}
		var ages: Dictionary[AmbienceMote, float] = {}
		for mote: AmbienceMote in level.motion.motes:
			if mote.kind == &"dust":
				before[mote] = mote.position
				ages[mote] = mote.age
		level.advance(STEP)
		for mote: AmbienceMote in level.motion.motes:
			if not before.has(mote):
				continue
			var age: float = ages[mote] + STEP
			var due: Vector2 = before[mote]
			due += mote.velocity * STEP
			due.x += sin(age * 1.7 + mote.phase) * 2.0 * STEP
			compared += 1
			if mote.position != due or mote.position.round() != due.round():
				wrong += 1
			if mote.position == before[mote]:
				still += 1
	assert_gt(compared, WATCHED_FRAMES * 10, "the room's dust is followed frame by frame")
	assert_eq(wrong, 0, "each mote is where its drift and sway of one frame put it")
	assert_eq(still, 0, "and none is left unmoved for a frame")


## What moves on a level is drawn by its own layer when it moves: the motes each frame, the
## flames as one steps a frame, the sparks while an ember lives.
func test_r2_the_moving_layers_draw_as_they_move() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	for i: int in 30:
		_play_frame(false)
	var level: AmbienceLevel = _ambience.level(_world.shown_stage())
	assert_not_null(level, "the stage shown is decorated")
	if level == null:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var drawn: Array[int] = [0, 0, 0]
	var layers: Array[String] = ["Motes", "Glow", "Sparks"]
	for i: int in layers.size():
		(level.get_node(layers[i]) as Node2D).draw.connect(func() -> void: drawn[i] += 1)
	var flames: Array[AmbienceProp] = []
	for prop: AmbienceProp in level.torches + level.props:
		if prop.lit and prop.frames.size() > 1 and prop.frame_rate > 0.0:
			flames.append(prop)
	assert_gt(flames.size(), 0, "a flame burns in the party's room")
	var drifted: int = 0
	var stepped: int = 0
	var sparked: int = 0
	var frames: int = WATCHED_FRAMES * 2
	for i: int in frames:
		var showing: Array[int] = []
		for prop: AmbienceProp in flames:
			showing.append(prop.frame)
		_play_frame(false)
		var dust: bool = false
		var spark: bool = false
		for mote: AmbienceMote in level.motion.motes:
			spark = spark or mote.kind == &"ember" or mote.kind == &"glint"
			dust = dust or mote.kind == &"dust"
		drifted += 1 if dust else 0
		sparked += 1 if spark else 0
		for at: int in flames.size():
			if flames[at].frame != showing[at]:
				stepped += 1
				break
		await get_tree().process_frame
	assert_eq(drifted, frames, "dust drifts throughout")
	assert_gte(drawn[0], frames - 1, "and its layer is drawn in every frame it moves")
	assert_gt(stepped, 0, "a flame steps")
	assert_lt(stepped, frames, "though not every frame")
	assert_almost_eq(drawn[1], stepped, 1, "the flames are drawn as one steps, and only then")
	assert_gt(sparked, 0, "an ember rises")
	assert_almost_eq(drawn[2], sparked, 2, "the sparks are drawn while one lives")


## A stage built with its rooms already lit shows its torches' lit brackets from the first paint.
func test_r2_a_stage_built_lit_shows_its_brackets() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE))
	_play_frame(false)
	var level: AmbienceLevel = _ambience.level(_world.shown_stage())
	assert_not_null(level, "the stage shown is decorated")
	if level == null:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var lit: int = 0
	for torch: AmbienceProp in level.torches + level.cache_torches:
		lit += 1 if torch.lit else 0
	assert_gt(lit, 0, "the room the party stands in is lit")
	assert_eq(level.painted_lit, lit, "and every lit torch is painted with its lit bracket")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_sprite_at_rest_is_not_posed() -> void:
	# A dead monster, settled.
	var monster: CharacterSprite = CharacterSprite.for_monster(&"cave_bat")
	add_child_autofree(monster)
	monster.advance(STEP)
	monster.play_death()
	monster.advance(CharacterSprite.DEATH_TIME + STEP)
	assert_false(monster.visible, "the dead monster is out of sight")
	var posed: int = monster.posed
	for i: int in 30:
		monster.advance(STEP)
	assert_eq(monster.posed - posed, 0, "a dead monster settled is not posed")
	monster.revive()
	monster.advance(STEP)
	assert_gt(monster.posed - posed, 0, "revived, it is posed in that frame")
	# One hidden in a room not yet seen.
	monster.visible = false
	monster.advance(STEP)
	posed = monster.posed
	for i: int in 30:
		monster.advance(STEP)
	assert_eq(monster.posed - posed, 0, "a hidden monster is not posed")
	monster.visible = true
	assert_eq(monster.posed - posed, 1, "shown again, it is posed at once")
	monster.advance(STEP)
	assert_eq(monster.posed - posed, 2, "and with each frame after")
	# A hero standing through a stun.
	var hero: CharacterSprite = CharacterSprite.for_hero(&"knight")
	add_child_autofree(hero)
	for i: int in 10:
		hero.advance(STEP)
	var rig: Node2D = hero.get_node("Mirror/Rig") as Node2D
	var arm: Sprite2D = rig.get_node("arm") as Sprite2D
	hero.held = true
	posed = hero.posed
	var stood: Transform2D = arm.transform
	var offset: Vector2 = arm.offset
	for i: int in 30:
		hero.advance(STEP)
	assert_eq(hero.posed - posed, 0, "a hero held still is not posed")
	assert_eq(arm.transform, stood, "and stands as it stood")
	assert_eq(arm.offset, offset, "to the pixel")
	# A hit still plays through the stun, and leaves it at rest.
	hero.play_hit()
	var frames: int = ceili(CharacterSprite.HIT_TIME / STEP) + 1
	for i: int in frames:
		hero.advance(STEP)
	assert_gte(hero.posed - posed, frames, "a hit is posed frame by frame")
	assert_eq(arm.transform, stood, "and ends where the hero stood")
	posed = hero.posed
	for i: int in 30:
		hero.advance(STEP)
	assert_eq(hero.posed - posed, 0, "then it is posed no more")
	hero.held = false
	hero.advance(STEP)
	assert_eq(hero.posed - posed, 1, "let go, it is posed in that frame")
	# A monster stunned comes to rest, then is posed no more.
	var stunned: CharacterSprite = CharacterSprite.for_monster(&"cave_bat")
	add_child_autofree(stunned)
	stunned.play_walk()
	for i: int in 10:
		stunned.advance(STEP)
	stunned.play_attack(0.5, false)
	stunned.advance(STEP)
	stunned.held = true
	for i: int in 60:
		stunned.advance(STEP)
	posed = stunned.posed
	for i: int in 30:
		stunned.advance(STEP)
	assert_eq(stunned.posed - posed, 0, "a stunned monster at rest is not posed")
	stunned.held = false
	stunned.advance(STEP)
	assert_eq(stunned.posed - posed, 1, "let go, it is posed in that frame")


# --- R6 ------------------------------------------------------------------------


func test_r6_a_still_screen_stays_still() -> void:
	_resting_party()
	var level: AmbienceLevel = _ambience.level(_world.shown_stage())
	var list: StageList = _hud.ladder
	await get_tree().process_frame
	await get_tree().process_frame
	level.draw.connect(_on_drawn)
	_hud.goals.refreshed.connect(_on_refreshed)
	_draws = 0
	_refreshes = 0
	var worded: int = list.worded
	var built: int = Goals.built
	var ticks: int = _sim.tick
	for i: int in WATCHED_FRAMES:
		_play_frame()
		await get_tree().process_frame
	assert_eq(_sim.expedition.state, Expedition.State.RESTING, "the party rests throughout")
	assert_gte(_sim.tick - ticks, WATCHED_FRAMES / FRAMES_PER_TICK, "while the game plays on")
	assert_eq(_sim.party.heroes[0].level, 60, "at level 60")
	assert_lte(_draws, WATCHED_SECONDS, "the level is drawn once a second at most")
	assert_lte(list.worded - worded, WATCHED_SECONDS, "the stage list worded as seldom")
	assert_lte(_refreshes, WATCHED_SECONDS, "and the goals")
	assert_lte(Goals.built - built, WATCHED_SECONDS * Goals.MOST * 2, "no goal built between")
