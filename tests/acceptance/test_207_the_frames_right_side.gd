extends "res://tests/acceptance/frame_062_test_base.gd"
## Acceptance tests for specs/207-the-frames-right-side/spec.md: a one-line purse whose counts
## roll, and a stage list that is a spine with ticks, in both rooms.

## Frames an idle screen is watched for: two seconds at 60 a second.
const WATCHED_FRAMES: int = 120
## Real seconds the screen is left to settle before it is watched.
const SETTLE_SECONDS: float = 0.6
## A count of five characters once shortened ("12.3k").
const FIVE_DIGITS: int = 12_345
## A guardian's name far too long for the list.
const LONG_NAME: String = "The Most Terribly Enormous Slime King Of All The Hollows"

# --- Helpers -------------------------------------------------------------------


## The colour the list last drew [param kind] in, magenta for none.
func _list_colour(list: StageList, kind: StringName) -> Color:
	var found: Color = list.drawn_colours.get(kind, Color.MAGENTA)
	return found


## The rectangles the list last drew as [param kind].
func _list_drawn(list: StageList, kind: StringName) -> Array:
	var found: Array = list.drawn.get(kind, [])
	return found


## The rectangles the list last drew as [param kind] on the row of [param depth].
func _on_row(list: StageList, kind: StringName, depth: int) -> Array[Rect2]:
	var row: Rect2 = list.layout.rung_rect(depth)
	var found: Array[Rect2] = []
	for rect: Rect2 in _list_drawn(list, kind):
		if row.encloses(rect):
			found.append(rect)
	return found


## The label of the row of [param depth] on [param list].
func _number_label(list: StageList, depth: int) -> Label:
	for node: Node in list.find_children("Number*", "Label", true, false):
		var label: Label = node as Label
		if label.visible and label.text == str(depth):
			return label
	return null


## The ink of the number of [param depth], in the list's own pixels.
func _number_box(list: StageList, depth: int) -> Rect2:
	var label: Label = _number_label(list, depth)
	var at: Vector2 = label.get_global_rect().position - list.get_global_rect().position
	var bold: bool = label.get_theme_font(&"font") == UiText.font(true)
	return Rect2(at, Vector2(FrameInk.of(label.text, bold), UiText.LINE_HEIGHT))


## The middle of the row of [param depth] on [param list], in UI pixels.
func _middle_of(list: StageList, depth: int) -> Vector2:
	return list.get_global_rect().position + list.layout.rung_rect(depth).get_center()


## The spine's column, in the list's own pixels.
func _spine_x(list: StageList) -> float:
	var spines: Array = _list_drawn(list, &"spine")
	return (spines[0] as Rect2).position.x if spines.size() == 1 else -1.0


## Counts the draws of [param control] from now on, in the one place of the array returned.
func _draws_of(control: Control) -> Array[int]:
	var count: Array[int] = [0]
	control.draw.connect(func() -> void: count[0] += 1)
	return count


## Gold and every resource at [param count], all shown at once.
func _rich(main: Main, count: int) -> void:
	var sim: Simulation = main.simulation
	sim.party.gold = count
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, count)
	main.effects.coin_collected.emit(count)
	main.hud.purse.catch_up()
	main.hud.advance(Purse.LAND_SECONDS + STEP)


## The gaps between the purse's entries: from each count's ink to the next icon.
func _gaps(purse: Purse) -> Array[float]:
	var gaps: Array[float] = []
	var ends: float = purse.gold_label.position.x + FrameInk.of(purse.gold_label.text, true)
	for id: StringName in purse.shown_ids():
		gaps.append(purse.icons[id].position.x - ends)
		ends = purse.labels[id].position.x + FrameInk.of(purse.labels[id].text)
	return gaps


# --- R1 ------------------------------------------------------------------------


func test_r1_the_purse_is_one_line() -> void:
	assert_eq(Purse.HEIGHT, 24.0, "the purse is 24 tall")
	assert_eq(Content.resource_ids().size(), 4, "four resources today")
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var purse: Purse = hud.purse
		var what: String = "%s" % room
		_rich(main, FIVE_DIGITS)
		assert_eq(purse.shown_ids().size(), 4, "%s: every resource shown" % what)
		assert_eq(purse.theme_type_variation, UiTheme.FRAME, "%s: on a frame plate" % what)
		assert_eq(purse.size.y, Purse.HEIGHT, "%s: 24 tall" % what)
		# One row: every icon 4 below the top and 4 above the foot, left to right.
		var icons: Array[TextureRect] = [purse.coin_icon]
		var labels: Array[Label] = [purse.gold_label]
		for id: StringName in purse.shown_ids():
			icons.append(purse.icons[id])
			labels.append(purse.labels[id])
		var x: float = -1.0
		for i: int in icons.size():
			assert_eq(icons[i].position.y, 4.0, "%s: icon %d 4 from the top" % [what, i])
			assert_eq(icons[i].size, Vector2(16, 16), "%s: icon %d 16 square" % [what, i])
			assert_eq(labels[i].position.y, labels[0].position.y, "%s: count %d level" % [what, i])
			assert_gt(icons[i].position.x, x, "%s: entry %d after the one before" % [what, i])
			assert_gt(labels[i].position.x, icons[i].position.x, "%s: count after icon" % what)
			x = labels[i].position.x
		assert_eq(purse.coin_icon.position.x, Purse.PAD, "%s: PAD at the left" % what)
		var last: Label = labels[labels.size() - 1]
		var end: float = last.position.x + FrameInk.of(last.text)
		assert_eq(purse.size.x, ceilf(end + Purse.PAD), "%s: PAD at the right" % what)
		# Colours, weights and the shortened counts.
		assert_eq(purse.gold_label.text, "12.3k", "%s: gold shortened" % what)
		assert_eq(_colour(purse.gold_label), UiColours.colour(&"gold"), "%s: gold gold" % what)
		assert_eq(_font_of(purse.gold_label), UiText.font(true), "%s: gold bold" % what)
		for id: StringName in purse.shown_ids():
			var count: Label = purse.labels[id]
			assert_eq(count.text, "12.3k", "%s: %s shortened" % [what, id])
			assert_eq(_colour(count), UiColours.colour(&"bone"), "%s: %s bone" % [what, id])
			assert_eq(_font_of(count), UiText.font(), "%s: %s plain" % [what, id])
		# A coin landing: gold_hot, the coin lifted a pixel.
		var rest_y: float = purse.coin_icon.position.y
		main.simulation.party.gold += 1
		main.effects.coin_collected.emit(1)
		hud.advance(0.0)
		assert_eq(_colour(purse.gold_label), UiColours.colour(&"gold_hot"), "%s: hot" % what)
		assert_eq(purse.coin_icon.position.y, rest_y - 1.0, "%s: lifted a pixel" % what)
		hud.advance(Purse.LAND_SECONDS + STEP)
		assert_eq(purse.coin_icon.position.y, rest_y, "%s: and down again" % what)
		# A resource the purse shows none of yet is faint.
		var first: StringName = Content.resource_ids()[0]
		main.simulation.party.set_resource(first, 0)
		purse.catch_up()
		hud.advance(STEP)
		main.simulation.party.set_resource(first, 3)
		hud.advance(STEP)
		assert_eq(purse.shown(first), 0, "%s: none shown yet" % what)
		assert_eq(_colour(purse.labels[first]), UiColours.colour(&"faint"), "%s: faint" % what)
		_rich(main, FIVE_DIGITS)
		# No overlap with a guardian standing.
		assert_true(_guardian_fight(main), "%s: a guardian fight" % what)
		_rich(main, FIVE_DIGITS)
		hud.fit_frame(room)
		hud.advance(STEP)
		var place: Rect2 = hud.place_panel.get_global_rect()
		var boss: Rect2 = hud.boss_bar.get_global_rect()
		var bag: Rect2 = purse.get_global_rect()
		assert_true(hud.boss_bar.visible, "%s: the boss bar is up" % what)
		assert_false(place.intersects(boss), "%s: place clear of the boss bar" % what)
		assert_false(boss.intersects(bag), "%s: the boss bar clear of the purse" % what)
		assert_false(place.intersects(bag), "%s: place clear of the purse" % what)
		for gap: float in _gaps(purse):
			assert_eq(gap, Purse.ENTRY_GAP, "%s: 8 between entries with room" % what)
		# Too little room: the gaps narrow, never below 4 (the HUD gives it its room again as it
		# lays the frame out, so it is asked here alone).
		var wide: float = purse.size.x
		purse.fit_within(wide - 6.0)
		assert_lte(purse.size.x, wide - 6.0, "%s: fits the room it is given" % what)
		for gap: float in _gaps(purse):
			assert_between(gap, 4.0, Purse.ENTRY_GAP - 1.0, "%s: a narrower gap" % what)
		var laid: int = purse.layouts
		purse.fit_within(wide - 100.0)
		hud._show_gold()
		assert_eq(purse.layouts - laid, 1, "%s: a new room laid out once" % what)
		for gap: float in _gaps(purse):
			assert_eq(gap, 4.0, "%s: never below 4" % what)
		main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_a_count_rolls() -> void:
	assert_eq(Purse.ROLL_SECONDS, 0.4, "a roll is 0.4 s")
	var main: Main = _main(ROOMS[0])
	var hud: Hud = main.hud
	var purse: Purse = hud.purse
	var sim: Simulation = main.simulation
	_rich(main, 5_000)
	assert_eq(hud.shown_gold(), 5_000, "the gold shown")
	# A purchase: the gold falls, the count rolls down, easing out.
	var laid: int = purse.layouts
	sim.party.gold = 3_000
	hud.advance(0.0)
	assert_eq(hud.shown_gold(), 5_000, "at 0 s the old gold")
	hud.advance(0.2)
	var mid: int = hud.shown_gold()
	assert_between(mid, 3_001, 3_999, "at 0.2 s past halfway, easing out: %d" % mid)
	assert_eq(purse.gold_label.text, UiFormat.short_count(mid), "the purse shows the roll")
	hud.advance(0.2)
	assert_eq(hud.shown_gold(), 3_000, "at 0.4 s the new gold")
	assert_eq(purse.layouts, laid, "a count of the same width lays nothing out")
	# Caught up after 3 s behind: it rolls up.
	sim.party.gold = 4_000
	for i: int in 3:
		hud.advance(1.0)
	assert_eq(hud.shown_gold(), 3_000, "at the catch-up, still the old gold")
	hud.advance(0.2)
	assert_between(hud.shown_gold(), 3_501, 3_999, "at 0.2 s past halfway")
	hud.advance(0.2)
	assert_eq(hud.shown_gold(), 4_000, "at 0.4 s the new gold")
	# A coin adds at once.
	sim.party.gold = 4_100
	main.effects.coin_collected.emit(100)
	assert_eq(hud.shown_gold(), 4_100, "a coin at once")
	# A coin landing mid-roll moves the roll with it, which still ends on the party's gold.
	sim.party.gold = 3_000
	hud.advance(0.0)
	hud.advance(Purse.ROLL_SECONDS)
	assert_eq(hud.shown_gold(), 3_000, "setup: rolled down to 3,000")
	sim.party.gold = 4_000
	for i: int in 3:
		hud.advance(1.0)
	hud.advance(0.2)
	assert_between(hud.shown_gold(), 3_001, 3_999, "setup: a roll under way")
	main.effects.coin_collected.emit(10)
	hud.advance(0.2)
	assert_eq(hud.shown_gold(), 4_000, "a coin mid-roll: at 0.4 s the party's gold")
	# On a roll down, too: nothing jumps down as it lands, and the roll ends on the gold.
	sim.party.gold = 2_000
	hud.advance(0.0)
	hud.advance(0.2)
	var falling: int = hud.shown_gold()
	assert_between(falling, 2_001, 3_999, "setup: a roll down under way")
	sim.party.gold = 2_010
	main.effects.coin_collected.emit(10)
	assert_gte(hud.shown_gold(), falling, "a coin on a roll down: nothing jumps down")
	hud.advance(0.2)
	assert_eq(hud.shown_gold(), 2_010, "a coin on a roll down: at 0.4 s the party's gold")
	# After a stall, at once.
	sim.party.gold = 1_000
	hud.advance(STEP)
	sim._tick += World.STALL_TICKS + 1
	hud.advance(STEP)
	assert_eq(hud.shown_gold(), 1_000, "at once after a stall")
	# A change of width lays the purse out again, once.
	sim.party.gold = 12_000
	main.effects.coin_collected.emit(11_000)
	hud.advance(Purse.LAND_SECONDS + STEP)
	laid = purse.layouts
	sim.party.gold = 9_000
	for i: int in 30:
		hud.advance(STEP)
	assert_eq(hud.shown_gold(), 9_000, "rolled down")
	assert_between(purse.layouts - laid, 1, 2, "laid out only as the width changed")
	# A resource rolls the same way.
	var id: StringName = Content.resource_ids()[0]
	sim.party.set_resource(id, 300)
	hud.advance(0.0)
	assert_eq(purse.shown(id), 5_000, "at 0 s the old count")
	hud.advance(0.2)
	assert_between(purse.shown(id), 301, 2_649, "at 0.2 s past halfway")
	assert_eq(purse.labels[id].text, UiFormat.short_count(purse.shown(id)), "shown")
	hud.advance(0.2)
	assert_eq(purse.shown(id), 300, "at 0.4 s the new count")
	sim.party.set_resource(id, 700)
	for i: int in 3:
		hud.advance(1.0)
	assert_eq(purse.shown(id), 300, "at the catch-up, still the old count")
	hud.advance(0.2)
	assert_between(purse.shown(id), 501, 699, "rolling up")
	main.effects.resource_effects.resource_collected.emit(0, 10)
	hud.advance(0.2)
	assert_eq(purse.shown(id), 700, "caught up, an icon landing mid-roll or not")
	sim.party.set_resource(id, 750)
	main.effects.resource_effects.resource_collected.emit(0, 50)
	assert_eq(purse.shown(id), 750, "an icon at once")
	sim.party.set_resource(id, 100)
	hud.advance(0.0)
	purse.catch_up()
	assert_eq(purse.shown(id), 100, "at once after a stall")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_no_heading_and_shorter_rows() -> void:
	assert_eq(StageList.PITCH, 20.0, "rows 20 tall")
	assert_eq(StageList.RUNGS, 12, "twelve of them")
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var list: StageList = hud.ladder
		var what: String = "%s" % room
		_situation(main, 8, 12, 4)
		hud.advance(1.0)
		await _frames()
		assert_null(list.find_child("Caption", true, false), "%s: no caption" % what)
		for label: Label in _shown_labels(list):
			assert_ne(
				label.text, PlaceText.area_name(main.simulation.expedition.place), "%s" % what
			)
		assert_eq(list.size.y, 248.0, "%s: 248 tall" % what)
		var top: int = floori(list.scroll.top)
		assert_eq(list.scroll.top, float(top), "%s: settled" % what)
		for i: int in StageList.RUNGS:
			assert_eq(
				list.layout.rung_rect(top + i),
				Rect2(0.0, 4.0 + i * 20.0, list.width(), 20.0),
				"%s: row %d" % [what, i]
			)
		var bag: Rect2 = hud.purse.get_global_rect()
		var rect: Rect2 = list.get_global_rect()
		assert_eq(rect.position.y, bag.end.y + HudFrame.FRAME_GAP, "%s: under the purse" % what)
		assert_eq(rect.end.x, bag.end.x, "%s: its right edge on the purse's" % what)
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_spine_with_ticks() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var list: StageList = hud.ladder
		var sim: Simulation = main.simulation
		var what: String = "%s" % room
		_situation(main, 3, 12, 2)
		sim.set_target_depth(4)
		sim.step()
		hud.advance(1.0)
		to_blink_whole()
		hud.advance(0.0)
		await _frames()
		# One spine, in edge.
		var spines: Array = _list_drawn(list, &"spine")
		assert_eq(spines.size(), 1, "%s: one spine" % what)
		var spine: Rect2 = spines[0] if spines.size() == 1 else Rect2()
		assert_eq(spine.size.x, 1.0, "%s: a line" % what)
		assert_gte(spine.size.y, StageList.RUNGS * StageList.PITCH, "%s: down the rows" % what)
		assert_eq(_list_colour(list, &"spine"), UiColours.colour(&"edge"), "%s: edge" % what)
		var x: float = _spine_x(list)
		var top: int = floori(list.scroll.top)
		var e: Expedition = sim.expedition
		for depth: int in range(top, top + StageList.RUNGS):
			var held: bool = depth <= e.last_stable_depth
			var ticks: Array[Rect2] = _on_row(list, &"held" if held else &"rung", depth)
			assert_eq(ticks.size(), 1, "%s: stage %d has one tick" % [what, depth])
			if ticks.size() != 1:
				continue
			var size: Vector2 = Vector2(8, 1) if held else Vector2(4, 1)
			assert_eq(ticks[0].size, size, "%s: stage %d's tick" % [what, depth])
			assert_between(x, ticks[0].position.x, ticks[0].end.x - 1.0, "%s: across" % what)
		assert_eq(_list_colour(list, &"held"), UiColours.colour(&"bone"), "%s: held" % what)
		assert_eq(_list_colour(list, &"rung"), UiColours.colour(&"faint"), "%s: other" % what)
		# The party's row: the diamond centred on the spine, its number bold bone.
		var diamond: Rect2 = list.layout.mark_rect(3, &"diamond")
		assert_eq(floorf(diamond.get_center().x), x, "%s: the diamond on the spine" % what)
		assert_eq(_list_colour(list, &"diamond"), UiColours.colour(&"gold"), "%s" % what)
		var party: Label = _number_label(list, 3)
		assert_eq(_colour(party), UiColours.colour(&"bone"), "%s: the party's bone" % what)
		assert_eq(_font_of(party), UiText.font(true), "%s: and bold" % what)
		# The target's row: bold bone, the gold arrow left of the number.
		var target: Label = _number_label(list, 4)
		assert_eq(_colour(target), UiColours.colour(&"bone"), "%s: the target's bone" % what)
		assert_eq(_font_of(target), UiText.font(true), "%s: and bold" % what)
		var arrows: Array[Rect2] = _on_row(list, &"arrow", 4)
		assert_gt(arrows.size(), 0, "%s: the target's arrow" % what)
		for arrow: Rect2 in arrows:
			assert_lte(arrow.end.x, _number_box(list, 4).position.x, "%s: left of it" % what)
		assert_eq(_list_colour(list, &"arrow"), UiColours.colour(&"gold"), "%s" % what)
		# Any other number plain: bone within reach, soft otherwise; a dangerous one ticked.
		var dangerous: int = 0
		for depth: int in range(top, top + StageList.RUNGS):
			if depth == 3 or depth == 4:
				continue
			var number: Label = _number_label(list, depth)
			var risk: DepthLadder.Risk = list.risk(depth)
			var colour: StringName = &"bone" if risk == DepthLadder.Risk.REACHABLE else &"soft"
			assert_eq(_colour(number), UiColours.colour(colour), "%s: %d's colour" % [what, depth])
			assert_eq(_font_of(number), UiText.font(), "%s: %d plain" % [what, depth])
			var ticked: Array[Rect2] = _on_row(list, &"tick", depth)
			if risk != DepthLadder.Risk.DANGEROUS:
				assert_eq(ticked.size(), 0, "%s: %d not ticked" % [what, depth])
				continue
			dangerous = depth
			assert_eq(ticked.size(), 1, "%s: %d ticked" % [what, depth])
			if ticked.size() == 1:
				assert_eq(ticked[0].size, Vector2(2, 9), "%s: 2x9" % what)
				var before: float = _number_box(list, depth).position.x
				assert_lte(ticked[0].end.x, before, "%s: before the number" % what)
		assert_gt(dangerous, 0, "%s: a dangerous stage on show" % what)
		assert_eq(_list_colour(list, &"tick"), UiColours.colour(&"bone"), "%s" % what)
		# A guardian's row: its skull and name right of the spine.
		var skulls: Array[Rect2] = _on_row(list, &"skull", GUARDIAN_DEPTH)
		assert_eq(skulls.size(), 1, "%s: the guardian's skull" % what)
		if skulls.size() == 1:
			assert_gt(skulls[0].position.x, x + 1.0, "%s: right of the spine" % what)
		var named: Label = _guardian_label(list, list.ladder.guardian_name(GUARDIAN_DEPTH))
		assert_not_null(named, "%s: the guardian named" % what)
		if named != null:
			var at: float = named.get_global_rect().position.x - list.get_global_rect().position.x
			assert_gt(at, skulls[0].end.x if skulls.size() == 1 else x, "%s: then" % what)
			var loud: bool = list.risk(GUARDIAN_DEPTH) == DepthLadder.Risk.DANGEROUS
			var shade: StringName = &"bone" if loud else &"soft"
			assert_eq(_colour(named), UiColours.colour(shade), "%s: the name's colour" % what)
		# Nothing frames a number.
		for kind: StringName in list.drawn:
			assert_false(String(kind).ends_with("_frame"), "%s: no %s" % [what, kind])
			if kind == &"hover" or kind == &"flash":
				continue
			for depth: int in range(top, top + StageList.RUNGS):
				var box: Rect2 = _number_box(list, depth)
				for rect: Rect2 in _list_drawn(list, kind):
					assert_false(rect.encloses(box), "%s: %s round %d" % [what, kind, depth])
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_as_wide_as_its_names() -> void:
	assert_eq(StageList.MAX_WIDTH, 150.0, "never wider than 150")
	var longest: float = 0.0
	for id: StringName in Content.area_ids():
		var guardian: MonsterDef = Content.monster(Content.area(id).guardian)
		longest = maxf(longest, FrameInk.of(guardian.display_name))
	var main: Main = _main(ROOMS[0])
	var list: StageList = main.hud.ladder
	var wanted: float = minf(StageList.NAME_X + longest + 6.0, StageList.MAX_WIDTH)
	assert_eq(list.width(), wanted, "as wide as the longest name needs")
	assert_eq(list.size.x, list.width(), "the list is that wide")
	assert_lt(list.width(), StageList.MAX_WIDTH, "narrower than it was")
	main.free()
	var king: MonsterDef = Content.monster(&"slime_king")
	var was: String = king.display_name
	king.display_name = LONG_NAME
	main = _main(ROOMS[0])
	list = main.hud.ladder
	_situation(main, 1, 6, 1)
	main.hud.advance(1.0)
	assert_eq(list.width(), StageList.MAX_WIDTH, "a long name capped at 150")
	var cut: Label = null
	for node: Node in list.find_children("Guardian*", "Label", true, false):
		var label: Label = node as Label
		if label.visible and label.text.ends_with("..."):
			cut = label
	assert_not_null(cut, "the long name cut with ...")
	if cut != null:
		assert_true(LONG_NAME.begins_with(cut.text.trim_suffix("...")), "its start kept")
		var at: float = cut.get_global_rect().position.x - list.get_global_rect().position.x
		assert_lte(at + FrameInk.of(cut.text), list.width() - 6.0, "inside the padding")
	king.display_name = was
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_what_it_did_it_does() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var sim: Simulation = main.simulation
		var list: StageList = hud.ladder
		var what: String = "%s" % room
		_situation(main, 1, 12, 1)
		await _frames()
		# A click asks for that target.
		_click_ui(main.ui, _middle_of(list, 3))
		hud.advance(STEP)
		sim.step()
		assert_eq(sim.expedition.target_depth, 3, "%s: a click on 3 targets it" % what)
		# The hover line, to the left of the list.
		_rest_at(main, _middle_of(list, 2), StageList.DELAY + 0.05)
		assert_false(list.hint_text().is_empty(), "%s: a line while resting" % what)
		assert_lt(list.hint.position.x + list.hint.size.x, 0.0, "%s: left of the list" % what)
		await _frames()
		assert_eq(_on_row(list, &"hover", 2).size(), 1, "%s: the row outlined" % what)
		# The wheel, and the arrow back: a quiet mark with no border.
		var middle: Vector2 = main.ui.ui_to_world(_middle_of(list, 4))
		mouse_move(middle)
		for i: int in 3:
			mouse_button(middle, true, MOUSE_BUTTON_WHEEL_DOWN)
			mouse_button(middle, false, MOUSE_BUTTON_WHEEL_DOWN)
		var before: float = list.layout.rung_rect(10).position.y
		hud.advance(STEP)
		assert_false(list.scroll.is_following(), "%s: the wheel scrolls away" % what)
		var moved: float = before - list.layout.rung_rect(10).position.y
		assert_between(moved, 0.01, StageList.PITCH - 0.01, "%s: smoothly" % what)
		hud.advance(1.0)
		await _frames()
		var arrow: Rect2 = list.layout.arrow_rect()
		assert_eq(arrow.size, Vector2(17, 10), "%s: the arrow back 17x10" % what)
		assert_true(Rect2(Vector2.ZERO, list.size).encloses(arrow), "%s: on the list" % what)
		assert_eq(_list_colour(list, &"return"), UiColours.colour(&"soft"), "%s" % what)
		for rect: Rect2 in _list_drawn(list, &"return"):
			var side: bool = rect.size.x == 1.0 and rect.size.y == arrow.size.y
			var lid: bool = rect.size.y == 1.0 and rect.size.x == arrow.size.x
			assert_false(side or lid, "%s: no border %s" % [what, rect])
		_click_ui(main.ui, list.get_global_rect().position + arrow.get_center())
		hud.advance(STEP)
		assert_true(list.scroll.is_following(), "%s: the arrow returns to the party" % what)
		# L hides and shows it.
		_press(main, KEY_L)
		assert_false(list.is_visible_in_tree(), "%s: L hides the list" % what)
		_press(main, KEY_L)
		assert_true(list.is_visible_in_tree(), "%s: L shows it" % what)
		# A goal's flash: a gold outline round the row, blinking.
		mouse_move(NOWHERE_WORLD)
		hud.advance(STEP)
		list.flash(2)
		await _frames()
		var lit: Array[Rect2] = _on_row(list, &"flash", 2)
		assert_eq(lit.size(), 1, "%s: the row outlined" % what)
		if lit.size() == 1:
			assert_eq(lit[0].size.x, list.width() - 2.0, "%s: round the row" % what)
		assert_eq(_list_colour(list, &"flash"), UiColours.colour(&"gold"), "%s" % what)
		hud.advance(StageList.BLINK_SECONDS / 2.0 + 0.01)
		await _frames()
		assert_eq(_on_row(list, &"flash", 2).size(), 0, "%s: then not: it blinks" % what)
		main.free()


func test_r6_a_click_on_a_name_under_the_arrow_targets_its_row() -> void:
	var king: MonsterDef = Content.monster(&"slime_king")
	var was: String = king.display_name
	king.display_name = LONG_NAME
	for up: bool in [true, false]:
		var main: Main = _main(ROOMS[0])
		var hud: Hud = main.hud
		var list: StageList = hud.ladder
		var way: String = "up" if up else "down"
		_situation(main, 1 if up else 40, 40, 1)
		# The guardian's row first when the party is above it, last when below.
		var guardian: int = 0
		for depth: int in range(2, 40):
			if not list.ladder.guardian_name(depth).is_empty():
				guardian = depth
				if up:
					break
		var top: int = guardian if up else guardian - StageList.RUNGS + 1
		list.scroll.by(top - list.scroll.first())
		hud.advance(1.0)
		assert_eq(list.scroll.first(), top, "%s: setup, the guardian's row at the edge" % way)
		assert_eq(list.scroll.points_up(), up, "%s: setup, the arrow points %s" % [way, way])
		var both: Rect2 = list.layout.arrow_rect().intersection(
			list.layout.mark_rect(guardian, &"name")
		)
		assert_true(both.has_area(), "%s: setup, the arrow's box over the name" % way)
		_click_ui(main.ui, list.get_global_rect().position + both.get_center())
		hud.advance(STEP)
		main.simulation.step()
		assert_eq(
			main.simulation.expedition.target_depth, guardian, "%s: the name's row targeted" % way
		)
		main.free()
	king.display_name = was


# --- R7 ------------------------------------------------------------------------


func test_r7_idle_draws_nothing() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var hud: Hud = main.hud
		var list: StageList = hud.ladder
		var what: String = "%s" % room
		_rich(main, FIVE_DIGITS)
		_situation(main, 3, 12, 2)  # dangerous stages on show, so a tick blinks
		hud.set_process(true)  # every frame as in play; only the simulation stands still
		await get_tree().create_timer(SETTLE_SECONDS).timeout
		# The count starts at a half's start, a frame after the drawers have seen it there.
		to_blink_whole()
		await _frames()
		var purse: Array[Control] = [hud.purse, hud.purse.gold_label, hud.purse.coin_icon]
		for id: StringName in Content.resource_ids():
			purse.append(hud.purse.labels[id])
			purse.append(hud.purse.icons[id])
		var purse_draws: Array[Array] = []
		for control: Control in purse:
			purse_draws.append(_draws_of(control))
		var layers: Array[Control] = [list]
		for child: Node in list.get_children():
			if child is Control and child != list.hint:
				layers.append(child as Control)
		var list_draws: Array[Array] = []
		for control: Control in layers:
			list_draws.append(_draws_of(control))
		var turns: int = 0
		var dim: bool = FramePiece.blink_dim()
		var bob: bool = list._bob_up
		for i: int in WATCHED_FRAMES:
			await get_tree().process_frame
			if FramePiece.blink_dim() != dim:
				dim = FramePiece.blink_dim()
				turns += 1
			if list._bob_up != bob:
				bob = list._bob_up
				turns += 1
		for i: int in purse.size():
			assert_eq(purse_draws[i][0] as int, 0, "%s: %s not drawn" % [what, purse[i].name])
		var drawn: int = 0
		for count: Array in list_draws:
			drawn += count[0] as int
		assert_lte(drawn, turns, "%s: the list only as it bobs and blinks" % what)
		assert_gt(turns, 0, "%s: it did bob" % what)
		main.free()
