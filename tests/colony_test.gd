class_name ColonyTest
extends GutTest
## What every Colony test shares: keys and the mouse pushed into the viewport as the
## window would send them, heroes raised to a level, a simulation stepped until something holds,
## the main scene, and files of this process's own under user://, deleted after each test and
## after the last one.
##
## A test script extends this, directly, through a fixture under tests/support/ ([HudFixture]
## for a HUD over a simulation of its own, [MainFixture] for the main scene) or through a
## per-spec base (`*_test_base.gd`) built on one. When a second test needs a helper, it moves here
## or into a fixture rather than being copied: the harness check refuses a helper defined in
## more than two test scripts. A script that overrides after_each or after_all calls super() in
## it, or its files are left behind.
##
## The helpers named with a leading underscore are for the scripts that extend this, which call
## them by those names.

const MAIN_SCENE: PackedScene = preload("res://game/main.tscn")

## The most ticks a test steps while it waits for something, by how long a wait it allows: fifty
## minutes of play, ten, five, three, and a minute and a half.
const LIMIT_TICKS: int = 30_000
const LIMIT_TICKS_10_MIN: int = 6000
const LIMIT_TICKS_5_MIN: int = 3000
const LIMIT_TICKS_3_MIN: int = 1800
const LIMIT_TICKS_90_S: int = 900
## How long a headless run may take to beat the Slime King.
const KING_LIMIT_MINUTES: float = 60.0
## The fight each path must win and the bare party loses: Old Crypt's guardian at its own
## level, against a party of [constant PATH_PARTY_LEVEL], on [constant PATH_SEEDS] battle seeds.
const PATH_FIGHT: StringName = &"bone_lord"
const PATH_FIGHT_LEVEL: int = 15
const PATH_PARTY_LEVEL: int = 14
const PATH_SEEDS: int = 5
## The Mage's place in a new party's four (formation order), where a stand-in goes, and the
## Cleric's, where a healer's goes.
const MAGE_PLACE: int = 2
const CLERIC_PLACE: int = 3
## Every ability seen in play: how long one must have been held to count, and how often an action
## must have been used by then (a passive must have fired once).
const HELD_MINUTES: int = 10
const ACTION_USES: int = 5
## The full party's play: level 30, every node, from Mossy Hollow stage 18, with the camp upgrades
## that `dev.py sim --seed=1 --minutes=120 --buy-upgrades --spend-talents --winding` bought.
const FULL_LEVEL: int = 30
const FULL_STAGE: int = 18
const FULL_UPGRADES: Dictionary = {
	"fat_purse": 3, "field_medicine": 10, "quick_march": 10, "sharp_blades": 3, "stout_armor": 3
}

## What a field of an ability's effect is when a row of a test's table leaves it out.
const EFFECT_DEFAULTS: Dictionary = {
	"does": AbilityEffect.Does.DAMAGE,
	"radius": 0.0,
	"delay": 0.0,
	"repeats": 1,
	"every": 0.0,
	"scale": AbilityEffect.Scale.FIGHTER_HEALING,
}

## The class [method add_recruit_class] adds, a copy of the Knight that can be recruited.
const RECRUIT_CLASS: StringName = &"test_recruit"

## The paths [method save_path] has handed out; each is deleted with its backup and temporary file.
var _saved_paths: Array[String] = []
## True while [constant RECRUIT_CLASS] is among the classes the data has.
var _recruit_added: bool = false
## The data's own recruited classes [method add_recruit_class] took out, put back after the test.
var _hidden_classes: Dictionary[StringName, HeroClassDef] = {}


func after_each() -> void:
	_delete_saved_files()
	_remove_recruit_class()
	_restore_hidden_classes()


## Also after the last test: a Main with a save store saves again when GUT frees it, which is
## after after_each has run.
func after_all() -> void:
	_delete_saved_files()
	_remove_recruit_class()
	_restore_hidden_classes()


# --- Input ---------------------------------------------------------------------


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


# --- The party -----------------------------------------------------------------


## Gives [param hero] the experience of [param level] (so it levels up as in play, gaining its
## points) and full health.
func raise(hero: Hero, level: int) -> void:
	hero.gain_xp(Hero.xp_for_level(level) - hero.xp)
	hero.health = hero.max_health()


## [method raise]s every hero of [param simulation]'s party to [param level].
func raise_party(simulation: Simulation, level: int) -> void:
	for hero: Hero in simulation.party.heroes:
		raise(hero, level)


## Sets [param hero] at [param level] outright, its experience that level's. It does not level up
## through the levels between (no points gained) and does not touch its health.
func set_level_keeping_health(hero: Hero, level: int) -> void:
	hero.level = level
	hero.xp = Hero.xp_for_level(level)


## Sets every hero of [param simulation]'s party at [param level] outright (as
## [method set_level_keeping_health]), and its health full.
func set_party_level(simulation: Simulation, level: int) -> void:
	for hero: Hero in simulation.party.heroes:
		set_level_keeping_health(hero, level)
		hero.health = hero.max_health()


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


## Spends [param hero]'s talent points on its tree's first path, then its second, then its third, in
## order, giving each path the XP its deepest node held needs.
static func _spend_talents(hero: Hero) -> void:
	var tree: TalentTreeDef = Content.talent_tree(hero.class_id)
	var order: Array[StringName] = tree.path(0).nodes.duplicate()
	order.append_array(tree.path(1).nodes)
	order.append_array(tree.path(2).nodes)
	var taken: Array[StringName] = order.slice(0, TalentRules.talent_points_at(hero.level))
	hero.set_talents(taken)
	for node: StringName in taken:
		give_rank(hero, node)


## Gives [param hero]'s path of [param node] the XP the node's tier needs, if it has less.
static func give_rank(hero: Hero, node: StringName) -> void:
	var tree: TalentTreeDef = Content.talent_tree(hero.class_id)
	var needed: int = tree.rank_needed(node)
	var path: int = tree.path_of(node)
	if needed > 0 and hero.ranks.rank(path, tree) < needed:
		hero.ranks.set_xp(path, tree.rank_xp[needed - 1])


# --- Talents worth having (specs 051 and 109) ---------------------------------


## The game time of the first win over the Slime King from seed [param seed_value], or -1, and
## the wipes before it; spending as `dev.py sim --spend-talents` does if [param spending].
func _until_king(seed_value: int, spending: bool) -> Array[float]:
	var sim := Simulation.new(seed_value)
	var wipes: int = 0
	for i: int in roundi(KING_LIMIT_MINUTES * 60.0 * Simulation.TICKS_PER_SECOND):
		if spending:
			TalentSpender.spend(sim)
		var fight: Battle = sim.expedition.battle
		sim.step()
		for e: SimEvent in sim.drain_events():
			if e.kind == SimEvent.Kind.PARTY_WIPED:
				wipes += 1
			elif e.kind == SimEvent.Kind.GUARDIAN_SLAIN and fight != null:
				if fight.combatant(e.source_id).def_id == &"slime_king":
					return [sim.seconds(), float(wipes)] as Array[float]
	return [-1.0, float(wipes)] as Array[float]


## Checks that spending reaches the first Slime King win sooner, with fewer wipes, on seeds 1 to 5.
func _check_king_sooner() -> void:
	var report: PackedStringArray = []
	for seed_value: int in range(1, 6):
		var plain: Array[float] = _until_king(seed_value, false)
		var spent: Array[float] = _until_king(seed_value, true)
		var line: String = (
			"seed %d: without %.0f s, %d wipes; with %.0f s, %d wipes"
			% [seed_value, plain[0], plain[1], spent[0], spent[1]]
		)
		report.append(line)
		assert_gt(spent[0], 0.0, "with talents the King falls, " + line)
		assert_true(plain[0] < 0.0 or spent[0] < plain[0], "sooner, " + line)
		assert_lt(spent[1], plain[1], "with fewer wipes, " + line)
	gut.p("\n".join(report))


## Wins out of [constant PATH_SEEDS] against [constant PATH_FIGHT], with [param class_id]'s hero
## holding the five nodes of path [param path] and nothing else (no one, if [param class_id] is
## empty; a class of four abilities, whatever [param path], the nodes [TalentSpender] takes with
## the points of [constant PATH_PARTY_LEVEL]). With
## [param standing] a hero of that class stands in place [param place].
func _path_wins(
	class_id: StringName, path: int, standing: StringName = &"", place: int = MAGE_PLACE
) -> int:
	return _path_win_seconds(class_id, path, standing, place).size()


## As [method _path_wins], the seconds each win took, in seed order.
func _path_win_seconds(
	class_id: StringName, path: int, standing: StringName = &"", place: int = MAGE_PLACE
) -> Array[float]:
	var wins: Array[float] = []
	for seed_value: int in PATH_SEEDS:
		var party := Party.new()
		if standing != &"":
			stand_in(party, standing, place)
		var heroes: Array[Combatant] = []
		for hero: Hero in party.heroes:
			raise(hero, PATH_PARTY_LEVEL)
			if hero.class_id == class_id:
				var tree: TalentTreeDef = Content.talent_tree(class_id)
				hero.set_talents(tree.path(path).nodes if tree != null else _spent_nodes(hero))
			heroes.append(hero.combatant())
		var def: MonsterDef = Content.monster(PATH_FIGHT)
		var monsters: Array[Combatant] = [Combatant.from_monster(def, PATH_FIGHT_LEVEL, 100)]
		var battle := Battle.new(heroes, monsters, 0.0, 14.0, true, SimRng.new(seed_value * 7 + 1))
		while battle.result() == Battle.Result.ONGOING and battle.tick < LIMIT_TICKS_90_S:
			battle.step()
		if battle.result() == Battle.Result.HEROES_WON:
			wins.append(float(battle.tick) / Simulation.TICKS_PER_SECOND)
	return wins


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


## Checks that each path of [param class_id] wins most of a fight its bare party never wins; with
## [param standing], that class's hero stands in place [param place] throughout.
func _check_paths_win(
	class_id: StringName, standing: StringName = &"", place: int = MAGE_PLACE
) -> void:
	var bare: int = _path_wins(&"", -1, standing, place)
	assert_eq(bare, 0, "the bare party never beats the %s in 90 s" % PATH_FIGHT)
	var tree: TalentTreeDef = Content.talent_tree(class_id)
	for path: int in tree.paths.size():
		var name_text: String = tree.path(path).display_name
		var wins: int = _path_wins(class_id, path, standing, place)
		gut.p("%s %s: %d of %d" % [class_id, name_text, wins, PATH_SEEDS])
		assert_gte(wins, 3, "%s wins it %d times of %d" % [name_text, wins, PATH_SEEDS])


## Puts a hero of [param class_id] in place [param place] of [param party]'s four, in the place
## of the hero standing there: with that hero's id and the party's camp upgrades, at level 1.
## Returns it.
static func stand_in(party: Party, class_id: StringName, place: int) -> Hero:
	var made := Hero.new(party.heroes[place].id, Content.hero_class(class_id))
	made.upgrades = party.upgrades
	party.heroes[place] = made
	return made


# --- Every ability seen (specs 109 and 117) -------------------------------------


## Every node of [param class_id]'s tree, path by path, each in its order; for a class that lists
## four abilities, every node of [AbilityTree].
static func _every_node(class_id: StringName) -> Array[StringName]:
	var def: HeroClassDef = Content.hero_class(class_id)
	if not def.abilities.is_empty():
		return AbilityTree.nodes(def)
	var all: Array[StringName] = []
	for path: SkillPathDef in _tree(class_id).paths:
		all.append_array(path.nodes)
	return all


## The ids of the hero classes that still have three paths.
func path_class_ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		if Content.hero_class(class_id).abilities.is_empty():
			found.append(class_id)
	return found


## The ids of the hero classes that have four abilities.
func tree_class_ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		if not Content.hero_class(class_id).abilities.is_empty():
			found.append(class_id)
	return found


## Counts what heroes did over [param ticks] of [param sim]'s play: the tick each node was taken
## (from [param taken], which holds the nodes held from the start at tick 0) and each ability's
## uses, keyed "<hero id> <ability id>". With [param path] >= 0 the heroes spend on that path.
func _play_and_count(
	sim: Simulation,
	ticks: int,
	path: int,
	taken: Dictionary[String, int],
	uses: Dictionary[String, int]
) -> void:
	for i: int in ticks:
		var cheapest: StringName = sim.upgrades.cheapest_affordable(sim.party)
		if cheapest != &"":
			sim.buy_upgrade(cheapest)
		if path >= 0:
			TalentSpender.spend(sim, path)
		sim.step()
		for e: SimEvent in sim.drain_events():
			if e.kind == SimEvent.Kind.TALENT_TAKEN:
				taken["%d %s" % [e.source_id, e.ability_id]] = sim.tick
			elif e.kind == SimEvent.Kind.ABILITY_USED and e.source_id < Expedition.FIRST_MONSTER_ID:
				var key: String = "%d %s" % [e.source_id, e.ability_id]
				uses[key] = uses.get(key, 0) + 1


## One line per ability held for [constant HELD_MINUTES] by the end of [param ticks] that was not
## seen enough (an action fewer than [constant ACTION_USES] times, a passive never), those in
## [param excused] aside.
func _unseen_of(
	what: String,
	ticks: int,
	taken: Dictionary[String, int],
	uses: Dictionary[String, int],
	excused: Array[StringName]
) -> PackedStringArray:
	var unseen := PackedStringArray()
	var held_ticks: int = HELD_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	for key: String in taken:
		var ability: AbilityDef = Content.ability(StringName(key.get_slice(" ", 1)))
		if ticks - taken[key] < held_ticks or excused.has(ability.id):
			continue
		var count: int = uses.get(key, 0)
		var wanted: int = ACTION_USES if ability.is_action() else 1
		if count < wanted:
			var minutes: float = float(ticks - taken[key]) / (60 * Simulation.TICKS_PER_SECOND)
			unseen.append(
				"%s: %s used %d times in %.1f minutes" % [what, ability.id, count, minutes]
			)
	return unseen


## "<ability> <uses>" for each key of [param held] (keyed "<hero id> <ability id>"), from
## [param uses].
static func _uses_text(held: Dictionary[String, int], uses: Dictionary[String, int]) -> String:
	var parts: PackedStringArray = []
	for key: String in held:
		parts.append("%s %d" % [key.get_slice(" ", 1), uses.get(key, 0)])
	return ", ".join(parts)


## The party at [constant FULL_LEVEL] with every node, standing at Mossy Hollow stage
## [constant FULL_STAGE] with [constant FULL_UPGRADES]; with [param standing], a hero of that
## class (its artifact found) in place [param place].
func _full_party(standing: StringName = &"", place: int = MAGE_PLACE) -> Simulation:
	var data: Dictionary = winding_simulation(1).to_save()
	if standing != &"":
		var saved_place: Dictionary = data["heroes"][place]
		saved_place["class"] = String(standing)
		data["artifacts"] = [String(standing)]
	for saved: Dictionary in data["heroes"]:
		saved["level"] = FULL_LEVEL
		saved["xp"] = Hero.xp_for_level(FULL_LEVEL)
		var names: Array = []
		var class_text: String = saved["class"]
		for node: StringName in _every_node(StringName(class_text)):
			names.append(String(node))
		saved["talents"] = names
		var tree: TalentTreeDef = _tree(StringName(class_text))
		if tree != null:
			var top: int = tree.rank_xp[tree.rank_xp.size() - 1]
			saved["paths"] = [top, top, top]  # the rank that opens every tier
	data["upgrades"] = FULL_UPGRADES.duplicate()
	for field: String in ["last_stable_depth", "deepest_depth", "target_depth"]:
		data[field] = FULL_STAGE
	var parsed: Dictionary = _through_json(data)
	assert_eq(Simulation.save_problems(parsed), PackedStringArray(), "the full party loads")
	return Simulation.from_save(parsed, Labyrinth.Shape.WINDING)


# --- The roster ----------------------------------------------------------------


## Puts a class that can be recruited among the classes the data has, until the test ends: a copy
## of the Knight under the id [constant RECRUIT_CLASS], its artifact the Test Whistle at chance
## 0.12, priced 300 gold and 40 glowcaps, looking like the Knight, with a copy of the Knight's
## talent tree. Until the test ends it is the only class to find: the data's own recruited
## classes are taken out. Returns its id.
func add_recruit_class() -> StringName:
	if _recruit_added:
		return RECRUIT_CLASS
	for class_id: StringName in Content.hero_class_ids():
		if not Party.STARTING_CLASSES.has(class_id):
			_hidden_classes[class_id] = Content.hero_class(class_id)
	for class_id: StringName in _hidden_classes:
		_put_content(Content.Kind.HEROES, class_id, null)
	var def: HeroClassDef = Content.hero_class(&"knight").duplicate() as HeroClassDef
	def.id = RECRUIT_CLASS
	def.display_name = "Test Recruit"
	def.artifact_name = "Test Whistle"
	def.artifact_chance = 0.12
	def.recruit_gold = 300
	def.recruit_resource = &"glowcaps"
	def.recruit_resource_count = 40
	def.looks_like = &"knight"
	var tree: TalentTreeDef = Content.talent_tree(&"knight").duplicate() as TalentTreeDef
	tree.class_id = RECRUIT_CLASS
	_put_content(Content.Kind.HEROES, RECRUIT_CLASS, def)
	_put_content(Content.Kind.TALENTS, RECRUIT_CLASS, tree)
	_recruit_added = true
	return RECRUIT_CLASS


## Takes [constant RECRUIT_CLASS] and its tree out of the data again, if a test put them in.
func _remove_recruit_class() -> void:
	if not _recruit_added:
		return
	_recruit_added = false
	_put_content(Content.Kind.HEROES, RECRUIT_CLASS, null)
	_put_content(Content.Kind.TALENTS, RECRUIT_CLASS, null)


## Puts back the classes [method add_recruit_class] took out of the data.
func _restore_hidden_classes() -> void:
	for class_id: StringName in _hidden_classes:
		_put_content(Content.Kind.HEROES, class_id, _hidden_classes[class_id])
	_hidden_classes.clear()


## Adds [param def] to [param kind] under [param key], or with null takes the key out; the kind's
## ids stay sorted and read-only, as [Content] keeps them.
static func _put_content(kind: Content.Kind, key: StringName, def: Resource) -> void:
	var ids: Array[StringName] = []
	ids.assign(Content._ids_of(kind))
	ids.erase(key)
	if def == null:
		Content._defs[kind].erase(key)
	else:
		Content._defs[kind][key] = def
		ids.append(key)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	ids.make_read_only()
	Content._ids[kind] = ids


# --- The simulation ------------------------------------------------------------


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


## The ticks in [param seconds] of play.
static func ticks_in(seconds: float) -> int:
	return roundi(seconds * Simulation.TICKS_PER_SECOND)


## The events of [param events] of [param kind] (and from [param source], unless it is -2), in
## order.
static func _of_kind(
	events: Array[SimEvent], kind: SimEvent.Kind, source: int = -2
) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for e: SimEvent in events:
		if e.kind == kind and (source == -2 or e.source_id == source):
			found.append(e)
	return found


## [param data] written as JSON and read back, as a save file holds it.
func _through_json(data: Dictionary) -> Dictionary:
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	assert_true(parsed is Dictionary, "the save survives JSON")
	if parsed is Dictionary:
		return parsed
	return {}


# --- The game ------------------------------------------------------------------


## The main scene, instantiated and not yet in the tree: no save store and no window settings
## (a Main outside a played game makes neither), no sound settings.
func make_main() -> Main:
	return MAIN_SCENE.instantiate() as Main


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


## A new game whose every stage is winding: rooms on three floors, joined by tunnels and ladders.
static func winding_simulation(seed_value: int = 1) -> Simulation:
	return Simulation.new(seed_value, Labyrinth.Shape.WINDING)


## The winding labyrinth of [param seed_value]: the first area's, as [method winding_simulation]
## has it, or with an [param area_label] another area's.
static func winding_labyrinth(seed_value: int = 1, area_label: String = "") -> Labyrinth:
	return Labyrinth.new(seed_value, area_label, Labyrinth.Shape.WINDING)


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


## Every script under [param folder] and the folders in it, its text by its path, into
## [param into].
func scripts_in(folder: String, into: Dictionary[String, String]) -> void:
	for child: String in DirAccess.get_directories_at(folder):
		scripts_in(folder.path_join(child), into)
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "gd":
			into[folder.path_join(file)] = FileAccess.get_file_as_string(folder.path_join(file))


## Every Label under [param node], at any depth, into [param into], in tree order.
static func _collect_labels(node: Node, into: Array[Label]) -> void:
	for child: Node in node.get_children():
		if child is Label:
			into.append(child)
		_collect_labels(child, into)


func _delete_saved_files() -> void:
	for path: String in _saved_paths:
		for suffix: String in ["", SaveStore.BACKUP_SUFFIX, SaveStore.TEMP_SUFFIX]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)


## Steps [param sim] [param ticks] times and returns every event those ticks produced.
static func run_ticks(sim: Simulation, ticks: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in ticks:
		sim.step()
		events.append_array(sim.drain_events())
	return events


## The talent tree of [param class_id].
static func _tree(class_id: StringName) -> TalentTreeDef:
	return Content.talent_tree(class_id)


## Sets [param hero] to [param level] by hand, its xp at that level's start and its health full.
func _set_level(hero: Hero, level: int) -> void:
	hero.level = level
	hero.xp = Hero.xp_for_level(level)
	hero.health = hero.max_health()


## The colour [param label] writes in.
static func _colour(label: Label) -> Color:
	return label.get_theme_color(&"font_color")


## Every hero of [param sim] at 0 health.
## The part [param part_name] of character [param sprite], wherever it hangs: on the body, or (the
## Tinker's drone) beside it.
static func sprite_part(sprite: Node, part_name: StringName) -> Sprite2D:
	return sprite.find_child(String(part_name), true, false) as Sprite2D


static func _wipe(sim: Simulation) -> void:
	for hero: Hero in sim.party.heroes:
		hero.health = 0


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


## Every script, resource and Python file under [param folder] and the folders in it, its text
## by its path, into [param into].
func _texts_in(folder: String, into: Dictionary[String, String]) -> void:
	for child: String in DirAccess.get_directories_at(folder):
		_texts_in(folder.path_join(child), into)
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tres", "py"]:
			into[folder.path_join(file)] = FileAccess.get_file_as_string(folder.path_join(file))


## True when [param main]'s moment shows, or holds waiting, a banner [param headline] over
## [param line].
func _banner_says(main: Main, headline: String, line: String) -> bool:
	var moment: UiMoment = main.ui.moment
	var banners: Array = moment._waiting.duplicate()
	banners.append(moment._shown)
	for banner: UiMoment.Banner in banners:
		if banner != null and banner.headline == headline and banner.line == line:
			return true
	return false


# --- A class of four abilities (specs 129 and 136) ------------------------------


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
## returns it as the next begins: each is seen, with a hero of [param class_id] standing in for
## the Mage.
func _showcase_through(moments: Array[StringName], class_id: StringName) -> Showcase:
	var scene: PackedScene = load("res://game/dev/showcase.tscn")
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(moments[0])
	for wanted: StringName in moments:
		assert_eq(showcase.moment(), wanted, "%s begins" % wanted)
		var standing: StringName = showcase.main.simulation.party.heroes[MAGE_PLACE].class_id
		assert_eq(standing, class_id, "%s: the %s stands in for the Mage" % [wanted, class_id])
		var start: float = showcase.elapsed
		while showcase.moment() == wanted and showcase.elapsed - start < Showcase.GIVE_UP_SECONDS:
			showcase.advance(1.0 / 30.0)
		assert_true(showcase.evidence.get(wanted, false) as bool, "%s was seen" % wanted)
	return showcase


## True if [param main]'s world shows a burst of a later landing that is not one of [param before].
func _new_burst(main: Main, before: Array[Node2D]) -> bool:
	for node: Node2D in main.world.fx.nodes(LaterEffects.BUDGET):
		var flash: bool = node is FxParticle and (node as FxParticle).kind == &"later_flash"
		if (node is FxRing or flash) and not before.has(node):
			return true
	return false


## A later landing of fighter [param source]'s [param ability_id], its effect [param index],
## at [param x] tiles, told now.
static func _effect_landed(
	sim: Simulation, source: int, ability_id: StringName, index: int, x: float
) -> SimEvent:
	var event := SimEvent.new(SimEvent.Kind.EFFECT_LANDED, sim.tick, source, index)
	event.ability_id = ability_id
	event.x = x
	return event


## Checks that a pending landing of hero [param hero_id]'s [param ability_id] draws by the nodes
## the fight began with: the hero holds [param began] as a fight begins and the world hears it,
## then [param more] in the middle of it. Its effect [param index], one that lands on the hero's
## own side under [param began] and on its enemies under [param more], draws nothing of
## [param kind]; once a fight begins with [param more] it draws.
func _check_layout_kept(
	main: Main,
	hero_id: int,
	began: Array[StringName],
	more: Array[StringName],
	ability_id: StringName,
	index: int,
	kind: StringName
) -> void:
	var sim: Simulation = main.simulation
	var hero: Hero = sim.party.hero(hero_id)
	hero.set_talents(began)
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	if sim.expedition.battle == null:
		return
	main.world.sync(0.0)  # the fight's start is heard, in a catch-up
	main.world.sync(0.0)  # and the world is caught up, so a landing told now is drawn
	var x: float = sim.expedition.battle.monsters[0].x
	hero.set_talents(more)
	var spells: SpellEffects = main.effects.spell_effects
	var before: int = spells.particles(kind).size()
	var what: String = "%s's effect %d" % [ability_id, index]
	main.world.sim_event.emit(_effect_landed(sim, hero_id, ability_id, index, x))
	assert_eq(spells.particles(kind).size(), before, "%s: as the fight began, no %s" % [what, kind])
	main.world.sim_event.emit(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, sim.tick, -1, -1))
	main.world.sim_event.emit(_effect_landed(sim, hero_id, ability_id, index, x))
	assert_gt(spells.particles(kind).size(), before, "%s: in a fight begun with more" % what)


## The help's line reads true for every class of four abilities without naming one, within its
## five lines of 100 characters; the starting heroes, and only they, still have paths.
func _check_help_line() -> void:
	assert_lte(HelpPanel.IDEA.size(), 5, "five lines at most")
	var four: bool = false
	var paths: bool = false
	for idea: String in HelpPanel.IDEA:
		var lower: String = idea.to_lower()
		paths = paths or lower.begins_with("the starting heroes have three")
		if lower.contains("four abilities"):
			var all: bool = true
			for word: String in ["augments", "points"]:
				all = all and lower.contains(word)
			for class_id: StringName in tree_class_ids():
				var named: String = Content.hero_class(class_id).display_name.to_lower()
				all = all and not lower.contains(named)
			four = four or all
		assert_lte(idea.length(), 100, "'%s' within 100 characters" % idea)
	var starting: Array[StringName] = Party.STARTING_CLASSES.duplicate()
	starting.sort()
	var with_paths: Array[StringName] = path_class_ids()
	with_paths.sort()
	assert_eq(with_paths, starting, "the starting heroes are the ones with paths")
	assert_true(paths, "three paths for the starting heroes")
	assert_true(four, "four abilities, augments and points, naming no class")


## A row of an ability's table of effects: damage of [param multiplier] landing [param lands],
## with its radius, delay, repeats and the seconds between them.
static func _damage_row(
	lands: AbilityEffect.Lands,
	multiplier: float,
	radius: float = 0.0,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	return {
		"lands": lands,
		"multiplier": multiplier,
		"radius": radius,
		"delay": delay,
		"repeats": repeats,
		"every": every
	}


## A row of an ability's table of effects: [param status] for [param seconds] at
## [param amount], landing [param lands] within [param radius] after [param delay]; in points of
## the user's healing, or of its damage when [param by_damage].
static func _status_row(
	lands: AbilityEffect.Lands,
	status: AbilityEffect.Status,
	seconds: float,
	amount: float,
	radius: float = 0.0,
	delay: float = 0.0,
	by_damage: bool = false
) -> Dictionary:
	var row: Dictionary = {
		"lands": lands,
		"does": AbilityEffect.Does.STATUS,
		"status": status,
		"seconds": seconds,
		"amount": amount,
		"radius": radius,
		"delay": delay,
	}
	if by_damage:
		row["scale"] = AbilityEffect.Scale.FIGHTER_DAMAGE
	return row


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


## Each of [param four] lands in [param events] of a fight, and each effect that repeats lands its
## every repeat for each laying of it that had time to, counted by its own index in
## [param hero]'s ability as it holds it (an augment's repeats apart from the ability's own);
## [param repeating] effects repeat, named in [param which]. A landing on a target that has
## fallen is not told, so this holds only while each target outlives its repeats: make the
## fight's monsters tougher.
func _check_repeats(
	events: Array[SimEvent], hero: Hero, four: Array[StringName], repeating: int, which: String
) -> void:
	var end: int = events[events.size() - 1].tick if not events.is_empty() else 0
	var held: Dictionary[StringName, AbilityDef] = {}
	for ability: AbilityDef in hero.combatant().abilities:
		held[ability.id] = ability
	var landed: Dictionary[String, int] = {}
	var due: Dictionary[String, int] = {}
	var any: Dictionary[StringName, bool] = {}
	for e: SimEvent in events:
		if e.source_id != hero.id or not held.has(e.ability_id):
			continue
		var key: String = "%s %d" % [e.ability_id, e.target_id]
		if e.kind == SimEvent.Kind.EFFECT_LANDED:
			landed[key] = landed.get(key, 0) + 1
			any[e.ability_id] = true
		elif e.kind == SimEvent.Kind.EFFECT_LAID and e.tick + e.amount < end:
			due[key] = due.get(key, 0) + held[e.ability_id].effects[e.target_id].repeats
	for ability_id: StringName in four:
		assert_true(any.has(ability_id), "%s lands later" % ability_id)
	var found: int = 0
	for ability_id: StringName in held:
		var effects: Array[AbilityEffect] = held[ability_id].effects
		for index: int in effects.size():
			var least: int = effects[index].repeats
			if least < 2:
				continue
			found += 1
			var key: String = "%s %d" % [ability_id, index]
			var wanted: int = due.get(key, 0)
			var count: int = landed.get(key, 0)
			assert_gte(wanted, least, "%s: a whole laying" % key)
			assert_gte(count, wanted, "%s: landed %d of %d" % [key, count, wanted])
	assert_eq(found, repeating, "%s repeat" % which)


## Plays hero [param hero_id]'s use of [param ability_id], as its fighter holds it in the fight
## going on, on that fight's first monster moved 10 tiles off, then each later landing of each of
## its effects at the time its data gives, in frames of the world at its speed now; Mage
## [param mage_id] casts Fireball halfway through, and that is checked to draw. Returns the most
## spell particles of [param kinds] standing at once.
func _most_of_a_laying(
	main: Main, hero_id: int, mage_id: int, ability_id: StringName, kinds: Array[StringName]
) -> int:
	var sim: Simulation = main.simulation
	var battle: Battle = sim.expedition.battle
	var foe: Combatant = battle.monsters[0]
	var far: float = main.world.character(hero_id).position.x / World.TILE + 10.0
	main.world.character(foe.id).position.x = far * World.TILE
	var held: AbilityDef = null
	for ability: AbilityDef in battle.combatant(hero_id).abilities:
		held = ability if ability.id == ability_id else held
	var landings: Array[Vector2] = []  # (seconds after use, effect index)
	for i: int in held.effects.size():
		for k: int in held.effects[i].repeats:
			landings.append(Vector2(held.effects[i].delay + k * held.effects[i].every, i))
	landings.sort()
	var spells: SpellEffects = main.effects.spell_effects
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, sim.tick, hero_id, foe.id)
	used.ability_id = ability_id
	main.world.sim_event.emit(used)
	var most: int = 0
	var played: float = 0.0  # game seconds
	var step: float = 0.02  # real seconds a frame
	for n: int in landings.size():
		while played < landings[n].x - 0.0001:
			main.world.sync(step)
			main.effects.advance(step)
			played += step * main.world.speed
			most = maxi(most, _spell_count(spells, kinds))
		var index: int = int(landings[n].y)
		var landing: SimEvent = _effect_landed(sim, hero_id, ability_id, index, far)
		landing.radius = held.effects[index].radius
		main.world.sim_event.emit(landing)
		most = maxi(most, _spell_count(spells, kinds))
		if n == landings.size() / 2:
			var cast := SimEvent.new(SimEvent.Kind.ABILITY_USED, sim.tick, mage_id, foe.id)
			cast.ability_id = &"fireball"
			main.world.sim_event.emit(cast)
			var fire: StringName = SpellEffects.KINDS.get(&"fireball", &"")
			var what: String = "%s at %dx" % [ability_id, main.world.speed]
			assert_false(spells.particles(fire).is_empty(), "%s: the Mage's fireball draws" % what)
	return most


static func _spell_count(spells: SpellEffects, kinds: Array[StringName]) -> int:
	var count: int = 0
	for kind: StringName in kinds:
		count += spells.particles(kind).size()
	return count
