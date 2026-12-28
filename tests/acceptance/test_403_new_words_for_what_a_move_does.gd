extends AbilityKitFixture
## Acceptance tests for specs/403-new-words-for-what-a-move-does/spec.md, on abilities no class has
## (some of them [StandInAbilities]'). A hero deals 10 and has 100 health, and does nothing of
## itself but where a test counts its strikes; blows of a chosen size are dealt by hand, as a fight
## deals them. R10 is test_380_every_class's, R16 test_ability_validation's.

const USER: int = 1
const FRIEND: int = 2
const OTHER: int = 3
const FOE: int = 11
const FOE_2: int = 12
const FOE_3: int = 13
## A foe's id in a fight told to a tally, which goes by the game's.
const MONSTER: int = Expedition.FIRST_MONSTER_ID
const SUPPORT := HeroClassDef.Role.SUPPORT
const STRIKE := Battle.Via.STRIKE
const ACTION := Battle.Via.ACTION
const NOTHING: Array[String] = []
## Seconds longer than any fight here.
const LONG: float = 1_000.0
const ENDLESS: int = 100_000_000
const IDLE: Dictionary = {"windup": NEVER, "move_speed": 0.0}
## One who strikes every other tick, for tests that count strikes.
const QUICK: Dictionary = {"windup": 0.1, "attack_interval": 0.1, "attack_range": 1000.0}
const ECHO: StringName = &"echo"
const REWIND: StringName = &"rewind"
const SHELL: StringName = &"shell"
const STAND_INS: Array[StringName] = [ECHO, REWIND, SHELL]


func before_all() -> void:
	StandInAbilities.install(STAND_INS)


func after_all() -> void:
	StandInAbilities.remove(STAND_INS)
	super()


# --- Helpers -------------------------------------------------------------------


## A fight on its first tick: heroes 1 and 2, or as many as [param heroes], and [param foes]
## monsters of 1,000 health from 11 on, none of whom does anything. The heroes stand at tiles 3, 2
## and 1, the monsters at 9, 10 and 11.
func _quiet(heroes: int = 2, foes: int = 1) -> Battle:
	var ours: Array = []
	for i: int in heroes:
		ours.append(_hero(USER + i, IDLE, SUPPORT))
	var theirs: Array = []
	for i: int in foes:
		theirs.append(_dummy(FOE + i))
	var battle: Battle = _battle(ours, theirs)
	battle.step()
	for i: int in heroes:
		battle.heroes[i].x = 3.0 - i
	for i: int in foes:
		battle.monsters[i].x = 9.0 + i
	battle.drain_events()
	return battle


## Puts [param effect], a status, on fighter [param bearer] now, from fighter [param giver].
func _give_status(battle: Battle, giver: int, bearer: int, effect: AbilityEffect) -> void:
	BattleStatuses.apply(
		battle, battle.combatant(giver), battle.combatant(bearer), effect, &"given"
	)


## Fighter [param source] deals [param target] a blow of [param amount] now: a strike, or an
## action's ("slam").
func _blow(
	battle: Battle, source: int, target: int, amount: int, crit: bool = false, via := STRIKE
) -> void:
	var by: StringName = &"" if via == STRIKE else &"slam"
	battle.deal(battle.combatant(source), battle.combatant(target), amount, crit, via, 0, by)


## What is told as fighter [param user] uses [param ability] on fighter [param target] now.
func _told_by(battle: Battle, user: int, ability: AbilityDef, target: int) -> Array[String]:
	battle.drain_events()
	BattleAbilities.use(battle, battle.combatant(user), ability, battle.combatant(target))
	return event_lines(battle.drain_events())


# --- R1 ------------------------------------------------------------------------


func test_r1_a_keen_fighter_hits_critically() -> void:
	# An action's blows, at once and later, each answered by a passive's: 10 times 3, 2 and 1, less
	# 4 of armour.
	var slam: AbilityDef = _action(
		&"slam",
		[
			_fx("DAMAGE", "TARGET", {"multiplier": 3.0}),
			_fx("DAMAGE", "TARGET", {"multiplier": 2.0, "delay": 0.5, "repeats": 2, "every": 0.5}),
		]
	)
	var follow: AbilityDef = _passive(&"follow", "LANDS_HIT", [_fx("DAMAGE", "TARGET")])
	var dealt: Dictionary[float, Array] = {
		0.0: [26, 6, 16, 6, 16, 6], 1.0: [56, 16, 36, 16, 36, 16]
	}
	for keen: float in dealt:
		var battle: Battle = _quiet()
		battle.combatant(FOE).armor = 4
		_give(battle.combatant(USER), [follow])
		if keen > 0.0:
			_give_status(battle, FRIEND, USER, _st("KEEN", LONG, keen, "TARGET"))
		_give_status(battle, USER, FOE, _st("BURNING", 1.0, 1.0, "TARGET", BY_DAMAGE))
		BattleAbilities.use(battle, battle.combatant(USER), slam, battle.combatant(FOE))
		var hits: Array[SimEvent] = _of_kind(run_battle(battle, 12), SimEvent.Kind.HIT)
		var burned: Array[SimEvent] = hits.filter(func(h: SimEvent) -> bool: return h.status >= 0)
		assert_eq(_amounts(burned), _ints([10]), "what a status deals is no blow of its own")
		assert_eq(burned.any(_is_critical), false, "and never critical")
		hits = hits.filter(func(h: SimEvent) -> bool: return h.status < 0)
		assert_eq(_amounts(hits), _ints(dealt[keen]), "keen at %s" % keen)
		assert_eq(hits.filter(_is_critical).size(), 6 if keen > 0.0 else 0, "told as critical")

	# Its strikes. The first of a fight is rolled alike with and without.
	var first: Dictionary[float, int] = {}
	for keen: float in [0.0, 1.0]:
		var hits: Array[SimEvent] = _of_kind(_strikes(keen, 0.0, 40), SimEvent.Kind.HIT, USER)
		assert_gt(hits.size(), 10, "setup: it strikes")
		first[keen] = hits[0].amount
		var critical: int = hits.size() if keen > 0.0 else 0
		assert_eq(hits.filter(_is_critical).size(), critical, "its strikes, keen at %s" % keen)
	assert_almost_eq(first[1.0] + 4, 2 * (first[0.0] + 4), 1, "twice as hard, before armour")

	# At 0.5, half of what was not critical is: with a chance of its own of 0.5, three in four.
	assert_almost_eq(_critical_share(_strikes(0.5, 0.0, 2000)), 0.5, 0.05, "half its strikes")
	assert_almost_eq(_critical_share(_strikes(0.5, 0.5, 2000)), 0.75, 0.05, "and half the rest")
	var hail: AbilityDef = _action(
		&"hail", [_fx("DAMAGE", "TARGET", {"delay": 0.1, "repeats": 400, "every": 0.1})]
	)
	var storm: Battle = _quiet()
	storm.combatant(FOE).health = ENDLESS
	_give_status(storm, FRIEND, USER, _st("KEEN", LONG, 0.5, "TARGET"))
	BattleAbilities.use(storm, storm.combatant(USER), hail, storm.combatant(FOE))
	assert_almost_eq(_critical_share(run_battle(storm, 420)), 0.5, 0.08, "half an action's blows")


## [param ticks] of a hero who strikes for 1,000 at 4 of armour, is critical at [param own] of
## itself and keen at [param keen].
func _strikes(keen: float, own: float, ticks: int) -> Array[SimEvent]:
	var props: Dictionary = QUICK.merged({"damage": 1000, "crit_chance": own})
	var foe: Combatant = _dummy(FOE, {"max_health": ENDLESS, "armor": 4})
	var battle: Battle = _battle([_hero(USER, props)], [foe])
	if keen > 0.0:
		_give_status(battle, USER, USER, _st("KEEN", LONG, keen, "TARGET"))
	return run_battle(battle, ticks)


func _is_critical(hit: SimEvent) -> bool:
	return hit.flag


## The share of the hero's blows of [param events] that were critical.
func _critical_share(events: Array[SimEvent]) -> float:
	var hits: Array[SimEvent] = _of_kind(events, SimEvent.Kind.HIT, USER)
	assert_gt(hits.size(), 300, "setup: many blows")
	return float(hits.filter(_is_critical).size()) / maxi(hits.size(), 1)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_blinded_fighter_misses() -> void:
	# How blind who strikes is, how nimble whom it strikes, and the share of the strikes that land:
	# they have to pass both.
	var rows: Array[Array] = [
		[1.0, 0.0, 0.0], [0.5, 0.0, 0.5], [0.5, 0.5, 0.25], [0.0, 0.5, 0.5], [0.0, 0.0, 1.0]
	]
	for row: Array in rows:
		var blind: float = row[0]
		var nimble: float = row[1]
		var lands: float = row[2]
		var foe: Combatant = _dummy(FOE, {"max_health": ENDLESS})
		var battle: Battle = _battle([_hero(USER, QUICK)], [foe])
		if blind > 0.0:
			_give_status(battle, FOE, USER, _st("BLINDED", LONG, blind, "TARGET"))
		if nimble > 0.0:
			_give_status(battle, FOE, FOE, _st("NIMBLE", LONG, nimble, "TARGET"))
		var events: Array[SimEvent] = run_battle(battle, 1000)
		var hits: int = _of_kind(events, SimEvent.Kind.HIT, USER).size()
		var missed: Array[SimEvent] = _of_kind(events, SimEvent.Kind.MISSED, USER)
		var struck: int = hits + missed.size()
		assert_gt(struck, 450, "setup: many strikes")
		var allowed: float = 0.0 if lands in [0.0, 1.0] else 0.07
		var what: String = "blinded at %s, at one nimble at %s" % [blind, nimble]
		assert_almost_eq(float(hits) / maxi(struck, 1), lands, allowed, what)
		for miss: SimEvent in missed:
			if not miss.is_ordinary() or miss.flag or miss.amount != 0:
				fail_test("%s: not told as one dodged: %s" % [what, event_line(miss)])

	# Its actions land, and its strikes at an ally.
	var quiet: Battle = _quiet()
	_give_status(quiet, FOE, USER, _st("BLINDED", LONG, 1.0, "TARGET"))
	var slam: AbilityDef = _action(&"slam", [_fx("DAMAGE", "TARGET")])
	assert_has(_told_by(quiet, USER, slam, FOE), "HIT 1 1 11 10 false slam", "its action lands")
	var mends: Dictionary = QUICK.merged({"heal_power": 10, "strikes_mend": true})
	var healer: Combatant = _hero(USER, mends, HeroClassDef.Role.HEALER)
	var hurt: Combatant = _hero(FRIEND, IDLE)
	var fight: Battle = _battle([healer, hurt], [_dummy(FOE)])
	hurt.health = 10
	_give_status(fight, FOE, USER, _st("BLINDED", LONG, 1.0, "TARGET"))
	var healed: Array[SimEvent] = _of_kind(run_battle(fight, 12), SimEvent.Kind.HEALED, USER)
	assert_gt(healed.size(), 2, "and so does what mends an ally")


# --- R3 ------------------------------------------------------------------------


func test_r3_blows_wait_for_the_clock() -> void:
	# A foe about to strike, stopped at 1.5 from tick 2 to tick 32, whose passive answers a blow, as
	# one of the hero's does.
	var answers: AbilityDef = _marker(&"answers", "IS_HIT")
	var presses: AbilityDef = _marker(&"presses", "LANDS_HIT")
	var foe: Combatant = _give(_shooter(FOE, {"max_health": 1000}), [answers])
	var hero: Combatant = _give(_hero(USER, IDLE), [presses])
	var battle: Battle = _battle([hero, _hero(FRIEND, IDLE)], [foe])
	run_battle(battle, 2)
	assert_eq(foe.state, Combatant.State.WINDUP, "setup: about to strike")
	_give_status(battle, USER, FOE, _st("STOPPED", 3.0, 1.5, "TARGET"))
	hero.health = 50
	var drain: AbilityDef = _action(
		&"drain",
		[
			_fx("DAMAGE", "TARGET", {"multiplier": 2.0, "life_steal": 1.0}),
			_fx("DAMAGE", "TARGET", {"multiplier": 3.0, "delay": 0.5}),
		]
	)
	_blow(battle, FRIEND, FOE, 31, true, ACTION)
	_blow(battle, USER, FOE, 8)
	BattleAbilities.use(battle, hero, drain, foe)
	_give_status(battle, FRIEND, FOE, _st("BURNING", 2.0, 1.0, "TARGET", BY_DAMAGE))
	var waiting: Array[SimEvent] = run_battle(battle, 29)
	assert_eq(battle.tick, 31, "setup: the last tick of it")
	assert_eq(
		event_lines(_of_kind(waiting, SimEvent.Kind.BLOW_WAITS)),
		[
			"BLOW_WAITS 2 2 11 31 true slam",
			"BLOW_WAITS 2 1 11 8 false",
			"BLOW_WAITS 2 1 11 20 false drain",
			"BLOW_WAITS 7 1 11 30 false drain later",
			"BLOW_WAITS 12 2 11 10 false given status 2",
			"BLOW_WAITS 22 2 11 10 false given status 2",
		],
		"each is told as it comes"
	)
	var falls: Array[SimEvent.Kind] = [
		SimEvent.Kind.HIT, SimEvent.Kind.MISSED, SimEvent.Kind.HEALED, SimEvent.Kind.DIED
	]
	assert_eq(event_lines(_of_kinds(waiting, falls)), NOTHING, "and does nothing else yet")
	assert_eq(_used(waiting, &"answers").size() + _used(waiting, &"presses").size(), 0)
	assert_eq(_of_kind(waiting, SimEvent.Kind.ATTACK_STARTED, FOE).size(), 0, "it does nothing")
	assert_eq([foe.health, foe.state], [1000, Combatant.State.IDLE], "it stands as it stood")

	var landed: Array[SimEvent] = run_battle(battle, 1)
	falls.append(SimEvent.Kind.STATUS_ENDED)
	assert_eq(
		event_lines(_of_kinds(landed, falls)),
		[
			"STATUS_ENDED 32 1 11 0 false given status %d" % AbilityEffect.Status.STOPPED,
			"HIT 32 2 11 47 true slam",
			"HIT 32 1 11 12 false",
			"HIT 32 1 11 30 false drain",
			"HIT 32 1 11 45 false drain later",
			"HIT 32 2 11 15 false given status 2",
			"HIT 32 2 11 15 false given status 2",
		],
		"then all of them, in order, half as hard again, as what they were"
	)
	assert_eq(foe.health, 1000 - 164)
	var number: Callable = func(blow: SimEvent) -> int: return blow.waited
	assert_eq(_of_kind(waiting, SimEvent.Kind.BLOW_WAITS).map(number), range(6), "numbered")
	assert_eq(_of_kind(landed, SimEvent.Kind.HIT).map(number), range(6), "and known by it again")
	assert_eq(_used(landed, &"answers").size(), 4, "its passives answer strikes and actions")
	assert_eq(_used(landed, &"presses").size(), 3, "and so do those of who struck")
	assert_eq(_of_kind(landed, SimEvent.Kind.ATTACK_STARTED, FOE).size(), 1, "it moves again")
	assert_eq(hero.health, 50, "no life is stolen of a blow that waited")
	_check_a_strike_that_waits()
	_check_what_a_waiting_blow_meets()
	_check_the_clock_put_on_again()


## A hero strikes a stopped foe: the passive that would have made the strike stronger, and the one
## that answers a strike, are not set off, neither as it comes nor as it lands.
func _check_a_strike_that_waits() -> void:
	var boost: Array = [_fx("DAMAGE", "TARGET", {"multiplier": 100.0, "on_strike": true})]
	var each_one: Dictionary = {"trigger_every": 1}
	var hero: Combatant = _give(
		_hero(USER, QUICK.merged({"attack_range": 1.0}, true)),
		[
			_passive(&"harder", "EVERY_NTH_STRIKE", boost, each_one),
			_marker(&"every", "EVERY_NTH_STRIKE", each_one),
		]
	)
	var battle: Battle = _battle([hero], [_dummy(FOE)])
	hero.x = 11.0
	_give_status(battle, USER, FOE, _st("STOPPED", 1.0, 1.0, "TARGET"))
	var events: Array[SimEvent] = run_battle(battle, 9)
	var waiting: Array[SimEvent] = _of_kind(events, SimEvent.Kind.BLOW_WAITS, USER)
	assert_eq(waiting.size(), 4, "setup: it strikes every other tick")
	assert_eq(_of_kind(events, SimEvent.Kind.ABILITY_USED).size(), 0, "nothing is set off")
	for blow: SimEvent in waiting:
		assert_between(blow.amount, 9, 12, "a plain strike")
	events = run_battle(battle, 1)
	assert_eq(_of_kind(events, SimEvent.Kind.HIT).size(), 5, "setup: they land, and it strikes")
	assert_eq(_used(events, &"harder").size(), 1, "for the strike of that tick alone")
	assert_eq(_used(events, &"every").size(), 1, "for the strike of that tick alone")


## Three blows at a hero with a shield that is stopped, and four at a foe who has the health for
## one of them; another foe stands, so that the fight goes on.
func _check_what_a_waiting_blow_meets() -> void:
	var battle: Battle = _quiet(2, 2)
	_give_status(battle, USER, FRIEND, _st("SHIELDED", LONG, 0.3, "TARGET", BY_HEALTH))
	_give_status(battle, FOE, FRIEND, _st("STOPPED", 1.0, 2.0, "TARGET"))
	battle.combatant(FOE).health = 70
	_give_status(battle, USER, FOE, _st("STOPPED", 1.0, 2.0, "TARGET"))
	for i: int in 3:
		_blow(battle, FOE_2, FRIEND, 10)
	for i: int in 4:
		_blow(battle, USER, FOE, 20)
	var before: Array[SimEvent] = run_battle(battle, 9)
	assert_eq(_of_kind(before, SimEvent.Kind.BLOW_WAITS).size(), 7, "setup: they wait")
	assert_eq(battle.combatant(FRIEND).status(AbilityEffect.Status.SHIELDED).amount, 30.0)
	var kinds: Array[SimEvent.Kind] = [
		SimEvent.Kind.MISSED, SimEvent.Kind.HIT, SimEvent.Kind.DIED, SimEvent.Kind.BLOW_WAITS
	]
	assert_eq(
		event_lines(_of_kinds(run_battle(battle, 20), kinds)),
		[
			"MISSED 11 12 2 20 true",
			"MISSED 11 12 2 10 true",
			"HIT 11 12 2 10 false",
			"HIT 11 12 2 20 false",
			"HIT 11 1 11 40 false",
			"HIT 11 1 11 40 false",
			"DIED 11 11 -1 0 false",
		],
		"a shield takes its part; the blow that kills is the last"
	)


## Stopped again before the first has ended, weaker but for longer; and a fight that ends first.
func _check_the_clock_put_on_again() -> void:
	var battle: Battle = _quiet()
	_give_status(battle, USER, FOE, _st("STOPPED", 1.0, 2.0, "TARGET"))
	_blow(battle, USER, FOE, 10)
	run_battle(battle, 5)
	_give_status(battle, USER, FOE, _st("STOPPED", 1.0, 1.5, "TARGET"))
	_blow(battle, USER, FOE, 20)
	var hits: Array[SimEvent] = _of_kind(run_battle(battle, 20), SimEvent.Kind.HIT)
	assert_eq(_ticks(hits), _ints([16, 16]), "what waits goes on waiting")
	assert_eq(_amounts(hits), _ints([20, 40]), "for the stronger of the two")

	battle = _quiet(1, 1)
	_give_status(battle, FOE, USER, _st("STOPPED", 1.0, 2.0, "TARGET"))
	_blow(battle, FOE, USER, 10)
	battle.combatant(FOE).health = 0
	var last: Array[SimEvent] = run_battle(battle, 1)
	assert_eq(battle.result(), Battle.Result.HEROES_WON, "setup: the fight is over")
	assert_eq(_of_kind(last, SimEvent.Kind.BLOW_WAITS).size(), 1, "setup: a blow waited")
	assert_eq(_of_kind(last, SimEvent.Kind.STATUS_ENDED).size(), 1, "its status ends with it")
	assert_eq(_of_kind(last, SimEvent.Kind.HIT).size(), 0, "and nothing falls")
	assert_eq(battle.combatant(USER).health, 100)


# --- R5 ------------------------------------------------------------------------


func test_r5_whom_it_aims_at() -> void:
	var smite: AbilityDef = _action(&"smite", [_fx("DAMAGE", "TARGET")], {"aim": "STRONGEST_ENEMY"})
	var battle: Battle = _quiet(1, 3)
	var user: Combatant = battle.combatant(USER)
	var foes: Array[Combatant] = battle.monsters
	foes[1].max_health = 5000
	foes[0].health = 600
	foes[1].health = 500
	foes[2].health = 700
	assert_eq(BattleAbilities.aim(battle, user, smite).id, FOE_3, "the most health left")
	foes[0].health = 700
	assert_eq(BattleAbilities.aim(battle, user, smite).id, FOE, "the first on a tie")
	_give_status(battle, FOE, FOE, _st("UNTOUCHABLE", LONG, 0.0, "SELF"))
	assert_eq(BattleAbilities.aim(battle, user, smite).id, FOE_3, "not one untouchable")
	for id: int in [FOE_2, FOE_3]:
		_give_status(battle, id, id, _st("UNTOUCHABLE", LONG, 0.0, "SELF"))
	assert_eq(BattleAbilities.aim(battle, user, smite).id, FOE, "unless all of them are")
	assert_false(smite.aims_at_ally())

	var bless: AbilityDef = _action(
		&"bless", [_st("MIGHTY", 1.0, 1.5, "TARGET")], {"aim": "DAMAGE_ALLY"}
	)
	assert_true(bless.aims_at_ally(), "it is an action for an ally")
	var heroes: Array = [
		_hero(1, IDLE.merged({"damage": 30}), HeroClassDef.Role.TANK),
		_hero(2, IDLE.merged({"damage": 20}), HeroClassDef.Role.DAMAGE),
		_hero(3, IDLE.merged({"damage": 90}), SUPPORT),
		_hero(4, IDLE.merged({"damage": 40}), HeroClassDef.Role.HEALER),
	]
	var theirs: Array = [
		_dummy(FOE, {"damage": 9}), _dummy(FOE_2, {"damage": 5}), _dummy(FOE_3, {"damage": 7})
	]
	battle = _battle(heroes, theirs)
	user = battle.combatant(3)
	assert_eq(BattleAbilities.aim(battle, user, bless).id, 2, "the hero of damage")
	var next: Dictionary[int, int] = {2: 4, 4: 1, 1: 3}
	for fallen: int in next:
		_blow(battle, FOE, fallen, 1000)
		var whom: int = BattleAbilities.aim(battle, user, bless).id
		assert_eq(whom, next[fallen], "%d falls: the hardest hitter left but itself" % fallen)
	assert_eq(BattleAbilities.aim(battle, battle.combatant(FOE), bless).id, FOE_3, "a monster's")


# --- R6 ------------------------------------------------------------------------


func test_r6_whom_it_lands_on() -> void:
	var strongest: AbilityDef = _action(&"slam", [_fx("DAMAGE", "STRONGEST_ENEMY")])
	var battle: Battle = _quiet(3, 3)
	battle.combatant(FOE_2).health = 2000
	assert_eq(_landed_on(battle, strongest, FOE), _ints([FOE_2]), "the strongest, not its target")
	assert_eq(_landed_on(battle, strongest, FOE_2), _ints([FOE_2]), "or its target")

	var hurts: AbilityDef = _action(&"slam", [_fx("DAMAGE", "ANOTHER")])
	battle.combatant(FOE_3).x = 9.5
	assert_eq(_landed_on(battle, hurts, FOE), _ints([FOE_3]), "the one nearest to the target")
	assert_eq(_landed_on(battle, hurts, FOE_3), _ints([FOE]), "never the target")
	_blow(battle, USER, FOE_3, 10_000)
	assert_eq(_landed_on(battle, hurts, FOE), _ints([FOE_2]), "of the living")
	_blow(battle, USER, FOE_2, 10_000)
	assert_eq(_landed_on(battle, hurts, FOE), _ints([]), "nobody when there is no other")

	var mends: AbilityDef = _action(
		&"mends", [_st("MENDING", 1.0, 1.0, "ANOTHER", BY_HEALTH)], {"aim": "SELF"}
	)
	battle.combatant(USER).health = 1
	battle.combatant(FRIEND).health = 60
	battle.combatant(OTHER).health = 40
	assert_eq(_landed_on(battle, mends, USER), _ints([OTHER]), "of its side, the weakest other")
	assert_eq(_landed_on(battle, mends, OTHER), _ints([USER]), "which may be the fighter")

	# One that comes later finds its one as it lands.
	battle = _quiet(1, 3)
	var late: AbilityDef = _action(&"late", [_fx("DAMAGE", "ANOTHER", {"delay": 0.5})])
	BattleAbilities.use(battle, battle.combatant(USER), late, battle.combatant(FOE))
	battle.combatant(FOE_3).x = 9.5
	var events: Array[SimEvent] = run_battle(battle, 5)
	assert_eq(_targets(_of_kind(events, SimEvent.Kind.HIT)), _ints([FOE_3]), "found as it lands")
	var places: Array[SimEvent] = _of_kind(events, SimEvent.Kind.EFFECT_LANDED)
	assert_eq(
		event_lines(places), ["EFFECT_LANDED 6 1 0 0 false late at 9.500 within 0.000"], "there"
	)
	_check_its_striker()


## An action for an ally that strikes back at who struck the ally.
func _check_its_striker() -> void:
	var avenge: AbilityDef = _action(
		&"slam", [_fx("DAMAGE", "ITS_STRIKER")], {"aim": "WEAKEST_ALLY"}
	)
	var battle: Battle = _quiet(2, 3)
	assert_eq(_landed_on(battle, avenge, FRIEND), _ints([FOE]), "the nearest when there was none")
	_blow(battle, FOE_2, FRIEND, 5)
	_blow(battle, FOE_3, USER, 5)
	assert_eq(_landed_on(battle, avenge, FRIEND), _ints([FOE_2]), "who struck the ally")
	_give_status(battle, FOE, FRIEND, _st("BURNING", 1.0, 1.0, "TARGET", BY_DAMAGE))
	run_battle(battle, 11)
	assert_eq(_landed_on(battle, avenge, FRIEND), _ints([FOE_2]), "a burn is no strike")
	_give_status(battle, USER, FRIEND, _st("SHIELDED", LONG, 0.9, "TARGET", BY_HEALTH))
	_blow(battle, FOE_3, FRIEND, 5, false, ACTION)
	assert_eq(_landed_on(battle, avenge, FRIEND), _ints([FOE_3]), "an action's, on its shield")
	_blow(battle, USER, FOE_3, 10_000)
	assert_eq(_landed_on(battle, avenge, FRIEND), _ints([FOE]), "the nearest once it has fallen")


## Whom [param ability], used by hero 1 on fighter [param target] now, strikes or gives a status.
func _landed_on(battle: Battle, ability: AbilityDef, target: int) -> Array[int]:
	battle.drain_events()
	BattleAbilities.use(battle, battle.combatant(USER), ability, battle.combatant(target))
	var told: Array[SimEvent.Kind] = [SimEvent.Kind.HIT, SimEvent.Kind.STATUS_BEGAN]
	return _targets(_of_kinds(battle.drain_events(), told))


# --- R7 ------------------------------------------------------------------------


func test_r7_a_blow_happens_again() -> void:
	var echo: AbilityDef = Content.ability(ECHO)
	var battle: Battle = _quiet(3, 3)
	assert_eq(_told_by(battle, USER, echo, FRIEND), NOTHING, "nothing to repeat")
	# The user is mighty and the foe marked and in armour: that is all in the blow already.
	battle.combatant(FOE_2).armor = 5
	_give_status(battle, USER, FOE_2, _st("MARKED", LONG, 2.0, "TARGET"))
	_give_status(battle, USER, USER, _st("MIGHTY", LONG, 2.0, "SELF"))
	_blow(battle, FRIEND, FOE_2, 40)
	var used: String = "ABILITY_USED 1 1 2 0 false echo"
	var again: Array[String] = [used, "HIT 1 1 12 40 false echo"]
	assert_eq(_told_by(battle, USER, echo, FRIEND), again, "the same number on the same enemy")
	_give_status(battle, USER, USER, _st("KEEN", LONG, 1.0, "SELF"))
	assert_eq(_told_by(battle, USER, echo, FRIEND), again, "no more critical than it was")
	_blow(battle, FRIEND, FOE_2, 90, true, ACTION)
	again = [used, "HIT 1 1 12 90 true echo"]
	assert_eq(_told_by(battle, USER, echo, FRIEND), again, "and as critical, an action's too")
	assert_eq(_told_by(battle, USER, echo, USER), NOTHING, "never a repeated one")

	# A status's blow is not one. The best is the hardest of the fight.
	_blow(battle, FRIEND, FOE_2, 10)
	_give_status(battle, FRIEND, FOE_2, _st("BURNING", 1.0, 20.0, "TARGET", BY_DAMAGE))
	var burned: Array[SimEvent] = _of_kind(run_battle(battle, 11), SimEvent.Kind.HIT, FRIEND)
	assert_has(_amounts(burned), 400, "setup: the hardest of all is a burn's")
	assert_has(_told_by(battle, USER, echo, FRIEND), "HIT 12 1 12 10 false echo", "its last blow")
	var best: AbilityDef = _action(
		&"best",
		[_fx("REPEAT", "TARGET", {"best": true, "multiplier": 0.5})],
		{"aim": "DAMAGE_ALLY"}
	)
	assert_has(_told_by(battle, USER, best, FRIEND), "HIT 12 1 12 45 true best", "half its best")

	# Every ally's: each on the enemy it struck, or on the one nearest the ally once that one fell.
	_blow(battle, OTHER, FOE_3, 25)
	_blow(battle, USER, FOE_2, 10_000)
	battle.combatant(FRIEND).x = 10.9
	var all: AbilityDef = _action(&"all", [_fx("REPEAT", "ALLIES")], {"aim": "SELF"})
	assert_eq(
		_told_by(battle, USER, all, USER),
		[
			"ABILITY_USED 12 1 1 0 false all",
			"HIT 12 1 11 10000 false all",
			"DIED 12 11 -1 0 false",
			"HIT 12 1 13 10 false all",
			"HIT 12 1 13 25 false all",
		],
		"the user's own, the friend's and the other's"
	)


# --- R8 ------------------------------------------------------------------------


func test_r8_a_blow_never_happened() -> void:
	var rewind: AbilityDef = Content.ability(REWIND)
	var battle: Battle = _quiet(2, 3)
	var friend: Combatant = battle.combatant(FRIEND)
	assert_eq(_told_by(battle, USER, rewind, FRIEND), NOTHING, "nothing to take back")
	# A shield stops 15 of the second. The user's might and the enemy's armour change nothing.
	_give_status(battle, USER, USER, _st("MIGHTY", LONG, 2.0, "SELF"))
	_give_status(battle, USER, USER, _st("KEEN", LONG, 1.0, "SELF"))
	battle.combatant(FOE_3).armor = 5
	_blow(battle, FOE_2, FRIEND, 30, true)
	_give_status(battle, USER, FRIEND, _st("SHIELDED", LONG, 0.15, "TARGET", BY_HEALTH))
	_blow(battle, FOE_3, FRIEND, 40, false, ACTION)
	assert_eq(friend.health, 45, "setup: 30 and 25 taken")
	var used: String = "ABILITY_USED 1 1 2 0 false rewind"
	assert_eq(
		_told_by(battle, USER, rewind, FRIEND),
		[used, "HEALED 1 1 2 25 false rewind", "HIT 1 1 13 25 false rewind"],
		"what it took is given back, and taken from who dealt it"
	)
	assert_eq(
		_told_by(battle, USER, rewind, FRIEND),
		[used, "HEALED 1 1 2 30 false rewind", "HIT 1 1 12 30 false rewind"],
		"then the one before"
	)
	assert_eq(friend.health, 100, "as if neither had been")
	assert_eq(_told_by(battle, USER, rewind, FRIEND), NOTHING, "and there are no more")

	# Three back are remembered; a burn's are none; and who dealt them may have fallen.
	for amount: int in [1, 2, 3, 4]:
		_blow(battle, FOE_3, FRIEND, amount)
	_give_status(battle, FOE_2, FRIEND, _st("BURNING", 1.0, 1.0, "TARGET", BY_DAMAGE))
	run_battle(battle, 11)
	assert_eq(friend.health, 85, "setup: 10 in blows and 5 of a burn")
	_blow(battle, USER, FOE_3, 10_000)
	var twice: AbilityDef = _action(
		&"twice", [_fx("UNDO", "ALLIES", {"multiplier": 2.0})], {"aim": "SELF"}
	)
	for amount: int in [4, 3, 2]:
		assert_eq(
			_told_by(battle, USER, twice, USER),
			[
				"ABILITY_USED 12 1 1 0 false twice",
				"HEALED 12 1 2 %d false twice" % amount,
				"HIT 12 1 11 %d false twice" % (2 * amount),
			],
			"the last still there; the nearest pays, twice over"
		)
	assert_eq(_told_by(battle, USER, twice, USER), NOTHING, "the first is forgotten")


# --- R9 ------------------------------------------------------------------------


func test_r9_what_was_taken_is_kept() -> void:
	# A shield of all it has kept, as much for the foe, and half of it back a second later.
	var shell: AbilityDef = Content.ability(SHELL)
	var battle: Battle = _quiet(1, 1)
	var user: Combatant = battle.combatant(USER)
	_blow(battle, FOE, USER, 30)
	assert_eq(_shell(battle, shell), [30, 30], "a blow of 30")
	assert_eq(_healed_later(battle), 15, "half of it, a second later")
	_blow(battle, FOE, USER, 20, false, ACTION)
	assert_eq(_shell(battle, shell), [20, 20], "what its shield stopped, and only what came since")
	_blow(battle, FOE, USER, 7)
	assert_eq(_healed_later(battle), 10, "of the 20 it was used with, whatever came since")
	assert_eq(_shell(battle, shell), [7, 7], "which is kept for the next")
	run_battle(battle, 10)

	# A burn's too; and never more than its health at its most.
	_give_status(battle, FOE, USER, _st("BURNING", 1.0, 0.8, "TARGET", BY_DAMAGE))
	run_battle(battle, 10)
	assert_eq(_shell(battle, shell), [4, 4], "a burn of 4")
	run_battle(battle, 10)
	for i: int in 3:
		user.health = 100
		_blow(battle, FOE, USER, 60)
	assert_eq(_shell(battle, shell), [100, 100], "180, but no more than its 100")
	run_battle(battle, 60)

	# With nothing kept there is no shield, and only the least a blow does.
	assert_eq(_shell(battle, shell), [0, 1], "nothing kept")
	# Not taken by an ability that lands on nobody, nor by one that is not measured by it.
	_blow(battle, FOE, USER, 12)
	var short: AbilityDef = _action(
		&"short", [_fx("DAMAGE", "ENEMIES", {"damage_from": "KEPT", "radius": 1.0})]
	)
	assert_eq(_told_by(battle, USER, short, FOE), NOTHING, "setup: it lands on nobody")
	assert_eq(_told_by(battle, USER, _action(&"slam", [_fx("DAMAGE", "TARGET")]), FOE).size(), 2)
	assert_eq(_shell(battle, shell), [12, 12], "it is all there still")


## Hero 1 uses [param shell] now: how strong a shield it puts on, 0 for none, and how hard it hits.
func _shell(battle: Battle, shell: AbilityDef) -> Array[int]:
	battle.drain_events()
	var user: Combatant = battle.combatant(USER)
	assert_true(BattleAbilities.use(battle, user, shell, user), "setup: it is used")
	var strong: int = 0
	var hard: int = 0
	for event: SimEvent in battle.drain_events():
		if event.kind == SimEvent.Kind.STATUS_BEGAN:
			strong = roundi(event.strength)
		elif event.kind == SimEvent.Kind.HIT:
			hard = event.amount
	return [strong, hard]


## What hero 1 is healed by in the next second.
func _healed_later(battle: Battle) -> int:
	battle.combatant(USER).health = 1
	var healed: Array[SimEvent] = _of_kind(run_battle(battle, 10), SimEvent.Kind.HEALED, USER)
	assert_eq(healed.size(), 1, "setup: one heal a use")
	return healed[0].amount if not healed.is_empty() else 0


# --- R11, R12 ------------------------------------------------------------------


func test_r12_an_augment_changes_the_abilitys_own() -> void:
	# 10 times 3, twice as hard, less 4 of armour.
	var heavy: Dictionary = {"multiplier": 3.0}
	var sure: Dictionary = heavy.merged({"critical": true})
	var battle: Battle = _quiet()
	battle.combatant(FOE).armor = 4
	var slam: AbilityDef = _action(&"slam", [_fx("DAMAGE", "TARGET", heavy)])
	assert_has(_told_by(battle, USER, slam, FOE), "HIT 1 1 11 26 false slam")
	slam = _action(&"slam", [_fx("DAMAGE", "TARGET", sure)])
	assert_has(_told_by(battle, USER, slam, FOE), "HIT 1 1 11 56 true slam", "always critical")

	# One that does two blows, the first of them in its data the last to land, a heal, a friend's
	# blow of 8 again and a shield.
	var ability: AbilityDef = _action(
		&"medley",
		[
			_fx("DAMAGE", "NEAREST_ENEMY", {"multiplier": 2.0, "delay": 0.2}),
			_fx("DAMAGE", "NEAREST_ENEMY", {"multiplier": 4.0}),
			_fx("HEAL", "SELF", BY_HEALTH.merged({"multiplier": 0.1})),
			_fx("REPEAT", "TARGET"),
			_st("SHIELDED", LONG, 0.1, "SELF", BY_HEALTH),
		],
		{"aim": "DAMAGE_ALLY"}
	)
	var more: Array[AbilityEffect] = [_fx("DAMAGE", "NEAREST_ENEMY", {"delay": 0.3})]
	ability.augments = [
		_augment(&"stronger", {"strengthens": 0.5}),
		_augment(&"sharper", {"crits": true}),
		_augment(&"more", {"adds": more}),
		_augment(&"still_stronger", {"strengthens": 1.0}),
	]
	var table: Array[Array] = [
		[[], "40, heal 10, 8, shield 10, 20"],
		[[&"stronger"], "60, heal 15, 12, shield 10, 30"],
		[[&"sharper"], "40, heal 10, 8, shield 10, 40!"],
		[[&"more"], "40, heal 10, 8, shield 10, 20, 10"],
		[[&"stronger", &"sharper", &"more"], "60, heal 15, 12, shield 10, 60!, 10"],
		[[&"stronger", &"still_stronger"], "120, heal 30, 24, shield 10, 60"],
		[[], "40, heal 10, 8, shield 10, 20"],
	]
	for row: Array in table:
		var taken: Array[StringName] = []
		taken.assign(row[0] as Array)
		battle = _quiet()
		_blow(battle, FRIEND, FOE, 8)
		battle.combatant(USER).health = 1
		battle.drain_events()
		var as_taken: AbilityDef = ability.augmented(taken)
		BattleAbilities.use(battle, battle.combatant(USER), as_taken, battle.combatant(FRIEND))
		assert_eq(_came_of(run_battle(battle, 4)), row[1] as String, "with %s" % [taken])


func _augment(id: StringName, props: Dictionary) -> AugmentDef:
	var augment := AugmentDef.new()
	augment.id = id
	_set_all(augment, props)
	return augment


## What the blows ("!" for a critical one), heals and shields of [param events] came to, in order.
func _came_of(events: Array[SimEvent]) -> String:
	var came := PackedStringArray()
	for event: SimEvent in events:
		match event.kind:
			SimEvent.Kind.HIT:
				came.append("%d%s" % [event.amount, "!" if event.flag else ""])
			SimEvent.Kind.HEALED:
				came.append("heal %d" % event.amount)
			SimEvent.Kind.STATUS_BEGAN:
				came.append("shield %d" % roundi(event.strength))
	return ", ".join(came)


# --- R13 -----------------------------------------------------------------------


func test_r13_stood_up_once() -> void:
	var raises: AbilityDef = _action(
		&"raises", [_fx("REVIVE", "ALLIES", {"revive_share": 0.5})], {"aim": "SELF"}
	)
	var battle: Battle = _quiet(3, 1)
	_blow(battle, FOE, FRIEND, 1000)
	var used: String = "ABILITY_USED 1 1 1 0 false raises"
	assert_eq(_told_by(battle, USER, raises, USER), [used, "REVIVED 1 1 2 50 false"], "stood up")
	_blow(battle, FOE, FRIEND, 1000)
	assert_eq(_told_by(battle, USER, raises, USER), NOTHING, "the second time does nothing")
	assert_false(battle.combatant(FRIEND).is_alive(), "it stays down")
	_blow(battle, FOE, OTHER, 1000)
	assert_eq(
		_told_by(battle, USER, raises, USER), [used, "REVIVED 1 1 3 50 false"], "one who was not"
	)
	# Another fight, another time.
	for hero: Combatant in battle.heroes:
		hero.health = hero.max_health
	battle = _battle(battle.heroes, [_dummy(FOE)])
	battle.step()
	_blow(battle, FOE, FRIEND, 1000)
	assert_has(_told_by(battle, USER, raises, USER), "REVIVED 1 1 2 50 false", "once a fight")


# --- R14 -----------------------------------------------------------------------


func test_r14_each_is_seen_and_credited() -> void:
	var main: Main = make_main()
	add_child_autofree(main)
	for part: Node in [main.driver, main.world, main.effects, main.hud]:
		part.set_process(false)
	await _check_the_marks(main)
	_check_what_a_stop_ends(main)
	_check_a_landing_on_the_stopped(main)
	_check_the_pictures()
	var party: Party = full_party().party
	_check_what_keen_adds(party)
	_check_a_blow_again_is_its_users(party)
	_check_whose_a_blow_that_waited_is(party)


## A hero with each status in turn, told as a fight tells it: what is drawn over its head.
func _check_the_marks(main: Main) -> void:
	var bearer: int = main.simulation.party.heroes[0].id
	var sprite: CharacterSprite = main.world.character(bearer)
	var over_it: Dictionary[int, Array] = {
		AbilityEffect.Status.KEEN: ["mark:keen"],
		AbilityEffect.Status.BLINDED: ["mark:blinded"],
		AbilityEffect.Status.STOPPED: ["mark:stopped"],
	}
	for status: int in over_it:
		var what: String = ShownStatus.status_name(status)
		assert_not_null(StatusMarks.icon(status), "%s has a mark" % what)
		assert_eq(await _drawn_with(main, bearer, [status]), over_it[status], "%s alone" % what)
		var held: bool = status == AbilityEffect.Status.STOPPED
		assert_eq(sprite.held, held, "%s: it stands still, or moves" % what)
	var both: Array[int] = [AbilityEffect.Status.STUNNED, AbilityEffect.Status.STOPPED]
	assert_eq(await _drawn_with(main, bearer, both), ["mark:stopped"], "no stars under a clock")
	assert_true(sprite.held)
	assert_eq(await _drawn_with(main, bearer, []), [], "nothing once they end")
	assert_false(sprite.held, "and it moves again")

	var in_the_row: Array[int] = []
	for kinds: Array in Showcase.HERO_STATUSES + Showcase.MONSTER_STATUSES:
		in_the_row.append_array(kinds)
	for status: int in over_it:
		assert_has(in_the_row, status, "the showcase shows %s" % ShownStatus.status_name(status))


## What is drawn on hero [param bearer] once it has [param statuses] and no other.
func _drawn_with(main: Main, bearer: int, statuses: Array[int]) -> Array[String]:
	for status: int in AbilityEffect.Status.size():
		var kind := SimEvent.Kind.STATUS_ENDED
		if statuses.has(status):
			kind = SimEvent.Kind.STATUS_BEGAN
		_tell(main, kind, bearer, bearer, &"", status)
	main.effects.advance(0.02)
	await _frames()
	return main.effects.ability_effects.marks.drawn(bearer)


## Everything on screen is told of an event of [param kind] now, 100 ticks long.
func _tell(
	main: Main, kind: SimEvent.Kind, by: int, on: int, ability: StringName, status: int = -1
) -> void:
	var event := SimEvent.new(kind, main.simulation.tick, by, on, 100)
	event.ability_id = ability
	event.status = status
	event.strength = 1.0
	main.world._show(event, true)
	main.world.sim_event.emit(event)


## A fight: what a wind-up begins on screen ends as its fighter is stopped, as it does for one
## stunned: a hero's move and its ability's act, and what tells of a guardian's blow.
func _check_what_a_stop_ends(main: Main) -> void:
	var sim: Simulation = main.simulation
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS), "setup: a fight")
	for i: int in 2:  # the first catches up with it
		main.world.sync(0.02)
	var bard: int = hero_of(sim.party, &"bard").id
	var foe: int = sim.expedition.battle.monsters[0].id
	var shows: Dictionary[String, Callable] = {
		"move": func() -> bool: return main.world.character(bard).moves.is_moving(),
		"act": func() -> bool: return _shows(main, &"bard", &"upbeat", bard),
		"tell": func() -> bool: return main.world.guardian_looks._looks[&"quake"].hangs_on(foe),
	}
	var shown: Callable = func(what: String) -> bool: return shows[what].call()
	for status: int in AbilityEffect.HOLDING:
		_tell(main, SimEvent.Kind.ABILITY_STARTED, bard, foe, &"bassline")
		_tell(main, SimEvent.Kind.ABILITY_STARTED, foe, bard, &"quake")
		assert_eq(shows.keys().filter(shown), shows.keys(), "setup: all three are begun")
		for held: int in [bard, foe]:
			_tell(main, SimEvent.Kind.STATUS_BEGAN, foe, held, &"", status)
		assert_eq(shows.keys().filter(shown), [], ShownStatus.status_name(status))


## True while the drawer of [param class_id] shows an act of [param look] by fighter [param by].
func _shows(main: Main, class_id: StringName, look: StringName, by: int) -> bool:
	return main.world.class_drawers.drawer(class_id).find(look, by) != null


## In that fight the Rogue steps to a monster it has stopped, no fighter using anything else: the
## stab that comes later is drawn as it comes, though its blow waits.
func _check_a_landing_on_the_stopped(main: Main) -> void:
	var battle: Battle = main.simulation.expedition.battle
	var rogue: int = hero_of(main.simulation.party, &"rogue").id
	var foe: Combatant = battle.monsters[0]
	for fighter: Combatant in battle.fighters():
		_give(fighter, [])
	_give_status(battle, rogue, foe.id, _st("STOPPED", LONG, 1.0, "TARGET"))
	BattleAbilities.use(battle, battle.combatant(rogue), Content.ability(&"shadowstep"), foe)
	var drawn: Array[bool] = []
	for i: int in 5:
		main.simulation.step()
		main.world.sync(GamePace.real_of_ticks(1))
		drawn.append(_shows(main, &"rogue", &"stab", rogue))
	assert_eq(drawn, [false, false, false, false, true] as Array[bool], "half a second later")
	assert_true(foe.memory.waiting.any(func(blow: Blow) -> bool: return blow.later), "setup")


## An augment that leaves each new status, makes a blow happen again or undoes one, strengthens and
## crits has a picture of its own.
func _check_the_pictures() -> void:
	var drawn: PackedStringArray = PixelSheet.load_sheet(AugmentPicture.SHEET).part_names
	var augments: Dictionary[String, Dictionary] = {
		"keen": {"adds": _one(_st("KEEN", 1.0, 1.0, "SELF"))},
		"blinded": {"adds": _one(_st("BLINDED", 1.0, 1.0, "TARGET"))},
		"stopped": {"adds": _one(_st("STOPPED", 1.0, 1.0, "TARGET"))},
		"repeat": {"adds": _one(_fx("REPEAT", "ALLIES"))},
		"undo": {"adds": _one(_fx("UNDO", "ALLIES"))},
		"strengthens": {"strengthens": 0.5},
		"crits": {"crits": true},
		"widens": {"widens": 1.0},
	}
	var taken: Dictionary[StringName, String] = {}
	for what: String in augments:
		var picture: StringName = AugmentPicture.of(_augment(&"made_here", augments[what]))
		assert_has(drawn, String(picture), "%s has a picture" % what)
		assert_false(taken.has(picture), "%s shares %s's" % [what, taken.get(picture, "none")])
		taken[picture] = what


func _one(effect: AbilityEffect) -> Array[AbilityEffect]:
	return [effect]


## A fight of the Rogue's, whom the Bard makes keen, told to a tally. Its strikes are critical one
## time in four of themselves, and at 0.5 half the rest: six tenths of the whole chance is the
## Bard's. An action's blows have no chance but that.
func _check_what_keen_adds(party: Party) -> void:
	var rogue: int = hero_of(party, &"rogue").id
	var bard: int = hero_of(party, &"bard").id
	var props: Dictionary = QUICK.merged({"damage": 1000, "crit_chance": 0.25})
	var theirs: Array = [_dummy(MONSTER, {"max_health": ENDLESS})]
	var battle: Battle = _battle([_hero(rogue, props), _hero(bard, IDLE)], theirs)
	_give_status(battle, bard, rogue, _st("KEEN", LONG, 0.5, "TARGET"))
	var slam: AbilityDef = _action(&"slam", [_fx("DAMAGE", "TARGET", {"critical": true})])
	var stab: AbilityDef = _action(
		&"stab", [_fx("DAMAGE", "TARGET", {"delay": 0.1, "repeats": 20, "every": 0.1})]
	)
	for ability: AbilityDef in [slam, stab]:
		BattleAbilities.use(battle, battle.combatant(rogue), ability, battle.combatant(MONSTER))
	var tally := Tally.new()
	tally.buffs.party = party
	var by_deed: Dictionary[String, int] = {}
	for event: SimEvent in run_battle(battle, 200):
		var before: int = _credited(bard, tally)
		tally.observe(event)
		if event.kind != SimEvent.Kind.HIT:
			continue
		var given: float = 0.0
		if event.flag and event.ability_id != &"slam":
			given = 0.5 if event.ability_id == &"stab" else 0.5 * 0.6
		var points: int = _credited(bard, tally) - before
		if absf(points - event.amount * given) > 1.0:
			fail_test("%d of %s are the Bard's" % [points, event_line(event)])
		var deed: String = "%s%s" % [event.ability_id, "!" if event.flag else ""]
		by_deed[deed] = by_deed.get(deed, 0) + 1
	by_deed.sort()
	assert_eq(by_deed.keys(), ["", "!", "slam!", "stab", "stab!"], "setup: blows of every kind")
	assert_gt(_credited(bard, tally), 0, "what being keen added is the Bard's")
	assert_eq(tally.by_ability(bard, Tally.Measure.DAMAGE, Tally.Span.SESSION).keys(), ["Buffs"])


## The Bard repeats a blow of the Rogue's and undoes one on the Cleric, mighty by the Cleric's gift
## and keen by the Rogue's, on a foe the Cleric has marked: none of it has a part in either.
func _check_a_blow_again_is_its_users(party: Party) -> void:
	var rogue: int = hero_of(party, &"rogue").id
	var bard: int = hero_of(party, &"bard").id
	var cleric: int = hero_of(party, &"cleric").id
	var ours: Array = [_hero(rogue, IDLE), _hero(bard, IDLE, SUPPORT), _hero(cleric, IDLE, SUPPORT)]
	var battle: Battle = _battle(ours, [_dummy(MONSTER)])
	_give_status(battle, cleric, bard, _st("MIGHTY", LONG, 2.0, "TARGET"))
	_give_status(battle, rogue, bard, _st("KEEN", LONG, 1.0, "TARGET"))
	_give_status(battle, cleric, MONSTER, _st("MARKED", LONG, 2.0, "TARGET"))
	var tally := Tally.new()
	tally.buffs.party = party
	for event: SimEvent in battle.drain_events():
		tally.observe(event)
	_blow(battle, rogue, MONSTER, 40, true)
	_blow(battle, MONSTER, cleric, 30)
	battle.drain_events()
	for use: Array in [[ECHO, rogue], [REWIND, cleric]]:
		var ability: AbilityDef = Content.ability(use[0] as StringName)
		var target: Combatant = battle.combatant(use[1] as int)
		BattleAbilities.use(battle, battle.combatant(bard), ability, target)
	for event: SimEvent in battle.drain_events():
		tally.observe(event)
	var span := Tally.Span.SESSION
	assert_eq(tally.by_ability(bard, Tally.Measure.DAMAGE, span), {"Echo": 40, "Rewind": 30})
	assert_eq(tally.by_ability(bard, Tally.Measure.HEALING, span), {"Rewind": 30})
	assert_eq([_credited(rogue, tally), _credited(cleric, tally)], [0, 0], "and nobody else's")


## The Rogue deals a foe the Cleric has stopped 200, critical by the Bard's gift alone, which ends
## before the clock runs on; the Cleric has marked the foe by then. Of the 300 that fall the gift
## is half of what was dealt, the stop what it added, and the mark nothing.
func _check_whose_a_blow_that_waited_is(party: Party) -> void:
	var ids: Array[int] = []
	for hero: StringName in [&"rogue", &"bard", &"cleric"]:
		ids.append(hero_of(party, hero).id)
	var ours: Array = ids.map(func(id: int) -> Combatant: return _hero(id, IDLE, SUPPORT))
	var battle: Battle = _battle(ours, [_dummy(MONSTER)])
	_give_status(battle, ids[2], MONSTER, _st("STOPPED", 2.0, 1.5, "TARGET"))
	_give_status(battle, ids[1], ids[0], _st("KEEN", 1.0, 1.0, "TARGET"))
	var slam: AbilityDef = _action(&"slam", [_fx("DAMAGE", "TARGET", {"multiplier": 10.0})])
	BattleAbilities.use(battle, battle.combatant(ids[0]), slam, battle.combatant(MONSTER))
	var events: Array[SimEvent] = run_battle(battle, 15)
	_give_status(battle, ids[2], MONSTER, _st("MARKED", LONG, 2.0, "TARGET"))
	events.append_array(run_battle(battle, 10))
	assert_eq(_amounts(_of_kind(events, SimEvent.Kind.HIT)), _ints([300]), "setup: it falls")
	var tally := Tally.new()
	tally.buffs.party = party
	for event: SimEvent in events:
		tally.observe(event)
	assert_eq(ids.map(_credited.bind(tally)), [100, 100, 100], "each a third")


## The damage hero [param id] has in [param tally].
func _credited(id: int, tally: Tally) -> int:
	return tally.value(id, Tally.Measure.DAMAGE, Tally.Span.SESSION)
