extends HudFixture
## Spec 243, big numbers that read: the hero window's XP grouped in thousands and clear of what
## stands beside it, a Colony row's price whole or shortened but never cut up to five figures of
## each resource and 999 million gold, and a journal that scrolls a whole row at a time.

const SEED: int = 7
const ROOMS: Array[Vector2i] = [Vector2i(960, 540), Vector2i(1280, 720)]
## The resource prices R2 walks, each over every choice of resources short.
const EACH_PRICES: Array[int] = [999, 1000, 12_345, 99_999]
## The dearest gold R2 holds a Colony price to.
const MOST_GOLD: int = 999_999_999
const FORAGERS: StringName = &"foragers"
## A shortened count in a sentence: its figures and its unit.
const SHORTENED: String = "([0-9][0-9,.]*)([kM])\\b"


## Upgrades priced at [member gold] and [member each] of every resource for every rank, open,
## and never paid: a Colony row's words at any price the simulation may one day ask.
class PricedAt:
	extends Upgrades
	var gold: int = 0
	var each: int = 0
	## What a swap would take, when one covers what is short: then the rank can be paid.
	var paid: Dictionary[StringName, int] = {}

	func cost(_id: StringName) -> int:
		return gold

	func resource_cost(_id: StringName) -> int:
		return each

	func can_pay(_id: StringName, _party: Party) -> bool:
		return not paid.is_empty()

	func has_resource_for(_id: StringName, _party: Party) -> bool:
		return not paid.is_empty()

	func payment(_id: StringName, _party: Party) -> Dictionary[StringName, int]:
		return paid

	func is_open(_id: StringName) -> bool:
		return true


# --- R1 ------------------------------------------------------------------------


## The XP line [param hero] should show: its numbers grouped in thousands.
static func _grouped_xp(hero: Hero) -> String:
	var floor_xp: int = Hero.xp_for_level(hero.level)
	var next_xp: int = Hero.xp_for_level(hero.level + 1)
	return (
		"%s / %s to level %d"
		% [
			UiFormat.group_thousands(hero.xp - floor_xp),
			UiFormat.group_thousands(next_xp - floor_xp),
			hero.level + 1
		]
	)


func test_r1_xp_in_thousands() -> void:
	for room: Vector2i in ROOMS:
		var sim := Simulation.new(SEED)
		_make_hud(sim, true, room, true)
		var hero: Hero = sim.party.heroes[0]
		var shown: HeroWindow = _open(hero.id)
		var line: Label = shown.readout.label(&"xp")
		var caption: Label = _caption_of(shown)
		assert_not_null(caption, "%s: the XP caption" % room)
		if caption == null:
			return
		# The words at levels 1, 24 and 99.
		for level: int in [1, 24, 99]:
			set_level_keeping_health(hero, level)
			hero.xp += (Hero.xp_for_level(level + 1) - hero.xp) / 2
			shown.advance(STEP)
			assert_eq(shown.readout.line(&"xp"), _grouped_xp(hero), "level %d" % level)
		assert_string_contains(shown.readout.line(&"xp"), ",", "setup: level 99 has thousands")
		assert_string_contains(
			shown.readout.line(&"xp"),
			" / %s " % UiFormat.group_thousands(Hero.xp_for_level(100) - Hero.xp_for_level(99)),
			"the span grouped"
		)
		# At the cap as today.
		set_level_keeping_health(hero, Hero.LEVEL_CAP)
		shown.advance(STEP)
		assert_eq(shown.readout.line(&"xp"), HeroFrameView.LAST_LEVEL_WORDS, "at the cap")
		# The longest a hero can show, clear of the caption and inside the window.
		var widest: float = 0.0
		for level: int in range(1, Hero.LEVEL_CAP):
			for into_next: bool in [false, true]:
				set_level_keeping_health(hero, level)
				if into_next:
					hero.xp = Hero.xp_for_level(level + 1) - 1
				shown.advance(STEP)
				widest = maxf(widest, WindowText.ink(line))
				var left: float = line.position.x
				var caption_end: float = caption.position.x + WindowText.ink(caption)
				var what: String = "%s level %d '%s'" % [room, level, line.text]
				assert_gte(left - caption_end, float(UiText.SPACE_ADVANCE), "%s: after XP" % what)
				assert_lte(left + WindowText.ink(line), shown.content_width, "%s: inside" % what)
		gut.p("%s: the widest XP line inks %d of %d" % [room, widest, shown.content_width])
		_free_hud()


## The XP caption of [param shown]'s header.
static func _caption_of(shown: HeroWindow) -> Label:
	var found: Array[Label] = []
	_collect_labels(shown, found)
	for label: Label in found:
		if label.name == &"XpCaption":
			return label
	return null


# --- R2 ------------------------------------------------------------------------


## The count of what is short [param said] gives first, as a number: a shortened one read back
## ("12.4k" is 12,400); -1 when it has none shortened.
static func _shortened_value(said: String) -> int:
	var pattern := RegEx.create_from_string(SHORTENED)
	var found: RegExMatch = pattern.search(said)
	if found == null:
		return -1
	var unit: int = 1000 if found.get_string(2) == "k" else 1_000_000
	return roundi(found.get_string(1).replace(",", "").to_float() * unit)


func test_r2_a_colony_price_past_999() -> void:
	var room: float = ShopRow.text_column(ShopRow.EACH_BUTTON_WIDE).size.x
	var ids: Array[StringName] = Content.resource_ids()
	# 226's walk: every choice of resources short, alike or not, the rest paying at three for one.
	for each: int in EACH_PRICES:
		for chosen: int in range(1, 1 << ids.size()):
			for alike: bool in [true, false]:
				var party := Party.new()
				var paid: Dictionary[StringName, int] = {}
				var short: int = 0
				for i: int in ids.size():
					if chosen & (1 << i):
						party.set_resource(ids[i], 0 if alike or short == 0 else 1)
						short += 1
					else:
						party.set_resource(ids[i], each * 10)
				for i: int in ids.size():
					if not chosen & (1 << i):
						paid[ids[i]] = each + each * short * 3
				var needs: String = ShopRow.needs_of_each(party, MOST_GOLD, each)
				assert_eq(ShopRow.fit_needs(needs, room), needs, "'%s' fits" % needs)
				_check_short_count(needs, each)
				if not paid.is_empty():
					var swap: String = ShopRow.swap_of_each(party, each, paid)
					assert_eq(ShopRow.fit_needs(swap, room), swap, "'%s' fits" % swap)
					_check_short_count(swap, each)
	# One resource short and one other paying alone, as a swap takes from the most spare first.
	for each: int in EACH_PRICES:
		for short_id: StringName in ids:
			for payer: StringName in ids:
				if payer == short_id:
					continue
				var paid: Dictionary[StringName, int] = _one_pays(each, short_id, payer)
				var swap: String = ShopRow.swap_of_each(_short_of_one(each, short_id), each, paid)
				assert_eq(ShopRow.fit_needs(swap, room), swap, "'%s' fits" % swap)
				_check_short_count(swap, each)
				if each < 1000:
					var said: String = " %d %s" % [each, ResourceIcon.plural(short_id)]
					assert_string_contains(swap, said, "999 short reads as today")
	# Short of gold alone, up to 999 million: whole, or rounded up.
	var rich := Party.new()
	for id: StringName in ids:
		rich.set_resource(id, 100_000)
	for gold: int in [999, 1000, 12_345, 99_999, 999_999, 12_345_678, MOST_GOLD]:
		var said: String = ShopRow.needs_of_each(rich, gold, 0)
		assert_eq(ShopRow.fit_needs(said, room), said, "'%s' fits" % said)
		_check_short_count(said, gold)
	# Below 1,000 as today.
	var poor := Party.new()
	assert_eq(ShopRow.needs_of_each(poor, 0, 999), "Needs 999 more of four resources", "999")
	assert_eq(ShopRow.needs_of_each(rich, 999, 0), "Needs 999 more gold", "999 gold")
	# On a row at both rooms: the line whole, the button's words inside it, the card whole.
	for ui_room: Vector2i in ROOMS:
		var sim := Simulation.new(SEED)
		var priced := PricedAt.new()
		sim.upgrades = priced
		_make_hud(sim, true, ui_room, true)
		_ui.windows.open_window(ShopWindow.ID)
		_hud.shop.set_page(ShopWindow.Page.COLONY)
		var row: ShopRow = Shelves.row_of(_hud.shop, FORAGERS)
		for each: int in EACH_PRICES:
			for gold: int in [999, 12_345, 4_567_890, MOST_GOLD]:
				priced.gold = gold
				priced.each = each
				sim.party.gold = 0
				for id: StringName in ids:
					sim.party.set_resource(id, 0)
				_hud.shop.advance(0.0)
				await _frames()
				var what: String = "%s, %d gold + %d each" % [ui_room, gold, each]
				var line: String = row.needs_label.text
				assert_false(line.is_empty(), "%s: a Needs line" % what)
				assert_false(line.ends_with(ShopRow.CUT), "%s: '%s' not cut" % [what, line])
				assert_eq(line, ShopRow.needs_of_each(sim.party, gold, each), "%s: whole" % what)
				_check_short_count(line, each)
				var button: UiButton = row.buy_button
				assert_true(button.visible, "%s: the button shows" % what)
				assert_eq(button.size.x, float(ShopRow.EACH_BUTTON_WIDE), "%s: no wider" % what)
				var inside := Rect2(Vector2.ONE, button.size - Vector2(2, 2))
				var ink: Rect2 = button.name_rect()
				assert_true(inside.encloses(ink), "%s: '%s' %s inside" % [what, button.text, ink])
				var icons: Rect2 = button.icon_rect()
				assert_true(inside.encloses(icons), "%s: the icons inside" % what)
				assert_lt(ink.end.x, icons.position.x, "%s: the icons after the words" % what)
				var tip: String = row.tip_text(sim)
				assert_string_contains(tip, "%s gold" % UiFormat.group_thousands(gold), what)
				assert_string_contains(
					tip, "%s of each resource" % UiFormat.group_thousands(each), what
				)
				assert_string_contains(
					tip,
					"%s more %s" % [UiFormat.group_thousands(each), ResourceIcon.plural(ids[0])]
				)
		# A swap on the row: its line whole, the card naming the payer and its whole count.
		for each: int in EACH_PRICES:
			var short_id: StringName = ids[1]
			var payer: StringName = ids[2]
			priced.gold = 1000
			priced.each = each
			priced.paid = _one_pays(each, short_id, payer)
			var held: Party = _short_of_one(each, short_id)
			sim.party.gold = 1000
			for id: StringName in ids:
				sim.party.set_resource(id, held.resource(id))
			_hud.shop.advance(0.0)
			await _frames()
			var what: String = "%s, a swap at %d each" % [ui_room, each]
			var line: String = row.needs_label.text
			assert_eq(
				line, ShopRow.swap_of_each(sim.party, each, priced.paid), "%s: the swap" % what
			)
			assert_false(line.ends_with(ShopRow.CUT), "%s: '%s' not cut" % [what, line])
			var over: int = priced.paid[payer] - each
			var tip: String = row.tip_text(sim)
			assert_string_contains(
				tip,
				"a swap pays %s %s" % [UiFormat.group_thousands(over), ResourceIcon.plural(payer)],
				"%s: the card names the payer whole" % what
			)
		priced.paid = {}
		_free_hud()


## A party short of all [param each] of [param short_id] and holding exactly [param each] of every
## other resource, but [param short_id]'s payer, which has plenty.
static func _short_of_one(each: int, short_id: StringName) -> Party:
	var party := Party.new()
	for id: StringName in Content.resource_ids():
		party.set_resource(id, 0 if id == short_id else each * 10)
	return party


## What a swap takes for [param each] of every resource when [param short_id] has none and
## [param payer] alone pays four for one.
static func _one_pays(
	each: int, short_id: StringName, payer: StringName
) -> Dictionary[StringName, int]:
	var paid: Dictionary[StringName, int] = {}
	for id: StringName in Content.resource_ids():
		if id != short_id:
			paid[id] = each
	paid[payer] = each + each * 4
	return paid


## Asserts [param said]'s first shortened count, if any, is no less than [param most]: bringing
## what the line says is always enough.
func _check_short_count(said: String, most: int) -> void:
	var shortened: int = _shortened_value(said)
	if shortened >= 0:
		assert_gte(shortened, most, "'%s' rounds %d up" % [said, most])


# --- R3 ------------------------------------------------------------------------


func test_r3_the_journal_cuts_no_row() -> void:
	for room: Vector2i in ROOMS:
		var sim := Simulation.new(SEED)
		_make_hud(sim, true, room, true)
		for i: int in 60:
			_hud.journal.write("Line number %d" % i)
		_ui.windows.open_window(UiRoot.JOURNAL)
		var holder: UiWindow = _ui.windows.window(UiRoot.JOURNAL)
		var view: JournalView = holder.content as JournalView
		view.refresh()
		await _frames()
		await _frames()
		var scroll: ScrollContainer = view.scroll
		var pitch: float = view.row(1).position.y - view.row(0).position.y
		var row_tall: float = view.row(0).size.y
		var tall: float = scroll.size.y
		assert_eq(
			fmod(tall + pitch - row_tall, pitch), 0.0, "%s: %d tall, whole rows" % [room, tall]
		)
		# As tall as it may be, less under a row.
		var bar_top: float = _ui.bar.rect_in(_ui.room()).position.y - HudFrame.FRAME_GAP
		var foot: float = holder.get_rect().end.y
		assert_lte(foot, bar_top, "%s: no taller than today" % room)
		assert_gt(foot, bar_top - pitch, "%s: nor shorter by a row" % room)
		# Each turn of the wheel, down to the end and back, leaves whole rows at both edges.
		_ui.windows.raise(holder)
		var at: Vector2 = _ui.ui_to_world(scroll.get_global_rect().get_center())
		mouse_move(at)
		var turns: int = 0
		for button: MouseButton in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			var last: int = -1
			while scroll.scroll_vertical != last and turns < 200:
				last = scroll.scroll_vertical
				mouse_button(at, true, button)
				mouse_button(at, false, button)
				await _frames()
				turns += 1
				_check_edges(view, "%s turn %d" % [room, turns])
			var end: int = 0 if button == MOUSE_BUTTON_WHEEL_UP else _scroll_end(scroll)
			assert_eq(scroll.scroll_vertical, end, "%s: the wheel reaches the end" % room)
		assert_gt(turns, 4, "%s: the wheel turned through the list" % room)
		# A touchpad's quarter turns add up: a row once they make one, three for four of them.
		var moved: Array[int] = []
		for i: int in 4:
			_wheel_part(at, 0.25)
			await _frames()
			moved.append(scroll.scroll_vertical)
		var row_step: int = int(pitch)
		assert_eq(moved, [0, row_step, 2 * row_step, 3 * row_step], "%s: parts of a turn" % room)
		_check_edges(view, "%s after a touchpad" % room)
		scroll.scroll_vertical = 0
		# Dragging the bar is free; the next turn lines the rows up again.
		scroll.scroll_vertical = int(pitch) + 5
		await _frames()
		assert_eq(scroll.scroll_vertical, int(pitch) + 5, "%s: the bar left where dragged" % room)
		mouse_button(at, true, MOUSE_BUTTON_WHEEL_DOWN)
		mouse_button(at, false, MOUSE_BUTTON_WHEEL_DOWN)
		await _frames()
		assert_gt(scroll.scroll_vertical, int(pitch) + 5, "%s: the wheel moved on" % room)
		_check_edges(view, "%s after a drag" % room)
		_free_hud()
	# A journal that fits without scrolling is as tall as its rows.
	_make_hud(Simulation.new(SEED), true, ROOMS[0], true)
	_hud.journal.write("First")
	_hud.journal.write("Second")
	_hud.journal.write("Third")
	_ui.windows.open_window(UiRoot.JOURNAL)
	var few: JournalView = _ui.windows.window(UiRoot.JOURNAL).content as JournalView
	few.refresh()
	await _frames()
	await _frames()
	var lines: Control = few.scroll.get_child(0) as Control
	assert_eq(few.scroll.size.y, lines.get_combined_minimum_size().y, "three entries as before")
	assert_eq(few.scroll.size.y, few.row(2).get_rect().end.y, "to the third's foot")


## A part [param factor] of a turn down of the mouse wheel at [param at], as a touchpad sends.
func _wheel_part(at: Vector2, factor: float) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_DOWN
		event.pressed = pressed
		event.factor = factor
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


## The farthest [param scroll] goes.
static func _scroll_end(scroll: ScrollContainer) -> int:
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	return int(bar.max_value - bar.page)


## Asserts a row of [param view] starts at its scroll's top edge and one ends at its foot.
func _check_edges(view: JournalView, what: String) -> void:
	var shown: Rect2 = view.scroll.get_global_rect()
	var top: bool = false
	var foot: bool = false
	for i: int in Journal.CAPACITY:
		var rect: Rect2 = view.row(i).get_global_rect()
		top = top or is_equal_approx(rect.position.y, shown.position.y)
		foot = foot or is_equal_approx(rect.end.y, shown.end.y)
	assert_true(top, "%s: a whole row at the top" % what)
	assert_true(foot, "%s: a whole row at the foot" % what)


## Frees the HUD, the world and the UI layer this test built, for the next room.
func _free_hud() -> void:
	for made: Node in [_ui, _hud, _world, _fx]:
		if is_instance_valid(made):
			var holder: Node = made.get_parent()
			if holder is CanvasLayer and holder != self:
				holder.queue_free()
			made.queue_free()
