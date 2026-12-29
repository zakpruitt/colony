extends AbilityKitFixture
## Acceptance tests for specs/399-a-blow-says-what-dealt-it/spec.md. What dealt a blow is known here
## without asking the blow: a staged fight goes by the order a battle works a tick in (statuses,
## later landings, strikes), a played one by what the battle counts itself. One that waits on
## somebody stopped is known as it begins to, and says the same as it lands. R4 is
## test_399_the_same_fights_drawn's and the drawers' own tests', R5 test_380_recorded_games's.

const FOE: int = Expedition.FIRST_MONSTER_ID
const DAMAGE: Tally.Measure = Tally.Measure.DAMAGE
const HEALING: Tally.Measure = Tally.Measure.HEALING
const LAST: Tally.Span = Tally.Span.LAST_FIGHT
const HASTED: AbilityEffect.Status = AbilityEffect.Status.HASTED
const MARKED: AbilityEffect.Status = AbilityEffect.Status.MARKED
const MIGHTY: AbilityEffect.Status = AbilityEffect.Status.MIGHTY
const SHIELDED: AbilityEffect.Status = AbilityEffect.Status.SHIELDED
const KEEN: AbilityEffect.Status = AbilityEffect.Status.KEEN
const STOPPED: AbilityEffect.Status = AbilityEffect.Status.STOPPED
## The statuses that share a blow with the hero who gave them, and those of them that FOUR give.
const SHARING: Array[int] = [MIGHTY, MARKED, HASTED, KEEN, STOPPED]
const BUFFS: Array[int] = [MIGHTY, MARKED, HASTED]
const BLOWS: Array[SimEvent.Kind] = [SimEvent.Kind.HIT, SimEvent.Kind.HEALED, SimEvent.Kind.MISSED]
## The same, and a blow told as it begins to wait, which is told again as it lands.
const DEALT: Array[SimEvent.Kind] = [
	SimEvent.Kind.HIT, SimEvent.Kind.HEALED, SimEvent.Kind.MISSED, SimEvent.Kind.BLOW_WAITS
]
## The effects that deal a blow: one of their own, one that has been, again, or one given back.
const DEALING: Array[AbilityEffect.Does] = [
	AbilityEffect.Does.DAMAGE, AbilityEffect.Does.REPEAT, AbilityEffect.Does.UNDO
]
## Of the fighters in a staged fight: none falls, and none but one acts.
const STURDY: Dictionary = {
	"max_health": 1_000_000,
	"damage": 40,
	"windup": NEVER,
	"attack_range": 1000.0,
	"move_speed": 0.0
}
## The stage the parties of every node fight on: somebody is hurt there, and none of them loses.
const HARD_STAGE: int = 26
## Ticks a played fight keeps a hero hurt: whoever acts on a hurt ally has its turn before another
## has healed it.
const HURT_FOR: int = 100
## How many times what [method to_a_long_fight] gives them the monsters of a played fight have, so
## that it goes on well after the last ability's first blow: Pass the Flame's one comes six seconds
## after its use.
const LONGER: int = 3
const FOUR: Array[StringName] = [&"knight", &"rogue", &"bard", &"cleric"]

## Of the staged fight in hand: each blow that said something else than what dealt it, and by what
## dealt it the most events one of its blows was told in (two for one a shield absorbed a part of).
var _wrong: Array[String] = []
var _dealt_by: Dictionary[String, int] = {}
## By whom it waits on and its number, what dealt each blow that began to wait.
var _waiting: Dictionary[Vector2i, String] = {}
## The heroes' abilities used in the played fights.
var _played: Dictionary[StringName, bool] = {}

# --- Helpers -------------------------------------------------------------------


## What [param event] says dealt it: "nothing", "judgment", "judgment later", "judgment Burning".
static func _word_of(event: SimEvent) -> String:
	var word: String = "nothing" if event.ability_id == &"" else String(event.ability_id)
	if event.status >= 0:
		word += " " + ShownStatus.status_name(event.status)
	return word + (" later" if event.later else "")


## The blows, heals and misses of fighter [param source] in [param events], as "HIT nothing" and
## "HEALED mend"; what a shield absorbed with how much, "MISSED 10 of judgment".
static func _words_of(events: Array[SimEvent], source: int) -> Array[String]:
	var words: Array[String] = []
	for event: SimEvent in _of_kinds(events, BLOWS):
		if event.source_id == source:
			var kind: String = SimEvent.Kind.find_key(event.kind)
			kind += " %d of" % event.amount if event.flag else ""
			words.append("%s %s" % [kind, _word_of(event)])
	return words


## The blows and heals of [param events], each its events: one, or two for a blow a shield absorbed
## a part of. With [param waited] those that land after they have waited, without it all others.
static func _blows_of(events: Array[SimEvent], waited: bool = false) -> Array[Array]:
	var found: Array[Array] = []
	var blow: Array[SimEvent] = []
	for event: SimEvent in _of_kinds(events, DEALT):
		if event.has_waited() != waited:
			continue
		var goes_on: bool = blow.size() == 1 and blow[0].kind == SimEvent.Kind.MISSED
		if goes_on and blow[0].target_id == event.target_id:
			blow.append(event)
			continue
		blow = [event]
		found.append(blow)
	return found


## What each of [param ability]'s effects that deals or heals is to be told as, and the strikes
## beside it, with how many events a blow of it takes when a shield absorbs a part.
static func _to_be_told(ability: AbilityDef) -> Dictionary[String, int]:
	var words: Dictionary[String, int] = {"nothing": 2}
	for effect: AbilityEffect in ability.effects:
		var word: String = ability.id
		var heals: bool = effect.does == AbilityEffect.Does.HEAL
		if effect.does == AbilityEffect.Does.STATUS and effect.status in AbilityEffect.EACH_SECOND:
			word += " " + ShownStatus.status_name(effect.status)
			heals = effect.status == AbilityEffect.Status.MENDING
		elif effect.does in DEALING or heals:
			word += " later" if effect.comes_later() else ""
		else:
			continue
		var events: int = words.get(word, 0)
		words[word] = maxi(events, 1 if heals else 2)
	return words


## What works on whom as [param battle] takes its next tick, in the order it does: the word for
## each status that ability [param id] left.
static func _due_next(battle: Battle, id: StringName) -> Array[String]:
	var due: Array[String] = []
	for bearer: Combatant in battle.fighters():
		for kind: int in bearer.statuses:
			var on: CombatStatus = bearer.statuses[kind]
			var works: bool = kind in AbilityEffect.EACH_SECOND and on.pulse_tick <= on.end_tick
			if works and battle.tick + 1 >= on.pulse_tick:
				due.append("%s %s" % [id, ShownStatus.status_name(kind)])
	return due


## Notes [param blow], dealt by what [param word] says.
func _note_blow(blow: Array[SimEvent], word: String) -> void:
	var most: int = _dealt_by.get(word, 0)
	_dealt_by[word] = maxi(most, blow.size())
	for event: SimEvent in blow:
		if event.kind == SimEvent.Kind.BLOW_WAITS:
			_waiting[Vector2i(event.target_id, event.waited)] = word
		if _word_of(event) != word:
			_wrong.append("tick %d: %s, not %s" % [event.tick, _word_of(event), word])


# --- R1 ------------------------------------------------------------------------


func test_r1_every_ability_names_itself() -> void:
	var tried: int = 0
	for class_id: StringName in finished_classes():
		for id: StringName in Content.hero_class(class_id).abilities:
			var ability: AbilityDef = Content.ability(id)
			var every: Array[StringName] = []
			for augment: AugmentDef in ability.augments:
				every.append(augment.id)
			_names_itself(ability.augmented(every), true)
			tried += 1
	assert_eq(tried, 4 * finished_classes().size(), "setup: four abilities a class")
	for id: StringName in Content.monster_ability_ids():
		_names_itself(Content.ability(id), false)


## [param ability] used once, by a hero or a monster, where nothing else happens but its fighter's
## strikes, one every other tick, and each of the other side bears a shield of one point as every
## tick begins: all that it does names it, and a strike beside it names nothing.
func _names_itself(ability: AbilityDef, by_hero: bool) -> void:
	_wrong.clear()
	_dealt_by.clear()
	_waiting.clear()
	var battle: Battle = _hurt_and_still()
	var user: Combatant = battle.heroes[0] if by_hero else battle.monsters[0]
	user.windup_ticks = 1
	user.attack_interval = 1.0
	var others: Array[Combatant] = battle.monsters if by_hero else battle.heroes
	_shield_each(battle, others)
	var target: Combatant = BattleAbilities.aim(battle, user, ability)
	assert_true(BattleAbilities.use(battle, user, ability, target), "setup: %s lands" % ability.id)
	var used: Array[SimEvent] = battle.drain_events()
	# One with no delay before its first landing lands as it is used.
	var landed: bool = _kinds_of(used).has(SimEvent.Kind.EFFECT_LANDED)
	for blow: Array[SimEvent] in _blows_of(used):
		_note_blow(blow, ability.id + (" later" if landed else ""))
	var seconds: float = 1.0
	for each: AbilityEffect in ability.effects:
		seconds = maxf(seconds, 1.0 + each.delay + each.repeats * each.every + each.seconds)
	for i: int in ticks_in(seconds):
		_shield_each(battle, others)
		var due: Array[String] = _due_next(battle, ability.id)
		var struck: int = user.strikes
		battle.step()
		var told: Array[SimEvent] = battle.drain_events()
		for blow: Array[SimEvent] in _blows_of(told, true):
			_note_blow(blow, _waiting[Vector2i(blow[0].target_id, blow[0].waited)])
		var blows: Array[Array] = _blows_of(told)
		struck = user.strikes - struck
		for place: int in blows.size():
			var word: String = ability.id + " later"
			if place < due.size():
				word = due[place]
			elif place >= blows.size() - struck:
				word = "nothing"
			_note_blow(blows[place], word)
	assert_eq(_wrong.slice(0, 5), [] as Array[String], "%s: %d wrong" % [ability.id, _wrong.size()])
	assert_eq(_dealt_by, _to_be_told(ability), "%s: each of its effects was told" % ability.id)


## A fight of a hero of each role and three monsters, all hurt, with what hurt them kept to be given
## back, within reach of each other's effects and doing nothing. Two blows have been from each hero,
## and two on each, for what asks for them.
func _hurt_and_still() -> Battle:
	var heroes: Array[Combatant] = []
	for role: HeroClassDef.Role in HeroClassDef.Role.values():
		heroes.append(_hero(heroes.size() + 1, STURDY.merged({"heal_power": 30}), role))
	var monsters: Array[Combatant] = []
	for i: int in 3:
		monsters.append(_dummy(FOE + i, STURDY))
	var battle: Battle = _battle(heroes, monsters, 6.0)
	for fighter: Combatant in battle.fighters():
		fighter.health = fighter.max_health / 2
	for i: int in 2:
		for hero: Combatant in heroes:
			battle.deal(hero, monsters[0], 100, false, Battle.Via.STRIKE)
			battle.deal(monsters[0], hero, 100, false, Battle.Via.STRIKE)
	battle.drain_events()
	for fighter: Combatant in battle.fighters():
		fighter.memory.kept = fighter.max_health - fighter.health
	return battle


## Puts a shield of one point on each of [param side] in place of the one it bore.
static func _shield_each(battle: Battle, side: Array[Combatant]) -> void:
	for fighter: Combatant in side:
		fighter.statuses[SHIELDED] = CombatStatus.new(
			SHIELDED, fighter.id, &"", 1.0, battle.tick, Battle.MAX_TICKS
		)


func test_r1_the_odd_ones() -> void:
	_a_strike_multiplied()
	_a_life_steal()
	_a_dodge()
	_a_shield()
	_two_bleeds()
	_a_heal_beside_a_mending()
	_a_pet()


## Every other strike is made twice as strong by one passive, which heals half of it back, and to
## each another adds a hit of its own.
func _a_strike_multiplied() -> void:
	var twice: Dictionary = {"multiplier": 2.0, "on_strike": true, "life_steal": 0.5}
	var swing: AbilityDef = _passive(
		&"heavy_swing", "EVERY_NTH_STRIKE", [_fx("DAMAGE", "TARGET", twice)], {"trigger_every": 2}
	)
	var spark: AbilityDef = _passive(&"spark", "LANDS_HIT", [_fx("DAMAGE", "TARGET")])
	var battle: Battle = _battle([_give(_hero(1), [swing, spark])], [_dummy(FOE)], 2.0)
	battle.heroes[0].health = 10
	var words: Array[String] = ["HIT nothing", "HIT spark"]
	words.append_array(["HIT heavy_swing", "HIT spark", "HEALED heavy_swing"])
	assert_eq(_words_of(run_battle(battle, 30), 1).slice(0, 5), words, "a strike multiplied")


## An action heals its fighter by a part of its blow, and by a part of its later landing's.
func _a_life_steal() -> void:
	var steals: Dictionary = {"life_steal": 0.5}
	var later: Dictionary = steals.merged({"delay": 0.5})
	var drain: AbilityDef = _action(
		&"drain", [_fx("DAMAGE", "TARGET", steals), _fx("DAMAGE", "TARGET", later)]
	)
	var battle: Battle = _battle([_give(_hero(1, STILL), [drain])], [_dummy(FOE)])
	battle.heroes[0].health = 10
	var words: Array[String] = [
		"HIT drain", "HEALED drain", "HIT drain later", "HEALED drain later"
	]
	assert_eq(_words_of(run_battle(battle, 20), 1), words, "life steal")


## A strike that does not land is an ordinary one, whatever would have multiplied it.
func _a_dodge() -> void:
	var twice: Dictionary = {"multiplier": 2.0, "on_strike": true}
	var swing: AbilityDef = _passive(&"heavy_swing", "LANDS_HIT", [_fx("DAMAGE", "TARGET", twice)])
	for status: String in ["NIMBLE", "UNTOUCHABLE"]:
		var slips: AbilityDef = _passive(
			&"slips", "FIGHT_STARTS", [_st(status, NEVER, 1.0, "SELF")]
		)
		var foe: Combatant = _give(_dummy(FOE), [slips])
		var battle: Battle = _battle([_give(_hero(1), [swing])], [foe], 2.0)
		var words: Array[String] = _words_of(run_battle(battle, 30), 1)
		assert_gt(words.size(), 1, "setup: %s, struck at" % status)
		words.assign(words.filter(func(word: String) -> bool: return word != "MISSED nothing"))
		assert_eq(words, [] as Array[String], "dodged by one %s" % status)


## A shield of 10 points under blows of 30 and of 6.
func _a_shield() -> void:
	var ward: AbilityDef = _passive(
		&"ward", "FIGHT_STARTS", [_st("SHIELDED", NEVER, 1.0, "SELF", BY_DAMAGE)]
	)
	var words: Dictionary[int, Array] = {
		30: ["MISSED 10 of kick", "HIT kick"], 6: ["MISSED 6 of kick"]
	}
	for damage: int in words:
		var hero: Combatant = _hero(1, STILL.merged({"damage": damage}))
		var foe: Combatant = _give(_dummy(FOE, {"damage": 10}), [ward])
		var kick: AbilityDef = _action(&"kick", [_fx("DAMAGE", "TARGET")])
		var told: Array[SimEvent] = _use_once(hero, kick, [], [foe])
		assert_eq(_words_of(told, 1) as Array, words[damage], "a blow of %d on a shield" % damage)


## Two heroes' bleeds on one monster, and then a lighter one of the first's: each blow names the one
## its own hero put there last, though the battle goes by the strongest.
func _two_bleeds() -> void:
	var heroes: Array = [_hero(1, STILL.merged({"damage": 40})), _hero(2, STILL)]
	var battle: Battle = _battle(heroes, [_dummy(FOE)])
	var foe: Combatant = battle.monsters[0]
	var deep: AbilityEffect = _st("BLEEDING", 9.0, 1.0, "TARGET", BY_DAMAGE)
	var light: AbilityEffect = _st("BLEEDING", 1.0, 0.1, "TARGET", BY_DAMAGE)
	battle.step()
	BattleStatuses.apply(battle, battle.heroes[0], foe, deep, &"cut")
	BattleStatuses.apply(battle, battle.heroes[1], foe, deep, &"rip")
	battle.drain_events()
	# By the second: what the first hero's blow says, and what the two come to.
	for second: Array in [["cut", 40], ["nick", 44], ["nick", 40]]:
		var told: Array[SimEvent] = run_battle(battle, TPS)
		assert_eq(
			_words_of(told, 1), ["HIT %s Bleeding" % second[0]] as Array[String], "the first's"
		)
		assert_eq(_words_of(told, 2), ["HIT rip Bleeding"] as Array[String], "the second's own")
		assert_eq(_amounts(_of_kind(told, SimEvent.Kind.HIT)), [second[1], 10] as Array[int])
		if second[0] == "cut":
			BattleStatuses.apply(battle, battle.heroes[0], foe, light, &"nick")
	assert_eq(foe.status(AbilityEffect.Status.BLEEDING).ability_id, &"cut", "setup: the strongest")


## A healer's ordinary heals fly to an ally that a mending of its works on.
func _a_heal_beside_a_mending() -> void:
	var healing: Dictionary = {"strikes_mend": true, "heal_power": 5, "attack_range": 6.0}
	var healer: Combatant = _hero(1, healing, HeroClassDef.Role.HEALER)
	var battle: Battle = _battle([healer, _hero(2, STILL)], [_dummy(FOE)])
	battle.heroes[1].health = 10
	var balm: AbilityEffect = _st("MENDING", 5.0, 0.4, "TARGET", {"scale": "FIGHTER_HEALING"})
	BattleStatuses.apply(battle, healer, battle.heroes[1], balm, &"balm")
	var words: Array[String] = _words_of(run_battle(battle, 50), 1)
	assert_eq(words.count("HEALED balm Mending"), 5, "each second of the mending")
	assert_gt(words.count("HEALED nothing"), 2, "and the heals beside it")
	assert_eq(words.count("HEALED nothing") + 5, words.size(), "nothing else")


## What a pet does names the pet, as its ability goes by the pet's id.
func _a_pet() -> void:
	for id: StringName in Content.pet_ids():
		var still: Battle = _hurt_and_still()
		var battle := Battle.new(still.heroes, still.monsters, 0.0, 6.0, true, SimRng.new(SEED), id)
		var said: Array[String] = []
		for event: SimEvent in _of_kinds(run_battle(battle, ticks_in(30.0)), BLOWS):
			var word: String = _word_of(event)
			if event.source_id == PetDef.COMBATANT_ID and not said.has(word):
				said.append(word)
		var its := AbilityDef.new()
		its.id = id
		its.effects = [Content.pet(id).effect]
		var words: Array[String] = _to_be_told(its).keys()
		assert_eq(said, words.slice(1), "%s names itself" % id)  # the first is the strikes'


# --- R2 ------------------------------------------------------------------------


func test_r2_the_tally_names_it() -> void:
	for classes: Array in class_parties():
		var four: Array[StringName] = []
		four.assign(classes)
		var sim: Simulation = full_party(four, HARD_STAGE)
		to_a_long_fight(sim)
		for monster: Combatant in sim.expedition.battle.monsters:
			monster.max_health *= LONGER
			monster.health = monster.max_health
		var heroes: Array[Combatant] = sim.expedition.battle.heroes
		var told: Array[SimEvent] = sim.drain_events()
		told = told.slice(_kinds_of(told).rfind(SimEvent.Kind.ENCOUNTER_STARTED))
		for i: int in HURT_FOR:
			keep_hurt(sim.expedition.battle, heroes[1])
			told += run_ticks(sim, 1)
		told += run_until_told(sim, SimEvent.Kind.ENCOUNTER_ENDED, LIMIT_TICKS_5_MIN)
		# Told without the statuses that would share them, so that each blow is whole.
		var tally := Tally.new()
		for event: SimEvent in told:
			if event.kind != SimEvent.Kind.STATUS_BEGAN or not event.status in SHARING:
				tally.observe(event)
		for hero: Combatant in heroes:
			_lines_are_its_own(tally, hero, told)
	assert_eq(_played.size(), 4 * finished_classes().size(), "setup: each ability was used")


## Each line [param hero] has in [param tally] is the sum of its blows or heals in [param told] that
## say that they are of it, each ability it used has one, and those that say nothing are as many as
## the strikes the battle counted.
func _lines_are_its_own(tally: Tally, hero: Combatant, told: Array[SimEvent]) -> void:
	var sums: Dictionary[Tally.Measure, Dictionary] = {DAMAGE: {}, HEALING: {}}
	var used: Array[StringName] = []
	var strikes: int = 0
	for event: SimEvent in told:
		if event.source_id != hero.id:
			continue
		if event.kind == SimEvent.Kind.ABILITY_USED and not used.has(event.ability_id):
			used.append(event.ability_id)
		if not event.kind in DEALT:
			continue
		var heals: bool = event.kind == SimEvent.Kind.HEALED
		strikes += int(event.is_ordinary() and not heals and not event.has_waited())
		var line: String = "Heals" if heals else "Strikes"
		if event.status >= 0:
			line = ShownStatus.status_name(event.status)
		elif event.ability_id != &"":
			line = Content.ability(event.ability_id).display_name
		if heals or event.kind == SimEvent.Kind.HIT:
			var lines: Dictionary = sums[HEALING if heals else DAMAGE]
			lines[line] = lines.get(line, 0) + event.amount
	var who: String = hero.def_id
	assert_eq(strikes, hero.strikes, "%s: its ordinary strikes, as the battle counts them" % who)
	for id: StringName in used:
		_played[id] = true
		var line: String = Content.ability(id).display_name
		var has: bool = sums[DAMAGE].has(line) or sums[HEALING].has(line)
		assert_true(has, "%s: a line named %s" % [who, line])
	for measure: Tally.Measure in sums:
		var lines: Dictionary = tally.by_ability(hero.id, measure, LAST)
		assert_eq(lines, sums[measure], "%s: %s" % [who, Tally.Measure.find_key(measure)])


# --- R3 ------------------------------------------------------------------------


func test_r3_the_same_totals() -> void:
	var sim: Simulation = full_party(FOUR, 19)
	before_guardian(sim, 20, 0.0, true, true)
	var told: Array[SimEvent] = run_until_told(
		sim, SimEvent.Kind.ENCOUNTER_STARTED, LIMIT_TICKS_90_S
	)
	assert_true(guardian_fought(sim), "setup: a guardian's fight")
	told.append_array(run_until_told(sim, SimEvent.Kind.ENCOUNTER_ENDED, LIMIT_TICKS_3_MIN))
	var tally := Tally.new()
	tally.buffs.party = sim.party
	var book := StatusBook.new()
	var healed: Dictionary[int, int] = {}
	var dealt: int = 0
	var hasted: Dictionary[bool, int] = {true: 0, false: 0}
	for event: SimEvent in told:
		var before: Dictionary[int, int] = _damage_of(tally, sim.party)
		book.observe(event)
		tally.observe(event)
		if event.source_id < 0 or event.source_id >= PetDef.COMBATANT_ID:
			continue
		if event.kind == SimEvent.Kind.HEALED:
			healed[event.source_id] = healed.get(event.source_id, 0) + event.amount
		if event.kind != SimEvent.Kind.HIT:
			continue
		dealt += event.amount
		hasted[event.is_ordinary()] += int(book.find(event.source_id, HASTED) != null)
		var parts: Dictionary[int, float] = _parts_of(event, book, sim.party)
		var after: Dictionary[int, int] = _damage_of(tally, sim.party)
		for id: int in after:
			var points: int = after[id] - before[id]
			var part: float = parts.get(id, 0.0)
			if absf(points - part) >= 1.0:
				_wrong.append("%s: hero %d has %d, not %f" % [event_line(event), id, points, part])
	assert_eq(_wrong.slice(0, 5), [] as Array[String], "%d blows shared wrong" % _wrong.size())
	assert_gt(hasted[true], 20, "setup: strikes under a haste")
	assert_gt(hasted[false], 20, "setup: and other blows")
	var total: int = 0
	for hero: Hero in sim.party.heroes:
		total += tally.value(hero.id, DAMAGE, LAST)
		var its: int = healed.get(hero.id, 0)
		assert_eq(tally.value(hero.id, HEALING, LAST), its, "%s: its heals" % hero.class_id)
	assert_eq(total, dealt, "the party's damage is the sum of its blows")


static func _damage_of(tally: Tally, party: Party) -> Dictionary[int, int]:
	var found: Dictionary[int, int] = {}
	for hero: Hero in party.heroes:
		found[hero.id] = tally.value(hero.id, DAMAGE, LAST)
	return found


## Whose the points of [param blow] are by spec 393, not yet in whole points: the one who struck
## keeps the blow divided by all that the buffs in [param book] multiply it by, and the rest is
## shared by what each multiplies it by above 1.
static func _parts_of(blow: SimEvent, book: StatusBook, party: Party) -> Dictionary[int, float]:
	var above: Dictionary[int, float] = {}
	var times: float = 1.0
	for kind: int in BUFFS:
		var on: ShownStatus = book.find(blow.target_id if kind == MARKED else blow.source_id, kind)
		var idle: bool = kind == MIGHTY and blow.status >= 0
		if on == null or idle or (kind == HASTED and not blow.is_ordinary()):
			continue
		var factor: float = on.amount
		if kind == HASTED:
			var its: HeroClassDef = party.hero(blow.source_id).def()
			var swing: float = its.windup + its.attack_interval
			factor = swing / (its.windup + its.attack_interval * on.amount)
		times *= factor
		above[on.source_id] = above.get(on.source_id, 0.0) + factor - 1.0
	var parts: Dictionary[int, float] = {blow.source_id: blow.amount / times}
	var shared: float = 0.0
	for id: int in above:
		shared += above[id]
	for id: int in above:
		var added: float = (blow.amount - blow.amount / times) * above[id] / shared
		parts[id] = parts.get(id, 0.0) + added
	return parts
