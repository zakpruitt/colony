extends ColonyTest
## Acceptance tests for specs/230-a-wardrobe-in-the-simulation/spec.md (R5's rule about source
## text is a harness check, tried in tools/tests/test_230_no_power_in_the_wardrobe.py).

const SEED: int = 7
## R5's run: ten game minutes.
const RUN_TICKS: int = 6000
## The colourways R2 brings: id, name, class, in the spec's order, two a class.
const COLOURWAYS: Array[Array] = [
	[&"knight_verdigris", "Verdigris", &"knight"],
	[&"knight_frostforged", "Frostforged", &"knight"],
	[&"mage_sunfire", "Sunfire", &"mage"],
	[&"mage_blood_moon", "Blood Moon", &"mage"],
	[&"rogue_nightshade", "Nightshade", &"rogue"],
	[&"rogue_viper", "Viper", &"rogue"],
	[&"cleric_moonlit", "Moonlit", &"cleric"],
	[&"cleric_rosewater", "Rosewater", &"cleric"],
	[&"ranger_autumn", "Autumn", &"ranger"],
	[&"ranger_frostpine", "Frostpine", &"ranger"],
	[&"bard_goldenvoice", "Goldenvoice", &"bard"],
	[&"bard_seafoam", "Seafoam", &"bard"],
	[&"tinker_brasswork", "Brasswork", &"tinker"],
	[&"tinker_redline", "Redline", &"tinker"],
	[&"witch_doctor_bonefire", "Bonefire", &"witch_doctor"],
	[&"witch_doctor_bloodhex", "Bloodhex", &"witch_doctor"],
]
const FIRST_PRICE: int = 230_000
const SECOND_PRICE: int = 1_000_000


## A copy of cosmetic [param id], changed by [param change].
func _changed(id: StringName, change: Callable) -> CosmeticDef:
	var def: CosmeticDef = Content.cosmetic(id).duplicate(true)
	change.call(def)
	return def


## A copy of the knight's first colourway made a [param kind] of [param hero_class] dressing
## [param ability].
func _copy_as(kind: CosmeticDef.Kind, hero_class: StringName, ability: StringName) -> CosmeticDef:
	var def: CosmeticDef = Content.cosmetic(&"knight_verdigris").duplicate(true)
	if kind == CosmeticDef.Kind.HAT:
		def.id = &"wide_brim"  # spec 233: a hat names its sheet by its id
	def.kind = kind
	def.hero_class = hero_class
	def.ability = ability
	return def


## A new game holding [param gold], stepped once.
func _sim(gold: int) -> Simulation:
	var sim := Simulation.new(SEED)
	sim.party.gold = gold
	sim.step()
	sim.drain_events()
	return sim


## Steps [param sim] once and returns the wardrobe's events of that step.
func _step_wardrobe(sim: Simulation) -> Array[SimEvent]:
	sim.step()
	var found: Array[SimEvent] = []
	for e: SimEvent in sim.drain_events():
		if (
			e.kind
			in [
				SimEvent.Kind.COSMETIC_BOUGHT,
				SimEvent.Kind.COSMETIC_WORN,
				SimEvent.Kind.COSMETIC_TAKEN_OFF,
			]
		):
			found.append(e)
	return found


func _place(id: StringName) -> int:
	return Content.cosmetic_ids().find(id)


func _class_place(class_id: StringName) -> int:
	return Content.hero_class_ids().find(class_id)


## The problems of a save of a game that owns the knight's two colourways and wears the second,
## with [param change] made to its wardrobe.
func _problems_after(change: Callable) -> PackedStringArray:
	var sim: Simulation = _sim(2 * SECOND_PRICE)
	sim.wardrobe.buy(&"knight_verdigris")
	sim.wardrobe.buy(&"knight_frostforged")
	sim.step()
	sim.wardrobe.wear(&"knight", &"knight_frostforged")
	sim.step()
	var data: Dictionary = _through_json(sim.to_save())
	change.call(data["wardrobe"])
	return Simulation.save_problems(data)


# --- Requirements --------------------------------------------------------------


func test_r1_a_cosmetic_is_data() -> void:
	assert_true(Content.Kind.keys().has("COSMETICS"), "cosmetics are a kind of content")
	var ids: Array[StringName] = Content.cosmetic_ids()
	assert_false(ids.is_empty(), "there are cosmetics")
	for i: int in ids.size():
		var def: CosmeticDef = Content.cosmetic(ids[i])
		assert_not_null(def, "%s is a CosmeticDef" % ids[i])
		if def == null:
			continue
		assert_eq(def.resource_path, "res://data/cosmetics/%s.tres" % ids[i], "named for its id")
		assert_eq(def.validate(), PackedStringArray(), "%s is sound" % ids[i])
		if i > 0:
			var before: CosmeticDef = Content.cosmetic(ids[i - 1])
			var in_order: bool = (
				before.order < def.order
				or (before.order == def.order and String(before.id) < String(def.id))
			)
			assert_true(in_order, "%s comes after %s, by order then id" % [ids[i], before.id])
	assert_null(Content.cosmetic(&"no_such_cosmetic"), "an unknown id gives null")

	var mage_ability: StringName = Content.hero_class(&"mage").abilities[0]
	var knight_ability: StringName = Content.hero_class(&"knight").abilities[0]
	var bad: Array = [
		[func(d: CosmeticDef) -> void: d.id = &"", ["id is empty"]],
		[func(d: CosmeticDef) -> void: d.display_name = "", ["display_name is empty"]],
		[func(d: CosmeticDef) -> void: d.description = "", ["description is empty"]],
		[func(d: CosmeticDef) -> void: d.price = 0, ["price 0 is below 1"]],
		[
			func(d: CosmeticDef) -> void: d.hero_class = &"jester",
			["hero_class: unknown hero class 'jester'"]
		],
	]
	for row: Array in bad:
		var broken: CosmeticDef = _changed(&"knight_verdigris", row[0] as Callable)
		assert_eq(broken.validate(), PackedStringArray(row[1] as Array), "refused: %s" % row[1])
	var skin := CosmeticDef.Kind.ABILITY_SKIN
	var made: Array = [
		[_copy_as(skin, &"knight", &""), "ability is empty: an ability skin dresses one"],
		[_copy_as(skin, &"knight", &"juggling"), "ability: unknown ability 'juggling'"],
		[
			_copy_as(skin, &"knight", mage_ability),
			"ability: %s is not one of knight's abilities" % mage_ability
		],
		[
			_copy_as(CosmeticDef.Kind.COLOURWAY, &"knight", knight_ability),
			"ability: only an ability skin dresses an ability, not a colourway"
		],
		[
			_copy_as(CosmeticDef.Kind.HAT, &"", knight_ability),
			"ability: only an ability skin dresses an ability, not a hat"
		],
	]
	for row: Array in made:
		var broken: CosmeticDef = row[0]
		assert_eq(broken.validate(), PackedStringArray([row[1]]), "refused: %s" % row[1])
	var sound: Array[CosmeticDef] = [
		_copy_as(skin, &"knight", knight_ability),
		_copy_as(skin, &"", knight_ability),
		_copy_as(CosmeticDef.Kind.HAT, &"", &""),
	]
	for kept: CosmeticDef in sound:
		assert_eq(kept.validate(), PackedStringArray(), "an ability skin of the knight's, a hat")


func test_r2_the_first_colourways() -> void:
	var expected: Array[StringName] = []
	for row: Array in COLOURWAYS:
		expected.append(row[0] as StringName)
	var colourways: Array[StringName] = []
	for id: StringName in Content.cosmetic_ids():
		if Content.cosmetic(id).kind == CosmeticDef.Kind.COLOURWAY:
			colourways.append(id)
	assert_eq(colourways, expected, "the sixteen colourways, two a class, in order")
	var per_class: Dictionary[StringName, int] = {}
	for row: Array in COLOURWAYS:
		var id: StringName = row[0]
		var def: CosmeticDef = Content.cosmetic(id)
		assert_not_null(def, "%s is there" % id)
		if def == null:
			continue
		var class_id: StringName = row[2]
		assert_eq(def.display_name, row[1] as String, "%s's name" % id)
		assert_eq(def.kind, CosmeticDef.Kind.COLOURWAY, "%s is a colourway" % id)
		assert_eq(def.hero_class, class_id, "%s fits the %s" % [id, class_id])
		assert_eq(def.ability, &"", "%s dresses no ability" % id)
		var first: bool = not per_class.has(class_id)
		per_class[class_id] = per_class.get(class_id, 0) + 1
		assert_eq(def.price, FIRST_PRICE if first else SECOND_PRICE, "%s's price" % id)
		assert_false(def.description.is_empty(), "%s says its colour" % id)
		assert_false(def.description.contains("\n"), "in one line")
	for class_id: StringName in Content.hero_class_ids():
		assert_eq(per_class.get(class_id, 0) as int, 2, "two for the %s" % class_id)


func test_r3_buying() -> void:
	var sim: Simulation = _sim(FIRST_PRICE + 5)
	sim.wardrobe.buy(&"knight_verdigris")
	assert_false(sim.wardrobe.owns(&"knight_verdigris"), "a buy waits for the next step")
	var events: Array[SimEvent] = _step_wardrobe(sim)
	assert_true(sim.wardrobe.owns(&"knight_verdigris"), "bought")
	assert_eq(sim.party.gold, 5, "for its price")
	assert_eq(events.size(), 1, "one event")
	if events.size() == 1:
		assert_eq(events[0].kind, SimEvent.Kind.COSMETIC_BOUGHT)
		assert_eq(events[0].target_id, _place(&"knight_verdigris"), "its place")
		assert_eq(events[0].amount, FIRST_PRICE, "the price")
		assert_eq(events[0].tick, sim.tick, "stamped with the step")

	sim.party.gold = 2 * SECOND_PRICE
	sim.wardrobe.buy(&"knight_verdigris")
	assert_eq(_step_wardrobe(sim).size(), 0, "one owned is not bought again")
	assert_eq(sim.party.gold, 2 * SECOND_PRICE, "and costs nothing")
	sim.wardrobe.buy(&"no_such_cosmetic")
	assert_eq(_step_wardrobe(sim).size(), 0, "an unknown id is not bought")
	assert_eq(sim.party.gold, 2 * SECOND_PRICE, "and costs nothing")

	var poor: Simulation = _sim(FIRST_PRICE - 1)
	poor.wardrobe.buy(&"mage_sunfire")
	assert_eq(_step_wardrobe(poor).size(), 0, "too little gold buys nothing")
	assert_false(poor.wardrobe.owns(&"mage_sunfire"), "not owned")
	assert_eq(poor.party.gold, FIRST_PRICE - 1, "the gold kept")
	assert_false(poor.wardrobe.owns(&"no_such_cosmetic"), "an unknown id is not owned")


func test_r4_wearing() -> void:
	var sim: Simulation = _sim(2 * SECOND_PRICE + 3 * FIRST_PRICE)
	var w: Wardrobe = sim.wardrobe
	w.wear(&"knight", &"knight_verdigris")
	assert_eq(_step_wardrobe(sim).size(), 0, "one not owned is not worn")
	assert_eq(w.worn(&"knight", CosmeticDef.Kind.COLOURWAY), &"", "nothing worn")

	for id: StringName in [&"knight_verdigris", &"knight_frostforged", &"mage_sunfire"]:
		w.buy(id)
	w.buy(&"cleric_moonlit")
	w.buy(&"ranger_autumn")
	assert_eq(_step_wardrobe(sim).size(), 5, "five bought")
	assert_true(w.fits(&"knight", &"knight_verdigris"), "the knight's colourway fits it")
	assert_false(w.fits(&"knight", &"mage_sunfire"), "the mage's does not")
	assert_false(w.fits(&"jester", &"knight_verdigris"), "nor an unknown class")
	assert_false(w.fits(&"knight", &"no_such_cosmetic"), "an unknown cosmetic fits nobody")

	w.wear(&"knight", &"mage_sunfire")
	assert_eq(_step_wardrobe(sim).size(), 0, "one of another class is not worn")
	assert_eq(w.worn(&"knight", CosmeticDef.Kind.COLOURWAY), &"", "still nothing")

	w.wear(&"knight", &"knight_verdigris")
	assert_eq(w.worn(&"knight", CosmeticDef.Kind.COLOURWAY), &"", "a wear waits for the step")
	var worn: Array[SimEvent] = _step_wardrobe(sim)
	assert_eq(w.worn(&"knight", CosmeticDef.Kind.COLOURWAY), &"knight_verdigris", "worn")
	assert_eq(worn.size(), 1, "one event")
	if worn.size() == 1:
		assert_eq(worn[0].kind, SimEvent.Kind.COSMETIC_WORN)
		assert_eq(worn[0].source_id, _class_place(&"knight"), "the class's place")
		assert_eq(worn[0].target_id, _place(&"knight_verdigris"), "the cosmetic's place")
	assert_eq(w.worn(&"knight", CosmeticDef.Kind.HAT), &"", "the other slots are empty")
	for ability_id: StringName in Content.hero_class(&"knight").abilities:
		assert_eq(w.worn_on(&"knight", ability_id), &"", "no skin on %s" % ability_id)
	assert_eq(w.worn(&"mage", CosmeticDef.Kind.COLOURWAY), &"", "the mage wears nothing")

	w.wear(&"knight", &"knight_frostforged")
	assert_eq(_step_wardrobe(sim).size(), 1, "a second colourway is worn")
	assert_eq(
		w.worn(&"knight", CosmeticDef.Kind.COLOURWAY), &"knight_frostforged", "in the first's place"
	)

	w.take_off(&"knight", &"knight_verdigris")
	assert_eq(_step_wardrobe(sim).size(), 0, "taking off one not worn does nothing")
	assert_eq(w.worn(&"knight", CosmeticDef.Kind.COLOURWAY), &"knight_frostforged")
	w.take_off(&"knight", &"knight_frostforged")
	var off: Array[SimEvent] = _step_wardrobe(sim)
	assert_eq(w.worn(&"knight", CosmeticDef.Kind.COLOURWAY), &"", "taken off")
	assert_eq(off.size(), 1, "one event")
	if off.size() == 1:
		assert_eq(off[0].kind, SimEvent.Kind.COSMETIC_TAKEN_OFF)
		assert_eq(off[0].source_id, _class_place(&"knight"), "the class's place")
		assert_eq(off[0].target_id, _place(&"knight_frostforged"), "the cosmetic's place")

	# A benched hero, and a class not yet recruited.
	var cleric: Hero = sim.party.heroes.pop_back()
	assert_eq(cleric.class_id, &"cleric", "the cleric goes to the bench")
	sim.party.bench.append(cleric)
	w.wear(&"cleric", &"cleric_moonlit")
	w.wear(&"ranger", &"ranger_autumn")
	assert_eq(_step_wardrobe(sim).size(), 2, "both worn")
	assert_eq(w.worn(&"cleric", CosmeticDef.Kind.COLOURWAY), &"cleric_moonlit", "on the bench")
	assert_false(sim.party.has_class(&"ranger"), "the ranger is not recruited")
	assert_eq(w.worn(&"ranger", CosmeticDef.Kind.COLOURWAY), &"ranger_autumn", "kept for it")

	# Who a cosmetic fits, for the kinds the data does not hold yet.
	var hat: CosmeticDef = _copy_as(CosmeticDef.Kind.HAT, &"", &"")
	assert_true(hat.fits(&"knight") and hat.fits(&"mage"), "a hat for any class fits every one")
	assert_eq(hat.slot(), &"hat", "in the hat's slot")
	var skill: StringName = Content.hero_class(&"knight").abilities[1]
	var skin: CosmeticDef = _copy_as(CosmeticDef.Kind.ABILITY_SKIN, &"", skill)
	assert_true(skin.fits(&"knight"), "an ability's skin fits the class with the ability")
	assert_false(skin.fits(&"mage"), "and no other")
	assert_eq(skin.slot(), skill, "in the ability's slot")


func test_r5_no_power() -> void:
	var plain := Simulation.new(SEED)
	var dressed := Simulation.new(SEED)
	var gift: int = 4 * FIRST_PRICE + 1234
	dressed.party.gold += gift
	var bought: Array[StringName] = []
	for hero: Hero in dressed.party.heroes:
		var id: StringName = &""
		for row: Array in COLOURWAYS:
			if row[2] == hero.class_id:
				id = row[0]
				break
		bought.append(id)
		dressed.wardrobe.buy(id)
		dressed.wardrobe.wear(hero.class_id, id)
	assert_eq(bought.size(), 4, "a colourway for each of the four going down")
	dressed.step()
	for hero: Hero in dressed.party.heroes:
		var on: StringName = dressed.wardrobe.worn(hero.class_id, CosmeticDef.Kind.COLOURWAY)
		assert_eq(on, bought[dressed.party.heroes.find(hero)], "the %s is dressed" % hero.class_id)
	plain.step()
	for t: int in RUN_TICKS - 1:
		plain.step()
		dressed.step()
	assert_eq(plain.tick, RUN_TICKS, "ten game minutes")
	assert_gt(plain.expedition.deepest_depth, 1, "the run went somewhere")
	for i: int in plain.party.heroes.size():
		var a: Hero = plain.party.heroes[i]
		var b: Hero = dressed.party.heroes[i]
		assert_eq(b.level, a.level, "the %s's level" % a.class_id)
		assert_eq(b.xp, a.xp, "the %s's XP" % a.class_id)
		assert_eq(b.health, a.health, "the %s's health" % a.class_id)
	assert_eq(dressed.expedition.depth, plain.expedition.depth, "the stage")
	assert_eq(dressed.expedition.hash_parts(), plain.expedition.hash_parts(), "the expedition")
	assert_eq(dressed.party.gold - plain.party.gold, gift - 4 * FIRST_PRICE, "the gold")


func test_r6_saved_and_old_saves_load() -> void:
	var fresh := Simulation.new(SEED)
	fresh.step()
	var data: Dictionary = fresh.to_save()
	var version: int = data["version"]
	assert_eq(version, 13, "the version stays 13")
	var nothing: Dictionary = data["wardrobe"]
	assert_eq(nothing, {"owned": [], "worn": {}}, "nothing owned or worn")
	var hashed: int = hash(
		[SEED, fresh.tick, fresh.party.hash_parts(), fresh.expedition.hash_parts()]
	)
	assert_eq(fresh.state_hash(), hashed, "with nothing owned the state hash is what it was")

	var sim: Simulation = _sim(2 * SECOND_PRICE + FIRST_PRICE)
	var bare: int = sim.state_hash()
	var twin: Simulation = _sim(2 * SECOND_PRICE + FIRST_PRICE)
	assert_eq(twin.state_hash(), bare, "two games alike hash alike")
	sim.wardrobe.buy(&"mage_blood_moon")
	sim.wardrobe.buy(&"knight_verdigris")
	twin.wardrobe.buy(&"mage_blood_moon")
	twin.wardrobe.buy(&"knight_verdigris")
	sim.step()
	twin.step()
	sim.party.gold = 0
	twin.party.gold = 0
	assert_eq(sim.state_hash(), twin.state_hash(), "owning alike hashes alike")
	var bare_twin: Simulation = _sim(0)
	bare_twin.step()
	assert_eq(bare_twin.tick, sim.tick)
	assert_ne(sim.state_hash(), bare_twin.state_hash(), "owning adds a part")
	sim.wardrobe.wear(&"mage", &"mage_blood_moon")
	var before_wearing: int = sim.state_hash()
	sim.step()
	assert_ne(sim.state_hash(), before_wearing, "wearing changes the hash")

	var saved: Dictionary = _through_json(sim.to_save())
	var written: Dictionary = saved["wardrobe"]
	assert_eq(
		written,
		{
			"owned": ["knight_verdigris", "mage_blood_moon"],
			"worn": {"mage": {"colourway": "mage_blood_moon"}},
		},
		"owned in content order, worn by class and slot"
	)
	assert_eq(Simulation.save_problems(saved), PackedStringArray(), "it loads")
	var loaded: Simulation = Simulation.from_save(saved)
	assert_not_null(loaded)
	if loaded != null:
		assert_true(loaded.wardrobe.owns(&"knight_verdigris"), "owned for good")
		assert_true(loaded.wardrobe.owns(&"mage_blood_moon"))
		assert_false(loaded.wardrobe.owns(&"mage_sunfire"))
		assert_eq(loaded.wardrobe.worn(&"mage", CosmeticDef.Kind.COLOURWAY), &"mage_blood_moon")
		var again: Dictionary = loaded.to_save()["wardrobe"]
		var first: Dictionary = sim.to_save()["wardrobe"]
		assert_eq(again, first, "a round trip")

	var old: Dictionary = _through_json(sim.to_save())
	old.erase("wardrobe")
	assert_eq(Simulation.save_problems(old), PackedStringArray(), "a save with no wardrobe")
	var from_old: Simulation = Simulation.from_save(old)
	assert_not_null(from_old)
	if from_old != null:
		assert_false(from_old.wardrobe.owns(&"knight_verdigris"), "owns nothing")
		assert_eq(from_old.wardrobe.worn(&"mage", CosmeticDef.Kind.COLOURWAY), &"", "wears nothing")
		var none: Dictionary = from_old.to_save()["wardrobe"]
		assert_eq(none, {"owned": [], "worn": {}})

	var refusals: Array = [
		[
			func(w: Dictionary) -> void: w["owned"] = "everything",
			"wardrobe.owned: missing or not a list of cosmetic ids"
		],
		[
			func(w: Dictionary) -> void: (w["owned"] as Array).append("no_such_cosmetic"),
			"wardrobe.owned[2]: unknown cosmetic 'no_such_cosmetic'"
		],
		[
			func(w: Dictionary) -> void: (w["owned"] as Array).append("knight_verdigris"),
			"wardrobe.owned[2]: 'knight_verdigris' is in it twice"
		],
		[
			func(w: Dictionary) -> void: w["worn"] = [],
			"wardrobe.worn: missing or not a dictionary of classes"
		],
		[
			func(w: Dictionary) -> void: w["worn"]["jester"] = {},
			"wardrobe.worn.jester: unknown hero class 'jester'"
		],
		[
			func(w: Dictionary) -> void: w["worn"]["mage"] = "red",
			"wardrobe.worn.mage: not a dictionary of slots"
		],
		[
			func(w: Dictionary) -> void: w["worn"]["mage"] = {"colourway": "no_such_cosmetic"},
			"wardrobe.worn.mage.colourway: unknown cosmetic 'no_such_cosmetic'"
		],
		[
			func(w: Dictionary) -> void: w["worn"]["mage"] = {"colourway": "mage_sunfire"},
			"wardrobe.worn.mage.colourway: 'mage_sunfire' is not owned"
		],
		[
			func(w: Dictionary) -> void: w["worn"]["mage"] = {"colourway": "knight_verdigris"},
			"wardrobe.worn.mage.colourway: 'knight_verdigris' does not fit mage"
		],
		[
			func(w: Dictionary) -> void: w["worn"]["knight"] = {"hat": "knight_frostforged"},
			"wardrobe.worn.knight.hat: 'knight_frostforged' goes in colourway, not hat"
		],
	]
	assert_eq(_problems_after(func(_w: Dictionary) -> void: pass), PackedStringArray())
	for row: Array in refusals:
		var problems: PackedStringArray = _problems_after(row[0] as Callable)
		assert_eq(problems, PackedStringArray([row[1]]), "refused by name: %s" % row[1])
	var whole: Dictionary = _through_json(sim.to_save())
	whole["wardrobe"] = "all of it"
	assert_eq(
		Simulation.save_problems(whole),
		PackedStringArray(["wardrobe: not a dictionary of owned and worn"]),
		"a wardrobe that is not one"
	)
