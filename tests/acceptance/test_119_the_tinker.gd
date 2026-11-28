extends "res://tests/acceptance/talent_tree_test_base.gd"
## Acceptance tests for specs/119-the-tinker/spec.md, one per requirement. R6 is in
## test_119_every_ability_is_seen.gd; R8 is the recorded-hash tests and R9 the amended suite.

const TINKER: StringName = &"tinker"
## The Wrench's picture, in the artifacts' sheet.
const WRENCH: StringName = &"tinkers_wrench"
## "The class, as data": each field and its value.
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
	"looks_like": &"knight",
}
## "Three paths of five": each path's name, its summary and its five nodes.
const TINKER_PATHS: Array = [
	[
		"Turrets",
		"sets down turrets that shoot, burn and shell",
		[&"gun_turret", &"flame_turret", &"overclock", &"spark_coil", &"siege_cannon"],
	],
	[
		"Demolition",
		"bombs, fire and blasts that stun whole packs",
		[&"bomb", &"firebomb", &"chain_reaction", &"concussion_charge", &"powder_keg"],
	],
	[
		"Gadgets",
		"traps, a decoy and a clockwork guard",
		[&"decoy", &"bear_trap", &"spring_glove", &"flash_powder", &"clockwork_guard"],
	],
]
const TINKER_COLOURS: Array[StringName] = [&"copper", &"brick", &"cyan"]
## The machines, by the ability that sets each down: the summon's id, the most at once, its
## seconds and the abilities it fights with.
const MACHINES: Dictionary = {
	&"gun_turret": [&"gun_turret", 2, 20.0, []],
	&"flame_turret": [&"flame_turret", 1, 12.0, [&"ignite"]],
	&"spark_coil": [&"spark_coil", 1, 12.0, [&"overload"]],
	&"siege_cannon": [&"siege_cannon", 1, 16.0, [&"meteor"]],
	&"decoy": [&"decoy", 1, 10.0, [&"bulwark"]],
	&"clockwork_guard": [&"clockwork_guard", 1, 15.0, [&"bulwark", &"shield_bash"]],
}
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")
const KNIGHT_SHEET: String = CharacterSprite.HEROES_DIR + "/knight.png"
const PLACEHOLDER_SHEET: String = CharacterSprite.SUMMONS_DIR + "/placeholder.png"
## The Mage's id, and the id the recruited Tinker is given (one past the four).
const MAGE_ID: int = 3
const TINKER_ID: int = 5
const SETTLE_FRAMES: int = 40
const FRAMES_PER_TICK: int = 6
## The ally beside the Tinker in a built battle, and the dummies' first id.
const ALLY: int = 2
const FOE: int = 10

const HIT := SimEvent.Kind.HIT

# --- Helpers -------------------------------------------------------------------


## A ranged hero (10 damage, 100 health, standing still) holding the real abilities [param ids].
func _tinker_holding(ids: Array[StringName], overrides: Dictionary = {}) -> Combatant:
	var values: Dictionary = {"move_speed": 0.0}
	values.merge(overrides, true)
	var hero: Combatant = _kit._hero(1, values, HeroClassDef.Role.RANGED)
	var abilities: Array[AbilityDef] = []
	for id: StringName in ids:
		abilities.append(Content.ability(id))
	return _kit._give(hero, abilities)


## A battle of [param tinker] and an ally (melee, standing still) against dummies (1000 health
## each, standing still, never striking) at [param places], with ids [constant FOE] on;
## [param overrides] go on every dummy.
func _with_ally(tinker: Combatant, places: Array, overrides: Dictionary = {}) -> Battle:
	var ally: Combatant = _kit._hero(ALLY, {"move_speed": 0.0})
	var monsters: Array = []
	for i: int in places.size():
		monsters.append(_kit._dummy(FOE + i, overrides))
	var battle: Battle = _kit._battle([tinker, ally], monsters, 16.0)
	for i: int in places.size():
		battle.monsters[i].x = places[i]
	return battle


## Steps [param battle] a tick at a time until [param id] is first used (at most [param limit]
## ticks); its events.
func _run_to_use(battle: Battle, id: StringName, limit: int = 120) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in limit:
		events.append_array(_kit._run(battle, 1))
		if not _kit._used(events, id).is_empty():
			break
	return events


## How many ticks [param status] lasted on [param target] in [param events]: from its
## STATUS_BEGAN to its STATUS_ENDED, or -1.
func _lasted(events: Array[SimEvent], status: AbilityEffect.Status, target: int) -> int:
	var began: int = -1
	for e: SimEvent in events:
		if e.status != status or e.target_id != target:
			continue
		if e.kind == SimEvent.Kind.STATUS_BEGAN and began < 0:
			began = e.tick
		elif e.kind == SimEvent.Kind.STATUS_ENDED and began >= 0:
			return e.tick - began
	return -1


## How strong [param status] is on fighter [param id] of [param battle] now, or 0.
static func _strength(battle: Battle, id: int, status: AbilityEffect.Status) -> float:
	var on: Combatant = battle.combatant(id)
	var found: CombatStatus = on.status(status) if on != null else null
	return found.amount if found != null else 0.0


## The SUMMONED events of [param events] that [param id] brought.
func _came(events: Array[SimEvent], id: StringName) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.SUMMONED):
		if e.ability_id == id:
			found.append(e)
	return found


## The uses of [param id] in [param events] by fighter [param source].
func _used_by(events: Array[SimEvent], id: StringName, source: int) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for e: SimEvent in _kit._used(events, id):
		if e.source_id == source:
			found.append(e)
	return found


## The ids struck by [param source] in [param events], in ascending order.
func _struck_by(events: Array[SimEvent], source: int) -> Array[int]:
	var struck: Array[int] = _kit._targets(_kit._of(events, HIT, source))
	struck.sort()
	return struck


## Who [param events] put [param status] on, in ascending order.
func _on_whom(events: Array[SimEvent], status: AbilityEffect.Status) -> Array[int]:
	var given: Array[int] = _given(events, status)
	given.sort()
	return given


# --- R1 ------------------------------------------------------------------------


func test_r1_the_class_as_data() -> void:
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
	assert_eq(def.look(), &"knight", "drawn as the Knight")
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


# --- R2 ------------------------------------------------------------------------


func test_r2_three_paths_of_five() -> void:
	var tree: TalentTreeDef = _tree(TINKER)
	assert_not_null(tree, "data/talents/tinker.tres")
	if tree == null:
		return
	assert_eq(tree.validate(), PackedStringArray(), "the tree validates")
	assert_eq(tree.paths.size(), TalentTreeDef.PATH_COUNT, "three paths")
	for index: int in mini(tree.paths.size(), TINKER_PATHS.size()):
		var each: SkillPathDef = tree.path(index)
		var wanted: Array = TINKER_PATHS[index]
		var path_name: String = wanted[0]
		var summary: String = wanted[1]
		assert_eq(each.display_name, path_name, "path %d's name" % index)
		assert_eq(each.summary, summary, "%s's summary" % path_name)
		assert_lte(each.summary.length(), 60, "%s: at most 60 characters" % path_name)
		var nodes: Array[StringName] = []
		var listed: Array = wanted[2]
		nodes.assign(listed)
		assert_eq(each.nodes, nodes, "%s's nodes, in order" % path_name)
		for place: int in each.nodes.size():
			var node: StringName = each.nodes[place]
			assert_eq(tree.tier_of(node), TalentTreeDef.TIERS[place], "%s's tier" % node)
			assert_eq(tree.path_of(node), index, "%s's path" % node)
		var colour: StringName = PathColours.of(TINKER, index)
		assert_eq(colour, TINKER_COLOURS[index], "%s's colour" % path_name)
		_check_not_a_state(colour)
	var knight: TalentTreeDef = _tree(&"knight")
	assert_eq(tree.rank_xp, knight.rank_xp, "the Knight's rank XP")
	assert_eq(tree.tier_ranks, knight.tier_ranks, "the Knight's tier ranks")
	assert_eq(tree.uses_counted, knight.uses_counted, "the Knight's uses counted")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_abilities_do_what_they_say() -> void:
	for path: Array in TINKER_PATHS:
		for id: StringName in path[2]:
			var ability: AbilityDef = Content.ability(id)
			assert_not_null(ability, "%s is under data/abilities" % id)
			if ability == null:
				return
			assert_eq(ability.validate(), PackedStringArray(), "%s validates" % id)
			assert_true(ability.description.ends_with("."), "%s: one plain line" % id)
			if ability.is_action():
				assert_true(ability.ready_at_start, "%s is ready as a fight starts" % id)
	_check_machines_as_listed()
	_check_gun_turret()
	_check_turret_reach()
	_check_flame_turret()
	_check_spark_coil()
	_check_siege_cannon()
	_check_overclock()
	_check_decoy()
	_check_clockwork_guard()
	_check_demolition()
	_check_chain_reaction()
	_check_gadgets()
	_check_spring_glove()
	_check_waits_for_an_enemy()


## Each machine comes one at a time, as many as its cap at most, for its seconds, with its
## abilities; the turrets never move.
func _check_machines_as_listed() -> void:
	for id: StringName in MACHINES:
		var row: Array = MACHINES[id]
		var ability: AbilityDef = Content.ability(id)
		var effect: AbilityEffect = ability.effects[0]
		var summon: SummonDef = effect.summon
		assert_eq(effect.does, AbilityEffect.Does.SUMMON, "%s sets down a machine" % id)
		var machine: StringName = row[0]
		var cap: int = row[1]
		var seconds: float = row[2]
		var listed: Array = row[3]
		var abilities: Array[StringName] = []
		abilities.assign(listed)
		assert_eq(summon.id, machine, "%s's machine" % id)
		assert_eq(effect.count, 1, "%s: one a use" % id)
		assert_eq(effect.summon_cap, cap, "%s: at most %d" % [id, cap])
		assert_eq(summon.seconds, seconds, "%s: for %s s" % [id, seconds])
		assert_eq(summon.abilities, abilities, "%s fights with %s" % [id, listed])
	for turret: StringName in [&"gun_turret", &"flame_turret", &"spark_coil", &"siege_cannon"]:
		assert_eq(Content.ability(turret).effects[0].summon.move_speed, 0.0, "%s stands" % turret)
	assert_eq(
		Content.ability(&"decoy").effects[0].summon.damage_share, 0.0, "a decoy never strikes"
	)


## Gun Turret: a second stands beside the first, a third replaces the oldest; it never moves and
## shoots the nearest enemy.
func _check_gun_turret() -> void:
	var quick: AbilityDef = Content.ability(&"gun_turret").duplicate() as AbilityDef
	quick.cooldown = 1.0  # set down again while the first two still stand
	var hero: Combatant = _kit._give(
		_kit._hero(1, {"move_speed": 0.0, "attack_range": 20.0}, HeroClassDef.Role.RANGED), [quick]
	)
	var battle: Battle = _with_ally(hero, [4.0, 9.0])
	var events: Array[SimEvent] = []
	var standing_at: Dictionary[int, float] = {}
	var most: int = 0
	var moved: bool = false
	for i: int in 80:
		events.append_array(_kit._run(battle, 1))
		var turrets: int = 0
		for summon: Combatant in battle.summons:
			if summon.def_id != &"gun_turret":
				continue
			turrets += 1
			if not standing_at.has(summon.id):
				standing_at[summon.id] = summon.x
			moved = moved or not is_equal_approx(standing_at[summon.id], summon.x)
		most = maxi(most, turrets)
	var came: Array[SimEvent] = _came(events, &"gun_turret")
	assert_gte(came.size(), 3, "Gun Turret: three uses: %d" % came.size())
	if came.size() < 3:
		return
	assert_eq(came[0].amount, ticks_in(20.0), "each for 20 s")
	assert_eq(most, 2, "two stand at once, never three")
	assert_false(moved, "a turret never moves")
	var replaced: Array[int] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.SUMMON_ENDED):
		if e.amount == BattleSummons.Ended.REPLACED:
			replaced.append(e.source_id)
	assert_false(replaced.is_empty(), "the third replaces one")
	if not replaced.is_empty():
		assert_eq(replaced[0], came[0].target_id, "the oldest")
	var shots: Array[int] = _struck_by(events, came[0].target_id)
	assert_false(shots.is_empty(), "the turret shoots")
	assert_false(shots.has(FOE + 1), "the nearest enemy, not the far one")


## A gun turret shoots what is within 6 tiles of it, and not what is 6.5 away.
func _check_turret_reach() -> void:
	for row: Array in [[5.5, true], [6.5, false]]:
		var hero: Combatant = _tinker_holding([&"gun_turret"])
		var battle: Battle = _with_ally(hero, [8.0])
		var events: Array[SimEvent] = _run_to_use(battle, &"gun_turret")
		events.append_array(_kit._run(battle, 1))
		var came: Array[SimEvent] = _came(events, &"gun_turret")
		assert_eq(came.size(), 1, "a gun turret comes")
		if came.is_empty():
			return
		var turret: Combatant = battle.combatant(came[0].target_id)
		var off: float = row[0]
		var wanted: bool = row[1]
		battle.monsters[0].x = turret.x + off
		events.append_array(_kit._run(battle, 80))
		var shot: bool = not _struck_by(events, turret.id).is_empty()
		assert_eq(shot, wanted, "a gun turret and an enemy %s tiles off" % off)


## Flame Turret: its hits set burning with its own Ignite, and that burning ends with it.
func _check_flame_turret() -> void:
	var battle: Battle = _with_ally(_tinker_holding([&"flame_turret"]), [4.0])
	var events: Array[SimEvent] = []
	var turret: int = -1
	var burning_before_end: bool = false
	for i: int in 200:
		var burning: bool = battle.monsters[0].status(AbilityEffect.Status.BURNING) != null
		var now: Array[SimEvent] = _kit._run(battle, 1)
		events.append_array(now)
		var came: Array[SimEvent] = _came(now, &"flame_turret")
		if not came.is_empty():
			turret = came[0].target_id
		var ended: bool = false
		for e: SimEvent in _kit._of(now, SimEvent.Kind.SUMMON_ENDED):
			ended = ended or e.source_id == turret
		if ended:
			burning_before_end = burning
			break
	assert_ne(turret, -1, "Flame Turret: one comes")
	if turret == -1:
		return
	assert_eq(_came(events, &"flame_turret")[0].amount, ticks_in(12.0), "for 12 s")
	assert_false(_struck_by(events, turret).is_empty(), "it strikes")
	var ignites: Array[SimEvent] = _used_by(events, &"ignite", turret)
	assert_false(ignites.is_empty(), "with its own Ignite")
	var burned: Array[int] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.STATUS_BEGAN, turret):
		if e.status == AbilityEffect.Status.BURNING:
			burned.append(e.target_id)
	assert_has(burned, FOE, "what it hits burns")
	assert_true(burning_before_end, "burning as the turret ends")
	var still: CombatStatus = battle.monsters[0].status(AbilityEffect.Status.BURNING)
	assert_null(still, "and that burning ends with it")


## Spark Coil: it zaps the nearest; its fifth zap strikes every enemy with its own Overload.
func _check_spark_coil() -> void:
	var battle: Battle = _with_ally(_tinker_holding([&"spark_coil"]), [4.0, 9.0, 14.0])
	var events: Array[SimEvent] = _kit._run(battle, 120)
	var came: Array[SimEvent] = _came(events, &"spark_coil")
	assert_eq(came.size(), 1, "Spark Coil: one comes")
	if came.is_empty():
		return
	var coil: int = came[0].target_id
	assert_eq(came[0].amount, ticks_in(12.0), "for 12 s")
	var zaps: Array[SimEvent] = []
	var arcs: Array[SimEvent] = _used_by(events, &"overload", coil)
	for e: SimEvent in _kit._of(events, HIT, coil):
		if e.tick not in _kit._ticks(arcs):
			zaps.append(e)
	assert_gte(zaps.size(), 5, "it zaps: %d" % zaps.size())
	assert_false(arcs.is_empty(), "and arcs")
	if zaps.size() < 5 or arcs.is_empty():
		return
	var nearest: int = _kit._targets(zaps).min()
	assert_eq(nearest, FOE, "the nearest")
	assert_ne(arcs[0].tick, zaps[3].tick, "not on the fourth zap")
	assert_lte(arcs[0].tick, zaps[4].tick + 1, "on the fifth")
	var landing: Array[SimEvent] = _at_use(events, &"overload")
	assert_eq(_struck_by(landing, coil), [FOE, FOE + 1, FOE + 2], "every enemy")


## Siege Cannon: heavy shots, and its own Meteor on the furthest enemy and those beside it.
func _check_siege_cannon() -> void:
	var places: Array = [4.0, 14.0 - 1.6, 14.0 - 1.4, 14.0]
	var battle: Battle = _with_ally(_tinker_holding([&"siege_cannon"]), places)
	var events: Array[SimEvent] = _kit._run(battle, 120)
	var came: Array[SimEvent] = _came(events, &"siege_cannon")
	assert_eq(came.size(), 1, "Siege Cannon: one comes")
	if came.is_empty():
		return
	var cannon: int = came[0].target_id
	assert_eq(came[0].amount, ticks_in(16.0), "for 16 s")
	assert_false(_used_by(events, &"meteor", cannon).is_empty(), "with its own Meteor")
	var landing: Array[SimEvent] = _at_use(events, &"meteor")
	assert_eq(
		_struck_by(landing, cannon),
		[FOE + 2, FOE + 3],
		"the furthest and the one 1.4 tiles off, not 1.6"
	)
	var shots: Array[SimEvent] = []
	for e: SimEvent in _kit._of(events, HIT, cannon):
		if not landing.has(e):
			shots.append(e)
	assert_false(shots.is_empty(), "and it shoots")
	if not shots.is_empty():
		assert_gte(shots[0].amount, 12, "heavy shots: %d of the Tinker's 10" % shots[0].amount)


## Overclock: on the Tinker's kill, every ally and machine strikes 25% faster for 5 s.
func _check_overclock() -> void:
	var tinker: Combatant = _tinker_holding([&"decoy", &"overclock"], {"attack_range": 20.0})
	var battle: Battle = _with_ally(tinker, [3.0, 14.0])
	battle.monsters[0].max_health = 10
	battle.monsters[0].health = 10
	var events: Array[SimEvent] = _run_to_use(battle, &"overclock", 120)
	var came: Array[SimEvent] = _came(events, &"decoy")
	assert_eq(came.size(), 1, "a decoy stands")
	assert_false(_kit._used(events, &"overclock").is_empty(), "Overclock answers a kill")
	if came.is_empty():
		return
	var decoy: int = came[0].target_id
	assert_almost_eq(
		_strength(battle, ALLY, AbilityEffect.Status.HASTED), 0.75, 0.001, "Overclock: 0.75"
	)
	events.append_array(_kit._run(battle, 60))
	assert_eq(
		_on_whom(_at_use(events, &"overclock"), AbilityEffect.Status.HASTED),
		[1, ALLY, decoy],
		"every ally and machine"
	)
	assert_eq(_lasted(events, AbilityEffect.Status.HASTED, ALLY), ticks_in(5.0), "for 5 s")


## The Decoy never strikes, and taunts with its own Bulwark once another ally is below 80%.
func _check_decoy() -> void:
	for row: Array in [[100, false], [70, true]]:
		var battle: Battle = _with_ally(_tinker_holding([&"decoy"]), [6.0])
		battle.heroes[1].health = row[0]
		var events: Array[SimEvent] = _kit._run(battle, 80)
		var came: Array[SimEvent] = _came(events, &"decoy")
		assert_eq(came.size(), 1, "Decoy: one comes")
		if came.is_empty():
			return
		var decoy: int = came[0].target_id
		assert_eq(came[0].amount, ticks_in(10.0), "for 10 s")
		assert_eq(_struck_by(events, decoy), [] as Array[int], "a decoy never strikes")
		var what: String = "with the ally at %d" % row[0]
		var wanted: bool = row[1]
		var bulwark: bool = not _used_by(events, &"bulwark", decoy).is_empty()
		assert_eq(bulwark, wanted, "the decoy's Bulwark, %s" % what)
		var taunting: bool = _given(events, AbilityEffect.Status.TAUNTING).has(decoy)
		assert_eq(taunting, wanted, "it taunts, %s" % what)


## The Clockwork Guard walks to the front, bashes, and draws blows with Bulwark.
func _check_clockwork_guard() -> void:
	var battle: Battle = _with_ally(_tinker_holding([&"clockwork_guard"]), [8.0])
	battle.heroes[1].health = 70
	var events: Array[SimEvent] = _run_to_use(battle, &"clockwork_guard")
	events.append_array(_kit._run(battle, 1))
	var came: Array[SimEvent] = _came(events, &"clockwork_guard")
	assert_eq(came.size(), 1, "Clockwork Guard: one comes")
	if came.is_empty():
		return
	var guard: int = came[0].target_id
	assert_eq(came[0].amount, ticks_in(15.0), "for 15 s")
	var from: float = battle.combatant(guard).x
	events.append_array(_kit._run(battle, 100))
	var standing: Combatant = battle.combatant(guard)
	if standing != null:
		assert_gt(standing.x, from + 1.0, "it walks to the front")
	assert_false(_struck_by(events, guard).is_empty(), "it bashes")
	assert_false(_used_by(events, &"shield_bash", guard).is_empty(), "with its own Shield Bash")
	assert_false(_used_by(events, &"bulwark", guard).is_empty(), "and its own Bulwark")
	assert_has(_given(events, AbilityEffect.Status.TAUNTING), guard, "it draws the blows")


func _check_demolition() -> void:
	# Bomb: 2x on the nearest and those beside it.
	var places: Array = [3.0, 3.0 + 1.45, 3.0 + 1.55]
	var battle: Battle = _with_ally(_tinker_holding([&"bomb"]), places)
	var landing: Array[SimEvent] = _at_use(_run_to_use(battle, &"bomb"), &"bomb")
	assert_eq(_struck_by(landing, 1), [FOE, FOE + 1], "Bomb: the nearest and 1.45 off")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [20, 20], "for 2x")

	# Firebomb: 0.8x on the furthest and those beside it, burning 5 s.
	places = [3.0, 14.0 - 1.55, 14.0 - 1.45, 14.0]
	battle = _with_ally(_tinker_holding([&"firebomb"]), places)
	var events: Array[SimEvent] = _run_to_use(battle, &"firebomb")
	assert_almost_eq(
		_strength(battle, FOE + 3, AbilityEffect.Status.BURNING), 7.0, 0.001, "burning 7 a second"
	)
	events.append_array(_kit._run(battle, 80))
	landing = _at_use(events, &"firebomb")
	assert_eq(_struck_by(landing, 1), [FOE + 2, FOE + 3], "Firebomb: the furthest")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [8, 8], "for 0.8x")
	assert_eq(_on_whom(landing, AbilityEffect.Status.BURNING), [FOE + 2, FOE + 3], "burning")
	assert_eq(_lasted(events, AbilityEffect.Status.BURNING, FOE + 3), ticks_in(5.0), "for 5 s")

	# Concussion Charge: 1.5x and stunned 2 s within 2 tiles of the nearest, not 2.5.
	battle = _with_ally(_tinker_holding([&"concussion_charge"]), [3.0, 5.0, 5.5])
	events = _run_to_use(battle, &"concussion_charge")
	events.append_array(_kit._run(battle, 40))
	landing = _at_use(events, &"concussion_charge")
	assert_eq(_struck_by(landing, 1), [FOE, FOE + 1], "Concussion Charge: within 2")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [15, 15], "for 1.5x")
	assert_eq(_on_whom(landing, AbilityEffect.Status.STUNNED), [FOE, FOE + 1], "stunned")
	assert_eq(_lasted(events, AbilityEffect.Status.STUNNED, FOE + 1), ticks_in(2.0), "for 2 s")

	# Powder Keg: every enemy 3.5x and burning 5 s.
	battle = _with_ally(_tinker_holding([&"powder_keg"]), [3.0, 8.0, 14.0])
	events = _run_to_use(battle, &"powder_keg")
	assert_almost_eq(
		_strength(battle, FOE + 2, AbilityEffect.Status.BURNING), 4.0, 0.001, "burning 4 a second"
	)
	events.append_array(_kit._run(battle, 80))
	landing = _at_use(events, &"powder_keg")
	var every: Array[int] = [FOE, FOE + 1, FOE + 2]
	assert_eq(_struck_by(landing, 1), every, "Powder Keg: every enemy")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [35, 35, 35], "for 3.5x")
	assert_eq(_on_whom(landing, AbilityEffect.Status.BURNING), every, "burning")
	assert_eq(_lasted(events, AbilityEffect.Status.BURNING, FOE + 1), ticks_in(5.0), "for 5 s")


## Chain Reaction: the Tinker's kill strikes every enemy left for 0.8x.
func _check_chain_reaction() -> void:
	var tinker: Combatant = _tinker_holding([&"chain_reaction"], {"attack_range": 20.0})
	var battle: Battle = _with_ally(tinker, [3.0, 8.0, 14.0])
	battle.monsters[0].max_health = 10
	battle.monsters[0].health = 10
	var events: Array[SimEvent] = _run_to_use(battle, &"chain_reaction")
	var landing: Array[SimEvent] = _at_use(events, &"chain_reaction")
	assert_false(landing.is_empty(), "Chain Reaction answers a kill")
	var blast: Array[SimEvent] = []
	for e: SimEvent in _kit._of(landing, HIT, 1):
		if e.target_id != FOE:
			blast.append(e)
	var left: Array[int] = _kit._targets(blast)
	left.sort()
	assert_eq(left, [FOE + 1, FOE + 2], "every enemy left")
	assert_eq(_kit._amounts(blast), [8, 8], "for 0.8x")


func _check_gadgets() -> void:
	# Bear Trap: 1x through armor on the nearest, then bleeding 0.5 and 50% slower for 4 s.
	var battle: Battle = _with_ally(_tinker_holding([&"bear_trap"]), [3.0, 9.0], {"armor": 6})
	var events: Array[SimEvent] = _run_to_use(battle, &"bear_trap")
	assert_almost_eq(_strength(battle, FOE, AbilityEffect.Status.BLEEDING), 5.0, 0.001, "bleed 5")
	assert_almost_eq(_strength(battle, FOE, AbilityEffect.Status.SLOWED), 1.5, 0.001, "slowed")
	events.append_array(_kit._run(battle, 60))
	var landing: Array[SimEvent] = _at_use(events, &"bear_trap")
	assert_eq(_struck_by(landing, 1), [FOE], "Bear Trap: the nearest")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [10], "1x, armor or not")
	assert_eq(_given(landing, AbilityEffect.Status.BLEEDING), [FOE], "bleeding")
	assert_eq(_given(landing, AbilityEffect.Status.SLOWED), [FOE], "and slowed")
	assert_eq(_lasted(events, AbilityEffect.Status.BLEEDING, FOE), ticks_in(4.0), "for 4 s")
	assert_eq(_lasted(events, AbilityEffect.Status.SLOWED, FOE), ticks_in(4.0), "for 4 s")

	# Flash Powder: every enemy stunned 1.5 s and 25% weaker for 5 s.
	battle = _with_ally(_tinker_holding([&"flash_powder"]), [3.0, 8.0, 14.0])
	events = _run_to_use(battle, &"flash_powder")
	assert_almost_eq(
		_strength(battle, FOE + 2, AbilityEffect.Status.WEAKENED), 0.75, 0.001, "weakened"
	)
	events.append_array(_kit._run(battle, 80))
	landing = _at_use(events, &"flash_powder")
	var every: Array[int] = [FOE, FOE + 1, FOE + 2]
	assert_eq(_on_whom(landing, AbilityEffect.Status.STUNNED), every, "Flash: stunned")
	assert_eq(_on_whom(landing, AbilityEffect.Status.WEAKENED), every, "and weakened")
	assert_eq(_lasted(events, AbilityEffect.Status.STUNNED, FOE + 1), ticks_in(1.5), "for 1.5 s")
	assert_eq(_lasted(events, AbilityEffect.Status.WEAKENED, FOE + 1), ticks_in(5.0), "for 5 s")


## Spring Glove: about a quarter of hits push the one struck 1.5 tiles back; a miss never.
func _check_spring_glove() -> void:
	var tinker: Combatant = _tinker_holding([&"spring_glove"], {"attack_range": 20.0})
	var battle: Battle = _with_ally(tinker, [4.0], {"max_health": 100000})
	var events: Array[SimEvent] = []
	var pushed: int = 0
	var punches: int = 0
	for i: int in 2000:
		var before: float = battle.monsters[0].x
		var now: Array[SimEvent] = _kit._run(battle, 1)
		events.append_array(now)
		if not _kit._used(now, &"spring_glove").is_empty():
			punches += 1
			if is_equal_approx(battle.monsters[0].x, minf(before + 1.5, 16.0)):
				pushed += 1
		if battle.monsters[0].x > 12.0:
			battle.monsters[0].x = 4.0
	var hits: int = _kit._of(events, HIT, 1).size()
	var share: float = punches / maxf(hits, 1.0)
	assert_gte(hits, 100, "a long fight: %d hits" % hits)
	assert_between(share, 0.17, 0.33, "Spring Glove on about 25%%: %d of %d" % [punches, hits])
	assert_eq(pushed, punches, "each punch pushes the one struck 1.5 tiles back")

	tinker = _tinker_holding([&"spring_glove"], {"attack_range": 20.0})
	battle = _with_ally(tinker, [4.0], {"max_health": 100000})
	var dodging: AbilityEffect = _kit._st("NIMBLE", 600.0, 1.0, "SELF")
	BattleStatuses.apply(battle, battle.monsters[0], battle.monsters[0], dodging, &"dodging")
	events = _kit._run(battle, 300)
	assert_gt(_kit._of(events, SimEvent.Kind.MISSED, 1).size(), 10, "the Tinker misses")
	assert_true(_kit._used(events, &"spring_glove").is_empty(), "and the glove never fires")


## A self-aimed action waits for an enemy within 9 tiles: at 9.5, standing still, never used.
func _check_waits_for_an_enemy() -> void:
	var held: Array[StringName] = [&"gun_turret", &"flame_turret", &"spark_coil", &"siege_cannon"]
	held.append_array([&"powder_keg", &"decoy", &"flash_powder", &"clockwork_guard"])
	for id: StringName in held:
		var tinker: Combatant = _tinker_holding([id])
		var battle: Battle = _with_ally(tinker, [9.5])
		battle.monsters[0].x = battle.heroes[0].x + 9.5
		var events: Array[SimEvent] = _kit._run(battle, 60)
		assert_true(_kit._used(events, id).is_empty(), "%s: no enemy within 9, not used" % id)


# --- R4 ------------------------------------------------------------------------


func test_r4_pictures() -> void:
	var sheet_path: String = "res://assets/sprites/ui/pictures_tinker.png"
	assert_has(UiIcon.SHEETS, sheet_path, "its own sheet")
	var after: int = UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_bard.png") + 1
	assert_eq(UiIcon.SHEETS.find(sheet_path), after, "after the Bard's")
	var t063: T063 = T063.new()
	var tinker: Array[StringName] = _every_node(TINKER)
	var ids: Array[StringName] = tinker.duplicate()
	ids.append(WRENCH)
	# Every other picture in every sheet, by its pixels.
	var others: Dictionary[String, StringName] = {}
	for path: String in UiIcon.SHEETS:
		var sheet: PixelSheet = PixelSheet.load_sheet(path)
		for part: String in sheet.part_names:
			if not ids.has(StringName(part)):
				var image: Image = UiIcon.picture(StringName(part)).get_image()
				others[Marshalls.raw_to_base64(image.get_data())] = StringName(part)
	var mine: Dictionary[String, StringName] = {}
	for id: StringName in ids:
		assert_true(UiIcon.has_picture(id), "%s has a picture" % id)
		var texture: Texture2D = UiIcon.picture(id)
		if texture == null:
			continue
		assert_eq(Vector2(texture.get_size()), Vector2(16, 16), "%s: 16x16" % id)
		var image: Image = texture.get_image()
		var key: String = Marshalls.raw_to_base64(image.get_data())
		assert_false(others.has(key), "%s is not %s" % [id, others.get(key, &"")])
		assert_false(mine.has(key), "%s is not %s" % [id, mine.get(key, &"")])
		mine[key] = id
		assert_true(t063._on_palette(image), "%s: in the master palette" % id)
		assert_gt(t063._opaque(image), 40, "%s: a picture, not a speck" % id)
	for i: int in tinker.size():
		for j: int in range(i + 1, tinker.size()):
			var a: Image = UiIcon.picture(tinker[i]).get_image()
			var b: Image = UiIcon.picture(tinker[j]).get_image()
			var apart: int = t063._differing(a, b)
			assert_gte(
				apart, T063.GLANCE_PIXELS, "%s and %s differ plainly" % [tinker[i], tinker[j]]
			)
	t063.free()
	var def: HeroClassDef = Content.hero_class(TINKER)
	var wrench: StringName = def.artifact_picture if def != null else &""
	assert_eq(wrench, WRENCH, "the Wrench's picture is its own")


# --- R5 ------------------------------------------------------------------------


func test_r5_each_path_is_worth_having() -> void:
	_check_paths_win(TINKER, TINKER)


# --- R7 ------------------------------------------------------------------------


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


func test_r7_on_screen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _tinker_down()
	var sim: Simulation = main.simulation
	var tinker: Hero = sim.party.hero(TINKER_ID)
	assert_not_null(tinker, "the Tinker is recruited")
	if tinker == null:
		return
	assert_eq(tinker.class_id, TINKER, "a Tinker")
	assert_eq(sim.party.heroes[MAGE_PLACE], tinker, "in the Mage's place")
	# Drawn as the Knight, under its own name.
	var sprite: CharacterSprite = main.world.character(TINKER_ID)
	assert_not_null(sprite, "a sprite")
	if sprite != null:
		assert_eq(sprite._sheet, PixelSheet.load_sheet(KNIGHT_SHEET), "the Knight's sheet")
	var frame: HeroFrameView = _frame_of(main, tinker)
	assert_eq(frame.icon.texture, main.hud.icon(&"knight"), "the Knight's picture on its frame")
	assert_eq(frame.name_label.text, "Tinker", "under its own name")
	var shown: HeroWindow = _open(main, tinker, HeroWindow.Page.STATS)
	assert_eq(shown.portrait.texture, main.hud.icon(&"knight"), "and in its window")
	assert_eq(shown.title, "Tinker", "its window's title")
	# The tally: its bar orange over brick, its picture the Knight's.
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
		assert_eq(tally.portraits[line].texture, main.hud.icon(&"knight"), "the Knight's picture")
	_check_machine_drawn(main)
	_check_showcase_machines()
	_check_tinker_specimen()


## A machine the Tinker sets down is drawn with the placeholder sheet, in the Tinker's colour.
func _check_machine_drawn(main: Main) -> void:
	var sim: Simulation = main.simulation
	var fighting: Callable = func() -> bool:
		var e: Expedition = sim.expedition
		return e.state == Expedition.State.FIGHTING and e.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_5_MIN), "a fight")
	if sim.expedition.battle == null:
		return
	for monster: Combatant in sim.expedition.battle.monsters:
		monster.max_health *= 60
		monster.health = monster.max_health
		monster.damage = 1
	_frame(main, 0)
	_frame(main, 0)
	var heard: Array[SimEvent] = []
	main.world.sim_event.connect(func(event: SimEvent) -> void: heard.append(event))
	var fighter: Combatant = sim.expedition.battle.combatant(TINKER_ID)
	var turret: AbilityDef = Content.ability(&"gun_turret")
	fighter.abilities.append(turret)
	fighter.action_ready_tick[turret.id] = sim.expedition.battle.tick
	var came: SimEvent = null
	for i: int in 200:
		_frame(main, 1)
		for f: int in FRAMES_PER_TICK - 1:
			_frame(main, 0)
		var summoned: Array[SimEvent] = _of_kind(heard, SimEvent.Kind.SUMMONED, TINKER_ID)
		if not summoned.is_empty():
			came = summoned[0]
			break
	assert_not_null(came, "the Tinker sets down a turret")
	if came == null:
		return
	var drawn: CharacterSprite = main.world.character(came.target_id)
	assert_not_null(drawn, "the turret is drawn")
	if drawn != null:
		assert_eq(drawn._sheet, PixelSheet.load_sheet(PLACEHOLDER_SHEET), "with the placeholder")
	assert_eq(main.world.summons.colour_of(came.target_id), &"orange", "in the Tinker's colour")


## The showcase's Tinker moment: the four turrets arrive and fight; the Bard's moment follows.
func _check_showcase_machines() -> void:
	var moment_class: StringName = Showcase.CLASS_MOMENTS.get(&"tinker_actions", &"")
	assert_eq(moment_class, TINKER, "the Tinker's moment")
	var path_index: int = Showcase.CLASS_PATHS.get(TINKER, -1)
	assert_eq(path_index, 0, "on Turrets")
	var scene: PackedScene = load(SHOWCASE_SCENE)
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var arrived: Dictionary[StringName, bool] = {}
	var struck: Dictionary[StringName, bool] = {}
	var kinds: Dictionary[int, StringName] = {}
	var heard: Callable = func(event: SimEvent) -> void:
		var battle: Battle = showcase.main.simulation.expedition.battle
		if event.kind == SimEvent.Kind.SUMMONED and battle != null:
			var summon: Combatant = battle.combatant(event.target_id)
			if summon != null:
				arrived[summon.def_id] = true
				kinds[summon.id] = summon.def_id
		elif event.kind == SimEvent.Kind.HIT and kinds.has(event.source_id):
			struck[kinds[event.source_id]] = true
	showcase.main.world.sim_event.connect(heard)
	showcase.skip_to(&"tinker_actions")
	assert_eq(showcase.moment(), &"tinker_actions", "the moment begins")
	var tinker: Hero = showcase.main.simulation.party.heroes[MAGE_PLACE]
	assert_eq(tinker.class_id, TINKER, "the Tinker stands in for the Mage")
	assert_eq(tinker.talents(), _tree(TINKER).path(0).nodes, "holding Turrets")
	var start: float = showcase.elapsed
	while (
		showcase.moment() == &"tinker_actions"
		and showcase.elapsed - start < Showcase.GIVE_UP_SECONDS
	):
		showcase.advance(1.0 / 30.0)
	var seen: bool = showcase.evidence.get(&"tinker_actions", false)
	assert_true(seen, "the moment was seen")
	for machine: StringName in [&"gun_turret", &"flame_turret", &"spark_coil", &"siege_cannon"]:
		assert_true(arrived.has(machine), "the %s arrived: %s" % [machine, arrived.keys()])
		assert_true(struck.has(machine), "the %s fought: %s" % [machine, struck.keys()])
	assert_eq(showcase.moment(), &"bard_actions", "the Bard's moment next")
	var after: StringName = showcase.main.simulation.party.heroes[MAGE_PLACE].class_id
	assert_ne(after, TINKER, "the Tinker stands down")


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
	for id: StringName in _every_node(TINKER):
		var shown: Array[UiIcon] = specimen.icons_of(id)
		assert_eq(shown.size(), 4, "%s: four states" % id)
		for icon: UiIcon in shown:
			assert_true(room.encloses(icon.get_global_rect()), "%s: wholly on the sheet" % id)


# --- R10 -----------------------------------------------------------------------


func test_r10_the_wiki() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI)
	assert_true(page.contains("<h3>Tinker</h3>"), "the wiki has the Tinker among its classes")
	var wrench: bool = page.contains("Tinker&rsquo;s Wrench") or page.contains("Tinker's Wrench")
	assert_true(wrench, "the wiki names the Wrench")
	for path: Array in TINKER_PATHS:
		var path_name: String = path[0]
		assert_true(
			page.contains("<strong>%s</strong>" % path_name), "the wiki names %s" % path_name
		)
	assert_true(page.contains("800 gold and 30 Old bones"), "and its price")
