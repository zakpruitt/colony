extends MainFixture
## Acceptance tests for specs/393-the-tally-credits-a-buff/spec.md. A blow of a chosen size is told
## to a [Tally] as a battle tells one: what came before it that says what it is, then its HIT. The
## guardian's fight, the sleep and the statuses put on are the simulation's own. R8 is
## test_380_recorded_games's, its record as it was.

const DAMAGE: Tally.Measure = Tally.Measure.DAMAGE
const LAST: Tally.Span = Tally.Span.LAST_FIGHT
const SESSION: Tally.Span = Tally.Span.SESSION
const MIGHTY: AbilityEffect.Status = AbilityEffect.Status.MIGHTY
const MARKED: AbilityEffect.Status = AbilityEffect.Status.MARKED
const HASTED: AbilityEffect.Status = AbilityEffect.Status.HASTED
const SHIELDED: AbilityEffect.Status = AbilityEffect.Status.SHIELDED

const FOUR: Array[StringName] = [&"knight", &"rogue", &"bard", &"cleric"]
const FOE: int = Expedition.FIRST_MONSTER_ID
## The action used in the tables, whoever uses it: the tally asks only that it deals damage.
const FAN: StringName = &"fan_of_knives"
## How strong each buff of the tables is. The Cleric gives the mark, the Bard the other two.
const STRENGTH: Dictionary[int, float] = {MIGHTY: 1.2, MARKED: 1.2, HASTED: 0.8}
## A blow that each of them, and all of them together, part into whole points.
const BLOW: int = 1008
## The tick a blow lands on, and the one its buffs were put on.
const LANDS_AT: int = 20
const GIVEN_AT: int = 5
const A_SLEEP: float = 300.0

var _party: Party
var _knight: int
var _rogue: int
var _bard: int
var _cleric: int


func before_each() -> void:
	super()
	_party = full_party(FOUR).party
	_knight = hero_of(_party, &"knight").id
	_rogue = hero_of(_party, &"rogue").id
	_bard = hero_of(_party, &"bard").id
	_cleric = hero_of(_party, &"cleric").id


# --- Helpers -------------------------------------------------------------------


func _battle_event(
	kind: SimEvent.Kind,
	tick: int,
	source: int,
	target: int,
	amount: int = 0,
	ability: StringName = &"",
	status: int = -1,
	strength: float = 0.0
) -> SimEvent:
	var event := SimEvent.new(kind, tick, source, target, amount)
	event.ability_id = ability
	event.status = status
	event.strength = strength
	return event


## [param giver] puts status [param kind], [param strength] strong, on [param bearer].
func _buff_told(kind: int, giver: int, bearer: int, strength: float) -> SimEvent:
	return _battle_event(
		SimEvent.Kind.STATUS_BEGAN, GIVEN_AT, giver, bearer, 100, &"", kind, strength
	)


## The buffs of [param kinds] for a blow of [param striker]'s, as [constant STRENGTH] has them.
func _buffs_told(kinds: Array, striker: int) -> Array[SimEvent]:
	var told: Array[SimEvent] = []
	for kind: int in kinds:
		var giver: int = _cleric if kind == MARKED else _bard
		told.append(_buff_told(kind, giver, FOE if kind == MARKED else striker, STRENGTH[kind]))
	return told


## A blow of [param amount] by hero [param striker] on the foe: a "strike" (wound up), an "action"
## as it is used, an action's later "landing", or by its name a status of theirs working.
func _blow_told(deed: String, striker: int, amount: int = BLOW) -> Array[SimEvent]:
	var told: Array[SimEvent] = []
	var before: int = LANDS_AT - 2
	var blow: SimEvent = _battle_event(SimEvent.Kind.HIT, LANDS_AT, striker, FOE, amount)
	blow.ability_id = FAN if deed != "strike" else &""
	blow.later = deed == "landing"
	match deed:
		"strike":
			told.append(_battle_event(SimEvent.Kind.ATTACK_STARTED, before, striker, FOE, 2))
		"action":
			told.append(_battle_event(SimEvent.Kind.ABILITY_STARTED, before, striker, FOE, 2, FAN))
			told.append(_battle_event(SimEvent.Kind.ABILITY_USED, LANDS_AT, striker, FOE, 0, FAN))
		"landing":
			told.append(_battle_event(SimEvent.Kind.EFFECT_LANDED, LANDS_AT, striker, 1, 0, FAN))
		_:
			var kind: int = AbilityEffect.Status[deed]
			var put_on: int = LANDS_AT - Simulation.TICKS_PER_SECOND
			told.append(
				_battle_event(
					SimEvent.Kind.STATUS_BEGAN, put_on, striker, FOE, 40, FAN, kind, amount
				)
			)
			blow.status = kind
	told.append(blow)
	return told


## A new tally of the party that has heard [param events].
func _tally_after(events: Array[SimEvent]) -> Tally:
	var tally := Tally.new()
	tally.buffs.party = _party
	for event: SimEvent in events:
		tally.observe(event)
	return tally


## The damage the Rogue, the Bard and the Cleric have in [param tally].
func _had(tally: Tally, span: Tally.Span = SESSION) -> Array[int]:
	var found: Array[int] = []
	for id: int in [_rogue, _bard, _cleric]:
		found.append(tally.value(id, DAMAGE, span))
	return found


## All the damage in [param tally] of [param party]'s four.
static func _party_total(tally: Tally, party: Party, span: Tally.Span = SESSION) -> int:
	var total: int = 0
	for hero: Hero in party.heroes:
		total += tally.value(hero.id, DAMAGE, span)
	return total


## The damage by ability of each of [param party]'s four in [param tally]'s session.
static func _lines_of_all(tally: Tally, party: Party) -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	for hero: Hero in party.heroes:
		found[hero.id] = tally.by_ability(hero.id, DAMAGE, SESSION)
	return found


## What the Bard's `Buffs` line says in [param tally]'s session.
func _buffs_of_the_bard(tally: Tally) -> int:
	return tally.by_ability(_bard, DAMAGE, SESSION).get("Buffs", 0)


# --- R1, R2 --------------------------------------------------------------------


func test_r1_the_giver_is_credited() -> void:
	var all: Array[int] = [MIGHTY, MARKED, HASTED]
	# What the Rogue who strikes, the Bard and the Cleric have of a blow of 1,008.
	var table: Array[Array] = [
		["strike", [], [1008, 0, 0]],
		["strike", [MIGHTY], [840, 168, 0]],
		["strike", [MARKED], [840, 0, 168]],
		["strike", [HASTED], [864, 144, 0]],
		["strike", all, [600, 144 + 120, 144]],
	]
	# Haste brings no action sooner, nor its later landings.
	for deed: String in ["action", "landing"]:
		table.append([deed, [], [1008, 0, 0]])
		table.append([deed, [MIGHTY], [840, 168, 0]])
		table.append([deed, [MARKED], [840, 0, 168]])
		table.append([deed, [HASTED], [1008, 0, 0]])
		table.append([deed, all, [700, 154, 154]])
	for deed: String in ["BLEEDING", "BURNING"]:
		table.append([deed, [], [1008, 0, 0]])
		table.append([deed, [MIGHTY], [1008, 0, 0]])
		table.append([deed, [MARKED], [840, 0, 168]])
		table.append([deed, [HASTED], [1008, 0, 0]])
		table.append([deed, all, [840, 0, 168]])
	for row: Array in table:
		var deed: String = row[0]
		var kinds: Array = row[1]
		var parts: Array = row[2]
		var tally: Tally = _tally_after(_buffs_told(kinds, _rogue) + _blow_told(deed, _rogue))
		var what: String = "%s under %s" % [deed, kinds.map(ShownStatus.status_name)]
		assert_eq(_had(tally) as Array, parts, what)
		assert_eq(_party_total(tally, _party), BLOW, "%s: each point once" % what)
	# The spec's own: a swing of 0.2 s and 0.5 s at 0.8. The Knight's, 0.4 s and 1.2 s, saves 0.24 s.
	var own: Tally = _tally_after(_buffs_told([HASTED], _rogue) + _blow_told("strike", _rogue, 70))
	assert_eq(_had(own), [60, 10, 0] as Array[int], "a seventh of it is the giver's")
	var slow: Tally = _tally_after(
		_buffs_told([HASTED], _knight) + _blow_told("strike", _knight, 1000)
	)
	assert_eq(slow.value(_knight, DAMAGE, SESSION), 850, "its class's swing")
	assert_eq(slow.value(_bard, DAMAGE, SESSION), 150)
	# A buff that is over adds nothing.
	var over: Array[SimEvent] = _buffs_told([MIGHTY], _rogue)
	over.append(_battle_event(SimEvent.Kind.STATUS_ENDED, 15, _bard, _rogue, 0, &"", MIGHTY))
	assert_eq(_had(_tally_after(over + _blow_told("strike", _rogue))), [1008, 0, 0] as Array[int])


func test_r1_whole_points_none_lost() -> void:
	var all: Array[int] = [MIGHTY, MARKED, HASTED]
	var times: float = 1.2 * 1.2 * (0.7 / 0.6)
	var above: Array[float] = [0.2 + 0.7 / 0.6 - 1.0, 0.2]
	for amount: int in range(1, 200):
		var tally: Tally = _tally_after(
			_buffs_told(all, _rogue) + _blow_told("strike", _rogue, amount)
		)
		var had: Array[int] = _had(tally)
		var rest: float = amount - amount / times
		var parts: Array[float] = [amount / times]
		for each: float in above:
			parts.append(rest * each / (above[0] + above[1]))
		assert_eq(had[0] + had[1] + had[2], amount, "a blow of %d adds up" % amount)
		for i: int in 3:
			assert_almost_eq(float(had[i]), parts[i], 0.9999, "of %d, the part %d" % [amount, i])


func test_r1_a_real_fight() -> void:
	var sim: Simulation = full_party(FOUR, 19)
	before_guardian(sim, 20, 0.0, true, true)
	var tally := Tally.new()
	tally.buffs.party = sim.party
	var events: Array[SimEvent] = run_until_told(
		sim, SimEvent.Kind.ENCOUNTER_STARTED, LIMIT_TICKS_90_S
	)
	assert_true(guardian_fought(sim), "setup: a guardian's fight")
	events.append_array(run_until_told(sim, SimEvent.Kind.ENCOUNTER_ENDED, LIMIT_TICKS_3_MIN))
	var struck: Dictionary[int, int] = {}
	var total: int = 0
	for event: SimEvent in events:
		tally.observe(event)
		if event.kind != SimEvent.Kind.HIT or event.target_id < Expedition.FIRST_MONSTER_ID:
			continue
		struck[event.source_id] = struck.get(event.source_id, 0) + event.amount
		total += event.amount
	assert_gt(total, 0, "setup: a fight with blows in it")
	assert_eq(
		_party_total(tally, sim.party, LAST), total, "the party's total is the sum of its blows"
	)
	assert_gt(tally.value(_bard, DAMAGE, LAST), struck[_bard], "the Bard has more than its own")
	for id: int in [_knight, _rogue]:
		assert_lt(tally.value(id, DAMAGE, LAST), struck[id], "hero %d strikes under its songs" % id)
	for hero: Hero in sim.party.heroes:
		var lines: int = 0
		for amount: int in tally.by_ability(hero.id, DAMAGE, LAST).values():
			lines += amount
		assert_eq(lines, tally.value(hero.id, DAMAGE, LAST), "%s: lines add up" % hero.class_id)


# --- R3 ------------------------------------------------------------------------


func test_r3_its_own_buff() -> void:
	var song: Array[SimEvent] = _buffs_told([MIGHTY, HASTED], _bard)
	var tally: Tally = _tally_after(song + _blow_told("strike", _bard))
	assert_eq(tally.by_ability(_bard, DAMAGE, SESSION), {"Strikes": BLOW}, "its strikes")
	tally = _tally_after(song + _blow_told("action", _bard))
	assert_eq(tally.by_ability(_bard, DAMAGE, SESSION), {"Fan of Knives": BLOW}, "its actions")
	# With the Cleric's mark on the foe too, the Cleric has the mark's part and no more: 154 of the
	# 308 that 1.2 and 1.2 add to 700. The song's 154 stay with the Bard's blow.
	song.append_array(_buffs_told([MARKED], _bard))
	tally = _tally_after(song + _blow_told("action", _bard))
	assert_eq(tally.by_ability(_bard, DAMAGE, SESSION), {"Fan of Knives": 700 + 154})
	assert_eq(tally.by_ability(_cleric, DAMAGE, SESSION), {"Buffs": 154})


# --- R4 ------------------------------------------------------------------------


func test_r4_a_line_named_buffs() -> void:
	var main: Main = _main_of(full_party(FOUR), ROOM_LARGE)
	var tally: TallyWindow = main.hud.tally
	main.ui.windows.open_window(TallyWindow.ID)
	tally.spans.choose(SESSION)
	tally.open_hero(_bard)
	var told: Array[SimEvent] = _buffs_told([MIGHTY], _rogue)
	told.append_array(_blow_told("strike", _bard, 300))
	told.append_array(_blow_told("strike", _rogue))
	main.simulation._events.append_array(told)
	_frame(main, 0)
	var giver: Array[String] = ["Damage by ability", "Strikes 300", "Buffs 168"]
	assert_eq(tally.text.breakdown(), giver, "a line of its own, under a larger one")
	main.simulation._events.append_array(_blow_told("action", _rogue, 2 * BLOW))
	_frame(main, 0)
	giver = ["Damage by ability", "Buffs 504", "Strikes 300"]
	assert_eq(tally.text.breakdown(), giver, "one line for all of it, now the larger")
	tally.open_hero(_rogue)
	var striker: Array[String] = ["Damage by ability", "Fan of Knives 1,680", "Strikes 840"]
	assert_eq(tally.text.breakdown(), striker, "what is left of each blow")
	tally.advance(TallyWindow.ROLL_SECONDS)
	assert_has(tally.text.rows(), "Rogue 2,520 76%")
	assert_has(tally.text.rows(), "Bard 804 24%")


# --- R5 ------------------------------------------------------------------------


func test_r5_both_spans_and_asleep() -> void:
	var told: Array[SimEvent] = []
	for amount: int in [BLOW, 2 * BLOW]:
		told.append(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, 0))
		told.append_array(_buffs_told([MIGHTY], _rogue))
		told.append_array(_blow_told("strike", _rogue, amount))
		told.append(SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, LANDS_AT))
	var fights: Tally = _tally_after(told)
	assert_eq(_had(fights, LAST), [2 * 840, 2 * 168, 0] as Array[int], "the last fight")
	assert_eq(_had(fights, SESSION), [3 * 840, 3 * 168, 0] as Array[int], "the session")
	assert_eq(fights.by_ability(_bard, DAMAGE, LAST), {"Buffs": 2 * 168})
	assert_eq(fights.by_ability(_bard, DAMAGE, SESSION), {"Buffs": 3 * 168})

	# A game that plays, sleeps and plays on, beside the same one awake all along.
	var main: Main = _main_of(full_party(FOUR))
	var saved: Dictionary = _through_json(main.simulation.to_save())
	var twin: Simulation = Simulation.from_save(saved, Main.STAGE_SHAPE)
	var awake := Tally.new()
	awake.buffs.party = twin.party
	for i: int in 300:
		_frame(main, 1, 0.1)
	var before: int = _buffs_of_the_bard(main.hud.tally.tally)
	await _sleep(main, A_SLEEP)
	await _awake(main)
	assert_gt(_buffs_of_the_bard(main.hud.tally.tally), before, "the sleep's fights count")
	for i: int in 300:
		_frame(main, 1, 0.1)
	while twin.tick < main.simulation.tick:
		twin.step()
		for event: SimEvent in twin.drain_events():
			awake.observe(event)
	var slept: Tally = main.hud.tally.tally
	assert_eq(
		_lines_of_all(slept, main.simulation.party),
		_lines_of_all(awake, twin.party),
		"as if it had been watched"
	)
	assert_eq(_party_total(slept, main.simulation.party), _party_total(awake, twin.party))


# --- R6 ------------------------------------------------------------------------


func test_r6_the_tip() -> void:
	var tally: TallyWindow = _main(ROOM_LARGE).hud.tally
	var tip: String = tally.tip.text_for(tally.tab_buttons[DAMAGE])
	var words: String = (
		"Damage each hero dealt to monsters, overkill on a killing blow included."
		+ " What a buff added counts for the hero who gave it"
	)
	assert_true(tip.begins_with(words + ";"), "the words, then the keys that change tab: %s" % tip)


# --- R7 ------------------------------------------------------------------------


## Every status an ability of the game's can put on, base and augment, and a pet's: its ability's
## id and the effect.
static func _every_status() -> Array[Array]:
	var found: Array[Array] = []
	for id: StringName in Content.ability_ids() + Content.monster_ability_ids():
		var ability: AbilityDef = Content.ability(id)
		var effects: Array[AbilityEffect] = ability.effects.duplicate()
		for augment: AugmentDef in ability.augments:
			effects.append_array(augment.adds)
		for effect: AbilityEffect in effects:
			found.append([id, effect])
	for id: StringName in Content.pet_ids():
		found.append([id, Content.pet(id).effect])
	return found.filter(
		func(row: Array) -> bool:
			var effect: AbilityEffect = row[1]
			return effect.does == AbilityEffect.Does.STATUS
	)


func test_r7_the_event_says_how_strong() -> void:
	var rng := SimRng.new(393)
	var kinds: Dictionary[int, bool] = {}
	for row: Array in _every_status():
		var id: StringName = row[0]
		var effect: AbilityEffect = row[1]
		# Measures no two of which are alike, so that each tells which it was made of.
		var kept: int = 83
		var giver: Combatant = Combatant.from_hero(
			make_hero_def(HeroClassDef.Role.SUPPORT, {"damage": 137, "heal_power": 61}), 1, _bard
		)
		var friend: Combatant = Combatant.from_hero(
			make_hero_def(HeroClassDef.Role.DAMAGE, {"max_health": 907}), 1, _rogue
		)
		var foe: Combatant = Combatant.from_monster(make_monster_def({"max_health": 1709}), 1, FOE)
		var heroes: Array[Combatant] = [giver, friend]
		var battle := Battle.new(heroes, [foe] as Array[Combatant], 0.0, 16.0, true, rng)
		var bearer: Combatant = friend if effect.is_helpful() else foe
		BattleStatuses.apply(battle, giver, bearer, effect, id, kept)
		var began: Array[SimEvent] = _of_kind(battle.drain_events(), SimEvent.Kind.STATUS_BEGAN)
		var what: String = "%s's %s" % [id, ShownStatus.status_name(effect.status)]
		assert_eq(began.size(), 1, "%s is put on" % what)
		if began.size() == 1:
			var amount: float = bearer.status(effect.status).amount
			assert_eq(began[0].strength, amount, "%s: as strong as the battle has it" % what)
			kinds[effect.status] = true
	assert_has(kinds, HASTED, "setup: the songs are among them")
	assert_has(kinds, SHIELDED, "setup: and the shields")
	_two_of_one_kind()
	assert_false("power" in StatusBook.new(), "no view works a strength out")
	assert_false("held" in StatusBook.new(), "nor asks who holds what")


## Ember Guard's own shield and its Shared Wall's, half as strong, each told as it is; and the book
## a view reads has each hero's as the battle has it, before a blow on it and after.
func _two_of_one_kind() -> void:
	var guard: AbilityDef = Content.ability(&"ember_guard").augmented([&"shared_wall"])
	var knight: Combatant = Combatant.from_hero(
		make_hero_def(HeroClassDef.Role.TANK, {"max_health": 1000}), 1, _knight
	)
	var friend: Combatant = Combatant.from_hero(
		make_hero_def(HeroClassDef.Role.DAMAGE, {"max_health": 500}), 1, _rogue
	)
	var foe: Combatant = Combatant.from_monster(make_monster_def(), 1, FOE)
	var heroes: Array[Combatant] = [knight, friend]
	var battle := Battle.new(heroes, [foe] as Array[Combatant], 0.0, 16.0, true, SimRng.new(393))
	assert_true(BattleAbilities.use(battle, knight, guard, knight), "setup: the guard goes up")
	battle.deal(foe, friend, 20, false, Battle.Via.ACTION)
	var book := StatusBook.new()
	var told: Array[Vector2i] = []
	for event: SimEvent in battle.drain_events():
		book.observe(event)
		if event.kind == SimEvent.Kind.STATUS_BEGAN and event.status == SHIELDED:
			told.append(Vector2i(event.target_id, roundi(event.strength)))
	var each: Array[Vector2i] = [
		Vector2i(_knight, 200), Vector2i(_knight, 100), Vector2i(_rogue, 50)
	]
	assert_eq(told, each, "two shields of one ability, each at its own strength")
	assert_eq(book.find(_knight, SHIELDED).amount, 200.0, "the stronger holds")
	assert_eq(book.find(_rogue, SHIELDED).full, 50.0, "the wall the Rogue was given")
	assert_eq(book.find(_rogue, SHIELDED).amount, friend.status(SHIELDED).amount, "what is left")
	assert_almost_eq(book.shield_left(_rogue), 0.6, 0.0001, "30 of 50")
