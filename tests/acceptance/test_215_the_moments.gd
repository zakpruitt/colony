extends "res://tests/acceptance/frame_061_test_base.gd"
## Acceptance tests for specs/215-the-moments/spec.md, one per requirement.
##
## A burst is read from what the moment paints: its strokes, recorded while [UiBar] records, with
## nothing else queued to draw in those frames. R1 and R6 burst a plain control on a moment of
## their own; the rest play the main scene by hand, a frame at a time, its events sent through the
## world's signal as the world sends its own.

const GOLD_HOT: StringName = &"gold_hot"
const GOLD_DIM: StringName = &"gold_dim"
## The plain control a burst marks in R1 and R6, in the moment's pixels.
const TARGET: Rect2 = Rect2(100, 120, 40, 20)


func before_each() -> void:
	_frame_parts = [&"effects", &"hud", &"milestones", &"moment"]


func after_each() -> void:
	UiWindow.eases = true
	UiBar.recording = false
	super()


# --- Helpers -------------------------------------------------------------------


## A moment of its own, the room 400x300, with a plain control at [constant TARGET] beside it.
func _bare_moment() -> Array[Control]:
	var room := Control.new()
	room.size = Vector2(400, 300)
	add_child_autofree(room)
	var target := Control.new()
	target.position = TARGET.position
	target.size = TARGET.size
	room.add_child(target)
	var moment := UiMoment.new()
	room.add_child(moment)
	moment.fit_room(Vector2i(400, 300))
	return [moment, target] as Array[Control]


## A main scene laid out for [param room], its world synced twice (so it is not catching up).
func _quiet_main(room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	main.ui.tip.set_process(false)
	main.ui.set_process(false)
	main.simulation.set_auto_push(false)
	_frame(main, 0)
	_frame(main, 0)
	assert_false(main.world.catching_up(), "the world has caught up")
	return main


## What [param moment] paints now, each stroke [code][rect, colour][/code]; whatever was queued to
## draw before is drawn first, unrecorded.
func _painted_by(moment: UiMoment) -> Array[Array]:
	await get_tree().process_frame
	await get_tree().process_frame
	return await PaintedStrokes.of(moment)


## A count of [param item]'s draws, kept in its one cell.
func _times_drawn(item: CanvasItem) -> Array[int]:
	var count: Array[int] = [0]
	item.draw.connect(func() -> void: count[0] += 1)
	return count


## The strokes among [param strokes] that are 2x2 squares: the sparks.
static func _sparks(strokes: Array[Array]) -> Array[Array]:
	var found: Array[Array] = []
	for stroke: Array in strokes:
		if (stroke[0] as Rect2).size == Vector2(2, 2):
			found.append(stroke)
	return found


## The rectangle the strokes in [param strokes] cover together.
static func _bounds(strokes: Array[Array]) -> Rect2:
	var box: Rect2 = strokes[0][0]
	for stroke: Array in strokes:
		box = box.merge(stroke[0] as Rect2)
	return box


## The frame with the right-most place on [param main]'s UI layer.
static func _rightmost_frame(main: Main) -> HeroFrameView:
	var found: HeroFrameView = null
	for frame: HeroFrameView in main.hud.frames:
		if found == null or frame.get_global_rect().end.x > found.get_global_rect().end.x:
			found = frame
	return found


## [param control]'s rectangle in [param moment]'s pixels.
static func _rect_in(moment: UiMoment, control: Control) -> Rect2:
	return moment.get_global_transform().affine_inverse() * control.get_global_rect()


# --- R1 ------------------------------------------------------------------------


func test_r1_a_burst_is_light_and_sparks() -> void:
	assert_eq(UiMoment.BURST_SECONDS, 0.4, "a burst lasts 0.4 s")
	assert_eq(UiMoment.FLASH_SECONDS, UiMoment.BURST_SECONDS, "its light all of it")
	assert_eq(UiMoment.POP, 1.08, "a small swell")
	assert_eq(UiMoment.POP_PEAK_SECONDS, 0.08, "at its biggest at 0.08 s")
	assert_eq(UiMoment.SPARKS, 6, "six sparks")
	assert_eq(UiMoment.SPARK_RISE, 10.0, "rising ten pixels")
	var made: Array[Control] = _bare_moment()
	var moment: UiMoment = made[0] as UiMoment
	var target: Control = made[1]
	await _painted_by(moment)
	moment.burst(target)
	assert_true(moment.is_bursting(target), "a burst starts")
	var heights: Array[float] = []
	var peak: float = 1.0
	var colours: Array[StringName] = [GOLD_HOT, UiColours.GOLD, GOLD_DIM]
	var elapsed: float = 0.0
	# One look in each third: the outline, then the sparks risen further each time.
	for at: float in [0.05, 0.2, 0.33]:
		while elapsed < at - 0.001:
			moment.advance(1.0 / 120.0)
			elapsed += 1.0 / 120.0
			peak = maxf(peak, moment.swell(target))
			assert_eq(target.scale, Vector2.ONE, "drawn larger, not scaled: the layout untouched")
		var third: int = clampi(int(at * 3.0 / UiMoment.BURST_SECONDS), 0, 2)
		var colour: Color = UiColours.colour(colours[third])
		var strokes: Array[Array] = await _painted_by(moment)
		assert_eq(strokes.size(), 4 + UiMoment.SPARKS, "%.2f s: an outline and six sparks" % at)
		assert_true(moment.is_flashing(target), "%.2f s: the outline shows" % at)
		var outline: Array[Array] = []
		for stroke: Array in strokes:
			assert_eq(stroke[1] as Color, colour, "%.2f s: every stroke %s" % [at, colours[third]])
			if (stroke[0] as Rect2).size != Vector2(2, 2):
				outline.append(stroke)
		assert_eq(outline.size(), 4, "%.2f s: four lines of the outline" % at)
		for line: Array in outline:
			var box: Rect2 = line[0]
			assert_eq(minf(box.size.x, box.size.y), 1.0, "%.2f s: one pixel wide" % at)
		var drawn_at: float = moment.swell(target)
		var swollen: Rect2 = Rect2(
			TARGET.get_center() - TARGET.size * drawn_at / 2.0, TARGET.size * drawn_at
		)
		var drawn: Rect2 = _bounds(outline)
		assert_lte(absf(drawn.position.x - swollen.position.x), 0.5, "%.2f s: on its edge" % at)
		assert_lte(absf(drawn.end.x - swollen.end.x), 0.5, "%.2f s: on its edge" % at)
		assert_lte(absf(drawn.position.y - swollen.position.y), 0.5, "%.2f s: on its top" % at)
		assert_lte(absf(drawn.end.y - swollen.end.y), 0.5, "%.2f s: on its foot" % at)
		var sparks: Array[Array] = _sparks(strokes)
		assert_eq(sparks.size(), UiMoment.SPARKS, "%.2f s: six sparks" % at)
		var xs: Array[float] = []
		var y: float = (sparks[0][0] as Rect2).get_center().y
		for spark: Array in sparks:
			var middle: Vector2 = (spark[0] as Rect2).get_center()
			xs.append(middle.x)
			assert_eq(middle.y, y, "%.2f s: the sparks in a row" % at)
		xs.sort()
		assert_gt(xs[0], TARGET.position.x, "%.2f s: over the control" % at)
		assert_lt(xs[-1], TARGET.end.x, "%.2f s: over the control" % at)
		for i: int in range(1, xs.size()):
			assert_almost_eq(xs[i] - xs[i - 1], TARGET.size.x / 6.0, 1.0, "evenly spaced")
		heights.append(TARGET.position.y - y)
	assert_almost_eq(peak, UiMoment.POP, 0.005, "it swells to 1.08")
	assert_true(heights[0] >= 0.0 and heights[0] < heights[1], "the sparks rise: %s" % [heights])
	assert_lt(heights[1], heights[2], "on up")
	assert_lte(heights[2], UiMoment.SPARK_RISE, "no more than ten")
	assert_gt(heights[2] - heights[1], -1.0, "easing out")
	assert_lt(heights[2] - heights[1], heights[1] - heights[0], "slowing as it goes")
	assert_almost_eq(moment.spark_reach(), heights[2], 1.0, "spark_reach() answers the rise")
	# The swell is over by 0.2 s and the burst by 0.4 s.
	var swell: Array[float] = []
	var made_again: Array[Control] = _bare_moment()
	var again: UiMoment = made_again[0] as UiMoment
	var other: Control = made_again[1]
	again.burst(other)
	for i: int in 39:
		again.advance(0.01)
		swell.append(again.swell(other))
	assert_almost_eq(swell[7], UiMoment.POP, 0.001, "at 0.08 s, 1.08")
	assert_almost_eq(swell[19], 1.0, 0.001, "back at its size by 0.2 s")
	assert_eq(swell[21], 1.0, "and stays so")
	assert_true(again.is_flashing(other), "still lit at 0.39 s")
	again.advance(0.02)
	assert_false(again.is_bursting(other), "over at 0.4 s")
	assert_false(again.is_flashing(other), "and dark")
	assert_eq(again.swell(other), 1.0, "drawn at its own size")
	assert_eq(other.scale, Vector2.ONE, "its scale never changed")
	assert_eq(await _painted_by(again), [] as Array[Array], "nothing drawn after it")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_level_is_the_frames_own() -> void:
	var main: Main = _quiet_main()
	var moment: UiMoment = main.ui.moment
	var frames: Array[HeroFrameView] = [main.hud.frames[0], main.hud.frames[2]]
	var handed: int = moment.swells_set
	for frame: HeroFrameView in frames:
		_emit(main, SimEvent.Kind.LEVEL_UP, frame.hero_id, frame.hero_id, 5)
	_frame(main, 0)
	for frame: HeroFrameView in frames:
		assert_true(moment.is_bursting(frame), "%s: its sparks" % frame.name)
		assert_false(moment.is_flashing(frame), "%s: no outline over its border" % frame.name)
		assert_gt(frame.shown.level_pulse(), 0.0, "%s: the frame's own flash" % frame.name)
		assert_gt(frame.level_step, 0.0, "%s: the level steps up" % frame.name)
	for i: int in 6:
		_frame(main, 0)
		for frame: HeroFrameView in frames:
			assert_eq(moment.swell(frame), 1.0, "%s: no swell" % frame.name)
			assert_eq(frame.scale, Vector2.ONE, "%s: nor a scale" % frame.name)
	assert_eq(moment.swells_set, handed, "no transform set on a frame")
	var strokes: Array[Array] = await _painted_by(moment)
	assert_eq(strokes.size(), 2 * UiMoment.SPARKS, "six sparks each and nothing else")
	assert_eq(_sparks(strokes).size(), strokes.size(), "every stroke a spark")
	for frame: HeroFrameView in frames:
		var box: Rect2 = _rect_in(moment, frame)
		var over: int = 0
		for spark: Array in strokes:
			var middle: Vector2 = (spark[0] as Rect2).get_center()
			if middle.x > box.position.x and middle.x < box.end.x:
				over += 1
				assert_lt(middle.y, box.position.y, "%s: above its top" % frame.name)
		assert_eq(over, UiMoment.SPARKS, "%s: shows its own six" % frame.name)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_banner_is_a_plate() -> void:
	var main: Main = _quiet_main()
	var moment: UiMoment = main.ui.moment
	moment.announce(&"sharp_blades", "Sharp Blades, rank 5", "+25% damage and healing")
	moment.advance(0.0)
	moment.advance(0.3)
	var banner: Panel = moment.banner
	assert_true(banner.is_visible_in_tree(), "a banner shows")
	assert_eq(banner.theme_type_variation, UiTheme.FRAME, "a plate of the frame")
	assert_true(banner.get_theme_stylebox(&"panel") is UiTheme.PanelBox, "the frame's box")
	assert_false(banner.has_theme_stylebox_override(&"panel"), "no box of its own")
	await _painted_by(moment)
	var strokes: Array[Array] = await PaintedStrokes.of(banner)
	var gold: Array[Rect2] = []
	for stroke: Array in strokes:
		if (stroke[1] as Color) == UiColours.colour(UiColours.GOLD):
			gold.append(stroke[0] as Rect2)
	assert_eq(
		gold,
		[Rect2(1, 1, 2, banner.size.y - 2)] as Array[Rect2],
		"a 2-pixel gold line down its left edge, inside the border"
	)
	var picture: Rect2 = Rect2(moment.banner_picture.position, moment.banner_picture.size)
	assert_eq(picture.size, Vector2(48, 48), "the picture at three times, as now")
	var frame: Panel = moment.banner_picture_frame
	assert_eq(Rect2(frame.position, frame.size), picture.grow(2.0), "a box 2 pixels larger")
	var box: StyleBoxFlat = frame.get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(box.bg_color, UiColours.colour(UiColours.MID), "on mid")
	assert_eq(box.border_color, UiColours.colour(UiColours.EDGE), "in an edge line")
	assert_eq(box.border_width_left, 1, "one pixel")
	assert_eq(_colour(moment.banner_headline), UiColours.colour(UiColours.BONE), "bone")
	assert_eq(moment.banner_headline.get_theme_font(&"font"), UiText.font(true), "bold")
	assert_eq(_colour(moment.banner_line), UiColours.colour(UiColours.SOFT), "a soft line")
	assert_eq(moment.banner_line.get_theme_font(&"font"), UiText.font(), "plain")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_banner_arrives_and_leaves() -> void:
	var main: Main = _quiet_main()
	var moment: UiMoment = main.ui.moment
	var banner: Panel = moment.banner
	UiWindow.eases = true
	moment.announce(&"sharp_blades", "Sharp Blades, rank 5", "+25% damage and healing")
	moment.announce(&"fat_purse", "Fat Purse, rank 1", "+5% gold from kills")
	moment.advance(0.0)
	assert_true(banner.visible, "it arrives")
	assert_eq(moment.banner_raised_by, UiWindow.RISE, "drawn RISE above its place")
	assert_eq(banner.modulate.a, 0.0, "at 0 alpha")
	var place: Rect2 = Rect2(banner.position, banner.size)
	var raised: Array[float] = [moment.banner_raised_by]
	var alphas: Array[float] = [banner.modulate.a]
	for i: int in 6:
		moment.advance(UiWindow.OPEN_SECONDS / 6.0)
		raised.append(moment.banner_raised_by)
		alphas.append(banner.modulate.a)
		assert_eq(Rect2(banner.position, banner.size), place, "its layout does not move")
	assert_eq(raised[-1], 0.0, "at its place by OPEN_SECONDS")
	assert_eq(alphas[-1], 1.0, "whole")
	for i: int in range(1, raised.size()):
		assert_lte(raised[i], raised[i - 1], "coming down")
		assert_gt(alphas[i], alphas[i - 1], "and clearing")
	assert_gt(alphas[1], 1.0 / 6.0 + 0.05, "eased out: quick at first")
	for each: float in raised:
		assert_eq(each, roundf(each), "in whole pixels")
	moment.advance(UiMoment.BANNER_SECONDS)
	assert_eq(moment.shown_headline(), "", "its time over, it is going")
	assert_true(banner.visible, "fading")
	assert_eq(Rect2(banner.position, banner.size), place, "in place")
	moment.advance(UiWindow.CLOSE_SECONDS / 2.0)
	assert_almost_eq(banner.modulate.a, 0.5, 0.26, "half faded")
	assert_eq(moment.banner_raised_by, 0.0, "fading where it stands")
	assert_eq(moment.waiting(), 1, "the next waits for it")
	moment.advance(UiWindow.CLOSE_SECONDS / 2.0 + 0.001)
	moment.advance(0.0)
	assert_eq(moment.shown_headline(), "Fat Purse, rank 1", "then the next arrives")
	assert_eq(moment.banner_raised_by, UiWindow.RISE, "from above")
	moment.advance(0.5)
	_click_ui(main.ui, banner.get_global_rect().get_center())
	moment.advance(0.0)
	assert_eq(moment.shown_headline(), "Fat Purse, rank 1", "a click leaves it be")
	moment.advance(UiMoment.BANNER_SECONDS)
	assert_true(banner.visible, "its time over, it fades")
	moment.advance(UiWindow.CLOSE_SECONDS + 0.001)
	assert_false(banner.visible, "gone")
	# With eases off it shows and goes at once.
	UiWindow.eases = false
	moment.announce(&"power", "At once", "a line")
	moment.advance(0.0)
	assert_eq(banner.modulate.a, 1.0, "eases off: whole at once")
	assert_eq(moment.banner_raised_by, 0.0, "in its place")
	moment.advance(UiMoment.BANNER_SECONDS)
	assert_false(banner.visible, "and gone at once")
	# A catch-up drops a banner mid-arrival, its transform put back: the next is at its place.
	UiWindow.eases = true
	moment.announce(&"power", "Dropped", "a line")
	moment.advance(0.0)
	moment.advance(UiWindow.OPEN_SECONDS / 3.0)
	assert_gt(moment.banner_raised_by, 0.0, "arriving, above its place")
	for i: int in World.STALL_TICKS + 2:
		main.simulation.step()
	main.world.sync(STEP)
	assert_true(main.world.catching_up(), "a catch-up")
	moment.advance(STEP)
	assert_false(banner.visible, "the banner dropped")
	assert_eq(moment.banner_raised_by, 0.0, "its transform put back at its place")
	_frame(main, 0)
	UiWindow.eases = false
	moment.announce(&"power", "Next", "a line")
	moment.advance(0.0)
	assert_eq(moment.shown_headline(), "Next", "the next shows")
	assert_eq(moment.banner_raised_by, 0.0, "drawn at its place")


# --- R5 ------------------------------------------------------------------------


func test_r5_gold_is_felt_at_the_purse() -> void:
	assert_eq(Purse.LAND_SECONDS, 0.12, "a landing lasts 0.12 s")
	var main: Main = _quiet_main()
	var hud: Hud = main.hud
	var purse: Purse = hud.purse
	main.simulation.party.gold += 5
	_frame(main, 0)
	var coin_rest: float = purse.coin_icon.position.y
	var count_rest: float = purse.gold_label.position.y
	assert_eq(_colour(purse.gold_label), UiColours.colour(UiColours.GOLD), "gold at rest")
	main.effects.coin_collected.emit(5)
	assert_true(purse.is_landing(&""), "a coin lands")
	assert_eq(purse.coin_icon.position.y, coin_rest - 1.0, "the coin a pixel up")
	assert_eq(purse.gold_label.position.y, count_rest, "the count where it was")
	assert_eq(_colour(purse.gold_label), UiColours.colour(GOLD_HOT), "in gold_hot")
	hud.advance(0.1)
	main.effects.coin_collected.emit(0)
	hud.advance(0.1)
	assert_true(purse.is_landing(&""), "another starts it again")
	assert_eq(purse.coin_icon.position.y, coin_rest - 1.0, "still up")
	hud.advance(0.03)
	assert_false(purse.is_landing(&""), "over 0.12 s after the last")
	assert_eq(purse.coin_icon.position.y, coin_rest, "the coin back")
	assert_eq(_colour(purse.gold_label), UiColours.colour(UiColours.GOLD), "the count gold")
	# A resource's icon lands at its own count.
	var clay: StringName = &"clay"
	main.simulation.party.set_resource(clay, 3)
	purse.catch_up()
	_frame(main, 0)
	var icon_rest: float = purse.icons[clay].position.y
	var index: int = Content.resource_ids().find(clay)
	main.effects.resource_effects.resource_collected.emit(index, 1)
	assert_false(purse.is_landing(clay), "a count added with no icon arriving is no landing")
	# A drop over a hero: its icon flies to the purse and lands.
	var hero_id: int = main.simulation.party.heroes[0].id
	main.simulation.party.set_resource(clay, 4)
	_emit(main, SimEvent.Kind.RESOURCE_GAINED, hero_id, index, 1)
	assert_false(main.effects.resource_effects.live_icons().is_empty(), "an icon flies")
	var landed: bool = false
	for i: int in 600:
		_frame(main, 0)
		if purse.is_landing(clay):
			landed = true
			break
	assert_true(landed, "an icon lands")
	assert_eq(purse.icons[clay].position.y, icon_rest - 1.0, "its icon a pixel up")
	assert_eq(_colour(purse.labels[clay]), UiColours.colour(UiColours.BONE), "its count bone")
	assert_false(purse.is_landing(&""), "the gold's apart")
	hud.advance(Purse.LAND_SECONDS + 0.01)
	assert_eq(purse.icons[clay].position.y, icon_rest, "back")
	# A count that shows none yet, faint, lands in bone and goes back to faint.
	var other: StringName = &""
	for id: StringName in Content.resource_ids():
		if id != clay and main.simulation.party.resource(id) == 0:
			other = id
			break
	assert_ne(other, &"", "a resource the party has none of")
	main.simulation.party.set_resource(other, 2)
	hud.advance(STEP)
	assert_true(purse.labels[other].visible, "its count shows")
	assert_eq(purse.shown(other), 0, "showing none yet")
	assert_eq(_colour(purse.labels[other]), UiColours.colour(UiColours.FAINT), "faint")
	purse.landed(other)
	assert_eq(_colour(purse.labels[other]), UiColours.colour(UiColours.BONE), "lands in bone")
	hud.advance(Purse.LAND_SECONDS + 0.01)
	assert_eq(purse.shown(other), 0, "still showing none")
	assert_eq(_colour(purse.labels[other]), UiColours.colour(UiColours.FAINT), "faint again")
	# Nothing for a stale coin: a stall's frame, in the game's order. The world catches up and
	# counts in the coins of what happened meanwhile; then the HUD sees the stall.
	purse.landed()
	for i: int in World.STALL_TICKS + 2:
		main.simulation.step()
	main.world.sync(STEP)
	assert_true(main.world.catching_up(), "a catch-up")
	var stale := SimEvent.new(SimEvent.Kind.GOLD_GAINED, 0, 0, 0, 7)
	main.simulation.party.gold += 7
	main.world.sim_event.emit(stale)
	var stale_clay := SimEvent.new(SimEvent.Kind.RESOURCE_GAINED, 0, 0, index, 2)
	main.simulation.party.set_resource(clay, main.simulation.party.resource(clay) + 2)
	main.world.sim_event.emit(stale_clay)
	assert_false(purse.is_landing(clay), "nothing for a stale drop")
	main.effects.advance(STEP)
	hud.advance(STEP)
	assert_false(purse.is_landing(&""), "nothing for a coin of a stale event, nor one running")
	assert_eq(purse.coin_icon.position.y, coin_rest, "the coin at rest when the frame is drawn")
	assert_eq(_colour(purse.gold_label), UiColours.colour(UiColours.GOLD), "the count gold")


# --- R6 ------------------------------------------------------------------------


func test_r6_nothing_drawn_after() -> void:
	var made: Array[Control] = _bare_moment()
	var moment: UiMoment = made[0] as UiMoment
	var target: Control = made[1]
	await _painted_by(moment)
	var draws: Array[int] = _times_drawn(moment)
	var target_draws: Array[int] = _times_drawn(target)
	for i: int in 60:
		moment.advance(STEP)
		await get_tree().process_frame
	assert_eq(draws[0], 0, "no burst: not drawn in 60 frames")
	moment.burst(target)
	await get_tree().process_frame
	assert_eq(draws[0], 1, "a burst shows as it starts, before the moment moves on")
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	UiBar.recording = true
	var looks: Array[String] = []
	var frames: int = 0
	while moment.is_bursting(target):
		var before: int = draws[0]
		var from: int = UiBar.painted.size()
		var scale: float = moment.swell(target)
		await get_tree().process_frame
		frames += 1
		if draws[0] > before:
			var look: String = "%s %s" % [scale, UiBar.painted.slice(from)]
			look += " %s" % [UiBar.painted_colours.slice(from)]
			assert_false(looks.has(look), "frame %d: redrawn only for a change" % frames)
			looks.append(look)
		moment.advance(STEP)
	UiBar.recording = false
	assert_gt(looks.size(), 8, "redrawn as it changes")
	assert_lt(looks.size(), frames, "but not every frame")
	assert_eq(target_draws[0], 0, "the control is not drawn again")
	await get_tree().process_frame
	var after: int = draws[0]
	for i: int in 60:
		moment.advance(STEP)
		await get_tree().process_frame
	assert_eq(draws[0], after, "over: not drawn in 60 frames")
	# The purse: drawn nothing after a landing, nothing while still.
	var main: Main = _quiet_main()
	var purse: Purse = main.hud.purse
	var layouts: int = purse.layouts
	main.simulation.party.gold += 5
	main.effects.coin_collected.emit(5)
	var text: String = purse.gold_label.text
	main.hud.advance(STEP)
	main.hud.advance(Purse.LAND_SECONDS)
	assert_false(purse.is_landing(&""), "landed")
	assert_eq(purse.layouts, layouts, "a landing lays nothing out")
	assert_eq(purse.gold_label.text, text, "nor words anything")
	await get_tree().process_frame
	await get_tree().process_frame
	var purse_draws: Array[int] = _times_drawn(purse)
	var parts: Array[Array] = [purse_draws]
	for child: Node in purse.get_children():
		parts.append(_times_drawn(child as CanvasItem))
	var still: Array[int] = _times_drawn(main.ui.moment)
	for i: int in 60:
		main.hud.advance(STEP)
		main.ui.moment.advance(STEP)
		await get_tree().process_frame
	var drawn: int = 0
	for count: Array in parts:
		drawn += count[0] as int
	assert_eq(drawn, 0, "the purse is not drawn in 60 still frames")
	assert_eq(still[0], 0, "nor the moment")


# --- R7 ------------------------------------------------------------------------


func test_r7_both_rooms() -> void:
	for room: Vector2i in ROOMS:
		var what: String = "%s" % room
		var main: Main = _quiet_main(room)
		var moment: UiMoment = main.ui.moment
		var frame: HeroFrameView = _rightmost_frame(main)
		_emit(main, SimEvent.Kind.LEVEL_UP, frame.hero_id, frame.hero_id, 5)
		var inside: Rect2 = Rect2(Vector2.ZERO, Vector2(room))
		for at: int in 4:
			for i: int in 5:
				_frame(main, 0)
			var strokes: Array[Array] = await _painted_by(moment)
			assert_eq(strokes.size(), UiMoment.SPARKS, "%s: the frame's six sparks" % what)
			for stroke: Array in strokes:
				assert_true(inside.encloses(stroke[0] as Rect2), "%s: inside the room" % what)
		moment.announce(
			&"sharp_blades",
			"Sharp Blades, rank 5, and a headline long enough to need shortening here",
			"A line long enough to wrap to a second line and then on past it into a third one"
		)
		moment.advance(0.0)
		moment.advance(0.5)
		var box: Rect2 = moment.banner.get_global_rect()
		var hud: Hud = main.hud
		for piece: Control in [hud.place_panel, hud.goals_view, hud.ladder, hud.boss_bar]:
			assert_false(box.intersects(piece.get_global_rect()), "%s: clear of %s" % [what, piece])
		main.free()
