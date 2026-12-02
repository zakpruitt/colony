extends "res://tests/acceptance/hero_windows_test_base.gd"
## Acceptance tests for specs/136-the-tinker-moves-over/spec.md, one per requirement (R8 is Zak's
## reading of the wiki). The recruiting checks of spec 119 that are about neither paths, abilities
## nor machines stand at the end, as they were.

const TINKER: StringName = &"tinker"
const FOUR: Array[StringName] = [&"gadget_lob", &"sentry", &"scan_beam", &"arc_welder"]
## The Tinker's old nodes, and the machines they set down (each summon's id is its ability's).
const OLD_IDS: Array[StringName] = [
	&"gun_turret",
	&"flame_turret",
	&"overclock",
	&"spark_coil",
	&"siege_cannon",
	&"bomb",
	&"firebomb",
	&"chain_reaction",
	&"concussion_charge",
	&"powder_keg",
	&"decoy",
	&"bear_trap",
	&"spring_glove",
	&"flash_powder",
	&"clockwork_guard",
]

const L := AbilityEffect.Lands
const S := AbilityEffect.Status
const FIGHTER_DAMAGE := AbilityEffect.Scale.FIGHTER_DAMAGE
## The longest name a node's line shows without breaking it (spec 127's made-up names).
const NAME_CHARS: int = 16
## The most lines a description takes on its card.
const CARD_LINES: int = 2

## "The class, as data" of spec 119: each field and its value.
const FIELDS: Dictionary = {
	"display_name": "Tinker",
	"role": HeroClassDef.Role.RANGED,
	"max_health": 50,
	"health_per_level": 7,
	"damage": 6,
	"damage_per_level": 2,
	"attack_interval": 1.2,
	"windup": 0.4,
	"attack_range": 5.0,
	"move_speed": 2.5,
	"crit_chance": 0.05,
	"armor": 2,
	"heal_power": 0,
	"artifact_name": "Tinker's Wrench",
	"artifact_picture": WRENCH,
	"artifact_chance": 0.05,
	"recruit_gold": 800,
	"recruit_resource": &"old_bones",
	"recruit_resource_count": 30,
	"looks_like": &"",
}
## The Wrench's picture, in the artifacts' sheet.
const WRENCH: StringName = &"tinkers_wrench"
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")
const TINKER_SHEET: String = CharacterSprite.HEROES_DIR + "/tinker.png"
const PICTURES: String = "res://assets/sprites/ui/pictures_tinker.png"
## The Mage's id, and the id the recruited Tinker is given (one past the four).
const MAGE_ID: int = 3
const TINKER_ID: int = 5
const SETTLE_FRAMES: int = 40
const FRAMES_PER_TICK: int = 6
## How many times its health each monster of R5's fight has, and the ticks each ability is
## watched for after it is made ready.
const TOUGHER: int = 200
const WATCH_TICKS: int = 60
## How many times its health each monster of R4's fight has while it is watched, so none falls
## and no landing aimed at it is lost: the party at level 30, every hero holding every node,
## would end it at once.
const FIGHT_TOUGHER: int = 1000
## How long R4's fight is watched before its monsters are let fall, inside its 90 s limit.
const FIGHT_WATCH_TICKS: int = 600
## The play R4 watches the Tinker with every node for, as spec 119 watched its full tree.
const PLAYED_MINUTES: int = 30
## The landings at least one use of each repeating ability sends: Sentry's five shots, Arc
## Welder's four sparks.
const REPEATED: Dictionary[StringName, int] = {&"sentry": 5, &"arc_welder": 4}
## The pool budgets a ring other than a later landing's can be under.
const RING_BUDGETS: Array[StringName] = [&"ring", &"spell", &"combat"]

# --- Helpers -------------------------------------------------------------------


## A simulation of seed 1 with a Tinker of level [param level] in the Mage's place, its artifact
## found.
func _tinker_game(level: int) -> Simulation:
	var sim := Simulation.new(1)
	raise(stand_in(sim.party, TINKER, MAGE_PLACE), level)
	sim.party.artifacts.assign([TINKER])
	return sim


## The main scene playing [param sim] in [param room], a few frames on.
func _tinker_main(sim: Simulation, room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main_of(sim, room)
	for i: int in 5:
		_frame(main)
	return main


## The first table, a row an ability: its aim, cooldown, wind-up and its effects.
static func _abilities() -> Dictionary:
	return {
		&"gadget_lob":
		[AbilityDef.Aim.NEAREST_ENEMY, 6.0, 0.6, [_damage_row(L.AROUND_TARGET, 1.5, 1.5)]],
		&"sentry":
		[AbilityDef.Aim.NEAREST_ENEMY, 11.0, 0.5, [_damage_row(L.TARGET, 0.4, 0.0, 0.6, 5, 0.4)]],
		&"scan_beam":
		[
			AbilityDef.Aim.FURTHEST_ENEMY,
			9.0,
			0.4,
			[_status_row(L.TARGET, S.MARKED, 5.0, 1.25), _damage_row(L.TARGET, 1.6, 0.0, 0.9)]
		],
		&"arc_welder":
		[
			AbilityDef.Aim.WEAKEST_ENEMY,
			8.0,
			0.3,
			[_damage_row(L.TARGET, 0.25, 0.0, 0.2, 4, 0.2), _damage_row(L.TARGET, 1.2, 0.0, 1.0)]
		],
	}


## The second table: each ability's augments in order, each its id, the augment it needs, the
## tiles it widens by and the effects it adds.
static func _augments() -> Dictionary:
	return {
		&"gadget_lob":
		[
			[&"cluster", &"", 0.0, [_damage_row(L.GROUND, 0.4, 1.5, 0.4, 3, 0.2)]],
			[&"shock_coil", &"", 0.0, [_status_row(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 1.5)]],
			[&"big_bang", &"", 1.5, []],
			[&"second_lob", &"cluster", 0.0, [_damage_row(L.AROUND_TARGET, 1.0, 1.5, 0.8)]],
			[&"live_wire", &"shock_coil", 0.0, [_damage_row(L.GROUND, 0.3, 1.5, 0.5, 4, 0.5)]],
		],
		&"sentry":
		[
			[&"long_belt", &"", 0.0, [_damage_row(L.TARGET, 0.4, 0.0, 2.6, 5, 0.4)]],
			[&"twin_barrels", &"", 0.0, [_damage_row(L.NEAREST_ENEMY, 0.4, 0.0, 0.8, 5, 0.4)]],
			[&"tracer", &"", 0.0, [_status_row(L.TARGET, S.MARKED, 4.0, 1.2, 0.0, 0.6)]],
			[&"last_round", &"long_belt", 0.0, [_damage_row(L.AROUND_TARGET, 1.5, 1.5, 4.8)]],
			[
				&"suppress",
				&"twin_barrels",
				0.0,
				[_status_row(L.AROUND_TARGET, S.SLOWED, 3.0, 1.5, 1.5, 0.6)]
			],
		],
		&"scan_beam":
		[
			[&"lock_on", &"", 0.0, [_damage_row(L.TARGET, 1.0, 0.0, 1.4)]],
			[&"weak_point", &"", 0.0, [_status_row(L.TARGET, S.WEAKENED, 4.0, 0.75)]],
			[&"wide_scan", &"", 0.0, [_status_row(L.AROUND_TARGET, S.MARKED, 5.0, 1.25, 2.0)]],
			[&"overload", &"lock_on", 0.0, [_damage_row(L.AROUND_TARGET, 1.2, 1.5, 1.9)]],
			[&"readout", &"weak_point", 0.0, [_status_row(L.ALLIES, S.MIGHTY, 4.0, 1.2, 0.0, 0.9)]],
		],
		&"arc_welder":
		[
			[&"long_arc", &"", 0.0, [_damage_row(L.TARGET, 0.25, 0.0, 1.2, 4, 0.2)]],
			[&"slag", &"", 0.0, [_status_row(L.TARGET, S.BLEEDING, 4.0, 0.4, 0.0, 1.0, true)]],
			[&"flash", &"", 0.0, [_status_row(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 1.0, 1.0)]],
			[&"chain_arc", &"long_arc", 0.0, [_damage_row(L.NEAREST_ENEMY, 0.8, 0.0, 1.2, 2, 0.3)]],
			[
				&"patch_up",
				&"slag",
				0.0,
				[_status_row(L.ALLIES, S.MENDING, 4.0, 0.3, 0.0, 1.0, true)]
			],
		],
	}


## The rings [param main]'s world shows that are not spec 128's later landings (its LaterRing,
## the only ring under [constant LaterEffects.BUDGET]; a node's name is no guide, as a second of a
## name is renamed).
static func _rings(main: Main) -> int:
	var found: int = 0
	for budget: StringName in RING_BUDGETS:
		for node: Node2D in main.world.fx.nodes(budget):
			found += 1 if node is FxRing else 0
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_the_four_abilities_and_their_augments() -> void:
	var def: HeroClassDef = Content.hero_class(TINKER)
	assert_eq(def.abilities, FOUR, "the Tinker lists the four, in order")
	assert_eq(def.validate(), PackedStringArray(), "the class validates")
	var abilities: Dictionary = _abilities()
	var all_augments: Dictionary = _augments()
	for id: StringName in FOUR:
		var ability: AbilityDef = Content.ability(id)
		assert_not_null(ability, "%s is under data/abilities" % id)
		if ability == null:
			continue
		assert_eq(ability.validate(), PackedStringArray(), "%s validates" % id)
		var row: Array = abilities[id]
		var aim: int = row[0]
		assert_true(ability.is_action(), "%s: an action" % id)
		assert_eq(int(ability.aim), aim, "%s's aim" % id)
		assert_true(ability.anywhere, "%s: anywhere" % id)
		assert_true(ability.ready_at_start, "%s: ready as a fight starts" % id)
		assert_almost_eq(ability.cooldown, row[1] as float, 0.001, "%s's cooldown" % id)
		assert_almost_eq(ability.windup, row[2] as float, 0.001, "%s's wind-up" % id)
		assert_eq(int(ability.condition), AbilityDef.Condition.NONE, "%s: no condition" % id)
		var effects: Array = row[3]
		assert_eq(ability.effects.size(), effects.size(), "%s: its effects" % id)
		for i: int in mini(effects.size(), ability.effects.size()):
			var expected: Dictionary = effects[i]
			var wrong: PackedStringArray = _effect_problems(
				ability.effects[i], expected, "%s %d" % [id, i]
			)
			assert_eq(wrong, PackedStringArray(), "\n".join(wrong))
		var augments: Array = all_augments[id]
		assert_eq(ability.augments.size(), augments.size(), "%s: five augments" % id)
		for i: int in mini(augments.size(), ability.augments.size()):
			var augment: AugmentDef = ability.augments[i]
			var wanted: Array = augments[i]
			var augment_id: StringName = wanted[0]
			var needs: StringName = wanted[1]
			var where: String = "%s.%s" % [id, augment_id]
			assert_eq(augment.id, augment_id, "%s: in its place" % where)
			assert_eq(augment.needs, needs, "%s: what it needs" % where)
			assert_almost_eq(augment.widens, wanted[2] as float, 0.001, "%s widens" % where)
			var adds: Array = wanted[3]
			assert_eq(augment.adds.size(), adds.size(), "%s: what it adds" % where)
			for j: int in mini(adds.size(), augment.adds.size()):
				var added: Dictionary = adds[j]
				var wrong: PackedStringArray = _effect_problems(augment.adds[j], added, where)
				assert_eq(wrong, PackedStringArray(), "\n".join(wrong))
	# What a widening does, read through the rules: the lob's burst grows by 1.5 tiles.
	var lob: AbilityDef = Content.ability(&"gadget_lob")
	if lob != null:
		var wide: AbilityDef = lob.augmented([&"big_bang"])
		assert_almost_eq(wide.effects[0].radius, 3.0, 0.001, "Big Bang: radius 1.5 + 1.5")
	var problems: PackedStringArray = []
	for id: StringName in Content.ability_ids():
		problems.append_array(Content.ability(id).validate())
	assert_eq(problems, PackedStringArray(), "the data check passes")


# --- R2 ------------------------------------------------------------------------


func test_r2_every_node_has_its_words() -> void:
	var nodes: Array[StringName] = [FOUR[0]]
	nodes.append_array(AbilityTree.nodes(Content.hero_class(TINKER)))
	assert_eq(nodes.size(), 24, "24 names and descriptions")
	var names: Dictionary[String, bool] = {}
	var words_width: float = UiTip.CARD_WIDTH - UiTip.CARD_PICTURE.x - UiTip.CARD_GAP
	for node: StringName in nodes:
		var ability: AbilityDef = Content.ability(node)
		var augment: AugmentDef = AbilityTree.augment_of(node)
		assert_true(ability != null or augment != null, "%s is a node" % node)
		if ability == null and augment == null:
			continue
		var named: String = ability.display_name if ability != null else augment.display_name
		var line: String = ability.description if ability != null else augment.description
		assert_ne(named, "", "%s has a name" % node)
		assert_false(names.has(named), "%s's name is its own" % node)
		names[named] = true
		assert_lte(named.length(), NAME_CHARS, "%s: '%s' fits its line" % [node, named])
		assert_ne(line, "", "%s has a description" % node)
		assert_true(line.ends_with("."), "%s: one plain sentence" % node)
		assert_false(line.contains("\n"), "%s: one line" % node)
		var wrapped: Array[String] = WindowText.wrap(line, words_width)
		assert_lte(wrapped.size(), CARD_LINES, "%s: '%s' fits the card" % [node, line])


# --- R3 ------------------------------------------------------------------------


func test_r3_the_old_tinker_is_gone() -> void:
	for id: StringName in OLD_IDS:
		assert_null(Content.ability(id), "%s is no ability" % id)
	assert_false(path_class_ids().has(TINKER), "nor paths")
	assert_true(tree_class_ids().has(TINKER), "it has four abilities")
	# No file of the game names one of them.
	var named: Array[String] = []
	var files: Dictionary[String, String] = {}
	for folder: String in ["res://sim", "res://game", "res://tools", "res://data"]:
		_texts_in(folder, files)
	var pattern := RegEx.create_from_string("\\b(%s)\\b" % "|".join(PackedStringArray(OLD_IDS)))
	for path: String in files:
		var found: RegExMatch = pattern.search(files[path])
		if found != null:
			named.append("%s names %s" % [path, found.get_string()])
	assert_eq(named, [] as Array[String], "\n".join(named))


# --- R4 ------------------------------------------------------------------------


func test_r4_a_tinker_plays() -> void:
	var sim: Simulation = _tinker_game(1)
	var tinker: Hero = sim.party.heroes[MAGE_PLACE]
	var loadout: Array[StringName] = []
	for ability: AbilityDef in tinker.combatant().abilities:
		loadout.append(ability.id)
	assert_eq(loadout, [&"gadget_lob"] as Array[StringName], "level 1: Gadget Lob")
	# The spender at level 24.
	raise(tinker, 24)
	assert_eq(tinker.talent_points(), 23, "level 24: 23 points")
	TalentSpender.spend(sim)
	sim.step()
	assert_eq(tinker.talents().size(), 23, "23 nodes")
	assert_eq(tinker.talent_points(), 0, "and no point")
	# A fight with all 23 ends, with landings from each ability and from each one's repeats.
	var full: Simulation = _full_party(TINKER)
	var id: int = full.party.heroes[MAGE_PLACE].id
	assert_eq(full.party.heroes[MAGE_PLACE].talents().size(), 23, "holding all 23")
	var fighting: Callable = func() -> bool: return full.expedition.battle != null
	assert_true(step_until(full, fighting, LIMIT_TICKS_3_MIN), "a fight")
	if full.expedition.battle == null:
		return
	for monster: Combatant in full.expedition.battle.monsters:  # long enough to use all four
		monster.max_health *= FIGHT_TOUGHER
		monster.health = monster.max_health
		monster.damage = 1  # nor any hero
	var battle: Battle = full.expedition.battle
	var events: Array[SimEvent] = []
	for i: int in FIGHT_WATCH_TICKS:
		full.step()
		events.append_array(full.drain_events())
	var fell: Array[String] = []
	for e: SimEvent in _of_kind(events, SimEvent.Kind.DIED):
		var who: Combatant = battle.combatant(e.source_id)
		fell.append("%d %s" % [e.source_id, who.def_id if who != null else &"?"])
	assert_eq(fell, [] as Array[String], "no one falls")
	_check_own_repeats(events, id)
	if full.expedition.battle != null:
		for monster: Combatant in full.expedition.battle.monsters:
			monster.health = mini(monster.health, 1)
	var ended: bool = false
	for i: int in LIMIT_TICKS_3_MIN:
		full.step()
		if not _of_kind(full.drain_events(), SimEvent.Kind.ENCOUNTER_ENDED).is_empty():
			ended = true
			break
	assert_true(ended, "the fight ends")
	# A Tinker of the party's level, holding what the spender takes with its points, wins the fight
	# the bare party never wins. The bare party is the
	# first four: a Tinker holding no node still knows Gadget Lob, and wins it now and then.
	var bare: int = _path_wins(&"")
	assert_eq(bare, 0, "the bare party never beats the %s in 90 s" % PATH_FIGHT)
	var wins: int = _path_wins(TINKER, TINKER)
	var spent: int = AbilityTree.points_at(PATH_PARTY_LEVEL)
	gut.p("a Tinker with %d nodes: %d of %d" % [spent, wins, PATH_SEEDS])
	assert_gte(wins, 3, "a Tinker with %d nodes wins it %d times of %d" % [spent, wins, PATH_SEEDS])
	# A full tree starves no ability: in 30 minutes of play each of the four is used enough.
	var played: Simulation = _full_party(TINKER)
	var taken: Dictionary[String, int] = {}
	for ability_id: StringName in FOUR:
		taken["%d %s" % [id, ability_id]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = PLAYED_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(played, ticks, -1, taken, uses)
	gut.p("every node, %d minutes: %s" % [PLAYED_MINUTES, _uses_text(taken, uses)])
	var unseen: PackedStringArray = _unseen_of("every node", ticks, taken, uses, [])
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
	# A save holding a Tinker with old talents is refused, and the game starts new.
	var data: Dictionary = _tinker_game(10).to_save()
	var saved: Dictionary = data["heroes"][MAGE_PLACE]
	saved["talents"] = ["gun_turret", "bomb"]
	var parsed: Dictionary = _through_json(data)
	assert_ne(Simulation.save_problems(parsed), PackedStringArray(), "refused")
	assert_null(Simulation.from_save(parsed), "it does not load")
	assert_true(SaveStore.new(_save_path).write(parsed), "written")
	var main: Main = make_main()
	main.save_store = SaveStore.new(_save_path)
	_laid_out(main, ROOM_SMALL)
	var heroes: Array[StringName] = []
	for hero: Hero in main.simulation.party.roster():
		heroes.append(hero.class_id)
	assert_eq(heroes, Party.STARTING_CLASSES, "a new game: the four")
	assert_eq(main.simulation.party.heroes[0].level, 1, "at level 1")


## Each ability lands in [param events] of a fight, and each repeated ability's own effect (its
## first, which no augment adds) lands its every repeat for each laying of it that had time to:
## an augment's landings are not counted. A landing on a target that has fallen is not told, so
## this holds only while each target outlives its repeats: the fight's monsters are made tougher.
func _check_own_repeats(events: Array[SimEvent], id: int) -> void:
	var end: int = events[events.size() - 1].tick if not events.is_empty() else 0
	var landed: Dictionary[StringName, int] = {}
	var own: Dictionary[StringName, int] = {}
	var due: Dictionary[StringName, int] = {}
	for e: SimEvent in events:
		if e.source_id != id or e.target_id != 0:
			continue
		if e.kind == SimEvent.Kind.EFFECT_LANDED:
			own[e.ability_id] = own.get(e.ability_id, 0) + 1
		elif e.kind == SimEvent.Kind.EFFECT_LAID and e.tick + e.amount < end:
			due[e.ability_id] = due.get(e.ability_id, 0) + REPEATED.get(e.ability_id, 1)
	for e: SimEvent in _of_kind(events, SimEvent.Kind.EFFECT_LANDED, id):
		landed[e.ability_id] = landed.get(e.ability_id, 0) + 1
	for ability_id: StringName in FOUR:
		var count: int = landed.get(ability_id, 0)
		assert_gt(count, 0, "%s lands later" % ability_id)
	for ability_id: StringName in REPEATED:
		var wanted: int = due.get(ability_id, 0)
		var count: int = own.get(ability_id, 0)
		var least: int = REPEATED[ability_id]
		assert_gte(wanted, least, "%s: a whole laying" % ability_id)
		assert_gte(
			count, wanted, "%s: its own effect landed %d of %d" % [ability_id, count, wanted]
		)


# --- R5 ------------------------------------------------------------------------


func test_r5_each_ability_is_seen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var kinds: Dictionary[StringName, bool] = {}
	for id: StringName in FOUR:
		assert_true(SpellEffects.KINDS.has(id), "%s has a visual" % id)
		kinds[SpellEffects.KINDS.get(id, &"")] = true
		var ability: AbilityDef = Content.ability(id)
		assert_has(AbilityDef.MOVES, ability.move if ability != null else &"", "%s acts" % id)
	assert_eq(kinds.size(), 4, "a kind of its own each")
	if Content.ability(FOUR[0]) == null:
		return
	var main: Main = _tinker_main(_full_party(TINKER))
	var sim: Simulation = main.simulation
	var tinker_id: int = sim.party.heroes[MAGE_PLACE].id
	var fighting: Callable = func() -> bool:
		var fight: Battle = sim.expedition.battle
		return fight != null and fight.monsters.size() >= 2
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight of two or more")
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return
	for monster: Combatant in battle.monsters:
		monster.max_health *= TOUGHER
		monster.health = monster.max_health
		monster.damage = 1
	# Only the Tinker acts, so every ring that shows is one its abilities started.
	for c: Combatant in battle.heroes + battle.monsters:
		if c.id != tinker_id:
			c.abilities.clear()
			c.pending_action = null
	_frame(main, 0)
	_frame(main, 0)
	var sprite: CharacterSprite = main.world.character(tinker_id)
	var fighter: Combatant = battle.combatant(tinker_id)
	var drawer: ClassDrawer = main.world.class_drawers.drawer(TINKER)
	var rings: int = 0
	for id: StringName in FOUR:
		var seen: Dictionary[String, bool] = {
			"visual": false, "move": false, "later": false, "used": false, "landed": false
		}
		for other: StringName in FOUR:
			fighter.action_ready_tick[other] = battle.tick + (0 if other == id else 100_000)
		var drawn: int = drawer.drawn(id)
		var watch: Callable = func(event: SimEvent) -> void:
			if event.source_id != tinker_id or event.ability_id != id:
				return
			if event.kind == SimEvent.Kind.ABILITY_USED:
				seen["used"] = true
			seen["landed"] = seen["landed"] or event.kind == SimEvent.Kind.EFFECT_LANDED
		main.world.sim_event.connect(watch)
		for i: int in WATCH_TICKS:
			var acts: int = drawer.drawn(id)
			var flying: int = drawer.sparks()
			seen["landed"] = false
			_frame(main, 1)
			# A landing of this ability's drawn in the drawer: an act begun, or sparks thrown.
			if seen["landed"] and (drawer.drawn(id) > acts or drawer.sparks() > flying):
				seen["later"] = true
			for f: int in FRAMES_PER_TICK - 1:
				rings += _rings(main)
				if sprite.moves.playing() == Content.ability(id).move:
					seen["move"] = true
				_frame(main, 0)
		seen["visual"] = drawer.drawn(id) > drawn
		main.world.sim_event.disconnect(watch)
		assert_true(seen["used"], "%s was used" % id)
		assert_true(seen["visual"], "%s: the Tinker's drawer drew it" % id)
		assert_true(seen["move"], "%s: the Tinker acted %s" % [id, Content.ability(id).move])
		assert_true(seen["later"], "%s: its later landings drawn" % id)
	assert_eq(rings, 0, "no ring but spec 128's later landings: its bursts are squares")
	# Patch Up mends the Tinker's own side: its landings throw no sparks; the weld's do.
	var mend: int = -1
	for ability: AbilityDef in fighter.abilities:
		for i: int in ability.effects.size() if ability.id == &"arc_welder" else 0:
			mend = i if ability.effects[i].lands == L.ALLIES else mend
	assert_gt(mend, 0, "Patch Up is one of Arc Welder's effects")
	var foe: Combatant = battle.monsters[0]
	var welding := SimEvent.new(SimEvent.Kind.ABILITY_USED, sim.tick, tinker_id, foe.id)
	welding.ability_id = &"arc_welder"
	main.world.sim_event.emit(welding)
	_frame(main, 0)
	var sparks: int = drawer.sparks()
	_tell_landing(main, tinker_id, mend, fighter.x, tinker_id)
	assert_eq(drawer.sparks(), sparks, "Patch Up's landing: no sparks")
	_tell_landing(main, tinker_id, 0, foe.x, foe.id)
	assert_gt(drawer.sparks(), sparks, "the weld's own landing sparks")


## Tells Arc Welder's landing of effect [param index] at [param x] from [param tinker_id], as it
## reaches fighter [param reached], and shows a frame.
func _tell_landing(main: Main, tinker_id: int, index: int, x: float, reached: int) -> void:
	var sim: Simulation = main.simulation
	main.world.sim_event.emit(_effect_landed(sim, tinker_id, &"arc_welder", index, x))
	var reach := SimEvent.new(SimEvent.Kind.HEALED, sim.tick, tinker_id, reached)
	reach.ability_id = &"arc_welder"
	reach.amount = 1
	main.world.sim_event.emit(reach)
	_frame(main, 0)


func test_r5_a_node_taken_mid_fight_changes_no_landing() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _tinker_main(_full_party(TINKER))
	var tinker_id: int = main.simulation.party.heroes[MAGE_PLACE].id
	var began: Array[StringName] = [&"arc_welder", &"arc_welder.slag", &"arc_welder.patch_up"]
	var more: Array[StringName] = began + ([&"arc_welder.long_arc"] as Array[StringName])
	var welder: AbilityDef = Content.ability(&"arc_welder")
	# Patch Up's place as the fight began; Slag's once Long Arc is taken before it.
	var index: int = welder.effects.size() + welder.augments[1].adds.size()
	var sim: Simulation = main.simulation
	sim.party.hero(tinker_id).set_talents(began)
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	if sim.expedition.battle == null:
		return
	main.world.sync(0.0)  # the fight's start is heard, in a catch-up
	main.world.sync(0.0)  # and the world is caught up, so a landing told now is drawn
	var x: float = sim.expedition.battle.monsters[0].x
	sim.party.hero(tinker_id).set_talents(more)
	var drawer: ClassDrawer = main.world.class_drawers.drawer(TINKER)
	var patches: int = drawer.drawn(&"arc_welder")
	_tell_landing(main, tinker_id, index, x, tinker_id)
	assert_eq(drawer.drawn(&"arc_welder"), patches + 1, "as the fight began, Patch Up's squares")
	main.world.sim_event.emit(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, sim.tick, -1, -1))
	patches = drawer.drawn(&"arc_welder")
	_tell_landing(main, tinker_id, index, x, tinker_id)
	assert_eq(drawer.drawn(&"arc_welder"), patches, "in a fight begun with more, Slag's: none")


func test_r5_a_last_landing_still_draws() -> void:
	_frame_parts = [&"effects", &"hud"]
	if Content.ability(&"sentry") == null:
		assert_not_null(Content.ability(&"sentry"), "Sentry is an ability")
		return
	var main: Main = _tinker_main(_full_party(TINKER))
	var sim: Simulation = main.simulation
	var tinker_id: int = sim.party.heroes[MAGE_PLACE].id
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return
	var fighter: Combatant = battle.combatant(tinker_id)
	# One monster left, too tough to fall until a sentry's shot is due; only the Tinker acts, and
	# only with Sentry.
	var last: Combatant = battle.monsters[0]
	for monster: Combatant in battle.monsters:
		if monster != last:
			battle.deal(fighter, monster, monster.health, false, Battle.Via.ACTION)
	last.max_health *= TOUGHER
	last.health = last.max_health
	last.damage = 1
	for c: Combatant in battle.heroes:
		if c.id != tinker_id:
			c.abilities.clear()
			c.pending_action = null
	for id: StringName in FOUR:
		fighter.action_ready_tick[id] = battle.tick + (0 if id == &"sentry" else 100_000)
	var drawer: ClassDrawer = main.world.class_drawers.drawer(TINKER)
	var drawn: bool = false
	for i: int in WATCH_TICKS * 4:
		var due: bool = false
		for echo: BattleEchoes.Echo in battle.echoes:
			due = due or (echo.ability.id == &"sentry" and echo.due == battle.tick + 1)
		if due:
			last.health = 1  # the shot due next tick ends the fight
		var before: int = drawer.sparks()
		_frame(main, 1)
		if due:
			assert_null(sim.expedition.battle, "the shot ended the fight")
			drawn = drawer.sparks() > before  # the shot's casing
			break
	assert_true(drawn, "the shot that ended the fight was drawn")


# --- R6 ------------------------------------------------------------------------


func test_r6_four_pictures() -> void:
	assert_has(UiIcon.SHEETS, PICTURES, "its own sheet")
	var after: int = UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_bard.png") + 1
	assert_eq(UiIcon.SHEETS.find(PICTURES), after, "after the Bard's, where it stood")
	var sheet: PixelSheet = PixelSheet.load_sheet(PICTURES)
	assert_eq(sheet.part_names, PackedStringArray(FOUR), "four parts, named for the four")
	var t063: T063 = T063.new()
	var ids: Array[StringName] = FOUR.duplicate()
	ids.append(WRENCH)
	# Every other picture in every sheet, by its pixels.
	var mine: Dictionary[String, StringName] = {}
	for sheet_path: String in UiIcon.SHEETS:
		for part: String in PixelSheet.load_sheet(sheet_path).part_names:
			if not ids.has(StringName(part)):
				var other: Image = UiIcon.picture(StringName(part)).get_image()
				mine[Marshalls.raw_to_base64(other.get_data())] = StringName(part)
	for id: StringName in ids:
		assert_true(UiIcon.has_picture(id), "%s has a picture" % id)
		var texture: Texture2D = UiIcon.picture(id)
		if texture == null:
			continue
		assert_eq(Vector2(texture.get_size()), Vector2(16, 16), "%s: 16x16" % id)
		var image: Image = texture.get_image()
		var key: String = Marshalls.raw_to_base64(image.get_data())
		assert_false(mine.has(key), "%s is not %s" % [id, mine.get(key, &"")])
		mine[key] = id
		assert_true(t063._on_palette(image), "%s: in the master palette" % id)
		assert_gt(t063._opaque(image), 40, "%s: a picture, not a speck" % id)
	for i: int in FOUR.size():
		for j: int in range(i + 1, FOUR.size()):
			if not UiIcon.has_picture(FOUR[i]) or not UiIcon.has_picture(FOUR[j]):
				continue
			var a: Image = UiIcon.picture(FOUR[i]).get_image()
			var b: Image = UiIcon.picture(FOUR[j]).get_image()
			var apart: int = t063._differing(a, b)
			assert_gte(apart, T063.GLANCE_PIXELS, "%s and %s differ plainly" % [FOUR[i], FOUR[j]])
	t063.free()
	for id: StringName in OLD_IDS:
		assert_false(UiIcon.has_picture(id), "no picture for %s" % id)
	# The tab's heads.
	var main: Main = _tinker_main(_tinker_game(1))
	var tinker: Hero = main.simulation.party.heroes[MAGE_PLACE]
	var shown: HeroWindow = _open(main, tinker, HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	assert_not_null(shown.abilities, "the abilities tab")
	if shown.abilities == null:
		return
	var heads: Array[AbilityNode] = shown.abilities.heads()
	assert_eq(heads.size(), 4, "four heads")
	for i: int in heads.size():
		assert_eq(heads[i].node_id, FOUR[i], "head %d" % i)
		assert_not_null(heads[i].picture.texture, "%s shows a picture" % FOUR[i])
		assert_eq(heads[i].picture.texture, UiIcon.picture(FOUR[i]), "its own")


# --- R7 ------------------------------------------------------------------------


func test_r7_the_words_say_nodes_not_paths() -> void:
	var main: Main = _tinker_main(_tinker_game(1))
	var sim: Simulation = main.simulation
	var tinker: Hero = sim.party.heroes[MAGE_PLACE]
	var said: Array[String] = []
	raise(tinker, 3)
	_frame(main)
	main.hud.advance(STEP)
	# The goal of a point to spend.
	var goal: String = ""
	for line: String in main.hud.goals.lines():
		if line.contains("Tinker"):
			goal = line
	assert_eq(goal, "Spend the Tinker's talent points", "the goal")
	said.append(goal)
	# The journal's lines for a node taken: an ability, then an augment.
	sim.take_talent(tinker.id, &"sentry")
	sim.take_talent(tinker.id, &"sentry.tracer")
	_frame(main)
	main.hud.advance(STEP)
	var journal: String = "\n".join(main.hud.journal.lines())
	assert_string_contains(journal, "The Tinker learns Sentry")
	assert_string_contains(journal, "The Tinker learns Tracer, for Sentry")
	for line: String in main.hud.journal.lines():
		if line.contains("Tinker"):
			said.append(line)
	# The frame's tip, the window's title, the roster card.
	var tip: String = HeroWindows.frame_tip(tinker)
	assert_eq(tip, HeroFrameView.CLICK_TIP, "the frame tip")
	said.append(tip)
	var shown: HeroWindow = _open(main, tinker, HeroWindow.Page.STATS)
	assert_eq(shown.title, "Tinker", "the window's title")
	said.append(shown.title)
	said.append(shown.class_label.text)
	said.append(HeroAbilitiesTab.title(tinker))
	said.append(RosterCard.tip_text(tinker))
	for line: String in said:
		var lower: String = line.to_lower()
		assert_false(lower.contains("path"), "no path: '%s'" % line)
		assert_false(lower.contains("rank"), "no rank: '%s'" % line)
	# The help's line reads true for every class of four, within its five lines.
	assert_lte(HelpPanel.IDEA.size(), 5, "five lines at most")
	var four: bool = false
	for idea: String in HelpPanel.IDEA:
		var lower: String = idea.to_lower()
		var all: bool = lower.contains("four abilities")
		for word: String in ["augments", "points"]:
			all = all and lower.contains(word)
		four = four or all
		assert_lte(idea.length(), 100, "'%s' within 100 characters" % idea)
	assert_true(four, "four abilities, augments and points")
	# The showcase's moment: the Tinker stands in, every node taken, and the Mage is back after.
	var moment_class: StringName = Showcase.CLASS_MOMENTS.get(&"tinker_actions", &"")
	assert_eq(moment_class, TINKER, "the Tinker's moment")
	var showcase: Showcase = _showcase_through([&"tinker_actions"], TINKER)
	var stood_down: Hero = showcase._moments._classes._stood_down
	assert_eq(showcase.moment(), &"bard_actions", "the Bard's moment next")
	var back: StringName = stood_down.class_id if stood_down != null else &""
	assert_eq(back, &"mage", "the Mage is back, then stands down for the Bard")


## The moment holds the Tinker with every node: read as it begins.
func test_r7_the_moment_holds_every_node() -> void:
	var scene: PackedScene = load(SHOWCASE_SCENE)
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(&"tinker_actions")
	var tinker: Hero = showcase.main.simulation.party.heroes[MAGE_PLACE]
	assert_eq(tinker.class_id, TINKER, "the Tinker stands in for the Mage")
	var every: Array[StringName] = AbilityTree.nodes(Content.hero_class(TINKER))
	assert_eq(tinker.talents(), every, "holding every node")


# --- Recruiting (spec 119) -----------------------------------------------------


func test_recruiting_the_class_as_data() -> void:
	var def: HeroClassDef = Content.hero_class(TINKER)
	assert_not_null(def, "data/heroes/tinker.tres")
	if def == null:
		return
	for field: String in FIELDS:
		var got: Variant = def.get(field)
		var value: Variant = FIELDS[field]
		assert_eq(var_to_str(got), var_to_str(value), "the Tinker's %s" % field)
	assert_eq(def.microskills, [&"lockpicker"] as Array[StringName], "it learns Lockpicker")
	assert_eq(def.microskill_levels, [3] as Array[int], "at level 3")
	assert_eq(def.look(), &"tinker", "drawn as itself")
	assert_eq(def.validate(), PackedStringArray(), "it validates")
	assert_eq(def.max_health + 13 * def.health_per_level, 141, "141 health at level 14")
	assert_eq(def.damage + 13 * def.damage_per_level, 32, "32 damage at level 14")
	assert_false(Party.STARTING_CLASSES.has(TINKER), "not a starting class")
	var party := Party.new()
	var classes: Array[StringName] = []
	for hero: Hero in party.roster():
		classes.append(hero.class_id)
	assert_eq(classes, Party.STARTING_CLASSES, "a new game is the four")
	assert_eq(party.artifacts, [] as Array[StringName], "with no artifact found")
	var broken: HeroClassDef = def.duplicate() as HeroClassDef
	broken.artifact_chance = 0.0
	assert_string_contains("\n".join(broken.validate()), "artifact_chance")
	var wrench: StringName = def.artifact_picture
	assert_eq(wrench, WRENCH, "the Wrench's picture is its own")


## The main scene with the Tinker recruited and gone down in the Mage's place at camp, the tally
## window open.
func _tinker_down() -> Main:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	main.ui.windows.open_window(TallyWindow.ID)
	sim.party.gold = RICH
	sim.party.set_resource(&"old_bones", 50)
	ArtifactFinds._find(sim.expedition, TINKER, 1)
	_frame(main)
	sim.roster.recruit(TINKER)
	_frame(main)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_frame(main)
	sim.roster.swap(TINKER_ID, MAGE_ID)
	_frame(main)
	main.hud.advance(STEP)
	return main


func test_recruiting_on_screen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _tinker_down()
	var sim: Simulation = main.simulation
	var tinker: Hero = sim.party.hero(TINKER_ID)
	assert_not_null(tinker, "the Tinker is recruited")
	if tinker == null:
		return
	assert_eq(tinker.class_id, TINKER, "a Tinker")
	assert_eq(sim.party.heroes[MAGE_PLACE], tinker, "in the Mage's place")
	# Drawn as itself, from its own sheet, under its own name.
	var sprite: CharacterSprite = main.world.character(TINKER_ID)
	assert_not_null(sprite, "a sprite")
	if sprite != null:
		assert_eq(sprite._sheet, PixelSheet.load_sheet(TINKER_SHEET), "its own sheet")
	var frame: HeroFrameView = _frame_of(main, tinker)
	assert_eq(frame.icon.texture, HeroPortrait.of(&"tinker"), "its own picture on its frame")
	assert_eq(frame.name_label.text, "Tinker", "under its own name")
	var shown: HeroWindow = _open(main, tinker, HeroWindow.Page.STATS)
	assert_eq(shown.portrait.texture, HeroPortrait.of(&"tinker"), "and in its window")
	assert_eq(shown.title, "Tinker", "its window's title")
	# The tally: its bar orange over brick, its picture its own.
	var tally: TallyWindow = main.hud.tally
	main.hud.advance(STEP)
	var bar: Array = TallyWindow.CLASS_BARS.get(TINKER, [])
	assert_eq(bar, [&"orange", &"brick"], "its bar's colours")
	var line: int = -1
	var rows: Array[String] = tally.rows()
	for i: int in tally.hero_lines.size():
		if rows[1 + i].begins_with("Tinker "):
			line = i
	assert_gte(line, 0, "the Tinker has a row: %s" % [rows])
	if line >= 0:
		assert_eq(tally.bars[line].fill, &"orange", "its bar in the tally")
		assert_eq(tally.bars[line].shade, &"brick", "over brick")
		assert_eq(tally.portraits[line].texture, HeroPortrait.of(&"tinker"), "its own picture")
	_check_tinker_specimen()


## The picture sheet shows the Tinker's group after the Bard's, wholly on the sheet.
func _check_tinker_specimen() -> void:
	var scene: PackedScene = load("res://game/ui/picture_specimen.tscn")
	var specimen: PictureSpecimen = scene.instantiate()
	add_child_autofree(specimen)
	specimen.ui.set_room_for_test(ROOM_LARGE)
	specimen.lay_out()
	var groups: Array[String] = specimen.group_names()
	assert_eq(groups.find("Tinker"), groups.find("Bard") + 1, "after the Bard: %s" % [groups])
	var room := Rect2(Vector2.ZERO, Vector2(ROOM_LARGE))
	for id: StringName in FOUR:
		var icons: Array[UiIcon] = specimen.icons_of(id)
		assert_eq(icons.size(), 4, "%s: four states" % id)
		for icon: UiIcon in icons:
			assert_true(room.encloses(icon.get_global_rect()), "%s: wholly on the sheet" % id)


func test_recruiting_the_wiki() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI)
	assert_true(page.contains("<h3>Tinker</h3>"), "the wiki has the Tinker among its classes")
	var wrench: bool = page.contains("Tinker&rsquo;s Wrench") or page.contains("Tinker's Wrench")
	assert_true(wrench, "the wiki names the Wrench")
	assert_true(page.contains("800 gold and 30 Old bones"), "and its price")
