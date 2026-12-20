extends "res://tests/acceptance/hero_windows_test_base.gd"
## Acceptance tests for specs/237-what-a-look-costs/spec.md. R2 (the sim's --buy-looks) is tried
## in tools/tests/godot/test_237_buying_looks.py; R5 is the pull request's documents.

## R1's price of each kind, from its hours of income in the fitted series (docs/balance.md,
## "After spec 237").
const FIRST_COLOURWAY: int = 230_000
const SECOND_COLOURWAY: int = 1_000_000
const HAT: int = 360_000
const ABILITY_SKIN: int = 1_100_000
const SKIN: int = 5_800_000
const EFFECT: int = 12_000_000
const KNIGHT: StringName = &"knight"
## The knight's first colourway, the first row under its heading, and its second, under it.
const VERDIGRIS: StringName = &"knight_verdigris"
const FROSTFORGED: StringName = &"knight_frostforged"
## A spark's size, in UI pixels: what tells its strokes from the outline's.
const SPARK: Vector2 = Vector2(UiMoment.SPARK_SIZE, UiMoment.SPARK_SIZE)

# --- Helpers -------------------------------------------------------------------


## The knight's window in [param main], open on Looks.
func _looks_of(main: Main) -> HeroLooksPage:
	var shown: HeroWindow = _open(main, _hero(main, KNIGHT), HeroWindow.Page.LOOKS)
	main.hud.advance(STEP)
	return shown.looks_page


## Buys [param id] on [param page] with two clicks, and lets the step apply it.
func _buy_on_page(main: Main, page: HeroLooksPage, id: StringName) -> void:
	main.simulation.party.gold = Content.cosmetic(id).price
	main.hud.advance(STEP)
	var row: HeroLooksPage.Row = page.row_of(id)
	_click(main, row)
	_click(main, row)
	_frame(main)
	main.hud.advance(STEP)


## Every spark the moment paints over the whole of the burst running, on the UI layer.
func _sparks_of_burst(main: Main) -> Array[Rect2]:
	var moment: UiMoment = main.ui.moment
	var found: Array[Rect2] = []
	UiBar.recording = true
	for i: int in 30:
		UiBar.painted.clear()
		moment.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		for rect: Rect2 in UiBar.painted:
			if rect.size == SPARK:
				found.append(moment.get_global_transform() * rect)
		moment.advance(UiMoment.BURST_SECONDS / 25.0)
	UiBar.recording = false
	UiBar.painted.clear()
	return found


## The places of every word at rest in [param page]'s list (the row bursting, [param row], swells,
## so its words are not at rest).
func _resting_words(page: HeroLooksPage, row: Control) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for label: Label in _shown_labels(page.list):
		if not row.is_ancestor_of(label):
			found.append(_text_rect(label))
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_priced_by_income() -> void:
	var by_class: Dictionary[StringName, Array] = {}
	var counted: int = 0
	for id: StringName in Content.cosmetic_ids():
		var def: CosmeticDef = Content.cosmetic(id)
		if def.kind == CosmeticDef.Kind.COLOURWAY:
			if not by_class.has(def.hero_class):
				by_class[def.hero_class] = []
			by_class[def.hero_class].append(def)
			continue
		var wanted: int = {
			CosmeticDef.Kind.HAT: HAT,
			CosmeticDef.Kind.ABILITY_SKIN: ABILITY_SKIN,
			CosmeticDef.Kind.SKIN: SKIN,
			CosmeticDef.Kind.EFFECT: EFFECT,
		}[def.kind]
		assert_eq(def.price, wanted, "%s: its kind's price" % id)
		counted += 1
	for class_id: StringName in by_class:
		var colourways: Array = by_class[class_id]
		assert_eq(colourways.size(), 2, "%s has two colourways" % class_id)
		colourways.sort_custom(
			func(a: CosmeticDef, b: CosmeticDef) -> bool: return a.order < b.order
		)
		var first: CosmeticDef = colourways[0]
		var second: CosmeticDef = colourways[1]
		assert_eq(first.price, FIRST_COLOURWAY, "%s: the first colourway" % first.id)
		assert_eq(second.price, SECOND_COLOURWAY, "%s: the second colourway" % second.id)
		counted += 2
	assert_eq(counted, Content.cosmetic_ids().size(), "every cosmetic priced")
	assert_eq(by_class.size(), Content.hero_class_ids().size(), "every class has colourways")


# --- R3 ------------------------------------------------------------------------


func test_r3_old_saves_load() -> void:
	var sim := Simulation.new(1)
	sim.step()
	# Owned at the old prices: every cosmetic, one of them worn.
	var everything: Array = []
	for id: StringName in Content.cosmetic_ids():
		everything.append(String(id))
	var data: Dictionary = _through_json(sim.to_save())
	data["gold"] = 123_456
	data["wardrobe"] = {"owned": everything, "worn": {"knight": {"colourway": "knight_verdigris"}}}
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "the save loads")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded)
	if loaded == null:
		return
	assert_eq(loaded.wardrobe.owned(), Content.cosmetic_ids(), "every look still owned")
	assert_eq(loaded.wardrobe.worn(KNIGHT, CosmeticDef.Kind.COLOURWAY), VERDIGRIS, "still worn")
	assert_eq(loaded.party.gold, 123_456, "no gold given back or taken")
	loaded.step()
	assert_eq(loaded.party.gold, 123_456, "nor on the first step")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_sparks_keep_clear() -> void:
	var main: Main = _main(ROOM_LARGE)
	var page: HeroLooksPage = _looks_of(main)
	assert_not_null(page, "a Looks page")
	if page == null or page.row_of(VERDIGRIS) == null or page.row_of(FROSTFORGED) == null:
		fail_test("no rows")
		return
	var clip: Rect2 = page.list.get_global_rect()
	var drawn_any: int = 0
	for id: StringName in [VERDIGRIS, FROSTFORGED]:
		var row: HeroLooksPage.Row = page.row_of(id)
		_buy_on_page(main, page, id)
		assert_true(main.ui.moment.is_bursting(row), "%s bursts" % id)
		var in_air: int = main.ui.moment.spark_count()
		var words: Array[Rect2] = _resting_words(page, row)
		assert_gt(words.size(), 4, "setup: the list's words")
		var sparks: Array[Rect2] = await _sparks_of_burst(main)
		drawn_any += sparks.size()
		for spark: Rect2 in sparks:
			assert_true(clip.encloses(spark), "%s: a spark inside the list, at %s" % [id, spark])
			for word: Rect2 in words:
				assert_false(
					spark.intersects(word),
					"%s: a spark at %s over a word at %s" % [id, spark, word]
				)
		assert_between(in_air, 1, UiMoment.SPARKS - 1, "%s: those over words left out" % id)
		assert_false(main.ui.moment.is_bursting(row), "the burst is over")
	assert_gt(drawn_any, 0, "some sparks drawn: the recording holds them")
	# A burst elsewhere (no list given) keeps all six.
	var plain := Control.new()
	plain.size = Vector2(60, 20)
	plain.position = Vector2(300, 300)
	main.ui.add_child(plain)
	main.ui.moment.burst(plain)
	var all: Array[Rect2] = await _sparks_of_burst(main)
	assert_true(all.size() >= UiMoment.SPARKS, "a burst with no list draws its six sparks")
	plain.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_one_glowcap() -> void:
	var party := Party.new()
	for id: StringName in Content.resource_ids():
		party.set_resource(id, 5)
	party.set_resource(&"glowcaps", 4)
	assert_eq(ShopRow.needs_of_each(party, 0, 5), "Needs 1 more glowcap", "one glowcap")
	assert_eq(ShopRow.each_short(party, 5), "1 more glowcap")
	party.set_resource(&"glowcaps", 3)
	assert_eq(ShopRow.needs_of_each(party, 0, 5), "Needs 2 more glowcaps", "two glowcaps")
	party.set_resource(&"glowcaps", 5)
	party.set_resource(&"old_bones", 4)
	assert_eq(ShopRow.needs_of_each(party, 0, 5), "Needs 1 more old bone", "one old bone")
	assert_eq(ShopRow.each_short(party, 5), "1 more old bone")
	party.set_resource(&"old_bones", 5)
	party.set_resource(&"clay", 4)
	assert_eq(ShopRow.needs_of_each(party, 0, 5), "Needs 1 more clay", "clay stays clay")
	party.set_resource(&"clay", 5)
	party.set_resource(&"embers", 4)
	assert_eq(ShopRow.needs_of_each(party, 0, 5), "Needs 1 more ember", "one ember")
	var paid: Dictionary[StringName, int] = {&"clay": 6}
	assert_eq(ShopRow.each_paid(5, paid), "1 clay")
	paid = {&"glowcaps": 6, &"old_bones": 7}
	assert_eq(ShopRow.each_paid(5, paid), "1 glowcap and 2 old bones")
	var blades: UpgradeDef = Content.upgrade(&"sharp_blades")
	var where: String = PlaceText.area_name(Content.area_of_resource(blades.resource))
	var one: String = ResourceIcon.named(blades.resource, 1)
	assert_eq(
		ShopRow.needs_for(blades, 0, 1), "Needs 1 more %s, from %s" % [one, where], "one, named"
	)
	assert_eq(ResourceIcon.named(&"glowcaps", 1), "glowcap")
	assert_eq(ResourceIcon.named(&"glowcaps", 0), "glowcaps", "none is many")
	assert_eq(ResourceIcon.named(&"old_bones", 1, true), "Old bone", "capitalised")
	assert_eq(ResourceIcon.named(&"clay", 1), "clay")
	assert_eq(ResourceIcon.named(&"clay", 2), "clay")
	# A swap's words: one short, paid one.
	var each: Party = Party.new()
	for id: StringName in Content.resource_ids():
		each.set_resource(id, 9)
	each.set_resource(&"old_bones", 4)
	var swapped: Dictionary[StringName, int] = {&"embers": 6}
	assert_eq(
		ShopRow.swap_of_each(each, 5, swapped),
		"Trades 1 ember for 1 old bone",
		"a swap's one, in the Colony row's narrower room"
	)
	var bones: UpgradeDef = Content.upgrade(&"sharp_blades")
	var paying: Dictionary[StringName, int] = {&"embers": 1}
	assert_eq(
		ShopRow.swap_for(bones, 1, paying),
		"Trades 1 ember for the 1 old bone it lacks",
		"and the card's"
	)
	# The tally's cache line and the map's held count.
	var tally := SidePathTally.new()
	tally._resources = {&"mossy_hollow": {&"glowcaps": 1}}
	assert_string_contains(tally.lines()[1], "+1 glowcap,", "the tally's one glowcap")
	var row: AreaMapRow = autofree(AreaMapRow.new(&"mossy_hollow"))
	row.is_open = true
	row.show_resource(1)
	assert_eq(row.resource_label.text, "1 glowcap", "the map's one glowcap")
	row.show_resource(2)
	assert_eq(row.resource_label.text, "2 glowcaps", "and two")
	var pay := CacheReader.Pay.new()
	pay.gold = 10
	pay.resource = &"glowcaps"
	pay.resource_amount = 1
	assert_string_contains(SidePathWords.cache(pay), "+1 glowcap,", "a cache's one glowcap")
	var witch: HeroClassDef = null
	for class_id: StringName in Content.hero_class_ids():
		var def: HeroClassDef = Content.hero_class(class_id)
		if def.recruit_resource != &"" and def.recruit_resource != &"clay":
			witch = def
			break
	assert_not_null(witch, "setup: a class that asks a counted resource")
	if witch != null:
		var lacking: String = RosterCard.short_text(witch, Vector2i(0, 1))
		var title: String = ResourceIcon.named(witch.recruit_resource, 1, true)
		assert_eq(lacking, "Needs 1 more %s" % title, "a recruit one short")
		assert_ne(title, ResourceIcon.title(witch.recruit_resource), "singular, not the plural")
