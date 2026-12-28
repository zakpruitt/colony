class_name RosterFixture
extends CampFixture
## A test of the Camp window's Heroes tab ([RosterTab]): its rows and cards on the main scene, found
## by class, read as the player reads them, and held to fit whatever they say ([method _fits]).

const ROLE_WORDS: Array[String] = ["Tank", "Damage", "Support", "Healer"]
## The names of the classes a test makes to stand three beside the one going down.
const NAMES: Array[String] = ["Clockmaker", "Shellback", "Enforcer"]
## Real seconds left whose words are the widest a trip has, and the line they make.
const LONGEST: float = 39540.0
const LONGEST_TRIP: String = "In the Old Crypt, back in 10 h 59 min"
const CRYPT: StringName = &"old_crypt"
const LONG_TRIP: StringName = &"long_trip"


## Everyone in the data that no new game starts with, in the order the game lists its classes.
static func _others() -> Array[StringName]:
	return Content.hero_class_ids().filter(
		func(id: StringName) -> bool: return not Party.STARTING_CLASSES.has(id)
	)


## Classes of this test's own, so that every role has three heroes beside the one going down.
func _three_beside_each() -> void:
	for role: int in HeroClassDef.Role.values():
		var others: int = -1
		for class_id: StringName in classes_in_play():
			others += 1 if Content.hero_class(class_id).role == role else 0
		assert_lte(others, RosterRow.PLACES, "%s: room for all the game has" % ROLE_WORDS[role])
		for i: int in range(others, RosterRow.PLACES):
			var id := StringName("test_%d_%d" % [role, i])
			add_class_like(Party.STARTING_CLASSES[role], id, NAMES[i])


## [param main] shown as it stands now, with every burst over and its card at rest.
func _at_rest_again(main: Main) -> void:
	main.ui.moment.advance(UiMoment.BURST_SECONDS + 1.0)
	await _play_still(main)


## Where [param part] stands on the layer, without the swell a burst gives it.
static func _stands_at(part: Control) -> Rect2:
	return Rect2((part.get_parent() as Control).global_position + part.position, part.size)


## Where each class's card stands.
static func _card_places(tab: RosterTab) -> Dictionary[StringName, Rect2]:
	var places: Dictionary[StringName, Rect2] = {}
	for row: RosterRow in tab.rows:
		for card: RosterCard in [row.going] + row.beside:
			places[card.class_id] = _stands_at(card)
	return places


## The classes of the cards beside the one going down in [param row], from the left.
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


## [param class_id]'s hero back from [constant CRYPT] with the most it can bring and a purse.
static func _come_back(sim: Simulation, class_id: StringName) -> void:
	var id: int = hero_of(sim.party, class_id).id
	var most: int = 0
	set_level(sim.party.hero(id), Hero.LEVEL_CAP)
	for area: StringName in Content.area_ids():
		most = maxi(most, sim.gathering.haul_for(id, LONG_TRIP, area))
	sim.gathering.restore(id, CRYPT, LONG_TRIP, 0, most, true, &"purse", 240)


## Everybody at [param main]'s camp out with the longest words and back with the longest, as many at
## a time as there are packs: the tab fits each time, and no card leaves its place.
func _out_and_back_fit(main: Main, tall: float, what: String) -> void:
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	var stood: Dictionary[StringName, Rect2] = _card_places(tab)
	var ids: Array[StringName] = []
	for hero: Hero in sim.party.bench:
		ids.append(hero.class_id)
	for first: int in range(0, ids.size(), Gathering.PACKS):
		var going: Array[StringName] = ids.slice(first, first + Gathering.PACKS)
		for class_id: StringName in going:
			give_trip(sim, class_id, GamePace.ticks_in(LONGEST), CRYPT)
		await _at_rest_again(main)
		for class_id: StringName in going:
			var out: RosterCard = _card_named(tab, class_id)
			assert_eq(out.trip_label.text, LONGEST_TRIP, "%s, %s: on one line" % [what, class_id])
			assert_gte(out.progress, 0.0, "%s, %s: its bar" % [what, class_id])
		_fits(main, tall, "%s, out: %s" % [what, going])
		assert_eq(_card_places(tab), stood, "%s, out: no card moves" % what)
		for class_id: StringName in going:
			_come_back(sim, class_id)
		await _at_rest_again(main)
		_fits(main, tall, "%s, back: %s" % [what, going])
		assert_eq(_card_places(tab), stood, "%s, back: no card moves" % what)
		for class_id: StringName in going:
			sim.gathering.collect(hero_of(sim.party, class_id).id)
		_frame(main)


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


## [param out] of the three packs are taken, says the line beside [code]At Camp[/code] of
## [param tab], on the heading's own line, before its hairline.
func _count_said(tab: RosterTab, out: int, room: Vector2i) -> void:
	var said: Array[Label] = _shown_labels(tab.bench_heading.get_parent()).filter(
		func(label: Label) -> bool: return label != tab.bench_heading
	)
	var words: String = "%d of 3 out" % out
	assert_eq(said.size(), 1, "%s: one line beside the heading" % room)
	if said.size() != 1:
		return
	assert_eq(said[0].text, words, "%s: how many are out" % room)
	assert_true(said[0].is_visible_in_tree(), "%s: %s, shown" % [room, words])
	var heading: Rect2 = _ink_rect(tab.bench_heading)
	var line: Rect2 = _ink_rect(said[0])
	assert_gt(line.position.x, heading.end.x, "%s: beside it" % room)
	assert_almost_eq(line.end.y, heading.end.y, 1.0, "%s: on its line" % room)
	assert_gt(tab.rule_after(tab.bench_heading).global_position.x, line.end.x, "before its line")


## Beside the one going down in each row of [param tab] stand all the others of its role, no more
## than there is room for, in the order the game lists its classes.
func _listed(tab: RosterTab, what: String) -> void:
	for row: RosterRow in tab.rows:
		var stand: Array[StringName] = _beside(row)
		var listed: Array[StringName] = _others().filter(
			func(id: StringName) -> bool: return Content.hero_class(id).role == row.role
		)
		assert_eq(stand, listed, "%s: beside the %s" % [what, ROLE_WORDS[row.role]])
		assert_lte(stand.size(), RosterRow.PLACES, "%s: room for them" % what)


## The first class of each role still hidden in [param sim]'s colony.
static func _next_of_each(sim: Simulation) -> Array[StringName]:
	var next: Array[StringName] = []
	for role: int in HeroClassDef.Role.values():
		for class_id: StringName in Content.hero_class_ids():
			if Content.hero_class(class_id).role == role and sim.roster.is_hidden(class_id):
				next.append(class_id)
				break
	return next
