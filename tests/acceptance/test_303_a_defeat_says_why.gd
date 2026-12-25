extends HudFixture
## Acceptance tests for specs/303-a-defeat-says-why/spec.md, one per requirement. R6 is the wiki's.
##
## A fight is lost to the clock by hand: its monsters are given a health no blow can dent and the
## share of it they are to have left, and the fight is put on the last tick before the limit.

const SEED: int = 303
const KING_STAGE: int = 5
const WEAK_LEVEL: int = 8
const DEEP: int = 7
const SAFE: int = 4
const RICH: int = 1_000_000
## Health for a monster no hero can move by a thousandth in a tick.
const VAST: int = 100_000_000
## The state hash of each of R1's two runs as the wipe is told and 600 ticks on, recorded before the
## wipe carried anything.
## The last two re-recorded by spec 298, whose guardians have a move of their own.
## All but the third again by spec 308, whose Spider has a trick.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const HASHES: Array[int] = [343812085, 25277639, 3953099411, 791497436]

const TIMED_KING: String = "Ran out of time against the Slime King on Mossy Hollow 5"
const BEATEN_KING: String = "Beaten by the Slime King on Mossy Hollow 5"


func after_each() -> void:
	super()
	_sim = null
	_world = null
	_fx = null
	_hud = null
	_ui = null


# --- Helpers -------------------------------------------------------------------


static func _limit() -> int:
	return Combatant.seconds_to_ticks(Expedition.BATTLE_LIMIT_SECONDS)


static func _down(sim: Simulation) -> bool:
	return sim.expedition.state == Expedition.State.REVIVING


## Puts [param sim]'s fight on the last tick before the limit, its monsters having [param left] of
## their health between them, a share.
static func _near_the_limit(sim: Simulation, left: float) -> void:
	var battle: Battle = sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = VAST
		monster.health = roundi(VAST * left)
	for fighter: Combatant in battle.heroes:
		fighter.health = fighter.max_health
	battle.tick = _limit() - 1


## Plays until the next fight starts, then loses it to the limit with [param left] of its monsters'
## health left. True once the party is wiped.
func _time_out_next_fight(left: float) -> bool:
	if not _step_until(_fighting):
		return false
	_near_the_limit(_sim, left)
	return _step_until(_down.bind(_sim))


## As [method _guardian_wipe], lost to the limit.
func _guardian_time_out(left: float) -> bool:
	_sim.set_guardian_order(_sim.expedition.guardian_order)
	before_guardian(_sim, KING_STAGE, 0.0, true, true)
	return _time_out_next_fight(left)


## A HUD over a new game whose heroes are of [param level].
func _hud_over_a_party(level: int = WEAK_LEVEL) -> void:
	_step_limit = LIMIT_TICKS_5_MIN
	var sim := Simulation.new(SEED)
	set_party_level(sim, level)
	_make_hud(sim)


func _note_lines() -> Array[String]:
	return _hud.defeat_note.lines()


## The journal's last line that tells a defeat.
func _defeat_told() -> String:
	for i: int in _hud.journal.count():
		var said: String = _hud.journal.sentence_of(i)
		if said.begins_with("Ran out") or said.begins_with("Beaten"):
			return said
	return ""


## The one PARTY_WIPED among [param events], or null.
func _wipe_of(events: Array[SimEvent]) -> SimEvent:
	var wipes: Array[SimEvent] = _of_kind(events, SimEvent.Kind.PARTY_WIPED)
	assert_eq(wipes.size(), 1, "one wipe")
	return wipes[0] if wipes.size() == 1 else null


# --- R1 ------------------------------------------------------------------------


func test_r1_the_simulation_says_which() -> void:
	# A guardian fight played to the limit, the king too strong for the party and too weak to kill.
	var sim := Simulation.new(SEED)
	set_party_level(sim, WEAK_LEVEL)
	before_guardian(sim, KING_STAGE, 0.0, true, true)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	var battle: Battle = sim.expedition.battle
	var king: Combatant = battle.monsters[0]
	king.damage = 0
	sim.drain_events()
	var ticks: int = 0
	while not _down(sim) and ticks < _limit() + 5:
		var before: int = king.health
		sim.step()
		ticks += 1
		# The loss heals the king: the last blows are in the events, his health is not.
		for event: SimEvent in sim.drain_events():
			if event.kind == SimEvent.Kind.HIT and event.target_id == king.id:
				before -= event.amount
			if event.kind != SimEvent.Kind.PARTY_WIPED:
				continue
			assert_true(event.flag, "lost to the limit")
			assert_between(event.amount, 1, 999, "some of his health gone, some left")
			assert_eq(event.amount, before * 1000 / king.max_health, "in thousandths")
			assert_eq(sim.expedition.wariness.left, event.amount, "the wariness keeps it")
	assert_true(_down(sim), "wiped at the limit")

	# Several monsters, one of them dead: their health together, of all they had together.
	sim = Simulation.new(SEED)
	_sim = sim
	_hunting_on(DEEP, SAFE)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	_near_the_limit(sim, 0.5)
	var monsters: Array[Combatant] = sim.expedition.battle.monsters
	assert_gt(monsters.size(), 1, "setup: several monsters")
	monsters[0].health = 0
	monsters[0].state = Combatant.State.DEAD
	var wipe: SimEvent = _wipe_of(run_ticks(sim, 1))
	var share: float = 0.5 * (monsters.size() - 1) / monsters.size()
	assert_true(wipe.flag)
	assert_almost_eq(float(wipe.amount), share * 1000.0, 1.0, "the dead one's counts too")

	# Hardly anything left is still something.
	sim = Simulation.new(SEED)
	_sim = sim
	_hunting_on(DEEP, SAFE)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	_near_the_limit(sim, 0.0005)
	wipe = _wipe_of(run_ticks(sim, 1))
	assert_true(wipe.flag)
	assert_eq(wipe.amount, 1, "at least 1")

	# The heroes fallen, early or on the very last tick; and a wipe outside a fight.
	for last_tick: bool in [false, true]:
		sim = Simulation.new(SEED)
		before_guardian(sim, KING_STAGE, 0.0, true, true)
		step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
		if last_tick:
			_near_the_limit(sim, 0.5)
		for fighter: Combatant in sim.expedition.battle.heroes:
			fighter.health = 0
		sim.drain_events()
		wipe = _wipe_of(run_ticks(sim, 1))
		assert_false(wipe.flag, "the heroes fell (last tick %s)" % last_tick)
		assert_eq(wipe.amount, 0)
		assert_eq(sim.expedition.wariness.left, 0, "nor does the wariness say so")
	sim = Simulation.new(SEED)
	for hero: Hero in sim.party.heroes:
		hero.health = 0
	wipe = _wipe_of(run_ticks(sim, 1))
	assert_false(wipe.flag, "no fight")
	assert_eq(wipe.amount, 0)

	# Runs that lose to the limit, to ordinary monsters and to a guardian, are what they were.
	var hashes: Array[int] = []
	for guarded: bool in [false, true]:
		sim = Simulation.new(SEED)
		_sim = sim
		if guarded:
			before_guardian(sim, KING_STAGE, 0.0, true, true)
		else:
			_hunting_on(DEEP, SAFE)
		step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
		for monster: Combatant in sim.expedition.battle.monsters:
			monster.max_health = RICH
			monster.health = RICH
			monster.damage = 0
		step_until(sim, _down.bind(sim), _limit() + 5)
		assert_eq(sim.expedition.wariness.left > 0, guarded, "setup: wary, with a share")
		hashes.append(sim.state_hash())
		run_ticks(sim, 600)
		hashes.append(sim.state_hash())
	assert_eq(hashes, HASHES, "the state as before")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_defeat_note_says_it() -> void:
	_hud_over_a_party()
	assert_true(_guardian_time_out(0.2345), "out of time against the king")
	var reason: String = "It had 23% of its health left: more damage wins this"
	# Heroes of level 8 want level 9: a reason of its own, which gives way.
	assert_eq(_note_lines(), [TIMED_KING, reason] as Array[String], "two lines")
	assert_eq(_hud.defeat_note.panel.labels[0].text, TIMED_KING, "as painted")
	assert_eq(_hud.defeat_note.panel.labels[1].text, reason)
	assert_true(_until_standing())
	assert_true(_guardian_time_out(0.0085), "again, by a hair")
	assert_eq(
		_note_lines(),
		(
			[TIMED_KING + " (2 times)", "It had under 1% of its health left: more damage wins this"]
			as Array[String]
		)
	)
	assert_true(_until_standing())
	assert_true(_guardian_time_out(0.0105), "one in a hundred is one")
	assert_string_contains(_note_lines()[1], "It had 1% of its health left")
	assert_true(_until_standing())

	# The heroes fallen: as ever, the count going on over both kinds.
	assert_true(_guardian_wipe(KING_STAGE), "beaten by the king")
	assert_eq(
		_note_lines(),
		(
			[
				BEATEN_KING + " (4 times)",
				"Heroes are level %d; it is balanced for about 9" % WEAK_LEVEL
			]
			as Array[String]
		)
	)
	assert_true(_until_standing())

	# Ordinary monsters, too far past the safe stage as well.
	_hunting_on(DEEP, SAFE)
	assert_true(_time_out_next_fight(0.6005), "out of time against several")
	assert_eq(
		_note_lines(),
		(
			[
				"Ran out of time on Mossy Hollow 7",
				"They had 60% of their health left: more damage wins this"
			]
			as Array[String]
		)
	)
	assert_true(_until_standing())

	# One of several still up: the share is of them all, and so are the words.
	_hunting_on(DEEP, SAFE)
	_hud.advance(0.0)  # the note reads the stage it was put on
	assert_true(_step_until(_fighting), "a fight")
	var monsters: Array[Combatant] = _sim.expedition.battle.monsters
	assert_gt(monsters.size(), 1, "setup: several")
	_near_the_limit(_sim, 0.59999)
	for monster: Combatant in monsters.slice(1):
		monster.health = 0
		monster.state = Combatant.State.DEAD
	assert_true(_step_until(_down.bind(_sim)))
	assert_eq(_sim.expedition.wariness.left, 0, "no guardian, no wariness")
	# A shade under the even share: the blows of the last tick may take a thousandth.
	var percent: int = floori(60.0 / monsters.size() - 0.01)
	var several: String = "They had %d%% of their health left" % percent
	assert_string_contains(_note_lines()[1], several)
	assert_true(_until_standing())

	# A HUD made in the middle of such a fight, one monster already down.
	var sim := Simulation.new(SEED)
	_sim = sim
	_hunting_on(DEEP, SAFE)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	_near_the_limit(sim, 0.59999)
	for monster: Combatant in sim.expedition.battle.monsters.slice(1):
		monster.health = 0
		monster.state = Combatant.State.DEAD
	_make_hud(sim)
	assert_true(_step_until(_down.bind(sim)))
	assert_true(_note_lines()[1].begins_with("They had "), "%s" % [_note_lines()])
	assert_true(_until_standing())

	_hunting_on(DEEP, SAFE)
	assert_true(_lose_next_fight(), "beaten there")
	assert_true(_note_lines()[0].begins_with("Beaten on Mossy Hollow 7 by "))
	assert_eq(_note_lines()[1], "Mossy Hollow 7 is 3 past the safe stage")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_suggestions_follow() -> void:
	_hud_over_a_party()
	_sim.party.gold = RICH
	var rogue: Hero = _sim.party.heroes[1]
	raise(rogue, 31)
	for hero: Hero in _sim.party.heroes:
		_spend_talents(hero)
	var offered: Array[String] = ["Train Rogue", "Buy an upgrade", "Hold here"]
	assert_true(_guardian_wipe(KING_STAGE), "beaten")
	assert_eq(_hud.defeat_note.suggestions(), offered, "the heroes fallen")
	assert_true(_until_standing())
	for hero: Hero in _sim.party.heroes:
		_spend_talents(hero)
	assert_true(_guardian_time_out(0.5), "out of time")
	assert_eq(_hud.defeat_note.suggestions(), offered, "the same, in the same order")
	assert_true(_until_standing())
	_hunting_on(DEEP, SAFE)
	assert_true(_time_out_next_fight(0.5), "out of time against ordinary monsters")
	assert_eq(
		_hud.defeat_note.suggestions(), offered.slice(0, 2) as Array[String], "nothing to hold from"
	)


# --- R4 ------------------------------------------------------------------------


func test_r4_everywhere_a_defeat_is_told() -> void:
	_hud_over_a_party()
	assert_true(_guardian_time_out(0.2345), "out of time against the king")
	assert_eq(_defeat_told(), TIMED_KING + "; falling back to Mossy Hollow 4", "the journal")
	assert_eq(_hud.status_text(), "Out of time! Regrouping", "the place plate")
	assert_eq(_hud.place_panel.status_label.text, "Out of time! Regrouping", "as painted")
	var goal: String = "Out of time, 23% left. Trying again in 6:40, or a level sooner"
	assert_ne(_line(goal), -1, "the goal: %s" % [_hud.goals.lines()])
	var beaten_goal: String = "Beaten by the Slime King. Trying again in 6:40, or a level sooner"
	assert_lte(FrameInk.of(goal), FrameInk.of(beaten_goal), "no wider than the other")
	assert_true(_until_standing())
	for share: Array in [[0.0055, "<1%"], [1.0, "100%"]]:
		assert_true(_guardian_time_out(share[0] as float), "out of time at %s" % share[1])
		goal = "Out of time, %s left. Trying again in 6:40, or a level sooner" % share[1]
		assert_ne(_line(goal), -1, "the goal: %s" % [_hud.goals.lines()])
		assert_lte(FrameInk.of(goal), FrameInk.of(beaten_goal), "no wider at %s" % share[1])
		assert_true(_until_standing())

	assert_true(_guardian_wipe(KING_STAGE), "beaten by the king")
	assert_eq(_defeat_told(), BEATEN_KING + " (4 times); falling back to Mossy Hollow 4")
	assert_eq(_hud.status_text(), "Chased home! Regrouping")
	assert_ne(_line(beaten_goal), -1, "the goal: %s" % [_hud.goals.lines()])
	assert_true(_until_standing())

	# Down after a fight nobody watched: the plate does not go by an earlier defeat.
	assert_true(_guardian_time_out(0.2345), "out of time, watched")
	assert_true(_until_standing())
	for hero: Hero in _sim.party.heroes:
		hero.health = 0
	_sim.step()
	_sim.drain_events()
	assert_true(_down(_sim), "setup: down")
	assert_eq(_hud.status_text(), "Chased home! Regrouping", "not the last one's words")

	# The time away: a loss to the limit and one to the king, played by the replay.
	var sim := Simulation.new(SEED)
	set_party_level(sim, WEAK_LEVEL)
	before_guardian(sim, KING_STAGE, 0.0, true, true)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	_near_the_limit(sim, 0.2345)
	var replay := AwayReplay.new(sim, 1.0)
	replay.run(1_000_000)
	assert_true(replay.is_done())
	assert_eq([replay.report.wipes, replay.report.wipes_out_of_time], [1, 1], "counted")
	assert_eq(_wipes_row(replay.report, sim.party), "Wipes 1 (1 out of time)")
	_make_hud(sim)
	assert_true(_down(sim), "setup: the time away ends with the party down")
	assert_eq(_hud.status_text(), "Out of time! Regrouping", "a wipe the HUD never heard of")
	var found: bool = false
	for said: String in _hud.goals.lines():
		found = found or said.begins_with("Out of time, 23% left. Trying again in ")
	assert_true(found, "the goal after time away: %s" % [_hud.goals.lines()])
	for hero: Hero in sim.party.heroes:
		hero.health = 0
	step_until(sim, func() -> bool: return not _down(sim), LIMIT_TICKS_90_S)
	for hero: Hero in sim.party.heroes:
		hero.health = 0
	replay.add(1.0)
	replay.run(1_000_000)
	assert_eq([replay.report.wipes, replay.report.wipes_out_of_time], [2, 1], "one of each")
	assert_eq(_wipes_row(replay.report, sim.party), "Wipes 2 (1 out of time)")
	var fallen := AwayReport.new()
	fallen.wipes = 3
	assert_eq(_wipes_row(fallen, sim.party), "Wipes 3", "none out of time: as ever")


## The away report's row of wipes, as text.
static func _wipes_row(report: AwayReport, party: Party) -> String:
	for row: AwayStory.Row in AwayStory.rows(report, party):
		if row.label == "Wipes":
			return row.text()
	return ""


# --- R5 ------------------------------------------------------------------------


func test_r5_the_words_on_the_world() -> void:
	_hud_over_a_party()
	assert_true(_guardian_wipe(KING_STAGE), "beaten")
	var wiped: FxText = _word_over_the_fallen("WIPED")
	assert_null(_word_over_the_fallen("OUT OF TIME"), "not both")
	assert_true(_until_standing())
	_fx.advance(GamePace.real(Expedition.REVIVE_SECONDS) + 0.1)
	assert_true(_guardian_time_out(0.5), "out of time")
	var timed: FxText = _word_over_the_fallen("OUT OF TIME")
	assert_null(_word_over_the_fallen("WIPED"), "not both")
	if wiped == null or timed == null:
		fail_test("each word shows after its own kind")
		return
	assert_eq(timed.life, GamePace.real(Expedition.REVIVE_SECONDS), "as long")
	assert_eq(timed.color, UiColours.colour(UiColours.BONE), "in the same colour")
	assert_eq(timed.scale_factor, 3, "as large")
	assert_true(timed.on_screen, "on the screen")
	assert_eq(timed.screen_offset, Vector2.ZERO, "in its middle")
	assert_lt(timed.rect().size.x, SCREEN.x, "and all of it there")


func _word_over_the_fallen(words: String) -> FxText:
	for text: FxText in _texts(&"banner"):
		if text.text == words:
			return text
	return null
