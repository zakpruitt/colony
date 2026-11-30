extends "res://tests/acceptance/talent_tree_test_base.gd"
## Acceptance tests for specs/120-the-witch-doctor/spec.md, one per requirement. R6 is in
## test_120_every_ability_is_seen.gd; R8 is the recorded-hash tests and R9 the amended suite.

const WITCH_DOCTOR: StringName = &"witch_doctor"
## The Mask's picture, in the artifacts' sheet.
const MASK: StringName = &"witch_doctors_mask"
## "The class, as data": each field and its value.
const FIELDS: Dictionary = {
	"display_name": "Witch Doctor",
	"role": HeroClassDef.Role.HEALER,
	"max_health": 60,
	"health_per_level": 9,
	"damage": 3,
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
## "Three paths of five": each path's name, its summary and its five nodes.
const DOCTOR_PATHS: Array = [
	[
		"Hexer",
		"hexes that spread marks and weakness",
		[&"hex", &"spreading_curse", &"evil_eye", &"voodoo_doll", &"doom"],
	],
	[
		"Totems",
		"totems that heal, hex and ward",
		[&"healing_totem", &"hex_totem", &"ward_totem", &"war_totem", &"great_totem"],
	],
	[
		"Spirits",
		"cold spirits that chill foes and drain life",
		[&"chilling_spirit", &"drain_life", &"restless_dead", &"soul_harvest", &"spirit_storm"],
	],
]
const DOCTOR_COLOURS: Array[StringName] = [&"orchid", &"tan", &"cyan"]
## The totems, by the ability that plants each: its health and healing shares, armor, how far
## ahead it stands, its seconds and the abilities it fights with.
const TOTEMS: Dictionary = {
	&"healing_totem": [0.6, 0.8, 2, 0.5, 15.0, [&"renewal"]],
	&"hex_totem": [0.6, 0.0, 2, 1.5, 15.0, [&"hallowed_ground"]],
	&"ward_totem": [0.6, 0.0, 2, 0.5, 15.0, [&"aegis"]],
	&"war_totem": [0.6, 0.0, 2, 1.0, 15.0, [&"war_banner"]],
	&"great_totem": [1.5, 1.0, 4, 1.0, 20.0, [&"blessing", &"hallowed_ground", &"prayer"]],
}
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")
const WITCH_DOCTOR_SHEET: String = CharacterSprite.HEROES_DIR + "/witch_doctor.png"
const PLACEHOLDER_SHEET: String = CharacterSprite.SUMMONS_DIR + "/placeholder.png"
## The Cleric's id, and the id the recruited Witch Doctor is given (one past the four).
const CLERIC_ID: int = 4
const DOCTOR_ID: int = 5
const SETTLE_FRAMES: int = 40
const FRAMES_PER_TICK: int = 6
## The built Witch Doctor's healing power, as the class's at any level.
const POWER: int = 16
## The ally beside the Witch Doctor in a built battle, and the dummies' first id.
const ALLY: int = 2
const FOE: int = 10
## Every built battle's dummies, near to far.
const THREE: Array = [3.0, 7.0, 12.0]

const HIT := SimEvent.Kind.HIT

# --- Helpers -------------------------------------------------------------------


## A battle of a Witch Doctor (a healer of 100 health and healing power [constant POWER],
## standing still) holding the real abilities [param ids], and an ally (melee, standing still) at
## [param ally_health] of 100, against dummies (1000 health each, standing still, never striking)
## at [param places], ids [constant FOE] on; [param overrides] go on every dummy.
func _doctor_battle(
	ids: Array[StringName], places: Array, ally_health: int = 100, overrides: Dictionary = {}
) -> Battle:
	var values: Dictionary = {"move_speed": 0.0, "heal_power": POWER, "attack_range": 6.0}
	var doctor: Combatant = _kit._hero(1, values, HeroClassDef.Role.HEALER)
	var abilities: Array[AbilityDef] = []
	for id: StringName in ids:
		abilities.append(Content.ability(id))
	_kit._give(doctor, abilities)
	var ally: Combatant = _kit._hero(ALLY, {"move_speed": 0.0})
	ally.health = ally_health
	var monsters: Array = []
	for i: int in places.size():
		monsters.append(_kit._dummy(FOE + i, overrides))
	var battle: Battle = _kit._battle([doctor, ally], monsters, 16.0)
	for i: int in places.size():
		battle.monsters[i].x = places[i]
	return battle


## The Witch Doctor of [param battle] uses [param id] within [param limit] ticks: the events up to
## and through that tick, or every event if it never did. What the use put on each fighter is
## read from them as it lands.
func _until_landed(battle: Battle, id: StringName, limit: int = 200) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in limit:
		var now: Array[SimEvent] = _kit._run(battle, 1)
		events.append_array(now)
		if not _kit._used(now, id).is_empty():
			break
	return events


## Each status on fighter [param id] of [param battle] now, with its strength.
static func _statuses_on(battle: Battle, id: int) -> Dictionary[AbilityEffect.Status, float]:
	var found: Dictionary[AbilityEffect.Status, float] = {}
	var on: Combatant = battle.combatant(id)
	if on == null:
		return found
	for kind: int in on.statuses:
		var status: CombatStatus = on.statuses[kind]
		found[kind as AbilityEffect.Status] = status.amount
	return found


## Checks [param status] is on each fighter of [param ids] of [param battle] at [param strength].
func _check_strength(
	battle: Battle, ids: Array[int], status: AbilityEffect.Status, strength: float, what: String
) -> void:
	for id: int in ids:
		var on: Dictionary[AbilityEffect.Status, float] = _statuses_on(battle, id)
		assert_true(on.has(status), "%s: on %d" % [what, id])
		if on.has(status):
			assert_almost_eq(on[status], strength, 0.001, "%s: %s on %d" % [what, strength, id])


## Who [param landing] put [param status] on, in ascending order, each for [param seconds].
func _given_for(
	landing: Array[SimEvent], status: AbilityEffect.Status, seconds: float
) -> Array[int]:
	var found: Array[int] = []
	for e: SimEvent in _kit._of(landing, SimEvent.Kind.STATUS_BEGAN):
		if e.status == status:
			assert_eq(e.amount, ticks_in(seconds), "status %d for %s s" % [status, seconds])
			found.append(e.target_id)
	found.sort()
	return found


## What [param source] healed in [param events]: "<target>:<amount>" for each heal, sorted.
func _healed_by(events: Array[SimEvent], source: int) -> Array[String]:
	var found: Array[String] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.HEALED, source):
		found.append("%d:%d" % [e.target_id, e.amount])
	found.sort()
	return found


## The hits [param source] landed in [param events]: "<target>:<amount>" for each, sorted.
func _hits_by(events: Array[SimEvent], source: int) -> Array[String]:
	var found: Array[String] = []
	for e: SimEvent in _kit._of(events, HIT, source):
		found.append("%d:%d" % [e.target_id, e.amount])
	found.sort()
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_the_class_as_data() -> void:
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
	assert_eq(def.damage + 13 * def.damage_per_level, 16, "16 damage at level 14")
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


# --- R2 ------------------------------------------------------------------------


func test_r2_three_paths_of_five() -> void:
	var tree: TalentTreeDef = _tree(WITCH_DOCTOR)
	assert_not_null(tree, "data/talents/witch_doctor.tres")
	if tree == null:
		return
	assert_eq(tree.validate(), PackedStringArray(), "the tree validates")
	assert_eq(tree.paths.size(), TalentTreeDef.PATH_COUNT, "three paths")
	for index: int in mini(tree.paths.size(), DOCTOR_PATHS.size()):
		var each: SkillPathDef = tree.path(index)
		var wanted: Array = DOCTOR_PATHS[index]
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
		var colour: StringName = PathColours.of(WITCH_DOCTOR, index)
		assert_eq(colour, DOCTOR_COLOURS[index], "%s's colour" % path_name)
		_check_not_a_state(colour)
	for other: StringName in [&"knight", &"rogue", &"mage", &"cleric"]:
		var theirs: TalentTreeDef = _tree(other)
		assert_eq(tree.rank_xp, theirs.rank_xp, "the %s's rank XP" % other)
		assert_eq(tree.tier_ranks, theirs.tier_ranks, "the %s's tier ranks" % other)
		assert_eq(tree.uses_counted, theirs.uses_counted, "the %s's uses counted" % other)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_abilities_do_what_they_say() -> void:
	for path: Array in DOCTOR_PATHS:
		for id: StringName in path[2]:
			var ability: AbilityDef = Content.ability(id)
			assert_not_null(ability, "%s is under data/abilities" % id)
			if ability == null:
				return
			assert_eq(ability.validate(), PackedStringArray(), "%s validates" % id)
			assert_true(ability.description.ends_with("."), "%s: one plain line" % id)
			if ability.is_action():
				assert_true(ability.ready_at_start, "%s is ready as a fight starts" % id)
				assert_eq(ability.aim, AbilityDef.Aim.SELF, "%s is aimed at itself" % id)
	_check_used_while_hurt()
	_check_waits_for_an_enemy()
	_check_hexer()
	_check_doom()
	_check_spirits()
	_check_drains()
	_check_totems_as_listed()
	_check_healing_totem()
	_check_hex_and_war_totems()
	_check_ward_totem()
	_check_great_totem()


## Every action is used while an ally is below 80%: a healer's self-aimed action is not held back.
func _check_used_while_hurt() -> void:
	for id: StringName in _every_node(WITCH_DOCTOR):
		if not Content.ability(id).is_action():
			continue
		var battle: Battle = _doctor_battle([id], THREE, 50)
		var events: Array[SimEvent] = _until_landed(battle, id)
		assert_false(_kit._used(events, id).is_empty(), "%s: used with an ally at 50%%" % id)


## An action waits for an enemy within 9 tiles: at 9.5, never used.
func _check_waits_for_an_enemy() -> void:
	for id: StringName in _every_node(WITCH_DOCTOR):
		if not Content.ability(id).is_action():
			continue
		var battle: Battle = _doctor_battle([id], [9.5])
		battle.monsters[0].x = battle.heroes[0].x + 9.5
		var events: Array[SimEvent] = _kit._run(battle, 80)
		assert_true(_kit._used(events, id).is_empty(), "%s: no enemy within 9, not used" % id)


func _check_hexer() -> void:
	# Hex: marked 1.15 and weakened 0.8 for 6 s, on the nearest only.
	var battle: Battle = _doctor_battle([&"hex"], THREE, 50)
	var landing: Array[SimEvent] = _at_use(_until_landed(battle, &"hex"), &"hex")
	assert_eq(
		_given_for(landing, AbilityEffect.Status.MARKED, 6.0), [FOE], "Hex: marks the nearest"
	)
	assert_eq(_given_for(landing, AbilityEffect.Status.WEAKENED, 6.0), [FOE], "and weakens it")
	_check_strength(battle, [FOE], AbilityEffect.Status.MARKED, 1.15, "Hex")
	_check_strength(battle, [FOE], AbilityEffect.Status.WEAKENED, 0.8, "Hex")

	# Spreading Curse: every enemy marked 1.2 for 6 s.
	battle = _doctor_battle([&"spreading_curse"], THREE)
	landing = _at_use(_until_landed(battle, &"spreading_curse"), &"spreading_curse")
	var every: Array[int] = [FOE, FOE + 1, FOE + 2]
	assert_eq(
		_given_for(landing, AbilityEffect.Status.MARKED, 6.0), every, "Spreading Curse: every enemy"
	)
	_check_strength(battle, every, AbilityEffect.Status.MARKED, 1.2, "Spreading Curse")

	# Evil Eye: as the fight starts, the nearest strikes 30% slower for 10 s.
	battle = _doctor_battle([&"evil_eye"], THREE)
	var events: Array[SimEvent] = _kit._run(battle, 1)
	landing = _at_use(events, &"evil_eye")
	assert_false(landing.is_empty(), "Evil Eye as the fight starts")
	assert_eq(
		_given_for(landing, AbilityEffect.Status.SLOWED, 10.0), [FOE], "Evil Eye: the nearest"
	)
	_check_strength(battle, [FOE], AbilityEffect.Status.SLOWED, 1.3, "Evil Eye")

	# Voodoo Doll: 1.5x the healing power through armor, and a stun of 1 s, on the nearest.
	battle = _doctor_battle([&"voodoo_doll"], THREE, 100, {"armor": 6})
	landing = _at_use(_until_landed(battle, &"voodoo_doll"), &"voodoo_doll")
	assert_eq(_hits_by(landing, 1), ["10:24"], "Voodoo Doll: 24 on the nearest, armor or not")
	assert_eq(_given_for(landing, AbilityEffect.Status.STUNNED, 1.0), [FOE], "and it is stunned")


## Doom: every enemy marked 1.3, weakened 0.6 and slowed 1.4, each for 8 s.
func _check_doom() -> void:
	var battle: Battle = _doctor_battle([&"doom"], THREE)
	var landing: Array[SimEvent] = _at_use(_until_landed(battle, &"doom"), &"doom")
	var every: Array[int] = [FOE, FOE + 1, FOE + 2]
	var wanted: Dictionary = {
		AbilityEffect.Status.MARKED: 1.3,
		AbilityEffect.Status.WEAKENED: 0.6,
		AbilityEffect.Status.SLOWED: 1.4
	}
	for status: AbilityEffect.Status in wanted:
		var strength: float = wanted[status]
		assert_eq(_given_for(landing, status, 8.0), every, "Doom %d: every enemy" % status)
		_check_strength(battle, every, status, strength, "Doom")


func _check_spirits() -> void:
	# Chilling Spirit: chilled 0.6 of the healing power and slowed 1.3, 6 s, on the nearest.
	var battle: Battle = _doctor_battle([&"chilling_spirit"], THREE)
	var landing: Array[SimEvent] = _at_use(
		_until_landed(battle, &"chilling_spirit"), &"chilling_spirit"
	)
	assert_eq(
		_given_for(landing, AbilityEffect.Status.CHILLED, 6.0),
		[FOE],
		"Chilling Spirit: the nearest"
	)
	assert_eq(_given_for(landing, AbilityEffect.Status.SLOWED, 6.0), [FOE], "and slowed")
	_check_strength(battle, [FOE], AbilityEffect.Status.CHILLED, 0.6 * POWER, "Chilling Spirit")
	_check_strength(battle, [FOE], AbilityEffect.Status.SLOWED, 1.3, "Chilling Spirit")

	# Restless Dead: as the fight starts every enemy is chilled for 8 s, half the healing power
	# a second.
	battle = _doctor_battle([&"restless_dead"], THREE)
	var events: Array[SimEvent] = _kit._run(battle, 1)
	landing = _at_use(events, &"restless_dead")
	var every: Array[int] = [FOE, FOE + 1, FOE + 2]
	assert_eq(
		_given_for(landing, AbilityEffect.Status.CHILLED, 8.0), every, "Restless Dead: every enemy"
	)
	_check_strength(battle, every, AbilityEffect.Status.CHILLED, 0.5 * POWER, "Restless Dead")
	events = _kit._run(battle, ticks_in(1.0) + 1)
	var ticked: Array[int] = []
	for e: SimEvent in _kit._of(events, HIT, 1):
		if e.target_id == FOE + 2:
			ticked.append(e.amount)
	assert_eq(ticked, [8], "the chill ticks at 8 a second on the far one")

	# Spirit Storm: every enemy chilled 0.6 of the healing power and slowed 1.5 for 8 s; every
	# ally healed by 1.5x the healing power.
	battle = _doctor_battle([&"spirit_storm"], THREE, 30)
	battle.heroes[0].health = 30
	landing = _at_use(_until_landed(battle, &"spirit_storm"), &"spirit_storm")
	assert_eq(
		_given_for(landing, AbilityEffect.Status.CHILLED, 8.0),
		every,
		"Spirit Storm: chills every enemy"
	)
	assert_eq(_given_for(landing, AbilityEffect.Status.SLOWED, 8.0), every, "and slows them")
	_check_strength(battle, every, AbilityEffect.Status.CHILLED, 0.6 * POWER, "Spirit Storm")
	_check_strength(battle, every, AbilityEffect.Status.SLOWED, 1.5, "Spirit Storm")
	assert_eq(_healed_by(landing, 1), ["1:24", "2:24"], "every ally heals by 24")


func _check_drains() -> void:
	# Drain Life: 1.5x the healing power on the nearest, the Witch Doctor healed by as much, every
	# ally by the healing power.
	var battle: Battle = _doctor_battle([&"drain_life"], THREE, 30)
	battle.heroes[0].health = 30
	var landing: Array[SimEvent] = _at_use(_until_landed(battle, &"drain_life"), &"drain_life")
	assert_eq(_hits_by(landing, 1), ["10:24"], "Drain Life: 24 on the nearest")
	assert_eq(_healed_by(landing, 1), ["1:16", "1:24", "2:16"], "24 stolen; 16 to every ally")

	# Soul Harvest: every enemy takes the healing power through armor; every ally mends 0.5 of it
	# for 6 s.
	battle = _doctor_battle([&"soul_harvest"], THREE, 100, {"armor": 6})
	landing = _at_use(_until_landed(battle, &"soul_harvest"), &"soul_harvest")
	var struck: Array[String] = ["10:16", "11:16", "12:16"]
	assert_eq(_hits_by(landing, 1), struck, "Soul Harvest: 16 on every enemy, armor or not")
	assert_eq(_given_for(landing, AbilityEffect.Status.MENDING, 6.0), [1, ALLY], "every ally mends")
	_check_strength(battle, [1, ALLY], AbilityEffect.Status.MENDING, 0.5 * POWER, "Soul Harvest")


## Each totem comes one at a time, one at most, with the shares, armor, place, seconds and
## abilities listed; none moves and none strikes.
func _check_totems_as_listed() -> void:
	for id: StringName in TOTEMS:
		var row: Array = TOTEMS[id]
		var effect: AbilityEffect = Content.ability(id).effects[0]
		var summon: SummonDef = effect.summon
		assert_eq(effect.does, AbilityEffect.Does.SUMMON, "%s plants a totem" % id)
		assert_eq(summon.id, id, "%s's totem" % id)
		assert_eq(effect.count, 1, "%s: one a use" % id)
		assert_eq(effect.summon_cap, 1, "%s: one at most" % id)
		var listed: Array = row[5]
		var abilities: Array[StringName] = []
		abilities.assign(listed)
		var got: Array = [
			summon.health_share, summon.heal_share, summon.armor, summon.ahead, summon.seconds
		]
		assert_eq(got, row.slice(0, 5), "%s's shares, armor, place and seconds" % id)
		assert_eq(summon.abilities, abilities, "%s fights with %s" % [id, listed])
		assert_eq(summon.move_speed, 0.0, "%s never moves" % id)
		assert_eq(summon.damage_share, 0.0, "%s never strikes" % id)
		assert_eq(
			[summon.attack_interval, summon.windup, summon.attack_range],
			[1.2, 0.2, 1.0],
			"%s's timing" % id
		)


## Plants [param id]'s totem in a built battle (the ally at [param ally_health]) and plays on
## [param ticks] past it: [the battle, the events, the totem's id, or -1], having checked it came
## for its seconds, never moved and never struck.
func _planted(id: StringName, ally_health: int, ticks: int = 60) -> Array:
	var battle: Battle = _doctor_battle([id], THREE, ally_health)
	var events: Array[SimEvent] = _until_landed(battle, id)
	var totem: int = -1
	for e: SimEvent in _kit._of(events, SimEvent.Kind.SUMMONED):
		if e.ability_id == id:
			totem = e.target_id
			var seconds: float = TOTEMS[id][4]
			assert_eq(e.amount, ticks_in(seconds), "%s for its seconds" % id)
	assert_ne(totem, -1, "%s: a totem comes" % id)
	if totem == -1:
		return [battle, events, totem]
	var standing: float = battle.combatant(totem).x
	var moved: bool = false
	for i: int in ticks:
		events.append_array(_kit._run(battle, 1))
		var there: Combatant = battle.combatant(totem)
		moved = moved or (there != null and not is_equal_approx(there.x, standing))
	assert_false(moved, "%s never moves" % id)
	assert_eq(_kit._of(events, HIT, totem), [] as Array[SimEvent], "%s never strikes" % id)
	return [battle, events, totem]


## The uses of [param ability] by [param source] in [param events].
func _totem_used(events: Array[SimEvent], ability: StringName, source: int) -> int:
	return _kit._of(_kit._used(events, ability), SimEvent.Kind.ABILITY_USED, source).size()


## The Healing Totem mends the weakest hurt ally with its own Renewal, its healing power its
## share of the Witch Doctor's.
func _check_healing_totem() -> void:
	var planted: Array = _planted(&"healing_totem", 50)
	var battle: Battle = planted[0]
	var events: Array[SimEvent] = planted[1]
	var totem: int = planted[2]
	if totem == -1:
		return
	var power: int = roundi(POWER * 0.8)
	var there: Combatant = battle.combatant(totem)
	if there != null:
		assert_eq(there.heal_power, power, "its healing power, 0.8 of the Witch Doctor's")
	assert_gt(_totem_used(events, &"renewal", totem), 0, "with its own Renewal")
	var mended: Array[int] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.STATUS_BEGAN, totem):
		if e.status == AbilityEffect.Status.MENDING:
			mended.append(e.target_id)
	assert_true(not mended.is_empty() and mended[0] == ALLY, "the weakest hurt ally: %s" % [mended])
	assert_false(mended.has(1), "not the Witch Doctor at full health")
	var on: CombatStatus = battle.heroes[1].status(AbilityEffect.Status.MENDING)
	if on != null and on.source_id == totem:
		assert_almost_eq(on.amount, 0.2 * power, 0.001, "mending by its own healing power")


## The Hex Totem's Hallowed Ground weakens every enemy as it lands; the War Totem's War Banner
## hastes every ally as it lands.
func _check_hex_and_war_totems() -> void:
	var rows: Array = [
		[&"hex_totem", &"hallowed_ground", AbilityEffect.Status.WEAKENED, true, 0.8],
		[&"war_totem", &"war_banner", AbilityEffect.Status.HASTED, false, 0.85],
	]
	for row: Array in rows:
		var id: StringName = row[0]
		var passive: StringName = row[1]
		var status: AbilityEffect.Status = row[2]
		var on_enemies: bool = row[3]
		var strength: float = row[4]
		var planted: Array = _planted(id, 100)
		var battle: Battle = planted[0]
		var events: Array[SimEvent] = planted[1]
		var totem: int = planted[2]
		if totem == -1:
			continue
		var used: Array[SimEvent] = _kit._used(events, passive)
		var came: Array[SimEvent] = _kit._of(events, SimEvent.Kind.SUMMONED)
		assert_eq(used.size(), 1, "%s: its %s, once" % [id, passive])
		if used.is_empty():
			continue
		assert_eq(used[0].source_id, totem, "%s: its own" % id)
		assert_eq(used[0].tick, came[0].tick, "%s: as it lands" % id)
		var given: Array[int] = _given_for(_at_use(events, passive), status, 10.0)
		var wanted: Array[int] = [1, ALLY, totem]
		if on_enemies:
			wanted = [FOE, FOE + 1, FOE + 2]
		assert_eq(given, wanted, "%s: every %s" % [id, "enemy" if on_enemies else "ally"])
		_check_strength(battle, wanted, status, strength, String(id))


## The Ward Totem shields the weakest ally with its own Aegis.
func _check_ward_totem() -> void:
	var planted: Array = _planted(&"ward_totem", 50)
	var events: Array[SimEvent] = planted[1]
	var totem: int = planted[2]
	if totem == -1:
		return
	assert_gt(_totem_used(events, &"aegis", totem), 0, "Ward Totem: with its own Aegis")
	var shielded: Array[int] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.STATUS_BEGAN, totem):
		if e.status == AbilityEffect.Status.SHIELDED:
			shielded.append(e.target_id)
	assert_true(not shielded.is_empty() and shielded[0] == ALLY, "the weakest: %s" % [shielded])


## The Great Totem's Blessing and Hallowed Ground answer its arrival; its Prayer waits for an
## ally below 80%.
func _check_great_totem() -> void:
	for row: Array in [[100, false], [50, true]]:
		var ally_health: int = row[0]
		var wanted: bool = row[1]
		var planted: Array = _planted(&"great_totem", ally_health, 80)
		var battle: Battle = planted[0]
		var events: Array[SimEvent] = planted[1]
		var totem: int = planted[2]
		if totem == -1:
			return
		var came: Array[SimEvent] = _kit._of(events, SimEvent.Kind.SUMMONED)
		var arrival: Array[SimEvent] = []
		for e: SimEvent in events:
			if e.tick == came[0].tick:
				arrival.append(e)
		assert_eq(_totem_used(arrival, &"blessing", totem), 1, "Blessing as it lands")
		assert_eq(_totem_used(arrival, &"hallowed_ground", totem), 1, "Hallowed Ground too")
		assert_eq(
			_given_for(arrival, AbilityEffect.Status.MENDING, 6.0),
			[1, ALLY, totem],
			"every ally mends"
		)
		var weakened: Array[int] = _given_for(arrival, AbilityEffect.Status.WEAKENED, 10.0)
		assert_eq(weakened, [FOE, FOE + 1, FOE + 2], "every enemy weakened")
		var there: Combatant = battle.combatant(totem)
		if there != null:
			assert_eq(there.heal_power, POWER, "its healing power, the Witch Doctor's")
		var prayed: bool = _totem_used(events, &"prayer", totem) > 0
		assert_eq(prayed, wanted, "Prayer with the ally at %d" % ally_health)
		if prayed:
			var healed: Array[String] = _healed_by(_at_use(events, &"prayer"), totem)
			var ally_healed: bool = healed.any(func(h: String) -> bool: return h.begins_with("2:"))
			assert_true(ally_healed, "Prayer heals the hurt: %s" % [healed])


# --- R4 ------------------------------------------------------------------------


func test_r4_pictures() -> void:
	var sheet_path: String = "res://assets/sprites/ui/pictures_witch_doctor.png"
	assert_has(UiIcon.SHEETS, sheet_path, "its own sheet")
	var after: int = UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_tinker.png") + 1
	assert_eq(UiIcon.SHEETS.find(sheet_path), after, "after the Tinker's")
	var t063: T063 = T063.new()
	var doctor: Array[StringName] = _every_node(WITCH_DOCTOR)
	var ids: Array[StringName] = doctor.duplicate()
	ids.append(MASK)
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
	for i: int in doctor.size():
		for j: int in range(i + 1, doctor.size()):
			var a: Image = UiIcon.picture(doctor[i]).get_image()
			var b: Image = UiIcon.picture(doctor[j]).get_image()
			var apart: int = t063._differing(a, b)
			assert_gte(
				apart, T063.GLANCE_PIXELS, "%s and %s differ plainly" % [doctor[i], doctor[j]]
			)
	t063.free()
	var def: HeroClassDef = Content.hero_class(WITCH_DOCTOR)
	var mask: StringName = def.artifact_picture if def != null else &""
	assert_eq(mask, MASK, "the Mask's picture is its own")


# --- R5 ------------------------------------------------------------------------


## The mean of [param seconds], or 0.
static func _mean(seconds: Array[float]) -> float:
	var total: float = 0.0
	for each: float in seconds:
		total += each
	return total / seconds.size() if not seconds.is_empty() else 0.0


func test_r5_each_path_is_worth_having() -> void:
	_check_paths_win(WITCH_DOCTOR, WITCH_DOCTOR, CLERIC_PLACE)
	var doctor: Array[float] = []
	var cleric: Array[float] = []
	for path: int in 3:
		doctor.append_array(_path_win_seconds(WITCH_DOCTOR, path, WITCH_DOCTOR, CLERIC_PLACE))
		cleric.append_array(_path_win_seconds(&"cleric", path))
	var line: String = (
		"the Witch Doctor wins %d of 15 in %.1f s; the Cleric %d of 15 in %.1f s"
		% [doctor.size(), _mean(doctor), cleric.size(), _mean(cleric)]
	)
	gut.p(line)
	assert_lte(doctor.size(), cleric.size(), "never best in slot: no more wins, " + line)
	assert_gt(_mean(doctor), _mean(cleric), "and slower to win, " + line)


# --- R7 ------------------------------------------------------------------------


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


func test_r7_on_screen() -> void:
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
	_check_totem_drawn(main)
	_check_showcase_totems()
	_check_doctor_specimen()


## A totem the Witch Doctor plants is drawn with the placeholder sheet, in the Witch Doctor's
## colour.
func _check_totem_drawn(main: Main) -> void:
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
	var fighter: Combatant = sim.expedition.battle.combatant(DOCTOR_ID)
	var totem: AbilityDef = Content.ability(&"healing_totem")
	fighter.abilities.append(totem)
	fighter.action_ready_tick[totem.id] = sim.expedition.battle.tick
	var came: SimEvent = null
	for i: int in 200:
		_frame(main, 1)
		for f: int in FRAMES_PER_TICK - 1:
			_frame(main, 0)
		var summoned: Array[SimEvent] = _of_kind(heard, SimEvent.Kind.SUMMONED, DOCTOR_ID)
		if not summoned.is_empty():
			came = summoned[0]
			break
	assert_not_null(came, "the Witch Doctor plants a totem")
	if came == null:
		return
	var drawn: CharacterSprite = main.world.character(came.target_id)
	assert_not_null(drawn, "the totem is drawn")
	if drawn != null:
		assert_eq(drawn._sheet, PixelSheet.load_sheet(PLACEHOLDER_SHEET), "with the placeholder")
	assert_eq(main.world.summons.colour_of(came.target_id), &"tan", "in the Witch Doctor's colour")


## The showcase's Witch Doctor moment: in the Cleric's place on Totems, the five totems arrive
## and put their statuses on the heroes and the monsters; the Tinker's moment follows, the
## Cleric back.
func _check_showcase_totems() -> void:
	var moment_class: StringName = Showcase.CLASS_MOMENTS.get(&"witch_doctor_actions", &"")
	assert_eq(moment_class, WITCH_DOCTOR, "the Witch Doctor's moment")
	var path_index: int = Showcase.CLASS_PATHS.get(WITCH_DOCTOR, -1)
	assert_eq(path_index, 1, "on Totems")
	var scene: PackedScene = load(SHOWCASE_SCENE)
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var arrived: Dictionary[StringName, bool] = {}
	var on_heroes: Dictionary[StringName, bool] = {}
	var on_monsters: Dictionary[StringName, bool] = {}
	var kinds: Dictionary[int, StringName] = {}
	var heard: Callable = func(event: SimEvent) -> void:
		var battle: Battle = showcase.main.simulation.expedition.battle
		if event.kind == SimEvent.Kind.SUMMONED and battle != null:
			var summon: Combatant = battle.combatant(event.target_id)
			if summon != null:
				arrived[summon.def_id] = true
				kinds[summon.id] = summon.def_id
		elif event.kind == SimEvent.Kind.STATUS_BEGAN and kinds.has(event.source_id):
			if event.target_id >= Expedition.FIRST_MONSTER_ID:
				on_monsters[kinds[event.source_id]] = true
			else:
				on_heroes[kinds[event.source_id]] = true
	showcase.main.world.sim_event.connect(heard)
	showcase.skip_to(&"witch_doctor_actions")
	assert_eq(showcase.moment(), &"witch_doctor_actions", "the moment begins")
	var doctor: Hero = showcase.main.simulation.party.heroes[CLERIC_PLACE]
	assert_eq(doctor.class_id, WITCH_DOCTOR, "the Witch Doctor stands in for the Cleric")
	assert_eq(doctor.talents(), _tree(WITCH_DOCTOR).path(1).nodes, "holding Totems")
	var mage: StringName = showcase.main.simulation.party.heroes[MAGE_PLACE].class_id
	assert_eq(mage, &"mage", "the Mage stays")
	var start: float = showcase.elapsed
	while (
		showcase.moment() == &"witch_doctor_actions"
		and showcase.elapsed - start < Showcase.GIVE_UP_SECONDS
	):
		showcase.advance(1.0 / 30.0)
	var seen: bool = showcase.evidence.get(&"witch_doctor_actions", false)
	assert_true(seen, "the moment was seen")
	for totem: StringName in TOTEMS:
		assert_true(arrived.has(totem), "the %s arrived: %s" % [totem, arrived.keys()])
	for totem: StringName in [&"healing_totem", &"ward_totem", &"war_totem", &"great_totem"]:
		assert_true(on_heroes.has(totem), "the %s on the heroes: %s" % [totem, on_heroes.keys()])
	for totem: StringName in [&"hex_totem", &"great_totem"]:
		var on: Array = on_monsters.keys()
		assert_true(on_monsters.has(totem), "the %s on the monsters: %s" % [totem, on])
	assert_eq(showcase.moment(), &"tinker_actions", "the Tinker's moment next")
	var after: StringName = showcase.main.simulation.party.heroes[CLERIC_PLACE].class_id
	assert_eq(after, &"cleric", "the Witch Doctor stands down, the Cleric back")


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
	for id: StringName in _every_node(WITCH_DOCTOR):
		var shown: Array[UiIcon] = specimen.icons_of(id)
		assert_eq(shown.size(), 4, "%s: four states" % id)
		for icon: UiIcon in shown:
			assert_true(room.encloses(icon.get_global_rect()), "%s: wholly on the sheet" % id)


# --- R10 -----------------------------------------------------------------------


func test_r10_the_wiki() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI)
	assert_true(page.contains("<h3>Witch Doctor</h3>"), "the wiki has the Witch Doctor")
	var mask: bool = (
		page.contains("Witch Doctor&rsquo;s Mask") or page.contains("Witch Doctor's Mask")
	)
	assert_true(mask, "the wiki names the Mask")
	for path: Array in DOCTOR_PATHS:
		var path_name: String = path[0]
		assert_true(
			page.contains("<strong>%s</strong>" % path_name), "the wiki names %s" % path_name
		)
	assert_true(page.contains("1200 gold and 25 Embers"), "and its price")
	assert_true(page.contains("rarest"), "and that it is the rarest find")
