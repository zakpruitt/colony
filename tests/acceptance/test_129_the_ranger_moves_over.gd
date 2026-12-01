extends "res://tests/acceptance/hero_windows_test_base.gd"
## Acceptance tests for specs/129-the-ranger-moves-over/spec.md, one per requirement (R8 is Zak's
## reading of the wiki). The recruiting checks of spec 117 that are about neither paths, abilities
## nor beasts stand at the end, as they were.

const RANGER: StringName = &"ranger"
const FOUR: Array[StringName] = [&"longshot", &"skyward_volley", &"pounce", &"thornsnare"]
## The Ranger's old nodes and the summons they brought.
const OLD_IDS: Array[StringName] = [
	&"field_mice",
	&"hedgehog",
	&"pack_howl",
	&"hawk",
	&"call_of_the_wild",
	&"aimed_shot",
	&"hunters_mark",
	&"piercing_arrow",
	&"called_shot",
	&"arrow_rain",
	&"snare",
	&"net_throw",
	&"thornfield",
	&"bramble_pit",
	&"deadfall",
]
const OLD_SUMMONS: Array[StringName] = [&"field_mouse", &"hedgehog", &"hawk", &"old_badger"]

const L := AbilityEffect.Lands
const D := AbilityEffect.Does
const S := AbilityEffect.Status
## The first table, a row an ability: its aim, cooldown, wind-up, its condition and the count it
## needs, and its effects, each the fields that say what lands, when, on whom and how big.
const ABILITIES: Dictionary = {
	&"longshot":
	[
		AbilityDef.Aim.FURTHEST_ENEMY,
		6.0,
		0.8,
		AbilityDef.Condition.NONE,
		0,
		[{"lands": L.TARGET, "does": D.DAMAGE, "multiplier": 2.2}],
	],
	&"skyward_volley":
	[
		AbilityDef.Aim.NEAREST_ENEMY,
		10.0,
		0.5,
		AbilityDef.Condition.ENEMIES_AT_LEAST,
		2,
		[
			{
				"lands": L.GROUND,
				"does": D.DAMAGE,
				"multiplier": 0.5,
				"radius": 3.0,
				"delay": 0.6,
				"repeats": 3,
				"every": 0.25
			}
		],
	],
	&"pounce":
	[
		AbilityDef.Aim.WEAKEST_ENEMY,
		7.0,
		0.3,
		AbilityDef.Condition.NONE,
		0,
		[
			{"lands": L.TARGET, "does": D.DAMAGE, "multiplier": 1.3, "delay": 0.0},
			{"lands": L.TARGET, "does": D.DAMAGE, "multiplier": 1.3, "delay": 0.25},
		],
	],
	&"thornsnare":
	[
		AbilityDef.Aim.NEAREST_ENEMY,
		12.0,
		0.5,
		AbilityDef.Condition.NONE,
		0,
		[
			{
				"lands": L.AROUND_TARGET,
				"does": D.STATUS,
				"status": S.STUNNED,
				"seconds": 2.0,
				"radius": 1.0
			},
			{"lands": L.GROUND, "does": D.DAMAGE, "multiplier": 1.5, "radius": 1.0, "delay": 1.5},
		],
	],
}
## The second table: each ability's augments in order, each its id, the augment it needs, the
## tiles it widens by and the effects it adds.
const AUGMENTS: Dictionary = {
	&"longshot":
	[
		[&"split_shaft", &"", 0.0, [{"lands": L.TARGET, "multiplier": 0.8, "delay": 0.3}]],
		[&"pierce", &"", 0.0, [{"lands": L.AROUND_TARGET, "multiplier": 0.8, "radius": 1.5}]],
		[
			&"pinning_arrow",
			&"",
			0.0,
			[{"lands": L.TARGET, "does": D.STATUS, "status": S.STUNNED, "seconds": 1.0}]
		],
		[
			&"thorn_burst",
			&"split_shaft",
			0.0,
			[{"lands": L.GROUND, "multiplier": 1.0, "radius": 2.0, "delay": 1.0}]
		],
		[
			&"leaf_whirl",
			&"pierce",
			0.0,
			[
				{
					"lands": L.GROUND,
					"multiplier": 0.3,
					"radius": 2.0,
					"delay": 0.5,
					"repeats": 3,
					"every": 0.5
				}
			]
		],
	],
	&"skyward_volley":
	[
		[
			&"second_flight",
			&"",
			0.0,
			[
				{
					"lands": L.GROUND,
					"multiplier": 0.5,
					"radius": 3.0,
					"delay": 1.6,
					"repeats": 3,
					"every": 0.25
				}
			]
		],
		[&"wide_sky", &"", 1.5, []],
		[
			&"barbed_heads",
			&"",
			0.0,
			[
				{
					"lands": L.GROUND,
					"does": D.STATUS,
					"status": S.BLEEDING,
					"radius": 3.0,
					"delay": 0.6,
					"seconds": 4.0,
					"amount": 0.3,
					"scale": AbilityEffect.Scale.FIGHTER_DAMAGE
				}
			]
		],
		[
			&"last_arrow",
			&"second_flight",
			0.0,
			[{"lands": L.GROUND, "multiplier": 2.0, "radius": 1.5, "delay": 2.6}]
		],
		[
			&"pinned_down",
			&"barbed_heads",
			0.0,
			[
				{
					"lands": L.GROUND,
					"does": D.STATUS,
					"status": S.SLOWED,
					"radius": 3.0,
					"delay": 0.6,
					"seconds": 3.0,
					"amount": 1.5
				}
			]
		],
	],
	&"pounce":
	[
		[&"third_claw", &"", 0.0, [{"lands": L.TARGET, "multiplier": 1.3, "delay": 0.5}]],
		[
			&"rend",
			&"",
			0.0,
			[
				{
					"lands": L.TARGET,
					"does": D.STATUS,
					"status": S.BLEEDING,
					"seconds": 4.0,
					"amount": 0.4,
					"scale": AbilityEffect.Scale.FIGHTER_DAMAGE
				}
			]
		],
		[
			&"maul",
			&"",
			0.0,
			[
				{
					"lands": L.TARGET,
					"does": D.STATUS,
					"status": S.WEAKENED,
					"seconds": 4.0,
					"amount": 0.75
				}
			]
		],
		[
			&"second_beast",
			&"third_claw",
			0.0,
			[
				{
					"lands": L.NEAREST_ENEMY,
					"multiplier": 1.3,
					"delay": 0.3,
					"repeats": 2,
					"every": 0.25
				}
			]
		],
		[
			&"howl",
			&"rend",
			0.0,
			[
				{
					"lands": L.ALLIES,
					"does": D.STATUS,
					"status": S.MIGHTY,
					"seconds": 4.0,
					"amount": 1.2,
					"delay": 0.8,
					"radius": 0.0
				}
			]
		],
	],
	&"thornsnare":
	[
		[&"spreading_roots", &"", 1.5, []],
		[
			&"second_bloom",
			&"",
			0.0,
			[{"lands": L.GROUND, "multiplier": 1.0, "radius": 1.0, "delay": 2.5}]
		],
		[
			&"open_wounds",
			&"",
			0.0,
			[
				{
					"lands": L.AROUND_TARGET,
					"does": D.STATUS,
					"status": S.MARKED,
					"radius": 1.0,
					"seconds": 5.0,
					"amount": 1.25
				}
			]
		],
		[
			&"briar_patch",
			&"spreading_roots",
			0.0,
			[
				{
					"lands": L.GROUND,
					"multiplier": 0.3,
					"radius": 2.0,
					"delay": 1.0,
					"repeats": 5,
					"every": 1.0
				}
			]
		],
		[
			&"healing_blossom",
			&"second_bloom",
			0.0,
			[
				{
					"lands": L.ALLIES,
					"does": D.STATUS,
					"status": S.MENDING,
					"seconds": 4.0,
					"amount": 0.3,
					"delay": 2.5,
					"scale": AbilityEffect.Scale.FIGHTER_DAMAGE
				}
			]
		],
	],
}
## What a field of an effect is when a row of the tables leaves it out.
const EFFECT_DEFAULTS: Dictionary = {
	"does": D.DAMAGE, "radius": 0.0, "delay": 0.0, "repeats": 1, "every": 0.0
}
## The longest name a node's line shows without breaking it (spec 127's made-up names).
const NAME_CHARS: int = 16
## The most lines a description takes on its card.
const CARD_LINES: int = 2

## "The class, as data" of spec 117: each field and its value.
const FIELDS: Dictionary = {
	"display_name": "Ranger",
	"role": HeroClassDef.Role.RANGED,
	"max_health": 55,
	"health_per_level": 7,
	"damage": 7,
	"damage_per_level": 2,
	"attack_interval": 1.1,
	"windup": 0.3,
	"attack_range": 6.0,
	"move_speed": 3.0,
	"crit_chance": 0.1,
	"armor": 1,
	"heal_power": 0,
	"artifact_name": "Ranger's Whistle",
	"artifact_picture": WHISTLE,
	"artifact_chance": 0.08,
	"recruit_gold": 300,
	"recruit_resource": &"glowcaps",
	"recruit_resource_count": 40,
	"looks_like": &"",
}
## The Whistle's picture, in the artifacts' sheet.
const WHISTLE: StringName = &"rangers_whistle"
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")
const RANGER_SHEET: String = CharacterSprite.HEROES_DIR + "/ranger.png"
## The Mage's id, and the id the recruited Ranger is given (one past the four).
const MAGE_ID: int = 3
const RANGER_ID: int = 5
const SETTLE_FRAMES: int = 40
const FRAMES_PER_TICK: int = 6
## How many times its health each monster of R5's fight has, and the ticks each ability is
## watched for after it is made ready.
const TOUGHER: int = 200
## How many times its health each monster of R4's fight has: the party at level 30 would end it
## with the first arrow.
const FIGHT_TOUGHER: int = 10
const WATCH_TICKS: int = 60
## The play R4 watches the Ranger with every node for, as spec 117 watched its full tree.
const PLAYED_MINUTES: int = 30

# --- Helpers -------------------------------------------------------------------


## A simulation of seed 1 with a Ranger of level [param level] in the Mage's place, its artifact
## found.
func _ranger_game(level: int) -> Simulation:
	var sim := Simulation.new(1)
	raise(stand_in(sim.party, RANGER, MAGE_PLACE), level)
	sim.party.artifacts.assign([RANGER])
	return sim


## The main scene playing [param sim] in [param room], a few frames on.
func _ranger_main(sim: Simulation, room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main_of(sim, room)
	for i: int in 5:
		_frame(main)
	return main


## The problems with [param effect] against [param wanted], one line each, named [param what].
static func _effect_problems(
	effect: AbilityEffect, wanted: Dictionary, what: String
) -> PackedStringArray:
	var problems := PackedStringArray()
	var fields: Dictionary = EFFECT_DEFAULTS.merged(wanted, true)
	for field: String in fields:
		var got: Variant = effect.get(field)
		var value: Variant = fields[field]
		if typeof(value) == TYPE_FLOAT:
			var got_number: float = got
			var value_number: float = value
			if not is_equal_approx(got_number, value_number):
				problems.append("%s: %s is %s, not %s" % [what, field, got, value])
		elif got != value:
			problems.append("%s: %s is %s, not %s" % [what, field, got, value])
	return problems


## Plays the showcase from moment [param moments][0] through each of [param moments] in turn, and
## returns it as the next begins: each is seen, with the Ranger standing in for the Mage.
func _showcase_through(moments: Array[StringName]) -> Showcase:
	var showcase: Showcase = (load(SHOWCASE_SCENE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(moments[0])
	for wanted: StringName in moments:
		assert_eq(showcase.moment(), wanted, "%s begins" % wanted)
		var standing: StringName = showcase.main.simulation.party.heroes[MAGE_PLACE].class_id
		assert_eq(standing, RANGER, "%s: the Ranger stands in for the Mage" % wanted)
		var start: float = showcase.elapsed
		while showcase.moment() == wanted and showcase.elapsed - start < Showcase.GIVE_UP_SECONDS:
			showcase.advance(1.0 / 30.0)
		assert_true(showcase.evidence.get(wanted, false) as bool, "%s was seen" % wanted)
	return showcase


# --- R1 ------------------------------------------------------------------------


func test_r1_the_four_abilities_and_their_augments() -> void:
	var def: HeroClassDef = Content.hero_class(RANGER)
	assert_eq(def.abilities, FOUR, "the Ranger lists the four, in order")
	assert_eq(def.validate(), PackedStringArray(), "the class validates")
	for id: StringName in FOUR:
		var ability: AbilityDef = Content.ability(id)
		assert_not_null(ability, "%s is under data/abilities" % id)
		if ability == null:
			continue
		assert_eq(ability.validate(), PackedStringArray(), "%s validates" % id)
		var row: Array = ABILITIES[id]
		var aim: int = row[0]
		var condition: int = row[3]
		var count: int = row[4]
		assert_true(ability.is_action(), "%s: an action" % id)
		assert_eq(int(ability.aim), aim, "%s's aim" % id)
		assert_true(ability.anywhere, "%s: anywhere" % id)
		assert_true(ability.ready_at_start, "%s: ready as a fight starts" % id)
		assert_almost_eq(ability.cooldown, row[1] as float, 0.001, "%s's cooldown" % id)
		assert_almost_eq(ability.windup, row[2] as float, 0.001, "%s's wind-up" % id)
		assert_eq(int(ability.condition), condition, "%s's condition" % id)
		if condition == AbilityDef.Condition.ENEMIES_AT_LEAST:
			assert_eq(ability.condition_count, count, "%s: with %d enemies" % [id, count])
		var effects: Array = row[5]
		assert_eq(ability.effects.size(), effects.size(), "%s: its effects" % id)
		for i: int in mini(effects.size(), ability.effects.size()):
			var expected: Dictionary = effects[i]
			var wrong: PackedStringArray = _effect_problems(
				ability.effects[i], expected, "%s %d" % [id, i]
			)
			assert_eq(wrong, PackedStringArray(), "\n".join(wrong))
		var augments: Array = AUGMENTS[id]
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
	# What a widening does, read through the rules: the volley's floors grow by 1.5 tiles.
	var wide: AbilityDef = Content.ability(&"skyward_volley").augmented([&"wide_sky"])
	assert_almost_eq(wide.effects[0].radius, 4.5, 0.001, "Wide Sky: radius 3 + 1.5")
	var problems: PackedStringArray = []
	for id: StringName in Content.ability_ids():
		problems.append_array(Content.ability(id).validate())
	assert_eq(problems, PackedStringArray(), "the data check passes")


# --- R2 ------------------------------------------------------------------------


func test_r2_every_node_has_its_words() -> void:
	var nodes: Array[StringName] = [FOUR[0]]
	nodes.append_array(AbilityTree.nodes(Content.hero_class(RANGER)))
	assert_eq(nodes.size(), 24, "24 names and descriptions")
	var names: Dictionary[String, bool] = {}
	var words_width: float = UiTip.CARD_WIDTH - UiTip.CARD_PICTURE.x - UiTip.CARD_GAP
	for node: StringName in nodes:
		var ability: AbilityDef = Content.ability(node)
		var augment: AugmentDef = AbilityTree.augment_of(node)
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


func test_r3_the_old_ranger_is_gone() -> void:
	for id: StringName in OLD_IDS:
		assert_null(Content.ability(id), "%s is no ability" % id)
	assert_null(Content.talent_tree(RANGER), "the Ranger has no talent tree")
	assert_false(path_class_ids().has(RANGER), "nor paths")
	assert_true(tree_class_ids().has(RANGER), "it has four abilities")
	var summons: Dictionary[StringName, bool] = {}
	for id: StringName in Content.ability_ids():
		var ability: AbilityDef = Content.ability(id)
		var effects: Array[AbilityEffect] = ability.effects.duplicate()
		for augment: AugmentDef in ability.augments:
			effects.append_array(augment.adds)
		for effect: AbilityEffect in effects:
			if effect.does == AbilityEffect.Does.SUMMON and effect.summon != null:
				summons[effect.summon.id] = true
	for id: StringName in OLD_SUMMONS:
		assert_false(summons.has(id), "no ability calls a %s" % id)
	# No file of the game names one of them.
	var named: Array[String] = []
	var files: Dictionary[String, String] = {}
	for folder: String in ["res://sim", "res://game", "res://tools", "res://data"]:
		_texts_in(folder, files)
	var words: Array[StringName] = OLD_IDS.duplicate()
	words.append_array(OLD_SUMMONS)
	var pattern := RegEx.create_from_string("\\b(%s)\\b" % "|".join(PackedStringArray(words)))
	for path: String in files:
		var found: RegExMatch = pattern.search(files[path])
		if found != null:
			named.append("%s names %s" % [path, found.get_string()])
	assert_eq(named, [] as Array[String], "\n".join(named))


# --- R4 ------------------------------------------------------------------------


func test_r4_a_ranger_plays() -> void:
	var sim: Simulation = _ranger_game(1)
	var ranger: Hero = sim.party.heroes[MAGE_PLACE]
	var loadout: Array[StringName] = []
	for ability: AbilityDef in ranger.combatant().abilities:
		loadout.append(ability.id)
	assert_eq(loadout, [&"longshot"] as Array[StringName], "level 1: Longshot")
	# The spender at level 24.
	raise(ranger, 24)
	assert_eq(ranger.talent_points(), 23, "level 24: 23 points")
	TalentSpender.spend(sim)
	sim.step()
	assert_eq(ranger.talents().size(), 23, "23 nodes")
	assert_eq(ranger.talent_points(), 0, "and no point")
	# A fight with all 23 ends, with landings from its floors and second hits.
	var full: Simulation = _full_party(RANGER)
	var id: int = full.party.heroes[MAGE_PLACE].id
	assert_eq(full.party.heroes[MAGE_PLACE].talents().size(), 23, "holding all 23")
	var fighting: Callable = func() -> bool: return full.expedition.battle != null
	assert_true(step_until(full, fighting, LIMIT_TICKS_3_MIN), "a fight")
	if full.expedition.battle == null:
		return
	for monster: Combatant in full.expedition.battle.monsters:  # long enough to use all four
		monster.max_health *= FIGHT_TOUGHER
		monster.health = monster.max_health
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
	var floors: int = 0
	var single: int = 0
	for e: SimEvent in _of_kind(events, SimEvent.Kind.EFFECT_LANDED, id):
		if e.radius > 0.0:
			floors += 1
		else:
			single += 1
	assert_gt(floors, 0, "landings on the floor")
	assert_gt(single, 0, "second hits")
	# A full tree starves no ability: in 30 minutes of play each of the four is used enough.
	var played: Simulation = _full_party(RANGER)
	var taken: Dictionary[String, int] = {}
	for ability_id: StringName in FOUR:
		taken["%d %s" % [id, ability_id]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = PLAYED_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(played, ticks, -1, taken, uses)
	gut.p("every node, %d minutes: %s" % [PLAYED_MINUTES, _uses_text(taken, uses)])
	var unseen: PackedStringArray = _unseen_of("every node", ticks, taken, uses, [])
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
	# A save holding a Ranger with old talents is refused, and the game starts new.
	var data: Dictionary = _ranger_game(10).to_save()
	var saved: Dictionary = data["heroes"][MAGE_PLACE]
	saved["talents"] = ["aimed_shot", "snare"]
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


# --- R5 ------------------------------------------------------------------------


func test_r5_each_ability_is_seen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var kinds: Dictionary[StringName, bool] = {}
	for id: StringName in FOUR:
		assert_true(SpellEffects.KINDS.has(id), "%s has a visual" % id)
		kinds[SpellEffects.KINDS.get(id, &"")] = true
		assert_has(AbilityDef.MOVES, Content.ability(id).move, "%s acts a move" % id)
	assert_eq(kinds.size(), 4, "a kind of its own each")
	var main: Main = _ranger_main(_full_party(RANGER))
	var sim: Simulation = main.simulation
	var ranger_id: int = sim.party.heroes[MAGE_PLACE].id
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
	_frame(main, 0)
	_frame(main, 0)
	var sprite: CharacterSprite = main.world.character(ranger_id)
	var fighter: Combatant = battle.combatant(ranger_id)
	for id: StringName in FOUR:
		var seen: Dictionary[String, bool] = {
			"visual": false, "move": false, "later": false, "used": false, "landed": false
		}
		for other: StringName in FOUR:
			fighter.action_ready_tick[other] = battle.tick + (0 if other == id else 100_000)
		var kind: StringName = SpellEffects.KINDS.get(id, &"")
		var watch: Callable = func(event: SimEvent) -> void:
			if event.source_id != ranger_id or event.ability_id != id:
				return
			if event.kind == SimEvent.Kind.ABILITY_USED:
				seen["used"] = true
			seen["landed"] = seen["landed"] or event.kind == SimEvent.Kind.EFFECT_LANDED
		main.world.sim_event.connect(watch)
		for i: int in WATCH_TICKS:
			var before: Array[Node2D] = main.world.fx.nodes(LaterEffects.BUDGET)
			seen["landed"] = false
			_frame(main, 1)
			if seen["landed"] and _new_burst(main, before):  # a burst of this ability's landing
				seen["later"] = true
			for f: int in FRAMES_PER_TICK - 1:
				if not main.effects.spell_effects.particles(kind).is_empty():
					seen["visual"] = true
				if sprite.moves.playing() == Content.ability(id).move:
					seen["move"] = true
				for mark: LaterEffects.Mark in main.world.later_effects.shown():
					seen["later"] = seen["later"] or mark.ability_id == id
				_frame(main, 0)
		main.world.sim_event.disconnect(watch)
		assert_true(seen["used"], "%s was used" % id)
		assert_true(seen["visual"], "%s: its %s showed" % [id, kind])
		assert_true(seen["move"], "%s: the Ranger acted %s" % [id, Content.ability(id).move])
		assert_true(seen["later"], "%s: a mark or burst for its later landings" % id)


## True if [param main]'s world shows a burst of a later landing that is not one of [param before].
func _new_burst(main: Main, before: Array[Node2D]) -> bool:
	for node: Node2D in main.world.fx.nodes(LaterEffects.BUDGET):
		var flash: bool = node is FxParticle and (node as FxParticle).kind == &"later_flash"
		if (node is FxRing or flash) and not before.has(node):
			return true
	return false


# --- R6 ------------------------------------------------------------------------


func test_r6_four_pictures() -> void:
	var path: String = "res://assets/sprites/ui/pictures_ranger.png"
	assert_has(UiIcon.SHEETS, path, "its own sheet")
	var after: int = UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_cleric.png") + 1
	assert_eq(UiIcon.SHEETS.find(path), after, "right after the Cleric's")
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	assert_eq(sheet.part_names, PackedStringArray(FOUR), "four parts, named for the four")
	var t063: T063 = T063.new()
	var ids: Array[StringName] = FOUR.duplicate()
	ids.append(WHISTLE)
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
	t063.free()
	for id: StringName in OLD_IDS:
		assert_false(UiIcon.has_picture(id), "no picture for %s" % id)
	# The tab's heads.
	var main: Main = _ranger_main(_ranger_game(1))
	var ranger: Hero = main.simulation.party.heroes[MAGE_PLACE]
	var shown: HeroWindow = _open(main, ranger, HeroWindow.Page.TALENTS)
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
	# The picture sheet shows the Ranger's group after the four, wholly on the sheet.
	var scene: PackedScene = load("res://game/ui/picture_specimen.tscn")
	var specimen: PictureSpecimen = scene.instantiate()
	add_child_autofree(specimen)
	specimen.ui.set_room_for_test(ROOM_LARGE)
	specimen.lay_out()
	var groups: Array[String] = specimen.group_names()
	assert_eq(groups.find("Ranger"), groups.find("Rogue") + 1, "after the four: %s" % [groups])
	var room := Rect2(Vector2.ZERO, Vector2(ROOM_LARGE))
	for id: StringName in FOUR:
		var icons: Array[UiIcon] = specimen.icons_of(id)
		assert_eq(icons.size(), 4, "%s: four states" % id)
		for icon: UiIcon in icons:
			assert_true(room.encloses(icon.get_global_rect()), "%s: wholly on the sheet" % id)


# --- R7 ------------------------------------------------------------------------


func test_r7_the_words_say_nodes_not_paths() -> void:
	var main: Main = _ranger_main(_ranger_game(1))
	var sim: Simulation = main.simulation
	var ranger: Hero = sim.party.heroes[MAGE_PLACE]
	var said: Array[String] = []
	raise(ranger, 3)
	_frame(main)
	main.hud.advance(STEP)
	# The goal of a point to spend.
	var goal: String = ""
	for line: String in main.hud.goals.lines():
		if line.contains("Ranger"):
			goal = line
	assert_eq(goal, "Spend the Ranger's talent points", "the goal")
	said.append(goal)
	# The journal's lines for a node taken: an ability, then an augment, which bursts on its tab
	# and drops a banner with its name and line; a Knight's node is told as on a path.
	sim.take_talent(ranger.id, &"pounce")
	_frame(main)
	var tab: HeroWindow = _open(main, ranger, HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	var bursts: int = main.ui.moment.bursts_seen()
	sim.take_talent(ranger.id, &"pounce.rend")
	_frame(main)
	main.hud.advance(STEP)
	assert_not_null(tab.abilities, "the Ranger's tab of four")
	assert_gt(main.ui.moment.bursts_seen(), bursts, "Rend bursts on it")
	var rend: String = HeroWindows.first_sentence(
		AbilityTree.augment_of(&"pounce.rend").description
	)
	assert_true(_banner_says(main, "Ranger learned Rend", rend), "a banner: Rend and its line")
	var knight: Hero = sim.party.heroes[0]
	raise(knight, 2)
	var first: AbilityDef = Content.ability(Content.talent_tree(&"knight").path(0).nodes[0])
	sim.take_talent(knight.id, first.id)
	_frame(main)
	var knight_line: String = HeroWindows.first_sentence(first.description)
	var headline: String = "Knight learned %s" % first.display_name
	assert_true(_banner_says(main, headline, knight_line), "the Knight's banner, as on a path")
	var journal: String = "\n".join(main.hud.journal.lines())
	assert_string_contains(journal, "The Ranger learns Pounce")
	assert_string_contains(journal, "The Ranger learns Rend, for Pounce")
	for line: String in main.hud.journal.lines():
		if line.contains("Ranger"):
			said.append(line)
	# The frame's tip, the window's title, the roster card.
	var tip: String = HeroWindows.frame_tip(ranger)
	assert_eq(tip, HeroFrameView.CLICK_TIP, "the frame tip")
	said.append(tip)
	said.append(HeroWindows.frame_tip(ranger, "Mighty 3 s"))
	var shown: HeroWindow = _open(main, ranger, HeroWindow.Page.STATS)
	assert_eq(shown.title, "Ranger", "the window's title")
	said.append(shown.title)
	said.append(shown.class_label.text)
	said.append(HeroTalentsTab.title(ranger))
	said.append(RosterCard.tip_text(ranger))
	for line: String in said:
		var lower: String = line.to_lower()
		assert_false(lower.contains("path"), "no path: '%s'" % line)
		assert_false(lower.contains("rank"), "no rank: '%s'" % line)
	# The help says how a tree of four works, beside paths that are no longer every hero's.
	var told: Dictionary[String, bool] = {}
	for idea: String in HelpPanel.IDEA:
		var lower: String = idea.to_lower()
		told["paths"] = told.get("paths", false) or lower.begins_with("most heroes have three")
		var all: bool = true
		for word: String in ["ranger", "four abilities", "augments", "points"]:
			all = all and lower.contains(word)
		told["four"] = told.get("four", false) or all
		assert_lte(idea.length(), 100, "'%s' within 100 characters" % idea)
	assert_true(told.get("paths", false) as bool, "three paths for most heroes")
	assert_true(told.get("four", false) as bool, "a Ranger's four abilities, augments and points")
	# Both showcase moments run, the Ranger standing in for the Mage, then the Mage is back.
	var showcase: Showcase = _showcase_through([&"ranger_actions", &"ability_trees"])
	var back: StringName = showcase.main.simulation.party.heroes[MAGE_PLACE].class_id
	assert_eq(back, &"mage", "the Mage is back")


# --- Recruiting (spec 117) -----------------------------------------------------


func test_recruiting_the_class_as_data() -> void:
	var def: HeroClassDef = Content.hero_class(RANGER)
	assert_not_null(def, "data/heroes/ranger.tres")
	if def == null:
		return
	for field: String in FIELDS:
		var got: Variant = def.get(field)
		var value: Variant = FIELDS[field]
		assert_eq(var_to_str(got), var_to_str(value), "the Ranger's %s" % field)
	assert_eq(def.microskills, [&"trapspotter"] as Array[StringName], "it learns Trapspotter")
	assert_eq(def.microskill_levels, [4] as Array[int], "at level 4")
	assert_eq(def.look(), &"ranger", "drawn as itself")
	assert_eq(def.validate(), PackedStringArray(), "it validates")
	assert_false(Party.STARTING_CLASSES.has(RANGER), "not a starting class")
	var party := Party.new()
	var classes: Array[StringName] = []
	for hero: Hero in party.roster():
		classes.append(hero.class_id)
	assert_eq(classes, Party.STARTING_CLASSES, "a new game is the four")
	assert_eq(party.artifacts, [] as Array[StringName], "with no artifact found")
	var broken: HeroClassDef = def.duplicate() as HeroClassDef
	broken.artifact_chance = 0.0
	assert_string_contains("\n".join(broken.validate()), "artifact_chance")
	broken = def.duplicate() as HeroClassDef
	broken.looks_like = &"no_such_class"
	var problems: String = "\n".join(broken.validate())
	assert_string_contains(problems, "looks_like: no_such_class is not a hero class")
	var whistle: StringName = def.artifact_picture
	assert_eq(whistle, WHISTLE, "the Whistle's picture is its own")


## The main scene with the Ranger recruited and gone down in the Mage's place at camp, the tally
## window open.
func _ranger_down() -> Main:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	main.ui.windows.open_window(TallyWindow.ID)
	sim.party.gold = RICH
	sim.party.set_resource(&"glowcaps", 50)
	ArtifactFinds._find(sim.expedition, RANGER, 1)
	_frame(main)
	sim.roster.recruit(RANGER)
	_frame(main)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_frame(main)
	sim.roster.swap(RANGER_ID, MAGE_ID)
	_frame(main)
	main.hud.advance(STEP)
	return main


## A stall heard while a swapped-out hero still fades ends its fade at once, with no error.
func test_recruiting_a_stall_after_a_swap() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _ranger_down()
	var sim: Simulation = main.simulation
	var leaving: CharacterSprite = main.world.character(RANGER_ID)
	assert_not_null(sim.party.hero(RANGER_ID), "the Ranger went down")
	sim.roster.swap(MAGE_ID, RANGER_ID)
	_frame(main)
	assert_true(is_instance_valid(leaving), "the Ranger's sprite fades")
	_frame(main, World.STALL_TICKS + 5)
	assert_true(main.world.catching_up(), "a stalled frame")
	assert_false(is_instance_valid(leaving), "its fade ended at once")
	assert_not_null(main.world.character(MAGE_ID), "the Mage is drawn")


func test_recruiting_on_screen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _ranger_down()
	var sim: Simulation = main.simulation
	var ranger: Hero = sim.party.hero(RANGER_ID)
	assert_not_null(ranger, "the Ranger is recruited")
	if ranger == null:
		return
	assert_eq(sim.party.heroes[MAGE_PLACE], ranger, "in the Mage's place")
	# Drawn as itself, from its own sheet, under its own name.
	var sprite: CharacterSprite = main.world.character(RANGER_ID)
	assert_not_null(sprite, "a sprite")
	if sprite != null:
		assert_eq(sprite._sheet, PixelSheet.load_sheet(RANGER_SHEET), "its own sheet")
	var frame: HeroFrameView = _frame_of(main, ranger)
	assert_eq(frame.icon.texture, HeroPortrait.of(&"ranger"), "its own picture on its frame")
	assert_eq(frame.name_label.text, "Ranger", "under its own name")
	var shown: HeroWindow = _open(main, ranger, HeroWindow.Page.STATS)
	assert_eq(shown.portrait.texture, HeroPortrait.of(&"ranger"), "and in its window")
	assert_eq(shown.title, "Ranger", "its window's title")
	# The tally: its bar forest over pine, its picture its own.
	var tally: TallyWindow = main.hud.tally
	main.hud.advance(STEP)
	var bar: Array = TallyWindow.CLASS_BARS.get(RANGER, [])
	assert_eq(bar, [&"forest", &"pine"], "its bar's colours")
	var line: int = -1
	var rows: Array[String] = tally.rows()
	for i: int in tally.hero_lines.size():
		if rows[1 + i].begins_with("Ranger "):
			line = i
	assert_gte(line, 0, "the Ranger has a row: %s" % [rows])
	if line >= 0:
		assert_eq(tally.bars[line].fill, &"forest", "its bar in the tally")
		assert_eq(tally.bars[line].shade, &"pine", "over pine")
		assert_eq(tally.portraits[line].texture, HeroPortrait.of(&"ranger"), "its own picture")
	_check_ability_lines(main)


## The Ranger's line opened in the tally: its abilities' bars are forest over pine too.
func _check_ability_lines(main: Main) -> void:
	var tally: TallyWindow = main.hud.tally
	var dealt: Callable = func() -> bool:
		return tally.tally.value(RANGER_ID, Tally.Measure.DAMAGE, Tally.Span.LAST_FIGHT) > 0
	for i: int in 300:
		if dealt.call():
			break
		_frame(main, 1)
	tally.open_hero(RANGER_ID)
	main.hud.advance(STEP)
	assert_false(tally.ability_lines.is_empty(), "the Ranger's abilities show")
	for line: Control in tally.ability_lines:
		var bar: UiBar = line.find_children("*", "UiBar", true, false)[0] as UiBar
		assert_eq([bar.fill, bar.shade], [&"forest", &"pine"], "an ability's bar in its colours")


func test_recruiting_the_wiki() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI)
	assert_true(page.contains("<h3>Ranger</h3>"), "the wiki has the Ranger among its classes")
	var whistle: bool = page.contains("Ranger&rsquo;s Whistle") or page.contains("Ranger's Whistle")
	assert_true(whistle, "the wiki names the Whistle")
	assert_true(page.contains("300 gold and 40 Glowcaps"), "and its price")
