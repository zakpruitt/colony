extends GuardianFixture
## Acceptance tests for specs/395-guardians-grow-furious/spec.md, one per requirement. R9 is the
## table of hours in tools/tests/runs/test_sim_hours.py.

const SEED: int = 395
const KING_STAGE: int = 5
const WEAK_LEVEL: int = 8
## Past what the Slime King asks for, wherever that is set.
const READY_LEVEL: int = 20
const BOSS: int = 100
## The ticks between two rises of a fury, and what each adds to a guardian's damage.
const RISE: int = 100
const SHARE: float = 0.3
## How many rises the fights of R1 go through, and how wide their floor is, in tiles: so narrow that
## a move is used before the first of them.
const RISES: int = 4
const FLOOR: float = 6.0
## A stage this much deeper than an area's first guardian has one too.
const DEEPER: int = 10
const PIPS: int = 12
## Seconds a new pip is white.
const PIP_WHITE: float = 0.3
const ONWARD: String = "The longer the fight, the harder it hits"
## Each guardian at its first stage: health, damage, its move and how strong that is, a share of its
## damage (Ember Breath's each second).
const GUARDIANS: Dictionary[StringName, Array] = {
	&"slime_king": [14_300, 75, &"royal_slam", 0.8],
	&"clay_colossus": [78_000, 410, &"quake", 0.45],
	&"bone_lord": [162_000, 210, &"grave_chill", 1.2],
	&"deep_maw": [480_000, 1_090, &"ember_breath", 0.13],
}
## The level each area's guardian asks for, in the areas' order, and how far from it the starting
## party may first beat it.
const ASKED_FOR: Array[int] = [9, 22, 31, 52]
const NEAR: int = 3
## How many fights of a party against a guardian, each with a room and dice of its own, say at what
## level it wins (as many as `dev.py parties` plays), and how many say how often it wins at one
## level, which three would leave to luck.
const FIGHTS: int = 3
const MANY_FIGHTS: int = 12
## The frames a guardian has to walk to the last hero standing, over those who fell before.
const WALK: int = 90

# --- R1 ------------------------------------------------------------------------


## A fight between a guardian made of [param def] at [param level] and two heroes who cannot fall
## and hardly scratch it, its rolls the same each time.
static func _long_fight(def: MonsterDef, level: int) -> Battle:
	var sturdy: HeroClassDef = make_hero_def(
		HeroClassDef.Role.TANK, {"max_health": 1_000_000_000, "damage": 1}
	)
	var heroes: Array[Combatant] = [
		Combatant.from_hero(sturdy, 1, 1), Combatant.from_hero(sturdy, 1, 2)
	]
	var monsters: Array[Combatant] = [Combatant.from_monster(def, level, BOSS)]
	return Battle.new(heroes, monsters, 0.0, FLOOR, true, SimRng.new(SEED))


## The strikes of a guardian made of [param def] against those of one that never grows furious, in
## the same fight: each is as much heavier as its own fury has risen by then.
func _check_strikes(def: MonsterDef, level: int) -> void:
	var id: StringName = def.id
	var furious := def.duplicate() as MonsterDef
	furious.abilities = []
	var calm := furious.duplicate() as MonsterDef
	calm.fury = 0.0
	var ticks: int = RISES * RISE + RISE / 2
	var hits: Array[SimEvent] = _of_kind(
		run_battle(_long_fight(furious, level), ticks), SimEvent.Kind.HIT, BOSS
	)
	var before: Array[SimEvent] = _of_kind(
		run_battle(_long_fight(calm, level), ticks), SimEvent.Kind.HIT, BOSS
	)
	assert_eq(_ticks_of(hits), _ticks_of(before), "%s at %d: the same strikes" % [id, level])
	var wrong: PackedStringArray = []
	var met: Dictionary[int, bool] = {}
	for i: int in mini(hits.size(), before.size()):
		var risen: int = hits[i].tick / RISE
		met[risen] = true
		var due: float = before[i].amount * (1.0 + def.fury * risen)
		if absf(hits[i].amount - due) > 3.0:
			wrong.append("tick %d: %d, not %s" % [hits[i].tick, hits[i].amount, due])
	assert_eq(met.size(), RISES + 1, "(it strikes before the first rise and after each)")
	assert_eq(wrong, PackedStringArray(), "%s at level %d: its strikes" % [id, level])


## What a guardian's move does, used as often as it can: its blows and the burning it puts on are
## as strong as the fury makes them when it lands.
func _check_move(id: StringName, level: int) -> void:
	var def: MonsterDef = Content.monster(id)
	var first: int = Combatant.from_monster(def, level, BOSS).damage
	var battle: Battle = _long_fight(def, level)
	var boss: Combatant = battle.combatant(BOSS)
	var move: AbilityDef = boss.abilities[0]
	var wrong: PackedStringArray = []
	var met: Dictionary[int, bool] = {}
	for i: int in RISES * RISE + RISE / 2:
		boss.action_ready_tick[move.id] = 0
		battle.step()
		var told: Array[SimEvent] = battle.drain_events()
		if _of_kind(told, SimEvent.Kind.ABILITY_USED, BOSS).is_empty():
			continue
		met[battle.tick / RISE] = true
		var now: float = first * (1.0 + SHARE * (battle.tick / RISE))
		for effect: AbilityEffect in move.effects:
			var burns: bool = (
				effect.does == AbilityEffect.Does.STATUS
				and effect.status == AbilityEffect.Status.BURNING
			)
			var due: float = now * (effect.amount if burns else effect.multiplier)
			var found: Array[float] = []
			if burns:
				for event: SimEvent in _of_kind(told, SimEvent.Kind.STATUS_BEGAN, BOSS):
					found.append(event.strength)
			elif effect.does == AbilityEffect.Does.DAMAGE:
				for event: SimEvent in _of_kind(told, SimEvent.Kind.HIT, BOSS):
					found.append(float(event.amount))
			else:
				continue
			assert_gt(found.size(), 0, "(%s reaches someone)" % move.id)
			for each: float in found:
				if absf(each - due) > 1.5:
					wrong.append("tick %d: %s, not %s" % [battle.tick, each, due])
	assert_eq(met.size(), RISES + 1, "(it is used before the first rise and after each)")
	assert_eq(wrong, PackedStringArray(), "%s at level %d: %s" % [id, level, move.id])


## The burning a breath leaves works at the strength it was put on with, a rise in the middle of it
## or not; the next breath's burns harder.
func _check_burning(level: int) -> void:
	var def: MonsterDef = Content.monster(&"deep_maw")
	var first: int = Combatant.from_monster(def, level, BOSS).damage
	var share: float = Content.ability(&"ember_breath").effects[0].amount
	var battle: Battle = _long_fight(def, level)
	var boss: Combatant = battle.combatant(BOSS)
	var breath: AbilityDef = boss.abilities[0]
	# For each breath: the tick it landed on, and what each second of its burning did after it.
	var breaths: Array[int] = []
	var burned: Dictionary[int, Array] = {}
	for i: int in 2 * RISE + RISE / 2:
		# It is wound up only in time to land shortly before a rise.
		var into: int = battle.tick % RISE
		boss.action_ready_tick[breath.id] = 0 if into >= 65 and into < 80 else FAR
		battle.step()
		for event: SimEvent in battle.drain_events():
			if event.source_id != BOSS:
				continue
			if event.kind == SimEvent.Kind.ABILITY_USED:
				breaths.append(event.tick)
				burned[event.tick] = []
			elif event.kind == SimEvent.Kind.HIT and event.amount < first / 2:
				burned[breaths[-1]].append(Vector2i(event.tick, event.amount))
	assert_gt(breaths.size(), 1, "(a breath before each of two rises)")
	for landed: int in breaths:
		var put_on: int = roundi(roundi(first * (1.0 + SHARE * (landed / RISE))) * share)
		var over: int = 0
		for each: Vector2i in burned[landed]:
			over += 1 if each.x / RISE > landed / RISE else 0
			assert_eq(each.y, put_on, "level %d: put on at %d, at %d" % [level, landed, each.x])
		assert_gt(over, 0, "(it burns on past the rise)")


func test_r1_fury_rises() -> void:
	assert_eq(Battle.FURY_SECONDS, 10.0, "every ten seconds")
	for area_id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(area_id)
		for stage: int in [area.guardian_stage, area.guardian_stage + DEEPER]:
			assert_eq(EncounterRoll.guardian_at(area, stage), area.guardian, "(its stage)")
			_check_strikes(Content.monster(area.guardian), area.level_at(stage))
			_check_move(area.guardian, area.level_at(stage))
	_check_burning(Content.monster(&"deep_maw").base_level)
	# How much a rise adds is the guardian's own.
	var king: MonsterDef = Content.monster(&"slime_king")
	var fiercer := king.duplicate() as MonsterDef
	fiercer.fury = 0.5
	_check_strikes(fiercer, king.base_level)

	# Each rise is told, once, on its tick, and the next fight begins with the damage of the first.
	var battle: Battle = _long_fight(king, KING_STAGE)
	var boss: Combatant = battle.combatant(BOSS)
	var told: Array[SimEvent] = run_battle(battle, 3 * RISE - 1)
	var rises: Array[String] = [
		"FURY_ROSE 100 %d -1 1 false" % BOSS, "FURY_ROSE 200 %d -1 2 false" % BOSS
	]
	assert_eq(event_lines(_of_kind(told, SimEvent.Kind.FURY_ROSE)), rises, "two rises told")
	assert_eq([boss.rises, boss.damage], [2, roundi(king.damage * 1.6)], "60% harder after 20 s")
	var monsters: Array[Combatant] = [boss]
	var again := Battle.new(battle.heroes, monsters, 0.0, FLOOR, true, SimRng.new(SEED))
	assert_eq([boss.rises, boss.damage], [0, king.damage], "a new fight begins calm")
	run_battle(again, RISE)
	assert_eq([boss.rises, boss.damage], [1, roundi(king.damage * 1.3)], "and rises from there")

	# An ordinary fight has none.
	var ordinary: Battle = _long_fight(Content.monster(&"ogre"), KING_STAGE)
	var ogre: Combatant = ordinary.combatant(BOSS)
	var strength: int = ogre.damage
	told = run_battle(ordinary, RISES * RISE)
	assert_gt(_of_kind(told, SimEvent.Kind.HIT, BOSS).size(), 0, "(it fights)")
	assert_eq(_of_kind(told, SimEvent.Kind.FURY_ROSE).size(), 0, "nothing rises")
	assert_eq(ogre.damage, strength, "nor does its damage")

	# The data: a guardian has a fury, and nothing else may.
	for id: StringName in Content.monster_ids():
		var def: MonsterDef = Content.monster(id)
		assert_eq(def.fury, SHARE if def.guardian else 0.0, "%s's fury" % id)
		assert_eq(def.validate(), PackedStringArray(), "%s is usable" % id)
		var other := def.duplicate() as MonsterDef
		for wrong: float in [0.0, -SHARE] if def.guardian else [SHARE, -SHARE]:
			other.fury = wrong
			var problems: String = "\n".join(other.validate())
			assert_string_contains(problems, "fury")


# --- R2 ------------------------------------------------------------------------


## A level-30 party's fight in [param sim] with the guardian of stage 5, or with the first room's
## monsters: none of whom can hurt anyone to speak of.
func _into_a_fight(sim: Simulation, guarded: bool) -> Battle:
	raise_party(sim, STRONG_LEVEL)
	if guarded:
		before_guardian(sim, KING_STAGE, 0.0, true, true)
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_90_S), "setup: a fight")
	assert_eq(guardian_fought(sim), guarded, "setup: of its kind")
	for monster: Combatant in sim.expedition.battle.monsters:
		monster.damage = 1
	sim.drain_events()
	return sim.expedition.battle


## Steps [param sim]'s fight to its tick [param until], or its end, the heroes kept whole and the
## monsters at [param left] thousandths of their health; returns what was told.
static func _hold_until(sim: Simulation, until: int, left: int) -> Array[SimEvent]:
	var told: Array[SimEvent] = []
	var battle: Battle = sim.expedition.battle
	while battle.tick < until and sim.expedition.battle == battle:
		for hero: Combatant in battle.heroes:
			hero.health = hero.max_health
		for monster: Combatant in battle.monsters:
			monster.max_health = NEVER_FALLS
			monster.health = NEVER_FALLS / 1000 * left
		told.append_array(run_ticks(sim, 1))
	return told


func test_r2_no_clock() -> void:
	# Past 90 seconds a guardian's fight goes on, and is won when the guardian falls.
	var sim := Simulation.new(SEED)
	var battle: Battle = _into_a_fight(sim, true)
	var told: Array[SimEvent] = _hold_until(sim, ticks_in(90.0) + 50, 600)
	assert_eq(battle.tick, 950, "past 90 seconds")
	assert_eq(sim.expedition.battle, battle, "the same fight goes on")
	assert_eq(_of_kind(told, SimEvent.Kind.PARTY_WIPED).size(), 0, "nobody is wiped")
	if sim.expedition.battle != null:
		battle.monsters[0].health = 1
		told = run_until_told(sim, SimEvent.Kind.ENCOUNTER_ENDED, RISE)
		assert_true(_of_kind(told, SimEvent.Kind.ENCOUNTER_ENDED)[0].flag, "and it can be won")
		assert_eq(_of_kind(told, SimEvent.Kind.GUARDIAN_SLAIN).size(), 1, "the guardian slain")

	# One that nobody can win is lost at 300, whatever kind of fight it is.
	for guarded: bool in [true, false]:
		var what: String = "a guardian's" if guarded else "an ordinary fight"
		sim = Simulation.new(SEED)
		battle = _into_a_fight(sim, guarded)
		told = _hold_until(sim, Battle.MAX_TICKS - 1, 600)
		assert_eq(battle.tick, 2999, "%s: a tick short of 300 seconds" % what)
		assert_eq(sim.expedition.battle, battle, "%s: still on" % what)
		if sim.expedition.battle == null:
			continue
		# A status still on when the time is up ends before its bearer falls.
		var chill := AbilityEffect.new()
		chill.does = AbilityEffect.Does.STATUS
		chill.status = AbilityEffect.Status.SLOWED
		chill.seconds = 60.0
		chill.amount = 1.2
		BattleStatuses.apply(battle, battle.monsters[0], battle.heroes[0], chill, &"royal_slam")
		told = _hold_until(sim, Battle.MAX_TICKS, 600)
		assert_null(sim.expedition.battle, "%s: over" % what)
		assert_eq(sim.expedition.state, Expedition.State.REVIVING, "%s: lost" % what)
		var fell: Array[int] = []
		var ends: Array[SimEvent.Kind] = []
		for event: SimEvent in told:
			if event.kind == SimEvent.Kind.DIED:
				fell.append(event.source_id)
			if event.kind in [SimEvent.Kind.ENCOUNTER_ENDED, SimEvent.Kind.PARTY_WIPED]:
				ends.append(event.kind)
				assert_false(event.flag, "%s: no flag on %s" % [what, event_line(event)])
		var everyone: Array[int] = []
		for hero: Hero in sim.party.heroes:
			everyone.append(hero.id)
			assert_eq(hero.health, 0, "%s: hero %d is down" % [what, hero.id])
		assert_eq(fell, everyone, "%s: every hero falls, told each" % what)
		var kinds: Array[SimEvent.Kind] = _kinds_of(told)
		assert_eq(
			ends,
			[SimEvent.Kind.ENCOUNTER_ENDED, SimEvent.Kind.PARTY_WIPED] as Array[SimEvent.Kind],
			"%s: then the loss" % what
		)
		assert_true(kinds.has(SimEvent.Kind.STATUS_ENDED), "%s: the status ends" % what)
		assert_lt(
			kinds.rfind(SimEvent.Kind.STATUS_ENDED),
			kinds.find(SimEvent.Kind.DIED),
			"%s: before anyone falls" % what
		)


## Leaves [param battle] one hero standing, and that one and every monster a breath of life and a
## burn: nobody can act, and all of them fall on one tick, a second from now.
static func _to_the_brink(battle: Battle) -> void:
	var burn := AbilityEffect.new()
	burn.does = AbilityEffect.Does.STATUS
	burn.status = AbilityEffect.Status.BURNING
	burn.scale = AbilityEffect.Scale.FIGHTER_DAMAGE
	burn.seconds = 4.0
	burn.amount = 1.0
	var last: Combatant = battle.heroes[0]
	for fighter: Combatant in battle.fighters():
		if fighter.team == Combatant.Team.HEROES and fighter != last:
			fighter.health = 0
			fighter.state = Combatant.State.DEAD
			continue
		var by: Combatant = battle.monsters[0] if fighter == last else last
		BattleStatuses.apply(battle, by, fighter, burn, &"ember_breath")
		fighter.health = 1
		fighter.ready_tick = FAR


## What [param main] says of a wipe or a defeat now: the banner's words, the note's lines, the
## place panel's and the journal's.
func _said_of_a_defeat(main: Main) -> PackedStringArray:
	var said: PackedStringArray = []
	for text: FxText in main.effects.texts():
		if text.kind == &"banner" and text.text == "WIPED":
			said.append(text.text)
	said.append_array(PackedStringArray(main.hud.defeat_note.lines()))
	if main.hud.words.status_text().contains("Regrouping"):
		said.append(main.hud.words.status_text())
	for i: int in main.hud.journal.count():
		if main.hud.journal.sentence_of(i).begins_with("Beaten"):
			said.append(main.hud.journal.sentence_of(i))
	return said


func test_r2_falling_together_is_won() -> void:
	for guarded: bool in [true, false]:
		var what: String = "a guardian's" if guarded else "an ordinary fight"
		var main: Main = _main()
		main.world.sim_event.connect(func(event: SimEvent) -> void: _told.append(event))
		var sim: Simulation = main.simulation
		var run: Expedition = sim.expedition
		if guarded:
			before_guardian(sim, KING_STAGE, 0.0, true, true)
		var battle: Battle = _into_fight(main)
		assert_not_null(battle, "setup: a fight")
		assert_eq(guardian_fought(sim), guarded, "setup: of its kind")
		var room: Vector2i = run.chambers.fought
		_to_the_brink(battle)
		_told.clear()
		assert_true(_until(main, func() -> bool: return run.battle == null, RISE), "(it ends)")
		var fell: Array[SimEvent] = _of_kind(_told, SimEvent.Kind.DIED)
		assert_eq(fell.size(), 1 + battle.monsters.size(), "(he and all of them fall)")
		assert_eq(fell[0].tick, fell[-1].tick, "(on one tick)")

		# It is won: its room is empty, and nothing tells of a wipe.
		var ends: Array[SimEvent] = _of_kind(_told, SimEvent.Kind.ENCOUNTER_ENDED)
		assert_eq(ends.size(), 1, "%s: over once" % what)
		assert_true(ends[0].flag, "%s: won" % what)
		assert_eq(run.chambers.monsters_in(room.x, room.y).size(), 0, "%s: an empty room" % what)
		assert_eq(_of_kind(_told, SimEvent.Kind.PARTY_WIPED).size(), 0, "%s: no wipe" % what)
		assert_eq(_said_of_a_defeat(main), PackedStringArray(), "%s: nor a word of one" % what)
		var slain: Array[SimEvent] = _of_kind(_told, SimEvent.Kind.GUARDIAN_SLAIN)
		assert_eq(slain.size(), int(guarded), "%s: the guardian slain" % what)
		assert_eq(run.travel.is_beaten(run.area), guarded, "%s: and beaten" % what)

		# The party rests where it fell, and all four get up.
		assert_eq(run.state, Expedition.State.RESTING, "%s: they rest" % what)
		var place: Vector2 = Vector2(run.depth, run.x)
		for hero: Hero in sim.party.heroes:
			assert_eq(hero.health, 0, "%s: %s is down" % [what, hero.class_id])
			assert_true(main.world.character(hero.id).is_dead(), "%s: and lies there" % what)
		var rested: Callable = func() -> bool: return run.state != Expedition.State.RESTING
		assert_true(_until(main, rested, LIMIT_TICKS_90_S), "%s: the rest ends" % what)
		assert_eq(run.state, Expedition.State.TRAVELLING, "%s: they go on" % what)
		assert_eq(Vector2(run.depth, run.x), place, "%s: from there" % what)
		for hero: Hero in sim.party.heroes:
			assert_eq(hero.health, hero.max_health(), "%s: %s is whole" % [what, hero.class_id])
			assert_false(main.world.fallen_party.is_lying(hero.id), "%s: and up" % what)
		assert_eq(_said_of_a_defeat(main), PackedStringArray(), "%s: still not a word" % what)
		main.free()

	# The time away counts the guardian, and no wipe.
	var away := Simulation.new(SEED)
	_to_the_brink(_into_a_fight(away, true))
	var replay := AwayReplay.new(away, 2.0)
	replay.run(1_000_000)
	assert_true(replay.is_done(), "setup: the two seconds are played")
	var counted: Array[int] = [replay.report.guardians_slain, replay.report.wipes]
	assert_eq(counted, [1, 0] as Array[int], "the report")

	# With a journey asked for it leaves from the floor, and arrives on its feet. A young party: the
	# first ticks on the way heal none of them by a whole point.
	var bound := Simulation.new(SEED)
	bound.expedition.travel.open[&"claypits"] = true
	_to_the_brink(_into_a_fight(bound, true))
	set_party_level(bound, 1)
	bound.set_destination(&"claypits", 1)
	var told: Array[SimEvent] = run_until_told(bound, SimEvent.Kind.AREA_CHANGED, 2 * RISE)
	assert_eq(_of_kind(told, SimEvent.Kind.PARTY_WIPED).size(), 0, "no wipe on the way")
	for hero: Hero in bound.party.heroes:
		assert_gt(hero.health, 0, "%s arrives standing" % hero.class_id)


# --- R3, R4, R5 ----------------------------------------------------------------


## Every number of [param def] that is not what a new one of its kind has, by name, but for those
## named in [param but].
static func _numbers_of(def: Resource, but: Array[StringName] = []) -> String:
	var parts: PackedStringArray = []
	var plain: Object = (def.get_script() as GDScript).new()
	for property: Dictionary in def.get_property_list():
		var field: StringName = property["name"]
		var usage: int = property["usage"]
		var kind: Variant.Type = property["type"]
		var counts: bool = kind in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]
		if not counts or not usage & PROPERTY_USAGE_SCRIPT_VARIABLE or but.has(field):
			continue
		if def.get(field) == plain.get(field):
			continue
		var told: String = str(def.get(field))
		if kind == TYPE_FLOAT:
			told = Recorded.decimal(def.get(field) as float, 3)
		parts.append("%s %s" % [field, told])
	return ", ".join(parts)


## What a monster is made of: its own numbers and those of each move of its and of the move's
## effects. A guardian's health and damage are left out, and how strong its move is.
static func _made_of(def: MonsterDef) -> String:
	var own: Array[StringName] = []
	var strength: Array[StringName] = []
	if def.guardian:
		own.assign([&"max_health", &"damage"])
		strength.assign([&"multiplier", &"amount"])
	var lines: PackedStringArray = [_numbers_of(def, own)]
	for id: StringName in def.abilities:
		var move: AbilityDef = Content.ability(id)
		lines.append("%s: %s" % [id, _numbers_of(move)])
		for effect: AbilityEffect in move.effects:
			lines.append("- " + _numbers_of(effect, strength))
			strength.clear()
	return "\n".join(lines)


func test_r3_the_numbers() -> void:
	for id: StringName in Content.monster_ids():
		var def: MonsterDef = Content.monster(id)
		assert_eq(def.guardian, GUARDIANS.has(id), "%s: a guardian or not" % id)
		# All else of a guardian's, and everything of any other monster, is as it was.
		assert_as_recorded(id, _made_of(def))
		if not def.guardian:
			continue
		assert_eq(def.abilities.size(), 1, "%s: one move" % id)
		var first: AbilityEffect = Content.ability(def.abilities[0]).effects[0]
		var burns: bool = first.does == AbilityEffect.Does.STATUS
		var strength: float = first.amount if burns else first.multiplier
		assert_eq([def.max_health, def.damage, def.abilities[0], strength], GUARDIANS[id], id)
		if burns:
			assert_eq(first.status, AbilityEffect.Status.BURNING, "%s: it burns" % id)


## [param count] fights of the area [param area_id]'s guardian against parties that stand as the
## measured player's do when it first falls.
static func _fights_of(area_id: StringName, count: int) -> GuardianFights:
	return GuardianFights.new(Content.area(area_id), PartyStand.camp_at(area_id), count)


func test_r3_every_role_counts() -> void:
	var area: AreaDef = Content.area(&"claypits")
	var fights: GuardianFights = _fights_of(area.id, MANY_FIGHTS)
	var level: int = area.guardian_level
	var two_of_three: int = MANY_FIGHTS * 2 / 3
	var whole: int = fights.at_level(Party.STARTING_CLASSES, level).wins
	assert_gte(whole, two_of_three, "the four win two of three at level %d" % level)
	for left_out: StringName in Party.STARTING_CLASSES:
		var three: Array[StringName] = Party.STARTING_CLASSES.duplicate()
		three.erase(left_out)
		var wins: int = fights.at_level(three, level).wins
		assert_lt(wins, two_of_three, "without the %s they lose" % left_out)


func test_r5_the_level_it_asks_for() -> void:
	for i: int in Content.area_ids().size():
		var area: AreaDef = Content.area(Content.area_ids()[i])
		assert_eq(area.guardian_level, ASKED_FOR[i], "%s: the level asked for" % area.id)
		var found: Dictionary = _fights_of(area.id, FIGHTS).lowest_level(Party.STARTING_CLASSES)
		var beats: int = found["level"]
		assert_between(
			beats, ASKED_FOR[i] - NEAR, ASKED_FOR[i] + NEAR, "%s: where they beat it" % area.id
		)


# --- R6 ------------------------------------------------------------------------


## The strokes of [param bar] in its row of pips, left to right.
func _pips_of(bar: BossBarView) -> Array[Array]:
	return (await _strokes_of(bar)).filter(
		func(stroke: Array) -> bool:
			var rect: Rect2 = stroke[0]
			return bar.pips_rect().encloses(rect)
	)


## The row of [param bar] shows [param lit] pips gold, the last of them white if [param white], and
## the rest unlit.
func _check_pips(bar: BossBarView, lit: int, white: bool, what: String) -> void:
	var due: Array[Color] = []
	for i: int in PIPS:
		due.append(UiColours.colour(UiColours.GOLD if i < lit else UiColours.MID))
	if white:
		due[lit - 1] = UiColours.colour(UiColours.WHITE)
	var shown: Array[Color] = []
	for stroke: Array in await _pips_of(bar):
		shown.append(stroke[1])
	assert_eq(shown, due, what)


## The row of [param bar]: twelve pips of one height under the bar, from its left end to its right,
## evenly spread.
func _check_row(bar: BossBarView, what: String) -> void:
	var row: Rect2 = bar.pips_rect()
	var over: Rect2 = bar.bar_rect()
	assert_eq([row.position.x, row.size.x], [over.position.x, over.size.x], "%s: as wide" % what)
	assert_gt(row.position.y, over.end.y, "%s: under the bar" % what)
	assert_lt(row.end.y, bar.count_rect().position.y, "%s: over the move's strip" % what)
	var pips: Array[Array] = await _pips_of(bar)
	assert_eq(pips.size(), PIPS, "%s: twelve pips" % what)
	if pips.size() != PIPS:
		return
	var widths: Array[float] = []
	var gaps: Array[float] = []
	var last: Rect2 = Rect2()
	for i: int in PIPS:
		var pip: Rect2 = pips[i][0]
		assert_eq([pip.position.y, pip.size.y], [row.position.y, row.size.y], "%s: one line" % what)
		widths.append(pip.size.x)
		if i > 0:
			gaps.append(pip.position.x - last.end.x)
		last = pip
	var first: Rect2 = pips[0][0]
	assert_eq([first.position.x, last.end.x], [row.position.x, row.end.x], "%s: end to end" % what)
	widths.sort()
	gaps.sort()
	assert_lte(widths[-1] - widths[0], 1.0, "%s: as wide as each other" % what)
	assert_gte(gaps[0], 1.0, "%s: apart" % what)
	assert_eq(gaps[-1], gaps[0], "%s: evenly" % what)


## Stays everyone's hand in [param main]'s fight, and plays on until nothing on the bar moves.
func _hold_all(main: Main) -> void:
	for i: int in RISE / 2:
		for fighter: Combatant in main.simulation.expedition.battle.fighters():
			fighter.ready_tick = FAR
		_frame(main)


## Brings [param main]'s guardian fight to its rise [param rise], everyone whole and nobody acting,
## and shows the frame it comes in. Returns how often the bar was drawn for it, by its own asking.
func _to_rise(main: Main, rise: int) -> int:
	var battle: Battle = main.simulation.expedition.battle
	battle.tick = rise * RISE - 2
	for fighter: Combatant in battle.fighters():
		fighter.health = fighter.max_health
	_frame(main)
	await _frames()
	var before: int = main.hud.boss_bar.draws
	await _frames()
	assert_eq(main.hud.boss_bar.draws, before, "(the bar is at rest)")
	_frame(main)
	await _frames()
	return main.hud.boss_bar.draws - before


func test_r6_the_boss_bar() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _in_fight(room)
		assert_not_null(main, "a guardian's fight")
		if main == null:
			continue
		main.ui.set_process(false)
		_hold_all(main)
		var bar: BossBarView = main.hud.boss_bar
		assert_eq(bar.size.y, BossBarView.HEIGHT, "%s: the plate no taller" % room)
		await _check_row(bar, str(room))
		await _check_pips(bar, 0, false, "%s: none lit as it begins" % room)
		var tip: String = main.hud.frame_tip.text_for(bar)
		assert_eq(tip, "%s\n%s." % [BossBarView.TIP, ONWARD], "%s: its tip" % room)
		for rise: int in range(1, PIPS + 2):
			var lit: int = mini(rise, PIPS)
			var fresh: int = int(rise <= PIPS)  # past the twelfth nothing on the bar changes
			assert_eq(await _to_rise(main, rise), fresh, "%s: rise %d is drawn" % [room, rise])
			await _check_pips(bar, lit, rise <= PIPS, "%s: rise %d comes" % [room, rise])
			var before: int = bar.draws
			bar.advance(PIP_WHITE - STEP - 0.01)
			await _frames()
			assert_eq(bar.draws, before, "%s: and is new for a while, %d" % [room, rise])
			bar.advance(0.02)
			await _frames()
			assert_eq(bar.draws - before, fresh, "%s: and its flash's end, %d" % [room, rise])
			await _check_pips(bar, lit, false, "%s: rise %d is there" % [room, rise])
			tip = main.hud.frame_tip.text_for(bar)
			var harder: String = "%s: %d%% harder now." % [ONWARD, 30 * rise]
			assert_eq(tip, "%s\n%s" % [BossBarView.TIP, harder], "%s: its tip" % room)
		# Nothing else is painted: no line of time, no notch across the bar and no shortfall.
		var outside: Array[Array] = []
		for stroke: Array in await _strokes_of(bar):
			var rect: Rect2 = stroke[0]
			if not bar.bar_rect().encloses(rect) and not bar.pips_rect().encloses(rect):
				outside.append(stroke)
		assert_eq(outside, [] as Array[Array], "%s: the bar and its pips alone" % room)
		var strokes: Array[Array] = await _strokes_of(bar)
		var dim: Color = UiColours.of_area(main.simulation.expedition.place).dim
		assert_eq(_in_colour(strokes, dim).size(), 0, "%s: no shortfall" % room)
		# After a stall the row shows the present: no pip is new.
		await _to_rise(main, 3)
		bar.catch_up()
		await _check_pips(bar, 3, false, "%s: after a stall" % room)
		main.free()


# --- R7 ------------------------------------------------------------------------


## The flares on screen now: a round ring each.
func _flares(main: Main) -> Array[Node2D]:
	return _pieces_of(main, CombatEffects.RING_BUDGET)


func test_r7_it_flares() -> void:
	for move: StringName in [&"royal_slam", &"ember_breath"] as Array[StringName]:
		var main: Main = _met_with(move)
		var battle: Battle = main.simulation.expedition.battle
		var boss: Combatant = _boss(main)
		var light: DeepglowTone = Deepglow.of_area(main.simulation.expedition.place)
		for rise: int in [1, 2]:
			var what: String = "%s, rise %d" % [move, rise]
			_play_on(main, rise * RISE - 1 - battle.tick)
			assert_eq(_flares(main).size(), 0, "%s: not yet" % what)
			_told.clear()
			_play_on(main, 1)
			assert_eq(battle.tick, rise * RISE, "(%s: its tick)" % what)
			var told: Array[SimEvent] = _of_kind(_told, SimEvent.Kind.FURY_ROSE)
			assert_eq(told.size(), 1, "%s: told once" % what)
			if told.size() == 1:
				assert_eq([told[0].source_id, told[0].amount], [boss.id, rise], "%s: whose" % what)
			var flares: Array[Node2D] = _flares(main)
			assert_eq(flares.size(), 1, "%s: one flare" % what)
			if flares.size() != 1:
				continue
			var ring := flares[0] as FxRing
			assert_eq(ring.color, light.colour, "%s: in the area's light" % what)
			var body: Rect2 = SpriteBounds.body_rect(main.world.character(boss.id))
			assert_true(body.has_point(ring.position), "%s: from the guardian" % what)
			assert_gt(ring.reach, body.size.x / 2.0, "%s: out past its body" % what)
			assert_gt(_sparks_in(main, light), 0, "%s: sparks of it" % what)
			_play_on(main, ticks_in(2.0))
			assert_eq(_flares(main).size(), 0, "%s: for a moment" % what)
			assert_eq(_sparks_in(main, light), 0, "%s: and its sparks" % what)
		# In a stall the rise is told and the bar shows it; nothing flares.
		_told.clear()
		_frame(main, 2 * RISE, _tick_seconds, [&"effects", &"hud"])
		assert_eq(_of_kind(_told, SimEvent.Kind.FURY_ROSE).size(), 2, "%s: two rises told" % move)
		assert_eq(boss.rises, 4, "(%s: it has risen)" % move)
		assert_eq(_flares(main).size(), 0, "%s: none in a stall" % move)
		main.free()


## How many sparks of a flare in [param light] are in the air.
func _sparks_in(main: Main, light: DeepglowTone) -> int:
	var count: int = 0
	for spark: FxParticle in main.effects.particles():
		if spark.kind == &"fury":
			count += 1
			assert_has([light.colour, light.hot, light.dim], spark.color, "a spark of the light")
	return count


# --- R8 ------------------------------------------------------------------------


## Plays [param main] into its next fight, the guardian of stage 5 if [param guarded], and loses it
## with [param left] thousandths of its monsters' health left: the heroes fallen, or with
## [param late] still standing as the time is up, on a stage that is safe. Returns the wipe.
func _lose_a_fight(main: Main, guarded: bool, left: int, late: bool = false) -> SimEvent:
	var sim: Simulation = main.simulation
	if guarded:
		sim.set_guardian_order(sim.expedition.guardian_order)
		before_guardian(sim, KING_STAGE, 0.0, true, true)
	var fight: Battle = _into_fight(main)
	assert_not_null(fight, "setup: a fight")
	assert_eq(guardian_fought(sim), guarded, "setup: of its kind")
	for monster: Combatant in fight.monsters:
		monster.max_health = NEVER_FALLS
		monster.health = NEVER_FALLS / 1000 * left + NEVER_FALLS / 2000
	for hero: Combatant in fight.heroes:
		hero.health = hero.max_health if late else 0
	if late:
		fight.tick = Battle.MAX_TICKS - 1
		sim.expedition.last_stable_depth = sim.expedition.depth
	_told.clear()
	_frame(main)
	var wipes: Array[SimEvent] = _of_kind(_told, SimEvent.Kind.PARTY_WIPED)
	assert_eq(wipes.size(), 1, "one wipe")
	return wipes[0] if wipes.size() == 1 else SimEvent.new()


## Plays [param main] on until the heroes have stood up again.
func _stand_up(main: Main) -> void:
	var standing: Callable = func() -> bool:
		return (
			main.simulation.expedition.state != Expedition.State.REVIVING
			and not main.world.fallen_party.is_telling()
		)
	assert_true(_until(main, standing), "they stand up")


## The defeat is told everywhere as every other is: the banner, the place panel and the journal,
## whose line begins with [param beaten].
func _check_told(main: Main, beaten: String, what: String) -> void:
	var banners: Array[String] = []
	for text: FxText in main.effects.texts():
		if text.kind == &"banner":
			banners.append(text.text)
	assert_eq(banners, ["WIPED"] as Array[String], "%s: the banner" % what)
	var regrouping: String = "Chased home! Regrouping"
	assert_eq(main.hud.words.status_text(), regrouping, "%s: the place panel" % what)
	assert_eq(main.hud.place_panel.status_label.text, regrouping, "%s: as painted" % what)
	assert_eq(main.hud.defeat_note.lines()[0], beaten, "%s: the note" % what)
	var journal: String = ""
	for i: int in main.hud.journal.count():
		if main.hud.journal.sentence_of(i).begins_with("Beaten"):
			journal = main.hud.journal.sentence_of(i)
			break
	assert_true(journal.begins_with(beaten + ";"), "%s: the journal: %s" % [what, journal])


func test_r8_every_defeat() -> void:
	var main: Main = _main()
	main.world.sim_event.connect(func(event: SimEvent) -> void: _told.append(event))
	main.simulation.set_auto_push(false)
	set_party_level(main.simulation, WEAK_LEVEL)
	var beaten: String = "Beaten by the Slime King on Mossy Hollow 5"
	var note: DefeatNote = main.hud.defeat_note
	var wanted: int = Content.area(&"mossy_hollow").guardian_level

	# The level it asks for comes first, whether they fell or the fight was cut off.
	for late: bool in [false, true]:
		var what: String = "cut off" if late else "fallen"
		var wipe: SimEvent = _lose_a_fight(main, true, 234, late)
		assert_eq([wipe.amount, wipe.flag], [234, false], "%s: the share he had left" % what)
		var run: Expedition = main.simulation.expedition
		assert_eq(run.last_wipe.left, 234, "%s: as kept" % what)
		# No further back than it was, where his own stage is safe.
		assert_eq(run.falls_back_to(), KING_STAGE if late else KING_STAGE - 1, "%s: back to" % what)
		_check_told(main, beaten + (" (2 times)" if late else ""), what)
		var level: String = "Heroes are level %d: about level %d can win" % [WEAK_LEVEL, wanted]
		assert_eq(note.lines().slice(1), [level] as Array[String], "%s: the level" % what)
		_stand_up(main)

	# Then the talent points not spent, then how close it was.
	for hero: Hero in main.simulation.party.heroes:
		raise(hero, READY_LEVEL)
	_lose_a_fight(main, true, 234)
	_check_told(main, beaten + " (3 times)", "points to spend")
	var points: int = PartyLevels.unspent(main.simulation.party)
	assert_gt(points, 1, "(points to spend)")
	assert_eq(
		note.lines().slice(1),
		["Their level is enough, but %d talent points are not spent" % points] as Array[String],
		"the points"
	)
	_stand_up(main)
	var times: int = 3
	var shares: Dictionary[int, String] = {234: "23%", 9: "under 1%", 0: "under 1%", 1000: "100%"}
	for left: int in shares:
		for hero: Hero in main.simulation.party.heroes:
			_spend_talents(hero)
		times += 1
		var wipe: SimEvent = _lose_a_fight(main, true, mini(left, 999) if left < 1000 else 1000)
		assert_eq(wipe.amount, clampi(left, 1, 1000), "%d thousandths left" % left)
		_check_told(main, beaten + " (%d times)" % times, "%d left" % left)
		assert_eq(
			note.lines().slice(1),
			["It had %s of its health left" % shares[left]] as Array[String],
			"%d thousandths left" % left
		)
		_stand_up(main)

	# Ordinary monsters: no such line, and their share is all of theirs together.
	put_on_stage(main.simulation, 7, 7, 4)
	_frame(main, 0)
	var fight: Battle = _into_fight(main)
	assert_not_null(fight, "setup: a fight on stage 7")
	assert_gt(fight.monsters.size(), 1, "setup: with several")
	for monster: Combatant in fight.monsters:
		monster.max_health = NEVER_FALLS
		monster.health = NEVER_FALLS / 2
	fight.monsters[0].health = 0
	fight.monsters[0].state = Combatant.State.DEAD
	for hero: Combatant in fight.heroes:
		hero.health = 0
	_told.clear()
	_frame(main)
	var share: int = 500 * (fight.monsters.size() - 1) / fight.monsters.size()
	var wipes: Array[SimEvent] = _of_kind(_told, SimEvent.Kind.PARTY_WIPED)
	assert_eq(wipes.size(), 1, "one wipe")
	assert_almost_eq(wipes[0].amount, share, 1, "the dead one's health counts too")
	var first: String = note.lines()[0]
	assert_true(first.begins_with("Beaten on Mossy Hollow 7 by "), first)
	_check_told(main, first, "ordinary monsters")
	assert_eq(
		note.lines().slice(1),
		["Mossy Hollow 7 is 3 past the safe stage"] as Array[String],
		"a reason of the stage's"
	)
	_stand_up(main)
	# A wipe outside a fight has no share.
	_wipe(main.simulation)
	_told.clear()
	_frame(main)
	wipes = _of_kind(_told, SimEvent.Kind.PARTY_WIPED)
	assert_eq(wipes.size(), 1, "one wipe outside a fight")
	assert_eq([wipes[0].amount, wipes[0].flag], [0, false], "nothing was left of anyone")
	main.free()

	# The time away: a fight cut off at 300 seconds is a wipe like any other.
	var sim := Simulation.new(SEED)
	var held: Battle = _into_a_fight(sim, true)
	_hold_until(sim, Battle.MAX_TICKS - 1, 500)
	assert_eq(sim.expedition.battle, held, "setup: still on")
	var replay := AwayReplay.new(sim, 1.0)
	replay.run(1_000_000)
	assert_true(replay.is_done(), "setup: the second is played")
	assert_eq(replay.report.wipes, 1, "one wipe counted")
	replay.report.wipes = 3
	var rows: Array[String] = []
	for row: AwayStory.Row in AwayStory.rows(replay.report, sim.party):
		if row.label == "Wipes":
			rows.append(row.text())
	assert_eq(rows, ["Wipes 3"] as Array[String], "the report")


# --- R10 -----------------------------------------------------------------------


## Fells [param fighter] of [param battle] with one blow of [param by]'s.
static func _fell(battle: Battle, by: Combatant, fighter: Combatant) -> void:
	battle.deal(by, fighter, fighter.health * 10, false, Battle.Via.STRIKE)


func test_r10_the_fallen_lie_still() -> void:
	var main: Main = _met_with(&"royal_slam")
	var battle: Battle = main.simulation.expedition.battle
	var boss: Combatant = _boss(main)
	var figure: CharacterSprite = main.world.character(boss.id)
	# All fall but the one furthest from the guardian, to whom it then walks: over the others.
	var fallen: Array[Combatant] = battle.heroes.duplicate()
	fallen.sort_custom(
		func(a: Combatant, b: Combatant) -> bool: return absf(a.x - boss.x) < absf(b.x - boss.x)
	)
	var last: Combatant = fallen.pop_back()
	for hero: Combatant in fallen:
		_fell(battle, boss, hero)
	var places: Dictionary[int, Vector2] = {}
	var met: Dictionary[String, bool] = {}
	var wrong: PackedStringArray = []
	for i: int in WALK + ticks_in(FallenParty.STAND_SECONDS):
		if i == WALK:
			battle.revive(last, fallen[0], 0.5)  # the guardian over it, it gets up from there
		var held: bool = i % 3 == 2
		if held:
			main.world.freeze(CombatEffects.CRIT_FREEZE)
		_play_on(main, 1)
		for hero: Combatant in fallen:
			var lies: bool = main.world.fallen_party.is_lying(hero.id)
			if not lies and not main.world.fallen_party.is_standing(hero.id):
				continue
			var who: String = "the %s %s" % [hero.def_id, "lying" if lies else "getting up"]
			var at: Vector2 = main.world.feet_position(hero.id)
			if not places.has(hero.id):
				places[hero.id] = at
			if at != places[hero.id]:
				wrong.append("frame %d: %s, from %s to %s" % [i, who, places[hero.id], at])
			if held and absf(figure.position.x - places[hero.id].x) < SpriteBounds.reach(figure):
				met[who] = true
	assert_eq(met.size(), 4, "(it stands over each of three, and one getting up, in a freeze)")
	assert_eq(wrong, PackedStringArray(), "no hero who has fallen is moved")


## Plays [param ticks] frames of [param main], a tick each at the game's pace; the room comes out of
## the dark, as one slain unseen would be gone at once.
func _play_by_ticks(main: Main, ticks: int) -> void:
	for i: int in ticks:
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		main.world.ambience.advance(_tick_seconds)


## For how many frames each monster of a fight is still there once it is won, in the order they
## fall, all but the last a good while before its end. A party that is [param hurt] has lost one of
## its own in it, and rests at once.
func _frames_left(guarded: bool, hurt: bool) -> Array[int]:
	var what: String = (
		"%s, %s" % ["a guardian" if guarded else "a room", "hurt" if hurt else "whole"]
	)
	var main: Main = _main()
	var sim: Simulation = main.simulation
	raise_party(sim, STRONG_LEVEL)
	if guarded:
		before_guardian(sim, KING_STAGE, 0.0, true, true)
	else:
		put_on_stage(sim, 7, 7, 4)
		_frame(main, 0)
	var battle: Battle = _into_fight(main)
	var slain: Array[Combatant] = battle.monsters
	var lost: Combatant = battle.heroes[1]
	assert_eq(slain.size() == 1, guarded, "setup: a guardian alone, a room of several")
	for fighter: Combatant in battle.fighters():
		fighter.ready_tick = FAR
	if hurt:
		_fell(battle, slain[0], lost)
	for monster: Combatant in slain.slice(0, -1):
		_fell(battle, battle.heroes[0], monster)
	_play_by_ticks(main, ticks_in(2.0))
	for monster: Combatant in slain.slice(0, -1):
		var body: CharacterSprite = main.world.character(monster.id)
		assert_true(body != null and body.visible, "%s: one slain in it is there" % what)
		assert_almost_eq(absf(body.rotation), PI / 2.0, 0.01, "%s: on its side" % what)
	for hero: Combatant in battle.heroes:
		hero.health = mini(hero.health, hero.max_health / 5) if hurt else hero.health
	_fell(battle, battle.heroes[0], slain[-1])

	var frames: Array[int] = []
	frames.resize(slain.size())
	var lay: int = 0
	var wrong: PackedStringArray = []
	for i: int in ticks_in(5.0):
		_play_by_ticks(main, 1)
		var rests: bool = sim.expedition.state == Expedition.State.RESTING
		if sim.expedition.battle != null or rests != hurt:
			wrong.append("frame %d: %s" % [i, sim.expedition.state])
		for each: int in slain.size():
			var body: CharacterSprite = main.world.character(slain[each].id)
			if body != null:
				frames[each] = i + 1
				if body.rotation != 0.0:
					wrong.append("frame %d: the %s lies there" % [i, slain[each].def_id])
		# A hero who fell lies on, in sight, until the rest has it alive.
		if not sim.party.hero(lost.id).is_alive():
			lay += 1
			var seen: bool = main.world.character(lost.id).visible
			if not seen or not main.world.fallen_party.is_lying(lost.id):
				wrong.append("frame %d: the %s does not lie there" % [i, lost.def_id])
	assert_eq(wrong, PackedStringArray(), "%s: once it is won" % what)
	assert_eq(lay > 0, hurt, "%s: a hero lies on" % what)
	assert_false(main.world.character(lost.id).is_dead(), "%s: and gets up" % what)
	main.free()
	return frames


func test_r10_the_slain_are_gone_by_the_rest() -> void:
	for guarded: bool in [true, false]:
		var what: String = "a guardian" if guarded else "a room's monsters"
		var hurt: Array[int] = _frames_left(guarded, true)
		assert_eq(hurt, _frames_left(guarded, false), "%s: as after a fight with no rest" % what)
		var death: float = CharacterSprite.DEATH_TIME
		death += CombatEffects.GUARDIAN_FREEZE if guarded else 0.0
		assert_between(hurt[-1], 1, ceili(death / _tick_seconds) + 1, "%s: the last falls" % what)
		for frames: int in hurt.slice(0, -1):
			assert_eq(frames, 0, "%s: the others go at once" % what)
