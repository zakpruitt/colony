extends "res://tests/acceptance/talent_tree_test_base.gd"
## Acceptance tests for specs/117-the-ranger/spec.md, one per requirement. R6 is in
## test_117_every_ability_is_seen.gd; R8 is the recorded-hash tests and R9 the amended suite.

const RANGER: StringName = &"ranger"
## The Whistle's picture, in the artifacts' sheet.
const WHISTLE: StringName = &"rangers_whistle"
## "The class, as data": each field and its value.
const FIELDS: Dictionary = {
	"display_name": "Ranger",
	"role": HeroClassDef.Role.RANGED,
	"max_health": 55,
	"health_per_level": 7,
	"damage": 7,
	"damage_per_level": 2,
	"attack_interval": 1.1,
	"windup": 0.3,
	"attack_range": 6.0,
	"move_speed": 3.0,
	"crit_chance": 0.1,
	"armor": 1,
	"heal_power": 0,
	"artifact_name": "Ranger's Whistle",
	"artifact_picture": WHISTLE,
	"artifact_chance": 0.08,
	"recruit_gold": 300,
	"recruit_resource": &"glowcaps",
	"recruit_resource_count": 40,
	"looks_like": &"",
}
## "Three paths of five": each path's name, its summary and its five nodes.
const RANGER_PATHS: Array = [
	[
		"Beastcaller",
		"fights beside mice, a hedgehog and a hawk",
		[&"field_mice", &"hedgehog", &"pack_howl", &"hawk", &"call_of_the_wild"],
	],
	[
		"Marksman",
		"shoots through armor, marks and finishes foes",
		[&"aimed_shot", &"hunters_mark", &"piercing_arrow", &"called_shot", &"arrow_rain"],
	],
	[
		"Trapper",
		"snares, nets and thorns that hold foes fast",
		[&"snare", &"net_throw", &"thornfield", &"bramble_pit", &"deadfall"],
	],
]
const RANGER_COLOURS: Array[StringName] = [&"tawny", &"crimson", &"pine"]
## The beasts, by the ability that brings each: how many come a use, the most at once, their
## seconds and the ability each fights with (&"" for none).
const BEASTS: Dictionary = {
	&"field_mice": [&"field_mouse", 3, 3, 8.0, &""],
	&"hedgehog": [&"hedgehog", 1, 1, 10.0, &"taunt"],
	&"hawk": [&"hawk", 1, 1, 12.0, &"ambush"],
	&"call_of_the_wild": [&"old_badger", 1, 1, 15.0, &"whirlwind"],
}
## The picture checks of spec 063, run by its own test script.
const T063 = preload("res://tests/acceptance/test_063_pictures_and_the_moment.gd")
const RANGER_SHEET: String = CharacterSprite.HEROES_DIR + "/ranger.png"
const PLACEHOLDER_SHEET: String = CharacterSprite.SUMMONS_DIR + "/placeholder.png"
## The Mage's id, and the id the recruited Ranger is given (one past the four).
const MAGE_ID: int = 3
const RANGER_ID: int = 5
const SETTLE_FRAMES: int = 40
const FRAMES_PER_TICK: int = 6

const HIT := SimEvent.Kind.HIT

# --- Helpers -------------------------------------------------------------------


## A ranged hero (10 damage, 100 health) holding the real abilities [param ids].
func _ranger_holding(ids: Array[StringName], overrides: Dictionary = {}) -> Combatant:
	var hero: Combatant = _kit._hero(1, overrides, HeroClassDef.Role.RANGED)
	var abilities: Array[AbilityDef] = []
	for id: StringName in ids:
		abilities.append(Content.ability(id))
	return _kit._give(hero, abilities)


## A battle of [param hero] against dummies (1000 health each, standing still) at [param places],
## with ids 10 on; [param overrides] go on every dummy.
func _against(hero: Combatant, places: Array, overrides: Dictionary = {}) -> Battle:
	var monsters: Array = []
	for i: int in places.size():
		monsters.append(_kit._dummy(10 + i, overrides))
	var battle: Battle = _kit._battle([hero], monsters, 16.0)
	for i: int in places.size():
		battle.monsters[i].x = places[i]
	return battle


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


static func _ascending(list: Array[int]) -> Array[int]:
	var copy: Array[int] = list.duplicate()
	copy.sort()
	return copy


## The SUMMONED events of [param events] whose summon is a [param beast] in [param battle].
func _summoned(events: Array[SimEvent], battle: Battle, beast: StringName) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.SUMMONED):
		if _beast_of(battle, e.target_id, events) == beast:
			found.append(e)
	return found


## What kind of beast summon [param id] was: its def id while it stands, else read back from the
## summoning ability named on its SUMMONED event's tick.
func _beast_of(battle: Battle, id: int, events: Array[SimEvent]) -> StringName:
	var standing: Combatant = battle.combatant(id)
	if standing != null:
		return standing.def_id
	for e: SimEvent in events:
		if e.kind == SimEvent.Kind.SUMMONED and e.target_id == id:
			for used: SimEvent in events:
				if used.kind == SimEvent.Kind.ABILITY_USED and used.tick == e.tick:
					if BEASTS.has(used.ability_id) and used.source_id == e.source_id:
						var row: Array = BEASTS[used.ability_id]
						return row[0]
	return &""


# --- R1 ------------------------------------------------------------------------


func test_r1_the_class_as_data() -> void:
	var def: HeroClassDef = Content.hero_class(RANGER)
	assert_not_null(def, "data/heroes/ranger.tres")
	if def == null:
		return
	for field: String in FIELDS:
		var got: Variant = def.get(field)
		var value: Variant = FIELDS[field]
		assert_eq(var_to_str(got), var_to_str(value), "the Ranger's %s" % field)
	assert_eq(def.microskills, [&"trapspotter"] as Array[StringName], "it learns Trapspotter")
	assert_eq(def.microskill_levels, [4] as Array[int], "at level 4")
	assert_eq(def.look(), &"ranger", "drawn as itself")
	assert_eq(def.validate(), PackedStringArray(), "it validates")
	assert_false(Party.STARTING_CLASSES.has(RANGER), "not a starting class")
	var party := Party.new()
	var classes: Array[StringName] = []
	for hero: Hero in party.roster():
		classes.append(hero.class_id)
	assert_eq(classes, Party.STARTING_CLASSES, "a new game is the four")
	assert_eq(party.artifacts, [] as Array[StringName], "with no artifact found")
	var broken: HeroClassDef = def.duplicate() as HeroClassDef
	broken.artifact_chance = 0.0
	assert_string_contains("\n".join(broken.validate()), "artifact_chance")
	broken = def.duplicate() as HeroClassDef
	broken.looks_like = &"no_such_class"
	var problems: String = "\n".join(broken.validate())
	assert_string_contains(problems, "looks_like: no_such_class is not a hero class")


# --- R2 ------------------------------------------------------------------------


func test_r2_three_paths_of_five() -> void:
	var tree: TalentTreeDef = _tree(RANGER)
	assert_not_null(tree, "data/talents/ranger.tres")
	if tree == null:
		return
	assert_eq(tree.validate(), PackedStringArray(), "the tree validates")
	assert_eq(tree.paths.size(), TalentTreeDef.PATH_COUNT, "three paths")
	for index: int in mini(tree.paths.size(), RANGER_PATHS.size()):
		var each: SkillPathDef = tree.path(index)
		var wanted: Array = RANGER_PATHS[index]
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
		assert_eq(PathColours.of(RANGER, index), RANGER_COLOURS[index], "%s's colour" % path_name)
		_check_not_a_state(PathColours.of(RANGER, index))
	var knight: TalentTreeDef = _tree(&"knight")
	assert_eq(tree.rank_xp, knight.rank_xp, "the Knight's rank XP")
	assert_eq(tree.tier_ranks, knight.tier_ranks, "the Knight's tier ranks")
	assert_eq(tree.uses_counted, knight.uses_counted, "the Knight's uses counted")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_abilities_do_what_they_say() -> void:
	for path: Array in RANGER_PATHS:
		for id: StringName in path[2]:
			var ability: AbilityDef = Content.ability(id)
			assert_not_null(ability, "%s is under data/abilities" % id)
			if ability == null:
				return
			assert_eq(ability.validate(), PackedStringArray(), "%s validates" % id)
			assert_true(ability.description.ends_with("."), "%s: one plain line" % id)
			if ability.is_action():
				assert_true(ability.ready_at_start, "%s is ready as a fight starts" % id)
	_check_field_mice()
	_check_hedgehog()
	_check_hawk()
	_check_call_of_the_wild()
	_check_pack_howl()
	_check_marksman()
	_check_trapper()


## Three mice a use, at most three: a second use replaces the oldest three.
func _check_field_mice() -> void:
	var quick: AbilityDef = Content.ability(&"field_mice").duplicate() as AbilityDef
	quick.cooldown = 1.0  # round again while the first three still stand
	var archer: Combatant = _kit._hero(1, {"attack_range": 20.0}, HeroClassDef.Role.RANGED)
	var hero: Combatant = _kit._give(archer, [quick])
	var battle: Battle = _against(hero, [5.0])
	var events: Array[SimEvent] = _kit._run(battle, 80)
	var came: Array[SimEvent] = _summoned(events, battle, &"field_mouse")
	assert_gte(came.size(), 6, "Field Mice: two uses, three mice each: %d" % came.size())
	if came.size() < 6:
		return
	assert_eq(came[0].tick, came[2].tick, "three come at once")
	assert_eq(came[0].amount, ticks_in(8.0), "each for 8 s")
	var first: Array[int] = [came[0].target_id, came[1].target_id, came[2].target_id]
	var replaced: Array[int] = []
	for e: SimEvent in _kit._of(events, SimEvent.Kind.SUMMON_ENDED):
		if e.amount == BattleSummons.Ended.REPLACED:
			replaced.append(e.source_id)
	assert_eq(
		_ascending(replaced.slice(0, 3)), _ascending(first), "the second use replaces the oldest"
	)
	var mice: int = 0
	for summon: Combatant in battle.summons:
		if summon.def_id == &"field_mouse":
			mice += 1
	assert_eq(mice, 3, "never more than three")
	# The mice nip at the nearest enemy.
	var nips: int = 0
	for e: SimEvent in _kit._of(events, HIT):
		if e.source_id >= Battle.FIRST_SUMMON_ID and e.target_id == 10:
			nips += 1
	assert_gt(nips, 0, "the mice strike")


## The hedgehog taunts with two enemies standing, and not with one.
func _check_hedgehog() -> void:
	var battle: Battle = _against(_ranger_holding([&"hedgehog"]), [4.0, 5.0])
	var events: Array[SimEvent] = _kit._run(battle, 60)
	var came: Array[SimEvent] = _summoned(events, battle, &"hedgehog")
	assert_eq(came.size(), 1, "Hedgehog: one comes")
	if came.is_empty():
		return
	assert_eq(came[0].amount, ticks_in(10.0), "for 10 s")
	var hog: int = came[0].target_id
	assert_false(_kit._used(events, &"taunt").is_empty(), "it taunts")
	assert_has(_given(events, AbilityEffect.Status.TAUNTING), hog, "the hedgehog is taunting")
	battle = _against(_ranger_holding([&"hedgehog"]), [5.0])
	events = _kit._run(battle, 60)
	assert_eq(_summoned(events, battle, &"hedgehog").size(), 1, "one comes against one enemy")
	assert_true(_kit._used(events, &"taunt").is_empty(), "and does not taunt it alone")


## The hawk stuns the nearest enemy as it arrives.
func _check_hawk() -> void:
	var battle: Battle = _against(_ranger_holding([&"hawk"]), [3.0, 9.0])
	var events: Array[SimEvent] = _kit._run(battle, 40)
	var came: Array[SimEvent] = _summoned(events, battle, &"hawk")
	assert_eq(came.size(), 1, "Hawk: one comes")
	if came.is_empty():
		return
	assert_eq(came[0].amount, ticks_in(12.0), "for 12 s")
	var ambush: Array[SimEvent] = _kit._used(events, &"ambush")
	assert_eq(ambush.size(), 1, "it ambushes once")
	if ambush.is_empty():
		return
	assert_eq(ambush[0].source_id, came[0].target_id, "the hawk's own Ambush")
	assert_eq(ambush[0].tick, came[0].tick, "as it arrives")
	assert_eq(
		_given(_at_use(events, &"ambush"), AbilityEffect.Status.STUNNED),
		[10],
		"the nearest is stunned"
	)


## The badger comes, the might reaches it, and it spins.
func _check_call_of_the_wild() -> void:
	var battle: Battle = _against(_ranger_holding([&"call_of_the_wild"]), [5.0, 6.0])
	var events: Array[SimEvent] = _kit._run(battle, 120)
	var came: Array[SimEvent] = _summoned(events, battle, &"old_badger")
	assert_eq(came.size(), 1, "Call of the Wild: a badger comes")
	if came.is_empty():
		return
	assert_eq(came[0].amount, ticks_in(15.0), "for 15 s")
	var badger: int = came[0].target_id
	var mighty: Array[int] = _given(
		_at_use(events, &"call_of_the_wild"), AbilityEffect.Status.MIGHTY
	)
	assert_eq(_ascending(mighty), [1, badger], "the might on the Ranger and its badger")
	assert_eq(_lasted(events, AbilityEffect.Status.MIGHTY, 1), ticks_in(8.0), "for 8 s")
	var spins: Array[SimEvent] = _kit._used(events, &"whirlwind")
	assert_false(spins.is_empty(), "the badger spins")
	if not spins.is_empty():
		assert_eq(spins[0].source_id, badger, "its own Whirlwind")


## On a kill every ally and beast is mighty: the near dummy falls to the Ranger's first arrow,
## after two bites of its mice (the ally stands back, out of reach).
func _check_pack_howl() -> void:
	var ally: Combatant = _kit._hero(2, {"move_speed": 0.0})
	var hero: Combatant = _ranger_holding([&"field_mice", &"pack_howl"], {"attack_range": 20.0})
	var monsters: Array = [_kit._dummy(10, {"max_health": 27}), _kit._dummy(11)]
	var battle: Battle = _kit._battle([hero, ally], monsters, 16.0)
	battle.monsters[0].x = 3.0
	battle.monsters[1].x = 8.0
	var events: Array[SimEvent] = _kit._run(battle, 120)
	var mice: Array[int] = []
	for e: SimEvent in _summoned(events, battle, &"field_mouse"):
		mice.append(e.target_id)
	assert_eq(mice.size(), 3, "three mice stand")
	var howl: Array[SimEvent] = _at_use(events, &"pack_howl")
	assert_false(howl.is_empty(), "Pack Howl answers a kill")
	var mighty: Array[int] = [1, 2]
	mighty.append_array(mice)
	assert_eq(
		_ascending(_given(howl, AbilityEffect.Status.MIGHTY)),
		_ascending(mighty),
		"every ally and beast is mighty"
	)
	assert_eq(_lasted(events, AbilityEffect.Status.MIGHTY, 2), ticks_in(5.0), "for 5 s")


func _check_marksman() -> void:
	# Aimed Shot: 2.5x on the nearest, through its armor.
	var battle: Battle = _against(_ranger_holding([&"aimed_shot"]), [5.0, 9.0], {"armor": 6})
	var landing: Array[SimEvent] = _at_use(_kit._run(battle, 60), &"aimed_shot")
	assert_eq(_kit._targets(_kit._of(landing, HIT, 1)), [10], "Aimed Shot: the nearest")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [25], "2.5x, armor or not")

	# Hunter's Mark: the nearest is marked as the fight starts, for 12 s.
	battle = _against(_ranger_holding([&"hunters_mark"]), [3.0, 9.0])
	var events: Array[SimEvent] = _kit._run(battle, 160)
	landing = _at_use(events, &"hunters_mark")
	assert_eq(_given(landing, AbilityEffect.Status.MARKED), [10], "Hunter's Mark: the nearest")
	assert_lte(landing[0].tick if not landing.is_empty() else 99, 1, "as the fight starts")
	assert_eq(_lasted(events, AbilityEffect.Status.MARKED, 10), ticks_in(12.0), "for 12 s")

	# Piercing Arrow: some hits pierce, 0.8x through armor to the target and the one beside it.
	var archer: Combatant = _ranger_holding([&"piercing_arrow"], {"attack_range": 20.0})
	battle = _against(archer, [4.0, 4.0 + 1.45, 4.0 + 1.55], {"armor": 6})
	events = _kit._run(battle, 300)
	var pierced: Array[SimEvent] = _kit._used(events, &"piercing_arrow")
	var strikes: int = _kit._of(events, HIT, 1).size() - 2 * pierced.size()
	assert_gt(pierced.size(), 0, "Piercing Arrow fires")
	assert_lt(
		pierced.size(), strikes, "on some hits, not all: %d of %d" % [pierced.size(), strikes]
	)
	landing = _at_use(events, &"piercing_arrow")
	assert_eq(
		_ascending(_kit._targets(_kit._of(landing, HIT, 1))),
		[10, 11],
		"and the one 1.45 tiles off, not 1.55"
	)
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [8, 8], "for 0.8x, armor or not")

	# Called Shot: the weakest, 2.5x; 5x below 35% health.
	for row: Array in [[300, 50], [500, 25]]:
		battle = _against(_ranger_holding([&"called_shot"]), [4.0, 5.0])
		battle.monsters[1].health = row[0]
		landing = _at_use(_kit._run(battle, 60), &"called_shot")
		var what: String = "Called Shot at %d of 1000" % row[0]
		assert_eq(_kit._targets(_kit._of(landing, HIT, 1)), [11], "%s: the weakest" % what)
		assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [row[1]], what)

	# Arrow Rain: every enemy, 2x through armor.
	battle = _against(_ranger_holding([&"arrow_rain"]), [3.0, 8.0, 14.0], {"armor": 6})
	landing = _at_use(_kit._run(battle, 40), &"arrow_rain")
	assert_eq(_kit._targets(_kit._of(landing, HIT, 1)), [10, 11, 12], "Arrow Rain: every enemy")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [20, 20, 20], "2x, armor or not")
	assert_eq(_given(landing, AbilityEffect.Status.MARKED), [] as Array[int], "and marks none")


func _check_trapper() -> void:
	# Snare: 0.8x and a stun of 1.5 s on the nearest.
	var battle: Battle = _against(_ranger_holding([&"snare"]), [3.0, 9.0])
	var events: Array[SimEvent] = _kit._run(battle, 60)
	var landing: Array[SimEvent] = _at_use(events, &"snare")
	assert_eq(_kit._targets(_kit._of(landing, HIT, 1)), [10], "Snare: the nearest")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [8], "for 0.8x")
	assert_eq(_given(landing, AbilityEffect.Status.STUNNED), [10], "held fast")
	assert_eq(_lasted(events, AbilityEffect.Status.STUNNED, 10), ticks_in(1.5), "for 1.5 s")

	# Net Throw: the furthest and the one beside it slowed for 5 s; not the near one.
	battle = _against(_ranger_holding([&"net_throw"]), [3.0, 11.0 - 1.55, 11.0 - 1.45, 11.0])
	events = []
	for i: int in 80:
		events.append_array(_kit._run(battle, 1))
		if not _given(events, AbilityEffect.Status.SLOWED).is_empty():
			break
	var net: CombatStatus = battle.monsters[3].status(AbilityEffect.Status.SLOWED)
	assert_almost_eq(net.amount if net != null else 0.0, 1.6, 0.001, "slowed by 1.6")
	events.append_array(_kit._run(battle, 80))
	landing = _at_use(events, &"net_throw")
	assert_eq(
		_ascending(_given(landing, AbilityEffect.Status.SLOWED)),
		[12, 13],
		"Net Throw: the furthest and the one 1.45 tiles off, not 1.55"
	)
	assert_eq(_lasted(events, AbilityEffect.Status.SLOWED, 13), ticks_in(5.0), "for 5 s")

	# Thornfield: every enemy bleeds as the fight starts, for 6 s.
	battle = _against(_ranger_holding([&"thornfield"]), [3.0, 9.0, 14.0])
	events = _kit._run(battle, 80)
	landing = _at_use(events, &"thornfield")
	assert_eq(
		_ascending(_given(landing, AbilityEffect.Status.BLEEDING)),
		[10, 11, 12],
		"Thornfield: every enemy"
	)
	assert_eq(_lasted(events, AbilityEffect.Status.BLEEDING, 11), ticks_in(6.0), "for 6 s")

	# Bramble Pit: the nearest and the one beside it held 2 s and bleeding 4 s; not 2 tiles off.
	battle = _against(_ranger_holding([&"bramble_pit"]), [3.0, 4.0, 5.0])
	events = _kit._run(battle, 80)
	landing = _at_use(events, &"bramble_pit")
	assert_eq(
		_ascending(_given(landing, AbilityEffect.Status.STUNNED)),
		[10, 11],
		"Bramble Pit: held, not 2 tiles off"
	)
	assert_eq(_ascending(_given(landing, AbilityEffect.Status.BLEEDING)), [10, 11], "and bleeding")
	assert_eq(_lasted(events, AbilityEffect.Status.STUNNED, 11), ticks_in(2.0), "held for 2 s")
	assert_eq(_lasted(events, AbilityEffect.Status.BLEEDING, 11), ticks_in(4.0), "bleeding for 4 s")

	# Deadfall: 3x and a stun within 2 tiles of the nearest: at 2.0 hit, at 2.05 not.
	battle = _against(_ranger_holding([&"deadfall"]), [3.0, 5.0, 5.05])
	events = _kit._run(battle, 80)
	landing = _at_use(events, &"deadfall")
	assert_eq(_ascending(_kit._targets(_kit._of(landing, HIT, 1))), [10, 11], "Deadfall: within 2")
	assert_eq(_kit._amounts(_kit._of(landing, HIT, 1)), [30, 30], "for 3x")
	assert_eq(_ascending(_given(landing, AbilityEffect.Status.STUNNED)), [10, 11], "and stunned")
	assert_eq(_lasted(events, AbilityEffect.Status.STUNNED, 10), ticks_in(2.0), "for 2 s")


# --- R4 ------------------------------------------------------------------------


func test_r4_pictures() -> void:
	assert_has(UiIcon.SHEETS, "res://assets/sprites/ui/pictures_ranger.png", "its own sheet")
	var after: int = UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_cleric.png") + 1
	assert_eq(UiIcon.SHEETS.find("res://assets/sprites/ui/pictures_ranger.png"), after)
	var t063: T063 = T063.new()
	var ranger: Array[StringName] = _every_node(RANGER)
	var ids: Array[StringName] = ranger.duplicate()
	ids.append(WHISTLE)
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
	for i: int in ranger.size():
		for j: int in range(i + 1, ranger.size()):
			var a: Image = UiIcon.picture(ranger[i]).get_image()
			var b: Image = UiIcon.picture(ranger[j]).get_image()
			var apart: int = t063._differing(a, b)
			assert_gte(
				apart, T063.GLANCE_PIXELS, "%s and %s differ plainly" % [ranger[i], ranger[j]]
			)
	t063.free()
	var def: HeroClassDef = Content.hero_class(RANGER)
	var whistle: StringName = def.artifact_picture if def != null else &""
	assert_eq(whistle, WHISTLE, "the Whistle's picture is its own")


# --- R5 ------------------------------------------------------------------------


func test_r5_each_path_is_worth_having() -> void:
	_check_paths_win(RANGER, RANGER)


# --- R7 ------------------------------------------------------------------------


## The main scene with the Ranger recruited and gone down in the Mage's place at camp, the tally
## window open.
func _ranger_down() -> Main:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	main.ui.windows.open_window(TallyWindow.ID)
	sim.party.gold = RICH
	sim.party.set_resource(&"glowcaps", 50)
	ArtifactFinds._find(sim.expedition, RANGER, 1)
	_frame(main)
	sim.roster.recruit(RANGER)
	_frame(main)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_frame(main)
	sim.roster.swap(RANGER_ID, MAGE_ID)
	_frame(main)
	main.hud.advance(STEP)
	return main


## A stall heard while a swapped-out hero still fades ends its fade at once, with no error.
func test_r7_a_stall_after_a_swap() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _ranger_down()
	var sim: Simulation = main.simulation
	var leaving: CharacterSprite = main.world.character(RANGER_ID)
	assert_not_null(sim.party.hero(RANGER_ID), "the Ranger went down")
	sim.roster.swap(MAGE_ID, RANGER_ID)
	_frame(main)
	assert_true(is_instance_valid(leaving), "the Ranger's sprite fades")
	_frame(main, World.STALL_TICKS + 5)
	assert_true(main.world.catching_up(), "a stalled frame")
	assert_false(is_instance_valid(leaving), "its fade ended at once")
	assert_not_null(main.world.character(MAGE_ID), "the Mage is drawn")


func test_r7_on_screen() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _ranger_down()
	var sim: Simulation = main.simulation
	var ranger: Hero = sim.party.hero(RANGER_ID)
	assert_not_null(ranger, "the Ranger is recruited")
	if ranger == null:
		return
	assert_eq(sim.party.heroes[MAGE_PLACE], ranger, "in the Mage's place")
	# Drawn as itself, from its own sheet, under its own name.
	var sprite: CharacterSprite = main.world.character(RANGER_ID)
	assert_not_null(sprite, "a sprite")
	if sprite != null:
		assert_eq(sprite._sheet, PixelSheet.load_sheet(RANGER_SHEET), "its own sheet")
	var frame: HeroFrameView = _frame_of(main, ranger)
	assert_eq(frame.icon.texture, HeroPortrait.of(&"ranger"), "its own picture on its frame")
	assert_eq(frame.name_label.text, "Ranger", "under its own name")
	var shown: HeroWindow = _open(main, ranger, HeroWindow.Page.STATS)
	assert_eq(shown.portrait.texture, HeroPortrait.of(&"ranger"), "and in its window")
	assert_eq(shown.title, "Ranger", "its window's title")
	# The tally: its bar forest over pine, its picture its own.
	var tally: TallyWindow = main.hud.tally
	main.hud.advance(STEP)
	var bar: Array = TallyWindow.CLASS_BARS.get(RANGER, [])
	assert_eq(bar, [&"forest", &"pine"], "its bar's colours")
	var line: int = -1
	var rows: Array[String] = tally.rows()
	for i: int in tally.hero_lines.size():
		if rows[1 + i].begins_with("Ranger "):
			line = i
	assert_gte(line, 0, "the Ranger has a row: %s" % [rows])
	if line >= 0:
		assert_eq(tally.bars[line].fill, &"forest", "its bar in the tally")
		assert_eq(tally.bars[line].shade, &"pine", "over pine")
		assert_eq(tally.portraits[line].texture, HeroPortrait.of(&"ranger"), "its own picture")
	_check_beast_drawn(main)
	_check_ability_lines(main)
	_check_showcase_beasts()
	_check_specimen()


## A beast the Ranger calls is drawn with the placeholder sheet, in the Ranger's colour.
func _check_beast_drawn(main: Main) -> void:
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
	var fighter: Combatant = sim.expedition.battle.combatant(RANGER_ID)
	var mice: AbilityDef = Content.ability(&"field_mice")
	fighter.abilities.append(mice)
	fighter.action_ready_tick[mice.id] = sim.expedition.battle.tick
	var came: SimEvent = null
	for i: int in 200:
		_frame(main, 1)
		for f: int in FRAMES_PER_TICK - 1:
			_frame(main, 0)
		var summoned: Array[SimEvent] = _of_kind(heard, SimEvent.Kind.SUMMONED, RANGER_ID)
		if not summoned.is_empty():
			came = summoned[0]
			break
	assert_not_null(came, "the Ranger whistles up its mice")
	if came == null:
		return
	var mouse: CharacterSprite = main.world.character(came.target_id)
	assert_not_null(mouse, "a mouse is drawn")
	if mouse != null:
		assert_eq(mouse._sheet, PixelSheet.load_sheet(PLACEHOLDER_SHEET), "with the placeholder")
	assert_eq(main.world.summons.colour_of(came.target_id), &"forest", "in the Ranger's colour")


## The Ranger's line opened in the tally: its abilities' bars are forest over pine too.
func _check_ability_lines(main: Main) -> void:
	var tally: TallyWindow = main.hud.tally
	var dealt: Callable = func() -> bool:
		return tally.tally.value(RANGER_ID, Tally.Measure.DAMAGE, Tally.Span.LAST_FIGHT) > 0
	for i: int in 300:
		if dealt.call():
			break
		_frame(main, 1)
	tally.open_hero(RANGER_ID)
	main.hud.advance(STEP)
	assert_false(tally.ability_lines.is_empty(), "the Ranger's abilities show")
	for line: Control in tally.ability_lines:
		var bar: UiBar = line.find_children("*", "UiBar", true, false)[0] as UiBar
		assert_eq([bar.fill, bar.shade], [&"forest", &"pine"], "an ability's bar in its colours")


## The showcase's Ranger moment: the mice, the hedgehog, the hawk and the badger arrive.
func _check_showcase_beasts() -> void:
	var moment_class: StringName = Showcase.CLASS_MOMENTS.get(&"ranger_actions", &"")
	assert_eq(moment_class, RANGER, "the Ranger's moment")
	var path_index: int = Showcase.CLASS_PATHS.get(RANGER, -1)
	assert_eq(path_index, 0, "on Beastcaller")
	var scene: PackedScene = load(SHOWCASE_SCENE)
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var arrived: Dictionary[StringName, bool] = {}
	var heard: Callable = func(event: SimEvent) -> void:
		var battle: Battle = showcase.main.simulation.expedition.battle
		if event.kind == SimEvent.Kind.SUMMONED and battle != null:
			var summon: Combatant = battle.combatant(event.target_id)
			if summon != null:
				arrived[summon.def_id] = true
	showcase.main.world.sim_event.connect(heard)
	showcase.skip_to(&"ranger_actions")
	assert_eq(showcase.moment(), &"ranger_actions", "the moment begins")
	var ranger: Hero = showcase.main.simulation.party.heroes[MAGE_PLACE]
	assert_eq(ranger.class_id, RANGER, "the Ranger stands in for the Mage")
	assert_eq(ranger.talents(), _tree(RANGER).path(0).nodes, "holding Beastcaller")
	var start: float = showcase.elapsed
	while (
		showcase.moment() == &"ranger_actions"
		and showcase.elapsed - start < Showcase.GIVE_UP_SECONDS
	):
		showcase.advance(1.0 / 30.0)
	var seen: bool = showcase.evidence.get(&"ranger_actions", false)
	assert_true(seen, "the moment was seen")
	for beast: StringName in [&"field_mouse", &"hedgehog", &"hawk", &"old_badger"]:
		assert_true(arrived.has(beast), "the %s arrived: %s" % [beast, arrived.keys()])
	assert_eq(
		showcase.main.simulation.party.heroes[MAGE_PLACE].class_id, &"mage", "the Mage is back"
	)


## The picture sheet shows the Ranger's group after the four, wholly on the sheet.
func _check_specimen() -> void:
	var scene: PackedScene = load("res://game/ui/picture_specimen.tscn")
	var specimen: PictureSpecimen = scene.instantiate()
	add_child_autofree(specimen)
	specimen.ui.set_room_for_test(ROOM_LARGE)
	specimen.lay_out()
	var groups: Array[String] = specimen.group_names()
	assert_eq(groups.find("Ranger"), groups.find("Rogue") + 1, "after the four: %s" % [groups])
	var room := Rect2(Vector2.ZERO, Vector2(ROOM_LARGE))
	for id: StringName in _every_node(RANGER):
		var shown: Array[UiIcon] = specimen.icons_of(id)
		assert_eq(shown.size(), 4, "%s: four states" % id)
		for icon: UiIcon in shown:
			assert_true(room.encloses(icon.get_global_rect()), "%s: wholly on the sheet" % id)
	for group: String in groups:
		assert_ne(group, "", "every group is named")


# --- R10 -----------------------------------------------------------------------


func test_r10_the_wiki() -> void:
	var page: String = FileAccess.get_file_as_string(WIKI)
	assert_true(page.contains("<h3>Ranger</h3>"), "the wiki has the Ranger among its classes")
	var whistle: bool = page.contains("Ranger&rsquo;s Whistle") or page.contains("Ranger's Whistle")
	assert_true(whistle, "the wiki names the Whistle")
	for path: Array in RANGER_PATHS:
		var path_name: String = path[0]
		assert_true(page.contains(path_name), "the wiki names %s" % path_name)
	assert_true(page.contains("300 gold and 40 Glowcaps"), "and its price")
