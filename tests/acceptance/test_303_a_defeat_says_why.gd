extends HudFixture
## Acceptance tests for specs/303-a-defeat-says-why/spec.md. Spec 395 took the clock out and tells
## every defeat the same way, so its words (R2, and most of R4 and R5) are test_395's R8. Here a
## fight cut off at its last tick stands beside one whose heroes fell, in what the spec asks to be
## the same for both.
##
## A fight is cut off by hand: its monsters are given a health no blow can dent and the share of it
## they are to have left, and the fight is put on the tick before its last.

const SEED: int = 303
const KING_STAGE: int = 5
const WEAK_LEVEL: int = 8
## Too weak for the king, whatever he is made of, and strong enough to hurt him.
const HOPELESS_LEVEL: int = 4
const DEEP: int = 7
const SAFE: int = 4
const RICH: int = 1_000_000
## Health for a monster no hero can move by a thousandth in a tick.
const VAST: int = 100_000_000


func after_each() -> void:
	super()
	_sim = null
	_world = null
	_fx = null
	_hud = null
	_ui = null


# --- Helpers -------------------------------------------------------------------


static func _down(sim: Simulation) -> bool:
	return sim.expedition.state == Expedition.State.REVIVING


## Puts [param sim]'s fight on the tick before its last, its monsters having [param left] of their
## health between them, a share.
static func _near_the_end(sim: Simulation, left: float) -> void:
	var battle: Battle = sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = VAST
		monster.health = roundi(VAST * left)
	for fighter: Combatant in battle.heroes:
		fighter.health = fighter.max_health
	battle.tick = Battle.MAX_TICKS - 1


## Plays until the next fight starts, then has it cut off with [param left] of its monsters' health
## left. True once the party is wiped.
func _cut_off_next_fight(left: float) -> bool:
	if not _step_until(_fighting):
		return false
	_near_the_end(_sim, left)
	return _step_until(_down.bind(_sim))


## As [method _guardian_wipe], the fight cut off.
func _guardian_cut_off(left: float) -> bool:
	_sim.set_guardian_order(_sim.expedition.guardian_order)
	before_guardian(_sim, KING_STAGE, 0.0, true, true)
	return _cut_off_next_fight(left)


## A HUD over a new game whose heroes are of [param level].
func _hud_over_a_party(level: int = WEAK_LEVEL) -> void:
	_step_limit = LIMIT_TICKS_5_MIN
	var sim := Simulation.new(SEED)
	set_party_level(sim, level)
	_make_hud(sim)


## The one PARTY_WIPED among [param events], or null.
func _wipe_of(events: Array[SimEvent]) -> SimEvent:
	var wipes: Array[SimEvent] = _of_kind(events, SimEvent.Kind.PARTY_WIPED)
	assert_eq(wipes.size(), 1, "one wipe")
	return wipes[0] if wipes.size() == 1 else null


# --- R1 ------------------------------------------------------------------------


func test_r1_the_simulation_says_how_close_it_was() -> void:
	# A guardian's fight the party loses by itself.
	var sim := Simulation.new(SEED)
	set_party_level(sim, HOPELESS_LEVEL)
	before_guardian(sim, KING_STAGE, 0.0, true, true)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	var king: Combatant = sim.expedition.battle.monsters[0]
	sim.drain_events()
	var ticks: int = 0
	while not _down(sim) and ticks < Battle.MAX_TICKS:
		var before: int = king.health
		sim.step()
		ticks += 1
		# The loss heals the king: the last blows are in the events, his health is not.
		for event: SimEvent in sim.drain_events():
			if event.kind == SimEvent.Kind.HIT and event.target_id == king.id:
				before -= event.amount
			if event.kind != SimEvent.Kind.PARTY_WIPED:
				continue
			assert_between(event.amount, 1, 999, "some of his health gone, some left")
			assert_eq(event.amount, before * 1000 / king.max_health, "in thousandths")
			assert_eq(sim.expedition.last_wipe.left, event.amount, "and kept for the views")
	assert_true(_down(sim), "beaten")

	# Several monsters, one of them dead: their health together, of all they had together.
	sim = Simulation.new(SEED)
	_sim = sim
	_hunting_on(DEEP, SAFE)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	_near_the_end(sim, 0.5)
	var monsters: Array[Combatant] = sim.expedition.battle.monsters
	assert_gt(monsters.size(), 1, "setup: several monsters")
	monsters[0].health = 0
	monsters[0].state = Combatant.State.DEAD
	var wipe: SimEvent = _wipe_of(run_ticks(sim, 1))
	var share: float = 0.5 * (monsters.size() - 1) / monsters.size()
	assert_almost_eq(float(wipe.amount), share * 1000.0, 1.0, "the dead one's counts too")

	# Hardly anything left is still something.
	sim = Simulation.new(SEED)
	_sim = sim
	_hunting_on(DEEP, SAFE)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	_near_the_end(sim, 0.0005)
	wipe = _wipe_of(run_ticks(sim, 1))
	assert_eq(wipe.amount, 1, "at least 1")

	# A wipe outside a fight has nothing to tell.
	sim = Simulation.new(SEED)
	for hero: Hero in sim.party.heroes:
		hero.health = 0
	wipe = _wipe_of(run_ticks(sim, 1))
	assert_eq(wipe.amount, 0, "no fight")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_suggestions_follow() -> void:
	_hud_over_a_party()
	_sim.party.gold = RICH
	var rogue: Hero = _sim.party.heroes[1]
	raise(rogue, 31)
	for hero: Hero in _sim.party.heroes:
		_spend_talents(hero)
	var offered: Array[String] = ["Train Rogue", "Buy an upgrade"]
	assert_true(_guardian_wipe(KING_STAGE), "beaten")
	assert_eq(_hud.defeat_note.suggestions(), offered, "the heroes fallen")
	assert_true(_until_standing())
	for hero: Hero in _sim.party.heroes:
		_spend_talents(hero)
	assert_true(_guardian_cut_off(0.5), "cut off")
	assert_eq(_hud.defeat_note.suggestions(), offered, "the same, in the same order")
	assert_true(_until_standing())
	_hunting_on(DEEP, SAFE)
	assert_true(_cut_off_next_fight(0.5), "cut off against ordinary monsters")
	assert_eq(_hud.defeat_note.suggestions(), offered, "the same again")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_goal_and_a_defeat_nobody_watched() -> void:
	_hud_over_a_party()
	var goal: String = "Slime King: next try in 6:40, or at level %d" % (WEAK_LEVEL + 1)
	for left: float in [0.2345, 1.0]:
		assert_true(_guardian_cut_off(left), "cut off at %s" % left)
		assert_ne(_line(goal), -1, "the goal: %s" % [_hud.goals.lines()])
		assert_true(_until_standing())
	assert_true(_guardian_wipe(KING_STAGE), "beaten by the king")
	assert_ne(_line(goal), -1, "the goal: %s" % [_hud.goals.lines()])
	assert_true(_until_standing())

	# Down after a wipe the HUD never heard of.
	for hero: Hero in _sim.party.heroes:
		hero.health = 0
	_sim.step()
	_sim.drain_events()
	assert_true(_down(_sim), "setup: down")
	assert_eq(_hud.words.status_text(), "Chased home! Regrouping", "the place plate says it")

	# The time away, played by the replay, which ends with the party down.
	var sim := Simulation.new(SEED)
	set_party_level(sim, WEAK_LEVEL)
	before_guardian(sim, KING_STAGE, 0.0, true, true)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_90_S)
	_near_the_end(sim, 0.2345)
	var replay := AwayReplay.new(sim, 1.0)
	replay.run(1_000_000)
	assert_true(replay.is_done())
	assert_eq(replay.report.wipes, 1, "counted")
	_make_hud(sim)
	assert_true(_down(sim), "setup: the time away ends with the party down")
	assert_eq(_hud.words.status_text(), "Chased home! Regrouping", "and it is told")
	var found: bool = false
	for said: String in _hud.goals.lines():
		found = found or said.begins_with("Slime King: next try in ")
	assert_true(found, "the goal after time away: %s" % [_hud.goals.lines()])


# --- R5 ------------------------------------------------------------------------


func test_r5_the_words_on_the_world() -> void:
	_hud_over_a_party()
	for late: bool in [false, true]:
		var what: String = "cut off" if late else "beaten"
		var lost: bool = _guardian_cut_off(0.5) if late else _guardian_wipe(KING_STAGE)
		assert_true(lost, what)
		var words: Array[FxText] = _texts(&"banner")
		assert_eq(words.size(), 1, "%s: one word" % what)
		if words.size() != 1:
			return
		var wiped: FxText = words[0]
		assert_eq(wiped.text, "WIPED", "%s: the word" % what)
		assert_eq(wiped.life, GamePace.real(Expedition.REVIVE_SECONDS), "%s: as long" % what)
		assert_eq(wiped.color, UiColours.colour(UiColours.BONE), "%s: its colour" % what)
		assert_eq(wiped.scale_factor, 3, "%s: as large" % what)
		assert_true(wiped.on_screen, "%s: on the screen" % what)
		assert_eq(wiped.screen_offset, Vector2.ZERO, "%s: in its middle" % what)
		assert_lt(wiped.rect().size.x, SCREEN.x, "%s: all of it there" % what)
		assert_true(_until_standing())
		_fx.advance(GamePace.real(Expedition.REVIVE_SECONDS) + 0.1)
