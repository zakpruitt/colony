extends FrameFixture
## Spec 301, the boss bar tells the fight. The line of the time left, the pace and their words (its
## R1 to R3) went with the clock: test_395's R6 has what stands there. What it asks of the fight's
## end and of the bar's cost stays.

## Seconds that bring the bar, its trail and any flash to rest.
const REST: float = 1.0
const MOST: int = 1_000_000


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


# --- R4 ------------------------------------------------------------------------


func test_r4_the_end_holds_the_last_health_seen() -> void:
	for how: String in ["cut off", "wiped", "killed"]:
		var main: Main = _still_fight()
		if main == null:
			continue
		var bar: BossBarView = main.hud.boss_bar
		var fought: Battle = main.simulation.expedition.battle
		var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
		guardian.max_health = MOST
		_set_fight_at(main, Battle.MAX_TICKS - 1 if how == "cut off" else 450, 0.6)
		for hero: Combatant in fought.heroes:
			hero.health = 0 if how == "wiped" else hero.max_health
		if how == "killed":
			guardian.health = 0
			guardian.state = Combatant.State.DEAD
		main.simulation.step()
		assert_null(main.simulation.expedition.battle, "%s: the fight is over" % how)
		bar.advance(STEP)
		assert_false(bar.is_showing(), "%s: the bar knows" % how)
		assert_eq(bar.shown_alpha(), 1.0, "%s: the plate still whole" % how)
		var held: float = 0.0
		if how != "killed":
			assert_eq(guardian.health, MOST, "(%s: the guardian healed)" % how)
			held = 0.6
			assert_eq(bar.health_label.text, "600,000", "%s: the number as last seen" % how)
		# On a kill the bar empties before the plate goes; a held one is at rest already.
		bar.advance(REST if how == "killed" else STEP)
		bar.advance(BossBarView.HIDE_SECONDS / 2.0)
		assert_between(bar.shown_alpha(), 0.01, 0.99, "%s: the plate fading" % how)
		assert_almost_eq(bar.shown_fraction(), held, 0.001, "%s: the last health" % how)
		bar.advance(BossBarView.HIDE_SECONDS)
		assert_false(bar.visible, "%s: then gone" % how)
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_still_cheap_still_exact() -> void:
	var main: Main = _still_fight()
	if main == null:
		return
	var bar: BossBarView = main.hud.boss_bar
	var guardian: Combatant = CombatEffects.battle_guardian(main.simulation)
	guardian.max_health = MOST
	# A second of a fight in which nobody is hurt, and blows of less than a pixel in it.
	_set_fight_at(main, 320, 0.9)
	await _frames()
	var before: int = bar.draws
	for i: int in 60:
		if i % 4 == 3:
			main.simulation.expedition.battle.tick += 1
			guardian.health -= 1
		UiBar.tick(STEP)
		bar.advance(STEP)
		await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(bar.health_label.text, "899,985", "(it followed)")
	assert_eq(bar.draws, before, "drawn only as a pixel moves")
	# It moves only in advance.
	guardian.health = MOST / 2
	await _frames()
	assert_eq(bar.draws, before, "nothing moves by itself")
	# A stall: one advance shows the present.
	bar.advance(STEP)
	bar.catch_up()
	assert_almost_eq(bar.shown_fraction(), 0.5, 0.001, "the bar at the present")
	await _frames()
	assert_gt(bar.draws, before, "drawn")
	# A fight lost in a stall is simply gone.
	main.simulation.expedition.battle.tick = Battle.MAX_TICKS - 1
	main.simulation.step()
	assert_null(main.simulation.expedition.battle, "(over)")
	bar.advance(STEP)
	bar.catch_up()
	assert_false(bar.visible, "gone at once")
