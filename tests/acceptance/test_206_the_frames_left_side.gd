extends "res://tests/acceptance/frame_062_test_base.gd"
## Acceptance tests for specs/206-the-frames-left-side/spec.md: the place plate with the
## countdown as its foot, and the goals as rows on one plate, in both rooms.

## Frames an idle screen is watched for: two seconds at 60 a second.
const WATCHED_FRAMES: int = 120
## Real seconds the screen is left to settle before it is watched.
const SETTLE_SECONDS: float = 0.6
## A status far too long for the plate.
const LONG_STATUS: String = "Fighting the Clay Colossus beside a great many other things at once"

# --- Helpers -------------------------------------------------------------------


## The colour [param colours] holds for [param kind], magenta for none.
func _shade(colours: Dictionary[StringName, Color], kind: StringName) -> Color:
	var found: Color = colours.get(kind, Color.MAGENTA)
	return found


## The rectangles [param drawn] holds for [param kind].
func _drawn_as(drawn: Dictionary[StringName, Array], kind: StringName) -> Array:
	var found: Array = drawn.get(kind, [])
	return found


## The place plate's rectangle, in the frame's pixels.
func _plate(hud: Hud) -> Rect2:
	return Rect2(hud.place_panel.position, hud.place_panel.size)


## Counts the draws of [param control] from now on, in the one place of the array returned.
func _draws_of(control: Control) -> Array[int]:
	var count: Array[int] = [0]
	control.draw.connect(func() -> void: count[0] += 1)
	return count


## True while [param rect] lies within the first row of a plate whose top is [param top].
func _on_first_row(rect: Rect2, top: float) -> bool:
	return (
		rect.position.y >= top + PlacePanel.ROW_Y
		and rect.end.y <= top + PlacePanel.ROW_Y + PlacePanel.ROW_HEIGHT
	)


## Each goal's row's top, by the goal's key.
func _tops(main: Main) -> Dictionary[String, float]:
	var tops: Dictionary[String, float] = {}
	for i: int in main.hud.goals.count():
		tops[main.hud.goals.goal_at(i).key] = main.hud.goals_view.rows[i].position.y
	return tops


## Puts the party on [param depth] with [param stable] safe, the target there, Auto as
## [param push] says, and gives the HUD a frame.
func _road(main: Main, depth: int, stable: int, push: bool) -> void:
	var e: Expedition = main.simulation.expedition
	e.stable_seconds = 600.0
	e.depth = depth
	e.deepest_depth = maxi(e.deepest_depth, depth)
	e.target_depth = depth
	e.last_stable_depth = stable
	main.simulation.set_auto_push(push)
	main.simulation.step()
	main.hud.advance(STEP)


## Checks the countdown's note as it stands on [param main]'s place plate.
func _assert_note(main: Main, note: String, what: String) -> void:
	var hud: Hud = main.hud
	var countdown: Countdown = hud.countdown
	var plate: Rect2 = hud.place_panel.get_global_rect()
	var rect: Rect2 = countdown.get_global_rect()
	assert_eq(countdown.note_label.text, note, "%s: the note" % what)
	assert_true(countdown.visible, "%s: shown" % what)
	assert_almost_eq(rect.end.x, plate.end.x - PlacePanel.PAD, 0.01, "%s: right-aligned" % what)
	assert_eq(rect.position.y, plate.position.y + PlacePanel.LINE_Y, "%s: second row" % what)
	assert_eq(_colour(countdown.note_label), UiColours.colour(&"soft"), "%s: soft" % what)
	var counting: bool = note.contains(" in ")
	assert_eq(countdown.time_label.visible, counting, "%s: a time only while counting" % what)
	assert_eq(countdown.bar.visible, counting, "%s: a line only while counting" % what)
	if counting:
		var time: String = note.substr(note.rfind(" ") + 1)
		assert_eq(countdown.time_label.text, time, "%s: the time" % what)
		assert_eq(
			_colour(countdown.time_label), UiColours.colour(&"bone"), "%s: the time in bone" % what
		)
		var words: int = note.length() - time.length()
		assert_eq(countdown.note_label.visible_characters, words, "%s: then the words" % what)
		var time_at: Rect2 = countdown.time_label.get_global_rect()
		assert_almost_eq(
			time_at.position.x,
			rect.position.x + UiText.width(note.substr(0, words)),
			0.01,
			"%s: the time after the words" % what
		)
		var line: Rect2 = countdown.bar.get_global_rect()
		var inside := Rect2(
			plate.position.x + 1.0, plate.end.y - 1.0 - Countdown.LINE, plate.size.x - 2.0, 2.0
		)
		assert_eq(line, inside, "%s: the line along the plate's foot" % what)
	else:
		assert_eq(countdown.note_label.visible_characters, -1, "%s: all soft" % what)
	# The place plate keeps the note's room clear of the status.
	var status: Rect2 = hud.place_panel.status_label.get_global_rect()
	var status_end: float = status.position.x + FrameInk.of(hud.place_panel.status_label.text)
	assert_lt(status_end, rect.position.x, "%s: clear of the status" % what)


# --- R1 ------------------------------------------------------------------------


func test_r1_one_margin() -> void:
	assert_eq(HudFrame.FRAME_TOP, 6.0, "the top margin")
	assert_eq(HudFrame.FRAME_EDGE, 6.0, "the side margin")
	assert_eq(HudFrame.FRAME_GAP, 6.0, "the gap")
	assert_eq(PlacePanel.HEIGHT, 36.0, "the place plate's height")
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		hud.advance(STEP)
		var what: String = "%s" % room
		var place: Rect2 = hud.place_panel.get_global_rect()
		assert_eq(place.position, Vector2(6, 6), "%s: the place plate at the corner" % what)
		assert_eq(place.size.y, 36.0, "%s: its height" % what)
		var purse: Rect2 = hud.purse.get_global_rect()
		assert_eq(purse.position.y, 6.0, "%s: the purse from the top" % what)
		assert_eq(purse.end.x, room.x - 6.0, "%s: the purse from the right" % what)
		var goals: Rect2 = hud.goals_view.get_global_rect()
		assert_eq(goals.position, Vector2(6, 6 + 36 + 6), "%s: the goals under the place" % what)
		var ladder: Rect2 = hud.ladder.get_global_rect()
		assert_eq(ladder.position.y, 36.0, "%s: the stage list under the purse" % what)
		assert_eq(ladder.end.x, room.x - 6.0, "%s: the stage list from the right" % what)
		for frame: HeroFrameView in hud.frames:
			var at: Rect2 = frame.get_global_rect()
			assert_eq(at.end.y, room.y - 6.0, "%s: %s from the bottom" % [what, frame.name])
		assert_eq(UiMoment.BANNER_TOP, 48.0, "%s: a banner's top follows" % what)
		var band: float = HudFrame.TOP_BAND * room.y / HudFrame.SCREEN.y
		assert_lte(place.end.y, band, "%s: the top row inside the band" % what)
		assert_lte(purse.end.y, band, "%s: the purse too" % what)
		main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_place_plate_has_two_rows() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var panel: PlacePanel = hud.place_panel
		var what: String = "%s" % room
		main.simulation.set_auto_push(true)
		main.simulation.step()
		hud.advance(STEP)
		await _frames()
		assert_eq(panel.theme_type_variation, UiTheme.FRAME, "%s: one frame plate" % what)
		var top: float = panel.get_global_rect().position.y
		# The stage, at the left, across both rows.
		var stage: Rect2 = panel.stage_label.get_global_rect()
		var air: float = (UiText.ASCENT - UiText.CAP_HEIGHT) * PlacePanel.STAGE_SCALE
		var caps_top: float = stage.position.y + air
		var caps_end: float = caps_top + UiText.CAP_HEIGHT * PlacePanel.STAGE_SCALE
		assert_lt(caps_top, top + PlacePanel.LINE_Y, "%s: the stage on the first row" % what)
		assert_gt(caps_end, top + PlacePanel.LINE_Y + 2.0, "%s: and on the second" % what)
		assert_eq(
			_colour(panel.stage_label), UiColours.colour(&"bone"), "%s: the stage in bone" % what
		)
		assert_eq(panel.stage_label.get_theme_font(&"font"), UiText.font(true), "%s: bold" % what)
		assert_eq(
			panel.stage_label.get_theme_font_size(&"font_size"),
			UiText.SIZE * 2,
			"%s: at twice the size" % what
		)
		# The first row, in order.
		var order: Array[Control] = [
			panel.area_button,
			panel.safe_label,
			panel.minus_button,
			panel.target_label,
			panel.plus_button,
		]
		var x: float = stage.position.x
		for part: Control in order:
			var rect: Rect2 = part.get_global_rect()
			if part is Label:
				rect.size.y = UiText.LINE_HEIGHT
			assert_gt(rect.position.x, x, "%s: %s after the one before" % [what, part.name])
			assert_true(_on_first_row(rect, top), "%s: %s on the first row" % [what, part.name])
			x = rect.position.x
		var rule: Rect2 = panel.rule_drawn
		assert_eq(rule.size, Vector2(1, 14), "%s: a one-pixel line 14 tall" % what)
		assert_eq(panel.rule_colour, UiColours.colour(&"edge"), "%s: in edge" % what)
		var plus: Rect2 = panel.plus_button.get_rect()
		var auto: Rect2 = panel.auto_button.get_rect()
		assert_gt(rule.position.x, plus.end.x - 1.0, "%s: the line after +" % what)
		assert_lt(rule.end.x, auto.position.x + 1.0, "%s: and before Auto" % what)
		assert_true(_on_first_row(panel.auto_button.get_global_rect(), top), "%s: Auto" % what)
		assert_almost_eq(
			auto.end.x - PlacePanel.BUTTON_X,
			panel.size.x - PlacePanel.PAD,
			0.01,
			"%s: Auto at the row's right end" % what
		)
		# Colours and weights.
		assert_eq(
			panel.area_button.text_drawn,
			UiColours.colour(&"soft"),
			"%s: the area's name soft" % what
		)
		assert_eq(_colour(panel.safe_label), UiColours.colour(&"faint"), "%s: Safe N faint" % what)
		assert_eq(
			_colour(panel.target_label), UiColours.colour(&"bone"), "%s: the target bone" % what
		)
		assert_eq(panel.target_label.get_theme_font(&"font"), UiText.font(true), "%s: bold" % what)
		assert_eq(panel.auto_button.text, "Auto on", "%s: Auto on" % what)
		assert_true(panel.auto_button.lit, "%s: chosen" % what)
		for label: Label in _shown_labels(panel):
			assert_ne(label.text, "Target", "%s: no Target word" % what)
		for tip: String in [PlacePanel.MINUS_TIP, PlacePanel.PLUS_TIP]:
			assert_string_contains(tip, "target", "%s: the word in the tooltips" % what)
		for button: UiButton in [
			panel.area_button, panel.minus_button, panel.plus_button, panel.auto_button
		]:
			assert_true(button.quiet, "%s: %s is quiet" % [what, button.name])
			assert_eq(button.border_drawn.a, 0.0, "%s: %s has no border" % [what, button.name])
			assert_eq(button.plate_drawn.a, 0.0, "%s: %s nor a plate" % [what, button.name])
		main.simulation.set_auto_push(false)
		main.simulation.step()
		hud.advance(STEP)
		assert_eq(panel.auto_button.text, "Auto off", "%s: Auto off" % what)
		assert_false(panel.auto_button.lit, "%s: not chosen" % what)
		main.ui.windows.open_window(AreaMapWindow.ID)
		hud.advance(STEP)
		await _frames()
		assert_true(panel.area_button.lit, "%s: the area chosen while the map is open" % what)
		assert_eq(panel.area_button.text_drawn, UiColours.colour(&"bone"), "%s: in bone" % what)
		# The second row: the status from the left, plain bone.
		var status: Rect2 = panel.status_label.get_global_rect()
		assert_eq(status.position.y, top + PlacePanel.LINE_Y, "%s: the status's row" % what)
		var area_words: float = panel.area_button.get_global_rect().position.x
		assert_eq(status.position.x, area_words + PlacePanel.BUTTON_X, "%s: from the left" % what)
		assert_eq(
			_colour(panel.status_label), UiColours.colour(&"bone"), "%s: the status bone" % what
		)
		assert_eq(panel.status_label.get_theme_font(&"font"), UiText.font(), "%s: plain" % what)
		assert_eq(panel.status_label.text, hud.status_text(), "%s: whole when it fits" % what)
		# A new area: the mark after the area's name, Safe N moved along past it. A long safe stage
		# makes the first row the wider, so the mark widens the plate.
		main.simulation.expedition.last_stable_depth = 1_000_000_000
		hud.advance(STEP)
		var safe_was: float = panel.safe_label.position.x
		var width_was: float = panel.size.x
		hud.area_map.news.unseen = 1
		hud.area_map.close()
		hud.advance(STEP)
		assert_gt(panel.size.x, width_was, "%s: the mark widens the plate" % what)
		assert_true(panel.area_mark.visible, "%s: a new area is marked" % what)
		var name_end: float = (
			panel.area_button.position.x + PlacePanel.BUTTON_X + FrameInk.of(panel.area_button.text)
		)
		var mark: Rect2 = panel.area_mark.get_rect()
		assert_gte(mark.position.x, name_end, "%s: the mark after the name" % what)
		assert_true(_on_first_row(panel.area_mark.get_global_rect(), top), "%s: on its row" % what)
		assert_gt(panel.safe_label.position.x, safe_was, "%s: Safe N moved along" % what)
		assert_gte(panel.safe_label.position.x, mark.end.x, "%s: past the mark" % what)
		# The note and its line follow the plate's new edge in the same frame.
		var plate: Rect2 = panel.get_global_rect()
		var road: Rect2 = hud.countdown.get_global_rect()
		assert_almost_eq(road.end.x, plate.end.x - PlacePanel.PAD, 0.01, "%s: the note" % what)
		var line: Rect2 = hud.countdown.bar.get_global_rect()
		if hud.countdown.bar.visible:
			assert_eq(line.end.x, plate.end.x - 1.0, "%s: the line to the plate's edge" % what)
		hud.area_map.news.unseen = 0
		hud.advance(STEP)
		assert_lt(panel.size.x, PlacePanel.MAX_WIDTH, "%s: as wide as it needs" % what)
		# A status too long: the plate stops at its cap and the status ends in "...".
		var note: String = "Further in 12:00"
		panel.show_place(
			"Mossy Hollow", 9, &"bone", 0.0, 8, 9, true, LONG_STATUS, &"bone", Countdown.ink(note)
		)
		hud.countdown.show_road(note, "then stage 10", 0.5, _plate(hud))
		assert_eq(panel.size.x, PlacePanel.MAX_WIDTH, "%s: never wider than 330" % what)
		assert_string_ends_with(panel.status_label.text, "...", "%s: the status cut" % what)
		var cut: String = panel.status_label.text.trim_suffix("...")
		assert_true(LONG_STATUS.begins_with(cut), "%s: from its start" % what)
		var status_end: float = panel.status_label.position.x + FrameInk.of(panel.status_label.text)
		var note_at: float = hud.countdown.position.x - panel.position.x
		assert_lt(status_end, note_at, "%s: clear of the note" % what)
		main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_the_countdown_is_the_plates_foot() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var countdown: Countdown = hud.countdown
		var what: String = "%s" % room
		assert_eq(countdown.get_theme_stylebox(&"panel").get_class(), "StyleBoxEmpty", "no plate")
		var e: Expedition = main.simulation.expedition
		# Stable in, then stage N.
		_road(main, 2, 1, true)
		assert_string_starts_with(countdown.note_label.text, "Stable in ", what)
		_assert_note(main, countdown.note_label.text, "%s, stable in" % what)
		var tip: String = hud.frame_tip.text_for(countdown)
		assert_string_ends_with(tip, " Then stage 3.", "%s: what comes next is in the tip" % what)
		# Stable, staying.
		_road(main, 2, 2, false)
		_assert_note(main, "Stable", "%s, stable" % what)
		assert_string_ends_with(
			hud.frame_tip.text_for(countdown), " Staying on stage 2.", "%s: staying" % what
		)
		# Further in.
		_road(main, 2, 2, true)
		assert_string_starts_with(countdown.note_label.text, "Further in ", what)
		_assert_note(main, countdown.note_label.text, "%s, further in" % what)
		# Holding.
		main.simulation.set_guardian_order(Expedition.GuardianOrder.HOLD)
		before_guardian(main.simulation, Expedition.GUARDIAN_EVERY)
		main.simulation.step()
		hud.advance(STEP)
		assert_true(e.is_holding(), "%s: the party holds" % what)
		_assert_note(main, "Holding", "%s, holding" % what)
		assert_string_ends_with(
			hud.frame_tip.text_for(countdown), " Orders (O) to go in.", "%s: holding" % what
		)
		# What comes next is said nowhere on screen.
		for label: Label in _shown_labels(hud.screen_frame):
			assert_false(label.text.begins_with("then stage"), "%s: no next on screen" % what)
			assert_false(label.text.begins_with("staying on"), "%s: no next on screen" % what)
			assert_false(label.text.ends_with("to go in"), "%s: no next on screen" % what)
		# The line's fill at 0, 0.5 and 1.
		var plate: Rect2 = _plate(hud)
		var inner: float = plate.size.x - 2.0
		UiBar.recording = true
		var track := Rect2(0, 0, inner, 2)
		for filled: float in [0.0, 0.5, 1.0]:
			countdown.show_road("Stable in 1:00", "then stage 2", filled, plate)
			UiBar.painted.clear()
			UiBar.painted_colours.clear()
			countdown.bar.queue_redraw()
			await _frames()
			var pixels: int = int(roundf(inner * filled))
			assert_eq(countdown.filled_pixels(), pixels, "%s: %s filled" % [what, filled])
			var at: int = UiBar.painted.find(track)
			assert_gte(at, 0, "%s: the track" % what)
			if at < 0:
				continue
			assert_eq(UiBar.painted_colours[at], UiColours.colour(&"mid"), "%s: mid" % what)
			var fill := Rect2(0, 0, pixels, 2)
			var next: int = at + 1
			var fills: bool = (
				next < UiBar.painted.size()
				and UiBar.painted[next] == fill
				and UiBar.painted_colours[next] == UiColours.colour(&"gold")
			)
			assert_eq(fills, pixels > 0, "%s: %s of it in gold" % [what, filled])
		UiBar.recording = false
		# Drawn again only on a whole pixel.
		countdown.show_road("Stable in 1:00", "then stage 2", 0.5, plate)
		await _frames()
		var heard: Array[int] = _draws_of(countdown.bar)
		countdown.show_road("Stable in 1:00", "then stage 2", 0.5 + 0.1 / inner, plate)
		await _frames()
		assert_eq(heard[0], 0, "%s: less than a pixel draws nothing" % what)
		countdown.show_road("Stable in 1:00", "then stage 2", 0.5 + 2.0 / inner, plate)
		await _frames()
		assert_eq(heard[0], 1, "%s: a pixel more draws once" % what)
		# A second passes at the same fill: the words change, the line is not drawn.
		countdown.show_road("Stable in 0:59", "then stage 2", 0.5 + 2.0 / inner, plate)
		await _frames()
		assert_eq(heard[0], 1, "%s: a new second at the same fill draws no line" % what)
		main.free()
		# On a journey: no note, no line, and the plate keeps the note's room.
		main = _main(room)
		hud = main.hud
		countdown = hud.countdown
		hud.advance(STEP)
		var sim: Simulation = main.simulation
		sim.expedition.travel.open[&"claypits"] = true
		sim.set_destination(&"claypits", 1)
		_tick(main)
		_tick(main)
		assert_true(sim.expedition.state == Expedition.State.JOURNEYING, "%s: a journey" % what)
		assert_false(countdown.visible, "%s: no note while journeying" % what)
		assert_true(hud.place_panel.visible, "%s: the plate stays" % what)
		var panel: PlacePanel = hud.place_panel
		var status_end: float = panel.status_label.position.x + FrameInk.of(panel.status_label.text)
		assert_gte(
			panel.size.x - PlacePanel.PAD - PlacePanel.GAP - Countdown.room(),
			status_end,
			"%s: the note's room kept" % what
		)
		assert_gte(Countdown.room(), Countdown.ink("Further in 99:59"), "%s: the widest" % what)
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_the_goals_are_rows_on_one_plate() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var view: GoalsView = hud.goals_view
		var what: String = "%s" % room
		_gold_situation(main)
		to_blink_whole()
		hud.advance(STEP)
		await _frames()
		assert_eq(view.theme_type_variation, UiTheme.FRAME, "%s: one frame plate" % what)
		var place: Rect2 = hud.place_panel.get_global_rect()
		assert_eq(view.get_global_rect().position.x, place.position.x, "%s: lined up" % what)
		assert_eq(view.size.x, place.size.x, "%s: as wide as the place plate" % what)
		for label: Label in _shown_labels(view):
			assert_true(view.rows.has(label.get_parent()), "%s: no title: %s" % [what, label.text])
		var reach: GoalRow = view.rows[0]
		var train: GoalRow = view.rows[1]
		assert_eq(reach.sentence_label.text, "Reach Mossy Hollow 2", what)
		assert_eq(train.sentence_label.text, "Train a hero", what)
		var shown: Array[GoalRow] = []
		for row: GoalRow in view.rows:
			if row.visible:
				shown.append(row)
		for row: GoalRow in shown:
			var said: String = "%s: %s" % [what, row.sentence_label.text]
			assert_eq(row.position.x, GoalsView.PAD, "%s: across the plate" % said)
			assert_eq(row.size.x, view.size.x - 2.0, "%s: its inner width" % said)
			assert_true(row.get_theme_stylebox(&"normal") is StyleBoxEmpty, "%s: no border" % said)
			assert_true(row.get_theme_stylebox(&"hover") is StyleBoxEmpty, "%s: none" % said)
			assert_eq(_drawn_as(row.drawn, &"glyph"), [GoalRow.GLYPH], "%s: its goal glyph" % said)
			assert_eq(GoalRow.GLYPH.size, Vector2(7, 8), "%s: seven pixels and shadow" % said)
			assert_eq(
				_shade(row.drawn_colours, &"glyph"), UiColours.colour(&"soft"), "%s: soft" % said
			)
			assert_eq(_colour(row.sentence_label), UiColours.colour(&"bone"), "%s: bone" % said)
			assert_eq(row.sentence_label.get_theme_font(&"font"), UiText.font(), "%s" % said)
			var right: float = row.size.x - GoalRow.PAD
			if row.blinks():
				right = row.size.x - GoalRow.ARROW_ROOM
			var detail: Rect2 = row.detail_label.get_rect()
			var ink: float = FrameInk.of(row.detail_label.text)
			assert_almost_eq(detail.position.x + ink, right, 0.01, "%s: detail right" % said)
		# Every row's foot is a hairline in edge, the row's whole width: its track.
		for row: GoalRow in shown:
			var said: String = "%s: %s" % [what, row.sentence_label.text]
			var track: Rect2 = row.track_rect()
			assert_eq(_drawn_as(row.drawn, &"track"), [track], "%s: its track drawn" % said)
			assert_eq(track, Rect2(0, row.size.y - 1.0, row.size.x, 1.0), "%s: its foot" % said)
			assert_eq(
				_shade(row.drawn_colours, &"track"), UiColours.colour(&"edge"), "%s: edge" % said
			)
			var sentence_end: float = row.sentence_label.position.y + UiText.LINE_HEIGHT
			assert_gte(track.position.y, sentence_end, "%s: under the sentence" % said)
		var last: GoalRow = shown[shown.size() - 1]
		assert_eq(
			last.position.y + last.size.y + 1.0,
			view.size.y - GoalsView.PAD,
			"%s: the last track a pixel above the plate's border" % what
		)
		# A goal with progress fills its track in soft, 1 pixel tall, from the row's left.
		var line: Rect2 = reach.bar_rect()
		assert_eq(line, reach.track_rect(), "%s: the line is the track" % what)
		assert_eq(line.size.y, 1.0, "%s: 1 pixel tall" % what)
		assert_eq(_shade(reach.drawn_colours, &"bar"), UiColours.colour(&"soft"), "%s: soft" % what)
		var filled: Rect2 = reach.fill_rect()
		var pixels: int = GoalRow.filled_of(hud.goals.goal_at(0), line.size.x)
		assert_eq(filled, Rect2(0, line.position.y, pixels, 1), "%s: its share filled" % what)
		assert_eq(
			_colour(reach.detail_label), UiColours.colour(&"soft"), "%s: its detail soft" % what
		)
		# A goal to act on: no line, a gold price and a gold > that blinks.
		assert_false(train.bar_rect().has_area(), "%s: no line to act on" % what)
		assert_eq(_colour(train.detail_label), UiColours.colour(&"gold"), "%s: a gold price" % what)
		assert_eq(
			_shade(train.drawn_colours, &"arrow"), UiColours.colour(&"gold"), "%s: a gold >" % what
		)
		assert_true(train.blinks(), "%s: which blinks" % what)
		# Rows stand one under the other, each track parting it from the next.
		for i: int in range(1, shown.size()):
			var above: GoalRow = shown[i - 1]
			assert_eq(shown[i].position.y, above.position.y + above.size.y, "%s: next" % what)
		# Each row's tooltip ends with the key that hides the goals; the plate has none of its own.
		var key: String = GoalsView.TIP % KeyBook.label(&"goals")
		for i: int in shown.size():
			assert_string_ends_with(view.tip(i), " " + key, "%s: row %d's tip" % [what, i])
		assert_eq(hud.frame_tip.text_for(view), "", "%s: no tip behind the rows" % what)
		# The row under the mouse is mid.
		mouse_move(main.ui.ui_to_world(train.get_global_rect().get_center()))
		await _frames()
		assert_true(train.is_highlighted(), "%s: under the mouse" % what)
		assert_eq(_shade(train.drawn_colours, &"plate"), UiColours.colour(&"mid"), "%s: mid" % what)
		assert_false(reach.drawn.has(&"plate"), "%s: the others not" % what)
		mouse_move(NOWHERE_WORLD)
		await _frames()
		assert_false(train.drawn.has(&"plate"), "%s: and back" % what)
		# A goal met: the flash, then its tick and sentence in gold.
		var e: Expedition = main.simulation.expedition
		e.depth = 2
		e.deepest_depth = 2
		hud.advance(STEP)
		await _frames()
		assert_eq(
			_shade(reach.drawn_colours, &"flash"),
			UiColours.colour(&"gold"),
			"%s: a gold border" % what
		)
		hud.advance(Goals.FLASH_SECONDS)
		await _frames()
		assert_false(reach.drawn.has(&"flash"), "%s: for half a second" % what)
		assert_eq(
			_shade(reach.drawn_colours, &"tick"),
			UiColours.colour(&"gold"),
			"%s: its tick gold" % what
		)
		assert_eq(
			_colour(reach.sentence_label), UiColours.colour(&"gold"), "%s: its sentence gold" % what
		)
		main.free()
		# Refreshes with nothing moved draw nothing; a line is drawn again on a whole pixel.
		main = _main(room)
		hud = main.hud
		view = hud.goals_view
		to_blink_whole()
		hud.advance(STEP)
		view.catch_up()
		view.advance(0.0)
		await _frames()
		var heard: Dictionary[String, Array] = {"plate": _draws_of(view)}
		for row: GoalRow in view.rows:
			heard[String(row.name)] = _draws_of(row)
		var first: Array[int] = _draws_of(view.rows[0])
		for i: int in 5:
			hud.goals.refreshed.emit()
		await _frames()
		for named: String in heard:
			var count: int = heard[named][0]
			assert_eq(count, 0, "%s: %s not drawn on a refresh" % [what, named])
		var counting: Goals.Goal = hud.goals.goal_at(0)
		assert_eq(counting.kind, Goals.Kind.DEPTH, "%s: the depth goal first" % what)
		var width: float = view.rows[0].track_rect().size.x
		counting.progress = 0.5
		hud.goals.progressed.emit(0)
		await _frames()
		first[0] = 0
		var at: int = GoalRow.filled_of(counting, width)
		counting.progress = (at + 0.2) / width
		hud.goals.progressed.emit(0)
		await _frames()
		assert_eq(first[0], 0, "%s: less than a pixel draws nothing" % what)
		counting.progress = (at + 2.0) / width
		hud.goals.progressed.emit(0)
		await _frames()
		assert_eq(first[0], 1, "%s: a pixel more draws once" % what)
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_rows_move() -> void:
	assert_eq(GoalsView.MOVE_SECONDS, 0.15, "the time a row takes")
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var view: GoalsView = hud.goals_view
		var what: String = "%s" % room
		_gold_situation(main)
		var e: Expedition = main.simulation.expedition
		e.depth = 2
		e.deepest_depth = 2
		hud.advance(STEP)
		view.catch_up()
		view.advance(0.0)  # the frame after: a change is no longer a stall's
		var met: String = hud.goals.goal_at(0).key
		var before: Dictionary[String, float] = _tops(main)
		var height: float = view.size.y
		# The goal met goes: the rows under it move up.
		hud.goals.advance(Goals.CELEBRATE_SECONDS)
		assert_false(_tops(main).has(met), "%s: the goal met is gone" % what)
		var moving: Array[int] = []
		var from: Dictionary[int, float] = {}
		for i: int in hud.goals.count():
			var key: String = hud.goals.goal_at(i).key
			if before.has(key):
				moving.append(i)
				from[i] = before[key]
				assert_eq(
					view.rows[i].position.y, before[key], "%s: %s starts where it was" % [what, key]
				)
		assert_gt(moving.size(), 0, "%s: a row stays and moves" % what)
		var half: Dictionary[int, float] = {}
		view.advance(GoalsView.MOVE_SECONDS / 2.0)
		for i: int in moving:
			half[i] = view.rows[i].position.y
		var half_height: float = view.size.y
		view.advance(GoalsView.MOVE_SECONDS / 2.0)
		var y: float = GoalsView.PAD
		for i: int in hud.goals.count():
			var row: GoalRow = view.rows[i]
			assert_eq(row.position.y, y, "%s: row %d at its place after 0.15 s" % [what, i])
			y += row.size.y
		for i: int in moving:
			var to: float = view.rows[i].position.y
			if from[i] == to:
				continue
			assert_true(
				half[i] < maxf(from[i], to) and half[i] > minf(from[i], to),
				"%s: row %d half way at 0.075 s: %s from %s to %s" % [what, i, half[i], from[i], to]
			)
		if view.size.y != height:
			assert_true(
				half_height < maxf(height, view.size.y) and half_height > minf(height, view.size.y),
				"%s: the plate's height eases with them" % what
			)
		# After a stall the rows are at their places at once.
		var stood: Dictionary[String, float] = _tops(main)
		e.depth = 3
		e.deepest_depth = 3
		view.catch_up()
		hud.goals.advance(STEP)
		hud.goals.advance(Goals.CELEBRATE_SECONDS)
		view.catch_up()
		y = GoalsView.PAD
		for i: int in hud.goals.count():
			var row: GoalRow = view.rows[i]
			assert_eq(row.position.y, y, "%s: row %d at once after a stall" % [what, i])
			y += row.size.y
		assert_eq(view.size.y, y + GoalsView.FOOT + GoalsView.PAD, "%s: the plate too" % what)
		assert_ne(stood, {}, "%s: rows stood before" % what)
		main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_idle_draws_nothing() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		_gold_situation(main)
		hud.set_process(true)  # every frame as in play; only the simulation stands still
		await get_tree().create_timer(SETTLE_SECONDS).timeout
		# The count starts at a half's start, a frame after the drawers have seen it there.
		to_blink_whole()
		await _frames()
		var what: String = "%s" % room
		var watched: Dictionary[String, Control] = {
			"the place plate": hud.place_panel,
			"the countdown's line": hud.countdown.bar,
			"the goals' plate": hud.goals_view,
		}
		for row: GoalRow in hud.goals_view.rows:
			watched[String(row.name)] = row
		var heard: Dictionary[String, Array] = {}
		for named: String in watched:
			heard[named] = _draws_of(watched[named])
		var turns: int = 0
		var dim: bool = FramePiece.blink_dim()
		for i: int in WATCHED_FRAMES:
			await get_tree().process_frame
			if FramePiece.blink_dim() != dim:
				dim = FramePiece.blink_dim()
				turns += 1
		for named: String in watched:
			var count: int = heard[named][0]
			var row: GoalRow = watched[named] as GoalRow
			if row != null and row.blinks():
				assert_lte(count, turns, "%s: %s draws only as its arrow blinks" % [what, named])
			else:
				assert_eq(count, 0, "%s: %s is not drawn" % [what, named])
		main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_both_rooms() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var sim: Simulation = main.simulation
		var what: String = "%s" % room
		sim.party.gold = 9_900_000
		hud.advance(STEP)
		main.effects.coin_collected.emit(9_900_000)
		for id: StringName in Content.resource_ids():
			sim.party.set_resource(id, 99_900)
		hud.purse.catch_up()
		assert_true(_guardian_fight(main), "%s: a guardian fight" % what)
		hud.advance(STEP)
		hud.fit_frame(room)
		var place: Rect2 = hud.place_panel.get_global_rect()
		var boss: Rect2 = hud.boss_bar.get_global_rect()
		var purse: Rect2 = hud.purse.get_global_rect()
		assert_true(hud.boss_bar.visible, "%s: the boss bar is up" % what)
		assert_false(place.intersects(boss), "%s: the place plate clear of the boss bar" % what)
		assert_false(boss.intersects(purse), "%s: the boss bar clear of the purse" % what)
		assert_false(place.intersects(purse), "%s: the place plate clear of the purse" % what)
		var centred: float = floorf((room.x - boss.size.x) / 2.0)
		if (
			centred >= place.end.x + HudFrame.FRAME_GAP
			and centred + boss.size.x <= purse.position.x
		):
			assert_eq(boss.position.x, centred, "%s: centred when there is room" % what)
		var bar_top: float = main.ui.bar.get_global_rect().position.y
		assert_lt(hud.goals_view.get_global_rect().end.y, bar_top, "%s: the goals above" % what)
		assert_lt(hud.ladder.get_global_rect().end.y, bar_top, "%s: the stage list too" % what)
		main.free()
