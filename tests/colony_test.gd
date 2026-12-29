class_name ColonyTest
extends GutTest
## What every Colony test shares: keys and the mouse pushed into the viewport as the
## window would send them, heroes raised to a level, a simulation stepped until something holds,
## the main scene, and files of this process's own under user://, deleted after each test and
## after the last one.
##
## A test script extends this or a fixture under tests/support/ built on it, by its class name:
## [HudFixture] for a HUD over a simulation of its own, [MainFixture] for the main scene, or one of
## theirs for a window, a stage or a fight. When a second test needs a helper, it moves here or
## into a fixture rather than being copied: the harness check refuses a helper defined in more than
## two test scripts. A script that overrides after_each or after_all calls super() in it, or its
## files are left behind.
##
## The helpers named with a leading underscore are for the scripts that extend this, which call
## them by those names.

const MAIN_SCENE: PackedScene = preload("res://game/main.tscn")

## A frame, at 60 a second, and how many a tick lasts at the game's pace.
const STEP: float = 1.0 / 60.0
const FRAMES_PER_TICK: int = roundi(60.0 / GamePace.TICKS_A_SECOND)

## The most ticks a test steps while it waits for something, by how long a wait it allows: fifty
## minutes of play, ten, five, three, and a minute and a half.
const LIMIT_TICKS: int = 30_000
const LIMIT_TICKS_10_MIN: int = 6000
const LIMIT_TICKS_5_MIN: int = 3000
const LIMIT_TICKS_3_MIN: int = 1800
const LIMIT_TICKS_90_S: int = 900
## The places of the Rogue, the Bard and the Cleric in a new party's four (formation order). Each is
## its role's, where [method stand_in] puts another hero of that role.
const ROGUE_PLACE: int = 1
const BARD_PLACE: int = 2
const CLERIC_PLACE: int = 3
## The full party's play: level 30, every node, from Mossy Hollow stage 18, with the camp upgrades
## that `dev.py sim --seed=1 --minutes=120 --buy-upgrades --spend-talents --winding` bought.
const FULL_LEVEL: int = 30
const FULL_STAGE: int = 18
const FULL_UPGRADES: Dictionary = {
	"fat_purse": 3, "field_medicine": 10, "quick_march": 10, "sharp_blades": 3, "stout_armor": 3
}

## A colour for each number a test shows over one fighter ([method number_over]).
const NUMBER_HUES: Array[StringName] = [
	&"white",
	&"gold",
	&"bone",
	&"soft",
	&"faint",
	&"knight",
	&"mage",
	&"rogue",
	&"cleric",
	&"knight_hot",
	&"mage_hot"
]

## The class [method add_recruit_class] adds, a copy of the Knight that can be recruited.
const RECRUIT_CLASS: StringName = &"test_recruit"

## The paths [method save_path] has handed out; each is deleted with its backup and temporary file.
var _saved_paths: Array[String] = []
## The classes [method add_class_like] put among those the data has.
var _made_classes: Array[StringName] = []
## The data's own recruited classes [method add_recruit_class] took out, put back after the test.
var _hidden_classes: Dictionary[StringName, HeroClassDef] = {}


func _ready() -> void:
	super()
	# Also as each test starts, after its script's before_each: many override it without super().
	if gut != null and not gut.start_test.is_connected(_still_windows):
		gut.start_test.connect(_still_windows)


## Windows open and close in one frame in tests; a test of their ease turns it on.
func before_each() -> void:
	UiWindow.eases = false


func after_each() -> void:
	UiWindow.eases = true
	_delete_saved_files()
	_remove_made_classes()
	_restore_hidden_classes()


## Also after the last test: a Main with a save store saves again when GUT frees it, which is
## after after_each has run.
func after_all() -> void:
	_delete_saved_files()
	_remove_made_classes()
	_restore_hidden_classes()


func _still_windows(_test_name: String) -> void:
	UiWindow.eases = false


# --- Input --------------------------------------------------------------------


## Presses and releases [param keycode] (with Shift held if [param shift]), as the window would.
func press(keycode: Key, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.shift_pressed = shift
		event.pressed = pressed
		get_viewport().push_input(event)


## Moves the mouse to [param at], in the world's screen pixels (640x360), with the left button
## down if [param held].
func mouse_move(at: Vector2, held: bool = false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	get_viewport().push_input(event, true)


## Presses or releases [param button] at [param at], in the world's screen pixels.
func mouse_button(at: Vector2, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = at
	event.global_position = at
	if button == MOUSE_BUTTON_LEFT and pressed:
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(event, true)


## Moves the mouse to [param at] and clicks [param button] there, in the world's screen pixels.
## The mouse stays where it clicked.
func click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	mouse_move(at)
	mouse_button(at, true, button)
	mouse_button(at, false, button)


# --- A hero's level and talents -----------------------------------------------


## Gives [param hero] the experience of [param level] (so it levels up as in play, gaining its
## points) and full health.
static func raise(hero: Hero, level: int) -> void:
	hero.gain_xp(Hero.xp_for_level(level) - hero.xp)
	hero.health = hero.max_health()


## [method raise]s every hero of [param simulation]'s party to [param level].
static func raise_party(simulation: Simulation, level: int) -> void:
	for hero: Hero in simulation.party.heroes:
		raise(hero, level)


## [method raise]s [param hero] to [param level] with its talent points spent, and its paragon
## points unless [param keep_paragon]: it asks nothing of the player.
static func raise_spent(hero: Hero, level: int, keep_paragon: bool = false) -> void:
	raise(hero, level)
	_spend_talents(hero)
	if not keep_paragon:
		var quickness: TrainingDef.Stat = TrainingDef.Stat.QUICKNESS
		hero.paragon.set_rank(quickness, hero.paragon.rank(quickness) + hero.paragon.points())
	hero.health = hero.max_health()


## Sets [param hero] at [param level] outright (as [method set_level_keeping_health]), its health
## full.
static func set_level(hero: Hero, level: int) -> void:
	set_level_keeping_health(hero, level)
	hero.health = hero.max_health()


## Sets [param hero] at [param level] outright, its experience that level's. It does not level up
## through the levels between (no points gained) and does not touch its health.
static func set_level_keeping_health(hero: Hero, level: int) -> void:
	hero.level = level
	hero.xp = Hero.xp_for_level(level)


## [method set_level]s every hero of [param simulation]'s party to [param level].
static func set_party_level(simulation: Simulation, level: int) -> void:
	for hero: Hero in simulation.party.heroes:
		set_level(hero, level)


## Asks [param sim] to take [param node] for [param hero] and steps once; returns what was told.
static func take_talent(sim: Simulation, hero: Hero, node: StringName) -> Array[SimEvent]:
	sim.training.take_talent(hero.id, node)
	return run_ticks(sim, 1)


## Spends every talent point of [param hero]'s level as [TalentSpender] would.
static func _spend_talents(hero: Hero) -> void:
	hero.set_talents(_spent_nodes(hero))


## The nodes [TalentSpender] takes for [param hero], of a class of four abilities, with every
## point of its level: the first open node on each.
static func _spent_nodes(hero: Hero) -> Array[StringName]:
	var def: HeroClassDef = Content.hero_class(hero.class_id)
	var taken: Array[StringName] = []
	for i: int in AbilityTree.points_at(hero.level):
		var open: Array[StringName] = AbilityTree.open(def, taken)
		if open.is_empty():
			break
		taken.append(open[0])
	return taken


## Every node of [param class_id], as [method AbilityTree.nodes] lists them.
static func _every_node(class_id: StringName) -> Array[StringName]:
	return AbilityTree.nodes(Content.hero_class(class_id))


## The first [param steps] nodes of [param class_id], as [method AbilityTree.nodes] lists them: each
## can be taken once those before it are.
static func _first_nodes(class_id: StringName, steps: int) -> Array[StringName]:
	return AbilityTree.nodes(Content.hero_class(class_id)).slice(0, steps)


# --- Who is in the colony -----------------------------------------------------


## Every class with its four abilities, in play or not, in [method Content.hero_class_ids] order.
static func finished_classes() -> Array[StringName]:
	return Content.hero_class_ids().filter(
		func(id: StringName) -> bool: return Content.hero_class(id).is_finished()
	)


## Every class in play.
static func classes_in_play() -> Array[StringName]:
	return Content.classes_in_play()


## Those in play that no new game starts with: found in a cache, and recruited.
static func classes_to_find() -> Array[StringName]:
	return classes_in_play().filter(
		func(id: StringName) -> bool: return not Party.STARTING_CLASSES.has(id)
	)


## Every class drawn as itself, with its four abilities or not yet: one without a figure of its own
## looks like another.
static func classes_drawn() -> Array[StringName]:
	return Content.hero_class_ids().filter(
		func(id: StringName) -> bool: return Content.hero_class(id).look() == id
	)


## The hero of [param class_id] in [param party]'s colony, going down or benched, or null: it has at
## most one of a class.
static func hero_of(party: Party, class_id: StringName) -> Hero:
	for hero: Hero in party.roster():
		if hero.class_id == class_id:
			return hero
	return null


## Puts a hero of [param class_id] in place [param place] of [param party]'s four (left out, its
## role's: the Mage goes in the Rogue's), in the place of the hero standing there: with that hero's
## id and the party's camp upgrades, at level 1. Returns it.
static func stand_in(party: Party, class_id: StringName, place: int = -1) -> Hero:
	var def: HeroClassDef = Content.hero_class(class_id)
	var at: int = place if place >= 0 else int(def.role)
	var made := Hero.new(party.heroes[at].id, def)
	made.upgrades = party.upgrades
	party.heroes[at] = made
	return made


## Puts a hero of class [param def] on [param sim]'s bench at [param level] (outright, as
## [method set_level_keeping_health]), its health full and its artifact found. Its id is
## [param id], or one past the colony's highest for 0. Returns it.
static func bench_hero(sim: Simulation, def: HeroClassDef, level: int = 1, id: int = 0) -> Hero:
	var newest: int = 0
	for hero: Hero in sim.party.roster():
		newest = maxi(newest, hero.id)
	var made := Hero.new(id if id > 0 else newest + 1, def)
	made.upgrades = sim.upgrades
	made.level = level
	made.xp = Hero.xp_for_level(level)
	made.health = made.max_health()
	sim.party.bench.append(made)
	if not sim.party.artifacts.has(def.id):
		sim.party.artifacts.append(def.id)
	return made


## [method bench_hero] for the first [param count] classes in play the colony has no hero of, in the
## content's order; returns them.
static func bench_others(sim: Simulation, count: int, level: int = 1) -> Array[Hero]:
	var made: Array[Hero] = []
	for class_id: StringName in classes_in_play():
		if made.size() < count and not sim.party.has_class(class_id):
			made.append(bench_hero(sim, Content.hero_class(class_id), level))
	return made


## Opens [param sim]'s notice board, as a beaten guardian does: its places are empty, and fill on
## the next step.
static func open_board(sim: Simulation) -> void:
	sim.requests.restore(0, &"", &"", 0, 0)


## Recruits each of [param class_ids] onto [param sim]'s bench through the roster, as the player
## does, a step each; the purse holds what it held before, and what the steps told is dropped.
static func bring_to_camp(sim: Simulation, class_ids: Array[StringName]) -> void:
	var gold: int = sim.party.gold
	for class_id: StringName in class_ids:
		var def: HeroClassDef = Content.hero_class(class_id)
		if not sim.party.artifacts.has(class_id):
			sim.party.artifacts.append(class_id)
		sim.party.gold = def.recruit_gold
		if def.recruit_resource != &"":
			sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		sim.roster.recruit(class_id)
		sim.step()
	sim.drain_events()
	sim.party.gold = gold


## Gives the benched hero of [param class_id] a short trip to [param area] with a haul of 60, as a
## save would: [param left] ticks from back, or back already for 0. Returns the hero's id.
static func give_trip(
	sim: Simulation, class_id: StringName, left: int = 0, area: StringName = &"claypits"
) -> int:
	var id: int = hero_of(sim.party, class_id).id
	sim.gathering.restore(id, area, &"short_trip", left, 60, left == 0)
	return id


## A party of [param classes] (their artifacts found) at [constant FULL_LEVEL] with every node,
## standing at Mossy Hollow stage [param stage] with [constant FULL_UPGRADES].
static func full_party(
	classes: Array[StringName] = Party.STARTING_CLASSES, stage: int = FULL_STAGE
) -> Simulation:
	var data: Dictionary = winding_simulation(1).to_save()
	var artifacts: Array[String] = []
	for place: int in classes.size():
		var saved: Dictionary = data["heroes"][place]
		saved["class"] = String(classes[place])
		saved["level"] = FULL_LEVEL
		saved["xp"] = Hero.xp_for_level(FULL_LEVEL)
		saved["talents"] = _every_node(classes[place]).map(func(n: StringName) -> String: return n)
		if not Party.STARTING_CLASSES.has(classes[place]):
			artifacts.append(String(classes[place]))
	data["artifacts"] = artifacts
	data["upgrades"] = FULL_UPGRADES.duplicate()
	for field: String in ["last_stable_depth", "deepest_depth", "target_depth"]:
		data[field] = stage
	return Simulation.from_save(_through_json(data), Labyrinth.Shape.WINDING)


## [param classes] (every finished one, unsaid) in parties of one hero for each role: the starting
## four, then those that are recruited, a role with nobody left to give it filled by its starter.
## Those not in play stand in parties of their own, after the others: a hero on its way in moves
## nobody who is.
static func class_parties(classes: Array[StringName] = finished_classes()) -> Array[Array]:
	var parties: Array[Array] = [Party.STARTING_CLASSES]
	for in_play: bool in [true, false]:
		var first: int = parties.size()
		for class_id: StringName in classes:
			var def: HeroClassDef = Content.hero_class(class_id)
			if def.in_play() != in_play or Party.STARTING_CLASSES.has(class_id):
				continue
			var starter: StringName = Party.STARTING_CLASSES[def.role]
			var into: int = first
			while into < parties.size() and parties[into][def.role] != starter:
				into += 1
			if into == parties.size():
				parties.append(Party.STARTING_CLASSES.duplicate())
			parties[into][def.role] = class_id
	return parties


# --- Where the party is -------------------------------------------------------


## A new game whose every stage is winding: rooms on three floors, joined by tunnels and ladders.
static func winding_simulation(seed_value: int = 1) -> Simulation:
	return Simulation.new(seed_value, Labyrinth.Shape.WINDING)


## The winding labyrinth of [param seed_value]: the first area's, as [method winding_simulation]
## has it, or with an [param area_label] another area's.
static func winding_labyrinth(seed_value: int = 1, area_label: String = "") -> Labyrinth:
	return Labyrinth.new(seed_value, area_label, Labyrinth.Shape.WINDING)


## Puts [param sim]'s party at the start of stage [param depth]: [param deepest] is the deepest it
## has been, [param stable] the last stage it holds, [param target] the one it heads for (the one
## it is on, for 0). Nothing is told of it.
static func put_on_stage(
	sim: Simulation, depth: int, deepest: int, stable: int, target: int = 0
) -> void:
	var e: Expedition = sim.expedition
	e.depth = depth
	e.x = sim.labyrinth.level(depth).chambers[0].rect.position.x
	e.deepest_depth = deepest
	e.last_stable_depth = stable
	e.target_depth = target if target > 0 else depth


## Puts [param sim]'s party on stage [param depth], [param back] tiles of course short of its
## guardian's chamber (the one the way on leaves from) and walking in, auto-push off: the next
## steps start the guardian's fight. With
## [param reached] the stage counts as reached (the deepest at least [param depth]); with
## [param held], the stage above it is the last one held. Returns the guardian's chamber.
static func before_guardian(
	sim: Simulation, depth: int, back: float = 0.0, reached: bool = false, held: bool = false
) -> LabyrinthChamber:
	var e: Expedition = sim.expedition
	var level: LabyrinthLevel = sim.labyrinth.level(depth)
	var line: StageCourse = level.course
	var shaft: LabyrinthChamber = level.chambers[ChamberRules.way_on_room(line)]
	var stretch: Vector2 = line.stretch_of(shaft.index)
	sim.set_auto_push(false)
	e.depth = depth
	if reached:
		e.deepest_depth = maxi(e.deepest_depth, depth)
	if held:
		e.last_stable_depth = depth - 1
	e.target_depth = depth + 1
	# A distance along the stage's course: a tile outside the chamber's stretch, on the side the
	# course comes from (a flat stage's first chamber is come to from beyond it).
	if shaft.index > 0:
		e.x = stretch.x - 1.0 - back
		e.facing = 1
	else:
		e.x = stretch.y + 1.0 + back
		e.facing = -1
	return shaft


## Steps [param sim] to the start of its next fight of three monsters or more and gives the monsters
## twenty times their health and the heroes three, so that it lasts.
func to_a_long_fight(sim: Simulation) -> void:
	var begins: Callable = func() -> bool:
		var battle: Battle = sim.expedition.battle
		return battle != null and battle.tick <= 1 and battle.monsters.size() >= 3
	assert_true(step_until(sim, begins, LIMIT_TICKS), "setup: a fight of three monsters")
	for fighter: Combatant in sim.expedition.battle.fighters():
		fighter.max_health *= 3 if fighter.team == Combatant.Team.HEROES else 20
		fighter.health = fighter.max_health


## [param hero] of [param battle] has half its health at most, for whoever acts on a hurt ally, and
## a monster's blow is behind it, for whoever undoes one: one that got past its shield, if it has any.
static func keep_hurt(battle: Battle, hero: Combatant) -> void:
	if hero.memory.hurts.is_empty():
		var shield: float = 0.0
		if hero.has_status(AbilityEffect.Status.SHIELDED):
			shield = hero.status(AbilityEffect.Status.SHIELDED).amount
		battle.deal(battle.monsters[0], hero, ceili(shield) + 1, false, Battle.Via.STRIKE)
	hero.health = mini(hero.health, hero.max_health / 2)


## True while [param sim]'s fight holds a guardian.
static func guardian_fought(sim: Simulation) -> bool:
	return CombatEffects.battle_guardian(sim) != null


## Ends [param sim]'s fight in hand, if there is one, as a fight the heroes win ends: its statuses
## end, the heroes keep the health they fought down to, the chamber is cleared, the end is told
## with the next step's events, and the party travels on (resting first if its pace asks).
static func end_fight(sim: Simulation) -> void:
	var run: Expedition = sim.expedition
	if run.battle == null:
		return
	run.battle.end()
	run._take_battle_events()
	run._end_battle(true)


## Every hero of [param sim] at 0 health.
static func _wipe(sim: Simulation) -> void:
	for hero: Hero in sim.party.heroes:
		hero.health = 0


# --- Playing on ---------------------------------------------------------------


## The ticks in [param seconds] of play.
static func ticks_in(seconds: float) -> int:
	return roundi(seconds * Simulation.TICKS_PER_SECOND)


## Steps [param sim] [param ticks] times and returns every event told.
static func run_ticks(sim: Simulation, ticks: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in ticks:
		sim.step()
		events.append_array(sim.drain_events())
	return events


## Steps [param sim] until an event of [param kind] is told and returns every event told, those of
## that step too. After [param limit] ticks without one, fails the test.
func run_until_told(sim: Simulation, kind: SimEvent.Kind, limit: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in limit:
		var fresh: Array[SimEvent] = run_ticks(sim, 1)
		events.append_array(fresh)
		if _kinds_of(fresh).has(kind):
			return events
	fail_test("no %s within %d ticks" % [SimEvent.Kind.find_key(kind), limit])
	return events


## Steps [param simulation] a tick at a time until [param done] returns true, checking before each
## tick. After [param limit] ticks without it, fails the test and returns false.
func step_until(simulation: Simulation, done: Callable, limit: int) -> bool:
	for i: int in limit:
		if done.call():
			return true
		simulation.step()
	if done.call():
		return true
	fail_test("not done within %d ticks" % limit)
	return false


## Steps [param battle] [param ticks] times, or until it is over, and returns every event told.
static func run_battle(battle: Battle, ticks: int = Battle.MAX_TICKS + 10) -> Array[SimEvent]:
	var events: Array[SimEvent] = battle.drain_events()
	for i: int in ticks:
		if battle.result() != Battle.Result.ONGOING:
			break
		battle.step()
		events.append_array(battle.drain_events())
	return events


# --- What was told ------------------------------------------------------------


## The events of [param events] of [param kind] (and from [param source], unless it is -2), in
## order.
static func _of_kind(
	events: Array[SimEvent], kind: SimEvent.Kind, source: int = -2
) -> Array[SimEvent]:
	return events.filter(
		func(event: SimEvent) -> bool:
			return event.kind == kind and (source == -2 or event.source_id == source)
	)


## The events of [param events] of any of [param kinds], in order.
static func _of_kinds(events: Array[SimEvent], kinds: Array[SimEvent.Kind]) -> Array[SimEvent]:
	return events.filter(func(event: SimEvent) -> bool: return kinds.has(event.kind))


static func _kinds_of(events: Array[SimEvent]) -> Array[SimEvent.Kind]:
	var kinds: Array[SimEvent.Kind] = []
	kinds.assign(events.map(func(event: SimEvent) -> SimEvent.Kind: return event.kind))
	return kinds


static func _ticks_of(events: Array[SimEvent]) -> Array[int]:
	var ticks: Array[int] = []
	ticks.assign(events.map(func(event: SimEvent) -> int: return event.tick))
	return ticks


## What [param event] says, as text: its kind by name (so that a kind added among the others leaves
## the rest as they were), its tick, source, target, amount and flag, and what else it carries.
static func event_line(event: SimEvent) -> String:
	var line: String = SimEvent.Kind.find_key(event.kind)
	line += " %d %d %d" % [event.tick, event.source_id, event.target_id]
	line += " %d %s" % [event.amount, event.flag]
	if event.ability_id != &"":
		line += " %s" % event.ability_id
	if event.status >= 0:
		line += " status %d" % event.status
	if event.later:
		line += " later"
	if event.x != 0.0 or event.radius != 0.0:
		line += (
			" at %s within %s" % [Recorded.decimal(event.x, 3), Recorded.decimal(event.radius, 3)]
		)
	if event.grade != 0:
		line += " grade %d" % event.grade
	return line


## [method event_line] of each of [param events], to compare two runs by or a run with what it
## should tell.
static func event_lines(events: Array[SimEvent]) -> Array[String]:
	var lines: Array[String] = []
	lines.assign(events.map(event_line))
	return lines


## A later landing of fighter [param source]'s [param ability_id], its effect [param index],
## at [param x] tiles, told now.
static func _effect_landed(
	sim: Simulation, source: int, ability_id: StringName, index: int, x: float
) -> SimEvent:
	var event := SimEvent.new(SimEvent.Kind.EFFECT_LANDED, sim.tick, source, index)
	event.ability_id = ability_id
	event.x = x
	return event


# --- Data of a test's own -----------------------------------------------------


## A hero's class to fight with in a test: 100 health, 10 damage a second and nothing that rolls or
## mends; each of [param overrides] (a field's name to its value) set over that. As a class not of
## the starting four it has an artifact and a price; with no abilities, no cache holds it.
static func make_hero_def(role: HeroClassDef.Role, overrides: Dictionary = {}) -> HeroClassDef:
	var def := HeroClassDef.new()
	def.id = &"test_hero"
	def.display_name = "Test hero"
	def.role = role
	def.max_health = 100
	def.damage = 10
	def.armor = 0
	def.attack_interval = 1.0
	def.windup = 0.3
	def.attack_range = 1.0
	def.move_speed = 2.0
	def.crit_chance = 0.0
	def.heal_power = 0
	def.health_per_level = 10
	def.damage_per_level = 1
	def.artifact_name = "Test Trinket"
	def.recruit_gold = 100
	def.microskills = [&"lockpicker"]
	def.microskill_levels = [2]
	for key: String in overrides:
		def.set(key, overrides[key])
	return def


## A monster to fight in a test: small, level 1, 100 health, 5 damage a second, slow; each of
## [param overrides] (a field's name to its value) set over that.
static func make_monster_def(overrides: Dictionary = {}) -> MonsterDef:
	var def := MonsterDef.new()
	def.id = &"test_monster"
	def.display_name = "Test monster"
	def.size = MonsterDef.Size.SMALL
	def.base_level = 1
	def.max_health = 100
	def.damage = 5
	def.armor = 0
	def.attack_interval = 1.0
	def.windup = 0.3
	def.attack_range = 1.0
	def.move_speed = 1.0
	def.crit_chance = 0.0
	def.xp = 1
	def.gold_min = 1
	def.gold_max = 2
	for key: String in overrides:
		def.set(key, overrides[key])
	return def


## Puts a class that can be recruited among the classes the data has, until the test ends: a copy
## of [param like] under [param id], named [param display_name], of its role and drawn as it, with
## copies of its abilities; its artifact is found at chance 0.12 and it asks 300 gold and 40
## glowcaps. Returns its definition, for the test to change.
func add_class_like(like: StringName, id: StringName, display_name: String) -> HeroClassDef:
	var def: HeroClassDef = Content.hero_class(like).duplicate() as HeroClassDef
	def.id = id
	def.display_name = display_name
	def.artifact_name = "%s's Trinket" % display_name
	def.artifact_chance = 0.12
	def.recruit_gold = 300
	def.recruit_resource = &"glowcaps"
	def.recruit_resource_count = 40
	def.looks_like = Content.hero_class(like).look()
	# A class's abilities are its own: the copy fights with copies of them.
	var own: Array[StringName] = []
	for ability_id: StringName in def.abilities:
		var copy: AbilityDef = Content.ability(ability_id).duplicate() as AbilityDef
		copy.id = StringName("%s_%s" % [id, ability_id])
		_put_content(Content.Kind.ABILITIES, copy.id, copy)
		own.append(copy.id)
	def.abilities = own
	_put_content(Content.Kind.HEROES, id, def)
	_made_classes.append(id)
	return def


## Puts [constant RECRUIT_CLASS] among the classes the data has, until the test ends: a copy of the
## Knight ([method add_class_like]), its artifact the Test Whistle. Until then it is the only class
## to find: the data's own recruited classes are taken out. Returns its id.
func add_recruit_class() -> StringName:
	if _made_classes.has(RECRUIT_CLASS):
		return RECRUIT_CLASS
	keep_classes(Party.STARTING_CLASSES)
	add_class_like(&"knight", RECRUIT_CLASS, "Test Recruit").artifact_name = "Test Whistle"
	return RECRUIT_CLASS


## Takes every class but [param kept] out of the data until the test ends: a test that counts who is
## still to be found counts the same when the game has a hero more.
func keep_classes(kept: Array[StringName]) -> void:
	for class_id: StringName in Content.hero_class_ids():
		if not kept.has(class_id):
			_hidden_classes[class_id] = Content.hero_class(class_id)
	for class_id: StringName in _hidden_classes:
		_put_content(Content.Kind.HEROES, class_id, null)


## Takes the classes [method add_class_like] made out of the data again.
func _remove_made_classes() -> void:
	for class_id: StringName in _made_classes:
		for id: StringName in Content.hero_class(class_id).abilities:
			_put_content(Content.Kind.ABILITIES, id, null)
		_put_content(Content.Kind.HEROES, class_id, null)
	_made_classes.clear()


## Puts back the classes [method keep_classes] took out of the data.
func _restore_hidden_classes() -> void:
	for class_id: StringName in _hidden_classes:
		_put_content(Content.Kind.HEROES, class_id, _hidden_classes[class_id])
	_hidden_classes.clear()


## Adds [param def] to [param kind] under [param key], or with null takes it out; the kind's ids
## listed again as [Content] lists them on loading, read-only, so a definition put in and taken
## out leaves them as they were for the next script. Tests change Content's lists only here.
static func _put_content(kind: Content.Kind, key: StringName, def: Resource) -> void:
	Content._load()
	if def == null:
		Content._defs[kind].erase(key)
	else:
		Content._defs[kind][key] = def
	var ids: Array[StringName] = Content._listed(
		Content._defs[kind], Content.KINDS[kind]["order"] as Content.Order
	)
	ids.make_read_only()
	Content._ids[kind] = ids


## [param data] written as JSON and read back, as a save file holds it.
static func _through_json(data: Dictionary) -> Dictionary:
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data))
	return parsed


# --- The game on screen -------------------------------------------------------


## The main scene, instantiated and not yet in the tree: no save store and no window settings
## (a Main outside a played game makes neither), no sound settings.
func make_main() -> Main:
	return MAIN_SCENE.instantiate() as Main


## A [method make_main] in the tree that entered it with [param text] as its save, in this script's
## own file ([method save_path]). Free it: it saves again as it goes.
func main_on_save(text: String) -> Main:
	var file: FileAccess = FileAccess.open(save_path(), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var main: Main = make_main()
	main.save_store = SaveStore.new(save_path())
	add_child(main)
	return main


## A view of [param labyrinth] in the tree as the world makes it (each stage its own place, in
## the look of [param area]), with [param stage] built.
func zoned_view(labyrinth: Labyrinth, stage: int, area: StringName = &"") -> LabyrinthView:
	var view := LabyrinthView.new()
	view.labyrinth = labyrinth
	view.zoned = true
	view.area = area
	add_child_autofree(view)
	view.set_focus(Vector2(0.0, labyrinth.level(stage).floor_y))
	return view


## Waits for the frame's draw, so a control's [code]_draw[/code] has recorded what it painted.
func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## Counts every draw of [param item] from now on, in the one place of the array returned:
## [param into], for one count of several items.
static func draws_of(item: CanvasItem, into: Array[int] = [0]) -> Array[int]:
	item.draw.connect(func() -> void: into[0] += 1)
	return into


## Shows a blow's number of [param amount] over [param target_id], in a colour of its own for each
## [param index]: blows of one colour told together join into one number.
static func number_over(effects: CombatEffects, target_id: int, amount: int, index: int) -> void:
	effects.numbers.show_number(target_id, amount, &"damage", NUMBER_HUES[index], false)


## Runs the bars' clock ([method UiBar.step], which every blink on screen keeps, and which earlier
## tests leave anywhere) on to the start of [param step].
static func to_bar_step(step: int) -> void:
	for i: int in 400:
		if UiBar.step() == step:
			return
		UiBar.tick(0.01)
	push_error("the bars' clock never came to step %d" % step)


## Brings the shared blink to the start of its whole half.
static func to_blink_whole() -> void:
	to_bar_step(0)


## Brings the shared blink to the start of its dim half.
static func to_blink_dim() -> void:
	to_bar_step(FramePiece.DIM_FROM)


## Every Label under [param node], at any depth, in tree order.
static func _labels_in(node: Node) -> Array[Label]:
	var found: Array[Label] = []
	found.assign(node.find_children("*", "Label", true, false))
	return found


## Those of [method _labels_in] on show with something to read.
static func _shown_labels(node: Node) -> Array[Label]:
	return _labels_in(node).filter(
		func(label: Label) -> bool:
			return label.is_visible_in_tree() and not label.text.strip_edges().is_empty()
	)


## The colour [param label] writes in.
static func _colour(label: Label) -> Color:
	return label.get_theme_color(&"font_color")


## [param node]'s path from [param root], with a node the engine named ("@HBoxContainer@354", a
## count of the nodes made before it) called by its class and its place among its siblings.
static func path_under(root: Node, node: Node) -> String:
	var parts: PackedStringArray = []
	var at: Node = node
	while at != root and at != null:
		var named: String = String(at.name)
		if named.begins_with("@"):
			named = "%s#%d" % [at.get_class(), at.get_index()]
		parts.insert(0, named)
		at = at.get_parent()
	return "/".join(parts)


# --- A figure -----------------------------------------------------------------


## Calls [param make] as if no sprite had been made in this process yet, and returns what it
## returns: a sprite made in it has the first sprite's phase and seed whatever ran before (a
## [CharacterSprite] takes both from how many were made before it). The count then goes on from
## where it was, past the [param made] sprites [param make] made that stay.
static func as_first_sprite(make: Callable, made: int = 1) -> Variant:
	var made_so_far: int = CharacterSprite._created
	CharacterSprite._created = 0
	var result: Variant = make.call()
	CharacterSprite._created = made_so_far + made
	return result


## Advances [param sprite] by [param seconds] in frames of a sixtieth of a second.
static func advance_for(sprite: CharacterSprite, seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		sprite.advance(STEP)


## The part [param part_name] of character [param sprite], wherever it hangs: on the body, or (the
## Tinker's drone) beside it.
static func sprite_part(sprite: Node, part_name: StringName) -> Sprite2D:
	return sprite.find_child(String(part_name), true, false) as Sprite2D


## The rig [param sprite]'s parts hang on.
static func rig_of(sprite: CharacterSprite) -> Node2D:
	return sprite.get_node("Mirror/Rig") as Node2D


## Where the bottom middle of [param sprite]'s pivot pixel stands, after the rig's pose.
static func rig_feet(sprite: CharacterSprite) -> Vector2:
	return rig_of(sprite).transform * Vector2(0.5, 1.0)


## A body for monster [param id]'s sheet in [param area] at [param t] and [param u], posed by
## [param moves].
static func posed_monster(
	moves: MonsterMoves, id: StringName, t: float, u: float, area: StringName = &"mossy_hollow"
) -> MonsterBody:
	var body := MonsterBody.new(null, MonsterMoves.sheet_of(id), moves.hover())
	body.t = t
	body.u = u
	body.attacking = u > 0.0
	body.area = area
	body.light = Deepglow.of_area(body.area)
	body.reset()
	moves.pose(body)
	return body


# --- Files --------------------------------------------------------------------


## Holds [param found], which the game came to and no one chose, to what is on record for this
## script as [param what] ([Recorded]).
func assert_as_recorded(what: String, found: Variant) -> void:
	var script: String = (get_script() as Script).resource_path
	var text: String = str(found)
	if Recorded.is_writing():
		Recorded.keep(script, what, text)
	var held: String = Recorded.of(script).get(what, "nothing on record")
	assert_eq(
		Recorded.as_held(text),
		held,
		(
			"%s, as on record; if it is meant to move: python tools/dev.py record --only=%s"
			% [what, script.get_file().get_basename()]
		)
	)


## A file of this process's own under user:// (every worktree on the machine shares user://),
## named for the test script and [param tag]. It is deleted, with its backup and temporary files,
## after each test and after the last one.
func save_path(tag: String = "", extension: String = "save") -> String:
	var script_name: String = (get_script() as Script).resource_path.get_file().get_basename()
	var file_name: String = script_name if tag.is_empty() else "%s_%s" % [script_name, tag]
	var path: String = "user://%s_%d.%s" % [file_name, OS.get_process_id(), extension]
	if not _saved_paths.has(path):
		_saved_paths.append(path)
	return path


func _delete_saved_files() -> void:
	for path: String in _saved_paths:
		for file: String in DirAccess.get_files_at(path.get_base_dir()):
			if file.begins_with(path.get_file()):
				DirAccess.remove_absolute(path.get_base_dir().path_join(file))
