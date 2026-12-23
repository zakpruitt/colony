extends "res://tests/acceptance/frame_061_test_base.gd"
## Spec 301, the boss bar tells the fight: the time a guardian's fight has left as a line under its
## bar, where its health has to be by now as a notch on the bar, both in words in the tooltip, and
## the end of a fight that ran out of time marked.

## Seconds that bring the bar, its trail and any flash to rest.
const REST: float = 1.0

## The ticks a fight lasts at most.
var _limit: int = Combatant.seconds_to_ticks(Expedition.BATTLE_LIMIT_SECONDS)


## A guardian's fight with the frame's own clocks stopped, so only the test moves it: null when it
## never began.
func _still_fight(room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _in_fight(room)
	assert_not_null(main, "a guardian's fight begins")
	if main != null:
		main.ui.set_process(false)
	return main


## Puts [param main]'s fight [param tick] ticks in with the guardian at [param share] of its
## health, and lets the bar come to rest.
func _set_fight_at(main: Main, tick: int, share: float) -> void:
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	main.simulation.expedition.battle.tick = tick
	guardian.health = roundi(guardian.max_health * share)
	main.hud.boss_bar.advance(REST)


## The strokes of [param strokes] inside [param room].
static func _strokes_within(strokes: Array[Array], room: Rect2) -> Array[Array]:
	var found: Array[Array] = []
	for stroke: Array in strokes:
		var rect: Rect2 = stroke[0]
		if room.encloses(rect):
			found.append(stroke)
	return found


## What stands over the time line's track: [its width, its colour], or [0, clear] when the line
## is empty. The track is always painted first.
func _time_line(bar: BossBarView) -> Array:
	var strokes: Array[Array] = _strokes_within(await _strokes_of(bar), bar.time_rect())
	assert_gt(strokes.size(), 0, "the line's track is painted")
	if strokes.is_empty():
		return [-1.0, Color.TRANSPARENT]
	assert_eq(
		strokes[0],
		[bar.time_rect(), UiColours.colour(UiColours.MID)],
		"its track first, the whole line"
	)
	assert_lte(strokes.size(), 2, "then one fill")
	if strokes.size() < 2:
		return [0.0, Color.TRANSPARENT]
	var fill: Rect2 = strokes[1][0]
	assert_eq(fill.position, bar.time_rect().position, "the fill from the line's left end")
	return [fill.size.x, strokes[1][1]]


func _line_width(bar: BossBarView) -> float:
	var line: Array = await _time_line(bar)
	return line[0]


func _line_colour(bar: BossBarView) -> Color:
	var line: Array = await _time_line(bar)
	return line[1]


## The notch among [param strokes]: the strokes one pixel wide and taller than the bar.
func _notches(bar: BossBarView, strokes: Array[Array]) -> Array[Array]:
	var found: Array[Array] = []
	for stroke: Array in strokes:
		var rect: Rect2 = stroke[0]
		if rect.size.x == 1.0 and rect.size.y > bar.bar_rect().size.y:
			found.append(stroke)
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_the_time_left_is_on_the_plate() -> void:
	assert_eq(_limit, 900, "(a fight lasts 90 seconds of game time)")
	for room: Vector2i in ROOMS:
		var main: Main = _still_fight(room)
		if main == null:
			continue
		var bar: BossBarView = main.hud.boss_bar
		var line: Rect2 = bar.time_rect()
		assert_eq(line.size, Vector2(bar.bar_rect().size.x, 2.0), "2 tall, as wide as the bar")
		assert_eq(line.position.x, bar.bar_rect().position.x, "under it")
		assert_gte(line.position.y, bar.bar_rect().end.y, "below the bar")
		assert_lt(line.end.y, bar.size.y - 1.0, "inside the plate")
		assert_between(bar.size.y, 31.0, 34.0, "the plate no more than 4 taller")
		assert_eq(bar.position.y, HudFrame.FRAME_TOP, "in its place")
		_set_fight_at(main, 0, 1.0)
		assert_eq(bar.time_left_share(), 1.0, "all the time left as it begins")
		assert_eq(
			await _time_line(bar), [line.size.x, UiColours.colour(UiColours.FAINT)], "full, faint"
		)
		_set_fight_at(main, _limit / 2, 1.0)
		assert_eq(bar.time_left_share(), 0.5, "half")
		var half: Array = [roundf(line.size.x / 2.0), UiColours.colour(UiColours.FAINT)]
		assert_eq(await _time_line(bar), half, "half full, still faint")
		main.free()
	var last: Main = _still_fight()
	if last == null:
		return
	var plate: BossBarView = last.hud.boss_bar
	to_blink_dim()
	_set_fight_at(last, _limit * 3 / 4 - 1, 1.0)
	assert_eq(await _line_colour(plate), UiColours.colour(UiColours.FAINT), "faint over a quarter")
	_set_fight_at(last, _limit * 3 / 4, 1.0)
	assert_eq(
		await _line_colour(plate), UiColours.colour(UiColours.GOLD), "gold for the last quarter"
	)
	_set_fight_at(last, _limit * 9 / 10 - 1, 1.0)
	assert_eq(
		await _line_colour(plate), UiColours.colour(UiColours.GOLD), "not blinking before the tenth"
	)
	_set_fight_at(last, _limit * 9 / 10, 1.0)
	var dim: Color = UiColours.over(UiColours.GOLD, FramePiece.DIM_SHARE, UiColours.MID)
	assert_eq(await _line_colour(plate), dim, "in the last tenth it dims")
	to_blink_whole()
	plate.advance(0.0)
	assert_eq(
		await _line_colour(plate), UiColours.colour(UiColours.GOLD), "and is whole again: a blink"
	)
	_set_fight_at(last, _limit, 1.0)
	assert_eq(plate.time_left_share(), 0.0, "none at the limit")
	assert_eq(await _line_width(plate), 0.0, "nothing left of the line")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_pace_is_on_the_bar() -> void:
	var main: Main = _still_fight()
	if main == null:
		return
	var bar: BossBarView = main.hud.boss_bar
	var rect: Rect2 = bar.bar_rect()
	var tone: DeepglowTone = UiColours.of_area(main.simulation.expedition.place)
	# None in the first tenth, however far behind.
	_set_fight_at(main, _limit / 10 - 1, 1.0)
	var strokes: Array[Array] = await _strokes_of(bar)
	assert_eq(_in_colour(strokes, tone.colour).size(), 1, "(the bar is recorded)")
	assert_eq(_notches(bar, strokes).size(), 0, "no notch in the first tenth")
	assert_eq(_in_colour(strokes, tone.dim).size(), 0, "nor a stretch")
	# Ahead at three times: a faint notch where an even fall would be.
	for tenths: int in [1, 5, 8]:
		var pace: float = 1.0 - tenths / 10.0
		_set_fight_at(main, _limit * tenths / 10, pace - 0.05)
		assert_almost_eq(bar.pace_share(), pace, 0.0001, "an even fall, %d tenths in" % tenths)
		strokes = await _strokes_of(bar)
		var notches: Array[Array] = _notches(bar, strokes)
		assert_eq(notches.size(), 1, "one notch at %d tenths" % tenths)
		if notches.size() == 1:
			var notch: Rect2 = notches[0][0]
			assert_eq(notch.position.x, rect.position.x + roundf(rect.size.x * pace), "its place")
			assert_lte(notch.position.y, rect.position.y, "across the bar's top")
			assert_gte(notch.end.y, rect.end.y, "and its foot")
			assert_eq(notches[0], [notch, UiColours.colour(UiColours.FAINT)], "faint: ahead")
		assert_eq(_in_colour(strokes, tone.dim).size(), 0, "no stretch while ahead")
	# Behind: gold, and the shortfall in the light's dim from the notch to the health's end.
	_set_fight_at(main, _limit / 2, 0.8)
	strokes = await _strokes_of(bar)
	var gold: Array[Array] = _notches(bar, strokes)
	var stretch: Array[Array] = _in_colour(strokes, tone.dim)
	assert_eq(gold.size(), 1, "one notch behind")
	assert_eq(stretch.size(), 1, "one stretch behind")
	if gold.size() == 1 and stretch.size() == 1:
		var at: Rect2 = gold[0][0]
		var short: Rect2 = stretch[0][0]
		assert_eq(gold[0], [at, UiColours.colour(UiColours.GOLD)], "gold: behind")
		assert_eq(short.position, Vector2(at.end.x, rect.position.y), "from the notch")
		assert_eq(short.size.y, rect.size.y, "the bar's height")
		var health_end: float = rect.position.x + roundf(rect.size.x * 0.8)
		assert_eq(short.end.x, health_end - 1.0, "to the health's end, its white edge")
		assert_has(
			strokes,
			[
				Rect2(health_end - 1.0, rect.position.y, 1.0, rect.size.y),
				UiColours.colour(UiColours.WHITE)
			],
			"which still leads it"
		)
	# A hit still flashes the whole bar.
	_emit(main, SimEvent.Kind.HIT, -1, CombatEffects.battle_guardian(main.simulation).id, 1)
	strokes = await _strokes_of(bar)
	assert_eq(_in_colour(strokes, tone.dim).size(), 0, "a hit's flash is whole")
	assert_eq(_notches(bar, strokes).size(), 1, "the notch over it")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_number_says_it_too() -> void:
	var main: Main = _still_fight()
	if main == null:
		return
	var bar: BossBarView = main.hud.boss_bar
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	guardian.max_health = 10_000
	# Just begun: 30 ticks in, 87 game seconds left, 58 on the wall.
	_set_fight_at(main, 30, 1.0)
	assert_eq(
		_tip_lines(main), [BossBarView.TIP, "58 s of the fight left"], "just begun: the time only"
	)
	# Ahead: 60% lost in 450 ticks falls at 750, 150 ticks early, which is 10 real seconds.
	_set_fight_at(main, 450, 0.4)
	assert_eq(
		_tip_lines(main),
		[BossBarView.TIP, "30 s of the fight left", "On pace to win with 10 s to spare"],
		"ahead"
	)
	# Behind: 40% lost in 450 ticks is 80% by the limit.
	_set_fight_at(main, 450, 0.6)
	assert_eq(
		_tip_lines(main),
		[
			BossBarView.TIP,
			"30 s of the fight left",
			"Too slow: at this rate it lives with 20% left"
		],
		"behind"
	)
	_set_fight_at(main, 450, 1.0)
	var unhurt: String = "Too slow: at this rate it lives with 100% left"
	assert_eq(_tip_lines(main)[2], unhurt, "unhurt")
	# A hair behind never reads as beaten.
	_set_fight_at(main, 450, 0.5001)
	assert_eq(_tip_lines(main)[2], "Too slow: at this rate it lives with 1% left", "never 0%")
	# The real tooltip shows it, and inside the room.
	var shown: String = _rest_on(main, bar)
	assert_eq(shown, "\n".join(PackedStringArray(_tip_lines(main))), "on screen")
	var box: Rect2 = main.hud.frame_tip.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, Vector2(ROOM_LARGE)).encloses(box), "inside the room")
	assert_false(box.intersects(bar.get_global_rect()), "clear of the plate")


## The lines of the boss bar's tooltip now.
func _tip_lines(main: Main) -> Array[String]:
	var lines: Array[String] = []
	lines.assign(main.hud.frame_tip.text_for(main.hud.boss_bar).split("\n"))
	return lines


# --- R4 ------------------------------------------------------------------------


func test_r4_the_end_is_marked() -> void:
	var main: Main = _still_fight()
	if main == null:
		return
	var bar: BossBarView = main.hud.boss_bar
	var battle: Battle = main.simulation.expedition.battle
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	guardian.max_health = 1_000_000
	_set_fight_at(main, _limit - 5, 0.6)
	for i: int in 10:
		if main.simulation.expedition.battle == null:
			break
		for hero: Combatant in battle.heroes:
			hero.health = hero.max_health
		main.simulation.step()
		main.world.sync(STEP)
		if main.simulation.expedition.battle != null:
			guardian.health = 600_000
		bar.advance(STEP)
	assert_eq(battle.tick, _limit, "the fight ran to the limit")
	assert_eq(guardian.health, guardian.max_health, "(the guardian healed)")
	assert_false(bar.is_showing(), "the fight is over")
	assert_eq(bar.time_left_share(), 0.0, "no fight, no time")
	assert_eq(bar.pace_share(), 1.0, "nor a pace")
	var whole: float = bar.time_rect().size.x
	assert_eq(
		await _time_line(bar), [whole, UiColours.colour(UiColours.WHITE)], "the line flashes white"
	)
	assert_eq(bar.shown_alpha(), 1.0, "before the plate fades")
	bar.advance(BossBarView.FLASH_SECONDS / 2.0)
	assert_eq(bar.shown_alpha(), 1.0, "whole until the flash is over")
	bar.advance(BossBarView.FLASH_SECONDS / 2.0 + 0.001)
	assert_eq(await _line_width(bar), 0.0, "then empty: once")
	bar.advance(BossBarView.HIDE_SECONDS / 2.0)
	assert_between(bar.shown_alpha(), 0.01, 0.99, "the plate fading")
	assert_almost_eq(bar.shown_fraction(), 0.6, 0.001, "the bar at the last health seen")
	assert_eq(bar.health_label.text, "600,000", "and its number")
	var strokes: Array[Array] = await _strokes_of(bar)
	var tone: DeepglowTone = UiColours.of_area(main.simulation.expedition.place)
	assert_eq(_notches(bar, strokes).size(), 1, "the notch stays")
	assert_eq(_in_colour(strokes, tone.dim).size(), 1, "and the stretch")
	bar.advance(BossBarView.HIDE_SECONDS)
	assert_false(bar.visible, "then gone")
	main.free()

	# A guardian killed, and an earlier wipe: the line stops where it is and never flashes.
	for wiped: bool in [false, true]:
		var what: String = "wiped" if wiped else "killed"
		var other: Main = _still_fight()
		if other == null:
			continue
		var plate: BossBarView = other.hud.boss_bar
		_set_fight_at(other, _limit / 2 - 1, 0.7)
		var foe: Combatant = CombatEffects.battle_guardian(other.simulation)
		var fought: Battle = other.simulation.expedition.battle
		for fighter: Combatant in fought.heroes if wiped else fought.monsters:
			fighter.health = 0
		if not wiped:
			foe.state = Combatant.State.DEAD
		other.simulation.step()
		assert_null(other.simulation.expedition.battle, "%s: the fight is over" % what)
		plate.advance(STEP)
		var stopped: Array = [
			roundf(plate.time_rect().size.x / 2.0), UiColours.colour(UiColours.FAINT)
		]
		assert_eq(await _time_line(plate), stopped, "%s: the line stops, no flash" % what)
		# On a kill the bar empties before the plate goes; a held one is at rest already.
		plate.advance(BossBarView.HIDE_SECONDS / 2.0 if wiped else REST)
		var held: float = 0.7 if wiped else 0.0
		assert_almost_eq(plate.shown_fraction(), held, 0.001, "%s: the last health" % what)
		assert_eq(await _time_line(plate), stopped, "%s: still there" % what)
		plate.advance(BossBarView.HIDE_SECONDS)
		assert_false(plate.visible, "%s: gone" % what)
		other.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_still_cheap_still_exact() -> void:
	var main: Main = _still_fight()
	if main == null:
		return
	var bar: BossBarView = main.hud.boss_bar
	# A second of a fight in which nobody is hurt: 60 frames, 15 ticks.
	_set_fight_at(main, 300, 0.9)
	await _frames()
	var before: int = bar.draws
	var pixels: int = 0
	var shown: int = roundi(bar.time_rect().size.x * bar.time_left_share())
	for i: int in 60:
		if i % 4 == 3:
			main.simulation.expedition.battle.tick += 1
		UiBar.tick(STEP)
		bar.advance(STEP)
		var now: int = roundi(bar.time_rect().size.x * bar.time_left_share())
		pixels += 1 if now != shown else 0
		shown = now
		await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(pixels, 0, "(the line moved)")
	assert_between(bar.draws - before, 1, pixels, "drawn only as a pixel moves")
	# It moves only in advance.
	main.simulation.expedition.battle.tick = 700
	await _frames()
	before = bar.draws
	await _frames()
	assert_eq(bar.draws, before, "nothing moves by itself")
	# A stall: one advance shows the present.
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	guardian.health = roundi(guardian.max_health * 0.5)
	bar.advance(STEP)
	bar.catch_up()
	assert_almost_eq(bar.shown_fraction(), 0.5, 0.001, "the bar at the present")
	var width: float = roundf(bar.time_rect().size.x * 200.0 / 900.0)
	assert_eq(await _time_line(bar), [width, UiColours.colour(UiColours.GOLD)], "and the line")
	# A fight that ran out of time in a stall is simply gone.
	main.simulation.expedition.battle.tick = _limit - 1
	main.simulation.step()
	assert_null(main.simulation.expedition.battle, "(over)")
	bar.advance(STEP)
	bar.catch_up()
	assert_false(bar.visible, "gone at once")
