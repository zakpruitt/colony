extends "res://tests/acceptance/hero_windows_test_base.gd"
## Acceptance tests for specs/138-the-bard-moves-over/spec.md, one per requirement (R8 is Zak's
## reading of the wiki). The checks of spec 118 that are about neither paths nor abilities stand
## at the end, as they were.

const BARD: StringName = &"bard"
const FOUR: Array[StringName] = [&"ballad", &"crescendo", &"earworm", &"bassline"]
## The Bard's old nodes; crescendo lives on as a new ability.
const OLD_IDS: Array[StringName] = [
	&"marching_song",
	&"rousing_anthem",
	&"drumbeat",
	&"overture",
	&"crescendo",
	&"lullaby",
	&"dirge",
	&"discord",
	&"slumber",
	&"requiem",
	&"soothing_song",
	&"warding_verse",
	&"refrain",
	&"stand_fast",
	&"song_of_return",
]
const KEPT: StringName = &"crescendo"

const L := AbilityEffect.Lands
const S := AbilityEffect.Status
## The most lines a description takes on its card.
const CARD_LINES: int = 2

## "The class, as data" of spec 118: each field and its value.
const FIELDS: Dictionary = {
	"display_name": "Bard",
	"role": HeroClassDef.Role.RANGED,
	"max_health": 65,
	"health_per_level": 8,
	"damage": 4,
	"damage_per_level": 1,
	"attack_interval": 1.0,
	"windup": 0.3,
	"attack_range": 5.0,
	"move_speed": 2.5,
	"crit_chance": 0.05,
	"armor": 1,
	"heal_power": 10,
	"artifact_name": "Bard's Lute",
	"artifact_picture": LUTE,
	"artifact_chance": 0.06,
	"recruit_gold": 500,
	"recruit_resource": &"clay",
	"recruit_resource_count": 25,
	"looks_like": &"",
}
## The Lute's picture, in the artifacts' sheet.
const LUTE: StringName = &"bards_lute"
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")
const BARD_SHEET: String = CharacterSprite.HEROES_DIR + "/bard.png"
const PICTURES: String = "res://assets/sprites/ui/pictures_bard.png"
## The Mage's id, and the id the recruited Bard is given (one past the four).
const MAGE_ID: int = 3
const BARD_ID: int = 5
const SETTLE_FRAMES: int = 40
const FRAMES_PER_TICK: int = 6
## How many times its health each monster of R5's fight has, and the ticks each ability is
## watched for after it is made ready.
const TOUGHER: int = 200
const WATCH_TICKS: int = 60
## How many times its health each monster of R4's fight has: so many that none falls (cutting off
## a repeat aimed at it) before the fight's 90-second limit ends it.
const FIGHT_TOUGHER: int = 1000
## The play R4 watches the Bard with every node for.
const PLAYED_MINUTES: int = 30

# --- Helpers -------------------------------------------------------------------


## A simulation of seed 1 with a Bard of level [param level] in the Mage's place, its artifact
## found.
func _bard_game(level: int) -> Simulation:
	var sim := Simulation.new(1)
	raise(stand_in(sim.party, BARD, MAGE_PLACE), level)
	sim.party.artifacts.assign([BARD])
	return sim


## The main scene playing [param sim] in [param room], a few frames on.
func _bard_main(sim: Simulation, room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main_of(sim, room)
	for i: int in 5:
		_frame(main)
	return main


## The first table, a row an ability: its aim, cooldown, wind-up and its effects.
static func _ability_rows() -> Dictionary:
	var near := AbilityDef.Aim.NEAREST_ENEMY
	return {
		&"ballad": [near, 6.0, 0.5, [_damage_row(L.TARGET, 1.5, 0.0, 0.5, 2, 0.4)]],
		&"crescendo":
		[
			near,
			9.0,
			0.6,
			[
				_damage_row(L.TARGET, 0.8, 0.0, 0.3),
				_damage_row(L.TARGET, 1.5, 0.0, 0.7),
				_damage_row(L.TARGET, 3.5, 0.0, 1.1)
			]
		],
		&"earworm":
		[
			AbilityDef.Aim.FURTHEST_ENEMY,
			8.0,
			0.4,
			[
				_damage_row(L.TARGET, 0.6, 0.0, 0.5, 3, 0.4),
				_status_row(L.TARGET, S.WEAKENED, 4.0, 0.8)
			]
		],
		&"bassline": [near, 11.0, 0.6, [_damage_row(L.AROUND_TARGET, 3.0, 1.5, 0.5)]],
	}


## The second table: each ability's augments in order, each its id, the augment it needs, the
## tiles it widens by and the effects it adds.
static func _augments() -> Dictionary:
	return {
		&"ballad":
		[
			[&"third_verse", &"", 0.0, [_damage_row(L.TARGET, 1.5, 0.0, 1.3)]],
			[&"marching_beat", &"", 0.0, [_status_row(L.ALLIES, S.HASTED, 4.0, 0.85)]],
			[&"soothing_verse", &"", 0.0, [_status_row(L.ALLIES, S.MENDING, 4.0, 0.2)]],
			[&"encore", &"third_verse", 0.0, [_damage_row(L.TARGET, 1.0, 0.0, 1.8, 3, 0.3)]],
			[
				&"rousing_chorus",
				&"marching_beat",
				0.0,
				[_status_row(L.ALLIES, S.MIGHTY, 4.0, 1.15)]
			],
		],
		&"crescendo":
		[
			[&"fortissimo", &"", 0.0, [_damage_row(L.TARGET, 4.0, 0.0, 1.5)]],
			[&"resonance", &"", 0.0, [_damage_row(L.AROUND_TARGET, 1.5, 1.5, 1.1)]],
			[&"deafen", &"", 0.0, [_status_row(L.TARGET, S.STUNNED, 1.0, 0.0, 0.0, 1.1)]],
			[
				&"standing_ovation",
				&"fortissimo",
				0.0,
				[_status_row(L.ALLIES, S.MIGHTY, 4.0, 1.2, 0.0, 1.5)]
			],
			[&"echo", &"resonance", 0.0, [_damage_row(L.AROUND_TARGET, 1.0, 2.0, 1.6)]],
		],
		&"earworm":
		[
			[&"stuck_in_the_head", &"", 0.0, [_damage_row(L.TARGET, 0.6, 0.0, 1.7, 3, 0.4)]],
			[&"catchy", &"", 0.0, [_status_row(L.AROUND_TARGET, S.WEAKENED, 4.0, 0.8, 1.5)]],
			[&"off_beat", &"", 0.0, [_status_row(L.TARGET, S.SLOWED, 4.0, 1.4)]],
			[&"singalong", &"catchy", 0.0, [_damage_row(L.AROUND_TARGET, 0.6, 1.5, 0.5, 3, 0.4)]],
			[&"dizzy", &"off_beat", 0.0, [_status_row(L.TARGET, S.STUNNED, 1.0, 0.0, 0.0, 1.7)]],
		],
		&"bassline":
		[
			[&"the_drop", &"", 0.0, [_status_row(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 1.5, 0.5)]],
			[&"sub_bass", &"", 1.0, []],
			[&"groove", &"", 0.0, [_status_row(L.ALLIES, S.HASTED, 4.0, 0.85, 0.0, 0.5)]],
			[&"reverb", &"sub_bass", 0.0, [_damage_row(L.GROUND, 1.2, 2.0, 1.1)]],
			[
				&"feel_the_beat",
				&"groove",
				0.0,
				[_status_row(L.ALLIES, S.SHIELDED, 4.0, 0.5, 0.0, 0.5)]
			],
		],
	}


# --- R1 ------------------------------------------------------------------------


func test_r1_the_four_abilities_and_their_augments() -> void:
	var def: HeroClassDef = Content.hero_class(BARD)
	assert_eq(def.abilities, FOUR, "the Bard lists the four, in order")
	_check_class_as_data(def)
	var abilities: Dictionary = _ability_rows()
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
	# What a widening does, read through the rules: the boom grows by a tile.
	var bass: AbilityDef = Content.ability(&"bassline")
	if bass != null:
		var wide: AbilityDef = bass.augmented([&"sub_bass"])
		assert_almost_eq(wide.effects[0].radius, 2.5, 0.001, "Sub Bass: radius 1.5 + 1")
	var problems: PackedStringArray = []
	for id: StringName in Content.ability_ids():
		problems.append_array(Content.ability(id).validate())
	assert_eq(problems, PackedStringArray(), "the data check passes")


## The class's role and numbers, as on dev (spec 118's "the class, as data").
func _check_class_as_data(def: HeroClassDef) -> void:
	for field: String in FIELDS:
		var got: Variant = def.get(field)
		var value: Variant = FIELDS[field]
		assert_eq(var_to_str(got), var_to_str(value), "the Bard's %s" % field)
	assert_eq(def.microskills, [&"runereader"] as Array[StringName], "it learns Runereader")
	assert_eq(def.microskill_levels, [4] as Array[int], "at level 4")
	assert_eq(def.look(), &"bard", "drawn as itself")
	assert_eq(def.validate(), PackedStringArray(), "it validates")
	assert_eq(def.max_health + 13 * def.health_per_level, 169, "169 health at level 14")
	assert_eq(def.damage + 13 * def.damage_per_level, 17, "17 damage at level 14")
	assert_false(Party.STARTING_CLASSES.has(BARD), "not a starting class")
	var party := Party.new()
	var classes: Array[StringName] = []
	for hero: Hero in party.roster():
		classes.append(hero.class_id)
	assert_eq(classes, Party.STARTING_CLASSES, "a new game is the four")
	assert_eq(party.artifacts, [] as Array[StringName], "with no artifact found")
	var broken: HeroClassDef = def.duplicate() as HeroClassDef
	broken.artifact_chance = 0.0
	assert_string_contains("\n".join(broken.validate()), "artifact_chance")


# --- R2 ------------------------------------------------------------------------


func test_r2_every_node_has_its_words() -> void:
	var nodes: Array[StringName] = [FOUR[0]]
	nodes.append_array(AbilityTree.nodes(Content.hero_class(BARD)))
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
		var title: Array[String] = WindowText.wrap(named, words_width)
		assert_eq(title.size(), 1, "%s: '%s' on one line of the card" % [node, named])
		assert_ne(line, "", "%s has a description" % node)
		assert_true(line.ends_with("."), "%s: one plain sentence" % node)
		assert_false(line.contains("\n"), "%s: one line" % node)
		var wrapped: Array[String] = WindowText.wrap(line, words_width)
		assert_lte(wrapped.size(), CARD_LINES, "%s: '%s' fits the card" % [node, line])
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		_check_names_whole(room)


## On the Bard's Talents tab in [param room] every node's name shows whole, within its node and
## its column, and no node lies over another (spec 127 proved this for names of 16 characters;
## Stuck in the Head is 17).
func _check_names_whole(room: Vector2i) -> void:
	var main: Main = _bard_main(_bard_game(1), room)
	var bard: Hero = main.simulation.party.heroes[MAGE_PLACE]
	var shown: HeroWindow = _open(main, bard, HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	var tab: HeroAbilitiesTab = shown.abilities
	assert_not_null(tab, "%s: the abilities tab" % room)
	if tab == null:
		return
	var columns: Array[Rect2] = tab.columns()
	for i: int in FOUR.size():
		var column: Rect2 = Rect2(tab.get_global_transform() * columns[i].position, columns[i].size)
		var placed: Array[AbilityNode] = [tab.node(FOUR[i])]
		placed.append_array(tab.rows(FOUR[i]))
		for each: AbilityNode in placed:
			var named: String = HeroAbilitiesTab.node_name(each.node_id)
			var says: String = "%s: '%s'" % [room, named]
			var shown_text: String = each.name_label.text.replace("\n", "").replace(" ", "")
			assert_eq(shown_text, named.replace(" ", ""), "%s whole" % says)
			var inked: Rect2 = _text_rect(each.name_label)
			assert_lte(inked.end.x, each.get_global_rect().end.x, "%s within its node" % says)
			assert_true(column.encloses(inked), "%s in its column" % says)
		for a: int in placed.size():
			for b: int in range(a + 1, placed.size()):
				assert_false(
					placed[a].get_global_rect().intersects(placed[b].get_global_rect()),
					"%s: %s clear of %s" % [room, placed[a].node_id, placed[b].node_id]
				)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_old_bard_is_gone() -> void:
	for id: StringName in OLD_IDS:
		if id != KEPT:
			assert_null(Content.ability(id), "%s is no ability" % id)
	var crescendo: AbilityDef = Content.ability(KEPT)
	assert_not_null(crescendo, "crescendo is an ability")
	if crescendo != null:
		assert_eq(crescendo.augments.size(), AbilityDef.AUGMENTS, "the new one, with augments")
		assert_eq(int(crescendo.aim), AbilityDef.Aim.NEAREST_ENEMY, "aimed at the nearest enemy")
	assert_false(path_class_ids().has(BARD), "nor paths")
	assert_true(tree_class_ids().has(BARD), "it has four abilities")
	# No file of the game names one of them.
	var named: Array[String] = []
	var files: Dictionary[String, String] = {}
	for folder: String in ["res://sim", "res://game", "res://tools", "res://data"]:
		_texts_in(folder, files)
	var gone: PackedStringArray = []
	for id: StringName in OLD_IDS:
		if id != KEPT:
			gone.append(id)
	var pattern := RegEx.create_from_string("\\b(%s)\\b" % "|".join(gone))
	for path: String in files:
		var found: RegExMatch = pattern.search(files[path])
		if found != null:
			named.append("%s names %s" % [path, found.get_string()])
	assert_eq(named, [] as Array[String], "\n".join(named))


# --- R4 ------------------------------------------------------------------------


func test_r4_a_bard_plays() -> void:
	var sim: Simulation = _bard_game(1)
	var bard: Hero = sim.party.heroes[MAGE_PLACE]
	var loadout: Array[StringName] = []
	for ability: AbilityDef in bard.combatant().abilities:
		loadout.append(ability.id)
	assert_eq(loadout, [&"ballad"] as Array[StringName], "level 1: Ballad")
	# The spender at level 24.
	raise(bard, 24)
	assert_eq(bard.talent_points(), 23, "level 24: 23 points")
	TalentSpender.spend(sim)
	sim.step()
	assert_eq(bard.talents().size(), 23, "23 nodes")
	assert_eq(bard.talent_points(), 0, "and no point")
	# A fight with all 23 ends, with landings from each ability and from each one's repeats.
	var full: Simulation = _full_party(BARD)
	var full_bard: Hero = full.party.heroes[MAGE_PLACE]
	assert_eq(full_bard.talents().size(), 23, "holding all 23")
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
	var repeating: String = "Ballad, Encore, Earworm, Stuck in the Head and Singalong"
	_check_repeats(events, full_bard, FOUR, 5, repeating)
	# A Bard of the party's level, holding what the spender takes with its points, wins the fight
	# the bare party never wins.
	var bare: int = _path_wins(&"")
	assert_eq(bare, 0, "the bare party never beats the %s in 90 s" % PATH_FIGHT)
	var wins: int = _path_wins(BARD, BARD)
	var spent: int = AbilityTree.points_at(PATH_PARTY_LEVEL)
	gut.p("a Bard with %d nodes: %d of %d" % [spent, wins, PATH_SEEDS])
	assert_gte(wins, 3, "a Bard with %d nodes wins it %d times of %d" % [spent, wins, PATH_SEEDS])
	# A full tree starves no ability: in 30 minutes of play each of the four is used enough.
	var played: Simulation = _full_party(BARD)
	var taken: Dictionary[String, int] = {}
	for ability_id: StringName in FOUR:
		taken["%d %s" % [full_bard.id, ability_id]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = PLAYED_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(played, ticks, -1, taken, uses)
	gut.p("every node, %d minutes: %s" % [PLAYED_MINUTES, _uses_text(taken, uses)])
	var unseen: PackedStringArray = _unseen_of("every node", ticks, taken, uses, [])
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
	# A save holding a Bard with old talents is refused, and the game starts new.
	var data: Dictionary = _bard_game(10).to_save()
	var saved: Dictionary = data["heroes"][MAGE_PLACE]
	saved["talents"] = ["marching_song", "lullaby"]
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
		var ability: AbilityDef = Content.ability(id)
		assert_has(AbilityDef.MOVES, ability.move if ability != null else &"", "%s acts" % id)
	assert_eq(kinds.size(), 4, "a kind of its own each")
	if Content.ability(FOUR[0]) == null or not SpellEffects.KINDS.has(FOUR[0]):
		return
	var main: Main = _bard_main(_full_party(BARD))
	var sim: Simulation = main.simulation
	var bard_id: int = sim.party.heroes[MAGE_PLACE].id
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
	# Only the Bard acts.
	for c: Combatant in battle.heroes + battle.monsters:
		if c.id != bard_id:
			c.abilities.clear()
			c.pending_action = null
	_frame(main, 0)
	_frame(main, 0)
	var sprite: CharacterSprite = main.world.character(bard_id)
	var fighter: Combatant = battle.combatant(bard_id)
	var marks: StatusMarks = main.effects.ability_effects.marks
	var on_allies: Dictionary[int, bool] = {}
	var drawer: BardDrawer = main.world.class_drawers.drawer(BARD) as BardDrawer
	for id: StringName in FOUR:
		var seen: Dictionary[String, bool] = {
			"visual": false, "move": false, "later": false, "used": false, "landed": false
		}
		for other: StringName in FOUR:
			fighter.action_ready_tick[other] = battle.tick + (0 if other == id else 100_000)
		var drawn: int = drawer.drawn(id)
		var watch: Callable = func(event: SimEvent) -> void:
			if event.source_id != bard_id or event.ability_id != id:
				return
			if event.kind == SimEvent.Kind.ABILITY_USED:
				seen["used"] = true
			seen["landed"] = seen["landed"] or event.kind == SimEvent.Kind.EFFECT_LANDED
		main.world.sim_event.connect(watch)
		for i: int in WATCH_TICKS:
			var landings: int = drawer.landings_drawn()
			seen["landed"] = false
			_frame(main, 1)
			# A landing of this ability's drawn in the drawer.
			if seen["landed"] and drawer.landings_drawn() > landings:
				seen["later"] = true
			for f: int in FRAMES_PER_TICK - 1:
				if sprite.moves.playing() == Content.ability(id).move:
					seen["move"] = true
				if id == &"ballad":
					for hero: Combatant in battle.heroes:
						if hero.id == bard_id:
							continue
						for shown: int in marks.shown(hero.id):
							on_allies[shown] = true
				_frame(main, 0)
		seen["visual"] = drawer.drawn(id) > drawn
		main.world.sim_event.disconnect(watch)
		assert_true(seen["used"], "%s was used" % id)
		assert_true(seen["visual"], "%s: the Bard's drawer drew it" % id)
		assert_true(seen["move"], "%s: the Bard acted %s" % [id, Content.ability(id).move])
		assert_true(seen["later"], "%s: its later landings drawn" % id)
	# Ballad's augments help the party, and the party shows it.
	assert_true(on_allies.has(int(S.HASTED)), "Marching Beat's haste shows on an ally")
	assert_true(on_allies.has(int(S.MIGHTY)), "Rousing Chorus's might shows on an ally")
	# Standing Ovation lands on the Bard's own side: its landing makes no burst; the loudest
	# wave's does.
	var ovation: int = -1
	for ability: AbilityDef in fighter.abilities:
		for i: int in ability.effects.size() if ability.id == &"crescendo" else 0:
			ovation = i if ability.effects[i].lands == L.ALLIES else ovation
	assert_gt(ovation, 2, "Standing Ovation is one of Crescendo's effects")
	var foe: Combatant = battle.monsters[0]
	_tell_use(main, bard_id, &"crescendo", foe.id)
	var waves: BardCrescendo.Waves = (
		drawer.shape_of(drawer.find(&"waves", bard_id)) as BardCrescendo.Waves
	)
	var ally: int = battle.heroes[0].id if battle.heroes[0].id != bard_id else battle.heroes[1].id
	_tell_bard_landing(main, bard_id, &"crescendo", ovation, fighter.x, ally)
	assert_eq(waves.burst_since, -INF, "Standing Ovation's landing: no burst")
	_tell_bard_landing(main, bard_id, &"crescendo", waves.count - 1, foe.x, foe.id)
	assert_gt(waves.burst_since, -INF, "the loudest wave's own landing bursts")
	# Earworm's notes and Bassline's boom are drawn at their own landings.
	for id: StringName in [&"earworm", &"bassline"]:
		_tell_use(main, bard_id, id, foe.id)
		var had: int = drawer.notes().count()
		_tell_bard_landing(main, bard_id, id, 0, foe.x, foe.id)
		assert_gt(drawer.notes().count(), had, "%s's landing: its notes" % id)


## Tells hero [param bard_id]'s use of [param ability] on [param foe], and shows a frame.
func _tell_use(main: Main, bard_id: int, ability: StringName, foe: int) -> void:
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, main.simulation.tick, bard_id, foe)
	used.ability_id = ability
	main.world.sim_event.emit(used)
	_frame(main, 0)


## Tells [param ability]'s landing of effect [param index] at [param x] from [param bard_id], as
## it reaches fighter [param reached] (a blow on a monster, a status on a hero), and shows a frame.
func _tell_bard_landing(
	main: Main, bard_id: int, ability: StringName, index: int, x: float, reached: int
) -> void:
	var sim: Simulation = main.simulation
	var landing: SimEvent = _effect_landed(sim, bard_id, ability, index, x)
	var held: Array[AbilityEffect] = Content.ability(ability).effects
	landing.radius = held[index].radius if index < held.size() else 0.0
	main.world.sim_event.emit(landing)
	var hero: bool = reached < Expedition.FIRST_MONSTER_ID
	var kind: SimEvent.Kind = SimEvent.Kind.STATUS_BEGAN if hero else SimEvent.Kind.HIT
	var reach := SimEvent.new(kind, sim.tick, bard_id, reached, 1)
	reach.ability_id = ability
	reach.status = AbilityEffect.Status.MIGHTY
	main.world.sim_event.emit(reach)
	_frame(main, 0)


func test_r5_a_last_landing_still_draws() -> void:
	_frame_parts = [&"effects", &"hud"]
	if Content.ability(&"ballad") == null or not SpellEffects.KINDS.has(&"ballad"):
		assert_true(SpellEffects.KINDS.has(&"ballad"), "Ballad is an ability with a visual")
		return
	var main: Main = _bard_main(_full_party(BARD))
	var sim: Simulation = main.simulation
	var bard_id: int = sim.party.heroes[MAGE_PLACE].id
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return
	var fighter: Combatant = battle.combatant(bard_id)
	# One monster left, too tough to fall until an arc is due; only the Bard acts, and only with
	# Ballad.
	var last: Combatant = battle.monsters[0]
	for monster: Combatant in battle.monsters:
		if monster != last:
			battle.deal(fighter, monster, monster.health, false, Battle.Via.ACTION)
	last.max_health *= TOUGHER
	last.health = last.max_health
	last.damage = 1
	for c: Combatant in battle.heroes:
		if c.id != bard_id:
			c.abilities.clear()
			c.pending_action = null
	for id: StringName in FOUR:
		fighter.action_ready_tick[id] = battle.tick + (0 if id == &"ballad" else 100_000)
	var drawer: BardDrawer = main.world.class_drawers.drawer(BARD) as BardDrawer
	var drawn: bool = false
	for i: int in WATCH_TICKS * 4:
		var due: bool = false
		for echo: BattleEchoes.Echo in battle.echoes:
			due = due or (echo.ability.id == &"ballad" and echo.due == battle.tick + 1)
		if due:
			last.health = 1  # the arc due next tick ends the fight
		var before: int = drawer.landings_drawn()
		_frame(main, 1)
		if due:
			assert_null(sim.expedition.battle, "the arc ended the fight")
			drawn = drawer.landings_drawn() > before
			break
	assert_true(drawn, "the arc that ended the fight was drawn")


func test_r5_a_node_taken_mid_fight_changes_no_landing() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _bard_main(_full_party(BARD))
	var bard_id: int = main.simulation.party.heroes[MAGE_PLACE].id
	var began: Array[StringName] = [
		&"crescendo", &"crescendo.fortissimo", &"crescendo.standing_ovation"
	]
	var more: Array[StringName] = began + ([&"crescendo.resonance"] as Array[StringName])
	var crescendo: AbilityDef = Content.ability(&"crescendo")
	# Standing Ovation's place as the fight began; Resonance's once it is taken.
	var index: int = crescendo.effects.size() + crescendo.augments[0].adds.size()
	var sim: Simulation = main.simulation
	sim.party.hero(bard_id).set_talents(began)
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	if sim.expedition.battle == null:
		return
	main.world.sync(0.0)  # the fight's start is heard, in a catch-up
	main.world.sync(0.0)  # and the world is caught up, so a landing told now is drawn
	var foe: Combatant = sim.expedition.battle.monsters[0]
	sim.party.hero(bard_id).set_talents(more)
	var drawer: BardDrawer = main.world.class_drawers.drawer(BARD) as BardDrawer
	var sparks: int = drawer.sparks()
	_tell_bard_landing(main, bard_id, &"crescendo", index, foe.x, foe.id)
	assert_eq(drawer.sparks(), sparks, "as the fight began, Standing Ovation's: no sparks")
	main.world.sim_event.emit(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, sim.tick, -1, -1))
	_tell_bard_landing(main, bard_id, &"crescendo", index, foe.x, foe.id)
	assert_gt(drawer.sparks(), sparks, "in a fight begun with more, Resonance's sparks")


func test_r5_the_tune_keeps_to_its_share() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _bard_main(_full_party(BARD, 1))  # in the Rogue's place, beside the Mage
	var sim: Simulation = main.simulation
	var bard_id: int = -1
	var mage_id: int = -1
	for hero: Hero in sim.party.heroes:
		bard_id = hero.id if hero.class_id == BARD else bard_id
		mage_id = hero.id if hero.class_id == &"mage" else mage_id
	assert_gt(mage_id, -1, "a Mage beside the Bard")
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	_frame(main, 0)  # the fight is heard, in a catch-up
	_frame(main, 0)  # and caught up, so what is told now is drawn
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return
	var foe: Combatant = battle.monsters[0]
	var bard: CharacterSprite = main.world.character(bard_id)
	# The furthest enemy, 10 tiles off, where the staff is longest.
	var far: float = bard.position.x / World.TILE + 10.0
	main.world.character(foe.id).position.x = far * World.TILE
	var singalong: int = -1
	for ability: AbilityDef in battle.combatant(bard_id).abilities:
		for i: int in ability.effects.size() if ability.id == &"earworm" else 0:
			var effect: AbilityEffect = ability.effects[i]
			if effect.lands == L.AROUND_TARGET and effect.does == AbilityEffect.Does.DAMAGE:
				singalong = i if singalong < 0 else singalong
	assert_gt(singalong, 0, "Singalong is held")
	var drawer: BardDrawer = main.world.class_drawers.drawer(BARD) as BardDrawer
	_tell_use(main, bard_id, &"earworm", foe.id)
	var staff: ClassDrawer.Act = drawer.find(&"staff", bard_id)
	assert_not_null(staff, "the staff flows to the far enemy")
	if staff == null:
		return
	var most: int = drawer.notes().count()
	var tune_effect: AbilityEffect = Content.ability(&"earworm").effects[0]
	var elapsed: float = 0.0
	for beat: int in tune_effect.repeats:
		while elapsed < tune_effect.delay + beat * tune_effect.every - 0.001:
			_frame(main, 0, 0.05)
			elapsed += 0.05
			most = maxi(most, drawer.notes().count())
		var had: int = drawer.notes().count()
		_tell_bard_landing(main, bard_id, &"earworm", 0, foe.x, foe.id)
		_tell_bard_landing(main, bard_id, &"earworm", singalong, foe.x, foe.id)
		assert_gt(drawer.notes().count(), had, "notes at the tune's landing %d" % beat)
		most = maxi(most, drawer.notes().count())
		if beat == 0:  # a hero casts Bassline in the same second
			var booms: int = drawer.drawn(&"bassline")
			var cast := SimEvent.new(SimEvent.Kind.ABILITY_USED, sim.tick, mage_id, foe.id)
			cast.ability_id = &"bassline"
			main.world.sim_event.emit(cast)
			assert_gt(drawer.drawn(&"bassline"), booms, "the Bassline draws")
	assert_true(drawer.acts().has(staff), "the staff stands through the tune")
	assert_lt(most, BardNotes.MOST / 3, "the tune keeps under a third of the notes kept")


# --- R6 ------------------------------------------------------------------------


func test_r6_four_pictures() -> void:
	assert_has(UiIcon.SHEETS, PICTURES, "its own sheet")
	var after: int = UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_ranger.png") + 1
	assert_eq(UiIcon.SHEETS.find(PICTURES), after, "after the Ranger's, where it stood")
	var sheet: PixelSheet = PixelSheet.load_sheet(PICTURES)
	assert_eq(sheet.part_names, PackedStringArray(FOUR), "four parts, named for the four")
	var t063: T063 = T063.new()
	var ids: Array[StringName] = FOUR.duplicate()
	ids.append(LUTE)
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
		if id != KEPT:
			assert_false(UiIcon.has_picture(id), "no picture for %s" % id)
	var def: HeroClassDef = Content.hero_class(BARD)
	var lute: StringName = def.artifact_picture if def != null else &""
	assert_eq(lute, LUTE, "the Lute's picture is its own")
	# The tab's heads.
	var main: Main = _bard_main(_bard_game(1))
	var bard: Hero = main.simulation.party.heroes[MAGE_PLACE]
	var shown: HeroWindow = _open(main, bard, HeroWindow.Page.TALENTS)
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
	var main: Main = _bard_main(_bard_game(1))
	var sim: Simulation = main.simulation
	var bard: Hero = sim.party.heroes[MAGE_PLACE]
	var said: Array[String] = []
	raise(bard, 3)
	_frame(main)
	main.hud.advance(STEP)
	# The goal of a point to spend.
	var goal: String = ""
	for line: String in main.hud.goals.lines():
		if line.contains("Bard"):
			goal = line
	assert_eq(goal, "Spend the Bard's talent points", "the goal")
	said.append(goal)
	# The journal's lines for a node taken: an ability, then an augment.
	sim.take_talent(bard.id, &"earworm")
	sim.take_talent(bard.id, &"earworm.catchy")
	_frame(main)
	main.hud.advance(STEP)
	var journal: String = "\n".join(main.hud.journal.lines())
	assert_string_contains(journal, "The Bard learns Earworm")
	assert_string_contains(journal, "The Bard learns Catchy, for Earworm")
	for line: String in main.hud.journal.lines():
		if line.contains("Bard"):
			said.append(line)
	# The frame's tip, the window's title, the roster card.
	var tip: String = HeroWindows.frame_tip(bard)
	assert_eq(tip, HeroFrameView.CLICK_TIP, "the frame tip")
	said.append(tip)
	var shown: HeroWindow = _open(main, bard, HeroWindow.Page.STATS)
	assert_eq(shown.title, "Bard", "the window's title")
	said.append(shown.title)
	said.append(shown.class_label.text)
	said.append(HeroAbilitiesTab.title(bard))
	said.append(RosterCard.tip_text(bard))
	for line: String in said:
		var lower: String = line.to_lower()
		assert_false(lower.contains("path"), "no path: '%s'" % line)
		assert_false(lower.contains("rank"), "no rank: '%s'" % line)
	_check_help_line()
	# The showcase's moment: the Bard stands in, every node taken, and the Mage is back after.
	var moment_class: StringName = Showcase.CLASS_MOMENTS.get(&"bard_actions", &"")
	assert_eq(moment_class, BARD, "the Bard's moment")
	var showcase: Showcase = _showcase_through([&"bard_actions"], BARD)
	var stood_down: Hero = showcase._moments._classes._stood_down
	assert_eq(showcase.moment(), &"ranger_actions", "the Ranger's moment next")
	var back: StringName = stood_down.class_id if stood_down != null else &""
	assert_eq(back, &"mage", "the Mage is back, then stands down for the Ranger")


## The moment holds the Bard with every node: read as it begins.
func test_r7_the_moment_holds_every_node() -> void:
	var scene: PackedScene = load(SHOWCASE_SCENE)
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(&"bard_actions")
	var bard: Hero = showcase.main.simulation.party.heroes[MAGE_PLACE]
	assert_eq(bard.class_id, BARD, "the Bard stands in for the Mage")
	var every: Array[StringName] = AbilityTree.nodes(Content.hero_class(BARD))
	assert_eq(bard.talents(), every, "holding every node")


# --- Recruiting (spec 118) -----------------------------------------------------


## The main scene with the Bard recruited and gone down in the Mage's place at camp, the tally
## window open.
func _bard_down() -> Main:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	main.ui.windows.open_window(TallyWindow.ID)
	sim.party.gold = RICH
	sim.party.set_resource(&"clay", 50)
	ArtifactFinds._find(sim.expedition, BARD, 1)
	_frame(main)
	sim.roster.recruit(BARD)
	_frame(main)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_frame(main)
	sim.roster.swap(BARD_ID, MAGE_ID)
	_frame(main)
	main.hud.advance(STEP)
	return main


func test_recruiting_on_screen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _bard_down()
	var sim: Simulation = main.simulation
	var bard: Hero = sim.party.hero(BARD_ID)
	assert_not_null(bard, "the Bard is recruited")
	if bard == null:
		return
	assert_eq(bard.class_id, BARD, "a Bard")
	assert_eq(sim.party.heroes[MAGE_PLACE], bard, "in the Mage's place")
	# Drawn as itself, from its own sheet, under its own name.
	var sprite: CharacterSprite = main.world.character(BARD_ID)
	assert_not_null(sprite, "a sprite")
	if sprite != null:
		assert_eq(sprite._sheet, PixelSheet.load_sheet(BARD_SHEET), "its own sheet")
	var frame: HeroFrameView = _frame_of(main, bard)
	assert_eq(frame.icon.texture, HeroPortrait.of(&"bard"), "its own picture on its frame")
	assert_eq(frame.name_label.text, "Bard", "under its own name")
	var shown: HeroWindow = _open(main, bard, HeroWindow.Page.STATS)
	assert_eq(shown.portrait.texture, HeroPortrait.of(&"bard"), "and in its window")
	assert_eq(shown.title, "Bard", "its window's title")
	# The tally: its bar pink over plum, its picture its own.
	var tally: TallyWindow = main.hud.tally
	main.hud.advance(STEP)
	var bar: Array = TallyWindow.CLASS_BARS.get(BARD, [])
	assert_eq(bar, [&"pink", &"plum"], "its bar's colours")
	var line: int = -1
	var rows: Array[String] = tally.rows()
	for i: int in tally.hero_lines.size():
		if rows[1 + i].begins_with("Bard "):
			line = i
	assert_gte(line, 0, "the Bard has a row: %s" % [rows])
	if line >= 0:
		assert_eq(tally.bars[line].fill, &"pink", "its bar in the tally")
		assert_eq(tally.bars[line].shade, &"plum", "over plum")
		assert_eq(tally.portraits[line].texture, HeroPortrait.of(&"bard"), "its own picture")
	_check_bard_specimen()


## The picture sheet shows the Bard's group after the Ranger's, wholly on the sheet.
func _check_bard_specimen() -> void:
	var scene: PackedScene = load("res://game/ui/picture_specimen.tscn")
	var specimen: PictureSpecimen = scene.instantiate()
	add_child_autofree(specimen)
	specimen.ui.set_room_for_test(ROOM_LARGE)
	specimen.lay_out()
	var groups: Array[String] = specimen.group_names()
	assert_eq(groups.find("Bard"), groups.find("Ranger") + 1, "after the Ranger: %s" % [groups])
	var room := Rect2(Vector2.ZERO, Vector2(ROOM_LARGE))
	for id: StringName in FOUR:
		var icons: Array[UiIcon] = specimen.icons_of(id)
		assert_eq(icons.size(), 4, "%s: four states" % id)
		for icon: UiIcon in icons:
			assert_true(room.encloses(icon.get_global_rect()), "%s: wholly on the sheet" % id)


func test_recruiting_the_wiki() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI)
	assert_true(page.contains("<h3>Bard</h3>"), "the wiki has the Bard among its classes")
	var lute: bool = page.contains("Bard&rsquo;s Lute") or page.contains("Bard's Lute")
	assert_true(lute, "the wiki names the Lute")
	assert_true(page.contains("500 gold and 25 Clay"), "and its price")
