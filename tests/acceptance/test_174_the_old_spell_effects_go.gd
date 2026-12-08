extends "res://tests/support/play_fixture.gd"
## Acceptance tests for specs/174-the-old-spell-effects-go/spec.md, one per requirement that has
## one (R2's test was the lane's, run before the files went; R4, R8 to R10 have none).
##
## The fights are real: a seeded simulation whose third hero is of the class wanted, holding all
## four of its abilities and every augment, steps into a fight of monsters that cannot fall, the
## other heroes quieted, and the hero uses one ability at a time, six frames a tick.

const SEED: int = 174
const FIGHT_LIMIT: int = 20_000
## Frames a tick, at 60 frames a second.
const FRAMES_A_TICK: int = 6
## Ticks a use is watched for: its later landings are all in by then.
const WATCH_TICKS: int = 85
## The share of its health a hurt ally is left with, so that a heal is wanted.
const HURT: float = 0.3
## The names R3 bans, spelled here so no other script needs to.
const GONE: Array[String] = [
	"Spell" + "Effects",
	"Tinker" + "Effects",
	"Bard" + "Effects",
	"WitchDoctor" + "Effects",
	"Later" + "Effects",
	"spell" + "_effects",
	"tinker" + "_effects",
	"bard" + "_effects",
	"witch_doctor" + "_effects",
	"later" + "_effects.gd",
]
const GONE_FILES: Array[String] = [
	"res://game/effects/spell_effects.gd",
	"res://game/effects/tinker_effects.gd",
	"res://game/effects/bard_effects.gd",
	"res://game/effects/witch_doctor_effects.gd",
	"res://game/effects/later_effects.gd",
]
const WANDERER: StringName = &"hurt_wanderer"

var _hero: int = -1
var _heard: Array[SimEvent] = []

# --- Helpers -------------------------------------------------------------------


## A real fight of at least two monsters that cannot fall and barely hurt, the third hero a
## [param class_id] holding its four abilities and every augment of them, every other hero's
## abilities quieted and every hero whole.
func _fight_as(class_id: StringName) -> void:
	_sim = Simulation.new(SEED)
	var place: int = MAGE_PLACE
	for i: int in _sim.party.heroes.size():
		if _sim.party.heroes[i].class_id == class_id:
			place = i
	if _sim.party.heroes[place].class_id != class_id:
		var data: Dictionary = _sim.to_save()
		var saved: Dictionary = data["heroes"][place]
		saved["class"] = String(class_id)
		data["artifacts"] = [String(class_id)]
		_sim = Simulation.from_save(_through_json(data))
	var hero: Hero = _sim.party.heroes[place]
	_hero = hero.id
	var nodes: Array[StringName] = []
	for ability: StringName in hero.def().abilities:
		nodes.append(ability)
		for each: AugmentDef in Content.ability(ability).augments:
			nodes.append(AbilityTree.node_of(ability, each.id))
	hero.set_talents(nodes)
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	var two: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 2
	step_until(_sim, two, FIGHT_LIMIT)
	var battle: Battle = _sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
		monster.damage = 1
	for fighter: Combatant in battle.heroes:
		fighter.max_health = 1_000_000
		fighter.health = fighter.max_health
		if fighter.id != _hero:
			fighter.abilities = []
	_frame(0)
	_frame(1)
	_hold_back()
	for i: int in 90:  # a use already begun comes and goes, its later landings too
		_frame(1)
		_hold_back()
	_heard.clear()
	if not _world.sim_event.is_connected(_note_event):
		_world.sim_event.connect(_note_event)


func _note_event(event: SimEvent) -> void:
	_heard.append(event)


## The hero uses none of its abilities from now on.
func _hold_back() -> void:
	var fighter: Combatant = _sim.expedition.battle.combatant(_hero)
	for id: StringName in _sim.party.hero(_hero).def().abilities:
		fighter.action_ready_tick[id] = _sim.expedition.battle.tick + 100_000


## One tick, as the game shows it: six frames.
func _one_tick_shown() -> void:
	_frame(1)
	for i: int in FRAMES_A_TICK - 1:
		_frame(0)


## The hero uses [param ability] in the fight, an ally hurt first so that a heal is wanted:
## played on until its ABILITY_USED is heard. Returns that event, or null.
func _used_now(ability: StringName) -> SimEvent:
	var heals: bool = false
	for effect: AbilityEffect in Content.ability(ability).effects:
		heals = heals or effect.does == AbilityEffect.Does.HEAL
	for fighter: Combatant in _sim.expedition.battle.heroes:
		fighter.health = fighter.max_health
	for fighter: Combatant in _sim.expedition.battle.heroes:
		if heals and fighter.id != _hero and fighter.is_alive():
			fighter.health = roundi(fighter.max_health * HURT)
			break
	_hold_back()
	var fighter: Combatant = _sim.expedition.battle.combatant(_hero)
	fighter.action_ready_tick[ability] = _sim.expedition.battle.tick
	var from: int = _heard.size()
	for i: int in 200:
		_one_tick_shown()
		for k: int in range(from, _heard.size()):
			var event: SimEvent = _heard[k]
			if event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == ability:
				_hold_back()
				return event
	assert_true(false, "the %s used %s" % [_sim.party.hero(_hero).class_id, ability])
	return null


## True if [param effect] lands on more than its target, as [AbilityEffects] reads it.
static func _many(effect: AbilityEffect) -> bool:
	match effect.lands:
		AbilityEffect.Lands.AROUND_TARGET:
			return effect.radius > 0.0
		AbilityEffect.Lands.ENEMIES, AbilityEffect.Lands.ALLIES:
			return true
	return false


## Every .gd under [param dir], searched down.
static func _scripts_under(dir: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(_scripts_under(dir.path_join(sub)))
	return found


## A flat simulation whose party (every hero at level 6) stands a step outside a room holding a
## hurt wanderer, walking in, auto-push off; null if no seed has one.
func _before_a_wanderer() -> Simulation:
	for seed_value: int in range(1, 1000):
		var sim := Simulation.new(seed_value)
		var e: Expedition = sim.expedition
		for depth: int in range(1, 4):
			for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
				if e.chambers.quest_in(depth, room.index) != WANDERER:
					continue
				sim.set_auto_push(false)
				e.depth = depth
				e.target_depth = depth
				e.deepest_depth = depth
				e.x = room.rect.position.x - 0.1
				e.facing = 1
				raise_party(sim, 6)
				return sim
	return null


# --- R1 ------------------------------------------------------------------------


func test_r1_every_ability_has_a_drawer() -> void:
	_sim = Simulation.new(SEED)
	_build_world()
	var ids: Array[StringName] = []
	for file: String in DirAccess.get_files_at("res://data/abilities"):
		if file.ends_with(".tres"):
			var def: AbilityDef = load("res://data/abilities".path_join(file)) as AbilityDef
			assert_not_null(def, "%s is an ability" % file)
			if def != null:
				ids.append(def.id)
	assert_eq(ids.size(), 32, "the abilities in the data")
	for id: StringName in ids:
		assert_true(_world.class_drawers.takes(id), "%s is taken by a drawer" % id)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_old_effects_are_gone() -> void:
	for path: String in GONE_FILES:
		assert_false(FileAccess.file_exists(path), "%s is deleted" % path)
		assert_false(FileAccess.file_exists(path + ".uid"), "%s.uid is deleted" % path)
	var own: String = (get_script() as Script).resource_path
	var named: Array[String] = []
	for root: String in ["res://game", "res://tools", "res://tests"]:
		for path: String in _scripts_under(root):
			if path == own:
				continue
			var text: String = FileAccess.get_file_as_string(path)
			for word: String in GONE:
				if text.contains(word):
					named.append("%s: %s" % [path, word])
	assert_eq(named, [] as Array[String], "no deleted class is named")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_drawn_ability_has_no_ring() -> void:
	_fight_as(&"mage")
	var wide: StringName = &""
	for id: StringName in _sim.party.hero(_hero).def().abilities:
		for effect: AbilityEffect in Content.ability(id).effects:
			if wide == &"" and effect.does == AbilityEffect.Does.DAMAGE and _many(effect):
				wide = id
	assert_ne(wide, &"", "the Mage has an ability that damages many")
	assert_true(_world.class_drawers.takes(wide), "%s is drawn" % wide)
	var drawn: int = _world.class_drawers.drawer(&"mage").drawn(wide)
	var rings: int = 0
	if _used_now(wide) == null:
		return
	for i: int in WATCH_TICKS:
		rings += _fx.ability_effects.rings().size()
		_one_tick_shown()
	assert_gt(_world.class_drawers.drawer(&"mage").drawn(wide), drawn, "the drawer drew it")
	assert_eq(rings, 0, "no ring of AbilityEffects for %s" % wide)


# --- R6 ------------------------------------------------------------------------


func test_r6_the_wanderers_heal_light_is_deepglow() -> void:
	var sim: Simulation = _before_a_wanderer()
	assert_not_null(sim, "a seed has a hurt wanderer on stages 1 to 3")
	if sim == null:
		return
	_show(sim)
	assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, 60), "the party finds the wanderer")
	var cleric: DeepglowTone = Deepglow.of_class(&"cleric")
	var columns: Dictionary[Color, bool] = {}
	var motes: Dictionary[Color, bool] = {}
	var seen: Dictionary[FxParticle, bool] = {}
	for i: int in 3000:
		_play_frame()
		for node: Node in _world.effects_layer.get_children():
			var bit := node as FxParticle
			if bit == null or bit.kind != &"light_column" or seen.has(bit):
				continue
			seen[bit] = true
			if bit.shape == FxParticle.Shape.COLUMN:
				columns[bit.color] = true
				assert_eq(bit.height, 40, "a column 40 pixels high")
				var wide: bool = bit.size == 9
				assert_true(wide or bit.size == 3, "a column 9 or 3 pixels wide")
				assert_eq(bit.color, cleric.colour if wide else cleric.hot, "the mender's colour")
			else:
				motes[bit.color] = true
				assert_eq(bit.size, 1, "a mote of one pixel")
				assert_lt(bit.velocity.y, 0.0, "rising")
				assert_eq(bit.color, cleric.colour, "a mote in the mender's, the Cleric's")
		if sim.expedition.state != Expedition.State.WORKING and not seen.is_empty():
			break
	assert_eq(columns.size(), 2, "a wide and a narrow column")
	assert_eq(motes.size(), 1, "motes")
