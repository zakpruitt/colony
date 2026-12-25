extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/175-drawers-share-their-helpers/spec.md (R3, R4 and R6 are shown by
## R1 and the suite; R5 by its rule's test in tools/tests/).
##
## Each fight is a World with its CombatEffects (no HUD) on a seeded simulation whose third hero
## is of the class tested, holding its four abilities and every augment of them, stepped into a
## real fight of five monsters that cannot fall and barely hurt, every other hero quieted. It plays
## one frame a tick, as long as the tick, so each landing comes at the tick the data gives it and
## the drawer's acts age by the simulation's seconds.

const SEED: int = 175
const FIGHT_LIMIT: int = 20_000
## The seconds of a frame that lasts a whole tick.
const TICK_FRAME: float = GAME_STEP * 6
## Ticks each use is watched for in R1: the longest-lasting look (Consecrate's pyre) is over by
## then.
const WATCH_TICKS: int = 100
## Ticks R2 waits for a use to come.
const USE_LIMIT: int = 200
const CLASSES: Array[StringName] = [
	&"knight", &"ranger", &"rogue", &"mage", &"tinker", &"cleric", &"bard", &"witch_doctor"
]
## Per-tick act and spark counts for the four fully augmented casts of each class.
## Recorded by spec 327 at a frame a tick, the drawers unchanged since the six-frame counts passed.
const PRINTS: Dictionary[StringName, int] = {
	&"knight": 367703911,
	&"ranger": 2363891694,
	&"rogue": 2794124221,
	&"mage": 2578772295,
	&"tinker": 3661281433,
	&"cleric": 1136493881,
	&"bard": 3653809113,
	&"witch_doctor": 3342590464,
}

var _user: int = -1
var _abilities: Array[StringName] = []
## Every event the world told since the fight was built.
var _heard: Array[SimEvent] = []


## Lets two real frames pass, so the particles a played frame retired are freed: with none, GUT finds
## every one of them still waiting (49,488 after R1) and spends two minutes listing them.
func after_each() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	super()


func _class_fight(class_id: StringName) -> void:
	_sim = Simulation.new(SEED)
	var hero: Hero = stand_in(_sim.party, class_id, MAGE_PLACE)
	_user = hero.id
	_abilities = Content.hero_class(class_id).abilities.duplicate()
	hero.set_talents(_every_node(class_id))
	_build_world()
	_frame_ticks = 0
	_frame_seconds = TICK_FRAME
	_frame_parts = [_fx.advance]
	_frame(0)
	var five: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 5
	assert_true(step_until(_sim, five, FIGHT_LIMIT), "%s comes to a fight of five" % class_id)
	var battle: Battle = _sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
		monster.damage = 1
	for fighter: Combatant in battle.heroes:
		fighter.max_health = 1_000_000
		fighter.health = fighter.max_health
		if fighter.id != _user:
			fighter.abilities = []
	_frame(0)
	_frame(1)
	_user_waits()
	for i: int in 90:  # a use already begun comes and goes, its later landings too
		_frame(1)
		_user_waits()
	_world.class_drawers.drawer(class_id).clear()
	_heard.clear()
	if not _world.sim_event.is_connected(_note_event):
		_world.sim_event.connect(_note_event)


func _note_event(event: SimEvent) -> void:
	_heard.append(event)


## The user uses none of its abilities from now on.
func _user_waits() -> void:
	if _sim.expedition.battle == null:
		return
	var fighter: Combatant = _sim.expedition.battle.combatant(_user)
	for id: StringName in _abilities:
		fighter.action_ready_tick[id] = _sim.expedition.battle.tick + 100_000


## The user may use [param ability] now, and nothing else; the heroes are at half their health
## for a heal, so it has someone to heal, and whole otherwise, so nothing else is put first.
func _ready_only(ability: StringName) -> void:
	_user_waits()
	var heals: bool = false
	for effect: AbilityEffect in Content.ability(ability).effects:
		heals = heals or effect.does == AbilityEffect.Does.HEAL
	for fighter: Combatant in _sim.expedition.battle.heroes:
		fighter.health = fighter.max_health / (2 if heals else 1)
	_sim.expedition.battle.combatant(_user).action_ready_tick[ability] = _sim.expedition.battle.tick


## The user's ABILITY_USED of [param ability] heard since [param from], or null.
func _use_heard(ability: StringName, from: int) -> SimEvent:
	for k: int in range(from, _heard.size()):
		var event: SimEvent = _heard[k]
		if event.kind != SimEvent.Kind.ABILITY_USED or event.source_id != _user:
			continue
		if event.ability_id == ability:
			return event
	return null


## The trace of what [param class_id]'s drawer draws as the user uses each of its abilities in
## turn: by tick, the acts showing, the sparks flying and each ability's acts begun so far.
func _trace(class_id: StringName) -> String:
	_class_fight(class_id)
	var drawer: ClassDrawer = _world.class_drawers.drawer(class_id)
	var lines := PackedStringArray()
	for ability: StringName in _abilities:
		var from: int = _heard.size()
		_ready_only(ability)
		lines.append("use %s" % ability)
		for t: int in WATCH_TICKS:
			_frame(1)
			if _use_heard(ability, from) != null:
				_user_waits()
			var counts := PackedStringArray()
			for each: StringName in _abilities:
				counts.append(str(drawer.drawn(each)))
			lines.append(
				"%d %d %d %s" % [t, drawer.acts().size(), drawer.sparks(), ",".join(counts)]
			)
		lines.append("used %s" % (_use_heard(ability, from) != null))
	return "\n".join(lines)


func test_r1_every_drawer_draws_as_before() -> void:
	var found: Dictionary[StringName, int] = {}
	for class_id: StringName in CLASSES:
		var trace: String = _trace(class_id)
		found[class_id] = hash(trace)
		if OS.has_environment("COLONY_175_TRACES"):
			var file := FileAccess.open(
				"%s/%s.txt" % [OS.get_environment("COLONY_175_TRACES"), class_id], FileAccess.WRITE
			)
			file.store_string(trace)
			file.close()
		assert_eq(trace.count("used true"), 4, "%s used every ability" % class_id)
	for class_id: StringName in CLASSES:
		var recorded: int = PRINTS.get(class_id, 0)
		assert_eq(found[class_id], recorded, "%s's drawer draws as it did" % class_id)


## For a delayed and an undelayed repeating effect: the tick the shared function gives is that of
## the effect's last EFFECT_LANDED.
func test_r2_the_last_landing_is_the_simulations() -> void:
	var cases: Array[Array] = [[&"rogue", &"crossed_fangs", 0], [&"cleric", &"consecrate", 0]]
	for each: Array in cases:
		var class_id: StringName = each[0]
		var ability_id: StringName = each[1]
		var index: int = each[2]
		_class_fight(class_id)
		var fighter: Combatant = _sim.expedition.battle.combatant(_user)
		var held: AbilityDef = null
		for ability: AbilityDef in fighter.abilities:
			if ability.id == ability_id:
				held = ability
		var effect: AbilityEffect = held.effects[index]
		var from: int = _heard.size()
		_ready_only(ability_id)
		var used: SimEvent = null
		for i: int in USE_LIMIT:
			_frame(1)
			used = _use_heard(ability_id, from)
			if used != null:
				break
		_user_waits()
		assert_not_null(used, "%s is used" % ability_id)
		if used == null:
			continue
		var wait: int = Combatant.seconds_to_ticks(effect.delay + effect.every * effect.repeats)
		for i: int in wait + 10:
			_frame(1)
		var last: int = -1
		for k: int in range(from, _heard.size()):
			var event: SimEvent = _heard[k]
			if event.kind != SimEvent.Kind.EFFECT_LANDED or event.source_id != _user:
				continue
			if event.ability_id == ability_id and event.target_id == index:
				last = event.tick
		assert_gt(last, -1, "%s's effect %d landed" % [ability_id, index])
		var told: int = DrawerEffects.last_landing(effect, used.tick)
		assert_eq(told, last, "%s (delay %s): the last landing's tick" % [ability_id, effect.delay])
