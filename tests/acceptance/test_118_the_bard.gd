extends "res://tests/acceptance/talent_tree_test_base.gd"
## Acceptance tests for specs/118-the-bard/spec.md, one per requirement. R6 is in
## test_118_every_ability_is_seen.gd; R8 is the recorded-hash tests and R9 the amended suite.

const BARD: StringName = &"bard"
## The Lute's picture, in the artifacts' sheet.
const LUTE: StringName = &"bards_lute"
## "The class, as data": each field and its value.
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
	"looks_like": &"cleric",
}
## "Three paths of five": each path's name, its summary and its five nodes.
const BARD_PATHS: Array = [
	[
		"Valor",
		"songs of haste and might for the whole party",
		[&"marching_song", &"rousing_anthem", &"drumbeat", &"overture", &"crescendo"],
	],
	[
		"Lullaby",
		"lulls, slows and weakens every foe",
		[&"lullaby", &"dirge", &"discord", &"slumber", &"requiem"],
	],
	[
		"Ballad",
		"mends, shields and sings the fallen back up",
		[&"soothing_song", &"warding_verse", &"refrain", &"stand_fast", &"song_of_return"],
	],
]
const BARD_COLOURS: Array[StringName] = [&"orange", &"blue", &"pink"]
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")
const CLERIC_SHEET: String = CharacterSprite.HEROES_DIR + "/cleric.png"
## The Mage's id, and the id the recruited Bard is given (one past the four).
const MAGE_ID: int = 3
const BARD_ID: int = 5
const SETTLE_FRAMES: int = 40
## The ally beside the Bard in a built battle, and the dummies' first id.
const ALLY: int = 2
const FOE: int = 10

const HIT := SimEvent.Kind.HIT

# --- Helpers -------------------------------------------------------------------


## A ranged hero (10 damage, 100 health, healing power 10) holding the real abilities [param ids].
func _bard_holding(ids: Array[StringName], overrides: Dictionary = {}) -> Combatant:
	var values: Dictionary = {"heal_power": 10}
	values.merge(overrides, true)
	var hero: Combatant = _kit._hero(1, values, HeroClassDef.Role.RANGED)
	var abilities: Array[AbilityDef] = []
	for id: StringName in ids:
		abilities.append(Content.ability(id))
	return _kit._give(hero, abilities)


## A battle of [param bard] and an ally (melee, standing still) against dummies (1000 health
## each, standing still) at [param places], with ids [constant FOE] on; [param overrides] go on
## every dummy.
func _with_ally(bard: Combatant, places: Array, overrides: Dictionary = {}) -> Battle:
	var ally: Combatant = _kit._hero(ALLY, {"move_speed": 0.0})
	var monsters: Array = []
	for i: int in places.size():
		monsters.append(_kit._dummy(FOE + i, overrides))
	var battle: Battle = _kit._battle([bard, ally], monsters, 16.0)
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


## The STATUS_BEGAN events [param id] put [param status] on, in [param events].
func _began_by(
	events: Array[SimEvent], id: StringName, status: AbilityEffect.Status
) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.STATUS_BEGAN):
		if e.ability_id == id and e.status == status:
			found.append(e)
	return found


## Checks that the first use of [param id] in [param events] put [param status] on exactly
## [param ids], each for [param seconds].
func _check_given(
	events: Array[SimEvent],
	id: StringName,
	status: AbilityEffect.Status,
	ids: Array[int],
	seconds: float
) -> void:
	var landing: Array[SimEvent] = _began_by(_at_use(events, id), id, status)
	var on: Array[int] = []
	for e: SimEvent in landing:
		on.append(e.target_id)
		assert_eq(
			e.amount,
			ticks_in(seconds),
			"%s: %s for %s s" % [id, AbilityEffect.Status.keys()[status], seconds]
		)
	assert_eq(_ascending(on), ids, "%s: %s on whom" % [id, AbilityEffect.Status.keys()[status]])


## How strong [param status] is on fighter [param id] of [param battle] now, or 0.
static func _strength(battle: Battle, id: int, status: AbilityEffect.Status) -> float:
	var on: Combatant = battle.combatant(id)
	var found: CombatStatus = on.status(status) if on != null else null
	return found.amount if found != null else 0.0


static func _ascending(list: Array[int]) -> Array[int]:
	var copy: Array[int] = list.duplicate()
	copy.sort()
	return copy


# --- R1 ------------------------------------------------------------------------


func test_r1_the_class_as_data() -> void:
	var def: HeroClassDef = Content.hero_class(BARD)
	assert_not_null(def, "data/heroes/bard.tres")
	if def == null:
		return
	for field: String in FIELDS:
		var got: Variant = def.get(field)
		var value: Variant = FIELDS[field]
		assert_eq(var_to_str(got), var_to_str(value), "the Bard's %s" % field)
	assert_eq(def.microskills, [&"runereader"] as Array[StringName], "it learns Runereader")
	assert_eq(def.microskill_levels, [4] as Array[int], "at level 4")
	assert_eq(def.look(), &"cleric", "drawn as the Cleric")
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


func test_r2_three_paths_of_five() -> void:
	var tree: TalentTreeDef = _tree(BARD)
	assert_not_null(tree, "data/talents/bard.tres")
	if tree == null:
		return
	assert_eq(tree.validate(), PackedStringArray(), "the tree validates")
	assert_eq(tree.paths.size(), TalentTreeDef.PATH_COUNT, "three paths")
	for index: int in mini(tree.paths.size(), BARD_PATHS.size()):
		var each: SkillPathDef = tree.path(index)
		var wanted: Array = BARD_PATHS[index]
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
		assert_eq(PathColours.of(BARD, index), BARD_COLOURS[index], "%s's colour" % path_name)
		_check_not_a_state(PathColours.of(BARD, index))
	var knight: TalentTreeDef = _tree(&"knight")
	assert_eq(tree.rank_xp, knight.rank_xp, "the Knight's rank XP")
	assert_eq(tree.tier_ranks, knight.tier_ranks, "the Knight's tier ranks")
	assert_eq(tree.uses_counted, knight.uses_counted, "the Knight's uses counted")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_abilities_do_what_they_say() -> void:
	for path: Array in BARD_PATHS:
		for id: StringName in path[2]:
			var ability: AbilityDef = Content.ability(id)
			assert_not_null(ability, "%s is under data/abilities" % id)
			if ability == null:
				return
			assert_eq(ability.validate(), PackedStringArray(), "%s validates" % id)
			assert_true(ability.description.ends_with("."), "%s: one plain line" % id)
			if ability.is_action():
				assert_true(ability.ready_at_start, "%s is ready as a fight starts" % id)
	_check_valor()
	_check_drumbeat()
	_check_summon_sung_to()
	_check_lullaby_path()
	_check_discord()
	_check_requiem()
	_check_ballad()
	_check_stand_fast()
	_check_song_of_return()


func _check_valor() -> void:
	# Marching Song: every ally 15% faster for 6 s.
	var battle: Battle = _with_ally(_bard_holding([&"marching_song"]), [5.0])
	var events: Array[SimEvent] = _run_to_use(battle, &"marching_song")
	assert_almost_eq(
		_strength(battle, ALLY, AbilityEffect.Status.HASTED), 0.85, 0.001, "Marching Song: 0.85"
	)
	events.append_array(_kit._run(battle, 10))
	_check_given(events, &"marching_song", AbilityEffect.Status.HASTED, [1, ALLY], 6.0)

	# Rousing Anthem: every ally 20% more damage for 6 s.
	battle = _with_ally(_bard_holding([&"rousing_anthem"]), [5.0])
	events = _run_to_use(battle, &"rousing_anthem")
	assert_almost_eq(
		_strength(battle, ALLY, AbilityEffect.Status.MIGHTY), 1.2, 0.001, "Rousing Anthem: 1.2"
	)
	events.append_array(_kit._run(battle, 10))
	_check_given(events, &"rousing_anthem", AbilityEffect.Status.MIGHTY, [1, ALLY], 6.0)

	# Overture: every enemy marked as the fight starts, for 10 s.
	battle = _with_ally(_bard_holding([&"overture"]), [3.0, 9.0, 14.0])
	events = _kit._run(battle, 40)
	var used: Array[SimEvent] = _kit._used(events, &"overture")
	assert_eq(used.size(), 1, "Overture: once")
	assert_lte(used[0].tick if not used.is_empty() else 99, 1, "as the fight starts")
	assert_almost_eq(
		_strength(battle, FOE + 2, AbilityEffect.Status.MARKED), 1.2, 0.001, "20% more taken"
	)
	_check_given(events, &"overture", AbilityEffect.Status.MARKED, [FOE, FOE + 1, FOE + 2], 10.0)
	assert_eq(_given(events, AbilityEffect.Status.HASTED), [] as Array[int], "and hastes nobody")

	# Crescendo: every ally 50% more damage and 30% faster for 8 s.
	battle = _with_ally(_bard_holding([&"crescendo"]), [5.0])
	events = _run_to_use(battle, &"crescendo")
	assert_almost_eq(
		_strength(battle, ALLY, AbilityEffect.Status.MIGHTY), 1.5, 0.001, "Crescendo: 1.5"
	)
	assert_almost_eq(_strength(battle, ALLY, AbilityEffect.Status.HASTED), 0.7, 0.001, "and 0.7")
	events.append_array(_kit._run(battle, 10))
	_check_given(events, &"crescendo", AbilityEffect.Status.MIGHTY, [1, ALLY], 8.0)
	_check_given(events, &"crescendo", AbilityEffect.Status.HASTED, [1, ALLY], 8.0)

	# A song waits for an enemy within 9 tiles: at 9.5, standing still, it is never sung.
	battle = _with_ally(_bard_holding([&"marching_song"], {"move_speed": 0.0}), [9.5])
	events = _kit._run(battle, 60)
	assert_true(_kit._used(events, &"marching_song").is_empty(), "no enemy within 9: no song")


## Drumbeat on the fourth strike and not the third; every ally hasted for 3 s.
func _check_drumbeat() -> void:
	var bard: Combatant = _bard_holding([&"drumbeat"], {"attack_range": 6.0})
	var battle: Battle = _with_ally(bard, [4.0])
	var events: Array[SimEvent] = _kit._run(battle, 160)
	var strikes: Array[SimEvent] = _kit._of(events, HIT, 1)
	var beats: Array[SimEvent] = _kit._used(events, &"drumbeat")
	assert_gte(strikes.size(), 8, "the Bard strikes: %d" % strikes.size())
	assert_gte(beats.size(), 2, "Drumbeat fires: %d" % beats.size())
	if strikes.size() < 8 or beats.size() < 2:
		return
	assert_ne(beats[0].tick, strikes[2].tick, "not on the third strike")
	assert_eq(beats[0].tick, strikes[3].tick, "on the fourth")
	assert_eq(beats[1].tick, strikes[7].tick, "and the eighth")
	_check_given(events, &"drumbeat", AbilityEffect.Status.HASTED, [1, ALLY], 3.0)


## ALLIES reaches a summon standing: a Ranger's mice are sung to.
func _check_summon_sung_to() -> void:
	var ranger: Combatant = _kit._hero(ALLY, {"attack_range": 20.0}, HeroClassDef.Role.RANGED)
	_kit._give(ranger, [Content.ability(&"field_mice")])
	var battle: Battle = _kit._battle(
		[_bard_holding([&"marching_song"]), ranger], [_kit._dummy(FOE)], 16.0
	)
	battle.monsters[0].x = 5.0
	var events: Array[SimEvent] = _kit._run(battle, 300)
	var sung: Array[int] = []
	for e: SimEvent in _began_by(events, &"marching_song", AbilityEffect.Status.HASTED):
		if e.target_id >= Battle.FIRST_SUMMON_ID:
			sung.append(e.target_id)
	assert_false(sung.is_empty(), "Marching Song hastes the Ranger's mice")


func _check_lullaby_path() -> void:
	# Lullaby: the nearest, anywhere, stunned 2 s.
	var bard: Combatant = _bard_holding([&"lullaby"], {"move_speed": 0.0})
	var battle: Battle = _with_ally(bard, [12.0, 14.0])
	var events: Array[SimEvent] = _kit._run(battle, 40)
	assert_false(_kit._used(events, &"lullaby").is_empty(), "Lullaby: sung across the room")
	_check_given(events, &"lullaby", AbilityEffect.Status.STUNNED, [FOE], 2.0)

	# Dirge: every enemy 25% less damage for 6 s.
	battle = _with_ally(_bard_holding([&"dirge"]), [3.0, 8.0])
	events = _run_to_use(battle, &"dirge")
	assert_almost_eq(
		_strength(battle, FOE + 1, AbilityEffect.Status.WEAKENED), 0.75, 0.001, "Dirge: 0.75"
	)
	events.append_array(_kit._run(battle, 10))
	_check_given(events, &"dirge", AbilityEffect.Status.WEAKENED, [FOE, FOE + 1], 6.0)

	# Slumber: every enemy stunned for 2 s.
	battle = _with_ally(_bard_holding([&"slumber"]), [3.0, 8.0, 14.0])
	events = _run_to_use(battle, &"slumber")
	events.append_array(_kit._run(battle, 10))
	_check_given(events, &"slumber", AbilityEffect.Status.STUNNED, [FOE, FOE + 1, FOE + 2], 2.0)


## Discord slows on about 30% of hits over a long fight, for 3 s by 40%.
func _check_discord() -> void:
	var bard: Combatant = _bard_holding([&"discord"], {"attack_range": 6.0})
	var battle: Battle = _with_ally(bard, [4.0], {"max_health": 100000})
	var events: Array[SimEvent] = _kit._run(battle, 3000)
	var hits: int = _kit._of(events, HIT, 1).size()
	var sour: int = _kit._used(events, &"discord").size()
	var share: float = sour / maxf(hits, 1.0)
	assert_gte(hits, 200, "a long fight: %d hits" % hits)
	assert_between(share, 0.22, 0.38, "Discord on about 30%%: %d of %d" % [sour, hits])
	var slowed: Array[SimEvent] = _began_by(events, &"discord", AbilityEffect.Status.SLOWED)
	assert_eq(slowed.size(), sour, "each sour note slows")
	if not slowed.is_empty():
		assert_eq(slowed[0].target_id, FOE, "the one struck")
		assert_eq(slowed[0].amount, ticks_in(3.0), "for 3 s")
	battle = _with_ally(_bard_holding([&"discord"], {"attack_range": 6.0}), [4.0])
	events = []
	for i: int in 400:
		events.append_array(_kit._run(battle, 1))
		if not _kit._used(events, &"discord").is_empty():
			break
	assert_almost_eq(_strength(battle, FOE, AbilityEffect.Status.SLOWED), 1.4, 0.001, "40% slower")


## Requiem's three statuses land on the weakest enemy only, each for 6 s.
func _check_requiem() -> void:
	var battle: Battle = _with_ally(_bard_holding([&"requiem"]), [4.0, 5.0, 12.0])
	battle.monsters[1].health = 300
	var events: Array[SimEvent] = _run_to_use(battle, &"requiem")
	assert_almost_eq(
		_strength(battle, FOE + 1, AbilityEffect.Status.MARKED), 1.4, 0.001, "Requiem: marked 1.4"
	)
	assert_almost_eq(
		_strength(battle, FOE + 1, AbilityEffect.Status.WEAKENED), 0.6, 0.001, "weakened 0.6"
	)
	assert_almost_eq(
		_strength(battle, FOE + 1, AbilityEffect.Status.SLOWED), 1.4, 0.001, "slowed 1.4"
	)
	events.append_array(_kit._run(battle, 10))
	for status: AbilityEffect.Status in [
		AbilityEffect.Status.MARKED, AbilityEffect.Status.WEAKENED, AbilityEffect.Status.SLOWED
	]:
		_check_given(events, &"requiem", status, [FOE + 1], 6.0)


func _check_ballad() -> void:
	# Soothing Song: every ally mends 0.4 of the healing power a second, for 6 s.
	var battle: Battle = _with_ally(_bard_holding([&"soothing_song"]), [5.0])
	var events: Array[SimEvent] = _run_to_use(battle, &"soothing_song")
	assert_almost_eq(
		_strength(battle, ALLY, AbilityEffect.Status.MENDING),
		4.0,
		0.001,
		"Soothing Song: 4 a second"
	)
	events.append_array(_kit._run(battle, 10))
	_check_given(events, &"soothing_song", AbilityEffect.Status.MENDING, [1, ALLY], 6.0)

	# Warding Verse: every ally shielded by 8% of its health for 6 s.
	battle = _with_ally(_bard_holding([&"warding_verse"]), [5.0])
	events = _run_to_use(battle, &"warding_verse")
	assert_almost_eq(
		_strength(battle, ALLY, AbilityEffect.Status.SHIELDED),
		8.0,
		0.001,
		"Warding Verse: 8 of 100"
	)
	events.append_array(_kit._run(battle, 10))
	_check_given(events, &"warding_verse", AbilityEffect.Status.SHIELDED, [1, ALLY], 6.0)

	# Refrain: on the third strike and not the second, every ally healed by 5.
	var bard: Combatant = _bard_holding([&"refrain"], {"attack_range": 6.0})
	battle = _with_ally(bard, [4.0])
	battle.heroes[1].health = 50
	events = _kit._run(battle, 100)
	var strikes: Array[SimEvent] = _kit._of(events, HIT, 1)
	var notes: Array[SimEvent] = _kit._used(events, &"refrain")
	assert_gte(strikes.size(), 6, "the Bard strikes: %d" % strikes.size())
	assert_gte(notes.size(), 2, "Refrain fires: %d" % notes.size())
	if strikes.size() < 6 or notes.size() < 2:
		return
	assert_ne(notes[0].tick, strikes[1].tick, "not on the second strike")
	assert_eq(notes[0].tick, strikes[2].tick, "on the third")
	assert_eq(notes[1].tick, strikes[5].tick, "and the sixth")
	var healed: Array[SimEvent] = _kit._of(_at_use(events, &"refrain"), SimEvent.Kind.HEALED, 1)
	assert_eq(_ascending(_kit._targets(healed)), [1, ALLY], "Refrain heals every ally")
	for e: SimEvent in healed:
		if e.target_id == ALLY:
			assert_eq(e.amount, 5, "by half the healing power")


## Stand Fast waits for another ally below 50%; then heals and shields every ally.
func _check_stand_fast() -> void:
	for row: Array in [[100, 30, false], [60, 100, false], [40, 100, true]]:
		var battle: Battle = _with_ally(_bard_holding([&"stand_fast"]), [5.0])
		battle.heroes[1].health = row[0]
		battle.heroes[0].health = row[1]
		var events: Array[SimEvent] = _kit._run(battle, 60)
		var used: bool = not _kit._used(events, &"stand_fast").is_empty()
		var what: String = "Stand Fast with the ally at %d and itself at %d" % [row[0], row[1]]
		var wanted: bool = row[2]
		assert_eq(used, wanted, what)
		if not used:
			continue
		var landing: Array[SimEvent] = _at_use(events, &"stand_fast")
		var healed: Array[SimEvent] = _kit._of(landing, SimEvent.Kind.HEALED, 1)
		assert_eq(_ascending(_kit._targets(healed)), [1, ALLY], "heals every ally")
		for e: SimEvent in healed:
			if e.target_id == ALLY:
				assert_eq(e.amount, 15, "by 15% of its health")
		_check_given(events, &"stand_fast", AbilityEffect.Status.SHIELDED, [1, ALLY], 6.0)


## Song of Return stands the first ally to fall back up with 40% health, once a fight, and
## every ally is mighty for 8 s.
func _check_song_of_return() -> void:
	var bard: Combatant = _bard_holding(
		[&"song_of_return"], {"attack_range": 20.0, "move_speed": 0.0}
	)
	var ally: Combatant = _kit._hero(ALLY, {"max_health": 50})
	var killer: Combatant = _kit._shooter(FOE, {"damage": 60, "attack_range": 1.0})
	var battle: Battle = _kit._battle([bard, ally], [killer], 16.0)
	battle.monsters[0].x = 4.0
	var events: Array[SimEvent] = _kit._run(battle, 300)
	var died: Array[int] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.DIED):
		died.append(e.source_id)
	assert_gte(died.count(ALLY), 2, "the ally falls, is sung up and falls again: %s" % [died])
	var revived: Array[SimEvent] = _kit._of(events, SimEvent.Kind.REVIVED)
	assert_eq(revived.size(), 1, "Song of Return: once a fight, not for the second fall")
	if revived.is_empty():
		return
	assert_eq(revived[0].target_id, ALLY, "the fallen ally")
	assert_eq(revived[0].amount, 20, "with 40% health")
	assert_eq(_kit._used(events, &"song_of_return").size(), 1, "sung once")
	_check_given(events, &"song_of_return", AbilityEffect.Status.MIGHTY, [1, ALLY], 8.0)


# --- R4 ------------------------------------------------------------------------


func test_r4_pictures() -> void:
	var sheet_path: String = "res://assets/sprites/ui/pictures_bard.png"
	assert_has(UiIcon.SHEETS, sheet_path, "its own sheet")
	var after: int = UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_ranger.png") + 1
	assert_eq(UiIcon.SHEETS.find(sheet_path), after, "after the Ranger's")
	var t063: T063 = T063.new()
	var bard: Array[StringName] = _every_node(BARD)
	var ids: Array[StringName] = bard.duplicate()
	ids.append(LUTE)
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
	for i: int in bard.size():
		for j: int in range(i + 1, bard.size()):
			var a: Image = UiIcon.picture(bard[i]).get_image()
			var b: Image = UiIcon.picture(bard[j]).get_image()
			var apart: int = t063._differing(a, b)
			assert_gte(apart, T063.GLANCE_PIXELS, "%s and %s differ plainly" % [bard[i], bard[j]])
	t063.free()
	var def: HeroClassDef = Content.hero_class(BARD)
	var lute: StringName = def.artifact_picture if def != null else &""
	assert_eq(lute, LUTE, "the Lute's picture is its own")


# --- R5 ------------------------------------------------------------------------


func test_r5_each_path_is_worth_having() -> void:
	_check_paths_win(BARD, BARD)


# --- R7 ------------------------------------------------------------------------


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


func test_r7_on_screen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _bard_down()
	var sim: Simulation = main.simulation
	var bard: Hero = sim.party.hero(BARD_ID)
	assert_not_null(bard, "the Bard is recruited")
	if bard == null:
		return
	assert_eq(bard.class_id, BARD, "a Bard")
	assert_eq(sim.party.heroes[MAGE_PLACE], bard, "in the Mage's place")
	# Drawn as the Cleric, under its own name.
	var sprite: CharacterSprite = main.world.character(BARD_ID)
	assert_not_null(sprite, "a sprite")
	if sprite != null:
		assert_eq(sprite._sheet, PixelSheet.load_sheet(CLERIC_SHEET), "the Cleric's sheet")
	var frame: HeroFrameView = _frame_of(main, bard)
	assert_eq(frame.icon.texture, main.hud.icon(&"cleric"), "the Cleric's picture on its frame")
	assert_eq(frame.name_label.text, "Bard", "under its own name")
	var shown: HeroWindow = _open(main, bard, HeroWindow.Page.STATS)
	assert_eq(shown.portrait.texture, main.hud.icon(&"cleric"), "and in its window")
	assert_eq(shown.title, "Bard", "its window's title")
	# The tally: its bar pink over plum, its picture the Cleric's.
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
		assert_eq(tally.portraits[line].texture, main.hud.icon(&"cleric"), "the Cleric's picture")
	_check_showcase_songs()
	_check_bard_specimen()


## The showcase's Bard moment: the Bard holds Valor in the Mage's place, and its songs' haste and
## might are seen on the heroes.
func _check_showcase_songs() -> void:
	var moment_class: StringName = Showcase.CLASS_MOMENTS.get(&"bard_actions", &"")
	assert_eq(moment_class, BARD, "the Bard's moment")
	var path_index: int = Showcase.CLASS_PATHS.get(BARD, -1)
	assert_eq(path_index, 0, "on Valor")
	var scene: PackedScene = load(SHOWCASE_SCENE)
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(&"bard_actions")
	assert_eq(showcase.moment(), &"bard_actions", "the moment begins")
	var bard: Hero = showcase.main.simulation.party.heroes[MAGE_PLACE]
	assert_eq(bard.class_id, BARD, "the Bard stands in for the Mage")
	assert_eq(bard.talents(), _tree(BARD).path(0).nodes, "holding Valor")
	var marks: StatusMarks = showcase.main.effects.ability_effects.marks
	var on_heroes: Dictionary[int, bool] = {}
	var sung: Dictionary[StringName, bool] = {}
	var heard: Callable = func(event: SimEvent) -> void:
		if event.kind == SimEvent.Kind.ABILITY_USED and event.source_id == bard.id:
			sung[event.ability_id] = true
	showcase.main.world.sim_event.connect(heard)
	var start: float = showcase.elapsed
	while (
		showcase.moment() == &"bard_actions" and showcase.elapsed - start < Showcase.GIVE_UP_SECONDS
	):
		showcase.advance(1.0 / 30.0)
		for hero: Hero in showcase.main.simulation.party.heroes:
			for kind: int in marks.shown(hero.id):
				on_heroes[kind] = true
	var seen: bool = showcase.evidence.get(&"bard_actions", false)
	assert_true(seen, "the moment was seen")
	for status: AbilityEffect.Status in [AbilityEffect.Status.HASTED, AbilityEffect.Status.MIGHTY]:
		assert_true(
			on_heroes.has(status), "%s shown on the heroes" % AbilityEffect.Status.keys()[status]
		)
	assert_true(sung.has(&"marching_song"), "the Bard sings: %s" % [sung.keys()])
	# The Ranger's moment follows, and its stand-in takes the Bard's place.
	assert_eq(showcase.moment(), &"ranger_actions", "the Ranger's moment next")
	var after: StringName = showcase.main.simulation.party.heroes[MAGE_PLACE].class_id
	assert_ne(after, BARD, "the Bard stands down")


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
	for id: StringName in _every_node(BARD):
		var shown: Array[UiIcon] = specimen.icons_of(id)
		assert_eq(shown.size(), 4, "%s: four states" % id)
		for icon: UiIcon in shown:
			assert_true(room.encloses(icon.get_global_rect()), "%s: wholly on the sheet" % id)


# --- R10 -----------------------------------------------------------------------


func test_r10_the_wiki() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI)
	assert_true(page.contains("<h3>Bard</h3>"), "the wiki has the Bard among its classes")
	var lute: bool = page.contains("Bard&rsquo;s Lute") or page.contains("Bard's Lute")
	assert_true(lute, "the wiki names the Lute")
	for path: Array in BARD_PATHS:
		var path_name: String = path[0]
		assert_true(
			page.contains("<strong>%s</strong>" % path_name), "the wiki names %s" % path_name
		)
	assert_true(page.contains("500 gold and 25 Clay"), "and its price")
