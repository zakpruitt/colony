extends "res://tests/acceptance/frame_062_test_base.gd"
## Spec 178, the frame of the screen in Deepglow: a hero's frame in its class's colour, gold for
## what you gain or can act on, and every state said in words, brightness and blinking.

## The scripts of the frame outside game/ui/frame/, which the test reads whole.
const SCRIPTS: Array[String] = [
	"res://game/hud/hud.gd",
	"res://game/hud/hud_frame.gd",
	"res://game/hud/goals.gd",
	"res://game/hud/depth_ladder.gd",
	"res://game/hud/stage_risk.gd",
	"res://game/hud/place_text.gd",
	"res://game/hud/area_news.gd",
	"res://game/hud/defeat_note.gd",
	"res://game/hud/monster_thumb.gd",
	"res://game/hud/party_levels.gd",
	"res://game/hud/status_icons.gd",
	"res://game/hud/resource_icon.gd",
	"res://game/ui/ui_button_bar.gd",
	"res://game/ui/ui_moment.gd",
	"res://game/ui/speech_bubble.gd",
	"res://game/ui/speech_bubbles.gd",
]
const FRAME_FOLDER: String = "res://game/ui/frame"
## The share of a colour left in the dim half of a blink, as UiBadge pulses.
const DIM: float = 0.35


func _c(colour_name: StringName) -> Color:
	return UiColours.colour(colour_name)


## Runs the bars' clock on to the start of [param step].
func _to_step(step: int) -> void:
	for i: int in 400:
		if UiBar.step() == step:
			return
		UiBar.tick(0.01)
	fail_test("the bars' clock never came to step %d" % step)


## Counts the draws of [param control] from now on, in the one place of the array returned.
func _hear(control: Control) -> Array[int]:
	var count: Array[int] = [0]
	control.draw.connect(func() -> void: count[0] += 1)
	return count


## The colour [param colours] holds for [param kind], magenta for none.
func _shade(colours: Dictionary[StringName, Color], kind: StringName) -> Color:
	var found: Color = colours.get(kind, Color.MAGENTA)
	return found


## The rectangles [param drawn] holds for [param kind].
func _drawn_as(drawn: Dictionary[StringName, Array], kind: StringName) -> Array:
	var found: Array = drawn.get(kind, [])
	return found


## The bright half of a blink, and the dim half.
func _blink_whole() -> void:
	_to_step(0)


func _blink_dim() -> void:
	_to_step(2)


## Every colour the frame may show: the UI's list, gold's hot and dim, each class's and each
## area's tone, and the blends the frame makes of them.
func _allowed() -> Array[Color]:
	var colours: Array[Color] = []
	for colour_name: StringName in UiColours.NAMES:
		colours.append(_c(colour_name))
	colours.append_array([_c(&"gold_hot"), _c(&"gold_dim")])
	colours.append(UiColours.over(UiColours.GOLD, DIM))
	colours.append(UiColours.over(UiColours.GOLD, DIM, UiColours.MID))
	colours.append(UiColours.over(UiColours.BONE, DIM))
	colours.append(UiColours.over(UiColours.WHITE, HeroFrameView.FLASH_SHARE, UiColours.MID))
	for class_id: StringName in Content.hero_class_ids():
		var tone: DeepglowTone = UiColours.of_class(class_id)
		colours.append_array([tone.colour, tone.hot, tone.dim])
		colours.append(UiColours.over(class_id, HeroFrameView.BOX_EDGE_SHARE, UiColours.EDGE))
		colours.append(UiColours.over(class_id, DIM, UiColours.MID))
	for area_id: StringName in Content.area_ids():
		var light: DeepglowTone = UiColours.of_area(area_id)
		colours.append_array([light.colour, light.hot, light.dim])
	return colours


## Every colour the frame of [param main] shows now, by what shows it.
func _frame_colours(main: Main) -> Dictionary[String, Color]:
	var hud: Hud = main.hud
	var found: Dictionary[String, Color] = {}
	var holders: Array[Control] = []
	for piece: FramePiece in hud.pieces:
		holders.append(piece)
	for frame: HeroFrameView in hud.frames:
		holders.append(frame)
		found["%s edge" % frame.name] = frame.edge_colour()
		found["%s fill" % frame.name] = frame.fill_colour()
		found["%s bar" % frame.name] = frame.health_color()
		found["%s box" % frame.name] = frame.box_colour()
		found["%s box edge" % frame.name] = frame.box_colour(true)
		found["%s xp" % frame.name] = _c(HeroFrameView.XP_COLOUR)
	holders.append(hud.defeat_note.panel)
	for holder: Control in holders:
		for label: Label in _shown_labels(holder):
			found["%s/%s" % [holder.name, label.name]] = _colour(label)
	found["countdown bar"] = hud.countdown.bar_colour()
	if hud.boss_bar.visible:
		found["boss bar"] = hud.boss_bar.bar_colour()
	for kind: StringName in hud.ladder.drawn_colours:
		found["stage list %s" % kind] = hud.ladder.drawn_colours[kind]
	for row: GoalRow in hud.goals_view.rows:
		for kind: StringName in row.drawn_colours:
			found["%s %s" % [row.name, kind]] = row.drawn_colours[kind]
	return found


func _assert_ui_colours(main: Main, when: String) -> void:
	await _frames()
	var allowed: Array[Color] = _allowed()
	var shown: Dictionary[String, Color] = _frame_colours(main)
	assert_gt(shown.size(), 20, "%s: the frame's colours are read" % when)
	for what: String in shown:
		assert_true(
			allowed.has(shown[what]),
			"%s: %s is #%s, no colour of the UI's" % [when, what, shown[what].to_html(false)]
		)


func _in_state(main: Main, state: Expedition.State) -> bool:
	return _until(main, func() -> bool: return main.simulation.expedition.state == state)


# --- R1 ------------------------------------------------------------------------


func test_r1_no_state_colours() -> void:
	var texts: Dictionary[String, String] = {}
	scripts_in(FRAME_FOLDER, texts)
	assert_gte(texts.size(), 13, "the frame's folder is read")
	for path: String in SCRIPTS:
		texts[path] = FileAccess.get_file_as_string(path)
		assert_false(texts[path].is_empty(), "%s is read" % path)
	var old := RegEx.new()
	var names: PackedStringArray = []
	for old_name: StringName in master_palette():
		if not UiColours.NAMES.has(old_name):
			names.append(String(old_name))
	old.compile('&?"(%s)"' % "|".join(names))
	for path: String in texts:
		var number: int = 0
		for line: String in texts[path].split("\n"):
			number += 1
			var code: String = line.strip_edges()
			if code.begins_with("#"):
				continue
			assert_false(code.contains("Palette"), "%s:%d names the old palette" % [path, number])
			var found: RegExMatch = old.search(code)
			var passed: String = found.get_string() if found != null else ""
			assert_eq(passed, "", "%s:%d passes an old colour" % [path, number])
	# Through a fight, a rest and a wipe, every colour shown is the UI's, a class's or an area's.
	var main: Main = _main(ROOM_LARGE)
	main.simulation.set_auto_push(false)
	assert_true(_fight(main), "a fight starts")
	for fighter: Combatant in main.simulation.expedition.battle.heroes:
		fighter.health = maxi(fighter.max_health / 5, 1)
	_tick(main)
	await _assert_ui_colours(main, "fighting")
	assert_string_contains(main.hud.place_panel.status_label.text, "Fighting")
	if _in_state(main, Expedition.State.RESTING):
		await _assert_ui_colours(main, "resting")
		assert_string_contains(main.hud.place_panel.status_label.text, "Resting")
	else:
		fail_test("the hurt party never rested")
	assert_true(_lose_next_fight(main), "the party is wiped")
	_tick(main)
	await _assert_ui_colours(main, "after a wipe")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_heros_frame_is_its_classs() -> void:
	var simulation := Simulation.new(1)
	var holder := Control.new()
	holder.theme = UiTheme.theme()
	add_child_autofree(holder)
	var seen: Dictionary[Color, bool] = {}
	for class_id: StringName in Content.hero_class_ids():
		var hero: Hero = stand_in(simulation.party, class_id, 0)
		var look: StringName = hero.def().look()
		var frame := HeroFrameView.new(hero, null)
		holder.add_child(frame)
		var own: Color = UiColours.of_class(look).colour
		seen[own] = true
		assert_eq(_colour(frame.name_label), own, "%s: the name is the class's" % class_id)
		assert_eq(_font_of(frame.name_label), UiText.font(true), "%s: in bold" % class_id)
		assert_eq(frame.health_color(), own, "%s: the bar at full health" % class_id)
		hero.health = roundi(hero.max_health() * 0.4)
		frame.snap()
		assert_false(frame.is_low(), "%s: 40%% is not low" % class_id)
		assert_eq(frame.health_color(), own, "%s: and at 40%%, still the class's" % class_id)
		assert_eq(
			_c(HeroFrameView.XP_COLOUR), _c(&"bone"), "%s: experience is the bone line" % class_id
		)
		assert_eq(frame.box_colour(), _c(&"mid"), "%s: the portrait's box" % class_id)
		assert_eq(
			frame.box_colour(true),
			_c(&"edge").lerp(own, 0.45),
			"%s: its border, the class's at 45%% over edge" % class_id
		)
		assert_eq(frame.fill_colour(), _c(&"fill"), "%s: the frame's fill" % class_id)
		assert_eq(frame.edge_colour(), _c(&"edge"), "%s: its border" % class_id)
		assert_eq(_colour(frame.level_label), _c(&"soft"), "%s: the level" % class_id)
		assert_eq(_colour(frame.health_label), _c(&"bone"), "%s: the number" % class_id)
		assert_eq(_c(HeroFrameView.NUMBER_OUTLINE), _c(&"fill"), "%s: outlined in fill" % class_id)
		# The chosen hero's frame.
		frame.marked = true
		frame.refresh(hero, 0.0)
		assert_eq(frame.edge_colour(), own, "%s: chosen, the border is the class's" % class_id)
		frame.marked = false
		# A hit flashes the face white, not the frame red.
		frame.hit()
		frame.refresh(hero, 0.0)
		assert_eq(frame.fill_colour(), _c(&"fill"), "%s: a hit leaves the fill" % class_id)
		assert_eq(
			frame.box_colour(),
			_c(&"mid").lerp(_c(&"white"), HeroFrameView.FLASH_SHARE),
			"%s: and flashes the face white" % class_id
		)
		frame.snap()
		# Low: the bar and the level blink.
		hero.health = maxi(roundi(hero.max_health() * 0.2), 1)
		frame.snap()
		assert_true(frame.is_low(), "%s: 20%% is low" % class_id)
		_blink_whole()
		frame.refresh(hero, 0.0)
		assert_eq(frame.health_color(), own, "%s: low, the bright half" % class_id)
		assert_eq(_colour(frame.level_label), _c(&"bone"), "%s: the level too" % class_id)
		_blink_dim()
		frame.refresh(hero, 0.0)
		assert_eq(
			frame.health_color(), _c(&"mid").lerp(own, DIM), "%s: low, the dim half" % class_id
		)
		assert_eq(_colour(frame.level_label), _c(&"faint"), "%s: the level dims" % class_id)
		# Down, and recovering.
		hero.health = 0
		frame.marked = true
		frame.snap()
		assert_eq(frame.level_label.text, "Down", "%s: down" % class_id)
		assert_eq(_colour(frame.level_label), _c(&"bone"), "%s: Down in bone" % class_id)
		assert_eq(_colour(frame.name_label), _c(&"faint"), "%s: the name grey" % class_id)
		assert_eq(frame.edge_colour(), _c(&"faint"), "%s: the border grey" % class_id)
		assert_eq(frame.health_color(), _c(&"faint"), "%s: the bar grey" % class_id)
		assert_eq(frame.box_colour(true), _c(&"edge"), "%s: the box's border too" % class_id)
		frame.recovering = true
		frame.recovery = 0.5
		frame.refresh(hero, 0.0)
		assert_eq(frame.level_label.text, "Recovering", "%s: recovering" % class_id)
		assert_eq(_colour(frame.level_label), _c(&"bone"), "%s: Recovering in bone" % class_id)
		assert_eq(frame.health_color(), _c(&"soft"), "%s: the bar fills in soft" % class_id)
		assert_eq(_colour(frame.name_label), _c(&"faint"), "%s: the name still grey" % class_id)
		holder.remove_child(frame)
		frame.free()
	assert_eq(seen.size(), Content.hero_class_ids().size(), "every class has a colour of its own")
	await _check_gold_level_and_draws(simulation.party.heroes[1], holder)


## A level gained and points to spend are gold; a frame redraws only as a step changes.
func _check_gold_level_and_draws(hero: Hero, holder: Control) -> void:
	var frame := HeroFrameView.new(hero, null)
	holder.add_child(frame)
	frame.step_level()
	frame.refresh(hero, 0.0)
	assert_eq(_colour(frame.level_label), _c(&"gold"), "a level just gained is gold")
	frame.snap()
	assert_eq(_colour(frame.level_label), _c(&"soft"), "then soft again")
	raise(hero, 6)
	frame.snap()
	assert_true(frame.marker.visible, "a raised hero has points to spend")
	assert_eq(_colour(frame.level_label), _c(&"gold"), "points to spend: the level is gold")
	await _frames()
	_to_step(4)
	frame.refresh(hero, 0.0)
	await _frames()
	var before: int = frame.draws
	for i: int in 6:
		frame.refresh(hero, STEP)
	await _frames()
	assert_eq(frame.draws, before, "a still frame is not drawn again within a step")
	_to_step(5)
	frame.refresh(hero, STEP)
	await _frames()
	assert_eq(frame.draws, before + 1, "the next step slides its bands: one draw")
	frame.visible = false
	await _frames()
	var hidden: int = frame.draws
	_to_step(6)
	frame.refresh(hero, STEP)
	await _frames()
	assert_eq(frame.draws, hidden, "a hidden frame is not drawn on a step")
	frame.visible = true
	await _frames()
	_to_step(7)
	hero.health = 0
	frame.snap()
	await _frames()
	var down: int = frame.draws
	_to_step(0)
	frame.refresh(hero, STEP)
	await _frames()
	assert_eq(frame.draws, down, "an empty bar has nothing to slide")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_place_panel_and_countdown() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hud: Hud = main.hud
	var panel: PlacePanel = hud.place_panel
	main.simulation.set_auto_push(true)
	_tick(main)
	assert_eq(_colour(panel.target_caption), _c(&"soft"), "the word Target")
	assert_eq(panel.area_button.get_theme_color(&"font_color"), _c(&"soft"), "the area's name")
	assert_eq(_colour(panel.stage_label), _c(&"bone"), "the stage number")
	assert_eq(_colour(panel.target_label), _c(&"bone"), "the target")
	assert_true(panel.auto_button.lit, "Auto on is a lit button")
	assert_eq(_colour(panel.safe_label), _c(&"soft"), "Safe N")
	# Walking, fighting and resting: one colour, the words say which.
	var said: Dictionary[String, bool] = {}
	assert_eq(_colour(panel.status_label), _c(&"soft"), "walking")
	said[panel.status_label.text] = true
	assert_true(_fight(main), "a fight starts")
	for fighter: Combatant in main.simulation.expedition.battle.heroes:
		fighter.health = maxi(fighter.max_health / 5, 1)
	_tick(main)
	assert_eq(_colour(panel.status_label), _c(&"soft"), "fighting")
	said[panel.status_label.text] = true
	assert_true(_in_state(main, Expedition.State.RESTING), "the hurt party rests")
	_tick(main)
	assert_eq(_colour(panel.status_label), _c(&"soft"), "resting")
	said[panel.status_label.text] = true
	assert_eq(said.size(), 3, "three states, three lines: %s" % [said.keys()])
	# Safe N steps up in gold.
	panel.step_safe()
	assert_eq(_colour(panel.safe_label), _c(&"gold"), "a new safe stage steps in gold")
	panel.run_step(HeroFrameView.STEP_SECONDS + 0.1)
	assert_eq(_colour(panel.safe_label), _c(&"soft"), "then soft again")
	# The countdown: its words, its gold tube, redrawn as the bands slide.
	var countdown: Countdown = hud.countdown
	countdown.show_road("Stable in 1:00", "then stage 2", 0.4, PlacePanel.HEIGHT)
	assert_eq(_colour(countdown.note_label), _c(&"bone"), "the countdown's note")
	assert_eq(_colour(countdown.next_label), _c(&"soft"), "what comes next")
	assert_eq(countdown.bar_colour(), _c(&"gold"), "its bar is a gold tube")
	main.ui.set_process(false)
	main.hud.set_process(false)
	_to_step(4)
	countdown.show_road("Stable in 1:00", "then stage 2", 0.4, PlacePanel.HEIGHT)
	await _frames()
	var slid: Array[int] = _hear(countdown.bar)
	for i: int in 6:
		countdown.show_road("Stable in 1:00", "then stage 2", 0.4, PlacePanel.HEIGHT)
	await _frames()
	assert_eq(slid[0], 0, "a still countdown is not drawn again within a step")
	_to_step(5)
	countdown.show_road("Stable in 1:00", "then stage 2", 0.4, PlacePanel.HEIGHT)
	await _frames()
	assert_eq(slid[0], 1, "the next step slides its bands: one draw")
	countdown.show_road("Stable", "staying on stage 1", 1.0, PlacePanel.HEIGHT)
	assert_eq(_colour(countdown.note_label), _c(&"bone"), "Stable is bone")
	var catch_up := CatchUpBar.new()
	add_child_autofree(catch_up)
	assert_eq(catch_up.bar_colour(), _c(&"gold"), "the catch-up bar is a gold tube")
	var caption: Label = catch_up.find_child("Caption", true, false)
	assert_eq(_colour(caption), _c(&"bone"), "its caption")


# --- R4 ------------------------------------------------------------------------


func test_r4_goals() -> void:
	var main: Main = _main(ROOM_LARGE)
	_gold_situation(main)
	var view: GoalsView = main.hud.goals_view
	assert_eq(_colour(view.title_label), _c(&"soft"), "the title")
	assert_eq(_colour(view.hint_label), _c(&"faint"), "the key's hint")
	_blink_whole()
	main.hud.advance(STEP)
	await _frames()
	var reach: GoalRow = view.rows[0]
	var train: GoalRow = view.rows[1]
	assert_eq(_colour(reach.sentence_label), _c(&"bone"), "a goal's sentence")
	assert_eq(_colour(reach.detail_label), _c(&"soft"), "its detail")
	assert_eq(_shade(reach.drawn_colours, &"bar"), _c(&"gold"), "a goal of reaching: a gold tube")
	assert_eq(_drawn_as(reach.drawn, &"bar"), [reach.bar_rect()], "as tall as its bar")
	assert_eq(_colour(train.detail_label), _c(&"gold"), "a price you can pay")
	assert_eq(_shade(train.drawn_colours, &"arrow"), _c(&"gold"), "the arrow of a goal to act on")
	_blink_dim()
	main.hud.advance(STEP)
	await _frames()
	assert_eq(
		_shade(train.drawn_colours, &"arrow"),
		_c(&"fill").lerp(_c(&"gold"), DIM),
		"and it blinks: the dim half"
	)
	# A row with a tube is drawn again as its bands slide a step, and not between.
	main.ui.set_process(false)
	main.hud.set_process(false)
	for i: int in 200:
		if reach.slides():
			break
		main.simulation.step()
		main.hud.advance(STEP)
	assert_true(reach.slides(), "the goal of reaching has a tube that holds something")
	_to_step(4)
	view.advance(0.0)
	await _frames()
	var slid: Array[int] = _hear(reach)
	for i: int in 6:
		view.advance(0.0)
	await _frames()
	assert_eq(slid[0], 0, "a still row is not drawn again within a step")
	_to_step(5)
	view.advance(0.0)
	await _frames()
	assert_eq(slid[0], 1, "the next step slides its bands: one draw")
	# A goal of learning, on a row of its own: the thin bone line.
	var holder := Control.new()
	holder.theme = UiTheme.theme()
	add_child_autofree(holder)
	var row := GoalRow.new()
	holder.add_child(row)
	var learn := Goals.Goal.new(
		"learn", Goals.Kind.MICROSKILL, "Rogue learns Lockpicker at level 14", 0.6, "12 / 14", ""
	)
	row.show_goal(learn, 240.0, 0.0)
	await _frames()
	assert_eq(_shade(row.drawn_colours, &"bar"), _c(&"bone"), "a goal of learning: the bone line")
	var line: Array = _drawn_as(row.drawn, &"bar")
	assert_eq(line.size(), 1, "one bar")
	if line.size() == 1:
		var drawn: Rect2 = line[0]
		assert_eq(drawn.size.y, UiBar.THIN_HEIGHT, "three pixels tall")
		assert_true(row.bar_rect().encloses(drawn), "inside the bar's place")
	# A goal met: its tick and its sentence in gold.
	learn.celebrate = 1.0
	learn.flash = 0.0
	row.show_goal(learn, 240.0, 0.0)
	await _frames()
	assert_eq(_colour(row.sentence_label), _c(&"gold"), "a goal met: the sentence is gold")
	assert_eq(_shade(row.drawn_colours, &"tick"), _c(&"gold"), "and its tick")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_purse() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hud: Hud = main.hud
	var purse: Purse = hud.purse
	hud.advance(STEP)
	assert_eq(_colour(purse.gold_label), _c(&"gold"), "gold is gold")
	assert_eq(purse.speed_button.get_theme_color(&"font_color"), _c(&"soft"), "the speed is soft")
	var id: StringName = Content.resource_ids()[0]
	main.simulation.party.set_resource(id, 7)
	hud.advance(STEP)
	assert_true(purse.labels[id].visible, "a resource held is shown")
	assert_eq(purse.labels[id].text, "0", "none counted in yet")
	assert_eq(_colour(purse.labels[id]), _c(&"faint"), "a count of none is faint")
	hud.advance(Purse.CATCH_UP_SECONDS + 0.1)
	hud.advance(STEP)
	assert_eq(purse.labels[id].text, "7", "the count catches up")
	assert_eq(_colour(purse.labels[id]), _c(&"bone"), "a resource held is bone")
	assert_eq(purse.icons[id].self_modulate, Color.WHITE, "its icon carries the colour")
	main.simulation.party.gold = 50
	hud._on_coin_collected(5)
	assert_eq(_colour(purse.gold_label), _c(&"gold_hot"), "a bump is gold's hot")
	hud.advance(Hud.GOLD_BUMP_SECONDS + 0.1)
	assert_eq(_colour(purse.gold_label), _c(&"gold"), "then gold again")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_stage_list() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hud: Hud = main.hud
	# Heroes as strong as stage 4: it is within reach, the stages far below are dangerous.
	set_party_level(main.simulation, main.simulation.expedition.level_at(4))
	_situation(main, 3, 4, 2)
	main.simulation.expedition.auto_push = false
	main.simulation.set_target_depth(4)
	_tick(main)
	var list: StageList = hud.ladder
	_blink_whole()
	hud.advance(STEP)
	await _frames()
	var caption: Label = list.find_child("Caption", true, false)
	assert_eq(_colour(caption), _c(&"soft"), "the area's name")
	# Rungs: held in bone, 2 pixels; the others faint, 1 pixel.
	var held: Array = _drawn_as(list.drawn, &"held")
	var others: Array = _drawn_as(list.drawn, &"rung")
	assert_eq(held.size(), 2, "stages 1 and 2 are held")
	assert_gt(others.size(), 5, "the rest are not")
	for rect: Rect2 in held:
		assert_eq(rect.size.y, 2.0, "a held rung is 2 pixels")
	for rect: Rect2 in others:
		assert_eq(rect.size.y, 1.0, "another is 1 pixel")
	assert_eq(_shade(list.drawn_colours, &"held"), _c(&"bone"), "a held rung is bone")
	assert_eq(_shade(list.drawn_colours, &"rung"), _c(&"faint"), "another is faint")
	assert_eq(_shade(list.drawn_colours, &"diamond"), _c(&"gold"), "the party is a gold diamond")
	assert_eq(_shade(list.drawn_colours, &"target_frame"), _c(&"gold"), "the target a gold outline")
	assert_eq(_drawn_as(list.drawn, &"target_frame").size(), 1, "one target")
	# Numbers and names by reach; a dangerous stage's tick.
	var dangerous: int = 0
	var reachable: int = 0
	var numbers: Dictionary[int, Label] = {}
	for i: int in StageList.RUNGS:
		var number: Label = list.find_child("Number%d" % i, true, false)
		var depth: int = int(number.text)
		numbers[depth] = number
		var risk: DepthLadder.Risk = list.risk(depth)
		var wanted: StringName = &"bone" if risk == DepthLadder.Risk.REACHABLE else &"soft"
		assert_eq(_colour(number), _c(wanted), "stage %d's number" % depth)
		if risk == DepthLadder.Risk.DANGEROUS:
			dangerous += 1
		if risk == DepthLadder.Risk.REACHABLE:
			reachable += 1
		var named: Label = list.find_child("Guardian%d" % i, true, false)
		if named.visible and not list.ladder.guardian_beaten(depth):
			var loud: bool = risk == DepthLadder.Risk.DANGEROUS
			assert_eq(
				_colour(named), _c(&"bone" if loud else &"soft"), "stage %d's guardian" % depth
			)
	assert_gt(dangerous, 0, "a dangerous stage is on show")
	assert_gt(reachable, 0, "and one within reach")
	assert_eq(_shade(list.drawn_colours, &"tick"), _c(&"bone"), "in bone")
	# One tick a dangerous row on show (the row scrolling in below the last has one too).
	var ticked: int = 0
	for rect: Rect2 in _drawn_as(list.drawn, &"tick"):
		var depth: int = list.depth_at(rect.get_center())
		if not numbers.has(depth):
			continue
		ticked += 1
		assert_eq(list.risk(depth), DepthLadder.Risk.DANGEROUS, "stage %d is dangerous" % depth)
		var digits: float = _ink(numbers[depth]).position.x - list.global_position.x
		assert_lt(rect.end.x, digits + 0.5, "stage %d: the tick is before its number" % depth)
		assert_gt(rect.end.x, digits - 6.0, "stage %d: and close to it" % depth)
	assert_eq(ticked, dangerous, "a tick on each dangerous stage")
	_blink_dim()
	hud.advance(STEP)
	await _frames()
	assert_eq(
		_shade(list.drawn_colours, &"tick"), _c(&"fill").lerp(_c(&"bone"), DIM), "and it blinks"
	)
	assert_eq(_shade(list.drawn_colours, &"diamond"), _c(&"gold"), "the diamond does not")


# --- R7 ------------------------------------------------------------------------


func test_r7_the_boss_bar() -> void:
	var main: Main = _main(ROOM_LARGE)
	assert_true(_guardian_fight(main), "a guardian fight")
	var bar: BossBarView = main.hud.boss_bar
	var here: StringName = main.simulation.expedition.place
	assert_eq(_colour(bar.name_label), _c(&"bone"), "the guardian's name")
	assert_eq(_colour(bar.health_label), _c(&"bone"), "its number")
	bar.catch_up()
	assert_eq(bar.bar_colour(), UiColours.of_area(here).colour, "its bar is its area's light")
	for area_id: StringName in Content.area_ids():
		var light: Color = BossBarView.light(area_id)
		assert_ne(light, Deepglow.MISSING, "%s has a light" % area_id)
		assert_eq(light, UiColours.of_area(area_id).colour, "%s: the area's" % area_id)
	assert_eq(BossBarView.light(&"ember_deep"), Color("#aef2ff"), "Ember Deep's pale")
	# A hit flashes it white.
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	_emit(main, SimEvent.Kind.HIT, 0, guardian.id, 1)
	assert_true(bar.is_flashing(), "a hit flashes the bar")
	assert_eq(bar.bar_colour(), _c(&"white"), "white")
	bar.advance(BossBarView.FLASH_SECONDS + 0.01)
	assert_eq(bar.bar_colour(), UiColours.of_area(here).colour, "then its light again")
	# Drawn again only as its bands slide. The test moves the bars' clock itself: the layer's
	# own frames would step it under a slow run.
	main.ui.set_process(false)
	main.hud.set_process(false)
	bar.catch_up()
	_to_step(4)
	bar.advance(0.0)
	await _frames()
	var before: int = bar.draws
	for i: int in 6:
		bar.advance(0.0)
	await _frames()
	assert_eq(bar.draws, before, "a still bar is not drawn again within a step")
	_to_step(5)
	bar.advance(0.0)
	await _frames()
	assert_eq(bar.draws, before + 1, "the next step: one draw")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_rest_of_the_frame() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hud: Hud = main.hud
	# The ticker: bone, a hero's name in its class's colour.
	var hero: Hero = main.simulation.party.heroes[0]
	var who: String = hero.def().display_name
	hud.journal.announce("%s learned Lockpicker" % who)
	hud.advance(STEP)
	var ticker: Ticker = hud.ticker
	assert_true(ticker.visible, "the ticker shows the line")
	assert_eq(_colour(ticker.label), _c(&"bone"), "the ticker's text")
	assert_true(ticker.name_label.visible, "the hero's name is picked out")
	assert_eq(ticker.name_label.text, who, "the name")
	assert_eq(
		_colour(ticker.name_label), UiColours.of_class(hero.def().look()).colour, "in its colour"
	)
	assert_eq(
		_ink(ticker.name_label).position, _ink(ticker.label).position, "over the name in the line"
	)
	hud.journal.announce("Target set to Mossy Hollow 9")
	hud.advance(STEP)
	assert_false(ticker.name_label.visible, "a line with no hero has none")
	hud.advance(Journal.TICKER_SECONDS + Journal.FADE_STEP * 1.5)
	assert_eq(_colour(ticker.label), _c(&"soft"), "it fades through soft")
	# The note after a defeat.
	assert_true(_lose_next_fight(main), "the party is wiped")
	_tick(main)
	var note: DefeatNoteView = hud.defeat_note.panel
	assert_true(note.visible, "the note shows")
	for label: Label in note.labels:
		if label.visible:
			assert_eq(_colour(label), _c(&"bone"), "the note's %s" % label.name)
	assert_eq(DefeatNote.FADE_COLOURS, [&"bone", &"soft", &"faint"] as Array[StringName])
	# A milestone's banner and burst.
	var moment: UiMoment = main.ui.moment
	assert_eq(_colour(moment.banner_headline), _c(&"gold"), "a banner's headline is gold")
	assert_eq(_colour(moment.banner_line), _c(&"bone"), "its line")
	var box: StyleBoxFlat = moment.banner.get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(box.bg_color, _c(&"fill"), "the banner's fill")
	assert_eq(box.border_color, _c(&"gold"), "its border: a gain")
	var picture: StyleBoxFlat = moment.banner_picture_frame.get_theme_stylebox(&"panel")
	assert_eq(picture.border_color, _c(&"edge"), "the picture's frame")
	assert_eq(UiMoment.spark_colour(0.0), &"gold_hot", "a burst's sparks start hot")
	assert_eq(UiMoment.spark_colour(UiMoment.BURST_SECONDS * 0.5), &"gold", "then gold")
	assert_eq(UiMoment.spark_colour(UiMoment.BURST_SECONDS * 0.9), &"gold_dim", "then dim")
	# A beaten guardian's tick on the map, and the speech bubble.
	assert_eq(MonsterThumb.tick_colour(), _c(&"gold"), "a beaten guardian's tick")
	assert_eq(SpeechBubble.fill_colour(), _c(&"fill"), "a speech bubble's fill")
	assert_eq(SpeechBubble.edge_colour(), _c(&"edge"), "its border")
	assert_eq(SpeechBubble.text_colour(), _c(&"bone"), "its text")
	# Area news' stages take the risk's colours: none a state colour.
	for risk: DepthLadder.Risk in DepthLadder.RISK_COLOURS:
		var named: StringName = DepthLadder.RISK_COLOURS[risk]
		assert_true(UiColours.NAMES.has(named), "a stage's colour is the UI's: %s" % named)
