extends "res://tests/acceptance/starters_139_test_base.gd"
## Acceptance tests for specs/139-the-starters-move-over/spec.md, one per requirement (R8 is Zak's
## reading of the wiki). The tables R1 checks against are in starters_139_test_base.gd.

## The starters' old nodes, sixty in all; fan_of_knives and shadowstep live on as new abilities.
const OLD_IDS: Array[StringName] = [
	&"prayer",
	&"renewal",
	&"blessing",
	&"sanctuary",
	&"miracle",
	&"smite",
	&"holy_fire",
	&"judgement",
	&"radiance",
	&"wrath",
	&"battle_hymn",
	&"guardian_angel",
	&"aegis",
	&"hallowed_ground",
	&"resurrection",
	&"taunt",
	&"hold_the_line",
	&"bottle_top_block",
	&"bulwark",
	&"rallying_cry",
	&"whirlwind",
	&"bloodthirst",
	&"reckless_swing",
	&"rampage",
	&"earthshaker",
	&"shield_bash",
	&"last_stand",
	&"war_banner",
	&"challenge",
	&"charge",
	&"fireball",
	&"ignite",
	&"wildfire",
	&"meteor",
	&"inferno",
	&"ice_lance",
	&"frost_nova",
	&"frost_armor",
	&"deep_freeze",
	&"blizzard",
	&"lightning_bolt",
	&"chain_spark",
	&"static_field",
	&"overload",
	&"thunderstorm",
	&"backstab",
	&"mark_for_death",
	&"finisher",
	&"ambush",
	&"killing_spree",
	&"poisoned_blades",
	&"fan_of_knives",
	&"toxic_cloud",
	&"envenom",
	&"plague",
	&"smoke_step",
	&"caltrops",
	&"dizzying_feint",
	&"shadowstep",
	&"vanish",
]
const KEPT: Array[StringName] = [&"fan_of_knives", &"shadowstep"]
## The old ids that are also something else, which stay where they are that.
const ALSO: Array[StringName] = [&"prayer", &"challenge", &"overload", &"plague"]
## The most lines a description takes on its card.
const CARD_LINES: int = 2
const FRAMES_PER_TICK: int = 6
## How many times its health each monster of R5's fight has, and the ticks each ability is
## watched for after it is made ready.
const TOUGHER: int = 200
const WATCH_TICKS: int = 60
## How many times its health each monster of R4's fight has, so none falls in its
## [constant FIGHT_TICKS], which end before the fight's 90-second limit.
const FIGHT_TOUGHER: int = 1000
const FIGHT_TICKS: int = 850
## Ticks between the times R4's fight hurts its front hero, so that Mend has someone to heal; the
## Cleric acts on the enemy between.
const HURT_EVERY: int = 600
## A fresh game's play R4 watches, from level 1, and its seeds.
const FRESH_MINUTES: int = 60
const FRESH_SEEDS: Array[int] = [1, 2, 3]
## The play R4 watches the party with every node for.
const PLAYED_MINUTES: int = 30
## How long R4's level-1 fight is watched for a heal, in ticks.
const HEAL_TICKS: int = 600
## How far, in world pixels, a body may have moved off the ring it was drawn under.
const RING_SLACK: float = 6.0
## The most frames R7 waits for a hero's goal to show.
const GOAL_FRAMES: int = 120
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")

# --- R1 ------------------------------------------------------------------------


func test_r1_knight() -> void:
	_check_class(&"knight")
	var cleave: AbilityDef = Content.ability(&"cinder_cleave")
	if cleave != null:
		var wide: AbilityDef = cleave.augmented([&"wide_arc", &"searing_edge"])
		assert_almost_eq(wide.effects[0].radius, 2.0, 0.001, "Wide Arc: radius 1.5 + 0.5")
		assert_almost_eq(wide.effects[2].radius, 2.0, 0.001, "and Searing Edge's ring with it")


func test_r1_rogue() -> void:
	_check_class(&"rogue")


func test_r1_mage() -> void:
	_check_class(&"mage")
	var comet: AbilityDef = Content.ability(&"comet_fall")
	if comet != null:
		var wide: AbilityDef = comet.augmented([&"bigger_comets"])
		assert_almost_eq(wide.effects[0].radius, 3.5, 0.001, "Bigger Comets: radius 2.5 + 1.0")


func test_r1_cleric() -> void:
	_check_class(&"cleric")
	var ground: AbilityDef = Content.ability(&"consecrate")
	if ground != null:
		var wide: AbilityDef = ground.augmented([&"wider_ground", &"blessed_floor"])
		assert_almost_eq(wide.effects[0].radius, 3.0, 0.001, "Wider Ground: radius 2 + 1")
		assert_almost_eq(wide.effects[1].radius, 0.0, 0.001, "every ally stays every ally")


# --- R2 ------------------------------------------------------------------------


func test_r2_every_node_has_its_words() -> void:
	var words_width: float = UiTip.CARD_WIDTH - UiTip.CARD_PICTURE.x - UiTip.CARD_GAP
	var count: int = 0
	for class_id: StringName in FOURS:
		var def: HeroClassDef = Content.hero_class(class_id)
		var nodes: Array[StringName] = []
		nodes.assign(def.abilities.slice(0, 1))
		nodes.append_array(AbilityTree.nodes(def))
		assert_eq(nodes.size(), 24, "%s: 24 names and descriptions" % class_id)
		count += nodes.size()
		var names: Dictionary[String, bool] = {}
		for node: StringName in nodes:
			var ability: AbilityDef = Content.ability(node)
			var augment: AugmentDef = AbilityTree.augment_of(node)
			assert_true(ability != null or augment != null, "%s is a node" % node)
			if ability == null and augment == null:
				continue
			var named: String = ability.display_name if ability != null else augment.display_name
			var line: String = ability.description if ability != null else augment.description
			assert_ne(named, "", "%s has a name" % node)
			assert_false(names.has(named), "%s's name is its own in the %s" % [node, class_id])
			names[named] = true
			var title: Array[String] = WindowText.wrap(named, words_width)
			assert_eq(title.size(), 1, "%s: '%s' on one line of the card" % [node, named])
			assert_ne(line, "", "%s has a description" % node)
			assert_true(line.ends_with("."), "%s: one plain sentence" % node)
			assert_false(line.contains("\n"), "%s: one line" % node)
			var wrapped: Array[String] = WindowText.wrap(line, words_width)
			assert_lte(wrapped.size(), CARD_LINES, "%s: '%s' fits the card" % [node, line])
	assert_eq(count, 96, "96 in all")
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _main_of(Simulation.new(1), room)
		for hero: Hero in main.simulation.party.heroes:
			_check_names_whole(main, hero, room)


## On [param hero]'s Talents tab in [param room] every node's name shows whole, within its node
## and its column, and no node lies over another.
func _check_names_whole(main: Main, hero: Hero, room: Vector2i) -> void:
	var shown: HeroWindow = _open(main, hero, HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	var tab: HeroAbilitiesTab = shown.abilities
	assert_not_null(tab, "%s %s: the abilities tab" % [room, hero.class_id])
	if tab == null:
		return
	var four: Array[StringName] = _starter_four(hero.class_id)
	var columns: Array[Rect2] = tab.columns()
	for i: int in four.size():
		var column: Rect2 = Rect2(tab.get_global_transform() * columns[i].position, columns[i].size)
		var placed: Array[AbilityNode] = [tab.node(four[i])]
		placed.append_array(tab.rows(four[i]))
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
	shown.close()


# --- R3 ------------------------------------------------------------------------


func test_r3_the_paths_are_gone() -> void:
	var wanted: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		var def: HeroClassDef = Content.hero_class(class_id)
		assert_eq(def.abilities.size(), HeroClassDef.ABILITIES, "the %s has four" % class_id)
		wanted.append_array(def.abilities)
	var trees: PackedStringArray = []
	if DirAccess.dir_exists_absolute("res://data/talents"):
		trees = DirAccess.get_files_at("res://data/talents")
	assert_eq(trees, PackedStringArray(), "data/talents holds no tree")
	wanted.sort()
	var held: Array[StringName] = Content.ability_ids().duplicate()
	held.sort()
	assert_eq(held, wanted, "the abilities are the eight classes' four")
	assert_eq(held.size(), 32, "32 abilities")
	for id: StringName in OLD_IDS:
		if KEPT.has(id):
			var ability: AbilityDef = Content.ability(id)
			var augments: int = ability.augments.size() if ability != null else 0
			assert_eq(augments, AbilityDef.AUGMENTS, "%s is the new one, with augments" % id)
			assert_has(FOURS[&"rogue"], id, "the Rogue's")
		else:
			assert_null(Content.ability(id), "%s is no ability" % id)
		assert_false(SpellEffects.KINDS.has(id) and not KEPT.has(id), "%s draws as none" % id)
	# The old ids that are something else are that.
	assert_has(AbilityDef.MOVES, &"prayer", "prayer is a move")
	assert_has(PartyOrders.GUARDIAN_SAVED, "challenge", "challenge is a guardian order")
	var augment_ids: Array[StringName] = []
	for id: StringName in Content.ability_ids():
		for each: AugmentDef in Content.ability(id).augments:
			augment_ids.append(each.id)
	assert_has(augment_ids, &"overload", "overload is an augment")
	assert_has(augment_ids, &"plague", "plague is an augment")
	assert_eq(_old_ids_named(), [] as Array[String], "no file names an old id as an ability")


## Each file under sim/, game/, tools/ and data/ that names an old id as an ability: in quotes, as
## an id is written, or as an ability's file; one of two words or more anywhere, as a whole word.
## The ids kept, the ids that are something else and the spells' kinds of the same name apart.
func _old_ids_named() -> Array[String]:
	var named: Array[String] = []
	var files: Dictionary[String, String] = {}
	for folder: String in ["res://sim", "res://game", "res://tools", "res://data"]:
		_texts_in(folder, files)
	var quoted: PackedStringArray = []
	var joined: PackedStringArray = []
	for id: StringName in OLD_IDS:
		if KEPT.has(id) or ALSO.has(id):
			continue
		if not SpellEffects.FAMILY_OF.has(id):
			quoted.append(id)
		if String(id).contains("_"):
			joined.append(id)
	var pattern := RegEx.create_from_string(
		(
			"[\"'](%s)[\"']|abilities/(%s)\\.tres|\\b(%s)\\b"
			% ["|".join(quoted), "|".join(quoted), "|".join(joined)]
		)
	)
	for path: String in files:
		var text: String = files[path]
		if path.ends_with("spell_effects.gd"):
			text = _without_kind_names(text)
		var found: RegExMatch = pattern.search(text)
		if found != null:
			named.append("%s names %s" % [path, found.get_string()])
	return named


## [param text] with each spell kind's name in quotes taken out (a kind is not an ability).
static func _without_kind_names(text: String) -> String:
	for kind: StringName in SpellEffects.FAMILY_OF:
		text = text.replace('&"%s"' % kind, '&""')
	return text


# --- R4 ------------------------------------------------------------------------


func test_r4_a_new_party_plays() -> void:
	var sim := Simulation.new(1)
	for hero: Hero in sim.party.heroes:
		var loadout: Array[StringName] = []
		for ability: AbilityDef in hero.combatant().abilities:
			loadout.append(ability.id)
		var first: Array[StringName] = [FOURS[hero.class_id][0] as StringName]
		assert_eq(loadout, first, "level 1: the %s's first" % hero.class_id)
	_check_strikes_heal(Simulation.new(1))
	# The spender at level 24.
	var at_24 := Simulation.new(1)
	for hero: Hero in at_24.party.heroes:
		raise(hero, 24)
		assert_eq(hero.talent_points(), 23, "level 24: 23 points")
	TalentSpender.spend(at_24)
	at_24.step()
	for hero: Hero in at_24.party.heroes:
		assert_eq(hero.talents().size(), 23, "the %s: 23 nodes" % hero.class_id)
		assert_eq(hero.talent_points(), 0, "and no point")
	_check_full_fight()
	# A full tree starves no ability: in 30 minutes of play each of the sixteen is used enough.
	var played: Simulation = _full_party()
	var taken: Dictionary[String, int] = {}
	for hero: Hero in played.party.heroes:
		for ability_id: StringName in FOURS[hero.class_id]:
			taken["%d %s" % [hero.id, ability_id]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = PLAYED_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(played, ticks, -1, taken, uses)
	gut.p("every node, %d minutes: %s" % [PLAYED_MINUTES, _uses_text(taken, uses)])
	var unseen: PackedStringArray = _unseen_of("every node", ticks, taken, uses, [])
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
	assert_eq(taken.size(), 16, "the sixteen counted")


## At level 1, in [param sim]'s first fight, with an ally hurt, the Cleric's strikes heal it.
func _check_strikes_heal(sim: Simulation) -> void:
	var cleric_id: int = sim.party.heroes[CLERIC_PLACE].id
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_3_MIN), "a fight at level 1")
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return
	var hurt: Combatant = battle.combatant(sim.party.heroes[0].id)
	hurt.health = maxi(1, hurt.max_health * 3 / 10)
	var healed: int = 0
	for i: int in HEAL_TICKS:
		sim.step()
		for e: SimEvent in _of_kind(sim.drain_events(), SimEvent.Kind.HEALED, cleric_id):
			healed += 1 if e.ability_id == &"" else 0
		if sim.expedition.battle == null or healed > 0:
			break
	assert_gt(healed, 0, "the Cleric's strike heals the hurt %s" % hurt.def_id)


## One fight of the party holding every node, in which no one falls: each ability that comes later
## lands later, and each repeating effect lands its every repeat, counted by its own index.
func _check_full_fight() -> void:
	var full: Simulation = _full_party()
	var fighting: Callable = func() -> bool: return full.expedition.battle != null
	assert_true(step_until(full, fighting, LIMIT_TICKS_3_MIN), "a fight")
	var battle: Battle = full.expedition.battle
	if battle == null:
		return
	for monster: Combatant in battle.monsters:
		monster.max_health *= FIGHT_TOUGHER
		monster.health = monster.max_health
		monster.damage = 1
	var front: Combatant = battle.combatant(full.party.heroes[0].id)
	var events: Array[SimEvent] = []
	for i: int in FIGHT_TICKS:
		if i % HURT_EVERY == HURT_EVERY / 2:
			front.health = mini(front.health, front.max_health * 6 / 10)  # someone for Mend
		full.step()
		events.append_array(full.drain_events())
	var fell: Array[String] = []
	for e: SimEvent in _of_kind(events, SimEvent.Kind.DIED):
		fell.append("%d at %d" % [e.source_id, e.tick])
	assert_eq(fell, [] as Array[String], "no one falls (%d monsters)" % battle.monsters.size())
	assert_eq(full.expedition.battle, battle, "the fight goes on")
	var repeating: Dictionary[StringName, Array] = {
		&"knight": [4, "Scorched Floor, Flame Columns, the Whirl and Second Wind"],
		&"rogue": [4, "Crossed Fangs, Flurry, Knives in the Floor and Barbed"],
		&"mage": [5, "Craters, Orbit Darts, Seven Stars, Scatter and Star Dust"],
		&"cleric": [2, "Consecrate and Longer Rite"],
	}
	for hero: Hero in full.party.heroes:
		var later: Array[StringName] = []
		for ability: AbilityDef in hero.combatant().abilities:
			for effect: AbilityEffect in ability.effects:
				if effect.comes_later() and not later.has(ability.id):
					later.append(ability.id)
		var expected: int = 3 if hero.class_id == &"knight" else 4
		assert_eq(later.size(), expected, "the %s's abilities that land later" % hero.class_id)
		var row: Array = repeating[hero.class_id]
		_check_repeats(events, hero, later, row[0] as int, row[1] as String)


## A fresh game starves no ability: an hour from level 1, spending every point as the headless run
## does, each ability held ten minutes is used five times.
func test_r4_a_fresh_game_uses_every_ability() -> void:
	var counts := PackedStringArray()
	for seed_value: int in FRESH_SEEDS:
		var missed: PackedStringArray = _unseen_in_a_fresh_game(seed_value, FRESH_MINUTES, counts)
		assert_eq(missed, PackedStringArray(), "seen in play:\n" + "\n".join(missed))
	gut.p("\n".join(counts))


func test_r4_worth_having_knight() -> void:
	_check_worth(&"knight")


func test_r4_worth_having_rogue() -> void:
	_check_worth(&"rogue")


func test_r4_worth_having_mage() -> void:
	_check_worth(&"mage")


func test_r4_worth_having_cleric() -> void:
	_check_worth(&"cleric")


## The party with a [param class_id] holding the nodes the spender takes at the party's level wins
## the fight at least 3 times of 5.
func _check_worth(class_id: StringName) -> void:
	var seconds: Array[float] = _path_win_seconds(class_id)
	var spent: int = AbilityTree.points_at(PATH_PARTY_LEVEL)
	gut.p(
		(
			"a %s with %d nodes: %d of %d, %s s"
			% [class_id, spent, seconds.size(), PATH_SEEDS, seconds]
		)
	)
	var says: String = (
		"a %s with %d nodes wins %d of %d" % [class_id, spent, seconds.size(), PATH_SEEDS]
	)
	assert_gte(seconds.size(), 3, says)


func test_r4_the_bare_party_loses() -> void:
	assert_eq(AbilityTree.points_at(PATH_PARTY_LEVEL), 13, "level 14 pays 13 nodes")
	# The fights' build is the spender's.
	var sim := Simulation.new(1)
	raise_party(sim, PATH_PARTY_LEVEL)
	TalentSpender.spend(sim)
	sim.step()
	for hero: Hero in sim.party.heroes:
		assert_eq(
			hero.talents(), _spent_nodes(hero), "the %s's build is the spender's" % hero.class_id
		)
		assert_eq(hero.talents().size(), 13, "13 nodes")
	var bare: int = _path_wins(&"")
	gut.p("the bare party: %d of %d" % [bare, PATH_SEEDS])
	assert_eq(bare, 0, "the bare party never beats the %s in 90 s" % PATH_FIGHT)


func test_r4_an_old_save_is_refused() -> void:
	var old: Dictionary[StringName, Array] = {
		&"knight": ["taunt", "whirlwind"],
		&"rogue": ["backstab", "smoke_step"],
		&"mage": ["fireball", "ice_lance"],
		&"cleric": ["prayer", "smite"],
	}
	var sim := Simulation.new(1)
	raise_party(sim, 10)
	var last: Dictionary = {}
	for place: int in sim.party.heroes.size():
		var data: Dictionary = sim.to_save()
		var saved: Dictionary = data["heroes"][place]
		saved["talents"] = old[StringName(saved["class"] as String)]
		var parsed: Dictionary = _through_json(data)
		assert_ne(Simulation.save_problems(parsed), PackedStringArray(), "%s: refused" % place)
		assert_null(Simulation.from_save(parsed), "it does not load")
		last = parsed
	assert_true(SaveStore.new(_save_path).write(last), "written")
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
	var main: Main = _main_of(_full_party(), ROOM_LARGE)
	for i: int in 5:
		_frame(main)
	var sim: Simulation = main.simulation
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
		monster.abilities.clear()
		monster.pending_action = null
	_frame(main, 0)
	_frame(main, 0)
	for hero: Hero in sim.party.heroes:
		for id: StringName in FOURS[hero.class_id]:
			_check_seen(main, hero.id, id)


## Makes [param id] the only action ready in the fight going on, its hero [param hero_id]'s, and
## watches it used: something drawn as it lands, its move played, and a mark or burst for its later
## landings (if it has any).
func _check_seen(main: Main, hero_id: int, id: StringName) -> void:
	var battle: Battle = main.simulation.expedition.battle
	if battle == null:
		return
	for c: Combatant in battle.heroes:
		c.pending_action = null if c.id != hero_id else c.pending_action
		for ability: AbilityDef in c.abilities:
			var now: bool = c.id == hero_id and ability.id == id
			c.action_ready_tick[ability.id] = battle.tick + (0 if now else 100_000)
	var fighter: Combatant = battle.combatant(hero_id)
	var held: AbilityDef = null
	for ability: AbilityDef in fighter.abilities:
		held = ability if ability.id == id else held
	var later: bool = false
	for effect: AbilityEffect in held.effects:
		later = later or effect.comes_later()
	var hurt: Combatant = battle.combatant(main.simulation.party.heroes[0].id)
	var sprite: CharacterSprite = main.world.character(hero_id)
	var kind: StringName = SpellEffects.KINDS.get(id, &"")
	var seen: Dictionary[String, bool] = {
		"visual": false, "move": false, "later": false, "used": false, "landed": false
	}
	var target: Array[int] = [-1]
	var watch: Callable = func(event: SimEvent) -> void:
		if event.source_id != hero_id or event.ability_id != id:
			return
		if event.kind == SimEvent.Kind.ABILITY_USED:
			target[0] = event.target_id
		seen["used"] = seen["used"] or event.kind == SimEvent.Kind.ABILITY_USED
		seen["landed"] = seen["landed"] or event.kind == SimEvent.Kind.EFFECT_LANDED
	main.world.sim_event.connect(watch)
	var spells: SpellEffects = main.effects.spell_effects
	# Only what is new since the use counts: a leftover of the fight before draws nothing of it.
	var old: Array[FxParticle] = []
	if kind != &"":
		old = spells.particles(kind)
	var rings: Array[FxRing] = main.effects.ability_effects.rings()
	var marks: Array[LaterEffects.Mark] = main.world.later_effects.shown()
	var reach: float = _ring_reach(held)
	# An ability a class's drawer has taken (spec 143) is seen as that drawer's acts.
	var drawers: ClassDrawers = main.world.class_drawers
	var drawer: ClassDrawer = drawers.drawer(main.simulation.party.hero(hero_id).class_id)
	var taken: bool = drawers.takes(id)
	var acts_at_start: int = drawer.drawn(id)
	hurt.health = hurt.max_health  # no one to heal first
	for i: int in WATCH_TICKS:
		if id == &"mend" and not seen["used"]:
			hurt.health = mini(hurt.health, hurt.max_health / 2)
		var before: Array[Node2D] = main.world.fx.nodes(LaterEffects.BUDGET)
		seen["landed"] = false
		var acts: int = drawer.drawn(id)
		var landings: int = _landings_drawn(drawer, id)
		_frame(main, 1)
		if seen["landed"] and (_new_burst(main, before) or (taken and drawer.drawn(id) > acts)):
			seen["later"] = true
		if seen["landed"] and taken and _landings_drawn(drawer, id) > landings:
			seen["later"] = true  # drawn into an act standing already: the Cleric's strip, its disc
		if taken and seen["used"] and drawer.drawn(id) > acts_at_start:
			seen["visual"] = true
		for f: int in FRAMES_PER_TICK - 1:
			if kind != &"" and seen["used"]:
				for particle: FxParticle in spells.particles(kind):
					seen["visual"] = seen["visual"] or not old.has(particle)
			for ring: FxRing in main.effects.ability_effects.rings():
				var ours: bool = _ring_is_of(main, ring, reach, hero_id, target[0])
				seen["visual"] = seen["visual"] or (seen["used"] and not rings.has(ring) and ours)
			for mark: LaterEffects.Mark in main.world.later_effects.shown():
				var own: bool = (
					mark.ability_id == id and mark.source == hero_id and not marks.has(mark)
				)
				seen["visual"] = seen["visual"] or own
				seen["later"] = seen["later"] or own
			if sprite.moves.playing() == held.move:
				seen["move"] = true
			_frame(main, 0)
	main.world.sim_event.disconnect(watch)
	assert_true(seen["used"], "%s was used" % id)
	assert_true(seen["visual"], "%s: something drawn as it lands (%s)" % [id, kind])
	assert_true(seen["move"], "%s: its hero acted %s" % [id, held.move])
	if later:
		assert_true(seen["later"], "%s: a mark or burst for its later landings" % id)


## How many later landings of [param ability_id] [param drawer] has drawn into acts standing
## already, where it draws them so (the Cleric's strip flares, its sun throws rays: spec 158), or 0.
static func _landings_drawn(drawer: ClassDrawer, ability_id: StringName) -> int:
	var cleric: ClericDrawer = drawer as ClericDrawer
	var drawn: int = 0
	if cleric == null:
		return drawn
	for act: ClassDrawer.Act in cleric.acts():
		if act.ability_id != ability_id:
			continue
		var strip: ClericConsecrate.Strip = cleric.shape_of(act) as ClericConsecrate.Strip
		var sun: ClericSunburst.Sun = cleric.shape_of(act) as ClericSunburst.Sun
		drawn += strip.flares if strip != null else 0
		drawn += sun.throws if sun != null else 0
	return drawn


## The reach of the ring [AbilityEffects] draws as [param ability] is used (its first blow on many),
## in world pixels, or 0 for none.
static func _ring_reach(ability: AbilityDef) -> float:
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.DAMAGE and AbilityEffects._many(effect):
			var tiles: float = (
				effect.radius if effect.radius > 0.0 else AbilityEffects.RING_EVERYONE
			)
			return tiles * World.TILE
	return 0.0


## True when [param ring] is the one a use by [param hero_id] on [param target] draws: its reach,
## and on the floor under the user or the target (within [constant RING_SLACK]).
static func _ring_is_of(main: Main, ring: FxRing, reach: float, hero_id: int, target: int) -> bool:
	if reach <= 0.0 or not is_equal_approx(ring.reach, reach):
		return false
	for id: int in [hero_id, target]:
		var body: CharacterSprite = main.world.character(id)
		if body != null and absf(ring.position.x - body.position.x) <= RING_SLACK:
			return true
	return false


# --- R6 ------------------------------------------------------------------------


func test_r6_sixteen_pictures() -> void:
	var t063: T063 = T063.new()
	var all: Array[StringName] = []
	for class_id: StringName in FOURS:
		all.append_array(FOURS[class_id])
	var mine: Dictionary[String, StringName] = {}
	for sheet_path: String in UiIcon.SHEETS:
		for part: String in PixelSheet.load_sheet(sheet_path).part_names:
			if not all.has(StringName(part)):
				var other: Image = UiIcon.picture(StringName(part)).get_image()
				mine[Marshalls.raw_to_base64(other.get_data())] = StringName(part)
	var place: int = 0
	for class_id: StringName in FOURS:
		var path: String = "res://assets/sprites/ui/pictures_%s.png" % class_id
		assert_eq(UiIcon.SHEETS.find(path), place, "%s's sheet where it stood" % class_id)
		place += 1
		var four: Array[StringName] = _starter_four(class_id)
		var sheet: PixelSheet = PixelSheet.load_sheet(path)
		assert_eq(sheet.part_names, PackedStringArray(four), "four parts, named for the four")
		for id: StringName in four:
			assert_true(UiIcon.has_picture(id), "%s has a picture" % id)
			if not UiIcon.has_picture(id):
				continue
			var image: Image = UiIcon.picture(id).get_image()
			assert_eq(Vector2(image.get_size()), Vector2(16, 16), "%s: 16x16" % id)
			var key: String = Marshalls.raw_to_base64(image.get_data())
			assert_false(mine.has(key), "%s is not %s" % [id, mine.get(key, &"")])
			mine[key] = id
			assert_true(t063._on_palette(image), "%s: in the master palette" % id)
			assert_gt(t063._opaque(image), 40, "%s: a picture, not a speck" % id)
		for i: int in four.size():
			for j: int in range(i + 1, four.size()):
				if not UiIcon.has_picture(four[i]) or not UiIcon.has_picture(four[j]):
					continue
				var a: Image = UiIcon.picture(four[i]).get_image()
				var b: Image = UiIcon.picture(four[j]).get_image()
				var apart: int = t063._differing(a, b)
				assert_gte(
					apart, T063.GLANCE_PIXELS, "%s and %s differ plainly" % [four[i], four[j]]
				)
	t063.free()
	for id: StringName in OLD_IDS:
		if not KEPT.has(id):
			assert_false(UiIcon.has_picture(id), "no picture for %s" % id)
	# The tab's heads, for each starter.
	var main: Main = _main_of(Simulation.new(1), ROOM_LARGE)
	for hero: Hero in main.simulation.party.heroes:
		var shown: HeroWindow = _open(main, hero, HeroWindow.Page.TALENTS)
		main.hud.advance(STEP)
		assert_not_null(shown.abilities, "the %s's abilities tab" % hero.class_id)
		if shown.abilities == null:
			continue
		var heads: Array[AbilityNode] = shown.abilities.heads()
		var four: Array[StringName] = _starter_four(hero.class_id)
		assert_eq(heads.size(), 4, "four heads")
		for i: int in heads.size():
			assert_eq(heads[i].node_id, four[i] as StringName, "head %d" % i)
			assert_eq(heads[i].picture.texture, UiIcon.picture(four[i]), "%s's own" % four[i])
		shown.close()


# --- R7 ------------------------------------------------------------------------


func test_r7_no_words_of_paths() -> void:
	var main: Main = _main_of(Simulation.new(1), ROOM_LARGE)
	var sim: Simulation = main.simulation
	var said: Array[String] = []
	for hero: Hero in sim.party.heroes:
		var named: String = hero.def().display_name
		raise(hero, 3)
		var goal: String = ""
		for i: int in GOAL_FRAMES:  # a goal just done holds its place a while
			_frame(main)
			main.hud.advance(STEP)
			for line: String in main.hud.goals.lines():
				goal = line if line.begins_with("Spend") and line.contains(named) else goal
			if not goal.is_empty():
				break
		assert_eq(goal, "Spend the %s's talent points" % named, "the goal")
		said.append(goal)
		var second: StringName = FOURS[hero.class_id][1]
		var augment: AugmentDef = Content.ability(second).augments[0]
		sim.take_talent(hero.id, second)
		sim.take_talent(hero.id, AbilityTree.node_of(second, augment.id))
		_frame(main)
		main.hud.advance(STEP)
		var journal: String = "\n".join(main.hud.journal.lines())
		var ability_name: String = Content.ability(second).display_name
		assert_string_contains(journal, "The %s learns %s" % [named, ability_name])
		var line: String = "The %s learns %s, for %s" % [named, augment.display_name, ability_name]
		assert_string_contains(journal, line)
		for each: String in main.hud.journal.lines():
			if each.contains(named):
				said.append(each)
		var tip: String = HeroWindows.frame_tip(hero)
		assert_eq(tip, HeroFrameView.CLICK_TIP, "the frame tip")
		said.append(tip)
		var shown: HeroWindow = _open(main, hero, HeroWindow.Page.TALENTS)
		main.hud.advance(STEP)
		assert_eq(shown.title, named, "the window's title")
		for label: Label in _shown_labels(shown):
			said.append(label.text)
		said.append(HeroAbilitiesTab.title(hero))
		said.append(RosterCard.tip_text(hero))
		shown.close()
	for line: String in said:
		var lower: String = line.to_lower()
		for word: String in ["path", "rank", "tier"]:
			assert_false(lower.contains(word), "no %s: '%s'" % [word, line])
	_check_help_line()
	# The showcase: no moment names a path; the starters' moments run, every node held.
	for row: Array in Showcase.ROWS:
		var caption: String = (row[1] as String).to_lower()
		for words: String in ["skill path", "a path", "path ranks", "rank up", "tier", "capstone"]:
			assert_false(caption.contains(words), "no %s: '%s'" % [words, caption])
	assert_false(Showcase.names().has(&"talent_tree"), "the path tree's moment goes")
	var moments: Array[StringName] = [
		&"knight_actions", &"rogue_actions", &"mage_actions", &"cleric_actions"
	]
	_showcase_through(moments, &"mage")
	var scene: PackedScene = load(SHOWCASE_SCENE)
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	for moment: StringName in moments:
		showcase.skip_to(moment)
		var class_id: StringName = Showcase.CLASS_MOMENTS[moment]
		for hero: Hero in showcase.main.simulation.party.heroes:
			if hero.class_id == class_id:
				var every: Array[StringName] = AbilityTree.nodes(hero.def())
				assert_eq(hero.talents(), every, "the %s holds every node" % class_id)
