extends SidePathFixture
## Acceptance tests for specs/398-heroes-at-camp-keep-up/spec.md, one per requirement or more. The
## tools' tests hold the rest: R6 is in tools/tests/runs/test_sim_options.py, and the hours of R2 in
## test_sim_hours.py beside it.

const SEED: int = 398
const DRILL: StringName = &"drill_yard"
## Who waits at camp: the first just recruited, the second at level 1, the third out on a trip or
## back from one.
const RECRUIT: StringName = &"mage"
const BEHIND: StringName = &"tinker"
const TRAVELLER: StringName = &"witch_doctor"
## Each reward, and the event that says it was given.
const REWARDS: Dictionary[String, SimEvent.Kind] = {
	"a kill": SimEvent.Kind.DIED,
	"a quest": SimEvent.Kind.QUEST_DONE,
	"a cache": SimEvent.Kind.CACHE_OPENED,
}
## The levels of the four as a reward comes, the lowest first, each hero a little XP into its own;
## that one is the level [method _party_short_of] raises a party to, able to do any quest.
const LEVELS: Array[int] = [QUEST_LEVEL, 13, 15, 14]
const INTO: int = 5
## Ticks after a reward in which many more are given.
const PLAYED_ON: int = 1200
## The Colony's shelf in its order: the gold of a building's first rank and how it grows, how many
## of each resource and how they grow, its ranks, what one gives, and whose guardian opens it.
const SHELF: Dictionary[StringName, Array] = {
	&"colony_banner": [4000, 1.188, 1, 1.243, 50, 0.02, &"mossy_hollow"],
	&"colony_rampart": [4000, 1.188, 1, 1.243, 50, 0.02, &"claypits"],
	&"trade_post": [60000, 10.0, 20, 5.0, 2, 1.0, &"claypits"],
	&"deep_lore": [10000, 1.3, 3, 1.39, 25, 0.04, &"old_crypt"],
	&"foragers": [8000, 1.45, 3, 1.3, 10, 0.02, &"mossy_hollow"],
	&"provisions": [25000, 1.7, 6, 1.4, 8, 2.0, &"old_crypt"],
}
## Where everything else in the camp stands, sprite pixels right of the fire.
const SPOTS: Dictionary[StringName, int] = {
	&"thing_deep_lore": -192,
	&"mouth": -176,
	&"thing_quick_march": -162,
	&"kiln": -120,
	&"bedroll_left": -92,
	&"thing_stout_armor": -90,
	&"thing_fat_purse": -79,
	&"tent_left": -64,
	&"thing_colony_banner": -64,
	&"seat_0": -44,
	&"seat_1": -24,
	&"fire": 0,
	&"seat_2": 24,
	&"seat_3": 44,
	&"tent_right": 64,
	&"pet_0": 84,
	&"thing_provisions": 85,
	&"bedroll_right": 92,
	&"pet_1": 94,
	&"thing_colony_rampart": 94,
	&"thing_sharp_blades": 97,
	&"pet_2": 104,
	&"thing_foragers": 112,
	&"beacon": 140,
	&"thing_field_medicine": 167,
	&"trader": 176,
	&"thing_trade_post": 187,
	&"trophy_0": 210,
	&"trophy_1": 226,
	&"trophy_2": 242,
	&"trophy_3": 258,
	&"apothecary": 300,
	&"board": 340,
	&"elder_tree": 404,
}
const RICH: int = 100_000_000
const SAVED_GOLD: int = 398

# --- Helpers -------------------------------------------------------------------


## A party about to be given [param reward], with no upgrade: the four at [constant LEVELS], the
## lowest in place [param lowest].
func _on_the_brink(reward: String, lowest: int = 0) -> Simulation:
	var sim: Simulation = null
	match reward:
		"a kill":
			sim = Simulation.new(SEED)
		"a quest":
			sim = _party_short_of(&"rune_stone")
		"a cache":
			var found: Vector2i = _find(1, false)
			sim = winding_simulation(found.x)
			raise_party(sim, QUEST_LEVEL)
			_stand_before(sim, 1, found.y, 1)
	for i: int in LEVELS.size():
		var hero: Hero = sim.party.heroes[(lowest + i) % LEVELS.size()]
		raise(hero, LEVELS[i])
		hero.gain_xp(INTO)
	return sim


## The least XP any of the four of [param sim] has.
static func _least(sim: Simulation) -> int:
	var xp: Array[int] = []
	for hero: Hero in sim.party.heroes:
		xp.append(hero.xp)
	xp.sort()
	return xp[0]


## [constant RECRUIT], [constant BEHIND] and [constant TRAVELLER] at [param sim]'s camp, the last
## with a trip [param left] ticks from back, or back and not collected for 0.
func _three_at_camp(sim: Simulation, left: int) -> void:
	bring_to_camp(sim, [RECRUIT])
	bench_hero(sim, Content.hero_class(BEHIND))
	bench_hero(sim, Content.hero_class(TRAVELLER), 3)
	var id: int = give_trip(sim, TRAVELLER, left)
	var state: Gathering.State = Gathering.State.OUT if left > 0 else Gathering.State.BACK
	assert_eq(sim.gathering.state_of(id), state, "setup: its trip")
	assert_eq(sim.party.bench.size(), 3, "setup: three at camp")


## Checks that every hero at [param sim]'s camp has the least XP any of the four has, with all that
## comes with it, and that [param events] told of just that. [param had] is each one's XP before.
func _check_kept_up(
	sim: Simulation, had: Dictionary[int, int], events: Array[SimEvent], what: String
) -> void:
	var least: int = _least(sim)
	for hero: Hero in sim.party.bench:
		var who: String = "%s, the %s" % [what, hero.class_id]
		var before := Hero.new(0, hero.def())
		before.gain_xp(had[hero.id])
		var after := Hero.new(0, hero.def())
		after.gain_xp(least)
		var skill: Array[StringName] = [hero.def().natural_skill()]
		assert_lt(had[hero.id], least, "setup: %s was behind" % who)
		assert_eq(hero.xp, least, "%s: the least XP any of the four has" % who)
		assert_eq(hero.level, after.level, "%s: its level" % who)
		assert_eq(hero.talent_points(), after.talent_points(), "%s: its points" % who)
		assert_eq(hero.microskills(), skill, "%s: its skill" % who)
		var told: Array[String] = []
		for level: int in range(before.level + 1, after.level + 1):
			told.append("LEVEL_UP %d" % level)
			if TalentRules.level_pays(level):
				told.append("TALENT_POINT_GAINED %d" % level)
			if level == hero.def().skill_level():
				told.append("MICROSKILL_LEARNED %d" % level)
		assert_eq(_told_of(events, hero.id), told, "%s: told as any hero's" % who)
		var given: int = 0
		for event: SimEvent in _of_kind(events, SimEvent.Kind.XP_GAINED):
			if event.target_id == hero.id:
				assert_true(event.flag, "%s: marked as given at camp" % who)
				given += event.amount
		assert_eq(given, least - had[hero.id], "%s: just what it was short of" % who)


## The levels, talent points and skill [param events] told of for hero [param id], in order.
static func _told_of(events: Array[SimEvent], id: int) -> Array[String]:
	var kinds: Array[SimEvent.Kind] = [
		SimEvent.Kind.LEVEL_UP, SimEvent.Kind.TALENT_POINT_GAINED, SimEvent.Kind.MICROSKILL_LEARNED
	]
	var told: Array[String] = []
	for event: SimEvent in _of_kinds(events, kinds):
		var levelled: bool = event.kind == SimEvent.Kind.LEVEL_UP
		if (event.target_id if levelled else event.source_id) == id:
			told.append("%s %d" % [SimEvent.Kind.find_key(event.kind), event.amount])
	return told


## The XP of each hero at [param sim]'s camp, by its id.
static func _xp_at_camp(sim: Simulation) -> Dictionary[int, int]:
	var xp: Dictionary[int, int] = {}
	for hero: Hero in sim.party.bench:
		xp[hero.id] = hero.xp
	return xp


## Plays [param sim] on, checking on every tick that nobody at camp is under the least of the four.
func _check_never_behind(sim: Simulation, what: String) -> void:
	var from: int = _least(sim)
	var wrong: String = ""
	for i: int in PLAYED_ON:
		sim.step()
		for hero: Hero in sim.party.bench:
			if wrong.is_empty() and hero.xp < _least(sim):
				wrong = "tick %d: the %s has %d of %d" % [i, hero.class_id, hero.xp, _least(sim)]
	assert_gt(_least(sim), from, "setup: %s, the four were given more" % what)
	assert_eq(wrong, "", "%s: nor behind after any other" % what)


## What each of the four of [param sim] was given in [param events], as (hero id, XP), and the XP
## each has now.
static func _given_the_four(sim: Simulation, events: Array[SimEvent]) -> Array[Vector2i]:
	var given: Array[Vector2i] = []
	for event: SimEvent in _of_kind(events, SimEvent.Kind.XP_GAINED):
		if sim.party.heroes.any(func(hero: Hero) -> bool: return hero.id == event.target_id):
			given.append(Vector2i(event.target_id, event.amount))
	for hero: Hero in sim.party.heroes:
		given.append(Vector2i(hero.id, hero.xp))
	return given


## The XP of the first cache opened in [param events] as [CacheReader] reads it, all told and for
## each hero; none for no cache.
static func _cache_read(events: Array[SimEvent]) -> Vector2i:
	var reader := CacheReader.new()
	for event: SimEvent in events:
		var pay: CacheReader.Pay = reader.heard(event)
		if pay != null:
			return Vector2i(pay.xp, pay.xp_each)
	return Vector2i.ZERO


## The journal's lines after its first [param before], oldest first, that tell of a level, a talent
## point or a skill.
func _growth_told(before: int) -> Array[String]:
	var lines: Array[String] = []
	for i: int in range(_hud.journal.count() - before - 1, -1, -1):
		var line: String = _hud.journal.sentence_of(i)
		if ["level", "talent point", "learned"].any(line.contains):
			lines.append(line)
	return lines


## The sounds of a gain [param sound] has started since it was last asked, in order.
static func _gains_heard(sound: SoundPlayer) -> Array[StringName]:
	var heard: Array[StringName] = []
	for started: StringName in sound.drain_started():
		if started in [&"level_up", UiMoment.SMALL_SOUND, UiMoment.GRAND_SOUND]:
			heard.append(started)
	return heard


## Plays until the four are next given XP, [param sound]'s clock running on with the ticks, so that
## its voices come free, and the banners after it: one put up then is dropping in. Returns what was
## told.
func _until_given(sound: SoundPlayer) -> Array[SimEvent]:
	_events.clear()
	var given: Callable = func() -> bool:
		sound._process(_tick_seconds)
		_ui.moment.advance(_tick_seconds)
		return _of_kind(_events, SimEvent.Kind.XP_GAINED).any(
			func(event: SimEvent) -> bool: return not event.flag
		)
	assert_true(_step_until(given, LIMIT_TICKS_5_MIN), "setup: the four are given XP")
	return _events.duplicate()


# --- R1 ------------------------------------------------------------------------


func test_r1_a_hero_at_camp_keeps_up() -> void:
	var trips: Array[int] = [100_000, 0, 100_000]  # out, back and not collected, out
	for i: int in REWARDS.size():
		var reward: String = REWARDS.keys()[i]
		var sim: Simulation = _on_the_brink(reward, i + 1)
		_three_at_camp(sim, trips[i])
		assert_false(sim.upgrades.any(), "setup: nothing bought")
		var had: Dictionary[int, int] = _xp_at_camp(sim)
		var events: Array[SimEvent] = run_until_told(sim, REWARDS[reward], ticks_in(240.0))
		_check_kept_up(sim, had, events, reward)
		_check_never_behind(sim, reward)


func test_r1_nobody_at_camp_overtakes_or_loses() -> void:
	var none: Array[String] = []
	for reward: String in REWARDS:
		var sim: Simulation = _on_the_brink(reward)
		var between: Hero = bench_hero(sim, Content.hero_class(RECRUIT), LEVELS[2])
		var ahead: Hero = bench_hero(sim, Content.hero_class(TRAVELLER), 40)
		var behind: Hero = bench_hero(sim, Content.hero_class(BEHIND))
		var had: Dictionary[int, int] = _xp_at_camp(sim)
		var events: Array[SimEvent] = run_until_told(sim, REWARDS[reward], ticks_in(240.0))
		assert_lt(_least(sim), between.xp, "setup: %s, more than the least of the four" % reward)
		assert_lt(between.xp, sim.party.heroes[2].xp, "setup: and less than one of them")
		for hero: Hero in [between, ahead]:
			var who: String = "%s, the %s" % [reward, hero.class_id]
			assert_eq(hero.xp, had[hero.id], "%s: keeps what it has" % who)
			for event: SimEvent in _of_kind(events, SimEvent.Kind.XP_GAINED):
				assert_ne(event.target_id, hero.id, "%s: told of none" % who)
			assert_eq(_told_of(events, hero.id), none, "%s: nor of a level" % who)
		# One with just as much is given nothing more.
		assert_eq(behind.xp, _least(sim), "%s: one was brought up" % reward)
		sim.expedition.bench.keep_up()
		var again: Array[SimEvent] = sim.expedition.drain_events()
		assert_eq(again.size(), 0, "%s: with as much, nobody is given any" % reward)
		# Everyone at the cap.
		var capped: Simulation = _on_the_brink(reward)
		bench_others(capped, 3)
		for hero: Hero in capped.party.roster():
			set_level(hero, Hero.LEVEL_CAP)
		events = run_until_told(capped, REWARDS[reward], ticks_in(240.0))
		events.append_array(run_ticks(capped, PLAYED_ON))
		assert_eq(_of_kind(events, SimEvent.Kind.XP_GAINED).size(), 0, "%s: none told" % reward)
		for hero: Hero in capped.party.roster():
			assert_eq(hero.xp, Hero.xp_for_level(Hero.LEVEL_CAP), "%s: at the cap" % reward)
		# The four alone at the cap: they are given nothing, and one below it is brought up all the
		# same, by this reward and no kill on the way to it.
		var topped: Simulation = _on_the_brink(reward)
		for hero: Hero in topped.party.heroes:
			set_level(hero, Hero.LEVEL_CAP)
		var below: Hero = bench_hero(topped, Content.hero_class(RECRUIT), 40)
		var short: int = Hero.xp_for_level(Hero.LEVEL_CAP) - below.xp
		events = run_until_told(topped, REWARDS[reward], ticks_in(240.0))
		var killed: bool = _has(events, SimEvent.Kind.DIED)
		assert_eq(killed, reward == "a kill", "setup: %s came first" % reward)
		var given: Array[Vector2i] = []
		for event: SimEvent in _of_kind(events, SimEvent.Kind.XP_GAINED):
			given.append(Vector2i(event.target_id, event.amount))
		var alone: Array[Vector2i] = [Vector2i(below.id, short)]
		assert_eq(given, alone, "%s: the one below the cap alone is given any" % reward)
		assert_eq(below.level, Hero.LEVEL_CAP, "%s: and stands at it" % reward)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_four_are_given_the_same() -> void:
	for reward: String in REWARDS:
		var given: Array[Array] = []
		var read: Array[Vector2i] = []
		for waiting: int in [0, 3]:
			var sim: Simulation = _on_the_brink(reward)
			bench_others(sim, waiting)
			assert_eq(sim.party.bench.size(), waiting, "setup: %d at camp" % waiting)
			var events: Array[SimEvent] = run_until_told(sim, REWARDS[reward], ticks_in(240.0))
			assert_gt(_given_the_four(sim, events).size(), 4, "setup: %s gave XP" % reward)
			events.append_array(run_ticks(sim, PLAYED_ON))
			given.append(_given_the_four(sim, events))
			read.append(_cache_read(events))
		assert_eq(given[1], given[0], "%s and what follows it: the same to each" % reward)
		assert_eq(read[1], read[0], "%s: and a cache is told as giving the same" % reward)
		assert_eq(read[0].x > 0, reward == "a cache", "setup: %s" % reward)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_drill_yard_is_gone() -> void:
	assert_null(Content.upgrade(DRILL), "no such upgrade")
	assert_false(UiIcon.has_picture(DRILL), "no picture")
	assert_false(CampSpots.SPOTS.has(&"thing_drill_yard"), "no place")
	var things: PixelSheet = PixelSheet.load_sheet(String(CampThings.SHEET))
	for look: int in [1, 2, 3]:
		assert_false(things.has_part(StringName("%s_%d" % [DRILL, look])), "no thing %d" % look)
	# The other six, in their order at their prices.
	var shelf: Array[StringName] = []
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		assert_false(def.opened_line.contains("Drill"), "%s's line as it opens" % id)
		if def.shelf == UpgradeDef.Shelf.CAMP:
			continue
		shelf.append(id)
		var priced: Array = [
			def.base_cost,
			def.cost_growth,
			def.resource_base,
			def.resource_growth,
			def.max_rank,
			def.per_rank,
			def.opened_by,
		]
		var today: Array = SHELF.get(id, [])
		assert_eq(priced, today, "%s: its prices, ranks and guardian" % id)
	var wanted: Array[StringName] = []
	wanted.assign(SHELF.keys())
	assert_eq(shelf, wanted, "the Colony's shelf")
	# The rest of the camp where it stood.
	assert_eq(CampSpots.SPOTS.size(), SPOTS.size(), "nothing else came or went")
	for spot: StringName in SPOTS:
		var stands: int = CampSpots.SPOTS.get(spot, 0)
		assert_eq(stands, SPOTS[spot], "%s where it stood" % spot)


func test_r3_six_buildings_by_six_keys() -> void:
	var sim := Simulation.new(SEED)
	for area: StringName in Content.area_ids():
		sim.expedition.travel.guardians_beaten[area] = true
	sim.party.gold = RICH
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, RICH)
	_make_hud(sim, true, Vector2i(960, 540))
	_ui.windows.open_window(ShopWindow.ID)
	_hud.shop.set_page(ShopWindow.Page.COLONY)
	_hud.shop.advance(0.0)
	await _frames()
	assert_false(_hud.shop.colony_scroll.get_v_scroll_bar().visible, "nothing to scroll")
	var seen: Rect2 = _hud.shop.colony_scroll.get_global_rect()
	var ids: Array[StringName] = []
	ids.assign(SHELF.keys())
	for i: int in ids.size():
		var row: ShopRow = Shelves.row_of(_hud.shop, ids[i])
		assert_true(seen.encloses(row.get_global_rect()), "%s: whole in the smallest room" % ids[i])
		assert_eq(row.key_label.text, str(i + 1), "%s: its key" % ids[i])
		press((KEY_1 + i) as Key)
		sim.step()
		assert_eq(sim.upgrades.rank(ids[i]), 1, "%s: which buys it" % ids[i])
	var gold: int = sim.party.gold
	press(KEY_7)
	sim.step()
	assert_eq(sim.party.gold, gold, "a seventh key buys nothing")
	assert_has(KeyBook.help_entries(), ["1-6", "Upgrade tabs: buy that upgrade"], "as Help says")


# --- R4 ------------------------------------------------------------------------


func test_r4_an_older_save_is_set_aside() -> void:
	assert_eq(Simulation.SAVE_VERSION, 15, "the save's version")
	var sim := Simulation.new(SEED)
	sim.party.gold = SAVED_GOLD
	var data: Dictionary = _through_json(sim.to_save())
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "today's save loads")
	data["version"] = 14
	assert_eq(
		Simulation.save_problems(data),
		PackedStringArray(["version: version 14, not 15"]),
		"one of version 14 is refused, for its version"
	)
	assert_null(Simulation.from_save(data), "and does not load")
	var text: String = JSON.stringify(data)
	var main: Main = main_on_save(text)
	assert_eq(main.simulation.party.gold, 0, "a new game begins")
	main.save_now()
	var aside: String = save_path() + SaveStore.REFUSED_SUFFIX
	assert_true(FileAccess.file_exists(aside), "the older save is set aside")
	if FileAccess.file_exists(aside):
		assert_eq(FileAccess.get_file_as_string(aside), text, "as it was")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_level_is_told_once() -> void:
	# The four a hair short of a level that pays a point, two at camp beside them and one at level 1.
	var level: int = LEVELS[0]
	assert_true(TalentRules.level_pays(level), "setup: a level that pays a point")
	var sim := Simulation.new(SEED)
	raise_party(sim, level - 1)
	var three: Array[Hero] = bench_others(sim, 3, level - 1)
	for hero: Hero in sim.party.roster():
		hero.gain_xp(Hero.xp_for_level(level) - 1 - hero.xp)
	set_level(three[2], 1)
	_make_hud(sim, true, Vector2i(1280, 720))
	_hear_events()
	var sound := SoundPlayer.new()
	add_child_autofree(sound)
	sound.set_process(false)
	sound.setup(_world, _fx, sim, null)
	_ui.moment.world = _world  # as Main gives them
	_ui.moment.sound = sound
	var before: int = _hud.journal.count()
	var events: Array[SimEvent] = _until_given(sound)
	for hero: Hero in sim.party.roster():
		assert_eq(hero.level, level, "setup: the %s gained the level" % hero.class_id)
	var learned: String = "MICROSKILL_LEARNED %d" % three[2].def().skill_level()
	assert_has(_told_of(events, three[2].id), learned, "setup: one at camp learned its skill")
	var party: Array[String] = [Journal.party_line(level)]
	assert_eq(_growth_told(before), party, "the party's line alone")
	assert_eq(_gains_heard(sound), [&"level_up"] as Array[StringName], "one sound")
	assert_eq(_ui.moment.shown_headline(), "", "and no banner")

	# Those at camp alone, twice over a real minute apart: levels, points and skills, not a word. The
	# second time the window of one is open, and marks what it learned without a sound.
	var none: Array[String] = []
	var silence: Array[StringName] = []
	var shown: HeroWindow = null
	for i: int in 2:
		run_ticks(sim, GamePace.ticks_in(61.0))
		_frame(0)
		_ui.moment.advance(0.0)
		for hero: Hero in three:
			set_level(hero, 1)
		if i == 1:
			_hud.hero_windows.open_hero(three[1].id)
			_hud.hero_windows.open(three[1].id, HeroWindow.Page.HERO)
			shown = _hud.hero_windows.window_of(three[1].id)
		before = _hud.journal.count()
		sound.drain_started()
		events = _until_given(sound)
		for hero: Hero in three:
			assert_eq(hero.level, level, "setup: the %s many levels up" % hero.class_id)
			assert_gt(_told_of(events, hero.id).size(), level, "setup: and all of it told")
		assert_eq(_growth_told(before), none, "nothing of those at camp")
		assert_eq(_gains_heard(sound), silence, "and not a sound")
		assert_eq(_ui.moment.shown_headline(), "", "nor a banner")
		assert_eq(_ui.moment.waiting(), 0, "nor one to come")
	var slot: UiIcon = shown.skills.slot_of(three[1].def().natural_skill())
	assert_true(_ui.moment.is_bursting(slot), "setup: the open window marks the skill")

	# One of the four alone, as today: a level, its point and its skill.
	sound._process(1.0)
	before = _hud.journal.count()
	var knight: Hero = sim.party.heroes[0]
	set_level(knight, knight.def().skill_level() - 1)
	sim.expedition.bench.give(knight, Hero.xp_for_level(knight.level + 1) - knight.xp)
	_hear(sim.expedition.drain_events())
	_ui.moment.advance(STEP)
	var named: String = knight.def().display_name
	var skill: MicroskillDef = Content.microskill(knight.def().natural_skill())
	var alone: Array[String] = [
		"%s reached level %d" % [named, knight.level],
		"The %s has a talent point to spend" % named,
		"%s learned %s" % [named, skill.display_name],
	]
	assert_eq(_growth_told(before), alone, "one going down is told of")
	assert_eq(_ui.moment.shown_headline(), alone[2], "with a banner")
	var gains: Array[StringName] = [&"level_up", UiMoment.GRAND_SOUND]
	assert_eq(_gains_heard(sound), gains, "and heard")


# --- R8 ------------------------------------------------------------------------


func test_r8_a_level_flashes_its_heros_stats() -> void:
	# Two of the four and one at camp, the window of each open on its Hero tab.
	var sim := Simulation.new(SEED)
	raise_party(sim, LEVELS[0])
	var heroes: Array[Hero] = sim.party.heroes.slice(0, 2)
	heroes.append(bench_hero(sim, Content.hero_class(RECRUIT), LEVELS[0]))
	_make_hud(sim, true, Vector2i(1280, 720))
	for hero: Hero in heroes:
		_hud.hero_windows.open(hero.id, HeroWindow.Page.HERO)
	_frame(0)
	for gaining: Hero in heroes:
		var short: int = Hero.xp_for_level(gaining.level + 1) - gaining.xp
		sim.expedition.bench.give(gaining, short, sim.party.bench.has(gaining))
		_hear(sim.expedition.drain_events())  # just what the simulation tells of a level
		for hero: Hero in heroes:
			var shown: HeroWindow = _hud.hero_windows.window_of(hero.id)
			assert_true(shown.is_open(), "setup: the %s's window is open" % hero.class_id)
			var health: Label = shown.stats.value_labels[&"stat_health"]
			var tone: StringName = &"gold_hot" if hero == gaining else &"bone"
			assert_eq(
				_colour(health),
				UiColours.colour(tone),
				"the %s's level, on the %s's tab: %s" % [gaining.class_id, hero.class_id, tone]
			)
		_frame(0, HeroPage.FLASH_SECONDS)  # the flash over
