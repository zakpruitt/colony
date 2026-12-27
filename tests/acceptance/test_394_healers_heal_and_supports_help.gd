extends DrawnAbilitiesFixture
## Acceptance tests for specs/394-healers-heal-and-supports-help/spec.md, one per requirement (R8,
## the hour each guardian falls at, is tools/tests/runs/test_sim_hours.py's).

const SEED: int = 394
const BALLAD: StringName = &"ballad"
const BLADES: StringName = &"sharp_blades"
const TANK: HeroClassDef.Role = HeroClassDef.Role.TANK
const HASTED: AbilityEffect.Status = AbilityEffect.Status.HASTED
## The levels R1 names and what a class heals by at each; a class not here heals by nothing.
const LEVELS: Array[int] = [1, 24, 45]
const HEALING: Dictionary[StringName, Array] = {
	&"cleric": [22, 45, 66],
	&"witch_doctor": [16, 39, 60],
}
## The effects of R2's table: a blow as its share of the Bard's damage, how often it lands and the
## seconds after the use it comes; a status by its name, its strength and the seconds it lasts.
const SONGS: Dictionary[StringName, Array] = {
	&"ballad": ["1.0 x 2 at 0.5", "hasted 0.85 for 5.0 at 0.0"],
	&"ballad.third_verse": ["1.0 x 1 at 1.3"],
	&"ballad.marching_beat": ["hasted 0.75 for 5.0 at 0.0"],
	&"ballad.held_note": ["hasted 0.85 for 8.0 at 0.0"],
	&"ballad.encore": ["0.7 x 3 at 1.8"],
	&"ballad.rousing_chorus": ["mighty 1.15 for 5.0 at 0.0"],
	&"crescendo":
	["0.8 x 1 at 0.3", "1.0 x 1 at 0.7", "2.0 x 1 at 1.1", "mighty 1.1 for 5.0 at 1.1"],
	&"crescendo.fortissimo": ["2.5 x 1 at 1.5"],
	&"crescendo.standing_ovation": ["mighty 1.2 for 5.0 at 1.5"],
	&"bassline": ["2.0 x 1 at 0.5"],
	&"bassline.groove": ["hasted 0.85 for 5.0 at 0.5"],
	&"bassline.feel_the_beat": ["mighty 1.15 for 5.0 at 0.5"],
}
## The Tinker's two of R3, the same way.
const TUNED: Dictionary[StringName, Array] = {
	&"arc_welder.tune_up": ["hasted 0.85 for 5.0 at 1.0"],
	&"scan_beam.readout": ["mighty 1.25 for 6.0 at 0.9"],
}
const SUPPORTS: Array[StringName] = [&"bard", &"tinker"]
## The fight of R5 and R6: its level, its ticks, its seeds, and where its enemies' ids begin.
const FULL_TREE: int = 24
const MINUTE: int = 60 * Simulation.TICKS_PER_SECOND
const SEEDS: Array[int] = [1, 2, 3]
const FIRST_FOE: int = 10
## What R7 has each say, by its node (an ability by its id).
const SAID: Dictionary[StringName, String] = {
	&"ballad": "Arcs of sound strike the nearest enemy twice; the party strikes faster.",
	&"ballad.marching_beat": "The party strikes faster still.",
	&"ballad.held_note": "The song goes on, and the party strikes faster for longer.",
	&"crescendo": "Three waves, each bigger, hit the nearest enemy; the party hits harder.",
	&"crescendo.standing_ovation": "After the loudest wave the party hits harder still.",
	&"bassline.feel_the_beat": "The beat makes the whole party hit harder too.",
	&"arc_welder.tune_up": "The welder tunes every ally's gear, and they strike faster.",
}
## The two it names anew.
const NAMED: Dictionary[StringName, String] = {
	&"ballad.held_note": "Held Note", &"arc_welder.tune_up": "Tune Up"
}
## Seconds after a Ballad at which the picture of its haste is read: while it shows whatever is
## held, and once only a held one still does.
const EARLY: float = 0.25
const LATE: float = 0.9


func before_all() -> void:
	_of_class(&"bard", SEED)


# --- Helpers -------------------------------------------------------------------


## [param effect] as [constant SONGS] writes one.
static func _in_words(effect: AbilityEffect) -> String:
	var says: String = "%s x %d" % [effect.multiplier, effect.repeats]
	if effect.does == AbilityEffect.Does.STATUS:
		var named: String = str(AbilityEffect.Status.keys()[effect.status]).to_lower()
		says = "%s %s for %s" % [named, effect.amount, effect.seconds]
	return says + " at %s" % effect.delay


## Checks that the ability or augment of each node of [param table] does what it writes, and that
## each status among them is put on every ally.
func _check_effects(table: Dictionary[StringName, Array]) -> void:
	for node: StringName in table:
		var ability: AbilityDef = Content.ability(node)
		var augment: AugmentDef = AbilityTree.augment_of(node)
		assert_true(ability != null or augment != null, "%s is in the data" % node)
		if ability == null and augment == null:
			continue
		var effects: Array[AbilityEffect] = ability.effects if ability != null else augment.adds
		assert_eq(effects.map(_in_words), table[node], String(node))
		for effect: AbilityEffect in effects:
			if effect.does == AbilityEffect.Does.STATUS:
				assert_eq(effect.lands, AbilityEffect.Lands.ALLIES, "%s: on the party" % node)
				assert_eq(effect.radius, 0.0, "%s: wherever they stand" % node)


## A monster nothing here fells, which barely hurts.
static func _sturdy(id: int) -> Combatant:
	return Combatant.from_monster(make_monster_def({"max_health": ENDLESS, "damage": 1}), 1, id)


## A fight in which a level 1 hero of [param class_id] beside three others has just used
## [param ability_id], the one ability it holds, with [param augments] of it.
func _just_used(
	class_id: StringName, ability_id: StringName, augments: Array[StringName] = []
) -> Battle:
	var heroes: Array[Combatant] = []
	for i: int in 3:
		heroes.append(Combatant.from_hero(make_hero_def(TANK), 1, i + 1))
	var user: Combatant = Combatant.from_hero(Content.hero_class(class_id), 1, 4)
	user.abilities = [Content.ability(ability_id).augmented(augments)]
	heroes.append(user)
	var battle := Battle.new(heroes, [_sturdy(FIRST_FOE)], 0.0, 16.0, true, SimRng.new(SEED))
	for i: int in USE_LIMIT:
		battle.step()
		if not _of_kind(battle.drain_events(), SimEvent.Kind.ABILITY_USED, user.id).is_empty():
			return battle
	fail_test("the %s used %s" % [class_id, ability_id])
	return battle


## Checks that every hero of [param battle] is hasted at [param amount] for [param seconds] more.
func _check_hasted(battle: Battle, amount: float, seconds: float, what: String) -> void:
	for hero: Combatant in battle.heroes:
		var haste: CombatStatus = hero.status(HASTED)
		assert_not_null(haste, "%s: hero %d is hasted" % [what, hero.id])
		if haste != null:
			assert_almost_eq(haste.amount, amount, 0.0001, "%s: this strongly" % what)
			assert_eq(haste.end_tick, battle.tick + ticks_in(seconds), "%s: for so long" % what)


## What each of [param classes] deals in a minute, by class, every one at the level that pays for
## its last talent and holding them all, to [param foes] enemies side by side who never fall.
func _dealt(
	classes: Array[StringName], seed_value: int, foes: int = 1
) -> Dictionary[StringName, int]:
	var heroes: Array[Combatant] = []
	var dealt: Dictionary[StringName, int] = {}
	for class_id: StringName in classes:
		var def: HeroClassDef = Content.hero_class(class_id)
		var hero: Combatant = Combatant.from_hero(def, FULL_TREE, heroes.size() + 1)
		hero.abilities = AbilityTree.loadout(def, _every_node(class_id))
		heroes.append(hero)
		dealt[class_id] = 0
	var monsters: Array[Combatant] = []
	for i: int in foes:
		monsters.append(_sturdy(FIRST_FOE + i))
	var battle := Battle.new(heroes, monsters, 0.0, 16.0, true, SimRng.new(seed_value))
	for hit: SimEvent in _of_kind(run_battle(battle, MINUTE), SimEvent.Kind.HIT):
		if hit.source_id < FIRST_FOE:
			dealt[classes[hit.source_id - 1]] += hit.amount
	assert_eq(battle.tick, MINUTE, "%s: nobody falls in a minute" % [classes])
	return dealt


static func _sum(dealt: Dictionary[StringName, int], but: StringName = &"") -> int:
	var sum: int = 0
	for class_id: StringName in dealt:
		sum += dealt[class_id] if class_id != but else 0
	return sum


## The line of [param class_id]'s healing in its hero's window, at [param level].
func _healing_line(class_id: StringName, level: int) -> String:
	var sim := Simulation.new(SEED)
	var hero: Hero = hero_of(sim.party, class_id)
	if hero == null:
		hero = stand_in(sim.party, class_id)
	set_level(hero, level)
	_make_hud(sim)
	var shown: HeroWindow = _open(hero.id)
	_hud.advance(STEP)
	return shown.readout.line(&"stat_healing")


## A Ballad with [param augments] held, sung in a fight: the pixels its haste puts on the allies
## [constant EARLY] seconds in, then those [constant LATE] seconds in.
func _haste_drawn(augments: Array[StringName]) -> Array[Dictionary]:
	_fight(augments)
	if _cast(BALLAD) == null:
		return [{}, {}]
	var song: BardLook.Pulse.Host = _shape_of(_sole(&"song")) as BardLook.Pulse.Host
	var pictures: Dictionary[int, int] = {}
	for group: BardLook.Pulse.Group in song.pulses:
		for id: int in group.ids:
			pictures[id] = pictures.get(id, 0) + 1
	var allies: Array[int] = _ally_ids()
	for id: int in pictures:
		assert_eq(pictures[id], 1, "%s: one picture on ally %d" % [augments, id])
		allies.erase(id)
	assert_eq(allies, [] as Array[int], "%s: a picture on every ally" % [augments])
	_hold_for(EARLY)
	var early: Dictionary = await _drawn_by_pulses(song)
	_hold_for(LATE - EARLY)
	return [early, await _drawn_by_pulses(song)]


## The pixels the pictures on the allies put on the screen now: those drawn with them and not
## without.
func _drawn_by_pulses(host: BardLook.Pulse.Host) -> Dictionary[Vector2i, Color]:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var pulses: Array[BardLook.Pulse.Group] = host.pulses.duplicate()
	host.pulses.clear()
	var without: Dictionary[Vector2i, Color] = await _snap()
	host.pulses.assign(pulses)
	for place: Vector2i in without:
		if drawn.get(place, Color.TRANSPARENT) == without[place]:
			drawn.erase(place)
	return drawn


## The pipes at each shoulder of the Bard's own figure, halfway through the picture [param part]
## of the act of [param look], which is played on to it.
func _pipes(look: StringName, part: StringName) -> int:
	var host: BardLook.Pulse.Host = _shape_of(_sole(look)) as BardLook.Pulse.Host
	var mighty: BardLook.Pulse.Group = null
	for i: int in USE_LIMIT:
		for group: BardLook.Pulse.Group in host.pulses if host != null else []:
			mighty = group if group.part == part else mighty
		if mighty != null:
			break
		_play_tick()
	assert_not_null(mighty, "%s: a picture of it" % part)
	if mighty == null:
		return 0
	mighty.ids = PackedInt32Array([_user])
	mighty.since -= BardLook.Pulse.LIFE / 2.0
	host.pulses.assign([mighty])
	var columns: Array[Dictionary] = [{}, {}]
	var middle: float = _drawer().middle_of(_user).x
	for place: Vector2i in await _drawn_by_pulses(host):
		columns[int(place.x > middle)][place.x] = true
	assert_eq(columns[0].size(), columns[1].size(), "%s: as many at each shoulder" % part)
	return columns[0].size()


# --- R1 ------------------------------------------------------------------------


func test_r1_healing_grows() -> void:
	var sim := Simulation.new(SEED)
	for blades: int in [0, 3]:
		sim.upgrades.set_rank(BLADES, blades)
		var bonus: float = 1.0 + blades * 0.05
		for class_id: StringName in Content.hero_class_ids():
			var hero: Hero = stand_in(sim.party, class_id)
			for i: int in LEVELS.size():
				set_level(hero, LEVELS[i])
				var plain: int = HEALING[class_id][i] if HEALING.has(class_id) else 0
				var what: String = "%s at level %d, %d Blades" % [class_id, LEVELS[i], blades]
				assert_eq(hero.combatant().heal_power, roundi(plain * bonus), what)

	# What is made from it, by the Cleric: a strike that heals, a prayer, a shield, a Judgment.
	for i: int in LEVELS.size():
		var heals: int = HEALING[&"cleric"][i]
		var what: String = "at level %d" % LEVELS[i]
		var cleric: Combatant = Combatant.from_hero(Content.hero_class(&"cleric"), LEVELS[i], 1)
		var hurt: Combatant = Combatant.from_hero(
			make_hero_def(TANK, {"max_health": ENDLESS}), 1, 2
		)
		hurt.health = ENDLESS / 2
		var foe: Combatant = _sturdy(FIRST_FOE)
		var battle := Battle.new([hurt, cleric], [foe], 0.0, 16.0, true, SimRng.new(SEED))
		var warded: AbilityDef = Content.ability(&"mend").augmented([&"ward"])
		BattleAbilities.use(battle, cleric, warded, hurt)
		BattleAbilities.use(battle, cleric, Content.ability(&"judgment"), foe)
		var told: Array[SimEvent] = battle.drain_events()
		assert_eq(
			_amounts_of(told, SimEvent.Kind.HEALED), [roundi(heals * 1.5)], "a prayer " + what
		)
		assert_eq(_amounts_of(told, SimEvent.Kind.HIT), [roundi(heals * 0.5)], "a Judgment " + what)
		var shield: CombatStatus = hurt.status(AbilityEffect.Status.SHIELDED)
		assert_eq(shield.amount, roundf(heals * 0.8), "a shield " + what)
		var strikes: Array = _amounts_of(run_battle(battle, 100), SimEvent.Kind.HEALED)
		assert_gt(strikes.size(), 1, "it strikes to heal " + what)
		for amount: int in strikes:
			assert_between(amount, floori(heals * 0.85), ceili(heals * 1.15), "a strike " + what)

	for i: int in LEVELS.size():
		var line: String = _healing_line(&"cleric", LEVELS[i])
		assert_eq(line, "Healing %d" % HEALING[&"cleric"][i], "its window, level %d" % LEVELS[i])


static func _amounts_of(events: Array[SimEvent], kind: SimEvent.Kind) -> Array:
	return _of_kind(events, kind, 1).map(func(event: SimEvent) -> int: return event.amount)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_songs() -> void:
	_check_effects(SONGS)
	assert_null(Content.ability(BALLAD).augment(&"soothing_verse"), "Held Note in its place")
	_check_hasted(_just_used(&"bard", BALLAD), 0.85, 5.0, "a level 1 Ballad")
	_check_hasted(_just_used(&"bard", BALLAD, [&"held_note"]), 0.85, 8.0, "with Held Note")
	_check_hasted(_just_used(&"bard", BALLAD, [&"marching_beat"]), 0.75, 5.0, "Marching Beat")
	var both: Array[StringName] = [&"marching_beat", &"held_note"]
	_check_hasted(_just_used(&"bard", BALLAD, both), 0.75, 8.0, "the stronger for the longer")


# --- R3 ------------------------------------------------------------------------


func test_r3_tune_up() -> void:
	_check_effects(TUNED)
	var welder: AbilityDef = Content.ability(&"arc_welder")
	assert_null(welder.augment(&"patch_up"), "Tune Up in its place")
	var tune_up: AugmentDef = welder.augment(&"tune_up")
	assert_not_null(tune_up, "Tune Up is the Arc Welder's")
	if tune_up == null:
		return
	assert_eq(tune_up.needs, &"slag", "still after Slag")
	var battle: Battle = _just_used(&"tinker", &"arc_welder", [&"slag", &"tune_up"])
	var weld: int = ticks_in(welder.effects[1].delay)
	for i: int in weld - 1:
		battle.step()
	for hero: Combatant in battle.heroes:
		assert_false(hero.has_status(HASTED), "hero %d, not before the weld" % hero.id)
	battle.step()
	_check_hasted(battle, 0.85, 5.0, "at the weld")


# --- R4 ------------------------------------------------------------------------


func test_r4_supports_do_not_heal() -> void:
	var asked: int = 0
	for class_id: StringName in SUPPORTS:
		var def: HeroClassDef = Content.hero_class(class_id)
		assert_eq(def.heal_power + def.heal_per_level, 0, "the %s has no healing" % class_id)
		for ability_id: StringName in def.abilities:
			var ability: AbilityDef = Content.ability(ability_id)
			var all: Array[AbilityEffect] = ability.effects.duplicate()
			for augment: AugmentDef in ability.augments:
				all.append_array(augment.adds)
			for effect: AbilityEffect in all:
				var what: String = "%s: '%s'" % [ability_id, _in_words(effect)]
				asked += 1
				assert_ne(effect.does, AbilityEffect.Does.HEAL, what + " heals nobody")
				assert_eq(effect.life_steal, 0.0, what + " heals not even its user")
				if effect.does == AbilityEffect.Does.STATUS:
					assert_ne(effect.status, AbilityEffect.Status.MENDING, what + " is no mending")
					assert_ne(effect.status, AbilityEffect.Status.SHIELDED, what + " is no shield")
	assert_gt(asked, 40, "every effect of the two")
	for level: int in LEVELS:
		assert_eq(_healing_line(&"bard", level), "", "the Bard's window, level %d" % level)


# --- R5 ------------------------------------------------------------------------


func test_r5_what_a_support_adds() -> void:
	for seed_value: int in SEEDS:
		var three: int = _sum(_dealt([&"knight", &"rogue", &"cleric"], seed_value))
		var sung: Dictionary[StringName, int] = _dealt(
			[&"knight", &"rogue", &"bard", &"cleric"], seed_value
		)
		var tuned: Dictionary[StringName, int] = _dealt(
			[&"knight", &"rogue", &"tinker", &"cleric"], seed_value
		)
		var helped: float = float(_sum(sung, &"bard")) / three
		var either: float = float(_sum(tuned)) / _sum(sung)
		var what: String = "seed %d" % seed_value
		assert_between(helped, 1.25, 1.45, what + ": the three beside the Bard")
		assert_between(either, 0.9, 1.1, what + ": the four with the Tinker in its place")
		gut.p("%s: the three deal %d, %.3f times that sung to" % [what, three, helped])
		gut.p("  with the Bard %s, with the Tinker %s: %.3f" % [sung, tuned, either])


# --- R6 ------------------------------------------------------------------------


func test_r6_the_mage_keeps_up() -> void:
	var mage: HeroClassDef = Content.hero_class(&"mage")
	assert_eq([mage.max_health, mage.health_per_level], [55, 8], "health")
	assert_eq([mage.damage, mage.damage_per_level], [18, 4], "damage")
	assert_almost_eq(mage.attack_interval, 1.4, 0.0001, "the wait after a strike")
	_check_effects(
		{
			&"star_lance": ["2.5 x 1 at 0.0"],
			&"star_lance.twin_lance": ["2.5 x 1 at 0.5"],
			&"star_lance.third_star": ["3.0 x 1 at 1.0"],
		}
	)
	for seed_value: int in SEEDS:
		for foes: int in [1, 3]:
			var by_mage: int = _sum(
				_dealt([&"knight", &"mage", &"bard", &"cleric"], seed_value, foes)
			)
			var by_rogue: int = _sum(
				_dealt([&"knight", &"rogue", &"bard", &"cleric"], seed_value, foes)
			)
			var share: float = float(by_mage) / by_rogue
			var what: String = "seed %d, %d enemies: the Mage's party" % [seed_value, foes]
			assert_between(share, 0.85 if foes == 1 else 0.0, 1.1 if foes == 1 else 1.4, what)
			gut.p("%s deals %d, the Rogue's %d: %.3f" % [what, by_mage, by_rogue, share])


# --- R7 ------------------------------------------------------------------------


func test_r7_words_and_pictures() -> void:
	for node: StringName in SAID:
		var ability: AbilityDef = Content.ability(node)
		var augment: AugmentDef = AbilityTree.augment_of(node)
		assert_true(ability != null or augment != null, "%s is in the data" % node)
		if ability != null:
			assert_eq(ability.description, SAID[node], String(node))
		elif augment != null:
			assert_eq(augment.description, SAID[node], String(node))
	for node: StringName in NAMED:
		var augment: AugmentDef = AbilityTree.augment_of(node)
		assert_eq(augment.display_name if augment != null else "", NAMED[node], String(node))

	var alone: Array[Dictionary] = await _haste_drawn([])
	var beat: Array[Dictionary] = await _haste_drawn([&"marching_beat"])
	var held: Array[Dictionary] = await _haste_drawn([&"held_note"])
	var all: Array[Dictionary] = await _haste_drawn([&"marching_beat", &"held_note"])
	assert_gt(alone[0].size(), 0, "Ballad alone shows its haste")
	assert_gt(beat[0].size(), alone[0].size(), "plainer than with Marching Beat")
	assert_eq(held[0], alone[0], "Held Note's is Ballad's")
	assert_eq(all[0], beat[0], "and with all three it is Marching Beat's, no more on top")
	assert_eq(alone[1].size() + beat[1].size(), 0, "gone by then")
	assert_gt(held[1].size(), 0, "but held longer with Held Note")
	assert_gt(all[1].size(), held[1].size(), "Marching Beat's too")


func test_r7_the_mightier_the_more_pipes() -> void:
	_fight([&"rousing_chorus", &"standing_ovation"])
	_cast(BALLAD)
	assert_eq(await _pipes(&"song", &"rousing_chorus"), 2, "Rousing Chorus: two")
	_cast(&"crescendo")
	assert_eq(await _pipes(&"waves", &"crescendo"), 1, "Crescendo: a pipe at each shoulder")
	assert_eq(await _pipes(&"waves", &"standing_ovation"), 3, "Standing Ovation: three")


## With nothing held that outlasts them, the Bassline stays for its two pictures on the allies.
func test_r7_groove_and_feel_the_beat_play_through() -> void:
	_fight([&"groove", &"feel_the_beat"])
	var used: SimEvent = _cast(&"bassline")
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"bars")
	var bars: BardLook.Pulse.Host = _shape_of(act) as BardLook.Pulse.Host
	_play_to(_tick_of(_added_effect(&"bassline"), used.tick))
	assert_eq(bars.pulses.size(), 2, "a picture of each at the landing")
	_hold_for(bars.pulses[0].since + BardLook.Pulse.LIFE - act.age - 0.05)
	assert_has(_drawer().acts(), act, "still there as they end")
	assert_gt((await _drawn_by_pulses(bars)).size(), 0, "and still drawn")
	_hold_for(0.1)
	assert_does_not_have(_drawer().acts(), act, "gone once they have")
