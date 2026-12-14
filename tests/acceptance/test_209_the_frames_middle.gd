extends "res://tests/acceptance/frame_062_test_base.gd"
## Spec 209, the frame's middle: a guardian's bar as a thin line with its number beside it, the
## catch-up plate and the defeat note as plain plates, each easing as it comes and goes.

## Seconds between two looks at the bar after a hit.
const LOOK_STEP: float = 0.05
## A room for the pieces made on their own.
const ROOM: Vector2 = Vector2(960, 540)


## A plain holder on the UI's theme, freed after the test.
func _holder() -> Control:
	var holder := Control.new()
	holder.theme = UiTheme.theme()
	add_child_autofree(holder)
	return holder


## What [param piece] paints when it is next drawn, each stroke as [rect, colour]: what else
## waited to be drawn is drawn first, unrecorded.
func _strokes_of(piece: CanvasItem) -> Array[Array]:
	await _frames()
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	UiBar.recording = true
	piece.queue_redraw()
	await _frames()
	UiBar.recording = false
	var strokes: Array[Array] = []
	for i: int in UiBar.painted.size():
		strokes.append([UiBar.painted[i], UiBar.painted_colours[i]])
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	return strokes


## The strokes of [param strokes] in [param colour].
func _in_colour(strokes: Array[Array], colour: Color) -> Array[Array]:
	var found: Array[Array] = []
	for stroke: Array in strokes:
		var painted: Color = stroke[1]
		if painted == colour:
			found.append(stroke)
	return found


## True for a label drawn in the bold weight.
static func _is_bold(label: Label) -> bool:
	return label.get_theme_font(&"font") == UiText.font(true)


## A main scene in a guardian's fight, the bar come to rest: [null] when the fight never began.
func _in_fight(room: Vector2i = ROOM_SMALL) -> Main:
	var main: Main = _main(room)
	if not _guardian_fight(main):
		return null
	main.hud.boss_bar.catch_up()
	main.hud.advance(STEP)
	return main


## Moves [param bar] on by [param seconds] in looks of [constant LOOK_STEP].
func _bar_for(bar: BossBarView, seconds: float) -> void:
	for i: int in roundi(seconds / LOOK_STEP):
		bar.advance(LOOK_STEP)


## Puts [param main]'s party, strong, before the guardian of stage [param depth] and steps the
## simulation until its fight begins, the bar not moved on: true once it has.
func _next_guardian(main: Main, depth: int) -> bool:
	var sim: Simulation = main.simulation
	before_guardian(sim, depth)
	raise_party(sim, STRONG_LEVEL)
	return step_until(
		sim, func() -> bool: return CombatEffects.battle_guardian(sim) != null, LIMIT_TICKS
	)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_guardians_bar_is_thin() -> void:
	var main: Main = _in_fight()
	assert_not_null(main, "a guardian's fight begins")
	if main == null:
		return
	var bar: BossBarView = main.hud.boss_bar
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	var place: StringName = main.simulation.expedition.place
	assert_eq(bar.theme_type_variation, UiTheme.FRAME, "a plain plate")
	assert_eq(bar.size.y, BossBarView.HEIGHT, "30 tall")
	assert_eq(BossBarView.HEIGHT, 30.0, "(the height is 30)")
	var inner: float = bar.size.x - 2.0 * BossBarView.PAD
	assert_eq(bar.bar_rect().size, Vector2(inner, 6.0), "the bar 6 tall, the plate's inner width")
	assert_eq(bar.bar_rect().position.x, BossBarView.PAD, "from the inner edge")
	assert_lte(bar.bar_rect().end.y, bar.size.y - 1.0, "inside the plate")
	# The name at the left, bold, in the area's light.
	assert_true(_is_bold(bar.name_label), "the name is bold")
	assert_eq(_colour(bar.name_label), UiColours.of_area(place).colour, "in the area's light")
	assert_eq(bar.name_label.position.x, BossBarView.PAD, "at the left")
	assert_lt(
		bar.name_label.position.y + UiText.LINE_HEIGHT,
		bar.bar_rect().position.y + 1.0,
		"over the bar"
	)
	# The number at the right, plain: now in bone, the rest in faint, no outline.
	var now: String = UiFormat.group_thousands(guardian.health)
	assert_eq(bar.health_label.text, now, "now")
	assert_eq(
		bar.most_label.text,
		" / %s" % UiFormat.group_thousands(guardian.max_health),
		"then the most"
	)
	for label: Label in [bar.health_label, bar.most_label]:
		assert_false(_is_bold(label), "%s is plain" % label.text)
		assert_eq(label.get_theme_constant(&"outline_size"), 0, "%s has no outline" % label.text)
	assert_eq(_colour(bar.health_label), UiColours.colour(UiColours.BONE), "now in bone")
	assert_eq(_colour(bar.most_label), UiColours.colour(UiColours.FAINT), "the rest in faint")
	var right: float = bar.most_label.position.x + FrameInk.of(bar.most_label.text)
	assert_eq(right, bar.size.x - BossBarView.PAD, "the number ends at the right")
	var now_end: float = bar.health_label.position.x + FrameInk.of(now) + UiText.SPACING
	assert_eq(now_end, bar.most_label.position.x, "now just before the rest")
	assert_eq(bar.health_label.position.y, bar.name_label.position.y, "on the name's row")
	# What is painted is the bar alone: the light on mid, no outline strokes round a number. Each
	# draw makes one drawing call, the bar's tube (nothing trails at full health).
	await _frames()
	var draws_before: int = bar.draws
	var calls_before: int = bar.draw_calls
	var strokes: Array[Array] = await _strokes_of(bar)
	assert_gt(bar.draws, draws_before, "(it was drawn)")
	assert_eq(bar.draw_calls - calls_before, bar.draws - draws_before, "one call a draw: the bar")
	assert_gt(strokes.size(), 0, "the bar is painted")
	for stroke: Array in strokes:
		var rect: Rect2 = stroke[0]
		assert_true(bar.bar_rect().encloses(rect), "only the bar is painted: %s" % [stroke])
	assert_has(strokes, [bar.bar_rect(), UiColours.colour(UiColours.MID)], "its track in mid")
	var light: Color = UiColours.of_area(place).colour
	assert_eq(_in_colour(strokes, light).size(), 1, "its fill in the light")
	assert_eq(_in_colour(strokes, UiColours.colour(UiColours.FILL)).size(), 0, "no outline")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_bar_trails_and_glints() -> void:
	var main: Main = _in_fight()
	assert_not_null(main, "a guardian's fight begins")
	if main == null:
		return
	var bar: BossBarView = main.hud.boss_bar
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	var tone: DeepglowTone = UiColours.of_area(main.simulation.expedition.place)
	assert_eq(BossBarView.TRAIL_SECONDS, 0.35, "the trail closes over 0.35 s")
	assert_eq(BossBarView.EASE_SECONDS, 0.3, "the fill eases over 0.3 s")
	assert_eq(BossBarView.FLASH_SECONDS, 0.08, "a hit flashes 0.08 s")
	# A hit: the health lost stays behind the fill in the light's dim, then meets it.
	guardian.health = guardian.max_health / 2
	_bar_for(bar, 0.1)
	var strokes: Array[Array] = await _strokes_of(bar)
	var fills: Array[Array] = _in_colour(strokes, tone.colour)
	var trails: Array[Array] = _in_colour(strokes, tone.dim)
	assert_eq(fills.size(), 1, "the fill is painted")
	assert_eq(trails.size(), 1, "lost health trails behind it")
	if fills.size() == 1 and trails.size() == 1:
		var fill: Rect2 = fills[0][0]
		var trail: Rect2 = trails[0][0]
		assert_eq(trail.position.x, fill.end.x, "from the fill's end")
		assert_gt(trail.end.x, fill.end.x, "its end behind the fill's")
		assert_eq(trail.size.y, bar.bar_rect().size.y, "the bar's height")
	_bar_for(bar, 0.25)
	strokes = await _strokes_of(bar)
	assert_eq(_in_colour(strokes, tone.dim).size(), 0, "the trail meets the fill by 0.35 s")
	# A heal of a tenth glints once: its band crosses the fill, then is gone.
	var band: Color = tone.colour.lerp(UiColours.colour(UiColours.WHITE), UiBar.GLINT_SHARE)
	_bar_for(bar, 1.0)
	guardian.health += ceili(guardian.max_health * 0.1)
	bar.advance(STEP)
	strokes = await _strokes_of(bar)
	assert_eq(_in_colour(strokes, band).size(), 1, "a heal of a tenth glints")
	_bar_for(bar, UiBar.GLINT_SECONDS + 0.1)
	strokes = await _strokes_of(bar)
	assert_eq(_in_colour(strokes, band).size(), 0, "once")
	guardian.health += floori(guardian.max_health * 0.05)
	bar.advance(STEP)
	strokes = await _strokes_of(bar)
	assert_eq(_in_colour(strokes, band).size(), 0, "a smaller heal does not")
	# A long fight's numbers are not each kept as a new width to measure.
	var kept: int = FrameInk._plain.size()
	for i: int in 40:
		guardian.health = guardian.max_health - 7 * (i + 1)
		bar.advance(STEP)
	assert_eq(FrameInk._plain.size(), kept, "no width kept for each new number")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_bar_arrives_and_leaves() -> void:
	var main: Main = _main(ROOM_SMALL)
	var bar: BossBarView = main.hud.boss_bar
	assert_true(_guardian_fight(main), "a guardian's fight begins")
	var rest: Vector2 = bar.position
	assert_true(bar.is_showing(), "showing from the fight's first tick")
	assert_true(bar.visible, "on screen")
	assert_eq(bar.shown_alpha(), 0.0, "clear at 0 s")
	assert_eq(bar.drawn_above(), BossBarView.DROP, "4 above its place at 0 s")
	assert_eq(BossBarView.DROP, 4.0, "(the drop is 4)")
	main.hud.advance(0.06)
	assert_between(bar.shown_alpha(), 0.01, 0.99, "fading in at 0.06 s")
	assert_between(bar.drawn_above(), 0.01, 3.99, "dropping at 0.06 s")
	assert_eq(bar.position, rest, "its place unmoved")
	main.hud.advance(0.06)
	assert_eq(bar.shown_alpha(), 1.0, "whole at 0.12 s")
	assert_eq(bar.drawn_above(), 0.0, "at its place")
	assert_eq(bar.position, rest, "its place unmoved")
	# On a kill it goes once the bar has emptied.
	main.hud.advance(1.0)
	CombatEffects.battle_guardian(main.simulation).health = 0
	end_fight(main.simulation)
	main.hud.advance(STEP)
	assert_false(bar.is_showing(), "not showing from the fight's end")
	assert_eq(bar.shown_alpha(), 1.0, "whole while the bar empties")
	_bar_for(bar, BossBarView.EASE_SECONDS)
	assert_eq(bar.shown_fraction(), 0.0, "the bar empty")
	bar.advance(BossBarView.HIDE_SECONDS / 2.0)
	assert_between(bar.shown_alpha(), 0.01, 0.99, "then fading out")
	assert_true(bar.visible, "still on screen as it fades")
	bar.advance(BossBarView.HIDE_SECONDS / 2.0 + 0.01)
	assert_eq(bar.shown_alpha(), 0.0, "gone after 0.2 s")
	assert_false(bar.visible, "and hidden")
	assert_eq(bar.position, rest, "its place unmoved")
	assert_eq(BossBarView.SHOW_SECONDS, 0.12, "(it comes over 0.12 s)")
	assert_eq(BossBarView.HIDE_SECONDS, 0.2, "(and goes over 0.2 s)")

	# Catching up: a fight that began in a stall shows at once.
	var later: Main = _main(ROOM_SMALL)
	var sim: Simulation = later.simulation
	before_guardian(sim, Expedition.GUARDIAN_EVERY)
	raise_party(sim, STRONG_LEVEL)
	later.world.sync(STEP)
	later.hud.advance(STEP)
	var began: bool = step_until(
		sim, func() -> bool: return CombatEffects.battle_guardian(sim) != null, LIMIT_TICKS
	)
	assert_true(began, "the fight begins in a stall")
	for i: int in World.STALL_TICKS + 1:
		sim.step()
	later.world.sync(STEP)
	later.hud.advance(STEP)
	var caught: BossBarView = later.hud.boss_bar
	assert_true(caught.is_showing(), "the bar shows")
	assert_eq(caught.shown_alpha(), 1.0, "whole at once, catching up")
	assert_eq(caught.drawn_above(), 0.0, "at its place")


func test_r3_the_plate_never_stays_raised() -> void:
	# A fight that ends mid-arrival: the plate fades out and is drawn at its place again.
	var main: Main = _main(ROOM_SMALL)
	var bar: BossBarView = main.hud.boss_bar
	assert_true(_guardian_fight(main), "a guardian's fight begins")
	bar.advance(0.03)
	assert_gt(bar.raised_by, 0.0, "(drawn above its place mid-arrival)")
	end_fight(main.simulation)
	bar.advance(STEP)
	bar.advance(BossBarView.HIDE_SECONDS + 0.01)
	assert_false(bar.visible, "(gone)")
	assert_eq(bar.raised_by, 0.0, "a fight ended mid-arrival leaves it drawn at its place")
	# A new guardian while the last plate still fades: it comes in from the alpha showing.
	assert_true(_next_guardian(main, Expedition.GUARDIAN_EVERY * 2), "a second fight begins")
	bar.advance(0.0)
	bar.advance(BossBarView.SHOW_SECONDS)
	end_fight(main.simulation)
	bar.advance(STEP)
	bar.advance(BossBarView.HIDE_SECONDS / 2.0)
	var fading: float = bar.shown_alpha()
	assert_between(fading, 0.01, 0.99, "(fading out)")
	assert_true(_next_guardian(main, Expedition.GUARDIAN_EVERY * 3), "a third fight begins")
	bar.advance(0.0)
	assert_true(bar.is_showing(), "(the third shows)")
	assert_almost_eq(bar.shown_alpha(), fading, 0.001, "from the alpha showing, not from 0")

	# A stall ends a fight mid-drop, then a fight begins in a stall.
	var other: Main = _main(ROOM_SMALL)
	var caught: BossBarView = other.hud.boss_bar
	assert_true(_guardian_fight(other), "a guardian's fight begins")
	caught.advance(0.03)
	assert_gt(caught.raised_by, 0.0, "(drawn above its place mid-drop)")
	end_fight(other.simulation)
	caught.advance(STEP)
	caught.catch_up()
	assert_false(caught.visible, "(gone at once in the stall)")
	assert_eq(caught.raised_by, 0.0, "a stall leaves it drawn at its place")
	assert_true(_next_guardian(other, Expedition.GUARDIAN_EVERY * 2), "a fight begins in a stall")
	caught.advance(STEP)
	caught.catch_up()
	assert_eq(caught.shown_alpha(), 1.0, "(whole at once)")
	assert_eq(caught.raised_by, 0.0, "drawn at its place")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_catch_up_plate_is_plain() -> void:
	var plate := CatchUpBar.new()
	_holder().add_child(plate)
	plate.fit(ROOM)
	plate.fraction = 0.5
	assert_eq(CatchUpBar.PANEL_SIZE, Vector2(220, 40), "the panel is 220x40")
	var panel: Rect2 = plate.panel_rect()
	assert_eq(panel.size, Vector2(220, 40), "laid out 220x40")
	var bar: Rect2 = plate.bar_rect()
	assert_eq(bar.size.y, 6.0, "the bar 6 tall")
	assert_eq(bar.size.x, panel.size.x - 2.0 * CatchUpBar.PAD, "the panel's inner width")
	assert_eq(bar.position.x, panel.position.x + CatchUpBar.PAD, "from its inner edge")
	assert_true(panel.grow(-1.0).encloses(bar), "inside the panel")
	var caption: Label = plate.get_node("Caption") as Label
	assert_false(_is_bold(caption), "the caption is plain")
	assert_eq(_colour(caption), UiColours.colour(UiColours.BONE), "in bone")
	await _frames()
	var calls: int = plate.draw_calls
	var strokes: Array[Array] = await _strokes_of(plate)
	var room_fill: Color = UiColours.colour(UiColours.FILL)
	var white: Color = UiColours.colour(UiColours.WHITE)
	var half := Rect2(bar.position, Vector2(bar.size.x / 2.0, 6.0))
	var lead := Rect2(half.end.x - 1.0, bar.position.y, 1.0, 6.0)
	var expected: Array[Array] = [
		[Rect2(Vector2.ZERO, plate.size), room_fill],
		[panel, UiColours.colour(UiColours.EDGE)],
		[panel.grow(-1.0), room_fill],
		[bar, UiColours.colour(UiColours.MID)],
		[half, UiColours.colour(UiColours.GOLD)],
		[lead, white],
	]
	assert_eq(strokes, expected, "the room, the plate's edge and fill, the bar: nothing else")
	assert_eq(plate.draw_calls - calls, 4, "four drawing calls: three rects and the bar's tube")
	var box: UiTheme.PanelBox = UiTheme.panel()
	for index: int in UiTheme.PanelBox.MARKS:
		var mark: Rect2 = box.mark(panel, index)
		for stroke: Array in strokes:
			var rect: Rect2 = stroke[0]
			assert_ne(rect, mark, "no corner mark: %s" % [stroke])
	assert_has(strokes, [bar, UiColours.colour(UiColours.MID)], "the bar's track in mid")
	var gold: Array[Array] = _in_colour(strokes, UiColours.colour(UiColours.GOLD))
	assert_eq(gold.size(), 1, "its fill in gold")
	if gold.size() == 1:
		var fill: Rect2 = gold[0][0]
		assert_eq(fill.size, Vector2(bar.size.x / 2.0, 6.0), "half full")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_defeat_note_is_plain() -> void:
	var note := DefeatNoteView.new()
	_holder().add_child(note)
	note.set_process(false)
	assert_eq(note.theme_type_variation, UiTheme.FRAME, "a plain plate")
	assert_eq(note.shown_alpha(), 0.0, "(hidden at first)")
	var lines: Array[String] = ["Beaten by the Slime King on Mossy Hollow 5", "Too deep"]
	var texts: Array[String] = ["Spend talent points", "Upgrade", "Holding"]
	var lit: Array[bool] = [false, false, true]
	note.visible = true
	note.show_note(lines, texts, lit, &"", ROOM.x, 200.0)
	assert_true(_is_bold(note.labels[0]), "the headline is bold")
	assert_eq(_colour(note.labels[0]), UiColours.colour(UiColours.BONE), "in bone")
	assert_false(_is_bold(note.labels[1]), "the reason is plain")
	assert_eq(_colour(note.labels[1]), UiColours.colour(UiColours.SOFT), "in soft")
	assert_true(note.buttons[0].offers, "the first button offers")
	assert_false(note.buttons[0].lit, "and is not lit")
	for i: int in range(1, texts.size()):
		assert_false(note.buttons[i].lit, "button %d is not lit" % i)
		assert_false(note.buttons[i].offers, "button %d does not offer" % i)
		assert_false(note.buttons[i].quiet, "button %d is an ordinary button" % i)
	# It fades in over 0.12 s.
	assert_eq(note.shown_alpha(), 0.0, "clear as it shows")
	note.advance(0.06)
	assert_between(note.shown_alpha(), 0.01, 0.99, "fading in at 0.06 s")
	note.advance(0.06)
	assert_eq(note.shown_alpha(), 1.0, "whole at 0.12 s")
	assert_eq(note.modulate.a, 1.0, "drawn whole")
	# Its holder hidden and shown again: the note did not show anew, so it does not fade in.
	var holder: Control = note.get_parent() as Control
	holder.visible = false
	holder.visible = true
	assert_eq(note.shown_alpha(), 1.0, "an ancestor shown again: still whole")
	# Out as before: its text steps down, the plate whole.
	note.show_note(lines, texts, lit, UiColours.FAINT, ROOM.x, 200.0)
	assert_eq(_colour(note.labels[0]), UiColours.colour(UiColours.FAINT), "the text fades")
	assert_eq(note.modulate.a, 1.0, "the plate does not")


# --- R6 ------------------------------------------------------------------------


func test_r6_a_still_bar_draws_nothing() -> void:
	var main: Main = _in_fight()
	assert_not_null(main, "a guardian's fight begins")
	if main == null:
		return
	var bar: BossBarView = main.hud.boss_bar
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	guardian.health = guardian.max_health
	main.hud.advance(1.0)
	await _frames()
	var before: int = bar.draws
	for i: int in 60:
		UiBar.tick(STEP)
		main.hud.advance(STEP)
		await get_tree().process_frame
	await get_tree().process_frame
	assert_lte(bar.draws - before, 1, "60 quiet frames draw the bar at most once")
	# Hidden, the catch-up plate and the defeat note draw nothing.
	var plate := CatchUpBar.new()
	plate.visible = false
	_holder().add_child(plate)
	var note := DefeatNoteView.new()
	_holder().add_child(note)
	await _frames()
	UiBar.recording = true
	UiBar.painted.clear()
	plate.fraction = 0.5
	note.queue_redraw()
	await _frames()
	UiBar.recording = false
	assert_eq(UiBar.painted.size(), 0, "nothing is painted while hidden")
	UiBar.painted.clear()
	UiBar.painted_colours.clear()


# --- R7 ------------------------------------------------------------------------


func test_r7_it_fits_both_rooms() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _in_fight(room)
		assert_not_null(main, "%s: a guardian's fight begins" % room)
		if main == null:
			continue
		var bar: Rect2 = main.hud.boss_bar.get_global_rect()
		var plate: Rect2 = main.hud.place_panel.get_global_rect()
		var purse: Rect2 = main.hud.purse.get_global_rect()
		assert_eq(bar.size.y, BossBarView.HEIGHT, "%s: the bar is 30 tall" % room)
		assert_false(bar.intersects(plate), "%s: clear of the place plate" % room)
		assert_false(bar.intersects(purse), "%s: clear of the purse" % room)
		var bar_foot: float = main.hud.boss_bar.position.y + main.hud.boss_bar.size.y
		assert_gt(UiMoment.BANNER_TOP, bar_foot, "%s: a banner opens under it" % room)
