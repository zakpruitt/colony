extends ColonyTest
## Acceptance tests for specs/264-trips-that-tell-a-story/spec.md, one per requirement.

## The trips' own tests, whose rows of events these share.
const TRIPS_253 := preload("res://tests/acceptance/test_253_gathering_trips.gd")
const SEED: int = 7
const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const SHORT: StringName = &"short_trip"
const DAY: StringName = &"day_trip"
const LONG: StringName = &"long_trip"
## What [method _scripted_trips] recorded on dev before this spec changed anything: the events'
## rows, the hauls and the saves' hashes.
const TODAY: Array = [
	[
		[57, 2, 6, 0, 15, false],
		[57, 2, 5, 1, 24, false],
		[57, 2, 7, 0, 36, false],
		[58, 27003, 7, -1, 2, true],
		[58, 108002, 6, -1, 15, false],
		[59, 108003, 6, 0, 15, false],
		[59, 108003, 7, 0, 2, false],
	],
	[[15, 24, 36], [15, 24, 2], [0, 24, 0], [17, 0, 0]],
	# The saves' hashes again by spec 310, whose heroes save the skill they hold.
	[2813221707, 2043928940, 1109109095],
]
## R1's table: each class's knack.
const KNACKS: Dictionary[StringName, StringName] = {
	&"cleric": MOSSY,
	&"ranger": MOSSY,
	&"knight": CLAYPITS,
	&"bard": CLAYPITS,
	&"rogue": &"old_crypt",
	&"witch_doctor": &"old_crypt",
	&"mage": &"ember_deep",
	&"tinker": &"ember_deep",
}
## Level to the plain haul of each trip (short, day, long) and the knack's.
const KNACK_HAULS: Dictionary[int, Array] = {
	1: [[7, 12, 18], [8, 15, 22]],
	50: [[15, 24, 36], [18, 30, 45]],
	100: [[22, 36, 54], [27, 45, 67]],
}
## R2's table: id to name, weight, kind and amount.
const FINDS: Dictionary[StringName, Array] = {
	&"purse": ["A lost purse", 50, FindDef.Kind.GOLD, 200],
	&"windfall": ["A windfall", 35, FindDef.Kind.HAUL, 50],
	&"salvage": ["Salvage", 35, FindDef.Kind.MATERIAL, 2],
}
## The longest class name, as a hero is named in a tale.
const LONGEST_HERO: String = "the Witch Doctor"

## Every value [method _set_def] changed, to put back: [def, property, old value].
var _changed: Array[Array] = []
## The tales [method _no_tales] has taken out of the data, by id, to put back; empty otherwise.
var _tales_kept: Dictionary[StringName, Resource] = {}


## A new game of [constant SEED] with the four classes not going down on its bench at
## [param level] (bard, ranger, tinker, witch doctor, ids 5 to 8), the Claypits open; stepped once.
static func _benched_game(level: int = 50) -> Simulation:
	var sim := Simulation.new(SEED)
	var id: int = 5
	for class_id: StringName in Content.hero_class_ids():
		if sim.party.has_class(class_id):
			continue
		var hero := Hero.new(id, Content.hero_class(class_id))
		hero.upgrades = sim.upgrades
		hero.level = level
		hero.xp = Hero.xp_for_level(level)
		hero.health = hero.max_health()
		sim.party.bench.append(hero)
		sim.party.artifacts.append(class_id)
		id += 1
	sim.expedition.travel.open[CLAYPITS] = true
	sim.step()
	sim.drain_events()
	return sim


## The benched hero of [param class_id] in [param sim].
static func _of_class(sim: Simulation, class_id: StringName) -> Hero:
	for hero: Hero in sim.party.bench:
		if hero.class_id == class_id:
			return hero
	return null


func after_each() -> void:
	for i: int in range(_changed.size() - 1, -1, -1):
		var row: Array = _changed[i]
		(row[0] as Resource).set(row[1] as StringName, row[2])
	_changed.clear()
	for id: StringName in _tales_kept:
		_put_content(Content.Kind.TALES, id, _tales_kept[id])
	_tales_kept.clear()
	super()


## Sets [param property] of content [param def] to [param value] until the test ends.
func _set_def(def: Resource, property: StringName, value: Variant) -> void:
	_changed.append([def, property, def.get(property)])
	def.set(property, value)


## Takes every tale out of the data until the test ends: no tale fits any trip.
func _no_tales() -> void:
	for id: StringName in Content.tale_ids().duplicate():
		_tales_kept[id] = Content.tale(id)
	for id: StringName in _tales_kept:
		_put_content(Content.Kind.TALES, id, null)


## Leaves only find [param find_id] with a weight, and every trip sure to find, until the test ends.
func _only_find(find_id: StringName) -> void:
	for id: StringName in Content.find_ids():
		_set_def(Content.find(id), &"weight", 1 if id == find_id else 0)
	for id: StringName in Content.trip_ids():
		_set_def(Content.trip(id), &"find_chance", 1.0)


## Ends hero [param id]'s trip [param trip_id] to [param area_id] with [param haul] on
## [param tick], by its length, and returns that step's events.
static func _end_trip(
	sim: Simulation, id: int, area_id: StringName, trip_id: StringName, haul: int, tick: int
) -> Array[SimEvent]:
	sim.gathering.restore(id, area_id, trip_id, 1, haul, false)
	return sim.gathering.apply(tick)


## What hero [param id] of [param sim] is back with: find, amount, tale.
static func _story(sim: Simulation, id: int) -> Array:
	var g: Gathering = sim.gathering
	return [g.find_of(id), g.find_amount_of(id), g.tale_of(id)]


## The gold of [param count] average kills of the stage [param sim]'s party is on, at least 1.
static func _kills_gold(sim: Simulation, count: int) -> int:
	var kill: Vector2 = QuestDef.kill_value(sim.expedition.level_at(sim.expedition.depth))
	return maxi(roundi(count * kill.x), 1)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_knack() -> void:
	assert_eq(Gathering.KNACK_NUMERATOR, 5, "a quarter more: 5")
	assert_eq(Gathering.KNACK_DENOMINATOR, 4, "over 4")
	assert_eq(Content.hero_class_ids().size(), KNACKS.size(), "(eight classes)")
	for class_id: StringName in KNACKS:
		var def: HeroClassDef = Content.hero_class(class_id)
		assert_eq(def.knack, KNACKS[class_id], "the %s's knack" % class_id)
		assert_eq(def.validate(), PackedStringArray(), "the %s is sound" % class_id)
	var trips: Array[StringName] = [SHORT, DAY, LONG]
	for level: int in KNACK_HAULS:
		var sim: Simulation = _benched_game(level)
		var ranger: int = _of_class(sim, &"ranger").id
		var g: Gathering = sim.gathering
		assert_true(g.has_knack(ranger, MOSSY), "the ranger has a knack for Mossy Hollow")
		assert_false(g.has_knack(ranger, CLAYPITS), "not for the Claypits")
		assert_false(g.has_knack(ranger, &""), "nor for no area")
		for i: int in 3:
			var what: String = "level %d, %s" % [level, trips[i]]
			var plain: int = KNACK_HAULS[level][0][i]
			var knack: int = KNACK_HAULS[level][1][i]
			assert_eq(g.haul_for(ranger, trips[i], MOSSY), knack, what + ": the knack's haul")
			assert_eq(g.haul_for(ranger, trips[i], CLAYPITS), plain, what + ": another area")
			assert_eq(g.haul_for(ranger, trips[i]), plain, what + ": no area, as today")
	# Sent, the knack is in the haul fixed as the trip starts.
	var sent: Simulation = _benched_game(50)
	var ids: Array[int] = [_of_class(sent, &"ranger").id, _of_class(sent, &"tinker").id]
	sent.gathering.send(ids[0], MOSSY, SHORT)
	sent.gathering.send(ids[1], MOSSY, SHORT)
	sent.step()
	var started: Array[SimEvent] = _of_kind(sent.drain_events(), SimEvent.Kind.TRIP_STARTED)
	assert_eq(sent.gathering.haul_of(ids[0]), 18, "the ranger brings 18 from Mossy Hollow")
	assert_eq(sent.gathering.haul_of(ids[1]), 15, "the tinker 15")
	assert_eq(started.size(), 2, "(both set out)")
	if started.size() == 2:
		assert_eq([started[0].amount, started[1].amount], [18, 15], "and the events say so")
	var unknown: HeroClassDef = Content.hero_class(&"ranger").duplicate() as HeroClassDef
	unknown.knack = &"no_such_area"
	assert_true(" ".join(unknown.validate()).contains("knack"), "an unknown knack is refused")


# --- R2 ------------------------------------------------------------------------


func test_r2_finds_as_data() -> void:
	assert_eq(Content.find_ids(), FINDS.keys() as Array[StringName], "three finds, by order")
	for id: StringName in FINDS:
		var row: Array = FINDS[id]
		var def: FindDef = Content.find(id)
		assert_not_null(def, "%s is content" % id)
		if def == null:
			continue
		assert_eq(def.key(), id, "%s found by its id" % id)
		assert_eq(def.display_name, row[0] as String, "%s's name" % id)
		assert_eq(def.weight, row[1] as int, "%s's weight" % id)
		assert_eq(def.kind, row[2] as FindDef.Kind, "%s's kind" % id)
		assert_eq(def.amount, row[3] as int, "%s's amount" % id)
		assert_eq(def.validate(), PackedStringArray(), "%s is sound" % id)
	var light: FindDef = Content.find(&"purse").duplicate() as FindDef
	light.weight = -1
	assert_true(" ".join(light.validate()).contains("weight"), "a weight below 0 is refused")
	var empty: FindDef = Content.find(&"purse").duplicate() as FindDef
	empty.amount = 0
	assert_true(" ".join(empty.validate()).contains("amount"), "an amount below 1 is refused")
	assert_null(Content.find(&"no_such_find"), "an unknown find is null")


# --- R3 ------------------------------------------------------------------------


## Ends [param count] long trips of hero [param id] on ticks from [param first], 7 apart, and
## counts what was found by find id ("" for nothing).
static func _many_trips(sim: Simulation, id: int, count: int, first: int) -> Dictionary:
	var found: Dictionary = {}
	for i: int in count:
		_end_trip(sim, id, MOSSY, LONG, 36, first + 7 * i)
		var find: String = String(sim.gathering.find_of(id))
		found[find] = found.get(find, 0) + 1
	return found


func test_r3_finding() -> void:
	var chances: Array[float] = [0.35, 0.5, 0.65]
	for i: int in 3:
		var trip: TripDef = Content.trip(([SHORT, DAY, LONG] as Array[StringName])[i])
		assert_almost_eq(trip.find_chance, chances[i], 0.0001, "%s's chance" % trip.id)
		assert_eq(trip.validate(), PackedStringArray(), "%s is sound" % trip.id)
	for wrong: float in [-0.1, 1.1]:
		var bad: TripDef = Content.trip(SHORT).duplicate() as TripDef
		bad.find_chance = wrong
		assert_true(" ".join(bad.validate()).contains("find_chance"), "%s is refused" % wrong)
	var sim: Simulation = _benched_game()
	var ranger: int = _of_class(sim, &"ranger").id
	# No workshop built: about two in three find something, and none of it salvage.
	var found: Dictionary = _many_trips(sim, ranger, 400, 1000)
	var finds: int = 400 - (found.get("", 0) as int)
	assert_between(finds, 220, 300, "about 260 of 400 long trips find something")
	assert_eq(found.get("salvage", 0) as int, 0, "no salvage with no workshop built")
	assert_between(
		(found.get("purse", 0) as int) / float(finds), 0.45, 0.72, "a purse near 50 in 85"
	)
	# The kiln built: the kinds near their weights.
	sim.works.restore_workshop(&"kiln", 1, 0, 0, 0)
	found = _many_trips(sim, ranger, 400, 9000)
	finds = 400 - (found.get("", 0) as int)
	assert_between(finds, 220, 300, "about 260 again")
	var shares: Dictionary[String, Array] = {
		"purse": [0.32, 0.52], "windfall": [0.19, 0.39], "salvage": [0.19, 0.39]
	}
	for id: String in shares:
		var share: float = (found.get(id, 0) as int) / float(finds)
		assert_between(share, shares[id][0] as float, shares[id][1] as float, "%s's share" % id)
	# Called home: nothing, however sure the trip.
	_set_def(Content.trip(LONG), &"find_chance", 1.0)
	for i: int in 20:
		sim.gathering.restore(ranger, MOSSY, LONG, 1000, 36, false)
		sim.gathering.call_home(ranger)
		sim.gathering.apply(20_000 + i)
		assert_eq(sim.gathering.find_of(ranger), &"", "a hero called home finds nothing")
	_check_twins()
	_check_streams()


## Two games of one seed, and one saved and loaded mid-trip, find the same.
func _check_twins() -> void:
	var twins: Array[Simulation] = [_benched_game(), _benched_game()]
	for sim: Simulation in twins:
		for hero: Hero in sim.party.bench:
			sim.gathering.send(hero.id, MOSSY, LONG)
		sim.step()
	var data: Dictionary = _through_json(twins[0].to_save())
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads mid-trip")
	if loaded == null:
		return
	twins.append(loaded)
	var stories: Array = []
	for sim: Simulation in twins:
		var tick: int = sim.tick
		while sim.gathering.waiting() < 4:
			tick += 1
			sim.gathering.apply(tick)
		var story: Array = []
		for hero: Hero in sim.party.bench:
			story.append(_story(sim, hero.id))
		stories.append(story)
	var found: int = 0
	for story: Array in stories[0]:
		found += 1 if story[0] != &"" else 0
	assert_gt(found, 0, "(the twins found something: %s)" % [stories[0]])
	assert_eq(stories[1] as Array, stories[0] as Array, "twins of one seed find the same")
	assert_eq(stories[2] as Array, stories[0] as Array, "as does one saved and loaded mid-trip")


## A game whose trips end and find, and one with none, keep the same party and expedition.
func _check_streams() -> void:
	_set_def(Content.trip(SHORT), &"game_minutes", 2)
	_set_def(Content.trip(SHORT), &"find_chance", 1.0)
	var with_trips: Simulation = _benched_game()
	var without: Simulation = _benched_game()
	for hero: Hero in with_trips.party.bench:
		with_trips.gathering.send(hero.id, MOSSY, SHORT)
	for i: int in 3000:
		with_trips.step()
		without.step()
	var ranger: int = _of_class(with_trips, &"ranger").id
	assert_ne(with_trips.gathering.find_of(ranger), &"", "(a trip ended and found)")
	assert_eq(with_trips.party.hash_parts(), without.party.hash_parts(), "the party is the same")
	assert_eq(
		with_trips.expedition.hash_parts(),
		without.expedition.hash_parts(),
		"and the expedition's streams are untouched"
	)


# --- R4 ------------------------------------------------------------------------


func test_r4_tales() -> void:
	var by_area: Dictionary[StringName, int] = {}
	var by_find: Dictionary[StringName, int] = {}
	var by_class: Dictionary[StringName, int] = {}
	var called: int = 0
	for id: StringName in Content.tale_ids():
		var tale: TaleDef = Content.tale(id)
		assert_eq(tale.key(), id, "%s found by its id" % id)
		assert_eq(tale.validate(), PackedStringArray(), "%s is sound" % id)
		var told: String = tale.told(LONGEST_HERO)
		assert_true(told.length() <= 70, "%s fits 70 characters: %s" % [id, told])
		if tale.called_home:
			called += 1 if tale.area == &"" and tale.class_id == &"" else 0
		elif tale.find != &"":
			by_find[tale.find] = by_find.get(tale.find, 0) + 1
		elif tale.class_id != &"":
			by_class[tale.class_id] = by_class.get(tale.class_id, 0) + 1
		elif tale.area != &"":
			by_area[tale.area] = by_area.get(tale.area, 0) + 1
	for area_id: StringName in Content.area_ids():
		assert_true(by_area.get(area_id, 0) as int >= 4, "four tales of %s" % area_id)
	for find_id: StringName in Content.find_ids():
		assert_true(by_find.get(find_id, 0) as int >= 2, "two tales of %s" % find_id)
	for class_id: StringName in Content.hero_class_ids():
		assert_true(by_class.get(class_id, 0) as int >= 1, "a tale of the %s" % class_id)
	assert_true(called >= 3, "three tales of a hero called home")
	_check_tale_refusals()
	_check_ended_tales()


## Every ended trip's tale fits it: its area, class, find and whether it was called home.
func _check_ended_tales() -> void:
	var sim: Simulation = _benched_game()
	sim.works.restore_workshop(&"kiln", 1, 0, 0, 0)
	var tick: int = 100
	var checked: int = 0
	for area_id: StringName in Content.area_ids():
		for hero: Hero in sim.party.bench:
			for i: int in 12:
				tick += 3
				var home: bool = i % 4 == 0
				sim.gathering.restore(hero.id, area_id, LONG, 50 if home else 1, 36, false)
				if home:
					sim.gathering.call_home(hero.id)
				sim.gathering.apply(tick)
				var tale: TaleDef = Content.tale(sim.gathering.tale_of(hero.id))
				var find: StringName = sim.gathering.find_of(hero.id)
				var what: String = "%s in %s (%s)" % [hero.class_id, area_id, find]
				assert_not_null(tale, what + " has a tale")
				if tale != null:
					assert_true(tale.fits(area_id, hero.class_id, find, home), what + " fits")
					assert_eq(tale.called_home, home, what + ": called home or not")
					checked += 1
	assert_eq(checked, 4 * 4 * 12, "(every trip checked)")
	# No tale fits: none, and nothing fails.
	_no_tales()
	var ranger: int = _of_class(sim, &"ranger").id
	_end_trip(sim, ranger, MOSSY, LONG, 36, tick + 1)
	assert_eq(sim.gathering.state_of(ranger), Gathering.State.BACK, "back with no tale to tell")
	assert_eq(sim.gathering.tale_of(ranger), &"", "and none told")


func _check_tale_refusals() -> void:
	var cases: Dictionary[String, Array] = {
		"area": [&"area", &"no_such_area"],
		"class_id": [&"class_id", &"no_such_class"],
		"find": [&"find", &"no_such_find"],
		"line is empty": [&"line", ""],
		"{hero}": [&"line", "The hero came back."],
	}
	for expect: String in cases:
		var tale: TaleDef = Content.tale(Content.tale_ids()[0]).duplicate() as TaleDef
		tale.set(cases[expect][0] as StringName, cases[expect][1])
		assert_true(" ".join(tale.validate()).contains(expect), "refused: %s" % expect)
	var greedy := TaleDef.new()
	greedy.id = &"greedy"
	greedy.line = "{hero} came home with a purse."
	greedy.called_home = true
	greedy.find = &"purse"
	assert_true(" ".join(greedy.validate()).contains("find"), "a called-home tale naming a find")


# --- R5 ------------------------------------------------------------------------


func test_r5_given_when_collected() -> void:
	var sim: Simulation = _benched_game()
	var ranger: int = _of_class(sim, &"ranger").id
	var gold: int = sim.party.gold
	# A purse: gold worth 200 kills of the party's stage.
	_only_find(&"purse")
	_end_trip(sim, ranger, MOSSY, LONG, 36, 500)
	var purse: int = _kills_gold(sim, 200)
	assert_eq(sim.gathering.find_of(ranger), &"purse", "back with a purse")
	assert_eq(sim.gathering.find_amount_of(ranger), purse, "worth 200 kills here")
	var told: Array = _collect(sim, ranger, 501)
	assert_eq(told, [[SimEvent.Kind.TRIP_COLLECTED, 36], [SimEvent.Kind.TRIP_FIND, purse]], "told")
	assert_eq(sim.party.gold, gold + purse, "the purse's gold given")
	assert_eq(_collect(sim, ranger, 502), [], "nothing given twice")
	assert_eq(sim.party.gold, gold + purse, "the gold given once")
	# A windfall: half the haul again, with the haul.
	_only_find(&"windfall")
	var glowcaps: int = sim.party.resource(&"glowcaps")
	_end_trip(sim, ranger, MOSSY, LONG, 36, 600)
	assert_eq(_story(sim, ranger).slice(0, 2), [&"windfall", 18], "back with half of 36 more")
	told = _collect(sim, ranger, 601)
	assert_eq(told, [[SimEvent.Kind.TRIP_COLLECTED, 54], [SimEvent.Kind.TRIP_FIND, 18]], "told")
	assert_eq(sim.party.resource(&"glowcaps"), glowcaps + 54, "the haul and its windfall")
	_end_trip(sim, ranger, MOSSY, SHORT, 1, 650)
	assert_eq(sim.gathering.find_amount_of(ranger), 1, "a windfall of a tiny haul is at least 1")
	_collect(sim, ranger, 651)
	# Salvage: two firebrick for every 180 game minutes, into the store.
	_only_find(&"salvage")
	sim.works.restore_workshop(&"kiln", 1, 0, 0, 0)
	var counts: Dictionary[StringName, int] = {SHORT: 2, DAY: 4, LONG: 8}
	for trip_id: StringName in counts:
		var store: int = sim.works.material(&"firebrick")
		_end_trip(sim, ranger, MOSSY, trip_id, 10, 700)
		assert_eq(_story(sim, ranger).slice(0, 2), [&"salvage", counts[trip_id]], "salvage")
		told = _collect(sim, ranger, 701)
		var expected: Array = [
			[SimEvent.Kind.TRIP_COLLECTED, 10], [SimEvent.Kind.TRIP_FIND, counts[trip_id]]
		]
		assert_eq(told, expected, "%s: told" % trip_id)
		assert_eq(sim.works.material(&"firebrick"), store + counts[trip_id], "into the store")
	# A trip shorter than 180 game minutes still salvages one.
	_set_def(Content.trip(SHORT), &"game_minutes", 120)
	_end_trip(sim, ranger, MOSSY, SHORT, 10, 720)
	assert_eq(_story(sim, ranger).slice(0, 2), [&"salvage", 1], "a short salvage is at least 1")
	_collect(sim, ranger, 721)
	# The apothecary built too: it comes first among the workshops, so salvage is its tonic.
	assert_eq(Content.workshop_ids()[0], &"apothecary", "(the apothecary sorts first)")
	sim.works.restore_workshop(&"apothecary", 1, 0, 0, 0)
	var bricks: int = sim.works.material(&"firebrick")
	var tonics: int = sim.works.material(&"tonic")
	_end_trip(sim, ranger, MOSSY, LONG, 10, 750)
	_collect(sim, ranger, 751)
	assert_eq(sim.works.material(&"tonic"), tonics + 8, "the apothecary's tonic")
	assert_eq(sim.works.material(&"firebrick"), bricks, "and no firebrick")
	# No find: no TRIP_FIND.
	for id: StringName in Content.trip_ids():
		_set_def(Content.trip(id), &"find_chance", 0.0)
	_end_trip(sim, ranger, MOSSY, LONG, 36, 800)
	assert_eq(_story(sim, ranger).slice(0, 2), [&"", 0], "back with nothing")
	assert_eq(_collect(sim, ranger, 801), [[SimEvent.Kind.TRIP_COLLECTED, 36]], "no TRIP_FIND")
	# While out and with no trip: nothing.
	assert_eq(_story(sim, ranger), [&"", 0, &""], "no trip: nothing")
	sim.gathering.restore(ranger, MOSSY, LONG, 500, 36, false)
	assert_eq(_story(sim, ranger), [&"", 0, &""], "out: nothing yet")


## Collects hero [param id]'s trip on [param tick] and returns the events as kind and amount,
## checking a TRIP_FIND's place and hero.
func _collect(sim: Simulation, id: int, tick: int) -> Array:
	var find: StringName = sim.gathering.find_of(id)
	sim.gathering.collect(id)
	var rows: Array = []
	for e: SimEvent in sim.gathering.apply(tick):
		rows.append([e.kind, e.amount])
		assert_eq(e.source_id, id, "the hero's")
		if e.kind == SimEvent.Kind.TRIP_FIND:
			assert_eq(e.target_id, Content.find_ids().find(find), "the find's place")
	return rows


# --- R6 ------------------------------------------------------------------------


func test_r6_saved() -> void:
	var sim: Simulation = _benched_game()
	var ranger: int = _of_class(sim, &"ranger").id
	var bard: int = _of_class(sim, &"bard").id
	_only_find(&"windfall")
	_end_trip(sim, ranger, MOSSY, LONG, 36, 300)
	sim.gathering.restore(bard, CLAYPITS, DAY, 900, 30, false)
	var story: Array = _story(sim, ranger)
	assert_eq(story.slice(0, 2), [&"windfall", 18], "(back with a find)")
	assert_ne(story[2] as StringName, &"", "(and a tale)")
	var data: Dictionary = _through_json(sim.to_save())
	var entries: Array = data["trips"]
	var back: Dictionary = entries[1] if entries[0]["back"] == false else entries[0]
	var out: Dictionary = entries[0] if back == entries[1] else entries[1]
	assert_eq(back.get("find") as String, "windfall", "the find saved")
	assert_eq(back.get("find_amount") as float, 18.0, "its amount")
	assert_eq(back.get("tale") as String, String(story[2] as StringName), "the tale")
	for key: String in ["find", "find_amount", "tale"]:
		assert_false(out.has(key), "a trip out saves no %s" % key)
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads: %s" % ", ".join(Simulation.save_problems(data)))
	if loaded != null:
		assert_eq(_story(loaded, ranger), story, "the find, its amount and its tale load")
		var parts: Array = loaded.gathering.hash_parts()
		assert_eq(parts, sim.gathering.hash_parts(), "the same trips, as the hash reads them")
	# The hash holds the story.
	var plain: Simulation = Simulation.from_save(data)
	var hashed: int = plain.state_hash()
	var tale: StringName = story[2]
	plain.gathering.restore(ranger, MOSSY, LONG, 0, 36, true, &"windfall", 17, tale)
	assert_ne(plain.state_hash(), hashed, "a back trip's find amount is in the hash")
	plain.gathering.restore(ranger, MOSSY, LONG, 0, 36, true, &"purse", 18, tale)
	assert_ne(plain.state_hash(), hashed, "its find")
	plain.gathering.restore(ranger, MOSSY, LONG, 0, 36, true, &"windfall", 18, &"crypt_grave")
	assert_ne(plain.state_hash(), hashed, "its tale")
	plain.gathering.restore(ranger, MOSSY, LONG, 0, 36, true, &"windfall", 18, tale)
	assert_eq(plain.state_hash(), hashed, "(the same story, the same hash)")
	# A save without the keys loads with none.
	var bare: Dictionary = data.duplicate(true)
	for entry: Dictionary in bare["trips"] as Array:
		for key: String in ["find", "find_amount", "tale"]:
			entry.erase(key)
	var old: Simulation = Simulation.from_save(bare)
	assert_not_null(old, "a save without them loads")
	if old != null:
		assert_eq(_story(old, ranger), [&"", 0, &""], "with none")
	_check_story_refused(data, back, out)


## Each wrong find, amount or tale is refused by its field.
func _check_story_refused(data: Dictionary, back: Dictionary, out: Dictionary) -> void:
	var where_back: int = (data["trips"] as Array).find(back)
	var where_out: int = (data["trips"] as Array).find(out)
	var cases: Array = [
		[where_back, "find", "no_such_find", "find"],
		[where_back, "tale", "no_such_tale", "tale"],
		[where_back, "find_amount", -1, "find_amount"],
		[where_out, "find", "purse", "find"],
		[where_out, "find_amount", 3, "find_amount"],
		[where_out, "tale", back["tale"], "tale"],
	]
	for row: Array in cases:
		var wrong: Dictionary = data.duplicate(true)
		((wrong["trips"] as Array)[row[0] as int] as Dictionary)[row[1] as String] = row[2]
		var field: String = "trips[%d].%s" % [row[0], row[3]]
		var problems: PackedStringArray = Simulation.save_problems(wrong)
		assert_true(" ".join(problems).contains(field), "%s = %s refused" % [field, str(row[2])])
		assert_null(Simulation.from_save(wrong), "and not loaded")


# --- R7 ------------------------------------------------------------------------


## Two real hours of trips: a ranger to Mossy Hollow on the short trip, a bard to the Claypits on
## the day trip and a tinker to Mossy Hollow on the long one, the tinker called home a quarter in,
## the two back collected. What it records: every trip event as a row, each hero's haul at four
## moments, and a hash of the save's text at three.
func _scripted_trips() -> Array:
	var sim: Simulation = _benched_game()
	var ranger: int = _of_class(sim, &"ranger").id
	var bard: int = _of_class(sim, &"bard").id
	var tinker: int = _of_class(sim, &"tinker").id
	var g: Gathering = sim.gathering
	var rows: Array = []
	var hauls: Array = []
	var saves: Array = []
	g.send(ranger, MOSSY, SHORT)
	g.send(bard, CLAYPITS, DAY)
	g.send(tinker, MOSSY, LONG)
	sim.step()
	rows.append_array(TRIPS_253._rows(sim.drain_events()))
	hauls.append([g.haul_of(ranger), g.haul_of(bard), g.haul_of(tinker)])
	saves.append(JSON.stringify(sim.to_save()).hash())
	var tick: int = sim.tick
	for i: int in 27_000:
		tick += 1
		rows.append_array(TRIPS_253._rows(g.apply(tick)))
	g.call_home(tinker)
	for i: int in 81_000:
		tick += 1
		rows.append_array(TRIPS_253._rows(g.apply(tick)))
	hauls.append([g.haul_of(ranger), g.haul_of(bard), g.haul_of(tinker)])
	saves.append(JSON.stringify(sim.to_save()).hash())
	g.collect(ranger)
	g.collect(tinker)
	g.collect(bard)
	tick += 1
	rows.append_array(TRIPS_253._rows(g.apply(tick)))
	hauls.append([g.haul_of(ranger), g.haul_of(bard), g.haul_of(tinker)])
	hauls.append([sim.party.resource(&"glowcaps"), sim.party.resource(&"clay"), sim.party.gold])
	saves.append(JSON.stringify(sim.to_save()).hash())
	return [rows, hauls, saves]


func test_r7_unchanged_without_them() -> void:
	for id: StringName in Content.trip_ids():
		_set_def(Content.trip(id), &"find_chance", 0.0)
	for id: StringName in Content.hero_class_ids():
		_set_def(Content.hero_class(id), &"knack", &"")
	# A tale is a new line in a back trip's save: set aside, as no tale fitting, it is not.
	_no_tales()
	var got: Array = _scripted_trips()
	assert_eq(got[0] as Array, TODAY[0] as Array, "the trips' events are today's")
	assert_eq(got[1] as Array, TODAY[1] as Array, "the hauls are today's")
	assert_eq(got[2] as Array, TODAY[2] as Array, "the saves are today's")
