extends WorksFixture
## Acceptance tests for specs/270-draughts-poured-and-seen/spec.md, one per requirement.
##
## The works and the draught running are given as a save would give them
## ([method Works.restore_workshop], [method Works.restore_material], [method Draughts.restore]);
## the main scene is played a frame at a time.

const APOTHECARY: StringName = &"apothecary"
const KILN: StringName = &"kiln"
const OLD_CRYPT: StringName = &"old_crypt"
const TONIC: StringName = &"tonic"
const DRAUGHTS: StringName = &"draughts"
const KEEN: StringName = &"keen_draught"
const STOUT: StringName = &"stout_draught"
const LUCKY: StringName = &"lucky_draught"
const WISE: StringName = &"wise_draught"
const NAMES: Array[String] = ["Keen draught", "Stout draught", "Lucky draught", "Wise draught"]
const GIVES: Array[String] = [
	"Damage and healing +10% for 2 h 40 min",
	"Maximum health +10% for 2 h 40 min",
	"Gold +5% for 2 h 40 min",
	"Experience +15% for 2 h 40 min",
]
## Each draught's colour, from the UI's list.
const COLOURS: Dictionary[StringName, StringName] = {
	KEEN: &"ember", STOUT: &"claypits_light", LUCKY: &"gold", WISE: &"mage"
}
## Each draught and the stat it raises, with how many Camp rows buy that stat. The rows that
## word [method Upgrades.bench_share], [method Upgrades.forage_bonus] and
## [method Upgrades.away_hours] are left alone: no draught raises those.
const RAISES: Array[Array] = [
	[KEEN, UpgradeDef.Stat.DAMAGE, 2],
	[STOUT, UpgradeDef.Stat.HEALTH, 2],
	[LUCKY, UpgradeDef.Stat.GOLD, 1],
	[WISE, UpgradeDef.Stat.XP, 1],
]
## A batch in hand no test plays through.
const BATCH_LONG: int = 1_000_000


## [param seconds] of real time, in ticks.
static func _real_ticks(seconds: float) -> int:
	return GamePace.ticks_in(seconds)


## [param main]'s Works tab open on the Draughts panel, the apothecary built, [param tonics] in
## the store.
func _draughts_open(main: Main, tonics: int) -> DraughtsPanel:
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(APOTHECARY, 1, 1, BATCH_LONG, 0)
	sim.works.restore_material(TONIC, tonics)
	var tab: WorksTab = await _open_tab(main)
	tab.choose(DRAUGHTS)
	_frame(main, 0)
	await _frames()
	return tab.draughts_panel()


# --- R1 ------------------------------------------------------------------------


func test_r1_on_the_works_tab() -> void:
	var main: Main = _works_game(ROOM_LARGE, [OLD_CRYPT])
	var sim: Simulation = main.simulation
	var tab: WorksTab = await _open_tab(main)
	assert_false(tab.works_offered().has(DRAUGHTS), "no Draughts before the apothecary is built")
	assert_false(_row_texts(tab).has("Draughts"), "no button")
	var panel: DraughtsPanel = await _draughts_open(main, 18)
	assert_eq(
		tab.works_offered(),
		[KILN, APOTHECARY, DRAUGHTS, &"elder_tree"] as Array[StringName],
		"after the workshops, before the great works"
	)
	var row: Array[String] = ["Kiln", "Apothecary", "Draughts", "The Elder Tree"]
	assert_eq(_row_texts(tab), row, "the row")
	assert_eq(tab.chosen(), DRAUGHTS, "chosen")
	assert_true(panel.is_visible_in_tree(), "its panel shows")
	_says(panel.heading, "Draughts", UiColours.BONE, "the heading")
	_says(panel.running_label, "None poured", UiColours.SOFT, "none running")
	assert_eq(panel.name_labels.size(), 4, "a row a draught")
	for i: int in 4:
		var id: StringName = Content.draught_ids()[i]
		assert_eq(panel.name_labels[i].text, NAMES[i], "%s: its name, in the data's order" % id)
		assert_eq(panel.gives_labels[i].text, GIVES[i], "%s: what it gives" % id)
		assert_eq(panel.pour_buttons[i].text, "12 tonics", "%s: its price" % id)
		assert_true(panel.pour_buttons[i].offers, "%s: gold, the store holds it" % id)
		assert_false(panel.pour_buttons[i].disabled, "%s: on" % id)
		assert_not_null(panel.pictures[i].texture, "%s: its picture" % id)
		assert_false(panel.needs_labels[i].is_visible_in_tree(), "%s: no needs line" % id)
		assert_eq(
			panel.name_labels[i].get_theme_font(&"font"), UiText.font(true), "%s: in bold" % id
		)
	_says(panel.store_label, "In store: 18 tonics", UiColours.BONE, "the store")
	assert_false(panel.ends_label.is_visible_in_tree(), "no warning with none running")
	# One running: its name and real time left, and the warning.
	sim.draughts.restore(KEEN, _real_ticks(72 * 60))
	_frame(main, 0)
	await _frames()
	_says(panel.running_label, "Keen draught, 1:12 left", UiColours.BONE, "one running")
	_says(panel.ends_label, "Pouring another ends the one running.", UiColours.SOFT, "the warning")
	assert_gt(
		panel.running_label.get_global_rect().position.x,
		panel.heading.get_global_rect().end.x,
		"at the heading's right"
	)
	# Short of the price: the button is off, the needs line under its row.
	sim.works.restore_material(TONIC, 2)
	_frame(main, 0)
	await _frames()
	for i: int in 4:
		assert_true(panel.pour_buttons[i].disabled, "short: off")
		assert_false(panel.pour_buttons[i].offers, "short: not gold")
		_says(panel.needs_labels[i], "Needs 10 more tonics", UiColours.SOFT, "the needs line")
		assert_gt(
			panel.needs_labels[i].get_global_rect().position.y,
			panel.pour_buttons[i].get_global_rect().position.y,
			"under its row"
		)
	_says(panel.store_label, "In store: 2 tonics", UiColours.BONE, "the store")


# --- R2 ------------------------------------------------------------------------


func test_r2_pouring() -> void:
	var main: Main = _works_game(ROOM_LARGE, [OLD_CRYPT])
	var sim: Simulation = main.simulation
	var panel: DraughtsPanel = await _draughts_open(main, 60)
	# None running: one press pours; two presses in a tick ask once.
	_click(main, panel.pour_buttons[0])
	_click(main, panel.pour_buttons[0])
	_frame(main, 1)
	assert_eq(sim.draughts.running(), KEEN, "one press pours")
	assert_eq(sim.works.material(TONIC), 48, "once")
	_frame(main, 0)
	await _frames()
	# One running: the first press asks, the second pours.
	_click(main, panel.pour_buttons[1])
	_frame(main, 1)
	assert_eq(panel.pour_buttons[1].text, "Pour over?", "the first press asks")
	assert_eq(sim.draughts.running(), KEEN, "and pours nothing")
	_click(main, panel.pour_buttons[1])
	_frame(main, 1)
	assert_eq(sim.draughts.running(), STOUT, "the second pours")
	assert_eq(sim.works.material(TONIC), 36, "paid")
	_frame(main, 0)
	assert_eq(panel.pour_buttons[1].text, "12 tonics", "worded as before")
	# 3 seconds put it back.
	_click(main, panel.pour_buttons[2])
	_frame(main, 0)
	assert_eq(panel.pour_buttons[2].text, "Pour over?", "asks")
	for i: int in 3:
		_frame(main, 0, 1.01)
	assert_eq(panel.pour_buttons[2].text, "12 tonics", "3 s on: back")
	_click(main, panel.pour_buttons[2])
	_frame(main, 1)
	assert_eq(sim.draughts.running(), STOUT, "a press after that asks again, and pours nothing")
	# Another button puts it back.
	_click(main, panel.pour_buttons[3])
	_frame(main, 0)
	assert_eq(panel.pour_buttons[2].text, "12 tonics", "another press: back")
	_frame(main, 1)
	assert_eq(sim.draughts.running(), STOUT, "nothing poured")
	assert_eq(sim.works.material(TONIC), 36, "nothing paid")
	# A press anywhere else in the panel or the window puts it back.
	assert_eq(panel.armed(), WISE, "(another draught's press asked for it)")
	_click(main, panel.store_label)
	assert_eq(panel.armed(), &"", "a press elsewhere in the panel: back")
	assert_eq(panel.pour_buttons[3].text, "12 tonics", "worded as before")
	_click(main, panel.pour_buttons[2])
	assert_eq(panel.armed(), LUCKY, "asks")
	_click(main, main.ui.windows.window(ShopWindow.ID).title_bar)
	assert_eq(panel.armed(), &"", "a press elsewhere in the window: back")
	# Two presses before a frame shows the asking: it asks, and pours nothing.
	_click_on(main, panel.pour_buttons[2])
	_click_on(main, panel.pour_buttons[2])
	_frame(main, 1)
	_frame(main, 1)
	assert_eq(sim.draughts.running(), STOUT, "two presses in one tick: nothing poured")
	assert_eq(sim.works.material(TONIC), 36, "nothing paid")
	assert_eq(panel.armed(), LUCKY, "it asks")
	# The store falling short while it asks puts it back at once.
	sim.works.restore_material(TONIC, 5)
	_frame(main, 0)
	assert_eq(panel.armed(), &"", "short of the price: back")
	assert_ne(panel.pour_buttons[2].text, "Pour over?", "worded as before")
	sim.works.restore_material(TONIC, 48)
	_frame(main, 0)
	_click(main, panel.pour_buttons[3])
	_frame(main, 0)
	assert_eq(panel.armed(), WISE, "(asks again)")
	# A pour heard fresh while the panel shows glints the row and rolls the heading's words.
	_click(main, panel.pour_buttons[3])
	_frame(main, 1)
	assert_eq(sim.draughts.running(), WISE, "poured over")
	assert_true(panel.glinting(), "the row glints")
	assert_true(panel.rolling(), "the heading's words roll")
	for i: int in 60:
		_frame(main, 0)
	assert_false(panel.glinting(), "then stops")
	assert_false(panel.rolling(), "and stops rolling")
	# A stale one moves nothing.
	sim.draughts.pour(KEEN)
	sim.step()
	for i: int in World.ANIMATE_TICKS + 2:
		sim.step()
	_frame(main, 0)
	assert_eq(sim.draughts.running(), KEEN, "(poured)")
	assert_false(panel.glinting(), "a stale pour glints nothing")


# --- R3 ------------------------------------------------------------------------


func test_r3_on_the_party() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for i: int in 30:
		_frame(main, 1)
	var mark: DraughtMark = main.hud.draught_mark
	assert_false(mark.visible, "nothing on the plate with none running")
	sim.draughts.restore(KEEN, _real_ticks(72 * 60 + 30))
	_frame(main, 1)
	await _frames()
	assert_true(mark.is_visible_in_tree(), "the mark shows")
	assert_eq(mark.mark_rect.texture, DraughtWords.mark(), "the small mark")
	assert_eq(mark.mark_rect.modulate, UiColours.colour(&"ember"), "in the draught's colour")
	assert_eq(mark.time_label.text, "1:13", "its real time left, to the minute ahead")
	var plate: Rect2 = main.hud.place_panel.get_global_rect()
	var road: Rect2 = main.hud.countdown.get_global_rect()
	var at: Rect2 = mark.get_global_rect()
	assert_true(plate.encloses(at), "on the place plate: %s in %s" % [at, plate])
	assert_gte(at.position.x, road.end.x, "right of the countdown")
	assert_string_contains(mark.tip_text(), "Keen draught")
	assert_string_contains(mark.tip_text(), "damage and healing +10%")
	sim.draughts.restore(KEEN, _real_ticks(30))
	_frame(main, 0)
	assert_eq(mark.time_label.text, "0:01", "under a minute")
	# The last 10 minutes: gold, blinking as the frame's warnings do.
	sim.draughts.restore(KEEN, _real_ticks(11 * 60))
	_frame(main, 0)
	assert_eq(mark.time_label.get_theme_color(&"font_color"), UiColours.colour(UiColours.BONE))
	sim.draughts.restore(KEEN, _real_ticks(9 * 60))
	while FramePiece.blink_dim():
		UiBar.tick(0.05)
	_frame(main, 0)
	assert_eq(mark.time_label.get_theme_color(&"font_color"), UiColours.colour(UiColours.GOLD))
	while not FramePiece.blink_dim():
		UiBar.tick(0.05)
	_frame(main, 0)
	assert_ne(
		mark.time_label.get_theme_color(&"font_color"),
		UiColours.colour(UiColours.GOLD),
		"blinking, in its dim half"
	)
	# Motes at each hero's feet, in the draught's colour.
	var motes: DraughtMotes = main.world.draught_motes
	for i: int in 40:
		_frame(main, 1)
	await _frames()
	await _frames()
	assert_gt(motes.drawn_count, 0, "motes drawn")
	assert_eq(motes.drawn_count, motes.count, "(as placed)")
	assert_eq(motes.get_child_count(), 0, "no node a mote")
	var tones: Array[Color] = [
		UiColours.colour(&"ember"), UiColours.colour(&"ember_hot"), UiColours.colour(&"ember_dim")
	]
	for i: int in motes.count:
		assert_has(tones, motes.colours[i], "the draught's colour")
	for hero: Hero in sim.party.heroes:
		assert_gt(_motes_at(main, hero), 0, "%s: motes at its feet" % hero.def().display_name)
	# A hero whose sprite is not seen has none.
	var hidden: Hero = sim.party.heroes[0]
	main.world.character(hidden.id).visible = false
	for i: int in 30:
		_frame(main, 1)
	await _frames()
	assert_eq(_motes_at(main, hidden), 0, "no motes at a hero not seen")
	assert_gt(motes.drawn_count, 0, "(the others keep theirs)")
	main.world.character(hidden.id).visible = true
	# Spent: gone from the plate, and no motes.
	sim.draughts.restore(KEEN, 1)
	_frame(main, 1)
	await _frames()
	await _frames()
	assert_eq(sim.draughts.running(), &"", "(spent)")
	assert_false(mark.visible, "gone from the plate")
	assert_eq(motes.drawn_count, 0, "no motes")


## How many of [param main]'s draught motes rise at [param hero]'s feet.
func _motes_at(main: Main, hero: Hero) -> int:
	var motes: DraughtMotes = main.world.draught_motes
	var feet: Vector2 = main.world.feet_position(hero.id) + main.world.cast.position
	var near: int = 0
	for m: int in motes.count:
		var point: Vector2 = motes.points[m]
		if absf(point.x - feet.x) <= DraughtMotes.SPREAD + 1 and point.y <= feet.y + 1:
			if point.y >= feet.y - DraughtMotes.RISE - 1:
				near += 1
	return near


# --- R4 ------------------------------------------------------------------------


func test_r4_told() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for i: int in 30:
		_frame(main, 1)
	sim.works.restore_material(TONIC, 12)
	sim.draughts.pour(KEEN)
	_frame(main, 1)
	var poured: String = "A keen draught is poured: damage and healing +10% for 2 h 40 min."
	assert_eq(main.hud.journal.sentence_of(0), poured, "the pour, in the journal")
	assert_eq(main.hud.journal.ticker_text(), poured, "and on the ticker")
	sim.draughts.restore(KEEN, 1)
	_frame(main, 1)
	var spent: String = "The keen draught has run out."
	assert_eq(main.hud.journal.sentence_of(0), spent, "running out, in the journal")
	assert_eq(main.hud.journal.ticker_text(), spent, "and on the ticker")
	main.free()
	# Away: one ran out, and the store pays for another.
	var away := Simulation.new(7)
	away.expedition.travel.open[OLD_CRYPT] = true
	away.works.restore_workshop(APOTHECARY, 1, 1, BATCH_LONG, 0)
	away.works.restore_material(TONIC, 12)
	away.draughts.restore(LUCKY, 10)
	var replay := AwayReplay.new(away, 60.0)
	while not replay.run(1_000_000_000):
		pass
	var rows: Array[AwayStory.Row] = AwayStory.rows(replay.report, away.party)
	var texts: Array[String] = _away_texts(rows)
	assert_has(texts, "The lucky draught ran out.", "the one that ran out")
	var can: int = texts.find("A draught can be poured.")
	assert_gt(can, -1, "one can be poured: %s" % [texts])
	if can >= 0:
		assert_eq(rows[can].tone, UiColours.GOLD, "in gold")
	# None ran out, and the store does not pay: neither line.
	var short := Simulation.new(7)
	short.expedition.travel.open[OLD_CRYPT] = true
	short.works.restore_workshop(APOTHECARY, 1, 1, BATCH_LONG, 0)
	short.works.restore_material(TONIC, 5)
	var quiet := AwayReplay.new(short, 60.0)
	while not quiet.run(1_000_000_000):
		pass
	var said: Array[String] = _away_texts(AwayStory.rows(quiet.report, short.party))
	assert_does_not_have(said, "A draught can be poured.", "5 tonics: nothing to pour")
	for line: String in said:
		assert_false(line.contains("ran out"), "none ran out: %s" % line)


# --- R5 ------------------------------------------------------------------------


func test_r5_counted() -> void:
	var saved := Simulation.new(7)
	saved.expedition.travel.open[OLD_CRYPT] = true
	saved.step()
	saved.drain_events()
	saved.works.restore_workshop(APOTHECARY, 1, 1, BATCH_LONG, 0)
	saved.works.restore_material(TONIC, 12)
	saved.works.great.restore(&"elder_tree", 4)  # tonics can only be poured
	var main: Main = _main_of(saved, ROOM_LARGE)
	var shop: ShopWindow = main.hud.shop
	assert_eq(shop.works_waiting(), 1, "a draught can be poured: 1 waits")
	var count: int = (
		shop.affordable_count() + RosterTab.recruitable(main.simulation) + shop.pets.unseen() + 1
	)
	_frame(main, 0)
	assert_eq(main.ui.windows.window(ShopWindow.ID).badge, count, "1 more on the Camp button")
	var tab: WorksTab = await _open_tab(main)
	assert_eq(shop.tabs.tags[ShopWindow.Page.WORKS].count, 1, "1 on the Works tab")
	var tag: UiBadge = tab.tag_of(DRAUGHTS)
	assert_true(tag.is_visible_in_tree(), "the Draughts button carries the tag")
	assert_eq(tag.count, 1, "with 1")
	assert_false(tab.tag_of(APOTHECARY).is_visible_in_tree(), "(the apothecary is busy)")
	# Poured: nothing waits.
	main.simulation.draughts.pour(KEEN)
	_frame(main, 1)
	_frame(main, 0)
	assert_eq(main.simulation.draughts.running(), KEEN, "(poured)")
	main.simulation.works.restore_material(TONIC, 30)
	_frame(main, 0)
	assert_eq(shop.works_waiting(), 0, "one running: nothing waits")
	assert_false(tag.is_visible_in_tree(), "the tag is gone")
	main.free()
	# Short of the price: nothing waits.
	var short := Simulation.new(7)
	short.expedition.travel.open[OLD_CRYPT] = true
	short.step()
	short.drain_events()
	short.works.restore_workshop(APOTHECARY, 1, 1, BATCH_LONG, 0)
	short.works.restore_material(TONIC, 5)
	var other: Main = _main_of(short, ROOM_LARGE)
	assert_eq(other.hud.shop.works_waiting(), 0, "5 tonics: nothing waits")


# --- R6 ------------------------------------------------------------------------


func test_r6_pictures() -> void:
	var white: Color = UiColours.colour(UiColours.WHITE)
	for id: StringName in Content.draught_ids():
		var picture: Texture2D = DraughtWords.picture(id)
		assert_not_null(picture, "%s: its picture" % id)
		if picture == null:
			continue
		assert_eq(picture.get_size(), Vector2(16, 16), "%s: 16x16" % id)
		var light: StringName = COLOURS[id]
		assert_eq(DraughtWords.colour_of(id), light, "%s: its colour" % id)
		var allowed: Array[Color] = [
			UiColours.colour(UiColours.FILL), UiColours.colour(UiColours.MID), white
		]
		for step: String in ["", "_hot", "_dim"]:
			allowed.append(UiColours.colour(StringName(String(light) + step)))
		var image: Image = picture.get_image()
		var lit: int = 0
		var whites: int = 0
		for y: int in image.get_height():
			for x: int in image.get_width():
				var pixel: Color = image.get_pixel(x, y)
				if pixel.a == 0.0:
					continue
				assert_has(allowed, pixel, "%s: a dark glass lit in %s" % [id, light])
				lit += 1 if pixel == UiColours.colour(light) else 0
				whites += 1 if pixel == white else 0
		assert_gte(lit, 8, "%s: lit in its colour" % id)
		assert_lte(whites, 3, "%s: white only at its hottest point" % id)
	var mark: Texture2D = DraughtWords.mark()
	assert_not_null(mark, "the plate's small mark")
	if mark != null:
		assert_eq(mark.get_size(), Vector2(8, 8), "8x8")
	for sheet_path: String in [DraughtWords.PICTURES_PATH, DraughtWords.MARK_PATH]:
		var sheet: PixelSheet = PixelSheet.load_sheet(sheet_path)
		assert_not_null(sheet, "baked: %s" % sheet_path)
		if sheet != null:
			assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "a Deepglow sheet: %s" % sheet_path)
			assert_string_starts_with(sheet_path, "res://assets/sprites/ui/", "with the UI's")


# --- R7 ------------------------------------------------------------------------


func test_r7_cost() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for i: int in 30:
		_frame(main, 1)
	sim.draughts.restore(WISE, _real_ticks(90 * 60))
	for i: int in 3:
		_frame(main, 0)
	await _frames()
	var drawn: Array[int] = [0]
	var count: Callable = func() -> void: drawn[0] += 1
	var mark: DraughtMark = main.hud.draught_mark
	assert_true(mark.is_visible_in_tree(), "(running)")
	var pieces: Array[CanvasItem] = [main.hud.place_panel, main.hud.countdown, mark]
	pieces.append_array(mark.get_children())
	for piece: CanvasItem in pieces:
		piece.draw.connect(count)
	var changes: int = WindowText.changes
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(WindowText.changes, changes, "60 still frames word nothing")
	assert_eq(drawn[0], 0, "and draw no plate again")
	for piece: CanvasItem in pieces:
		piece.draw.disconnect(count)
	# The motes: no more than a hero's idle sparks.
	var motes: DraughtMotes = main.world.draught_motes
	var most: int = 0
	var points: Array[Vector2] = motes.points
	var colours: Array[Color] = motes.colours
	var moves: int = 0
	var last: Vector2 = motes.points[0]
	for i: int in 60:
		_frame(main, 1)
		await get_tree().process_frame
		most = maxi(most, motes.drawn_count)
		moves += 1 if motes.points[0] != last else 0
		last = motes.points[0]
	assert_gt(most, 0, "(motes drawn)")
	assert_gt(moves, 3, "(the motes moved)")
	assert_true(is_same(motes.points, points), "the motes' places kept in the one array")
	assert_true(is_same(motes.colours, colours), "and their colours")
	var heroes: int = sim.party.heroes.size()
	assert_lte(most, heroes * HeroSparks.MAX_PIECES, "no more pieces than the heroes' sparks")
	assert_eq(motes.get_child_count(), 0, "no node a mote")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_shop_tells_the_ranks() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	sim.upgrades.set_rank(&"sharp_blades", 3)
	sim.upgrades.set_rank(&"colony_banner", 2)
	sim.upgrades.set_rank(&"stout_armor", 2)
	sim.upgrades.set_rank(&"fat_purse", 4)
	sim.upgrades.set_rank(&"deep_lore", 1)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	for raises: Array in RAISES:
		var id: StringName = raises[0]
		var stat: UpgradeDef.Stat = raises[1]
		var rows: int = raises[2]
		sim.draughts.restore(&"", 0)
		_frame(main, 0)
		await _frames()
		var without: Array[String] = _shop_words(shop, sim, stat, rows)
		sim.draughts.restore(id, _real_ticks(3600))
		assert_gt(
			sim.upgrades.multiplier(stat),
			sim.upgrades.ranks_factor(stat),
			"(the %s raises the multiplier)" % id
		)
		_frame(main, 0)
		await _frames()
		assert_eq(
			_shop_words(shop, sim, stat, rows),
			without,
			"%s: the rows and their tips tell the ranks alone" % id
		)


## The numbers and tip words of every row buying [param stat] ([param rows] of them), as the Camp
## shows them now.
func _shop_words(
	shop: ShopWindow, sim: Simulation, stat: UpgradeDef.Stat, rows: int
) -> Array[String]:
	var words: Array[String] = []
	for row: ShopRow in shop.rows:
		if Content.upgrade(row.id).stat != stat:
			continue
		row.refresh(sim.upgrades, sim.party, 0.0)
		var card: UiTip.Card = row.card(sim)
		words.append_array([row.now_label.text, row.next_label.text, card.body, card.stand])
	assert_eq(words.size(), rows * 4, "(%d rows)" % rows)
	return words
