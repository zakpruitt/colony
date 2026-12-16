extends MainFixture
## Acceptance tests for specs/247-charms-worn-and-seen/spec.md, one per requirement, each with
## its other case. R9 (the wiki) is docs/wiki/monsters.html, read by Zak.
##
## A find is sent through the world as the simulation reports one (the charm given, its
## CHARM_FOUND among the simulation's events), fresh or too old to animate; R6 plays a real replay
## with the Slime's charm made certain.

const JELLY: StringName = &"jelly_bead"
const BAT: StringName = &"bat_ear"
const SILK: StringName = &"silk_knot"
const HOUND: StringName = &"hound_whistle"
const LANTERN: StringName = &"wraith_lantern"
## What each charm does at rank 1, as a player would say it.
const SAID: Dictionary[StringName, String] = {
	&"jelly_bead": "When struck, 15% chance to slow the striker by 40% for 3 s",
	&"bat_ear": "When struck, 10% chance to let the wearer dodge 50% of strikes for 2 s",
	&"silk_knot": "Every 6th strike weakens the target by 20% for 3 s",
	&"goblin_coin": "Each kill hastes the wearer by 25% for 3 s",
	&"mud_heart": "Starting a fight shields the wearer for 8% of its health, for 8 s",
	&"hound_whistle": "Starting a fight hastes the wearer by 30% for 4 s",
	&"ogre_knuckle":
	"Each crit deals 50% of the wearer's damage to all within 1.5 tiles of the target",
	&"knucklebone": "Every 5th strike hits 50% harder",
	&"ghoul_tooth": "On a hit, 10% chance to heal the wearer for 2% of its health",
	&"wraith_lantern":
	"Once a fight, falling below 30% health makes the wearer untouchable for 2 s",
	&"imp_cinder":
	"On a hit, 12% chance to burn the target for 30% of the wearer's damage a second, for 3 s",
	&"beetle_shard": "When struck, 15% chance to deal 60% of the wearer's damage to the striker",
	&"horror_eye": "On a hit, 10% chance to mark the target to take 20% more for 4 s",
}
## Frames a resting Hero page is watched for a draw.
const QUIET_FRAMES: int = 60
## The fewest pixels two pictures' shapes differ by, so each is told from the others.
const LEAST_APART: int = 12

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


## Charm [param id] found once more, reported [param ago] ticks back (0: now) and heard in one
## frame of the world, the HUD, the milestones and the moment.
func _charm_found(main: Main, id: StringName, ago: int = 0) -> void:
	var sim: Simulation = main.simulation
	assert_true(sim.charms.give(id), "(%s is found)" % id)
	var event := SimEvent.new(
		SimEvent.Kind.CHARM_FOUND,
		sim.tick - ago,
		Expedition.FIRST_MONSTER_ID,
		Content.charm_ids().find(id),
		sim.charms.rank(id)
	)
	sim._events.append(event)
	_frame(main, 0, STEP, [&"hud", &"milestones", &"moment"])


## Charm [param id] found [param times] times, quietly.
static func _give(sim: Simulation, id: StringName, times: int) -> void:
	for i: int in times:
		sim.charms.give(id)


## [param hero]'s window in [param main] open on its Hero page, a frame on.
func _hero_page(main: Main, hero: Hero) -> HeroWindow:
	main.hud.hero_windows.open(hero.id, HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	return main.hud.hero_windows.window_of(hero.id)


## The hero of class [param class_id] going down in [param main].
static func _of_class(main: Main, class_id: StringName) -> Hero:
	for hero: Hero in main.simulation.party.heroes:
		if hero.class_id == class_id:
			return hero
	return null


## The charm pops showing in [param main]'s world.
static func _pops(main: Main) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node: Node2D in main.world.fx.nodes(CharmPops.BUDGET):
		if node is CharmPops.Pop:
			found.append(node)
	return found


func _canvas_items_under(node: Node, into: Array[CanvasItem]) -> void:
	if node is CanvasItem:
		into.append(node as CanvasItem)
	for child: Node in node.get_children():
		_canvas_items_under(child, into)


## The colours of [param picture], as hex, each with its count of pixels; clear ones left out.
static func _colours_of(picture: Texture2D) -> Dictionary[String, int]:
	var image: Image = picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	var counts: Dictionary[String, int] = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a > 0.0:
				var hex: String = pixel.to_html(false)
				counts[hex] = counts.get(hex, 0) + 1
	return counts


## The area whose monsters drop charm [param id].
static func _area_of(id: StringName) -> StringName:
	var monster: StringName = Content.charm(id).monster
	for area: StringName in Content.area_ids():
		if Content.area(area).monsters.has(monster):
			return area
	return &""


## The article a name takes, by its first letter (a fixed list, so the game's own rule is not
## its own proof): [code]an[/code] before a vowel.
static func _article(named: String, capital: bool = false) -> String:
	var vowel: bool = named.left(1).to_lower() in ["a", "e", "i", "o", "u"]
	var said: String = "an" if vowel else "a"
	return said.capitalize() if capital else said


# --- R1 ------------------------------------------------------------------------


func test_r1_thirteen_pictures() -> void:
	var ids: Array[StringName] = Content.charm_ids()
	assert_eq(ids.size(), 13, "(thirteen charms)")
	var sheet: PixelSheet = PixelSheet.load_sheet("res://assets/sprites/ui/pictures_charms.png")
	assert_not_null(sheet, "a sheet of the charms' pictures")
	if sheet == null:
		return
	var parts: Array[StringName] = []
	for part: String in sheet.part_names:
		parts.append(StringName(part))
	assert_eq(parts, ids, "a part a charm, in their order")
	assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "a Deepglow sheet")
	var shapes: Array[Image] = []
	for id: StringName in ids:
		var picture: Texture2D = UiIcon.picture(id)
		assert_not_null(picture, "%s: a picture" % id)
		if picture == null:
			return
		assert_eq(picture.get_size(), Vector2(16, 16), "%s: 16x16" % id)
		var area: StringName = _area_of(id)
		var light: Array[String] = []
		for step: String in ["_light", "_light_hot", "_light_dim", "_flora", "_flora_2"]:
			light.append(Deepglow.colour(StringName(String(area) + step)).to_html(false))
		var dark: Array[String] = [
			Deepglow.colour(&"fill").to_html(false), Deepglow.colour(&"mid").to_html(false)
		]
		var white: String = Deepglow.colour(&"white").to_html(false)
		var counts: Dictionary[String, int] = _colours_of(picture)
		var lit: int = 0
		var black: int = 0
		for hex: String in counts:
			assert_true(
				light.has(hex) or dark.has(hex) or hex == white,
				"%s: #%s is black or a step of %s's light" % [id, hex, area]
			)
			if light.has(hex):
				lit += counts[hex]
			if dark.has(hex):
				black += counts[hex]
		assert_gte(lit, 8, "%s: lit in its area's light" % id)
		assert_gt(black, 0, "%s: black" % id)
		assert_lte(counts.get(white, 0) as int, 3, "%s: white only at its hottest point" % id)
		shapes.append(picture.get_image())
	for a: int in shapes.size():
		for b: int in range(a + 1, shapes.size()):
			var apart: int = 0
			for y: int in 16:
				for x: int in 16:
					var one: bool = shapes[a].get_pixel(x, y).a > 0.0
					if one != (shapes[b].get_pixel(x, y).a > 0.0):
						apart += 1
			assert_gte(apart, LEAST_APART, "%s told from %s" % [ids[a], ids[b]])


# --- R2 ------------------------------------------------------------------------


func test_r2_on_the_hero_page() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	var knight: Hero = _of_class(main, &"knight")
	var rogue: Hero = _of_class(main, &"rogue")
	var shown: HeroWindow = _hero_page(main, knight)
	var page: HeroPage = shown.hero_page
	var charms: HeroCharms = page.charms
	assert_not_null(charms, "the Hero page holds the charms")
	if charms == null:
		return
	assert_eq(charms.heading.text, "Charm", "the word Charm")
	assert_eq(_colour(charms.heading), _colour(page.stats_heading), "in the headings' colour")
	assert_eq(charms.position.x, 0.0, "from the page's left")
	assert_eq(charms.size.x, page.size.x, "across its whole width")
	var columns: float = maxf(
		page.stats.position.y + page.stats.size.y, page.skills.position.y + page.skills.size.y
	)
	assert_gt(charms.position.y, columns, "under the stats and skills")
	assert_eq(charms.worn_name.text, "No charm worn", "none worn")
	assert_eq(charms.worn_name.position.y, charms.heading.position.y, "after Charm, on its line")
	assert_gt(charms.worn_name.position.x, charms.heading.position.x, "(after it)")
	assert_false(charms.worn_icon.visible, "no picture")
	# One worn, at rank 2.
	_give(sim, JELLY, 3)
	sim.charms.wear(&"knight", JELLY)
	_frame(main, 1)
	var def: CharmDef = Content.charm(JELLY)
	assert_true(charms.worn_icon.visible, "its picture")
	assert_eq(charms.worn_icon.picture_rect.texture, UiIcon.picture(JELLY), "the charm's")
	assert_eq(charms.worn_name.text, "Jelly Bead", "its name")
	assert_gte(charms.heading.position.x, charms.worn_icon.size.x, "Charm right of the slot")
	assert_eq(charms.heading.position.y, charms.worn_name.position.y, "on the name's line")
	assert_gt(
		charms.worn_name.position.x,
		charms.heading.position.x + WindowText.ink(charms.heading),
		"the name after it"
	)
	assert_eq(charms.heading.position.y, charms.worn_icon.position.y, "no heading line of its own")
	assert_eq(charms.worn_pips.filled, 2, "its rank as pips")
	assert_eq(charms.worn_pips.count, 5, "of five")
	assert_eq(charms.worn_line.text, HeroCharms.does_text(def, 2), "what it does at its rank")
	assert_eq(charms.worn_line.text, "When struck, 20% chance to slow the striker by 40% for 3 s")
	# Its numbers are its data's.
	var effect: AbilityEffect = def.ability.effects[0]
	var seconds: float = effect.seconds
	effect.seconds = 7.0
	var changed: String = HeroCharms.does_text(def, 1)
	effect.seconds = seconds
	assert_eq(
		changed, "When struck, 15% chance to slow the striker by 40% for 7 s", "read from the data"
	)
	# Every charm says what it does as a plain sentence, at rank 1.
	for id: StringName in SAID:
		assert_eq(HeroCharms.does_text(Content.charm(id), 1), SAID[id], "%s, in words" % id)
	assert_eq(SAID.keys().size(), Content.charm_ids().size(), "(every charm)")
	# The collection.
	var ids: Array[StringName] = []
	for cell: CharmCell in charms.cells:
		ids.append(cell.charm_id)
	assert_eq(ids, Content.charm_ids(), "a cell a charm, in order")
	var under: float = charms.worn_icon.position.y + charms.worn_icon.size.y
	for cell: CharmCell in charms.cells:
		assert_eq(cell.icon.size, Vector2(24, 24), "%s: 24 pixels square" % cell.charm_id)
		assert_gte(cell.position.y, under, "%s: in a row under the one worn" % cell.charm_id)
		assert_eq(cell.position.y, charms.cells[0].position.y, "%s: one row" % cell.charm_id)
		assert_gte(cell.pips.position.y, cell.icon.size.y, "%s: its pips under it" % cell.charm_id)
	var worn: CharmCell = charms.cell_of(JELLY)
	assert_eq(worn.icon.picture_rect.texture, UiIcon.picture(JELLY), "a found one's picture")
	assert_true(worn.pips.visible, "and its rank")
	assert_eq(worn.pips.filled, 2, "rank 2")
	assert_true(worn.lit, "the one this hero wears is lit")
	assert_eq(worn.icon.frame_colour(), CharmCell.LIT, "framed lit")
	# One another hero wears.
	_give(sim, BAT, 1)
	sim.charms.wear(&"rogue", BAT)
	_frame(main, 1)
	var other: CharmCell = charms.cell_of(BAT)
	assert_false(other.lit, "not lit")
	assert_eq(other.icon.frame_colour(), ClassTint.of(rogue), "in the Rogue's colour")
	assert_eq(other.icon.tint, ClassTint.of(rogue), "washed in it")
	assert_eq(other.pips.filled, 1, "rank 1")
	# One found and worn by nobody, and one not found.
	sim.charms.wear(&"rogue", &"")
	_frame(main, 1)
	assert_eq(other.icon.frame_colour(), UiColours.SOFT, "found and unworn: a plain frame")
	var hidden: CharmCell = charms.cell_of(SILK)
	assert_eq(hidden.icon.picture_rect.texture, UiIcon.silhouette(SILK), "a silhouette")
	assert_false(hidden.pips.visible, "no rank")
	assert_null(charms.cell_of(&"no_such_charm"), "no cell for an unknown id")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_click_wears_it() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	var knight: Hero = _of_class(main, &"knight")
	var rogue: Hero = _of_class(main, &"rogue")
	_give(sim, BAT, 1)
	_give(sim, JELLY, 1)
	sim.charms.wear(&"rogue", BAT)
	_frame(main, 1)
	var rogues: HeroCharms = _hero_page(main, rogue).hero_page.charms
	var knights: HeroCharms = _hero_page(main, knight).hero_page.charms
	await _frames()
	assert_eq(rogues.worn_name.text, "Bat Ear", "(the Rogue wears it)")
	# Taken from the Rogue by a click on the Knight's page.
	_click(main, knights.cell_of(BAT).icon)
	assert_eq(sim.charms.worn_by(&"knight"), &"", "(a command waits for the next step)")
	_frame(main, 1)
	assert_eq(sim.charms.worn_by(&"knight"), BAT, "the Knight wears it")
	assert_eq(sim.charms.worn_by(&"rogue"), &"", "taken from the Rogue")
	assert_eq(knights.worn_name.text, "Bat Ear", "the Knight's page, that frame")
	assert_true(knights.cell_of(BAT).lit, "lit there")
	assert_eq(rogues.worn_name.text, "No charm worn", "the Rogue's page, that frame")
	assert_eq(
		rogues.cell_of(BAT).icon.frame_colour(), ClassTint.of(knight), "the Knight's on the Rogue's"
	)
	# Another, then taken off.
	_click(main, knights.cell_of(JELLY).icon)
	_frame(main, 1)
	assert_eq(sim.charms.worn_by(&"knight"), JELLY, "a click on another wears that")
	_click(main, knights.cell_of(JELLY).icon)
	_frame(main, 1)
	assert_eq(sim.charms.worn_by(&"knight"), &"", "a click on the one worn takes it off")
	assert_eq(knights.worn_name.text, "No charm worn", "said that frame")
	# One not found does nothing.
	_click(main, knights.cell_of(SILK).icon)
	_frame(main, 1)
	assert_eq(sim.charms.worn_by(&"knight"), &"", "a silhouette wears nothing")
	# A benched hero's page.
	var class_id: StringName = add_recruit_class()
	sim.party.gold = 1_000_000_000
	for resource: StringName in Content.resource_ids():
		sim.party.set_resource(resource, 1_000_000)
	ArtifactFinds._find(sim.expedition, class_id, knight.id)
	_frame(main, 1)
	sim.roster.recruit(class_id)
	_frame(main, 1)
	assert_eq(sim.party.bench.size(), 1, "(a hero on the bench)")
	var benched: Hero = sim.party.bench[0]
	main.hud.hero_windows.open_hero(benched.id)
	var bench: HeroWindow = main.hud.hero_windows.window_of(benched.id)
	bench.pages.choose(HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	await _frames()
	var benchs: HeroCharms = bench.hero_page.charms
	_click(main, benchs.cell_of(JELLY).icon)
	_frame(main, 1)
	assert_eq(sim.charms.worn_by(class_id), JELLY, "a benched hero wears it")
	assert_eq(benchs.worn_name.text, "Jelly Bead", "its page says so, that frame")
	_click(main, benchs.cell_of(JELLY).icon)
	_frame(main, 1)
	assert_eq(sim.charms.worn_by(class_id), &"", "and takes it off")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_cells_tooltip() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	var knight: Hero = _of_class(main, &"knight")
	var charms: HeroCharms = _hero_page(main, knight).hero_page.charms
	var tip: UiTip = main.ui.tip
	_give(sim, JELLY, 3)
	sim.charms.wear(&"knight", JELLY)
	_frame(main, 1)
	var def: CharmDef = Content.charm(JELLY)
	var said: String = tip.text_for(charms.cell_of(JELLY).icon)
	assert_string_contains(said, "Jelly Bead, rank 2", "its name and rank")
	assert_string_contains(said, HeroCharms.does_text(def, 2), "what it does now")
	assert_string_contains(said, "At rank 3: " + HeroCharms.does_text(def, 3), "and next")
	assert_string_contains(said, "3 more to rank 3", "the finds still needed")
	assert_string_contains(said, "Worn by the Knight", "who wears it")
	sim.charms.wear(&"knight", &"")
	_give(sim, JELLY, 2)
	_frame(main, 1)
	said = tip.text_for(charms.cell_of(JELLY).icon)
	assert_string_contains(said, "1 more to rank 3", "one find to go")
	assert_string_contains(said, "Worn by nobody", "nobody")
	_give(sim, JELLY, 10)
	_frame(main, 1)
	said = tip.text_for(charms.cell_of(JELLY).icon)
	assert_string_contains(said, "Jelly Bead, rank 5", "the highest")
	assert_false(said.contains("At rank 6"), "no rank past it")
	assert_false(said.contains("more to rank"), "nothing more to find")
	# Not found: where to look, then who drops it.
	assert_false(sim.expedition.travel.is_open(&"old_crypt"), "(the Old Crypt is closed)")
	var hidden: String = tip.text_for(charms.cell_of(LANTERN).icon)
	assert_string_contains(hidden, "Old Crypt", "the area to look in")
	assert_false(hidden.contains("1 in"), "and only the area")
	assert_false(hidden.contains("Wraith"), "no monster yet")
	sim.expedition.travel.open[&"old_crypt"] = true
	hidden = tip.text_for(charms.cell_of(LANTERN).icon)
	assert_string_contains(hidden, "Wraith: 1 in 500", "once open, who drops it and how rarely")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_find_is_an_event() -> void:
	var main: Main = _far_in()
	var moment: UiMoment = main.ui.moment
	var journal: Journal = main.hud.journal
	var def: CharmDef = Content.charm(JELLY)
	_charm_found(main, JELLY)
	var line: String = "It dropped from a Slime. Wear it on the Hero page."
	assert_true(_banner_says(main, "Jelly Bead found!", line), "the grand banner, its two lines")
	_frame(main, 0, STEP, [&"moment"])
	assert_eq(moment.shown_headline(), "Jelly Bead found!", "it shows")
	assert_eq(moment._shown.picture, UiIcon.picture(JELLY), "with the charm's picture")
	assert_false(moment._shown.quiet, "its sound playing")
	assert_eq(journal.sentence_of(0), "A Slime dropped a Jelly Bead!", "the journal's line")
	assert_eq(journal.tone_of(0), UiColours.GOLD, "in gold")
	# Found again, no rank: the line alone.
	moment.banner_clicked()
	for i: int in 30:
		_frame(main, 0, STEP, [&"moment"])
	moment._waiting.clear()
	var lines: int = journal.count()
	_charm_found(main, JELLY)
	assert_eq(moment.waiting(), 0, "no banner for a find that ranks nothing")
	assert_eq(journal.count(), lines + 1, "a line")
	assert_eq(journal.sentence_of(0), "Another Jelly Bead: 1 more to rank 2", "its line")
	assert_eq(journal.tone_of(0), UiColours.GOLD, "in gold")
	# A new rank: the upgrade's banner.
	_charm_found(main, JELLY)
	assert_true(
		_banner_says(main, "Jelly Bead, rank 2", HeroCharms.does_text(def, 2)), "a rank's banner"
	)
	assert_eq(journal.sentence_of(0), "Jelly Bead reached rank 2", "its line")
	# Stale: the line alone.
	moment._waiting.clear()
	lines = journal.count()
	_charm_found(main, BAT, World.ANIMATE_TICKS + 1)
	assert_false(moment.holds("Bat Ear found!"), "a stale find has no banner")
	assert_eq(journal.count(), lines + 1, "but a line")
	assert_eq(journal.sentence_of(0), "A Cave bat dropped a Bat Ear!", "the stale find's line")
	# Every name takes its own article, a pet's lines too.
	for id: StringName in Content.charm_ids():
		var charm: CharmDef = Content.charm(id)
		var monster: String = Content.monster(charm.monster).display_name
		var who: String = _article(monster) + " " + monster
		var found: String = CharmWords.journal_line(charm, CharmWords.Find.FIRST, 1)
		var said: String = (
			"%s dropped %s %s!"
			% [
				_article(monster, true) + " " + monster,
				_article(charm.display_name),
				charm.display_name
			]
		)
		assert_eq(found, said, "%s: the journal's articles" % id)
		assert_string_contains(CharmWords.banner_line(charm), "from %s." % who, "the banner's")
		assert_string_contains(CharmWords.away_found(charm, 1), "by %s" % who, "the away line's")
	assert_eq(
		CharmWords.journal_line(Content.charm(&"ogre_knuckle"), CharmWords.Find.FIRST, 1),
		"An Ogre dropped an Ogre Knuckle!",
		"an Ogre"
	)
	for monster: StringName in Content.monster_ids():
		var named: String = Content.monster(monster).display_name
		var dropper: String = PetsTab.dropper(monster)
		if not dropper.begins_with("the "):
			assert_eq(
				dropper, "%s %s" % [_article(named), named], "%s: the pets' dropper" % monster
			)
	assert_string_contains(PetsTab.away_line(&"gloop", &"ogre"), "by an Ogre", "a pet's line too")


# --- R6 ------------------------------------------------------------------------


func test_r6_away() -> void:
	var def: CharmDef = Content.charm(JELLY)
	var odds: int = def.one_in
	def.one_in = 1
	var replay := AwayReplay.new(Simulation.new(Main.SIMULATION_SEED), 1800.0)
	replay.run(60_000_000)
	def.one_in = odds
	assert_true(replay.is_done(), "(the replay ran)")
	var rank: int = replay.simulation.charms.rank(JELLY)
	assert_gt(rank, 1, "(found and ranked up while away)")
	var rows: Array[AwayStory.Row] = AwayStory.rows(replay.report, replay.simulation.party)
	var expected: String = "Found Jelly Bead, dropped by a Slime, now rank %d" % rank
	var found_at: int = -1
	var slain_at: int = -1
	var charm_rows: int = 0
	for i: int in rows.size():
		if rows[i].text() == expected:
			found_at = i
		if rows[i].text().contains("Jelly Bead"):
			charm_rows += 1
		if rows[i].label == "Slain":
			slain_at = i
	assert_gt(found_at, 0, "a line for the charm: %s" % expected)
	assert_eq(charm_rows, 1, "one line for it")
	assert_lt(found_at, slain_at, "above the counts")
	assert_eq(rows[found_at].tone, UiColours.GOLD, "in gold")
	var window := AwayWindow.new(replay.report, replay.simulation.party)
	add_child_autofree(window)
	var shown: Label = window.labels[found_at - 1]
	assert_eq(shown.text, expected, "(the window's row)")
	assert_eq(_colour(shown), UiColours.colour(UiColours.GOLD), "drawn gold")
	# A charm found before, ranked up while away.
	var before := Simulation.new(Main.SIMULATION_SEED)
	before.charms.give(JELLY)
	before.charms.give(JELLY)
	def.one_in = 1
	var again := AwayReplay.new(before, 30.0)
	again.run(60_000_000)
	def.one_in = odds
	var ranked: int = before.charms.rank(JELLY)
	assert_gt(ranked, 1, "(ranked up while away)")
	var texts: Array[String] = []
	for row: AwayStory.Row in AwayStory.rows(again.report, before.party):
		texts.append(row.text())
	assert_has(texts, "Jelly Bead reached rank %d" % ranked, "a rank's line")
	# Time away with no find.
	var quiet := AwayReplay.new(Simulation.new(Main.SIMULATION_SEED), 600.0)
	quiet.run(60_000_000)
	assert_eq(quiet.simulation.charms.found(), [] as Array[StringName], "(nothing found)")
	for row: AwayStory.Row in AwayStory.rows(quiet.report, quiet.simulation.party):
		for id: StringName in Content.charm_ids():
			var named: String = Content.charm(id).display_name
			assert_false(row.text().contains(named), "no line: %s" % row.text())


# --- R7 ------------------------------------------------------------------------


func test_r7_seen_at_work() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	var knight: Hero = _of_class(main, &"knight")
	end_fight(sim)
	_give(sim, HOUND, 1)
	sim.charms.wear(&"knight", HOUND)
	_frame(main, 1)
	# A real fight: as it starts the Knight's charm pops over it.
	var popped: bool = false
	for i: int in 2400:
		_frame(main, 1)
		if not _pops(main).is_empty():
			popped = true
			break
	assert_true(popped, "a worn charm acting pops its picture")
	if not popped:
		return
	var pop: CharmPops.Pop = _pops(main)[0]
	var sprite: CharacterSprite = main.world.character(knight.id)
	assert_eq(pop.follow_id, knight.id, "over the wearer")
	assert_eq(pop.texture, UiIcon.picture(HOUND), "the charm's picture")
	var head: float = SpriteBounds.body_rect(sprite).position.y
	assert_lte(pop.box().end.y, head, "over its head")
	assert_almost_eq(pop.box().get_center().x, sprite.position.x, 1.0, "in its middle")
	for text: Node2D in main.world.fx.nodes(&"ability_name"):
		assert_ne((text as FxText).text, Content.charm(HOUND).display_name, "no name written")
	# Half a second, then gone.
	_frame(main, 0, 0.45)
	assert_eq(_pops(main).size(), 1, "still there under half a second")
	_frame(main, 0, 0.1)
	assert_eq(_pops(main).size(), 0, "gone after half a second")
	# No move at all starts on it: out of the fight, with the body still, a fresh one pops and
	# the body plays nothing.
	end_fight(sim)
	var used := func(source: int, tick: int) -> SimEvent:
		var made := SimEvent.new(SimEvent.Kind.ABILITY_USED, tick, source, source)
		made.ability_id = HOUND
		return made
	var cleric: Hero = _of_class(main, &"cleric")
	var body: CharacterSprite = main.world.character(cleric.id)
	for i: int in 600:
		if body.moves.names().is_empty() and _pops(main).is_empty():
			break
		_frame(main, 1)
	assert_eq(body.moves.names(), [] as Array[StringName], "(the body still)")
	sim._events.append(used.call(cleric.id, sim.tick) as SimEvent)
	_frame(main, 0)
	assert_eq(_pops(main).size(), 1, "(a fresh one pops)")
	assert_eq(body.moves.names(), [] as Array[StringName], "the body makes no move for it")
	# At most once a second a hero.
	var pops: CharmPops = main.effects.ability_effects.charm_pops
	var start: int = sim.tick + GamePace.ticks_in(10.0)
	assert_true(pops.pop(used.call(knight.id, start) as SimEvent), "a pop")
	assert_false(pops.pop(used.call(knight.id, start) as SimEvent), "not twice in a second")
	var later: int = start + GamePace.ticks_in(0.9)
	assert_false(pops.pop(used.call(knight.id, later) as SimEvent), "nor 0.9 s after")
	later = start + GamePace.ticks_in(1.0)
	assert_true(pops.pop(used.call(knight.id, later) as SimEvent), "a second on, again")
	# A stale one starts nothing, from a hero with no pop yet.
	var rogue: Hero = _of_class(main, &"rogue")
	var before: int = _pops(main).size()
	sim._events.append(used.call(rogue.id, sim.tick - World.ANIMATE_TICKS - 1) as SimEvent)
	_frame(main, 0)
	assert_eq(_pops(main).size(), before, "a stale charm pops nothing")
	# Under the budget, from another hero with no pop yet.
	var mage: Hero = _of_class(main, &"mage")
	main.world.fx.clear()
	for i: int in FxPool.ABILITY:
		main.world.fx.add(FxParticle.new(), CharmPops.BUDGET)
	assert_false(pops.pop(used.call(mage.id, start) as SimEvent), "none past the budget")
	main.world.fx.clear()
	assert_true(pops.pop(used.call(mage.id, start) as SimEvent), "(and one under it)")


# --- R8 ------------------------------------------------------------------------


func test_r8_it_fits_and_rests() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		for every: bool in [false, true]:
			var main: Main = _main(room)
			var sim: Simulation = main.simulation
			if every:
				for id: StringName in Content.charm_ids():
					_give(sim, id, CharmDef.finds_for(CharmDef.HIGHEST_RANK))
				var ids: Array[StringName] = Content.charm_ids()
				for i: int in sim.party.heroes.size():
					sim.charms.wear(sim.party.heroes[i].class_id, ids[i])
			_frame(main, 1)
			for hero: Hero in sim.party.heroes:
				var what: String = (
					"%s %s %s" % [room, hero.class_id, "all at rank 5" if every else "none found"]
				)
				var shown: HeroWindow = _hero_page(main, hero)
				_frame(main, 0)
				await _frames()
				_check_charms_fit(shown, what)
				if every:
					_check_lines_fit(shown.hero_page.charms, what)
				shown.close()
				main.hud.advance(STEP)
			main.free()
	# An open, resting page draws nothing.
	var still: Main = _main(ROOM_LARGE)
	_give(still.simulation, JELLY, 6)
	still.simulation.charms.wear(&"knight", JELLY)
	_frame(still, 1)
	var resting: HeroWindow = _hero_page(still, _of_class(still, &"knight"))
	for i: int in 30:
		_frame(still, 0)
		await get_tree().process_frame
	var items: Array[CanvasItem] = []
	_canvas_items_under(resting.hero_page.charms, items)
	assert_gt(items.size(), 30, "(the charms' parts)")
	var draws: Array[String] = []
	for item: CanvasItem in items:
		item.draw.connect(func() -> void: draws.append(String(item.name)))
	for i: int in QUIET_FRAMES:
		_frame(still, 0)
		await get_tree().process_frame
	assert_eq(draws, [] as Array[String], "nothing drawn at rest")


## [param shown]'s Hero page fits as R8 says: no taller than its tallest talent tree, so the
## window is the height its trees give it and nothing scrolls; every part of the charms inside
## the page, clear of the columns and of each other.
func _check_charms_fit(shown: HeroWindow, what: String) -> void:
	var page: HeroPage = shown.hero_page
	var charms: HeroCharms = page.charms
	assert_lte(page.size.y, shown.abilities.base_height(), "%s: no taller than the tree" % what)
	assert_false(shown.scrolls(), "%s: nothing scrolls" % what)
	var whole: Rect2 = page.get_global_rect()
	var window: Rect2 = shown.get_global_rect()
	var columns: float = maxf(
		page.stats.get_global_rect().end.y, page.skills.get_global_rect().end.y
	)
	var placed: Array[Rect2] = []
	var told: Array[String] = []
	for label: Label in [charms.heading, charms.worn_name, charms.worn_line]:
		if not label.visible:
			continue
		var ink := Rect2(
			label.get_global_rect().position, Vector2(WindowText.ink(label), UiText.LINE_HEIGHT)
		)
		placed.append(ink)
		told.append(String(label.name))
	for control: Control in [charms.worn_icon, charms.worn_pips]:
		if control.visible:
			placed.append(control.get_global_rect())
			told.append(String(control.name))
	for cell: CharmCell in charms.cells:
		placed.append(cell.get_global_rect())
		told.append(String(cell.charm_id))
	for i: int in placed.size():
		assert_true(whole.grow(0.5).encloses(placed[i]), "%s: %s in the page" % [what, told[i]])
		assert_true(window.grow(0.5).encloses(placed[i]), "%s: %s in the window" % [what, told[i]])
		assert_gt(placed[i].position.y, columns, "%s: %s under the columns" % [what, told[i]])
		for j: int in range(i + 1, placed.size()):
			assert_false(
				placed[i].intersects(placed[j]), "%s: %s clear of %s" % [what, told[i], told[j]]
			)


## Every charm's line at every rank, worn, ends inside the page of [param charms].
func _check_lines_fit(charms: HeroCharms, what: String) -> void:
	for id: StringName in Content.charm_ids():
		for rank: int in range(1, CharmDef.HIGHEST_RANK + 1):
			var line: String = HeroCharms.does_text(Content.charm(id), rank)
			var end: float = charms.worn_line.position.x + UiText.width(line)
			assert_lte(end, charms.size.x, "%s: %s's line at rank %d fits" % [what, id, rank])


# --- R10 -----------------------------------------------------------------------


func test_r10_the_tallys_name_column() -> void:
	var widest: int = UiText.width("Others")
	for id: StringName in Content.ability_ids():
		widest = maxi(widest, UiText.width(Content.ability(id).display_name))
	for named: String in [AbilityCredit.STRIKES, AbilityCredit.HEALS]:
		widest = maxi(widest, UiText.width(named))
	for kind: int in AbilityEffect.Status.size():
		widest = maxi(widest, UiText.width(ShownStatus.status_name(kind)))
	for id: StringName in Content.charm_ids():
		widest = maxi(widest, UiText.width(Content.charm(id).display_name))
	assert_eq(TallyText.ability_name_width(), widest, "as wide as the widest name")
	# A charm's name the widest of all.
	var def: CharmDef = Content.charm(JELLY)
	var named: String = def.display_name
	def.display_name = "Jelly Bead of the Long Deep Halls Beneath"
	var long: int = UiText.width(def.display_name)
	var measured: int = TallyText.ability_name_width()
	def.display_name = named
	assert_gt(long, widest, "(the longest name)")
	assert_eq(measured, long, "a charm's too")
	var main: Main = _far_in()
	var tally: TallyWindow = main.hud.tally
	assert_eq(tally.ability_name_width(), TallyText.ability_name_width(), "the window's column")
