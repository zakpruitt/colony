extends "res://tests/acceptance/hero_windows_test_base.gd"
## Acceptance tests for specs/137-the-witch-doctor-moves-over/spec.md, one per requirement (R8 is
## Zak's reading of the wiki). The recruiting checks of spec 120 that are about neither paths,
## abilities nor totems stand at the end, as they were.

const WITCH_DOCTOR: StringName = &"witch_doctor"
const FOUR: Array[StringName] = [&"hex_swarm", &"pinprick", &"soul_siphon", &"big_juju"]
## The Witch Doctor's old nodes; the five totems' summons have their abilities' ids.
const OLD_IDS: Array[StringName] = [
	&"hex",
	&"spreading_curse",
	&"evil_eye",
	&"voodoo_doll",
	&"doom",
	&"healing_totem",
	&"hex_totem",
	&"ward_totem",
	&"war_totem",
	&"great_totem",
	&"chilling_spirit",
	&"drain_life",
	&"restless_dead",
	&"soul_harvest",
	&"spirit_storm",
]

const L := AbilityEffect.Lands
const S := AbilityEffect.Status
const D := AbilityEffect.Does
## The longest name a node's line shows without breaking it (spec 127's made-up names).
const NAME_CHARS: int = 16
## The most lines a description takes on its card.
const CARD_LINES: int = 2

## "The class, as data" of spec 120: each field and its value, its role and damage as spec 137
## gives them.
const FIELDS: Dictionary = {
	"display_name": "Witch Doctor",
	"role": HeroClassDef.Role.RANGED,
	"max_health": 60,
	"health_per_level": 9,
	"damage": 5,
	"damage_per_level": 1,
	"attack_interval": 1.2,
	"windup": 0.4,
	"attack_range": 6.0,
	"move_speed": 2.5,
	"crit_chance": 0.05,
	"armor": 1,
	"heal_power": 16,
	"artifact_name": "Witch Doctor's Mask",
	"artifact_picture": MASK,
	"artifact_chance": 0.02,
	"recruit_gold": 1200,
	"recruit_resource": &"embers",
	"recruit_resource_count": 25,
	"looks_like": &"",
}
## The Mask's picture, in the artifacts' sheet.
const MASK: StringName = &"witch_doctors_mask"
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")
const WITCH_DOCTOR_SHEET: String = CharacterSprite.HEROES_DIR + "/witch_doctor.png"
const PICTURES: String = "res://assets/sprites/ui/pictures_witch_doctor.png"
## The Cleric's id, and the id the recruited Witch Doctor is given (one past the four).
const CLERIC_ID: int = 4
const DOCTOR_ID: int = 5
const SETTLE_FRAMES: int = 40
const FRAMES_PER_TICK: int = 6
## How many times its health each monster of R5's fight has, and the ticks each ability is
## watched for after it is made ready.
const TOUGHER: int = 200
const WATCH_TICKS: int = 60
## How many times its health each monster of R4's fight has: so many that none falls (cutting off
## a repeat aimed at it) before the fight's 90-second limit ends it.
const FIGHT_TOUGHER: int = 1000
## The play R4 watches the Witch Doctor with every node for, as spec 120 watched its full tree.
const PLAYED_MINUTES: int = 30
## The kind of the particles that show Soul Siphon's healing on the party.
const MEND_KIND: StringName = &"siphon_mend"
## Pixels from a fighter's place a drawing on it may stand.
const ON_FIGHTER: float = 8.0
## How long R4's level-1 fight is watched for a heal, in ticks.
const HEAL_TICKS: int = 300

# --- Helpers -------------------------------------------------------------------


## A simulation of seed 1 with a Witch Doctor of level [param level] in the Cleric's place, its
## artifact found.
func _doctor_game(level: int) -> Simulation:
	var sim := Simulation.new(1)
	raise(stand_in(sim.party, WITCH_DOCTOR, CLERIC_PLACE), level)
	sim.party.artifacts.assign([WITCH_DOCTOR])
	return sim


## The main scene playing [param sim] in [param room], a few frames on.
func _doctor_main(sim: Simulation, room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main_of(sim, room)
	for i: int in 5:
		_frame(main)
	return main


## A row of an ability's table of effects: a heal of [param multiplier] of the healing power
## landing [param lands], with its delay, repeats and the seconds between them.
static func _heal_row(
	lands: AbilityEffect.Lands,
	multiplier: float,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	var row: Dictionary = _damage_row(lands, multiplier, 0.0, delay, repeats, every)
	row["does"] = AbilityEffect.Does.HEAL
	return row


## The first table, a row an ability: its aim, cooldown, wind-up and its effects.
static func _ability_table() -> Dictionary:
	return {
		&"hex_swarm":
		[
			AbilityDef.Aim.NEAREST_ENEMY,
			7.0,
			0.6,
			[_damage_row(L.TARGET, 2.0), _status_row(L.TARGET, S.BLEEDING, 4.0, 0.2)]
		],
		&"pinprick":
		[
			AbilityDef.Aim.WEAKEST_ENEMY,
			8.0,
			0.4,
			[_damage_row(L.TARGET, 1.0, 0.0, 0.3, 2, 0.5), _damage_row(L.TARGET, 2.5, 0.0, 1.3)]
		],
		&"soul_siphon":
		[
			AbilityDef.Aim.WEAKEST_ENEMY,
			9.0,
			0.5,
			[_damage_row(L.TARGET, 1.0, 0.0, 0.3, 3, 0.3), _heal_row(L.ALLIES, 0.2, 0.3, 3, 0.3)]
		],
		&"big_juju":
		[AbilityDef.Aim.NEAREST_ENEMY, 12.0, 0.8, [_damage_row(L.AROUND_TARGET, 4.0, 1.5, 0.8)]],
	}


## The second table: each ability's augments in order, each its id, the augment it needs, the
## tiles it widens by and the effects it adds.
static func _augment_table() -> Dictionary:
	return {
		&"hex_swarm":
		[
			[&"lingering_hex", &"", 0.0, [_status_row(L.TARGET, S.BLEEDING, 4.0, 0.2, 0.0, 4.0)]],
			[
				&"spreading_swarm",
				&"",
				0.0,
				[_status_row(L.AROUND_TARGET, S.BLEEDING, 4.0, 0.15, 1.5)]
			],
			[&"wither", &"", 0.0, [_status_row(L.TARGET, S.WEAKENED, 5.0, 0.75)]],
			[
				&"second_swarm",
				&"lingering_hex",
				0.0,
				[_status_row(L.NEAREST_ENEMY, S.BLEEDING, 4.0, 0.2, 0.0, 1.0)]
			],
			[
				&"plague",
				&"spreading_swarm",
				0.0,
				[_status_row(L.AROUND_TARGET, S.SLOWED, 4.0, 1.4, 2.0)]
			],
		],
		&"pinprick":
		[
			[&"fourth_pin", &"", 0.0, [_damage_row(L.TARGET, 3.0, 0.0, 1.8)]],
			[&"nerve", &"", 0.0, [_status_row(L.TARGET, S.STUNNED, 1.0, 0.0, 0.0, 1.3)]],
			[&"voodoo_mark", &"", 0.0, [_status_row(L.TARGET, S.MARKED, 5.0, 1.25)]],
			[&"needle_storm", &"fourth_pin", 0.0, [_damage_row(L.TARGET, 1.0, 0.0, 2.0, 4, 0.2)]],
			[&"shared_pain", &"voodoo_mark", 0.0, [_damage_row(L.AROUND_TARGET, 1.5, 1.5, 1.3)]],
		],
		&"soul_siphon":
		[
			[&"deep_draw", &"", 0.0, [_damage_row(L.TARGET, 1.0, 0.0, 1.2, 3, 0.3)]],
			[&"shared_soul", &"", 0.0, [_heal_row(L.ALLIES, 0.6, 1.2)]],
			[&"drain_strength", &"", 0.0, [_status_row(L.TARGET, S.WEAKENED, 4.0, 0.75)]],
			[
				&"soul_feast",
				&"shared_soul",
				0.0,
				[_status_row(L.ALLIES, S.MENDING, 4.0, 0.15, 0.0, 1.2)]
			],
			[&"hollow", &"drain_strength", 0.0, [_status_row(L.TARGET, S.SLOWED, 4.0, 1.4)]],
		],
		&"big_juju":
		[
			[
				&"jawbreaker",
				&"",
				0.0,
				[_status_row(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 1.5, 0.8)]
			],
			[&"bigger_juju", &"", 1.0, []],
			[&"dread", &"", 0.0, [_status_row(L.ENEMIES, S.WEAKENED, 4.0, 0.8, 0.0, 0.8)]],
			[&"aftershock", &"bigger_juju", 0.0, [_damage_row(L.GROUND, 1.5, 2.0, 1.6)]],
			[
				&"skulls_favour",
				&"dread",
				0.0,
				[_status_row(L.ALLIES, S.MIGHTY, 4.0, 1.2, 0.0, 0.8)]
			],
		],
	}


# --- R1 ------------------------------------------------------------------------


func test_r1_the_four_abilities_and_their_augments() -> void:
	var def: HeroClassDef = Content.hero_class(WITCH_DOCTOR)
	assert_eq(def.abilities, FOUR, "the Witch Doctor lists the four, in order")
	assert_eq(def.validate(), PackedStringArray(), "the class validates")
	# Its role and its other numbers, as they were.
	for field: String in FIELDS:
		var got: Variant = def.get(field)
		var value: Variant = FIELDS[field]
		assert_eq(var_to_str(got), var_to_str(value), "the Witch Doctor's %s" % field)
	var abilities: Dictionary = _ability_table()
	var all_augments: Dictionary = _augment_table()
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
	# What a widening does, read through the rules: the skull's reach grows by a tile.
	var juju: AbilityDef = Content.ability(&"big_juju")
	if juju != null:
		var wide: AbilityDef = juju.augmented([&"bigger_juju"])
		assert_almost_eq(wide.effects[0].radius, 2.5, 0.001, "Bigger Juju: radius 1.5 + 1.0")
	var problems: PackedStringArray = []
	for id: StringName in Content.ability_ids():
		problems.append_array(Content.ability(id).validate())
	assert_eq(problems, PackedStringArray(), "the data check passes")


# --- R2 ------------------------------------------------------------------------


func test_r2_every_node_has_its_words() -> void:
	var nodes: Array[StringName] = [FOUR[0]]
	nodes.append_array(AbilityTree.nodes(Content.hero_class(WITCH_DOCTOR)))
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


func test_r3_the_old_witch_doctor_is_gone() -> void:
	for id: StringName in OLD_IDS:
		assert_null(Content.ability(id), "%s is no ability" % id)
	assert_null(Content.talent_tree(WITCH_DOCTOR), "the Witch Doctor has no talent tree")
	assert_false(path_class_ids().has(WITCH_DOCTOR), "nor paths")
	assert_true(tree_class_ids().has(WITCH_DOCTOR), "it has four abilities")
	assert_false(PathColours.COLOURS.has(WITCH_DOCTOR), "nor path colours")
	# No ability in the data summons anything.
	var summoning: Array[String] = []
	for id: StringName in Content.ability_ids():
		var ability: AbilityDef = Content.ability(id)
		var effects: Array[AbilityEffect] = ability.effects.duplicate()
		for augment: AugmentDef in ability.augments:
			effects.append_array(augment.adds)
		for effect: AbilityEffect in effects:
			if effect.does == AbilityEffect.Does.SUMMON:
				summoning.append(String(id))
	assert_eq(summoning, [] as Array[String], "no ability summons: %s" % [summoning])
	# No file of the game names one of them. Hex is a word too (a colour's code, "<hex>" in a
	# line's layout): it counts only in quotes, as an id is written.
	var named: Array[String] = []
	var files: Dictionary[String, String] = {}
	for folder: String in ["res://sim", "res://game", "res://tools", "res://data"]:
		_texts_in(folder, files)
	var words: PackedStringArray = []
	for id: StringName in OLD_IDS:
		if id != &"hex":
			words.append(id)
	var pattern := RegEx.create_from_string("\\b(%s)\\b|(?<=[\"'])hex(?=[\"'])" % "|".join(words))
	for path: String in files:
		var found: RegExMatch = pattern.search(files[path])
		if found != null:
			named.append("%s names %s" % [path, found.get_string()])
	assert_eq(named, [] as Array[String], "\n".join(named))


# --- R4 ------------------------------------------------------------------------


func test_r4_a_witch_doctor_plays() -> void:
	var sim: Simulation = _doctor_game(1)
	var doctor: Hero = sim.party.heroes[CLERIC_PLACE]
	var loadout: Array[StringName] = []
	for ability: AbilityDef in doctor.combatant().abilities:
		loadout.append(ability.id)
	assert_eq(loadout, [&"hex_swarm"] as Array[StringName], "level 1: Hex Swarm")
	_check_strikes_heal_no_one(_doctor_game(1))
	# The spender at level 24.
	raise(doctor, 24)
	assert_eq(doctor.talent_points(), 23, "level 24: 23 points")
	TalentSpender.spend(sim)
	sim.step()
	assert_eq(doctor.talents().size(), 23, "23 nodes")
	assert_eq(doctor.talent_points(), 0, "and no point")
	# A fight with all 23 ends, with landings from each ability and each repeat of its own.
	var full: Simulation = _full_party(WITCH_DOCTOR, CLERIC_PLACE)
	var id: int = full.party.heroes[CLERIC_PLACE].id
	assert_eq(full.party.heroes[CLERIC_PLACE].talents().size(), 23, "holding all 23")
	var fighting: Callable = func() -> bool: return full.expedition.battle != null
	assert_true(step_until(full, fighting, LIMIT_TICKS_3_MIN), "a fight")
	if full.expedition.battle == null:
		return
	# Long enough to use all four, and no ally hurt enough to be healed first.
	for monster: Combatant in full.expedition.battle.monsters:
		monster.max_health *= FIGHT_TOUGHER
		monster.health = monster.max_health
		monster.damage = 1
	var events: Array[SimEvent] = []
	var ended: bool = false
	for i: int in LIMIT_TICKS_3_MIN:
		full.step()
		var drained: Array[SimEvent] = full.drain_events()
		events.append_array(drained)
		if not _of_kind(drained, SimEvent.Kind.ENCOUNTER_ENDED).is_empty():
			ended = true
			break
	assert_true(ended, "the fight ends")
	var repeating: String = "Pinprick, Needle Storm, Soul Siphon's draws and mending, Deep Draw"
	_check_repeats(events, full.party.heroes[CLERIC_PLACE], FOUR, 5, repeating)
	# A Witch Doctor of the party's level in the Cleric's place, holding what the spender takes
	# with its points, wins the fight the party with the Cleric never wins.
	var bare: int = _path_wins(&"", -1)
	assert_eq(bare, 0, "the party without a Witch Doctor never beats the %s in 90 s" % PATH_FIGHT)
	var spent: int = AbilityTree.points_at(PATH_PARTY_LEVEL)
	assert_eq(spent, 13, "level 14 pays 13 nodes")
	var at_14: Simulation = _doctor_game(PATH_PARTY_LEVEL)
	var fourteen: Hero = at_14.party.heroes[CLERIC_PLACE]
	TalentSpender.spend(at_14)
	at_14.step()
	assert_eq(fourteen.talents(), _spent_nodes(fourteen), "the fight's build is the spender's")
	assert_eq(fourteen.talents().size(), 13, "13 nodes")
	var wins: int = _path_wins(WITCH_DOCTOR, 0, WITCH_DOCTOR, CLERIC_PLACE)
	gut.p("a Witch Doctor with %d nodes: %d of %d" % [spent, wins, PATH_SEEDS])
	assert_gte(wins, 3, "a Witch Doctor with %d nodes wins %d of %d" % [spent, wins, PATH_SEEDS])
	# A full tree starves no ability: in 30 minutes of play each of the four is used enough.
	var played: Simulation = _full_party(WITCH_DOCTOR, CLERIC_PLACE)
	var taken: Dictionary[String, int] = {}
	for ability_id: StringName in FOUR:
		taken["%d %s" % [id, ability_id]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = PLAYED_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(played, ticks, -1, taken, uses)
	gut.p("every node, %d minutes: %s" % [PLAYED_MINUTES, _uses_text(taken, uses)])
	var unseen: PackedStringArray = _unseen_of("every node", ticks, taken, uses, [])
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
	# A save holding a Witch Doctor with old talents is refused, and the game starts new.
	var data: Dictionary = _doctor_game(10).to_save()
	var saved: Dictionary = data["heroes"][CLERIC_PLACE]
	saved["talents"] = ["healing_totem", "hex"]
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


## At level 1, in [param sim]'s first fight, with an ally hurt below the old healing line, the
## Witch Doctor's strikes land on the enemy and it heals no one.
func _check_strikes_heal_no_one(sim: Simulation) -> void:
	var doctor_id: int = sim.party.heroes[CLERIC_PLACE].id
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_3_MIN), "a fight at level 1")
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return
	var hurt: Combatant = battle.combatant(sim.party.heroes[0].id)
	hurt.health = maxi(1, hurt.max_health * 3 / 10)
	var healed: int = 0
	var struck: int = 0
	for i: int in HEAL_TICKS:
		sim.step()
		var events: Array[SimEvent] = sim.drain_events()
		healed += _of_kind(events, SimEvent.Kind.HEALED, doctor_id).size()
		for e: SimEvent in _of_kind(events, SimEvent.Kind.HIT, doctor_id):
			struck += 1 if e.ability_id == &"" and e.target_id >= Expedition.FIRST_MONSTER_ID else 0
		if sim.expedition.battle == null:
			break
	assert_gt(struck, 0, "the Witch Doctor's strikes hurt the enemy")
	assert_eq(healed, 0, "and heal no one, the hurt %s neither" % hurt.def_id)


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
	var main: Main = _doctor_main(_full_party(WITCH_DOCTOR, CLERIC_PLACE))
	var sim: Simulation = main.simulation
	var doctor_id: int = sim.party.heroes[CLERIC_PLACE].id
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
	# Only the Witch Doctor acts, and the Mage, whose spells share the spell budget with its
	# drawing.
	var mage_id: int = sim.party.heroes[MAGE_PLACE].id
	for c: Combatant in battle.heroes + battle.monsters:
		if c.id != doctor_id and c.id != mage_id:
			c.abilities.clear()
			c.pending_action = null
	_frame(main, 0)
	_frame(main, 0)
	var sprite: CharacterSprite = main.world.character(doctor_id)
	var fighter: Combatant = battle.combatant(doctor_id)
	var spells: SpellEffects = main.effects.spell_effects
	for id: StringName in FOUR:
		var seen: Dictionary[String, bool] = {
			"visual": false, "move": false, "later": false, "used": false, "landed": false
		}
		for other: StringName in FOUR:
			fighter.action_ready_tick[other] = battle.tick + (0 if other == id else 100_000)
		var kind: StringName = SpellEffects.KINDS.get(id, &"")
		var heard: Dictionary[String, int] = {"aimed": -1, "drain": 0, "mend": 0}
		var watch: Callable = func(event: SimEvent) -> void:
			if event.source_id != doctor_id or event.ability_id != id:
				return
			if event.kind == SimEvent.Kind.ABILITY_USED:
				seen["used"] = true
				heard["aimed"] = event.target_id
			if event.kind == SimEvent.Kind.EFFECT_LANDED:
				seen["landed"] = true
				heard["drain"] += 1 if event.target_id == 0 else 0
				heard["mend"] += 1 if event.target_id == 1 else 0
		main.world.sim_event.connect(watch)
		var drains_drawn: int = 0
		var mends_drawn: int = 0
		var mended: Dictionary = {}
		for i: int in WATCH_TICKS:
			var before: Array[Node2D] = main.world.fx.nodes(LaterEffects.BUDGET)
			var spell_before: Array[Node2D] = main.world.fx.nodes(&"spell")
			seen["landed"] = false
			heard["drain"] = 0
			heard["mend"] = 0
			_frame(main, 1)
			if seen["landed"] and _new_burst(main, before):  # a burst of this ability's landing
				seen["later"] = true
			if id == &"soul_siphon":
				drains_drawn += _check_siphon_landing(main, heard, spell_before, mended)
				mends_drawn += 1 if heard["mend"] > 0 else 0
			for f: int in FRAMES_PER_TICK - 1:
				if not spells.particles(kind).is_empty():
					seen["visual"] = true
				if sprite.moves.playing() == Content.ability(id).move:
					seen["move"] = true
				for mark: LaterEffects.Mark in main.world.later_effects.shown():
					seen["later"] = seen["later"] or mark.ability_id == id
				_frame(main, 0)
		main.world.sim_event.disconnect(watch)
		assert_true(seen["used"], "%s was used" % id)
		assert_true(seen["visual"], "%s: its %s showed" % [id, kind])
		assert_true(seen["move"], "%s: the Witch Doctor acted %s" % [id, Content.ability(id).move])
		assert_true(seen["later"], "%s: a mark or burst for its later landings" % id)
		if id == &"soul_siphon":
			assert_gt(drains_drawn, 0, "Soul Siphon's draws were heard and drawn")
			assert_gt(mends_drawn, 0, "Soul Siphon's heals were heard and drawn")
			assert_gte(mended.size(), 2, "on the party, not one hero: %s" % [mended.keys()])


## Checks what the tick just heard of Soul Siphon drew: for a draw (its effect 0) a new particle
## of its own on the target it aimed at, for a heal of the party (its effect 1) new particles of
## [constant MEND_KIND], every one on a hero standing in the fight. Puts in [param mended] the
## heroes a heal showed on. Returns 1 if a draw was heard.
func _check_siphon_landing(
	main: Main, heard: Dictionary[String, int], before: Array[Node2D], mended: Dictionary
) -> int:
	var target: CharacterSprite = main.world.character(heard["aimed"])
	var on_target: bool = false
	var mends: int = 0
	for node: Node2D in main.world.fx.nodes(&"spell"):
		var particle: FxParticle = node as FxParticle
		if particle == null or before.has(node):
			continue
		if particle.kind == &"siphon" and target != null:
			on_target = on_target or absf(particle.position.x - target.position.x) <= ON_FIGHTER
		elif particle.kind == MEND_KIND:
			mends += 1
			var on: int = -1
			for hero: Hero in main.simulation.party.heroes:
				var drawn: CharacterSprite = main.world.character(hero.id)
				if drawn != null and absf(particle.position.x - drawn.position.x) <= ON_FIGHTER:
					on = hero.id
			assert_gte(on, 0, "Soul Siphon's healing shows on a hero")
			if on >= 0:
				mended[on] = true
	if heard["drain"] > 0:
		assert_true(on_target, "Soul Siphon's draw shows on its target")
	if heard["mend"] > 0:
		assert_gt(mends, 0, "Soul Siphon's heal shows on the party")
	return 1 if heard["drain"] > 0 else 0


func test_r5_a_last_landing_still_draws() -> void:
	_frame_parts = [&"effects", &"hud"]
	if Content.ability(&"pinprick") == null:
		assert_not_null(Content.ability(&"pinprick"), "Pinprick is an ability")
		return
	var main: Main = _doctor_main(_full_party(WITCH_DOCTOR, CLERIC_PLACE))
	var sim: Simulation = main.simulation
	var doctor_id: int = sim.party.heroes[CLERIC_PLACE].id
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return
	var fighter: Combatant = battle.combatant(doctor_id)
	# One monster left, too tough to fall until a pin is due; only the Witch Doctor acts, and only
	# with Pinprick.
	var last: Combatant = battle.monsters[0]
	for monster: Combatant in battle.monsters:
		if monster != last:
			battle.deal(fighter, monster, monster.health, false, Battle.Via.ACTION)
	last.max_health *= TOUGHER
	last.health = last.max_health
	last.damage = 1
	for c: Combatant in battle.heroes:
		if c.id != doctor_id:
			c.abilities.clear()
			c.pending_action = null
	for id: StringName in FOUR:
		fighter.action_ready_tick[id] = battle.tick + (0 if id == &"pinprick" else 100_000)
	var spells: SpellEffects = main.effects.spell_effects
	var kind: StringName = SpellEffects.KINDS.get(&"pinprick", &"")
	var drawn: bool = false
	var burst: bool = false
	for i: int in WATCH_TICKS * 4:
		var due: bool = false
		for echo: BattleEchoes.Echo in battle.echoes:
			due = due or (echo.ability.id == &"pinprick" and echo.due == battle.tick + 1)
		if due:
			last.health = 1  # the pin due next tick ends the fight
		var before: Array[FxParticle] = spells.particles(kind)
		var later_before: Array[Node2D] = main.world.fx.nodes(LaterEffects.BUDGET)
		_frame(main, 1)
		if due:
			assert_null(sim.expedition.battle, "the pin ended the fight")
			for particle: FxParticle in spells.particles(kind):
				drawn = drawn or not before.has(particle)
			burst = _new_burst(main, later_before)
			break
	assert_true(drawn, "the pin that ended the fight was drawn in the doll")
	assert_true(burst, "and burst as every later landing does")


## A whole laying of Pinprick with Needle Storm, and of Soul Siphon with every node, keeps under
## a third of the spell budget at 1x and at the game's highest speed, even on an enemy 10 tiles
## off, and a Mage casting in the same second still draws.
func test_r5_a_laying_keeps_to_its_share() -> void:
	_frame_parts = [&"effects", &"hud"]
	for speed: int in [1, Main.SPEEDS.max()]:
		var main: Main = _doctor_main(_full_party(WITCH_DOCTOR, CLERIC_PLACE))
		var sim: Simulation = main.simulation
		var doctor_id: int = sim.party.heroes[CLERIC_PLACE].id
		var mage_id: int = sim.party.heroes[MAGE_PLACE].id
		var fighting: Callable = func() -> bool: return sim.expedition.battle != null
		assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
		if sim.expedition.battle == null:
			return
		_frame(main, 0)  # the fight is heard, in a catch-up
		_frame(main, 0)  # and caught up, so what is told now is drawn
		main.set_speed(speed)
		assert_eq(main.world.speed, speed, "at %dx" % speed)
		var doll: Array[StringName] = [&"doll"]
		var most: int = _most_of_a_laying(main, doctor_id, mage_id, &"pinprick", doll)
		assert_gt(most, 0, "Pinprick's doll at %dx" % speed)
		assert_lt(most, FxPool.SPELL / 3, "Needle Storm keeps under a third at %dx" % speed)
		var stream: Array[StringName] = [&"siphon", MEND_KIND]
		most = _most_of_a_laying(main, doctor_id, mage_id, &"soul_siphon", stream)
		assert_gt(most, 0, "Soul Siphon's stream at %dx" % speed)
		assert_lt(most, FxPool.SPELL / 3, "the stream keeps under a third at %dx" % speed)


## A hero fallen in the fight shows no mending from Soul Siphon; a hero standing does.
func test_r5_the_fallen_are_not_mended() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _doctor_main(_full_party(WITCH_DOCTOR, CLERIC_PLACE))
	var sim: Simulation = main.simulation
	var doctor_id: int = sim.party.heroes[CLERIC_PLACE].id
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return
	var front: Combatant = battle.combatant(sim.party.heroes[0].id)
	front.health = 1
	for monster: Combatant in battle.monsters:
		monster.damage = 10000
	var fell: Callable = func() -> bool: return not front.is_alive()
	assert_true(step_until(sim, fell, LIMIT_TICKS_3_MIN), "the front hero falls")
	_frame(main, 0)
	_frame(main, 0)
	var fallen: CharacterSprite = main.world.character(front.id)
	var standing: CharacterSprite = main.world.character(doctor_id)
	assert_true(fallen.is_dead(), "drawn fallen")
	assert_false(standing.is_dead(), "the Witch Doctor stands")
	# Crosses of a landing while the front hero still stood are not this landing's.
	var before: Array[FxParticle] = main.effects.spell_effects.particles(MEND_KIND)
	main.world.sim_event.emit(_effect_landed(sim, doctor_id, &"soul_siphon", 1, 0.0))
	var on_fallen: int = 0
	var on_standing: int = 0
	for particle: FxParticle in main.effects.spell_effects.particles(MEND_KIND):
		if particle in before:
			continue
		# A cross over a standing hero who happens to stand where the fallen lies is that hero's.
		var over_standing: bool = false
		for hero: Hero in sim.party.heroes:
			var sprite: CharacterSprite = main.world.character(hero.id)
			if hero.id != front.id and sprite != null and not sprite.is_dead():
				var off: float = absf(particle.position.x - sprite.position.x)
				over_standing = over_standing or off <= ON_FIGHTER / 2.0
		var on_it: bool = absf(particle.position.x - fallen.position.x) <= ON_FIGHTER / 2.0
		if on_it and not over_standing:
			on_fallen += 1
		if absf(particle.position.x - standing.position.x) <= ON_FIGHTER / 2.0:
			on_standing += 1
	assert_eq(on_fallen, 0, "no cross on the fallen hero")
	assert_gt(on_standing, 0, "a cross on the Witch Doctor")


## A landing draws by the nodes the fight began with: Soul Siphon's third effect is Shared Soul's
## mending when the fight began with it alone, Deep Draw's draw once Deep Draw is held too.
func test_r5_a_landing_keeps_its_fight_s_nodes() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _doctor_main(_full_party(WITCH_DOCTOR, CLERIC_PLACE))
	var doctor_id: int = main.simulation.party.heroes[CLERIC_PLACE].id
	var began: Array[StringName] = [&"soul_siphon", &"soul_siphon.shared_soul"]
	var more: Array[StringName] = [
		&"soul_siphon", &"soul_siphon.deep_draw", &"soul_siphon.shared_soul"
	]
	var kind: StringName = SpellEffects.KINDS.get(&"soul_siphon", &"")
	_check_layout_kept(main, doctor_id, began, more, &"soul_siphon", 2, kind)


# --- R6 ------------------------------------------------------------------------


func test_r6_four_pictures() -> void:
	assert_has(UiIcon.SHEETS, PICTURES, "its own sheet")
	var after: int = UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_tinker.png") + 1
	assert_eq(UiIcon.SHEETS.find(PICTURES), after, "after the Tinker's, where it stood")
	var sheet: PixelSheet = PixelSheet.load_sheet(PICTURES)
	assert_eq(sheet.part_names, PackedStringArray(FOUR), "four parts, named for the four")
	var t063: T063 = T063.new()
	var ids: Array[StringName] = FOUR.duplicate()
	ids.append(MASK)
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
	var def: HeroClassDef = Content.hero_class(WITCH_DOCTOR)
	var mask: StringName = def.artifact_picture if def != null else &""
	assert_eq(mask, MASK, "the Mask's picture is its own")
	# The tab's heads.
	var main: Main = _doctor_main(_doctor_game(1))
	var doctor: Hero = main.simulation.party.heroes[CLERIC_PLACE]
	var shown: HeroWindow = _open(main, doctor, HeroWindow.Page.TALENTS)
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
	var main: Main = _doctor_main(_doctor_game(1))
	var sim: Simulation = main.simulation
	var doctor: Hero = sim.party.heroes[CLERIC_PLACE]
	var said: Array[String] = []
	raise(doctor, 3)
	_frame(main)
	main.hud.advance(STEP)
	# The goal of a point to spend.
	var goal: String = ""
	for line: String in main.hud.goals.lines():
		if line.contains("Witch Doctor"):
			goal = line
	assert_eq(goal, "Spend the Witch Doctor's talent points", "the goal")
	said.append(goal)
	# The journal's lines for a node taken: an ability, then an augment.
	sim.take_talent(doctor.id, &"pinprick")
	sim.take_talent(doctor.id, &"pinprick.nerve")
	_frame(main)
	main.hud.advance(STEP)
	var journal: String = "\n".join(main.hud.journal.lines())
	assert_string_contains(journal, "The Witch Doctor learns Pinprick")
	assert_string_contains(journal, "The Witch Doctor learns Nerve, for Pinprick")
	for line: String in main.hud.journal.lines():
		if line.contains("Witch Doctor"):
			said.append(line)
	# The frame's tip, the window's title, the roster card.
	var tip: String = HeroWindows.frame_tip(doctor)
	assert_eq(tip, HeroFrameView.CLICK_TIP, "the frame tip")
	said.append(tip)
	var shown: HeroWindow = _open(main, doctor, HeroWindow.Page.STATS)
	assert_eq(shown.title, "Witch Doctor", "the window's title")
	said.append(shown.title)
	said.append(shown.class_label.text)
	said.append(HeroTalentsTab.title(doctor))
	said.append(RosterCard.tip_text(doctor))
	for line: String in said:
		var lower: String = line.to_lower()
		assert_false(lower.contains("path"), "no path: '%s'" % line)
		assert_false(lower.contains("rank"), "no rank: '%s'" % line)
	# The help's line reads true for every class of four, naming none, and for the paths left.
	assert_true(tree_class_ids().has(WITCH_DOCTOR), "the Witch Doctor is a class of four")
	_check_help_line()
	# The showcase's moment: the Witch Doctor, a fighter now, stands in for the Mage as every
	# recruited class but a healer does, every node taken, and the Mage is back after.
	var moment_class: StringName = Showcase.CLASS_MOMENTS.get(&"witch_doctor_actions", &"")
	assert_eq(moment_class, WITCH_DOCTOR, "the Witch Doctor's moment")
	var showcase: Showcase = _showcase_through([&"witch_doctor_actions"], WITCH_DOCTOR)
	var stood_down: Hero = showcase._moments._classes._stood_down
	assert_eq(showcase.moment(), &"tinker_actions", "the Tinker's moment next")
	var back: StringName = stood_down.class_id if stood_down != null else &""
	assert_eq(back, &"mage", "the Mage is back, then stands down for the Tinker")
	var cleric: StringName = showcase.main.simulation.party.heroes[CLERIC_PLACE].class_id
	assert_eq(cleric, &"cleric", "the Cleric stays")


## The moment holds the Witch Doctor with every node, the Cleric staying: read as it begins.
func test_r7_the_moment_holds_every_node() -> void:
	var scene: PackedScene = load(SHOWCASE_SCENE)
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(&"witch_doctor_actions")
	var doctor: Hero = showcase.main.simulation.party.heroes[MAGE_PLACE]
	assert_eq(doctor.class_id, WITCH_DOCTOR, "the Witch Doctor stands in for the Mage")
	var every: Array[StringName] = AbilityTree.nodes(Content.hero_class(WITCH_DOCTOR))
	assert_eq(doctor.talents(), every, "holding every node")
	var cleric: StringName = showcase.main.simulation.party.heroes[CLERIC_PLACE].class_id
	assert_eq(cleric, &"cleric", "the Cleric stays")


# --- Recruiting (spec 120) -----------------------------------------------------


func test_recruiting_the_class_as_data() -> void:
	var def: HeroClassDef = Content.hero_class(WITCH_DOCTOR)
	assert_not_null(def, "data/heroes/witch_doctor.tres")
	if def == null:
		return
	for field: String in FIELDS:
		var got: Variant = def.get(field)
		var value: Variant = FIELDS[field]
		assert_eq(var_to_str(got), var_to_str(value), "the Witch Doctor's %s" % field)
	assert_eq(def.microskills, [&"mender"] as Array[StringName], "it learns Mender")
	assert_eq(def.microskill_levels, [4] as Array[int], "at level 4")
	assert_eq(def.look(), &"witch_doctor", "drawn as itself")
	assert_eq(def.validate(), PackedStringArray(), "it validates")
	assert_eq(def.max_health + 13 * def.health_per_level, 177, "177 health at level 14")
	assert_eq(def.damage + 13 * def.damage_per_level, 18, "18 damage at level 14")
	assert_false(Party.STARTING_CLASSES.has(WITCH_DOCTOR), "not a starting class")
	var party := Party.new()
	var classes: Array[StringName] = []
	for hero: Hero in party.roster():
		classes.append(hero.class_id)
	assert_eq(classes, Party.STARTING_CLASSES, "a new game is the four")
	assert_eq(party.artifacts, [] as Array[StringName], "with no artifact found")
	var broken: HeroClassDef = def.duplicate() as HeroClassDef
	broken.artifact_chance = 0.0
	assert_string_contains("\n".join(broken.validate()), "artifact_chance")


## The main scene with the Witch Doctor recruited and gone down in the Cleric's place at camp,
## the tally window open.
func _doctor_down() -> Main:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	main.ui.windows.open_window(TallyWindow.ID)
	sim.party.gold = RICH
	sim.party.set_resource(&"embers", 50)
	ArtifactFinds._find(sim.expedition, WITCH_DOCTOR, 1)
	_frame(main)
	sim.roster.recruit(WITCH_DOCTOR)
	_frame(main)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_frame(main)
	sim.roster.swap(DOCTOR_ID, CLERIC_ID)
	_frame(main)
	main.hud.advance(STEP)
	return main


func test_recruiting_on_screen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _doctor_down()
	var sim: Simulation = main.simulation
	var doctor: Hero = sim.party.hero(DOCTOR_ID)
	assert_not_null(doctor, "the Witch Doctor is recruited")
	if doctor == null:
		return
	assert_eq(doctor.class_id, WITCH_DOCTOR, "a Witch Doctor")
	assert_eq(sim.party.heroes[CLERIC_PLACE], doctor, "in the Cleric's place")
	# Drawn as itself, from its own sheet, under its own name.
	var sprite: CharacterSprite = main.world.character(DOCTOR_ID)
	assert_not_null(sprite, "a sprite")
	if sprite != null:
		assert_eq(sprite._sheet, PixelSheet.load_sheet(WITCH_DOCTOR_SHEET), "its own sheet")
	var frame: HeroFrameView = _frame_of(main, doctor)
	assert_eq(frame.icon.texture, HeroPortrait.of(&"witch_doctor"), "its own picture on its frame")
	assert_eq(frame.name_label.text, "Witch Doctor", "under its own name")
	var shown: HeroWindow = _open(main, doctor, HeroWindow.Page.STATS)
	assert_eq(shown.portrait.texture, HeroPortrait.of(&"witch_doctor"), "and in its window")
	assert_eq(shown.title, "Witch Doctor", "its window's title")
	# The tally: its bar tan over clay, its picture its own.
	var tally: TallyWindow = main.hud.tally
	main.hud.advance(STEP)
	var bar: Array = TallyWindow.CLASS_BARS.get(WITCH_DOCTOR, [])
	assert_eq(bar, [&"tan", &"clay"], "its bar's colours")
	var line: int = -1
	var rows: Array[String] = tally.rows()
	for i: int in tally.hero_lines.size():
		if rows[1 + i].begins_with("Witch Doctor "):
			line = i
	assert_gte(line, 0, "the Witch Doctor has a row: %s" % [rows])
	if line >= 0:
		assert_eq(tally.bars[line].fill, &"tan", "its bar in the tally")
		assert_eq(tally.bars[line].shade, &"clay", "over clay")
		assert_eq(
			tally.portraits[line].texture, HeroPortrait.of(&"witch_doctor"), "its own picture"
		)
	_check_doctor_specimen()


## The picture sheet shows the Witch Doctor's group after the Tinker's, wholly on the sheet.
func _check_doctor_specimen() -> void:
	var scene: PackedScene = load("res://game/ui/picture_specimen.tscn")
	var specimen: PictureSpecimen = scene.instantiate()
	add_child_autofree(specimen)
	specimen.ui.set_room_for_test(ROOM_LARGE)
	specimen.lay_out()
	var groups: Array[String] = specimen.group_names()
	var place: int = groups.find("Witch Doctor")
	assert_eq(place, groups.find("Tinker") + 1, "after the Tinker: %s" % [groups])
	var room := Rect2(Vector2.ZERO, Vector2(ROOM_LARGE))
	for id: StringName in FOUR:
		var icons: Array[UiIcon] = specimen.icons_of(id)
		assert_eq(icons.size(), 4, "%s: four states" % id)
		for icon: UiIcon in icons:
			assert_true(room.encloses(icon.get_global_rect()), "%s: wholly on the sheet" % id)


func test_recruiting_the_wiki() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI)
	assert_true(page.contains("<h3>Witch Doctor</h3>"), "the wiki has the Witch Doctor")
	var mask: bool = (
		page.contains("Witch Doctor&rsquo;s Mask") or page.contains("Witch Doctor's Mask")
	)
	assert_true(mask, "the wiki names the Mask")
	assert_true(page.contains("1200 gold and 25 Embers"), "and its price")
	assert_true(page.contains("rarest"), "and that it is the rarest find")
