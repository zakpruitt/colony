extends MainFixture
## Acceptance tests for specs/241-pets-at-camp/spec.md, one per requirement, each with its other
## case. R7 (the wiki) is docs/wiki/monsters.html, read by Zak.
##
## A find is sent through the world as the simulation reports one (the pet given, its
## PET_FOUND among the simulation's events), fresh or too old to animate; R5 plays a real replay
## with the Slime's odds made certain.

const GLOOP: StringName = &"gloop"
const WICK: StringName = &"wick"
const SINGE: StringName = &"singe"
## Frames a resting Pets tab is watched for a draw.
const QUIET_FRAMES: int = 60

# --- Helpers -------------------------------------------------------------------


## A main scene in [param room], played on far enough that an event can be too old to animate,
## and caught up.
func _far_in(room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	for i: int in World.ANIMATE_TICKS * 3:
		main.simulation.step()
	_frame(main, 1)
	_frame(main, 1)
	assert_false(main.world.catching_up(), "(the world is caught up)")
	return main


## Pet [param pet] found by a [param monster] killed, reported [param ago] ticks back (0: now)
## and heard in one frame of the world, the HUD, the milestones and the moment.
func _pet_found_by(main: Main, pet: StringName, monster: StringName, ago: int = 0) -> void:
	var sim: Simulation = main.simulation
	assert_true(sim.pets.give(pet), "(%s is found)" % pet)
	var event := SimEvent.new(
		SimEvent.Kind.PET_FOUND,
		sim.tick - ago,
		Expedition.FIRST_MONSTER_ID,
		Content.pet_ids().find(pet),
		Content.monster_ids().find(monster)
	)
	sim._events.append(event)
	_frame(main, 0, STEP, [&"hud", &"milestones", &"moment"])


## The Camp of [param main] open on its Pets tab, a frame on, drawn.
func _open_pets(main: Main) -> ShopWindow:
	main.ui.windows.open_window(ShopWindow.ID)
	var shop: ShopWindow = main.hud.shop
	shop.set_page(ShopWindow.Page.PETS)
	_frame(main, 0)
	await _frames()
	return shop


## The tooltip the Camp gave [param control].
func _camp_tip(main: Main, control: Control) -> String:
	return main.hud.shop.tip.text_for(control)


## What the Camp's tag counts but the pets.
static func _counted(shop: ShopWindow, sim: Simulation) -> int:
	return shop.affordable_count() + RosterTab.recruitable(sim)


static func _within(inner: Rect2, outer: Rect2) -> bool:
	return outer.grow(0.5).encloses(inner)


func _canvas_items_under(node: Node, into: Array[CanvasItem]) -> void:
	if node is CanvasItem:
		into.append(node as CanvasItem)
	for child: Node in node.get_children():
		_canvas_items_under(child, into)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_find_is_an_event() -> void:
	var main: Main = _far_in()
	var moment: UiMoment = main.ui.moment
	var journal: Journal = main.hud.journal
	_pet_found_by(main, GLOOP, &"slime")
	var line: String = "It dropped from a Slime. Take it along at Camp."
	assert_true(_banner_says(main, "Gloop found!", line), "the banner, its two lines")
	_frame(main, 0, STEP, [&"moment"])
	assert_eq(moment.shown_headline(), "Gloop found!", "it shows")
	assert_eq(moment._shown.picture, UiIcon.picture(GLOOP), "with the pet's picture")
	assert_not_null(moment._shown.picture, "(which there is)")
	assert_false(moment._shown.quiet, "the grand banner, its sound playing")
	assert_eq(journal.sentence_of(0), "A Slime dropped Gloop!", "the journal's line")
	assert_eq(journal.tone_of(0), UiColours.GOLD, "in gold")
	assert_eq(journal.ticker_text(), "A Slime dropped Gloop!", "shown in the ticker")
	# A stale find: the line alone.
	moment._waiting.clear()
	var lines: int = journal.count()
	_pet_found_by(main, WICK, &"wraith", World.ANIMATE_TICKS + 1)
	assert_false(moment.holds("Wick found!"), "a stale find has no banner")
	assert_eq(journal.count(), lines + 1, "but a line")
	assert_eq(journal.sentence_of(0), "A Wraith dropped Wick!", "the stale find's line")
	assert_eq(journal.tone_of(0), UiColours.GOLD, "in gold too")
	assert_ne(journal.ticker_text(), "A Wraith dropped Wick!", "not shown in the ticker")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_pets_tab() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _open_pets(main)
	assert_eq(ShopWindow.Page.PETS as int, ShopWindow.Page.HEROES + 1, "Pets is after Heroes")
	assert_eq(CampTabs.NAMES[ShopWindow.Page.PETS], "Pets", "its name")
	assert_eq(shop.tab_buttons[ShopWindow.Page.PETS].text, "Pets", "its button")
	assert_true(shop.pets.is_visible_in_tree(), "the tab shows")
	var ids: Array[StringName] = []
	for row: PetRow in shop.pets.rows:
		ids.append(row.pet_id)
	assert_eq(ids, Content.pet_ids(), "a row for each pet, in order")
	_pet_found_by(main, GLOOP, &"slime")
	var row: PetRow = shop.pets.row_of(GLOOP)
	assert_not_null(row, "row_of finds it")
	assert_eq(row.name_label.text, "Gloop", "its name")
	assert_eq(row.icon.picture_rect.texture, UiIcon.picture(GLOOP), "its picture")
	assert_eq(row.line_label.text, PetRow.does_text(Content.pet(GLOOP)), "what it does")
	assert_string_contains(row.line_label.text, "every 5.3 s")
	assert_string_contains(row.line_label.text, "50%")
	assert_string_contains(row.line_label.text, "for 2.7 s")
	var heals: String = PetRow.does_text(Content.pet(WICK))
	assert_string_contains(heals, "8%")
	var burns: String = PetRow.does_text(Content.pet(SINGE))
	assert_string_contains(burns, "180% of a hero's damage", "whose damage it burns for")
	assert_string_contains(burns, "over 2 s", "how long")
	assert_string_contains(burns, "every 4 s", "how often")
	# Its numbers are its data's.
	var def: PetDef = Content.pet(GLOOP)
	var every: float = def.every
	def.every = 11.0
	var changed: String = PetRow.does_text(def)
	def.every = every
	assert_string_contains(changed, "every 7.3 s", "read from the data")
	assert_true(row.button.visible, "a button")
	assert_eq(row.button.text, PetRow.TAKE_WORDS, "Take along")
	assert_false(row.button.lit, "not lit")
	assert_false(_camp_tip(main, row.button).contains("next fight"), "no fight: no wait")
	# Taken along: the frame the simulation applies it.
	_click(main, row.button)
	assert_eq(sim.pets.fielded, &"", "(a command waits for the next step)")
	_frame(main, 1)
	assert_eq(sim.pets.fielded, GLOOP, "it goes down")
	assert_eq(row.button.text, PetRow.SEND_WORDS, "the button says what a click does, that frame")
	assert_true(row.with_label.is_visible_in_tree(), "With the party, beside its name")
	assert_eq(row.with_label.text, PetRow.WITH_WORDS, "in words")
	# Sent back.
	_click(main, row.button)
	_frame(main, 1)
	assert_eq(sim.pets.fielded, &"", "sent back to camp")
	assert_eq(row.button.text, PetRow.TAKE_WORDS, "Take along again, that frame")
	assert_false(row.with_label.is_visible_in_tree(), "no longer with the party")
	# In a fight that began without it.
	var fighting: bool = step_until(
		sim, func() -> bool: return sim.expedition.battle != null, ticks_in(600.0)
	)
	assert_true(fighting, "(a fight began)")
	_frame(main, 0)
	assert_null(sim.expedition.battle.pet, "(with no pet)")
	assert_string_contains(_camp_tip(main, row.button), "next fight", "it helps from the next")
	_click(main, row.button)
	_frame(main, 1)
	assert_eq(sim.pets.fielded, GLOOP, "(fielded mid-fight)")
	assert_string_contains(_camp_tip(main, row.button), "next fight", "still from the next")
	end_fight(sim)
	_frame(main, 0)
	assert_false(_camp_tip(main, row.button).contains("next fight"), "the fight is over")


# --- R3 ------------------------------------------------------------------------


func test_r3_one_not_found_is_a_hint() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _open_pets(main)
	assert_false(sim.expedition.travel.is_open(&"old_crypt"), "(the Old Crypt is closed)")
	assert_eq(shop.pets.foot.text, "0 of 3 found", "the foot counts none")
	var row: PetRow = shop.pets.row_of(WICK)
	assert_eq(row.name_label.text, PetRow.HIDDEN_NAME, "???")
	assert_eq(row.line_label.text, "Something small lives in the Old Crypt", "where to look")
	assert_false(row.button.visible, "no button")
	var shadow: Texture2D = UiIcon.silhouette(WICK)
	assert_not_null(shadow, "a silhouette")
	assert_eq(shadow.get_size(), Vector2(16, 16), "one 16x16 figure, not a whole sheet")
	assert_eq(UiIcon.picture(WICK).get_size(), Vector2(16, 16), "as its picture is")
	assert_eq(row.icon.picture_rect.texture, shadow, "its figure as a silhouette")
	var seen: Image = UiIcon.picture(WICK).get_image()
	var plain: Image = shadow.get_image()
	var colours: Dictionary[Color, bool] = {}
	for y: int in plain.get_height():
		for x: int in plain.get_width():
			var drawn: bool = seen.get_pixel(x, y).a > 0.0
			assert_eq(plain.get_pixel(x, y).a > 0.0, drawn, "the figure's shape at %d,%d" % [x, y])
			if drawn:
				colours[plain.get_pixel(x, y)] = true
	assert_eq(colours.size(), 1, "one plain colour")
	var before: String = _camp_tip(main, row)
	assert_string_contains(before, "Old Crypt", "the tooltip names the area")
	assert_false(before.contains("1 in"), "and only the area")
	assert_false(before.contains("Wraith"), "no monster yet")
	sim.expedition.travel.open[&"old_crypt"] = true
	var after: String = _camp_tip(main, row)
	assert_string_contains(after, "Wraith: 1 in 1,000", "once open, who drops it and how rarely")
	assert_string_contains(after, "Bone Lord: 1 in 15")
	assert_eq(shop.pets.row_of(GLOOP).line_label.text, "A rare drop in Mossy Hollow")
	_pet_found_by(main, GLOOP, &"slime")
	assert_eq(shop.pets.foot.text, "1 of 3 found", "one found")
	assert_eq(shop.pets.row_of(GLOOP).name_label.text, "Gloop", "named once found")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_camps_tag_counts_a_new_one() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	_frame(main, 0)
	assert_eq(shop.badge(), _counted(shop, sim), "(nothing new)")
	_pet_found_by(main, GLOOP, &"slime")
	_frame(main, 1)
	assert_eq(shop.badge(), _counted(shop, sim) + 1, "a find adds one")
	assert_eq(main.ui.windows.window(ShopWindow.ID).badge, shop.badge(), "on the Camp button")
	_pet_found_by(main, SINGE, &"deep_maw")
	_frame(main, 1)
	assert_eq(shop.badge(), _counted(shop, sim) + 2, "two finds, two")
	# Opened on another tab: not seen.
	main.ui.windows.open_window(ShopWindow.ID)
	shop.set_page(ShopWindow.Page.UPGRADES)
	_frame(main, 0)
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	assert_eq(shop.badge(), _counted(shop, sim) + 2, "still new after the Upgrades tab")
	await _open_pets(main)
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	assert_eq(shop.pets.unseen(), 0, "seen on the Pets tab")
	assert_eq(shop.badge(), _counted(shop, sim), "no longer counted")
	# After loading a save, nothing is new.
	var saved := Simulation.new(Main.SIMULATION_SEED)
	saved.pets.give(GLOOP)
	saved.pets.give(WICK)
	var loaded: Main = _main_of(saved)
	_frame(loaded, 0)
	var loaded_shop: ShopWindow = loaded.hud.shop
	assert_eq(loaded.simulation.pets.found().size(), 2, "(two found in the save)")
	assert_eq(loaded_shop.pets.unseen(), 0, "none new after a load")
	assert_eq(loaded_shop.badge(), _counted(loaded_shop, loaded.simulation), "the tag counts none")


# --- R5 ------------------------------------------------------------------------


func test_r5_away() -> void:
	var def: PetDef = Content.pet(GLOOP)
	var odds: Array[int] = def.one_in.duplicate()
	def.one_in = [1, 1] as Array[int]
	var replay := AwayReplay.new(Simulation.new(Main.SIMULATION_SEED), 1800.0)
	replay.run(60_000_000)
	def.one_in = odds
	assert_true(replay.is_done(), "(the replay ran)")
	assert_true(replay.simulation.pets.has(GLOOP), "(Gloop was found while away)")
	var slime: int = Content.monster_ids().find(&"slime")
	var gloop: int = Content.pet_ids().find(GLOOP)
	assert_eq(replay.report.pets_found, [Vector2i(gloop, slime)] as Array[Vector2i], "counted")
	var rows: Array[AwayStory.Row] = AwayStory.rows(replay.report, replay.simulation.party)
	var found_at: int = -1
	var slain_at: int = -1
	for i: int in rows.size():
		if rows[i].text() == "Found Gloop, dropped by a Slime":
			found_at = i
		if rows[i].label == "Slain":
			slain_at = i
	assert_gt(found_at, 0, "a line for the find")
	assert_lt(found_at, slain_at, "above the counts")
	assert_eq(rows[found_at].tone, UiColours.GOLD, "in gold")
	var window := AwayWindow.new(replay.report, replay.simulation.party)
	add_child_autofree(window)
	var shown: Label = window.labels[found_at - 1]
	assert_eq(shown.text, "Found Gloop, dropped by a Slime", "(the window's row)")
	assert_eq(_colour(shown), UiColours.colour(UiColours.GOLD), "drawn gold")
	assert_eq(
		_colour(window.labels[slain_at - 1]), UiColours.colour(UiColours.SOFT), "a count soft"
	)
	# Time away with no find.
	var quiet := AwayReplay.new(Simulation.new(Main.SIMULATION_SEED), 600.0)
	quiet.run(60_000_000)
	assert_true(quiet.report.pets_found.is_empty(), "(nothing found)")
	for row: AwayStory.Row in AwayStory.rows(quiet.report, quiet.simulation.party):
		assert_false(row.text().begins_with("Found "), "no line: %s" % row.text())


# --- R8 ------------------------------------------------------------------------


func test_r8_names_in_a_sentence() -> void:
	var main: Main = _far_in()
	var journal: Journal = main.hud.journal
	_pet_found_by(main, GLOOP, &"slime_king")
	assert_true(
		_banner_says(
			main, "Gloop found!", "It dropped from the Slime King. Take it along at Camp."
		),
		"a guardian is the guardian"
	)
	assert_eq(journal.sentence_of(0), "The Slime King dropped Gloop!", "a capital to open")
	_pet_found_by(main, WICK, &"wraith")
	assert_true(
		_banner_says(main, "Wick found!", "It dropped from a Wraith. Take it along at Camp."),
		"any other monster is a"
	)
	assert_eq(journal.sentence_of(0), "A Wraith dropped Wick!", "a capital to open")
	var report := AwayReport.new()
	report.seconds = 3600.0
	report.pets_found = (
		[
			Vector2i(Content.pet_ids().find(SINGE), Content.monster_ids().find(&"deep_maw")),
			Vector2i(Content.pet_ids().find(WICK), Content.monster_ids().find(&"wraith")),
		]
		as Array[Vector2i]
	)
	var texts: Array[String] = []
	for row: AwayStory.Row in AwayStory.rows(report, main.simulation.party):
		texts.append(row.text())
	assert_has(texts, "Found Singe, dropped by the Deep Maw", "a guardian in the away report")
	assert_has(texts, "Found Wick, dropped by a Wraith", "beside another monster")
	assert_eq(PetsTab.dropper(&"bone_lord"), "the Bone Lord", "the Bone Lord")
	var imp: String = Content.monster(&"fire_imp").display_name
	assert_eq(PetsTab.dropper(&"fire_imp"), "a %s" % imp, "any other: a")
	assert_eq(PlaceText.area_name(&"old_crypt"), "The Old Crypt", "(the area's own name)")
	assert_eq(
		PetsTab.hint_text(WICK, false),
		"Something small lives in %s" % ResourceIcon.in_sentence(&"old_crypt"),
		"an area as a sentence names it"
	)


# --- R6 ------------------------------------------------------------------------


func test_r6_it_fits() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		for every: bool in [false, true]:
			var main: Main = _main(room)
			if every:
				for id: StringName in Content.pet_ids():
					main.simulation.pets.give(id)
				main.simulation.pets.field(SINGE)
			main.ui.windows.open_window(ShopWindow.ID)
			var shop: ShopWindow = main.hud.shop
			var window: UiWindow = main.ui.windows.window(ShopWindow.ID)
			var bar_top: float = main.ui.bar.rect_in(main.ui.room()).position.y
			for page: int in ShopWindow.Page.values():
				shop.set_page(page as ShopWindow.Page)
				_frame(main, 1)
				await _frames()
				await _frames()
				var what: String = (
					"%s, %s, %s"
					% [room, "all found" if every else "none found", CampTabs.NAMES[page]]
				)
				var inside: Rect2 = window.get_global_rect()
				assert_true(
					_within(inside, Rect2(Vector2.ZERO, Vector2(room))), "%s: in the room" % what
				)
				assert_lte(
					inside.end.y, bar_top - HudFrame.FRAME_GAP + 0.5, "%s: above the bar" % what
				)
				if page != ShopWindow.Page.PETS:
					continue
				var seen: Rect2 = shop.pets_scroll.get_global_rect()
				assert_false(shop.pets_scroll.get_v_scroll_bar().visible, "%s: no scroll" % what)
				for row: PetRow in shop.pets.rows:
					var at: Rect2 = row.get_global_rect()
					assert_true(_within(at, seen), "%s: %s whole" % [what, row.pet_id])
					assert_true(_within(at, inside), "%s: %s in the window" % [what, row.pet_id])
					for label: Label in [row.name_label, row.line_label]:
						var ink := Rect2(
							label.get_global_rect().position,
							Vector2(WindowText.ink(label), UiText.LINE_HEIGHT)
						)
						assert_true(_within(ink, at), "%s: %s's words" % [what, row.pet_id])
					if row.button.visible:
						var button: Rect2 = row.button.get_global_rect()
						assert_true(_within(button, at), "%s: %s's button" % [what, row.pet_id])
						var named: Rect2 = row.name_label.get_global_rect()
						assert_lte(
							named.position.x + WindowText.ink(row.name_label),
							button.position.x,
							"%s: %s's name clear of its button" % [what, row.pet_id]
						)
						assert_lte(
							row.line_label.global_position.x + WindowText.ink(row.line_label),
							button.position.x,
							"%s: %s's line clear of its button" % [what, row.pet_id]
						)
				assert_true(_within(shop.pets.foot.get_global_rect(), seen), "%s: foot" % what)
			if every:
				assert_eq(shop.pets.foot.text, "3 of 3 found", "%s: all three" % room)
	# An open, resting Pets tab draws nothing.
	var still: Main = _main(ROOM_LARGE)
	still.simulation.pets.give(GLOOP)
	await _open_pets(still)
	for i: int in 30:
		_frame(still, 0)
		await get_tree().process_frame
	var items: Array[CanvasItem] = []
	_canvas_items_under(still.ui.windows.window(ShopWindow.ID), items)
	assert_gt(items.size(), 20, "(the window's parts)")
	var draws: Array[String] = []
	var scene: CampScene = still.hud.shop.campsite
	for item: CanvasItem in items:
		# Spec 251: the camp's figures and flame move while it is open; its backdrop does not.
		if scene.is_ancestor_of(item):
			continue
		item.draw.connect(func() -> void: draws.append(String(item.name)))
	for i: int in QUIET_FRAMES:
		_frame(still, 0)
		await get_tree().process_frame
	assert_eq(draws, [] as Array[String], "nothing drawn at rest")


## True when [param main]'s moment shows, or holds waiting, a banner [param headline] over
## [param line].
func _banner_says(main: Main, headline: String, line: String) -> bool:
	var moment: UiMoment = main.ui.moment
	var banners: Array = moment._waiting.duplicate()
	banners.append(moment._shown)
	for banner: UiMoment.Banner in banners:
		if banner != null and banner.headline == headline and banner.line == line:
			return true
	return false
