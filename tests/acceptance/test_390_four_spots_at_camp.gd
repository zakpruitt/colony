extends CampFixture
## Acceptance tests for specs/390-four-spots-at-camp/spec.md, one per requirement. R8 is held by
## runs of the measuring player too (tools/tests/runs/test_sim_saves.py), with the game's classes.
##
## The rules are tried on a simulation alone; the tab on the main scene with its processing off, the
## Camp open on its Heroes tab, played by hand a frame at a time. Where a role needs more heroes
## than the game has, the test makes classes of its own, each a copy of the role's first.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const KNIGHT: StringName = &"knight"
const ROGUE: StringName = &"rogue"
const BARD: StringName = &"bard"
const CLERIC: StringName = &"cleric"
const MAGE: StringName = &"mage"
const TINKER: StringName = &"tinker"
const WITCH_DOCTOR: StringName = &"witch_doctor"
## A tank of this test's own beside the game's one, and the second hero of each role with it.
const SHIELD: StringName = &"test_shield"
const SECONDS: Array[StringName] = [SHIELD, MAGE, TINKER, WITCH_DOCTOR]
## The names of the classes a test makes to stand three beside the one going down.
const NAMES: Array[String] = ["Clockmaker", "Shellback", "Enforcer"]

const ROLE_WORDS: Array[String] = ["Tank", "Damage", "Support", "Healer"]
const JOBS: Array[String] = [
	"The tank: every monster goes for it while it stands.",
	"Deals the most damage by far.",
	"Makes the whole party faster and stronger.",
	"Mends whoever is hurt.",
]
const WAITS: String = "Goes down after the next fight"
const ONE_HIDDEN: String = "One more is out there. Its artifact lies in a cache down a side path."
const TWO_HIDDEN: String = "2 more are out there. Their artifacts lie in caches down side paths."
## Real seconds left whose words are the widest a trip has, and the line they make.
const LONGEST: float = 39540.0
const LONGEST_TRIP: String = "In the Old Crypt, back in 10 h 59 min"
const CRYPT: StringName = &"old_crypt"
const LONG_TRIP: StringName = &"long_trip"

# --- Helpers -------------------------------------------------------------------


func before_each() -> void:
	super()
	_frame_parts = [&"hud", &"moment"]


static func _classes_of(heroes: Array[Hero]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for hero: Hero in heroes:
		ids.append(hero.class_id)
	return ids


## A new game with a second hero of each role at camp ([constant SECONDS]).
func _colony_of_eight() -> Simulation:
	if Content.hero_class(SHIELD) == null:
		add_class_like(KNIGHT, SHIELD, "Shellback")
	var sim := Simulation.new(1)
	for class_id: StringName in SECONDS:
		bench_hero(sim, Content.hero_class(class_id), 5)
	return sim


## [param sim]'s party makes camp and takes the step in which a waiting swap is made; what it told
## of heroes going down.
static func _at_the_next_camp(sim: Simulation) -> Array[SimEvent]:
	sim.expedition._start_rest()
	return _of_kind(run_ticks(sim, 1), SimEvent.Kind.HERO_FIELDED)


## A new game's save with heroes of [param classes] going down, in that order, and their artifacts
## found.
static func _saved_with(classes: Array[StringName]) -> Dictionary:
	var data: Dictionary = _through_json(Simulation.new(1).to_save())
	var heroes: Array = data["heroes"]
	var first: Dictionary = heroes[0]
	var listed: Array = []
	var found: Array = []
	for class_id: StringName in classes:
		var saved: Dictionary = first.duplicate(true)
		saved["class"] = String(class_id)
		saved["skill"] = String(Content.hero_class(class_id).natural_skill())
		listed.append(saved)
		if not Party.STARTING_CLASSES.has(class_id):
			found.append(String(class_id))
	data["heroes"] = listed
	data["artifacts"] = found
	return data


## Classes of this test's own, so that every role has three heroes beside the one going down.
func _three_beside_each() -> void:
	for role: int in HeroClassDef.Role.values():
		var others: int = -1
		for class_id: StringName in Content.hero_class_ids():
			others += 1 if Content.hero_class(class_id).role == role else 0
		assert_lte(others, RosterRow.PLACES, "%s: room for all the game has" % ROLE_WORDS[role])
		for i: int in range(others, RosterRow.PLACES):
			var id := StringName("test_%d_%d" % [role, i])
			add_class_like(Party.STARTING_CLASSES[role], id, NAMES[i])


## Every class of the game but the four a new party is made of, in the game's order.
static func _others() -> Array[StringName]:
	return Content.hero_class_ids().filter(
		func(id: StringName) -> bool: return not Party.STARTING_CLASSES.has(id)
	)


## The tab's four rows, or none (and a failure) while it has not got them.
func _rows(main: Main) -> Array[RosterRow]:
	var rows: Array[RosterRow] = main.hud.shop.heroes.rows
	assert_eq(rows.size(), 4, "four rows")
	return rows if rows.size() == 4 else ([] as Array[RosterRow])


## [param main] shown as it stands now, with every burst over and its card at rest.
func _at_rest_again(main: Main) -> void:
	main.ui.moment.advance(UiMoment.BURST_SECONDS + 1.0)
	await _play_still(main)


## Where [param part] stands on the layer, without the swell a burst gives it.
static func _stands_at(part: Control) -> Rect2:
	return Rect2((part.get_parent() as Control).global_position + part.position, part.size)


static func _row_places(tab: RosterTab) -> Array[Rect2]:
	var places: Array[Rect2] = []
	for row: RosterRow in tab.rows:
		places.append(_stands_at(row))
	return places


## Where each class's card stands.
static func _card_places(tab: RosterTab) -> Dictionary[StringName, Rect2]:
	var places: Dictionary[StringName, Rect2] = {}
	for row: RosterRow in tab.rows:
		for card: RosterCard in [row.going] + row.beside:
			places[card.class_id] = _stands_at(card)
	return places


static func _beside(row: RosterRow) -> Array[StringName]:
	var ids: Array[StringName] = []
	for card: RosterCard in row.beside:
		ids.append(card.class_id)
	return ids


## The card of [param class_id] on [param tab], wherever it stands.
static func _card_named(tab: RosterTab, class_id: StringName) -> RosterCard:
	for row: RosterRow in tab.rows:
		for card: RosterCard in [row.going] + row.beside:
			if card.class_id == class_id:
				return card
	return null


## The words of every button that shows on [param part], top to bottom.
static func _buttons_on(part: Control) -> Array[String]:
	var shown: Array[UiButton] = []
	for node: Node in part.find_children("*", "UiButton", true, false):
		if (node as UiButton).is_visible_in_tree():
			shown.append(node as UiButton)
	shown.sort_custom(
		func(a: UiButton, b: UiButton) -> bool: return a.global_position.y < b.global_position.y
	)
	var words: Array[String] = []
	for button: UiButton in shown:
		words.append(button.text)
	return words


## Every word [param part] shows, a line each.
static func _said_on(part: Control) -> Array[String]:
	var lines: Array[String] = []
	for label: Label in _shown_labels(part):
		if label.is_visible_in_tree():
			lines.append(label.text)
	return lines


## What [param class_id] asks to join, in [param sim]'s purse.
static func _pay_for(sim: Simulation, class_id: StringName) -> void:
	var def: HeroClassDef = Content.hero_class(class_id)
	sim.party.gold = maxi(sim.party.gold, def.recruit_gold)
	if def.recruit_resource != &"":
		sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_hero_goes_down_in_its_own_spot() -> void:
	for place: int in SECONDS.size():
		var what: String = ROLE_WORDS[place]
		var sim: Simulation = _colony_of_eight()
		var coming: Hero = hero_of(sim.party, SECONDS[place])
		var leaving: Hero = sim.party.heroes[place]
		var four: Array[StringName] = _classes_of(sim.party.heroes)
		sim.roster.swap(coming.id)
		sim.roster.swap(coming.id)
		var asked: Array[int] = [coming.id]
		assert_eq(sim.roster.waiting(), asked, "%s: asked twice, it waits once" % what)
		for hero: Hero in sim.party.roster():
			var named: bool = hero == coming or hero == leaving
			assert_eq(sim.roster.swap_waits(hero.id), named, "%s: %s" % [what, hero.class_id])
		sim.step()
		assert_eq(_classes_of(sim.party.heroes), four, "%s: not before the party camps" % what)
		var told: Array[SimEvent] = _at_the_next_camp(sim)
		four[place] = SECONDS[place]
		assert_eq(_classes_of(sim.party.heroes), four, "%s: in its own spot, no other" % what)
		assert_true(sim.party.bench.has(leaving), "%s: the one it replaced at camp" % what)
		assert_true(Party.is_one_of_each(sim.party.heroes), "%s: one of each" % what)
		assert_eq(told.size(), 1, "%s: it goes once" % what)
		if told.size() == 1:
			assert_eq(told[0].source_id, coming.id, "%s: who came in" % what)
			assert_eq(told[0].target_id, leaving.id, "%s: who left" % what)
		assert_true(sim.roster.waiting().is_empty(), "%s: nothing waits" % what)


func test_r1_what_asks_for_nothing() -> void:
	var sim: Simulation = _colony_of_eight()
	var down: int = sim.party.heroes[1].id
	var out: int = give_trip(sim, MAGE, 500)
	var back: int = give_trip(sim, TINKER)
	for id: int in [down, 99, -1, out, back]:
		sim.roster.swap(id)
		assert_eq(sim.roster.waiting(), [] as Array[int], "id %d asks for nothing" % id)
	assert_false(sim.expedition.swap_camp.waits, "and no camp is called for it")
	# A second hero for a spot already asked for waits its turn: one at a time.
	add_class_like(ROGUE, &"test_blade", "Blade")
	sim = _colony_of_eight()
	var mage: int = hero_of(sim.party, MAGE).id
	var blade: int = bench_hero(sim, Content.hero_class(&"test_blade")).id
	sim.roster.swap(mage)
	sim.roster.swap(blade)
	assert_eq(sim.roster.waiting(), [mage] as Array[int], "the first asked for is the one waiting")
	_at_the_next_camp(sim)
	assert_eq(sim.party.heroes[ROGUE_PLACE].id, mage, "and the one who goes")
	sim.roster.swap(blade)
	assert_eq(sim.roster.waiting(), [blade] as Array[int], "then the other can be asked down")


func test_r1_all_four_at_once_in_any_order() -> void:
	for order: Array[int] in [[3, 1, 0, 2], [2, 3, 1, 0]] as Array[Array]:
		var sim: Simulation = _colony_of_eight()
		for place: int in order:
			sim.roster.swap(hero_of(sim.party, SECONDS[place]).id)
		assert_eq(sim.roster.waiting().size(), 4, "setup: all four asked for")
		assert_eq(_at_the_next_camp(sim).size(), 4, "all four made at one camp")
		assert_eq(_classes_of(sim.party.heroes), SECONDS, "asked %s: in the roles' order" % [order])
		var home: Array[int] = [1, 2, 3, 4]
		var benched: Array[int] = []
		for hero: Hero in sim.party.bench:
			benched.append(hero.id)
		assert_eq(benched, home, "the starters at camp, by id")


func test_r1_one_of_each_is_asked_in_one_place() -> void:
	var fours: Dictionary[Array, bool] = {
		[KNIGHT, ROGUE, BARD, CLERIC]: true,
		[KNIGHT, MAGE, TINKER, WITCH_DOCTOR]: true,
		[KNIGHT, ROGUE, BARD]: false,
		[KNIGHT, ROGUE, BARD, CLERIC, WITCH_DOCTOR]: false,
		[ROGUE, KNIGHT, BARD, CLERIC]: false,
		[KNIGHT, ROGUE, MAGE, CLERIC]: false,
		[KNIGHT, ROGUE, CLERIC, BARD]: false,
		[]: false,
	}
	for ids: Array in fours:
		var heroes: Array[Hero] = []
		for class_id: StringName in ids:
			heroes.append(Hero.new(heroes.size() + 1, Content.hero_class(class_id)))
		assert_eq(Party.is_one_of_each(heroes), fours[ids], "%s" % [ids])


# --- R2 ------------------------------------------------------------------------


func test_r2_a_save_holds_one_of_each() -> void:
	assert_eq(Simulation.SAVE_VERSION, 14, "the save's version stays")
	var refused: Dictionary[String, Array] = {
		"two of a role": [KNIGHT, ROGUE, MAGE, CLERIC] as Array[StringName],
		"a role missing": [KNIGHT, ROGUE, BARD] as Array[StringName],
		"one too many": [KNIGHT, ROGUE, BARD, CLERIC, WITCH_DOCTOR] as Array[StringName],
		"out of order": [ROGUE, KNIGHT, BARD, CLERIC] as Array[StringName],
	}
	for what: String in refused:
		var problems: PackedStringArray = Simulation.save_problems(_saved_with(refused[what]))
		assert_eq(problems.size(), 1, "%s: refused, once: %s" % [what, problems])
		assert_string_starts_with("\n".join(problems), "heroes")
	for four: Array[StringName] in class_parties():
		var problems: PackedStringArray = Simulation.save_problems(_saved_with(four))
		assert_eq(problems, PackedStringArray(), "%s: accepted" % [four])


func test_r2_a_waiting_swap_is_saved_as_who_comes_down() -> void:
	var sim := Simulation.new(1)
	for class_id: StringName in [MAGE, TINKER]:
		bench_hero(sim, Content.hero_class(class_id))
	sim.roster.swap(hero_of(sim.party, TINKER).id)
	sim.roster.swap(hero_of(sim.party, MAGE).id)
	var data: Dictionary = _through_json(sim.to_save())
	var plans: Dictionary = data.get("plans", {})
	assert_eq(plans, {"swaps": ["tinker", "mage"]}, "the classes coming down, in order")
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "a save the game accepts")
	var loaded: Simulation = Simulation.from_save(data)
	assert_eq(_waiting_classes(loaded), [TINKER, MAGE] as Array[StringName], "they wait again")
	_at_the_next_camp(loaded)
	var four: Array[StringName] = [KNIGHT, MAGE, TINKER, CLERIC]
	assert_eq(_classes_of(loaded.party.heroes), four, "and go down at the next camp")
	# One that can no longer be asked for is dropped; what is no class is a problem.
	data["plans"] = {"swaps": ["rogue", "mage"]}
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "a hero already down: accepted")
	loaded = Simulation.from_save(data)
	assert_eq(_waiting_classes(loaded), [MAGE] as Array[StringName], "and its swap dropped")
	for bad: Variant in ["nobody", ["mage", "rogue"], 3]:
		data["plans"] = {"swaps": [bad]}
		var problems: PackedStringArray = Simulation.save_problems(data)
		assert_eq(problems.size(), 1, "%s: refused: %s" % [bad, problems])
		assert_string_starts_with("\n".join(problems), "plans.swaps[0]")


static func _waiting_classes(sim: Simulation) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: int in sim.roster.waiting():
		ids.append(sim.party.hero(id).class_id)
	return ids


# --- R3 ------------------------------------------------------------------------


func test_r3_four_rows_that_stay() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, [])
		main.ui.tip.set_process(false)
		var sim: Simulation = main.simulation
		sim.party.gold = 0
		var tab: RosterTab = main.hud.shop.heroes
		var rows: Array[RosterRow] = _rows(main)
		if rows.is_empty():
			return
		for i: int in rows.size():
			var what: String = "%s, %s" % [room, ROLE_WORDS[i]]
			var row: RosterRow = rows[i]
			assert_eq(row.role, i as HeroClassDef.Role, "%s: its role" % what)
			assert_eq(row.role_label.text, ROLE_WORDS[i], "%s: its name" % what)
			assert_true(row.role_label.is_visible_in_tree(), "%s: shows" % what)
			assert_eq(row.going.hero_id, sim.party.heroes[i].id, "%s: who goes down" % what)
			assert_eq(_camp_tip(main, row.role_label)[1], JOBS[i], "%s: its job" % what)
			assert_ne(row.role_label.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s: heard" % what)
			if i > 0:
				var above: Rect2 = _stands_at(rows[i - 1])
				assert_gte(_stands_at(row).position.y, above.end.y, "%s: under the last" % what)
				assert_eq(_stands_at(row).position.x, above.position.x, "%s: in line" % what)
		_says(tab.going_heading, "Going down", UiColours.SOFT, "over who goes down")
		_says(tab.bench_heading, "At Camp", UiColours.SOFT, "over who does not")
		var stood: Array[Rect2] = _row_places(tab)
		var cards: Dictionary[StringName, Rect2] = _card_places(tab)
		assert_gte(tab.bench_heading.global_position.x, cards[ROGUE].end.x, "beside, not over them")
		var steps: Dictionary[String, Callable] = {
			"gold": func() -> void: _pay_for(sim, WITCH_DOCTOR),
			"a find": func() -> void: ArtifactFinds._find(sim.expedition, MAGE, 1),
			"a second find": func() -> void: ArtifactFinds._find(sim.expedition, WITCH_DOCTOR, 1),
			"more gold": func() -> void: _pay_for(sim, MAGE),
			"a recruit": func() -> void: sim.roster.recruit(MAGE),
			"a hero sent out": func() -> void: _sent_out(sim, MAGE),
			"a hero back": func() -> void: give_trip(sim, MAGE),
			"its haul collected": func() -> void: _haul_taken(sim, MAGE),
		}
		for step: String in steps:
			steps[step].call()
			_frame(main)
			await _at_rest_again(main)
			assert_eq(_row_places(tab), stood, "%s, %s: every row where it was" % [room, step])
			var now: Dictionary[StringName, Rect2] = _card_places(tab)
			for class_id: StringName in cards:
				var at: Rect2 = now.get(class_id, Rect2())
				assert_eq(at, cards[class_id], "%s, %s: %s" % [room, step, class_id])
			cards = now
		assert_eq(cards.size(), 6, "setup: one at camp and one found")
		assert_eq(sim.gathering.state_of(hero_of(sim.party, MAGE).id), Gathering.State.NONE)
		# A swap made: two cards of its row change places, and nothing else moves.
		sim.roster.swap(hero_of(sim.party, MAGE).id)
		sim.expedition._start_rest()
		_frame(main)
		await _at_rest_again(main)
		var traded: Dictionary[StringName, Rect2] = cards.duplicate()
		traded[MAGE] = cards[ROGUE]
		traded[ROGUE] = cards[MAGE]
		assert_eq(sim.party.heroes[ROGUE_PLACE].class_id, MAGE, "setup: the swap is made")
		assert_eq(_card_places(tab), traded, "%s: the two trade places" % room)
		assert_eq(_row_places(tab), stood, "%s: and no row moves" % room)
		main.free()


func _sent_out(sim: Simulation, class_id: StringName) -> void:
	sim.gathering.send(hero_of(sim.party, class_id).id, &"mossy_hollow", LONG_TRIP)


func _haul_taken(sim: Simulation, class_id: StringName) -> void:
	sim.gathering.collect(hero_of(sim.party, class_id).id)


## Those beside stand as the game lists its classes when the tab comes into view, and while it is
## looked at only a swap's two cards move, a class found taking the next free place.
func test_r3_those_beside_keep_their_places_while_looked_at() -> void:
	keep_classes(SEVEN)
	_three_beside_each()
	var first: StringName = &"test_1_1"
	var second: StringName = &"test_1_2"
	var main: Main = await _heroes_on(ROOM_SMALL, [])
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	if _rows(main).is_empty():
		return
	var row: RosterRow = tab.rows[HeroClassDef.Role.DAMAGE]
	for class_id: StringName in [second, MAGE]:
		ArtifactFinds._find(sim.expedition, class_id, 1)
		_frame(main)
		await _at_rest_again(main)
	assert_eq(_beside(row), [second, MAGE] as Array[StringName], "each takes the next free place")
	await _look_away(main)
	assert_eq(_beside(row), [MAGE, second] as Array[StringName], "looked at again: as listed")
	ArtifactFinds._find(sim.expedition, first, 1)
	_frame(main)
	await _at_rest_again(main)
	assert_eq(_beside(row), [MAGE, second, first] as Array[StringName], "one more: the last place")
	await _look_away(main)
	assert_eq(_beside(row), [MAGE, first, second] as Array[StringName], "again as listed")
	# The last of them recruited and swapped in: the Rogue stands in its place, last, though it is
	# listed before two of them.
	_pay_for(sim, second)
	sim.roster.recruit(second)
	_frame(main)
	await _at_rest_again(main)
	assert_eq(_beside(row), [MAGE, first, second] as Array[StringName], "recruited where it stood")
	sim.roster.swap(hero_of(sim.party, second).id)
	sim.expedition._start_rest()
	_frame(main)
	await _at_rest_again(main)
	assert_eq(row.going.class_id, second, "setup: swapped in")
	assert_eq(_beside(row), [MAGE, first, ROGUE] as Array[StringName], "only those two move")
	await _look_away(main)
	assert_eq(_beside(row), [MAGE, ROGUE, first] as Array[StringName], "and as listed after")
	main.free()


## The open tab is brought up to date every frame: a card is worded when what it tells changes, and
## left alone until then.
func test_r3_a_card_is_worded_only_on_a_change() -> void:
	var main: Main = await _heroes_on(ROOM_SMALL, [MAGE])
	var tab: RosterTab = main.hud.shop.heroes
	if _rows(main).is_empty():
		return
	var words: Label = _card_named(tab, MAGE).level_label
	var hero: Hero = hero_of(main.simulation.party, MAGE)
	words.text = "left alone"
	tab.refresh()
	assert_eq(words.text, "left alone", "nothing changed: not worded")
	raise(hero, hero.level + 1)
	tab.refresh()
	assert_eq(words.text, "Level %d" % hero.level, "a level more: worded")
	main.free()


## Nor does a find move them while their row steps aside for the trip panel of another.
func test_r3_a_find_moves_no_card_of_a_row_out_of_sight() -> void:
	keep_classes(SEVEN)
	_three_beside_each()
	var main: Main = await _heroes_on(ROOM_SMALL, [TINKER])
	var tab: RosterTab = main.hud.shop.heroes
	if _rows(main).is_empty():
		return
	var row: RosterRow = tab.rows[HeroClassDef.Role.DAMAGE]
	var found: Array[StringName] = [&"test_1_2", &"test_1_1", MAGE]
	for class_id: StringName in found:
		if class_id == MAGE:
			_click(main, _card_named(tab, TINKER).trip_button)
			await _at_rest_again(main)
			assert_false(row.is_visible_in_tree(), "setup: the row steps aside")
		ArtifactFinds._find(main.simulation.expedition, class_id, 1)
		_frame(main)
		await _at_rest_again(main)
	_press(main, KEY_ESCAPE)
	await _at_rest_again(main)
	assert_true(row.is_visible_in_tree(), "setup: the row is back")
	assert_eq(_beside(row), found, "in the order found, the last in the last place")
	main.free()


## [param main]'s Heroes tab left for another and shown again.
func _look_away(main: Main) -> void:
	main.hud.shop.set_page(ShopWindow.Page.UPGRADES)
	await _play_still(main)
	main.hud.shop.set_page(ShopWindow.Page.HEROES)
	await _play_still(main)


# --- R4 ------------------------------------------------------------------------


func test_r4_who_stands_beside() -> void:
	keep_classes(SEVEN)
	add_class_like(CLERIC, &"test_herbalist", "Herbalist")
	var main: Main = await _heroes_on(ROOM_SMALL, [])
	main.ui.tip.set_process(false)
	var sim: Simulation = main.simulation
	sim.party.gold = 0
	var tab: RosterTab = main.hud.shop.heroes
	if _rows(main).is_empty():
		return
	# Nobody found: how many are out there, and nothing of who they are.
	var lines: Array[String] = ["", ONE_HIDDEN, ONE_HIDDEN, TWO_HIDDEN]
	for i: int in tab.rows.size():
		var row: RosterRow = tab.rows[i]
		assert_eq(row.beside.size(), 0, "%s: nobody beside" % ROLE_WORDS[i])
		assert_eq(row.hidden_label.is_visible_in_tree(), not lines[i].is_empty(), ROLE_WORDS[i])
		if not lines[i].is_empty():
			assert_eq(row.hidden_label.text.replace("\n", " "), lines[i], ROLE_WORDS[i])
	var tank: RosterRow = tab.rows[HeroClassDef.Role.TANK]
	assert_eq(_said_on(tank).size(), 3, "a tank has none beside: %s" % [_said_on(tank)])
	for class_id: StringName in _others():
		var unfound: HeroClassDef = Content.hero_class(class_id)
		for told: String in _said_on(tab):
			assert_false(told.contains(unfound.display_name), "%s: not named" % class_id)
			assert_false(told.contains(unfound.artifact_name), "%s: nor its artifact" % class_id)
	# Found: who it is, when it joins, and its price.
	ArtifactFinds._find(sim.expedition, WITCH_DOCTOR, 1)
	set_party_level(sim, 12)
	sim.party.set_resource(&"embers", 12)
	_frame(main)
	await _at_rest_again(main)
	var healers: RosterRow = tab.rows[HeroClassDef.Role.HEALER]
	assert_eq(_beside(healers), [WITCH_DOCTOR] as Array[StringName], "the one found")
	assert_eq(healers.hidden_label.text.replace("\n", " "), ONE_HIDDEN, "one is still not")
	assert_gt(
		healers.hidden_label.global_position.x, _stands_at(healers.beside[0]).end.x, "after it"
	)
	var def: HeroClassDef = Content.hero_class(WITCH_DOCTOR)
	var found: RosterCard = healers.beside[0]
	assert_eq(found.picture.texture_normal, RosterCard.portrait(def), "its portrait")
	assert_eq(_said_on(found), ["Witch Doctor", "Joins at level 12"] as Array[String], "its words")
	assert_true(_shows_picture(found, RosterCard.artifact_of(def)), "its artifact's picture")
	var price: PriceButton = found.recruit_button
	assert_eq(_buttons_on(found), ["1,200"] as Array[String], "its price, the one button")
	assert_eq(price.parts[0].words, "12/25", "held of what it asks")
	assert_true(price.disabled and not price.offers and price.gold_lacking, "off while short")
	_pay_for(sim, WITCH_DOCTOR)
	_frame(main, 0)
	await _at_rest_again(main)
	assert_true(price.offers and not price.disabled, "offering once it can be paid")
	_click(main, price)
	_frame(main)
	await _at_rest_again(main)
	assert_not_null(hero_of(sim.party, WITCH_DOCTOR), "a press recruits")
	# At camp: its portrait, name, points, level and what can be done with it.
	var hero: Hero = hero_of(sim.party, WITCH_DOCTOR)
	if hero == null:
		return
	var card: RosterCard = _card_named(tab, WITCH_DOCTOR)
	assert_eq(card.picture.texture_normal, HeroPortrait.of(WITCH_DOCTOR), "its portrait")
	assert_eq(_said_on(card), ["Witch Doctor", "Level 12"] as Array[String], "its words")
	assert_true(card.points_tag.is_visible_in_tree(), "its points tag")
	assert_eq(card.points_tag.count, HeroWindow.unspent(hero), "with its count")
	assert_eq(_buttons_on(card), ["Gather", "Swap"] as Array[String], "at rest")
	# Out, and back.
	give_trip(sim, WITCH_DOCTOR, GamePace.ticks_in(LONGEST), CRYPT)
	await _at_rest_again(main)
	card = _card_named(tab, WITCH_DOCTOR)
	assert_eq(_said_on(card), ["Witch Doctor", LONGEST_TRIP] as Array[String], "out")
	assert_eq(_buttons_on(card), ["Call home"] as Array[String], "out")
	assert_gte(card.progress, 0.0, "how far along it is")
	give_trip(sim, WITCH_DOCTOR)
	await _at_rest_again(main)
	card = _card_named(tab, WITCH_DOCTOR)
	assert_eq(_said_on(card), ["Witch Doctor", "Back with 60 clay"] as Array[String], "back")
	assert_eq(_buttons_on(card), ["Collect"] as Array[String], "back")
	assert_true(card.trip_button.offers, "offering its haul")
	main.free()


## Whether [param shown] is a picture on [param part].
static func _shows_picture(part: Control, shown: Texture2D) -> bool:
	for node: Node in part.find_children("*", "TextureRect", true, false):
		if (node as TextureRect).texture == shown and (node as TextureRect).is_visible_in_tree():
			return true
	return false


# --- R5 ------------------------------------------------------------------------


func test_r5_one_click_swaps() -> void:
	var blade: StringName = &"test_blade"
	add_class_like(ROGUE, blade, "Blade")
	add_class_like(CLERIC, &"test_herbalist", "Herbalist")
	var benched: Array[StringName] = [MAGE, blade, TINKER, WITCH_DOCTOR]
	var main: Main = await _heroes_on(ROOM_SMALL, benched, [&"test_herbalist"])
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	if _rows(main).is_empty():
		return
	give_trip(sim, TINKER, 500)
	give_trip(sim, WITCH_DOCTOR)
	await _at_rest_again(main)
	# The button stands on each hero that can go down now, and nowhere else.
	var row: RosterRow = tab.rows[HeroClassDef.Role.DAMAGE]
	assert_eq(_with_a_swap(tab), [MAGE, blade] as Array[StringName], "on each of the two beside")
	var mage: RosterCard = _card_named(tab, MAGE)
	assert_false(mage.swap_button.offers, "a choice, not a gain")
	var hero: Hero = hero_of(sim.party, MAGE)
	_click(main, mage.swap_button)
	await _at_rest_again(main)
	assert_eq(sim.roster.waiting(), [hero.id] as Array[int], "one press asks for it")
	assert_eq(
		_said_on(_card_named(tab, MAGE)), ["Mage", WAITS] as Array[String], "and its card says so"
	)
	assert_eq(
		_card_named(tab, MAGE).level_label.get_theme_color(&"font_color"),
		UiColours.colour(UiColours.BONE),
		"brighter than a level"
	)
	assert_eq(_with_a_swap(tab), [] as Array[StringName], "no Swap left in the row")
	assert_eq(
		_buttons_on(_card_named(tab, blade)), ["Gather"] as Array[String], "the other can gather"
	)
	assert_eq(row.going.class_id, ROGUE, "not made yet")
	# Made at the next camp: the two trade places, and the row can swap again.
	sim.expedition._start_rest()
	_frame(main)
	await _at_rest_again(main)
	assert_eq(sim.party.heroes[ROGUE_PLACE], hero, "it goes down at the next camp")
	assert_eq(row.going.class_id, MAGE, "its card with those going down")
	assert_eq(_beside(row), [ROGUE, blade] as Array[StringName], "the Rogue's in its place")
	assert_eq(_with_a_swap(tab), [ROGUE, blade] as Array[StringName], "and both can go down")
	# Home again, a hero can go down.
	sim.gathering.collect(hero_of(sim.party, WITCH_DOCTOR).id)
	_frame(main)
	await _at_rest_again(main)
	assert_true(_with_a_swap(tab).has(WITCH_DOCTOR), "collected: it can")
	main.free()


static func _is_swap(words: String) -> bool:
	return words == "Swap"


## The classes whose card has a [code]Swap[/code] that can be pressed, row by row.
func _with_a_swap(tab: RosterTab) -> Array[StringName]:
	var ids: Array[StringName] = []
	for row: RosterRow in tab.rows:
		for card: RosterCard in [row.going] + row.beside:
			if _buttons_on(card).any(_is_swap):
				ids.append(card.class_id)
				assert_false(card.swap_button.disabled, "%s: a Swap that works" % card.class_id)
	return ids


# --- R6 ------------------------------------------------------------------------


func test_r6_sending_from_a_row() -> void:
	add_class_like(KNIGHT, SHIELD, "Shellback")
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, SECONDS)
		var sim: Simulation = main.simulation
		var shop: ShopWindow = main.hud.shop
		var tab: RosterTab = shop.heroes
		if _rows(main).is_empty():
			return
		var stood: Array[Rect2] = _row_places(tab)
		var closes: Dictionary[String, Callable] = {
			"Cancel": func(card: RosterCard) -> void: _click(main, card.trip_button),
			"Esc": func(_unused: RosterCard) -> void: _press(main, KEY_ESCAPE),
			"leaving the tab":
			func(_unused: RosterCard) -> void: shop.set_page(ShopWindow.Page.UPGRADES),
			"Send": func(_unused: RosterCard) -> void: _click(main, tab.trip_panel.send_buttons[0]),
		}
		for i: int in tab.rows.size():
			var row: RosterRow = tab.rows[i]
			for way: String in closes:
				var what: String = "%s, %s, %s" % [room, ROLE_WORDS[i], way]
				var id: int = row.beside[0].hero_id
				_click(main, row.beside[0].trip_button)
				await _at_rest_again(main)
				assert_true(tab.trip_panel.is_visible_in_tree(), "%s: the panel opens" % what)
				for other: RosterRow in tab.rows:
					assert_eq(other.is_visible_in_tree(), other == row, "%s: who shows" % what)
				var under: float = tab.trip_panel.global_position.y - _stands_at(row).end.y
				assert_between(under, 0.0, 12.0, "%s: right under its row" % what)
				assert_eq(row.beside[0].trip_button.text, "Cancel", "%s: its button cancels" % what)
				closes[way].call(row.beside[0])
				assert_false(tab.trip_panel.visible, "%s: closes it" % what)
				assert_true(shop.is_open(), "%s: the Camp stays open" % what)
				if way == "Send":
					_frame(main)
					assert_eq(sim.gathering.state_of(id), Gathering.State.OUT, "%s: sent" % what)
				shop.set_page(ShopWindow.Page.HEROES)
				await _at_rest_again(main)
				assert_eq(_row_places(tab), stood, "%s: the four rows are back" % what)
				for other: RosterRow in tab.rows:
					assert_true(other.is_visible_in_tree(), "%s: all of them" % what)
		main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_it_never_scrolls() -> void:
	await _never_scrolls("today's classes")


func test_r7_nor_with_three_beside_in_every_row() -> void:
	_three_beside_each()
	await _never_scrolls("three beside")


## Plays every state the tab can be in, in both rooms, with the classes there are.
func _never_scrolls(with: String) -> void:
	for room: Vector2i in ROOMS:
		var named: String = "%s, %s" % [room, with]
		var main: Main = await _heroes_on(room, [], _others())
		var sim: Simulation = main.simulation
		if _rows(main).is_empty():
			return
		var tall: float = main.hud.shop.heroes.rows[0].size.y
		set_party_level(sim, Hero.LEVEL_CAP)
		sim.party.gold = 0
		await _at_rest_again(main)
		_fits(main, tall, "%s, all waiting to be recruited" % named)
		_pay_for(sim, WITCH_DOCTOR)
		await _at_rest_again(main)
		_fits(main, tall, "%s, one that can be paid for" % named)
		for class_id: StringName in _others():
			bench_hero(sim, Content.hero_class(class_id), Hero.LEVEL_CAP)
		await _at_rest_again(main)
		_fits(main, tall, "%s, all at camp" % named)
		await _each_panel_fits(main, tall, "%s, all at camp" % named)
		for row: RosterRow in main.hud.shop.heroes.rows:
			if not row.beside.is_empty():
				sim.roster.swap(row.beside[0].hero_id)
		await _at_rest_again(main)
		_fits(main, tall, "%s, one of each asked down" % named)
		main.free()
		# Trips: every one of them out with the longest words, then back with the longest.
		main = await _heroes_on(room, _others())
		sim = main.simulation
		for class_id: StringName in _others():
			give_trip(sim, class_id, GamePace.ticks_in(LONGEST), CRYPT)
		await _at_rest_again(main)
		for class_id: StringName in _others():
			var out: RosterCard = _card_named(main.hud.shop.heroes, class_id)
			assert_eq(out.trip_label.text, LONGEST_TRIP, "%s, %s: on one line" % [named, class_id])
		_fits(main, tall, "%s, all out" % named)
		await _each_panel_fits(main, tall, "%s, the others out" % named, true)
		for class_id: StringName in _others():
			_come_back(sim, class_id)
		await _at_rest_again(main)
		_fits(main, tall, "%s, all back" % named)
		main.free()


## [param class_id]'s hero back from the Old Crypt with the most it can bring and a purse with it.
static func _come_back(sim: Simulation, class_id: StringName) -> void:
	var id: int = hero_of(sim.party, class_id).id
	var most: int = 0
	set_level(sim.party.hero(id), Hero.LEVEL_CAP)
	for area: StringName in Content.area_ids():
		most = maxi(most, sim.gathering.haul_for(id, LONG_TRIP, area))
	sim.gathering.restore(id, CRYPT, LONG_TRIP, 0, most, true, &"purse", 240)


## The panel open for the first hero beside in each row in turn, home for it if [param home].
func _each_panel_fits(main: Main, tall: float, what: String, home: bool = false) -> void:
	var tab: RosterTab = main.hud.shop.heroes
	for area: StringName in Content.area_ids():
		main.simulation.expedition.travel.open[area] = true
	for row: RosterRow in tab.rows:
		if row.beside.is_empty():
			continue
		var card: RosterCard = row.beside[0]
		if home:
			give_trip(main.simulation, card.class_id)
			main.simulation.gathering.collect(card.hero_id)
			_frame(main)
			await _at_rest_again(main)
		row.beside[0].trip_button.pressed.emit()
		await _at_rest_again(main)
		assert_true(tab.trip_panel.is_visible_in_tree(), "%s: setup: the panel" % what)
		_fits(main, tall, "%s, sending the %s" % [what, card.class_id])
		tab.close_panel()
		await _at_rest_again(main)


## Nothing to scroll on [param main]'s Heroes tab, its rows all [param tall], and every word, button
## and picture on it whole, on its own card and clear of the rest.
func _fits(main: Main, tall: float, what: String) -> void:
	var shop: ShopWindow = main.hud.shop
	var bar: VScrollBar = shop.heroes_scroll.get_v_scroll_bar()
	assert_lte(bar.max_value, bar.page, "%s: nothing to scroll" % what)
	assert_false(bar.visible, "%s: no scroll bar" % what)
	var page: Rect2 = shop.heroes_scroll.get_global_rect()
	if shop.heroes.trip_panel.visible:
		var panel: Rect2 = shop.heroes.trip_panel.get_global_rect()
		assert_true(page.encloses(panel), "%s: the panel %s in %s" % [what, panel, page])
	for row: RosterRow in shop.heroes.rows:
		if not row.is_visible_in_tree():
			continue
		assert_eq(row.size.y, tall, "%s: the %s row's height" % [what, ROLE_WORDS[row.role]])
		assert_true(page.encloses(_stands_at(row)), "%s: the row in the page" % what)
		var role: Rect2 = _ink_rect(row.role_label)
		assert_true(_stands_at(row.going).encloses(role), "%s: '%s'" % [what, row.role_label.text])
		for part: Control in [row.going.picture_box, row.going.title_label, row.going.level_label]:
			assert_false(role.intersects(part.get_global_rect()), "%s: clear of %s" % [what, part])
		if row.hidden_label.is_visible_in_tree():
			var last: Control = row.beside[-1] if not row.beside.is_empty() else row.going
			var line: Rect2 = row.hidden_label.get_global_rect()
			assert_gt(line.position.x, _stands_at(last).end.x, "%s: who is out there, last" % what)
			assert_true(_stands_at(row).encloses(line), "%s: and in the row" % what)
		for card: RosterCard in [row.going] + row.beside:
			var at: Rect2 = _stands_at(card)
			assert_true(_stands_at(row).encloses(at), "%s: %s in its row" % [what, card.class_id])
			_clear_of_each_other(card, at, "%s: %s" % [what, card.class_id])
		for i: int in range(1, row.beside.size()):
			var before: Rect2 = _stands_at(row.beside[i - 1])
			assert_gte(
				_stands_at(row.beside[i]).position.x, before.end.x, "%s: side by side" % what
			)


## What shows on [param card] is inside [param at] and none of it lies on another part.
func _clear_of_each_other(card: RosterCard, at: Rect2, what: String) -> void:
	var parts: Dictionary[String, Rect2] = {}
	for label: Label in _shown_labels(card):
		if label.is_visible_in_tree() and not label.text.is_empty():
			parts["'%s'" % label.text] = _ink_rect(label)
	for node: Node in card.find_children("*", "Control", true, false):
		var part: Control = node as Control
		if not part.is_visible_in_tree():
			continue
		if part is UiButton or part is UiBadge or part is TextureRect or part == card.picture_box:
			parts[String(part.name)] = part.get_global_rect()
	assert_gte(parts.size(), 3, "%s: setup: its parts" % what)
	var names: Array[String] = parts.keys()
	for i: int in names.size():
		var part: Rect2 = parts[names[i]]
		assert_true(at.encloses(part), "%s: %s %s in %s" % [what, names[i], part, at])
		for j: int in range(i + 1, names.size()):
			var other: Rect2 = parts[names[j]]
			assert_false(part.intersects(other), "%s: %s on %s" % [what, names[i], names[j]])


# --- R8 ------------------------------------------------------------------------


## Of two of a role at camp, which no run can have yet, the measuring player sends the lower down
## first, once the hero in their spot is at the cap.
func test_r8_the_lower_of_two_goes_down_first() -> void:
	add_class_like(ROGUE, &"test_blade", "Blade")
	var sim := Simulation.new(1)
	var mage: Hero = bench_hero(sim, Content.hero_class(MAGE), 60)
	var blade: Hero = bench_hero(sim, Content.hero_class(&"test_blade"), 40)
	var tinker: Hero = bench_hero(sim, Content.hero_class(TINKER), 40)
	var player := RunPlayer.new(sim)
	player.rotates = true
	set_party_level(sim, 99)
	player.play(0)
	assert_eq(
		sim.roster.waiting(), [] as Array[int], "nobody going down is at the cap: no one goes"
	)
	set_level(sim.party.heroes[ROGUE_PLACE], Hero.LEVEL_CAP)
	player.play(0)
	assert_eq(sim.roster.waiting(), [blade.id] as Array[int], "the lower of the two, no one else")
	assert_false(RunPlayer.is_due(tinker, sim), "the Bard is not at the cap: the Tinker stays")
	_at_the_next_camp(sim)
	player.play(0)
	assert_eq(sim.roster.waiting(), [] as Array[int], "it climbs: the other waits its turn")
	set_level(blade, Hero.LEVEL_CAP)
	player.play(0)
	assert_eq(sim.roster.waiting(), [mage.id] as Array[int], "at the cap: then the other")
	_at_the_next_camp(sim)
	set_level(mage, Hero.LEVEL_CAP)
	player.play(0)
	assert_eq(sim.roster.waiting(), [] as Array[int], "all of the role at the cap: none goes again")


## The works send whom the rotation leaves at camp, and keep home who goes down next.
func test_r8_the_works_keep_home_who_goes_down_next() -> void:
	for rotating: bool in [false, true]:
		var sim := Simulation.new(1)
		var mage: int = bench_hero(sim, Content.hero_class(MAGE), 60).id
		var tinker: int = bench_hero(sim, Content.hero_class(TINKER), 60).id
		set_level(sim.party.heroes[ROGUE_PLACE], Hero.LEVEL_CAP)
		WorksPlayer.new(2.0, rotating, false, false, false).look(sim)
		sim.step()
		var kept: Gathering.State = Gathering.State.NONE if rotating else Gathering.State.OUT
		assert_eq(sim.gathering.state_of(mage), kept, "rotating %s: the Mage" % rotating)
		assert_eq(sim.gathering.state_of(tinker), Gathering.State.OUT, "and the Tinker is sent")


# --- R9 ------------------------------------------------------------------------


func test_r9_a_new_hero_needs_no_code() -> void:
	var newcomers: Array[StringName] = []
	for role: int in HeroClassDef.Role.values():
		var id := StringName("test_newcomer_%d" % role)
		add_class_like(Party.STARTING_CLASSES[role], id, "%s Two" % ROLE_WORDS[role])
		newcomers.append(id)
	var main: Main = await _heroes_on(ROOM_SMALL, [])
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	if _rows(main).is_empty():
		return
	for role: int in newcomers.size():
		var id: StringName = newcomers[role]
		var row: RosterRow = tab.rows[role]
		assert_has(ArtifactFinds._candidates(sim.party), id, "%s: a cache may hold it" % id)
		ArtifactFinds._find(sim.expedition, id, 1)
		_frame(main)
		await _at_rest_again(main)
		assert_eq(_beside(row), [id] as Array[StringName], "%s: found, in its role's row" % id)
		if row.beside.is_empty():
			return
		assert_not_null(row.beside[0].recruit_button, "%s: with its price" % id)
		_pay_for(sim, id)
		_frame(main, 0)
		await _at_rest_again(main)
		_click(main, row.beside[0].recruit_button)
		_frame(main)
		await _at_rest_again(main)
		assert_not_null(hero_of(sim.party, id), "%s: recruited" % id)
		_click(main, _card_named(tab, id).swap_button)
		_frame(main, 0)
	sim.expedition._start_rest()
	_frame(main)
	await _at_rest_again(main)
	assert_eq(_classes_of(sim.party.heroes), newcomers, "all four swapped in")
	for role: int in newcomers.size():
		assert_eq(tab.rows[role].going.class_id, newcomers[role], "in its row")
	var data: Dictionary = _through_json(sim.to_save())
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "saved")
	var loaded: Simulation = Simulation.from_save(data)
	assert_eq(_classes_of(loaded.party.heroes), newcomers, "and loaded")
	assert_true(_into_fight(main) != null, "and it fights on")
	main.free()
