extends HeroWindowFixture
## Spec 380, R3: what every hero class holds, whatever its abilities are. Its numbers are those of
## its table ([ClassTable]) and every node has its words; the spender fills its tree; a hero with
## the whole tree lands every repeat and leaves no ability unused; the nodes it has taken by the
## party's level win a fight the bare party loses; and it is shown under its name, in its colour. A
## class added to [code]data/heroes/[/code] is held to it with no test of its own but its table: to
## its numbers at once, to the rest once it has its four abilities.
## (R1 to R4 and R7 of specs 129 and 136 to 139, and the recruiting of 117 to 120; that its
## abilities are drawn is test_380_every_drawer's.)

## The most lines a description takes on its card.
const CARD_LINES: int = 2
## The fight a hero's spent nodes must win and the bare party loses: Old Crypt's guardian, made
## weak ([WeakGuardians]), against a party of [constant PARTY_LEVEL], on this many battle seeds. The
## party is old enough that a Witch Doctor's nodes are worth more to it than the Cleric whose place
## it takes: at level 13 they are not.
const GUARDIAN: StringName = &"bone_lord"
const GUARDIAN_LEVEL: int = 21
const PARTY_LEVEL: int = 22
const BATTLES: int = 5
const WINS: int = 3
## A fight in which nothing falls: how many times its health each monster has, and the ticks
## watched.
const TOUGHER: int = 1000
const FIGHT_TICKS: int = 850
## Ticks between the times that fight hurts its front hero, so that one who heals has someone to
## heal, and one who gives back the damage it has kept has some; between, it acts on the enemy.
const HURT_EVERY: int = 600
## How long it is kept hurt: whoever acts on a hurt ally has its turn before another has healed it.
const HURT_FOR: int = 30
## Every ability seen in play: how long one must have been held to count, and how often it must
## have been used by then.
const HELD_MINUTES: int = 10
const LEAST_USES: int = 5
const TICKS_A_MINUTE: int = 60 * Simulation.TICKS_PER_SECOND
## The play watched of a party with every node, and of a new game, on each of its seeds.
const FULL_MINUTES: int = 30
const FRESH_MINUTES: int = 60
const FRESH_SEEDS: Array[int] = [1, 2, 3]
## The stage from which a party with every node, whoever is in it, loses a fight now and then: so
## hard pressed that somebody is hurt as often as the abilities ask that wait for it.
const HARD_PRESSED: int = 30
## Ticks in which a hero at level 1 strikes a few times.
const STRIKE_TICKS: int = 300

# --- Its data ------------------------------------------------------------------


func test_r3_its_numbers_are_its_tables() -> void:
	for class_id: StringName in Content.hero_class_ids():
		var table: ClassTable = ClassTable.of(class_id)
		assert_not_null(table, "the %s has a table in %s" % [class_id, ClassTable.FOLDER])
		if table != null:
			var wrong: PackedStringArray = table.problems(Content.hero_class(class_id))
			assert_eq(wrong, PackedStringArray(), "\n".join(wrong))


func test_r3_an_ability_is_one_classs() -> void:
	var held: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		held.append_array(Content.hero_class(class_id).abilities)
	held.sort()
	var all: Array[StringName] = Content.ability_ids().duplicate()
	all.sort()
	assert_eq(held, all, "every ability under data/abilities is in one class's four")


func test_r3_every_node_has_its_words() -> void:
	var width: float = UiTip.CARD_WIDTH - UiTip.CARD_PICTURE.x - UiTip.CARD_GAP
	for class_id: StringName in finished_classes():
		var def: HeroClassDef = Content.hero_class(class_id)
		var names: Dictionary[String, bool] = {}
		for node: StringName in def.abilities.slice(0, 1) + AbilityTree.nodes(def):
			var ability: AbilityDef = Content.ability(node)
			var augment: AugmentDef = AbilityTree.augment_of(node)
			var named: String = ability.display_name if ability != null else augment.display_name
			var line: String = ability.description if ability != null else augment.description
			assert_false(names.has(named), "%s's name is its own in the %s" % [node, class_id])
			names[named] = true
			var title: Array[String] = WindowText.wrap(named, width)
			assert_eq(title.size(), 1, "%s: '%s' on one line of the card" % [node, named])
			assert_true(line.ends_with("."), "%s: '%s' is a sentence" % [node, line])
			assert_false(line.contains("\n"), "%s: of one line" % node)
			var wrapped: Array[String] = WindowText.wrap(line, width)
			assert_lte(wrapped.size(), CARD_LINES, "%s: '%s' fits the card" % [node, line])
		assert_eq(names.size(), 24, "the %s: 24 names" % class_id)


# --- Its tree ------------------------------------------------------------------


## At the party's level as [method _spend_talents] has it, and all of it at the last level that
## pays.
func test_r3_the_spender_fills_its_tree() -> void:
	for classes: Array[StringName] in class_parties():
		var sim := Simulation.new(1)
		for place: int in classes.size():
			raise(stand_in(sim.party, classes[place], place), PARTY_LEVEL)
		TalentSpender.spend(sim)
		sim.step()
		for hero: Hero in sim.party.heroes:
			assert_eq(hero.talents(), _spent_nodes(hero), "the %s's nodes" % hero.class_id)
			raise(hero, AbilityTree.last_paying_level())
		TalentSpender.spend(sim)
		sim.step()
		for hero: Hero in sim.party.heroes:
			var taken: Array[StringName] = hero.talents()
			var nodes: Array[StringName] = _every_node(hero.class_id)
			taken.sort()
			nodes.sort()
			assert_eq(taken, nodes, "the %s holds every node" % hero.class_id)
			assert_eq(hero.talent_points(), 0, "the %s: and no point is left" % hero.class_id)


## A fight of two or more monsters that never fall and barely hurt, every hero holding every node.
func test_r3_every_repeat_lands() -> void:
	for classes: Array[StringName] in class_parties():
		var sim: Simulation = full_party(classes)
		var two: Callable = func() -> bool:
			return sim.expedition.battle != null and sim.expedition.battle.monsters.size() >= 2
		assert_true(step_until(sim, two, LIMIT_TICKS_5_MIN), "a fight of two or more")
		var battle: Battle = sim.expedition.battle
		if battle == null:
			continue
		for monster: Combatant in battle.monsters:
			monster.max_health *= TOUGHER
			monster.health = monster.max_health
			monster.damage = 1
		var front: Combatant = battle.combatant(sim.party.heroes[0].id)
		var events: Array[SimEvent] = []
		for i: int in FIGHT_TICKS:
			if i % HURT_EVERY >= HURT_EVERY / 2 and i % HURT_EVERY < HURT_EVERY / 2 + HURT_FOR:
				front.health = mini(front.health, front.max_health * 6 / 10)
				front.memory.kept = front.max_health - front.health
			events.append_array(run_ticks(sim, 1))
		assert_eq(_of_kind(events, SimEvent.Kind.DIED).size(), 0, "%s: no one falls" % [classes])
		assert_eq(sim.expedition.battle, battle, "%s: the fight goes on" % [classes])
		for hero: Hero in sim.party.heroes:
			_check_repeats(events, hero)


## Every ability of [param hero]'s with an effect that comes later lands one in [param events] of a
## fight, and each effect that repeats lands its every repeat, for each laying of it that had time
## to, counted by its own index in the ability as the hero holds it. A landing on a target that has
## fallen is not told, so this holds only while each target outlives its repeats.
func _check_repeats(events: Array[SimEvent], hero: Hero) -> void:
	var end: int = events[-1].tick
	var held: Dictionary[StringName, AbilityDef] = {}
	for ability: AbilityDef in hero.combatant().abilities:
		held[ability.id] = ability
	var landed: Dictionary[String, int] = {}
	var due: Dictionary[String, int] = {}
	for e: SimEvent in events:
		if e.source_id != hero.id or not held.has(e.ability_id):
			continue
		var key: String = "%s %d" % [e.ability_id, e.target_id]
		if e.kind == SimEvent.Kind.EFFECT_LANDED:
			landed[key] = landed.get(key, 0) + 1
		elif e.kind == SimEvent.Kind.EFFECT_LAID and e.tick + e.amount < end:
			due[key] = due.get(key, 0) + held[e.ability_id].effects[e.target_id].repeats
	for id: StringName in held:
		for index: int in held[id].effects.size():
			var effect: AbilityEffect = held[id].effects[index]
			if not effect.comes_later():
				continue
			var key: String = "%s %d" % [id, index]
			var wanted: int = due.get(key, 0)
			var count: int = landed.get(key, 0)
			assert_gte(wanted, effect.repeats, "%s: a whole laying" % key)
			assert_gte(count, wanted, "%s: landed %d of %d" % [key, count, wanted])


# --- Its worth -----------------------------------------------------------------


func test_r3_its_nodes_win_a_fight_the_bare_party_loses() -> void:
	assert_eq(_wins(&""), 0, "the bare party never beats the %s in 90 s" % GUARDIAN)
	var told: PackedStringArray = []
	for class_id: StringName in finished_classes():
		var wins: int = _wins(class_id)
		var says: String = "with a %s's nodes, %d of %d" % [class_id, wins, BATTLES]
		assert_gte(wins, WINS, says)
		told.append(says)
	gut.p("; ".join(told))


## How many of [constant BATTLES] the starting four win, no one holding a node but the hero of
## [param class_id] (no one, if empty), standing in for the starter of its role if it is not one of
## the four: it has the nodes [TalentSpender] takes with its level's points.
func _wins(class_id: StringName) -> int:
	var wins: int = 0
	for seed_value: int in BATTLES:
		var party := Party.new()
		if class_id != &"" and not Party.STARTING_CLASSES.has(class_id):
			stand_in(party, class_id)
		var heroes: Array[Combatant] = []
		for hero: Hero in party.heroes:
			raise(hero, PARTY_LEVEL)
			if hero.class_id == class_id:
				_spend_talents(hero)
			heroes.append(hero.combatant())
		var def: MonsterDef = WeakGuardians.made_weak(GUARDIAN)
		var monsters: Array[Combatant] = [Combatant.from_monster(def, GUARDIAN_LEVEL, 100)]
		var battle := Battle.new(heroes, monsters, 0.0, 14.0, true, SimRng.new(seed_value * 7 + 1))
		while battle.result() == Battle.Result.ONGOING and battle.tick < LIMIT_TICKS_90_S:
			battle.step()
		wins += 1 if battle.result() == Battle.Result.HEROES_WON else 0
	return wins


## Where the party is hard pressed: Mend and Turn It Back wait for an ally below 70% of its health.
func test_r3_a_full_tree_starves_no_ability() -> void:
	for classes: Array[StringName] in class_parties():
		var sim: Simulation = full_party(classes, HARD_PRESSED)
		var held: Dictionary[String, int] = {}
		for hero: Hero in sim.party.heroes:
			for id: StringName in hero.def().abilities:
				held["%d %s" % [hero.id, id]] = 0
		_check_used(sim, held, FULL_MINUTES, false)


## From level 1, buying upgrades and spending points as they come.
func test_r3_a_fresh_game_uses_every_ability() -> void:
	for seed_value: int in FRESH_SEEDS:
		var sim: Simulation = winding_simulation(seed_value)
		var held: Dictionary[String, int] = {}
		for hero: Hero in sim.party.heroes:
			held["%d %s" % [hero.id, hero.def().abilities[0]]] = 0
		_check_used(sim, held, FRESH_MINUTES, true)


## Plays [param sim] for [param minutes], buying and spending if [param growing], and checks that
## every ability held for [constant HELD_MINUTES] of them was used [constant LEAST_USES] times.
## [param held] has the tick each ability was taken, by "<hero id> <ability id>"; one taken in play
## joins it.
func _check_used(
	sim: Simulation, held: Dictionary[String, int], minutes: int, growing: bool
) -> void:
	var uses: Dictionary[String, int] = {}
	for i: int in minutes * TICKS_A_MINUTE:
		if growing:
			var cheapest: StringName = sim.upgrades.cheapest_affordable(sim.party)
			if cheapest != &"":
				sim.camp.buy_upgrade(cheapest)
			TalentSpender.spend(sim)
		sim.step()
		for e: SimEvent in sim.drain_events():
			var key: String = "%d %s" % [e.source_id, e.ability_id]
			if e.kind == SimEvent.Kind.ABILITY_USED:
				uses[key] = uses.get(key, 0) + 1
			elif e.kind == SimEvent.Kind.TALENT_TAKEN and Content.ability(e.ability_id) != null:
				held[key] = sim.tick
	var counts: PackedStringArray = []
	for key: String in held:
		var count: int = uses.get(key, 0)
		var played: float = float(sim.tick - held[key]) / TICKS_A_MINUTE
		var says: String = "%s %d in %.0f min" % [key.get_slice(" ", 1), count, played]
		counts.append(says)
		if played >= HELD_MINUTES:
			assert_gte(count, LEAST_USES, says)
	gut.p(", ".join(counts))


# --- Its strikes ---------------------------------------------------------------


## The ordinary strike of a class whose strikes mend heals an ally who is hurt; any other hero's
## hurts the enemy, whatever its role and its healing power.
func test_r3_only_a_mending_strike_heals() -> void:
	for class_id: StringName in Content.hero_class_ids():
		var party := Party.new()
		var hero: Hero = hero_of(party, class_id)
		if hero == null:
			hero = stand_in(party, class_id)
		var heroes: Array[Combatant] = []
		for each: Hero in party.heroes:
			heroes.append(each.combatant())
		var def: MonsterDef = make_monster_def({"max_health": 1_000_000, "damage": 1})
		var battle := Battle.new(
			heroes, [Combatant.from_monster(def, 1, 100)], 0.0, 14.0, true, SimRng.new(1)
		)
		var healed: int = 0
		var struck: int = 0
		for i: int in STRIKE_TICKS:
			battle.heroes[0].health = battle.heroes[0].max_health * 3 / 10
			battle.step()
			for e: SimEvent in battle.drain_events():
				if e.source_id == hero.id and e.ability_id == &"":
					healed += 1 if e.kind == SimEvent.Kind.HEALED else 0
					struck += 1 if e.kind == SimEvent.Kind.HIT else 0
		var heals: bool = hero.def().strikes_mend
		assert_eq(healed > 0, heals, "the %s's strikes heal: %d" % [class_id, healed])
		assert_eq(struck > 0, not heals, "the %s's strikes hurt: %d" % [class_id, struck])


# --- On screen -----------------------------------------------------------------


func test_r3_it_is_shown_as_itself() -> void:
	for classes: Array[StringName] in class_parties():
		var main: Main = _party_of(classes, ROOM_LARGE)
		main.ui.windows.open_window(TallyWindow.ID)
		_frame(main)
		for place: int in classes.size():
			_check_shown(main, place, "from the start")
		main.free()


## At a camp each recruit goes down in its role's spot, and then each starter it sent to camp.
func test_r3_a_swapped_in_hero_is_shown_as_itself() -> void:
	var main: Main = _party_of(Party.STARTING_CLASSES, ROOM_LARGE)
	var sim: Simulation = main.simulation
	for class_id: StringName in finished_classes():
		if not sim.party.has_class(class_id):
			bench_hero(sim, Content.hero_class(class_id))
	main.ui.windows.open_window(TallyWindow.ID)
	_frame(main)
	for turn: String in ["the recruits", "the starters again"]:
		for hero: Hero in sim.party.bench.duplicate():
			sim.expedition._start_rest()
			sim.roster.swap(hero.id)
			_frame(main)
			var place: int = hero.def().role
			assert_eq(sim.party.heroes[place], hero, "%s: the %s down" % [turn, hero.class_id])
			_check_shown(main, place, "swapped in")


## The hero in place [param place] is itself wherever the screen shows it: its class's sheet in
## the world, and its picture and name, in its class's colour, on its frame, in its window and on
## its line of the tally.
func _check_shown(main: Main, place: int, how: String) -> void:
	var hero: Hero = main.simulation.party.heroes[place]
	var what: String = "the %s, %s: " % [hero.class_id, how]
	var named: String = hero.def().display_name
	var picture: Texture2D = HeroPortrait.of(hero.class_id)
	var colour: Color = UiColours.colour(hero.class_id)
	assert_ne(colour, Deepglow.MISSING, what + "has a colour")
	var sheet: PixelSheet = PixelSheet.load_sheet(main.world.looks.sheet_of(hero.class_id))
	assert_eq(main.world.character(hero.id)._sheet, sheet, what + "its sheet in the world")
	var frame: HeroFrameView = _frame_of(main, hero)
	assert_eq(frame.name_label.text, named, what + "its frame's name")
	assert_eq(_colour(frame.name_label), colour, what + "and in its colour")
	assert_eq(frame.icon.texture, picture, what + "its frame's picture")
	var shown: HeroWindow = _open(main, hero, HeroWindow.Page.HERO)
	assert_eq(shown.title, named, what + "its window's title")
	assert_eq(_colour(shown.title_label), colour, what + "and in its colour")
	assert_eq(shown.portrait.texture, picture, what + "its window's picture")
	shown.close()
	var tally: TallyWindow = main.hud.tally
	assert_eq(tally.name_labels[place].text, named, what + "its line in the tally")
	assert_eq(_colour(tally.name_labels[place]), colour, what + "and in its colour")
	assert_eq(tally.portraits[place].texture, picture, what + "its picture there")
	assert_eq(tally.bars[place].fill, hero.class_id, what + "its bar there")
	assert_eq(tally.bars[place].shade, &"", what + "of its colour alone")


func test_r3_the_wiki_tells_of_it() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI).replace("&rsquo;", "'")
	for class_id: StringName in classes_in_play():
		var def: HeroClassDef = Content.hero_class(class_id)
		var told: Array[String] = ["<h3>%s</h3>" % def.display_name]
		if not Party.STARTING_CLASSES.has(class_id):
			var paid: String = Content.resource_def(def.recruit_resource).display_name
			told.append(def.artifact_name)
			told.append("%d gold and %d %s" % [def.recruit_gold, def.recruit_resource_count, paid])
		for words: String in told:
			assert_true(page.contains(words), "the %s: '%s'" % [class_id, words])
