extends MainFixture
## Spec 293: the report after time away opens on the party in its area's light, shows the haul on
## plates and the heroes beside the counts, and leads to what waits at the Camp.

const CRYPT: StringName = &"old_crypt"


func _home_report(party: Party) -> AwayReport:
	var report := AwayReport.new()
	report.seconds = 7200.0
	report.gold_gained = 12480
	report.resources_gained = {&"glowcaps": 214, &"clay": 96} as Dictionary[StringName, int]
	report.area_before = &"mossy_hollow"
	report.area_after = CRYPT
	report.depth_before = 12
	report.depth_after = 10
	report.kills = 1342
	report.trips_ended = 3
	for hero: Hero in party.heroes:
		report.levels_gained[hero.id] = 2
	return report


## [param report] with every kind of row there is.
func _filled(report: AwayReport, party: Party) -> AwayReport:
	report.champions_slain = 4
	report.guardians_slain = 2
	report.deepest_guardian = &"clay_colossus"
	report.quests_done = 14
	report.quests_missed = 3
	report.most_needed_microskill = &"trapspotter"
	report.caches_opened = 2
	report.upgrades_bought = 3
	report.pets_found = [Vector2i.ZERO] as Array[Vector2i]
	report.resources_first = [&"clay"] as Array[StringName]
	for i: int in 6:
		report.microskills_learned.append(Vector2i(party.heroes[i % 4].id, i))
	for area: StringName in Content.area_ids():
		report.mastery_ranks[area] = 2
	return _waiting(report)


func _waiting(report: AwayReport) -> AwayReport:
	report.idle_workshops = [&"kiln"] as Array[StringName]
	report.trader_here = true
	report.stages_payable = {&"beacon": 1} as Dictionary[StringName, int]
	report.requests_done = 1
	return report


func _report_on(main: Main, report: AwayReport) -> AwayWindow:
	var window: AwayWindow = main.ui.show_away(report, main.simulation.party, main.looks)
	await wait_process_frames(3)
	return window


func test_r1_the_party_in_its_areas_light() -> void:
	var main: Main = _main()
	var party: Party = main.simulation.party
	var window: AwayWindow = await _report_on(main, _home_report(party))
	var banner: AwayBanner = window.banner
	var picture: Rect2 = banner.get_global_rect()
	assert_eq(banner.light.tone, &"old_crypt_light", "the light of the area it is in")
	assert_eq(banner.figures.size(), party.heroes.size(), "a figure a hero")
	for i: int in banner.figures.size():
		var hero: Hero = party.heroes[i]
		var worn: StringName = HeroPortrait.worn_by(hero, main.looks)
		var figure: TextureRect = banner.figures[i]
		assert_eq(figure.texture, HeroPortrait.full_picture(hero.def().look(), worn), "as it is")
		assert_true(picture.encloses(figure.get_global_rect()), "figure %d inside" % i)
	assert_eq(banner.words.size(), 2, "how long, and where")
	assert_same(banner.words[0], window.headline)
	assert_same(banner.words[1], window.labels[0])
	assert_eq(window.headline.text, "Away 2h 0m")
	assert_eq(window.labels[0].text, "Mossy Hollow 12 to The Old Crypt 10")
	for line: Label in banner.words:
		assert_true(picture.encloses(line.get_global_rect()), "'%s' inside" % line.text)
		for figure: TextureRect in banner.figures:
			var clear: bool = not figure.get_global_rect().intersects(line.get_global_rect())
			assert_true(clear, "'%s' clear of the heroes" % line.text)
	# A report of no known area still has a picture.
	var nowhere: AwayWindow = await _report_on(main, AwayReport.new())
	assert_eq(nowhere.banner.light.tone, &"mossy_hollow_light", "the first area's")


func test_r2_the_haul_on_plates() -> void:
	var main: Main = _main()
	var window: AwayWindow = await _report_on(main, _home_report(main.simulation.party))
	assert_eq(window.gain_plates.size(), 3, "gold, glowcaps and clay")
	for i: int in window.gain_plates.size():
		var plate: Rect2 = window.gain_plates[i].get_global_rect()
		assert_true(plate.encloses(window.gain_icons[i].get_global_rect()), "%d: its icon" % i)
		assert_true(plate.encloses(window.gain_labels[i].get_global_rect()), "%d: its count" % i)
		assert_gte(plate.position.y, window.banner.get_global_rect().end.y, "under the picture")
		if i > 0:
			var before: Rect2 = window.gain_plates[i - 1].get_global_rect()
			assert_eq(plate.position.y, before.position.y, "%d: in a row" % i)
			assert_gt(plate.position.x, before.end.x, "%d: apart" % i)
	assert_eq(window.gain_labels[0].text, "+12,480")


func test_r3_counts_beside_heroes() -> void:
	var main: Main = _main()
	var party: Party = main.simulation.party
	var report: AwayReport = _home_report(party)
	report.pets_found = [Vector2i.ZERO] as Array[Vector2i]
	var window: AwayWindow = await _report_on(main, report)
	var rows: Array[AwayStory.Row] = AwayStory.rows(report, party)
	var heroes: int = 0
	var lowest: float = 0.0
	for i: int in window.labels.size():
		var row: AwayStory.Row = rows[i + 1]
		var label: Rect2 = window.labels[i].get_global_rect()
		assert_eq(window.labels[i].text, row.label, "the rows in the story's order")
		if row.part == AwayStory.Part.COUNT:
			assert_lt(window.values[i].get_global_rect().end.x, _left_of_heroes(window), row.label)
		elif row.part == AwayStory.Part.HERO:
			var hero: Hero = party.hero(row.hero_id)
			var portrait: TextureRect = window.portraits[heroes]
			var worn: StringName = HeroPortrait.worn_by(hero, main.looks)
			assert_eq(portrait.texture, HeroPortrait.of(hero.def().look(), worn), row.label)
			assert_lt(portrait.get_global_rect().end.x, label.position.x, "beside its name")
			assert_eq(window.values[i].text, "+2 levels")
			lowest = maxf(lowest, portrait.get_global_rect().end.y)
			heroes += 1
		elif row.part == AwayStory.Part.NEWS:
			if row.tone == UiColours.GOLD:
				assert_eq(heroes, 0, "a pet found is told over the heroes")
			assert_gte(label.position.y, lowest, "'%s' in its turn" % row.label)
			assert_eq(label.position.x, _left_of_heroes(window), "'%s' at their left" % row.label)
	assert_eq(heroes, party.heroes.size(), "a row a hero")


func _left_of_heroes(window: AwayWindow) -> float:
	return window.portraits[0].get_global_rect().position.x


func test_r4_what_waits_is_a_click_away() -> void:
	var main: Main = _main()
	main.simulation.expedition.travel.open[&"ember_deep"] = true
	var quiet: AwayWindow = await _report_on(main, _home_report(main.simulation.party))
	assert_null(quiet.waits_heading, "nothing waits, no heading")
	assert_eq(quiet.show_buttons.size(), 0)
	quiet.close()
	var things: Array[StringName] = [&"kiln", CampReadings.TRADER, &"beacon", CampReadings.BOARD]
	for i: int in things.size():
		# The Camp is closed for one thing and already open, under the report, for the next.
		main.ui.windows.close_window(ShopWindow.ID)
		if i % 2 == 1:
			main.ui.windows.open_window(ShopWindow.ID)
		var window: AwayWindow = await _report_on(
			main, _waiting(_home_report(main.simulation.party))
		)
		assert_eq(window.waits_heading.text, "At the Camp")
		assert_eq(window.show_buttons.size(), things.size(), "a button a thing")
		var asked: Array[StringName] = []
		window.asked.connect(asked.append)
		window.asked.connect(main.hud.camp_watch.picked.emit)
		_click_on(main, window.show_buttons[i])
		assert_eq(asked, [things[i]] as Array[StringName], "asks for it")
		assert_false(window.is_open(), "%s: the report closes" % things[i])
		assert_true(main.ui.windows.is_open(ShopWindow.ID), "%s: the Camp opens" % things[i])
		var requests: bool = things[i] in [CampReadings.TRADER, CampReadings.BOARD]
		var at_requests: bool = main.hud.shop.page() == ShopWindow.Page.REQUESTS
		assert_eq(at_requests, requests, "%s: at it" % things[i])


func test_r5_a_long_story_scrolls() -> void:
	var main: Main = _main()
	var party: Party = main.simulation.party
	var short: AwayWindow = await _report_on(main, _home_report(party))
	assert_false(short.scroll.get_v_scroll_bar().visible, "an ordinary story does not scroll")
	short.close()
	var window: AwayWindow = await _report_on(main, _filled(_home_report(party), party))
	var whole: Rect2 = window.get_global_rect()
	assert_true(window.scroll.get_v_scroll_bar().visible, "(the fullest does)")
	assert_gte(whole.position.y, HudFrame.FRAME_TOP + PlacePanel.HEIGHT, "below the top band")
	assert_lte(whole.end.y, HudFrame.frames_line(ROOM_SMALL), "above the hero frames")
	assert_gt(window.scroll.size.y, 4.0 * UiText.LINE_HEIGHT, "several lines of it are seen")
	var kept: Array[Control] = [window.banner, window.close_button_bottom, window.waits_heading]
	kept.append_array(window.gain_plates)
	kept.append_array(window.show_buttons)
	for piece: Control in kept:
		assert_true(whole.encloses(piece.get_global_rect()), "%s in view" % piece.name)
		assert_false(window.scroll.is_ancestor_of(piece), "%s does not scroll away" % piece.name)
	for row: AwayStory.Row in AwayStory.rows(_filled(_home_report(party), party), party):
		assert_string_contains(window.text(), row.text())
