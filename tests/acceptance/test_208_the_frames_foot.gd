extends "res://tests/acceptance/frame_062_test_base.gd"
## Spec 208, the frame's foot: a hero's health as a thin line of its class's colour with the
## number under it, the button bar one plate of quiet buttons, the ticker a plain plate.

## The share of a colour left in the dim half of a blink.
const DIM: float = 0.35
## The widest the button bar may be in each room, and the tallest at 1280x720.
const WIDEST: Dictionary[Vector2i, float] = {ROOM_SMALL: 317.0, ROOM_LARGE: 518.0}
const TALLEST: float = 28.0
## Seconds between two looks at the line after a hit.
const LOOK_STEP: float = 0.05


## Stroke [param index] of [param strokes].
func _stroke(strokes: Array[Array], index: int) -> Array:
	return strokes[index] if index < strokes.size() else []


## A plain holder on the UI's theme, freed after the test.
func _holder() -> Control:
	var holder := Control.new()
	holder.theme = UiTheme.theme()
	add_child_autofree(holder)
	return holder


## What [param frame] paints when it is next drawn, each stroke as [rect, colour].
func _painted(frame: HeroFrameView) -> Array[Array]:
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	UiBar.recording = true
	frame.queue_redraw()
	await _frames()
	UiBar.recording = false
	var strokes: Array[Array] = []
	for i: int in UiBar.painted.size():
		strokes.append([UiBar.painted[i], UiBar.painted_colours[i]])
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	return strokes


## The strokes of [param strokes] painted inside [param area].
func _inside(strokes: Array[Array], area: Rect2) -> Array[Array]:
	var found: Array[Array] = []
	for stroke: Array in strokes:
		var rect: Rect2 = stroke[0]
		if area.encloses(rect):
			found.append(stroke)
	return found


## Moves [param frame] on by [param seconds] in looks of [constant LOOK_STEP].
func _follow_for(frame: HeroFrameView, hero: Hero, seconds: float) -> void:
	var steps: int = roundi(seconds / LOOK_STEP)
	for i: int in steps:
		frame.refresh(hero, LOOK_STEP)


## How many times [param frame] is drawn over [param seconds] of frames, the bars' clock running
## as the game runs it.
func _draws_over(frame: HeroFrameView, hero: Hero, seconds: float) -> int:
	await _frames()
	var before: int = frame.draws
	var frames: int = roundi(seconds / STEP)
	for i: int in frames:
		UiBar.tick(STEP)
		frame.refresh(hero, STEP)
		await get_tree().process_frame
	await get_tree().process_frame
	return frame.draws - before


# --- R1 ------------------------------------------------------------------------


func test_r1_a_heros_frame_laid_out_anew() -> void:
	assert_eq(HeroFrameView.SIZE, Vector2(214, 48), "the frame's size stays")
	assert_eq(HeroFrameView.ICON_BOX, Rect2(6, 6, 28, 28), "the portrait's box")
	assert_eq(HeroFrameView.HEALTH_BAR, Rect2(40, 20, 168, 6), "the health line")
	assert_eq(HeroFrameView.XP_LINE, Rect2(1, 46, 212, 1), "the experience line")
	var simulation := Simulation.new(1)
	var holder: Control = _holder()
	for class_id: StringName in Content.hero_class_ids():
		var hero: Hero = stand_in(simulation.party, class_id, 0)
		raise(hero, 2)
		_spend_talents(hero)
		hero.health = hero.max_health()
		hero.gain_xp((Hero.xp_for_level(3) - Hero.xp_for_level(2)) / 2)
		var frame := HeroFrameView.new(hero, null)
		holder.add_child(frame)
		frame.snap()
		var what: String = String(class_id)
		var tint: StringName = ClassTint.of_look(hero.def().look())
		var own: Color = UiColours.colour(tint)
		# The portrait in the middle of its box.
		assert_eq(frame.icon.position, Vector2(12, 12), "%s: the portrait in the box" % what)
		assert_eq(frame.icon.size, Vector2(16, 16), "%s: at its own size" % what)
		# The first row: the name, bold, the class's; the level plain soft at the right.
		assert_eq(frame.name_label.position, Vector2(40, HeroFrameView.TEXT_Y), "%s: name" % what)
		assert_eq(_font_of(frame.name_label), UiText.font(true), "%s: the name bold" % what)
		assert_eq(_colour(frame.name_label), own, "%s: in the class's colour" % what)
		assert_eq(frame.level_label.text, "Lv %d" % hero.level, "%s: the level" % what)
		assert_eq(_font_of(frame.level_label), UiText.font(), "%s: the level plain" % what)
		assert_eq(_colour(frame.level_label), UiColours.colour(&"soft"), "%s: in soft" % what)
		var level_end: float = frame.level_label.position.x + FrameInk.of(frame.level_label.text)
		assert_eq(level_end, 208.0, "%s: the level ends 6 short of the right edge" % what)
		assert_lt(
			frame.name_label.position.y + UiText.LINE_HEIGHT,
			HeroFrameView.HEALTH_BAR.position.y + 1.0,
			"%s: the row over the line" % what
		)
		# The number under the line, at its left: now in bone, the rest in faint, both plain.
		var most: int = hero.max_health()
		assert_eq(frame.health_label.text, UiFormat.group_thousands(most), "%s: now" % what)
		assert_eq(frame.most_label.text, " / %s" % UiFormat.group_thousands(most), "%s" % what)
		assert_eq(frame.health_label.position.x, 40.0, "%s: the number at the left" % what)
		assert_gte(
			frame.health_label.position.y,
			HeroFrameView.HEALTH_BAR.end.y,
			"%s: the number under the line" % what
		)
		assert_eq(
			frame.most_label.position,
			Vector2(40.0 + UiText.width(frame.health_label.text), frame.health_label.position.y),
			"%s: the rest after it" % what
		)
		assert_eq(_font_of(frame.health_label), UiText.font(), "%s: the number plain" % what)
		assert_eq(_colour(frame.health_label), UiColours.colour(&"bone"), "%s: now in bone" % what)
		assert_eq(
			_colour(frame.most_label), UiColours.colour(&"faint"), "%s: the rest in faint" % what
		)
		# What is painted: the plate, the box, the line and the experience line; no marks.
		var strokes: Array[Array] = await _painted(frame)
		var plate := Rect2(Vector2.ZERO, HeroFrameView.SIZE)
		assert_eq(
			_stroke(strokes, 0), [plate, UiColours.colour(&"edge")], "%s: the plate's edge" % what
		)
		assert_eq(
			_stroke(strokes, 1),
			[plate.grow(-1.0), UiColours.colour(&"fill")],
			"%s: its fill" % what
		)
		var box: Rect2 = HeroFrameView.ICON_BOX
		var box_edge: Color = UiColours.over(tint, 0.45, UiColours.EDGE)
		assert_eq(_stroke(strokes, 2), [box, box_edge], "%s: the box's border" % what)
		assert_eq(
			_stroke(strokes, 3),
			[box.grow(-1.0), UiColours.colour(&"mid")],
			"%s: the box in mid" % what
		)
		var line: Rect2 = HeroFrameView.HEALTH_BAR
		assert_eq(
			_stroke(strokes, 4), [line, UiColours.colour(&"mid")], "%s: the line's track" % what
		)
		assert_eq(_stroke(strokes, 5), [line, own], "%s: full, in the class's colour" % what)
		var xp: Array[Array] = _inside(strokes, HeroFrameView.XP_LINE)
		assert_eq(xp.size(), 2, "%s: the experience line's track and fill" % what)
		assert_eq(
			_stroke(xp, 0),
			[HeroFrameView.XP_LINE, UiColours.colour(&"mid")],
			"%s: its track" % what
		)
		var xp_stroke: Array = _stroke(xp, 1)
		var xp_fill: Rect2 = xp_stroke[0]
		var xp_colour: Color = xp_stroke[1]
		assert_eq(xp_colour, UiColours.colour(&"soft"), "%s: its fill soft" % what)
		assert_almost_eq(xp_fill.size.x, 106.0, 2.0, "%s: half way" % what)
		assert_eq(strokes.size(), 8, "%s: nothing else painted: %s" % [what, strokes])
		for stroke: Array in strokes:
			var rect: Rect2 = stroke[0]
			assert_false(rect.size in [Vector2(4, 1), Vector2(1, 4)], "%s: no corner mark" % what)
		# With a point to spend, the marker at the right and the level just left of it.
		raise(hero, 6)
		hero.health = hero.max_health()
		frame.snap()
		assert_true(frame.marker.visible, "%s: setup: a marker" % what)
		var marker: Rect2 = Rect2(frame.marker.position, frame.marker.size)
		assert_eq(marker.end.x, 208.0, "%s: the marker 6 short of the right edge" % what)
		var level_right: float = frame.level_label.position.x + FrameInk.of(frame.level_label.text)
		assert_eq(
			level_right, marker.position.x - HeroFrameView.MARKER_GAP, "%s: level left of it" % what
		)
		assert_eq(_colour(frame.level_label), UiColours.colour(&"gold"), "%s: gold" % what)
		holder.remove_child(frame)
		frame.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_health_is_a_thin_line_that_trails() -> void:
	assert_eq(HeroFrameView.TRAIL_SECONDS, 0.35, "the trail stays 0.35 s")
	assert_eq(HeroFrameView.EASE_SECONDS, 0.3, "and eases over 0.3 s")
	var simulation := Simulation.new(1)
	var holder: Control = _holder()
	var hero: Hero = stand_in(simulation.party, &"knight", 0)
	raise(hero, 10)
	hero.health = hero.max_health()
	var frame := HeroFrameView.new(hero, null)
	holder.add_child(frame)
	frame.snap()
	var dim: Color = UiColours.colour(&"knight_dim")
	assert_eq(HeroFrameView._dim_of(&"knight"), &"knight_dim", "a class trails in its dim")
	assert_eq(HeroFrameView._dim_of(UiColours.BONE), UiColours.SOFT, "one with no colour in soft")
	assert_eq(frame.shown.trail(), frame.shown.shown_health(), "nothing trails at full health")
	# A hit takes half: the fill eases down, the length lost stays, then follows.
	hero.health = hero.max_health() / 2
	var half: float = float(hero.health) / float(hero.max_health())
	frame.refresh(hero, 0.0)
	# Seconds after the hit, the fill and the trail's end, each easing as 1 - (1 - t)^2.
	var lost: float = 1.0 - half
	var looks: Array[Array] = [
		[0.0, 1.0, 1.0],
		[0.2, 1.0 - lost * 8.0 / 9.0, 1.0],
		[0.35, half, 1.0],
		[0.5, half, 1.0 - lost * 0.75],
		[0.65, half, half],
	]
	var at: float = 0.0
	for look: Array in looks:
		var when: float = look[0]
		_follow_for(frame, hero, when - at)
		at = when
		var fill: float = look[1]
		var trail: float = look[2]
		assert_almost_eq(frame.shown.shown_health(), fill, 0.01, "at %.2f s: the fill" % when)
		assert_almost_eq(frame.shown.trail(), trail, 0.01, "at %.2f s: the trail" % when)
		var strokes: Array[Array] = await _painted(frame)
		var line: Rect2 = HeroFrameView.HEALTH_BAR
		var filled: float = roundf(line.size.x * fill)
		var lost_px: float = roundf(line.size.x * trail) - filled
		var behind := Rect2(line.position.x + filled, line.position.y, lost_px, line.size.y)
		var dims: Array[Array] = []
		for stroke: Array in strokes:
			if stroke[1] == dim:
				dims.append(stroke)
		if trail - fill > 0.01:
			assert_eq(dims, [[behind, dim]], "at %.2f s: the lost length in knight_dim" % when)
		else:
			assert_eq(dims, [] as Array[Array], "at %.2f s: no trail left" % when)
	# A heal of a tenth glints once along the line; a smaller one does not.
	frame.snap()
	assert_lt(frame.glint_place(), 0.0, "no glint at rest")
	hero.health = hero.health + ceili(hero.max_health() * 0.1)
	frame.refresh(hero, 0.0)
	assert_gte(frame.glint_place(), 0.0, "a heal of a tenth glints")
	_follow_for(frame, hero, 0.2)
	assert_almost_eq(frame.glint_place(), 0.5, 0.01, "half way across in 0.2 s")
	# The band is painted on the line where UiBar's tube puts it.
	var own: Color = UiColours.colour(&"knight")
	var rects: Array[Rect2] = []
	var colours: PackedColorArray = []
	var fill_now: float = frame.shown.shown_health()
	UiBar.strokes(
		HeroFrameView.HEALTH_BAR, fill_now, own, frame.glint_place(), false, rects, colours
	)
	var band_colour: Color = own.lerp(UiColours.colour(&"white"), UiBar.GLINT_SHARE)
	var band: Rect2 = rects[colours.find(band_colour)]
	assert_eq(band.size.x, UiBar.GLINT_WIDE, "setup: a band 3 wide")
	var glinting: Array[Array] = await _painted(frame)
	assert_has(glinting, [band, band_colour], "the glint's band painted on the line")
	_follow_for(frame, hero, 0.25)
	assert_lt(frame.glint_place(), 0.0, "and it is gone after 0.4 s")
	var after: Array[Array] = await _painted(frame)
	for stroke: Array in after:
		var painted_colour: Color = stroke[1]
		assert_ne(painted_colour, band_colour, "no band painted once it has crossed")
	frame.snap()
	hero.health = hero.health + floori(hero.max_health() * 0.05)
	frame.refresh(hero, 0.0)
	assert_lt(frame.glint_place(), 0.0, "a smaller heal does not")
	# The number has no outline: nothing is painted in fill but the plate.
	var drawn: Array[Array] = await _painted(frame)
	var fills: int = 0
	for stroke: Array in drawn:
		if stroke[1] == UiColours.colour(&"fill"):
			fills += 1
	assert_eq(fills, 1, "no outline drawn round the number")


# --- R3 ------------------------------------------------------------------------


func test_r3_states_by_brightness_and_words() -> void:
	var simulation := Simulation.new(1)
	var holder: Control = _holder()
	var hero: Hero = stand_in(simulation.party, &"mage", 0)
	var frame := HeroFrameView.new(hero, null)
	holder.add_child(frame)
	var own: Color = UiColours.colour(&"mage")
	# Low: the line and the number blink, whole and 35%.
	hero.health = maxi(roundi(hero.max_health() * 0.2), 1)
	frame.snap()
	to_blink_whole()
	frame.refresh(hero, 0.0)
	assert_eq(frame.shown.health_color(), own, "low: the bright half")
	assert_eq(frame.health_label.self_modulate.a, 1.0, "the number whole")
	assert_eq(frame.most_label.self_modulate.a, 1.0, "all of it")
	to_blink_dim()
	frame.refresh(hero, 0.0)
	assert_eq(frame.shown.health_color(), UiColours.over(&"mage", DIM, UiColours.MID), "dim")
	assert_almost_eq(frame.health_label.self_modulate.a, DIM, 0.001, "the number at 35%")
	assert_almost_eq(frame.most_label.self_modulate.a, DIM, 0.001, "all of it")
	assert_eq(_colour(frame.level_label), UiColours.colour(&"soft"), "the level does not blink")
	to_blink_whole()
	# A hit flashes the border white and the box white at 45% over mid, for 0.12 s.
	hero.health = hero.max_health()
	frame.snap()
	frame.hit()
	frame.refresh(hero, 0.0)
	assert_eq(frame.shown.edge_colour(), UiColours.colour(&"white"), "a hit: the border white")
	assert_eq(frame.shown.box_colour(), UiColours.over(&"white", 0.45, &"mid"), "the box")
	frame.refresh(hero, 0.13)
	assert_eq(frame.shown.edge_colour(), UiColours.colour(&"edge"), "for 0.12 s")
	# Chosen: the class's border.
	frame.marked = true
	frame.refresh(hero, 0.0)
	assert_eq(frame.shown.edge_colour(), own, "chosen: the class's border")
	# Down: grey, the skull, Down where the number was.
	hero.health = 0
	frame.snap()
	assert_eq(_colour(frame.name_label), UiColours.colour(&"faint"), "down: the name faint")
	assert_eq(frame.shown.edge_colour(), UiColours.colour(&"faint"), "the border faint")
	assert_eq(frame.shown.health_color(), UiColours.colour(&"faint"), "the line faint")
	assert_eq(frame.shown.icon_part(), &"skull", "the skull")
	assert_eq(frame.health_label.text, "Down", "Down where the number was")
	assert_eq(frame.health_label.position.x, 40.0, "at the number's place")
	assert_eq(_colour(frame.health_label), UiColours.colour(&"bone"), "in bone")
	assert_eq(frame.most_label.text, "", "and no rest")
	# Recovering: likewise, the line filling in soft.
	frame.recovering = true
	frame.recovery = 0.5
	frame.refresh(hero, 0.0)
	assert_eq(frame.health_label.text, "Recovering", "recovering")
	assert_eq(_colour(frame.health_label), UiColours.colour(&"bone"), "in bone")
	assert_eq(frame.shown.health_color(), UiColours.colour(&"soft"), "the line fills in soft")
	var strokes: Array[Array] = await _painted(frame)
	var line: Rect2 = HeroFrameView.HEALTH_BAR
	assert_has(
		strokes, [Rect2(line.position, Vector2(84, 6)), UiColours.colour(&"soft")], "half filled"
	)
	frame.recovering = false
	frame.marked = false
	# A point to spend: the level is gold.
	hero.health = hero.max_health()
	frame.snap()
	assert_eq(_colour(frame.level_label), UiColours.colour(&"soft"), "no point: the level soft")
	raise(hero, 6)
	hero.health = hero.max_health()
	frame.snap()
	assert_gt(HeroWindow.unspent(hero), 0, "setup: a point to spend")
	assert_eq(
		_colour(frame.level_label), UiColours.colour(&"gold"), "a point to spend: the level gold"
	)


# --- R4 ------------------------------------------------------------------------


func test_r4_a_level_shows_on_the_frame() -> void:
	assert_eq(HeroFrameView.LEVEL_FLASH_SECONDS, 0.6, "the flash lasts 0.6 s")
	var main: Main = _main(ROOM_LARGE)
	var hero: Hero = main.simulation.party.heroes[2]
	var frame: HeroFrameView = null
	for each: HeroFrameView in main.hud.frames:
		if each.hero_id == hero.id:
			frame = each
	assert_not_null(frame, "setup: the hero's frame")
	hero.xp = Hero.xp_for_level(hero.level + 1) - 1
	_frame(main, 1, 1.0)
	assert_gt(frame.shown.shown_xp(), 0.9, "setup: nearly a level")
	var lv: int = hero.level
	hero.gain_xp(1 + (Hero.xp_for_level(lv + 2) - Hero.xp_for_level(lv + 1)) / 2)
	_emit(main, SimEvent.Kind.LEVEL_UP, -1, hero.id, lv + 1)
	_frame(main, 0, 0.01)
	assert_eq(frame.shown.edge_colour(), UiColours.colour(&"gold_hot"), "the border: gold_hot")
	assert_gt(frame.level_step, 0.0, "the level steps up")
	assert_eq(_colour(frame.level_label), UiColours.colour(&"gold"), "in gold")
	assert_eq(frame.level_label.text, "Lv %d" % (lv + 1), "to the new level")
	assert_lt(frame.shown.shown_xp(), 0.1, "the experience line from empty")
	assert_gte(frame.glint_place(), 0.0, "a glint crosses the line")
	_frame(main, 0, 0.2)
	assert_eq(frame.shown.edge_colour(), UiColours.colour(&"gold"), "then gold")
	_frame(main, 0, 0.2)
	assert_eq(frame.shown.edge_colour(), UiColours.colour(&"gold_dim"), "then gold_dim")
	_frame(main, 0, 0.2)
	assert_eq(frame.shown.edge_colour(), UiColours.colour(&"edge"), "then the plate's border")
	assert_lt(frame.glint_place(), 0.0, "the glint gone")
	# A stale level shows nothing.
	_frame(main, World.ANIMATE_TICKS + 2)
	_frame(main, 1, 1.0)
	var stale := SimEvent.new(
		SimEvent.Kind.LEVEL_UP, main.simulation.tick - World.ANIMATE_TICKS - 1, -1, hero.id, lv + 2
	)
	main.world.sim_event.emit(stale)
	_frame(main, 0, 0.01)
	assert_eq(frame.shown.level_pulse(), 0.0, "a stale level: no flash")
	assert_eq(frame.shown.edge_colour(), UiColours.colour(&"edge"), "the border as it was")
	assert_eq(frame.level_step, 0.0, "no step")
	assert_lt(frame.glint_place(), 0.0, "no glint")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_frame_redraws_only_on_a_change() -> void:
	var simulation := Simulation.new(1)
	var holder: Control = _holder()
	var hero: Hero = stand_in(simulation.party, &"rogue", 0)
	raise(hero, 4)
	_spend_talents(hero)
	hero.health = hero.max_health()
	var frame := HeroFrameView.new(hero, null)
	holder.add_child(frame)
	frame.snap()
	# Idle: no draws, no words.
	var words: int = WindowText.changes
	assert_eq(await _draws_over(frame, hero, 2.0), 0, "full health, nothing happening: no draw")
	assert_eq(WindowText.changes, words, "and no words set")
	# Low: once a turn of the blink.
	hero.health = maxi(roundi(hero.max_health() * 0.2), 1)
	frame.snap()
	await _frames()
	var turns: int = 0
	var was: bool = FramePiece.blink_dim()
	var before: int = frame.draws
	for i: int in roundi(2.0 / STEP):
		UiBar.tick(STEP)
		if FramePiece.blink_dim() != was:
			was = not was
			turns += 1
		frame.refresh(hero, STEP)
		await get_tree().process_frame
	await get_tree().process_frame
	var blinking: int = frame.draws - before
	assert_gt(turns, 1, "setup: the blink turns")
	assert_lte(blinking, turns, "blinking: a draw a turn (%d turns)" % turns)
	assert_gte(blinking, turns - 1, "and every turn drawn")
	# Easing and trailing after a hit: drawn as it moves, then still.
	hero.health = hero.max_health()
	frame.snap()
	await _frames()
	hero.health = hero.max_health() / 2
	var moving: int = await _draws_over(frame, hero, 0.7)
	assert_gte(moving, 25, "easing and trailing: drawn each frame of it")
	assert_eq(await _draws_over(frame, hero, 1.3), 0, "then not at all")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_button_bar_is_one_plate() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		main.hud.advance(STEP)
		await _frames()
		var bar: UiButtonBar = main.ui.bar
		bar.refresh()
		var what: String = "%s" % room
		# One plate, two pixels of padding inside its border.
		assert_eq(bar.theme_type_variation, UiTheme.FRAME, "%s: a frame plate" % what)
		var plate: UiTheme.PanelBox = bar.get_theme_stylebox(&"panel") as UiTheme.PanelBox
		assert_not_null(plate, "%s: a plate's box" % what)
		assert_false(plate.marked, "%s: no mark" % what)
		assert_eq(plate.fill, UiColours.colour(&"fill"), "%s: fill" % what)
		assert_eq(plate.edge, UiColours.colour(&"edge"), "%s: an edge border" % what)
		var whole: Rect2 = bar.get_global_rect()
		var inner: Rect2 = whole.grow(-3.0)
		var row: Array[Control] = []
		for id: StringName in bar.buttons:
			row.append(bar.buttons[id])
		row.append(bar.parting)
		row.append(bar.reset_button)
		var x: float = inner.position.x
		for control: Control in row:
			var rect: Rect2 = control.get_global_rect()
			assert_eq(rect.position.x, x, "%s: %s with no gap" % [what, control.name])
			x = rect.end.x
			if control is UiButton:
				assert_eq(rect.position.y, inner.position.y, "%s: %s 2 in" % [what, control.name])
				assert_eq(rect.end.y, inner.end.y, "%s: %s to the bottom" % [what, control.name])
		assert_eq(x, inner.end.x, "%s: the row fills the plate" % what)
		# The line before Reset.
		var parting: Rect2 = bar.parting.get_global_rect()
		assert_eq(parting.size, Vector2(1, 14), "%s: a line 14 tall" % what)
		assert_eq(bar.parting.color, UiColours.colour(&"edge"), "%s: in edge" % what)
		assert_eq(
			bar.reset_button.get_index(), bar.parting.get_index() + 1, "%s: Reset last" % what
		)
		# Widths.
		assert_lte(whole.size.x, WIDEST[room], "%s: no wider than its room" % what)
		if room == ROOM_LARGE:
			assert_lte(whole.size.y, TALLEST, "%s: no taller than 28" % what)
		assert_eq(bar.stacked, room == ROOM_SMALL, "%s: stacked only at 960x540" % what)
		# Quiet buttons with the bare key.
		var shop: UiButton = bar.buttons[ShopWindow.ID]
		var key: String = main.ui.windows.window(ShopWindow.ID).key_hint
		var buttons: Array[UiButton] = [bar.reset_button]
		buttons.append_array(bar.buttons.values())
		for button: UiButton in buttons:
			assert_true(button.quiet, "%s: %s quiet" % [what, button.name])
			assert_false(button.key_cap, "%s: %s has no key cap" % [what, button.name])
		assert_eq(shop.look_names(false), [&"", &"", &"soft"] as Array[StringName], "soft at rest")
		assert_eq(shop.look_names(true), [&"mid", &"", &"bone"] as Array[StringName], "lit plate")
		await _frames()
		assert_eq(shop.key_drawn, key, "%s: the key drawn" % what)
		assert_false(shop.cap_drawn.has_area(), "%s: with no cap" % what)
		assert_eq(shop.key_colour, UiColours.colour(&"faint"), "%s: faint" % what)
		var letter: float = UiText.width(key) - UiText.SPACING
		if bar.stacked:
			assert_true(shop.key_corner, "%s: at the corner" % what)
			assert_eq(
				shop.key_rect(),
				Rect2(
					shop.size.x - 2.0 - letter,
					2.0 - (UiText.ASCENT - UiText.CAP_HEIGHT),
					letter,
					UiText.LINE_HEIGHT
				),
				"%s: its capital 2 in from the top and the right" % what
			)
			assert_false(
				shop.key_rect().intersects(shop.icon_rect()), "%s: clear of the icon" % what
			)
		else:
			assert_gt(
				shop.key_rect().position.x, shop.name_rect().end.x, "%s: after the name" % what
			)
		# Open: bone with the line under it.
		main.ui.windows.open_window(ShopWindow.ID)
		bar.refresh()
		await _frames()
		assert_eq(shop.look(), &"quiet_chosen", "%s: open, chosen" % what)
		assert_eq(shop.text_drawn, UiColours.colour(&"bone"), "%s: in bone" % what)
		assert_true(shop.band_drawn.has_area(), "%s: the line under it" % what)
		assert_eq(shop.band_drawn.size.y, 2.0, "%s: 2 pixels" % what)
		main.ui.windows.close_window(ShopWindow.ID)
		# A marker reaches no more than 2 pixels outside the plate.
		for id: StringName in bar.buttons:
			main.ui.windows.window(id).badge = 9
		bar.refresh()
		for id: StringName in bar.buttons:
			var tag: Rect2 = bar.badges[id].get_global_rect()
			assert_true(whole.grow(2.0).encloses(tag), "%s: %s's marker on the plate" % [what, id])
		main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_the_ticker_is_a_plain_plate() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var what: String = "%s" % room
		var ticker: Ticker = hud.ticker
		assert_eq(ticker.theme_type_variation, UiTheme.FRAME, "%s: a frame plate" % what)
		var plate: UiTheme.PanelBox = ticker.get_theme_stylebox(&"panel") as UiTheme.PanelBox
		assert_not_null(plate, "%s: a plate's box" % what)
		assert_false(plate.marked, "%s: no marks" % what)
		assert_eq(plate.fill, UiColours.colour(&"fill"), "%s: fill" % what)
		assert_eq(plate.edge, UiColours.colour(&"edge"), "%s: an edge border" % what)
		assert_eq(plate.outline.a, 0.0, "%s: no outline" % what)
		assert_eq(plate.shadow.a, 0.0, "%s: no shadow" % what)
		var sentence: String = "The Knight reached level 6"
		hud.journal.announce(sentence)
		hud.advance(STEP)
		assert_true(ticker.is_visible_in_tree(), "%s: a line shown" % what)
		assert_eq(ticker.label.text, sentence, "%s: that line" % what)
		assert_eq(_colour(ticker.label), UiColours.colour(&"bone"), "%s: in bone" % what)
		assert_true(ticker.name_label.visible, "%s: the class named in its colour" % what)
		assert_eq(
			_colour(ticker.name_label), UiColours.colour(&"knight"), "%s: the knight's" % what
		)
		var rect: Rect2 = ticker.get_global_rect()
		var frames: float = hud.frames[0].get_global_rect().position.y
		assert_eq(rect.end.y, frames - Ticker.GAP, "%s: just over the frames" % what)
		assert_true(rect.encloses(_ink(ticker.label)), "%s: the line inside" % what)
		hud.advance(Journal.TICKER_SECONDS - 0.1)
		hud.advance(0.1 + Journal.FADE_STEP * 1.5)
		assert_eq(_colour(ticker.label), UiColours.colour(&"soft"), "%s: then it fades" % what)
		hud.advance(Journal.FADE_STEP * Journal.FADE_COLOURS.size())
		assert_false(ticker.is_visible_in_tree(), "%s: and goes" % what)
		hud.journal.announce(sentence)
		hud.advance(STEP)
		_click(main, ticker)
		assert_true(main.ui.windows.is_open(UiRoot.JOURNAL), "%s: a click opens the Journal" % what)
		main.free()
