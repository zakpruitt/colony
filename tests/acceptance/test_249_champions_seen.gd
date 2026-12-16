extends MainFixture
## Acceptance tests for specs/249-champions-seen/spec.md, one per requirement but R3, each with
## its other case. R3 (what a champion on screen costs) is measured with dev.py perf, and its
## numbers are in the pull request.
##
## A champion is made as the simulation makes one ([Champions]): the first monster waiting in
## each populated chamber of the party's stage is crowned before the party meets it, so the
## fight it walks into holds one, met and slain by the simulation's own events.

## Frames a waiting champion is watched for a draw.
const QUIET_FRAMES: int = 30
## Frames the party is given to walk into its first fight, and a fight to end.
const WALK_FRAMES: int = 6000

## Every monster [method _crown] has crowned.
var _crowned: Array[Combatant] = []

# --- Helpers -------------------------------------------------------------------


func after_each() -> void:
	ChampionMark.recording = false
	super()


## True when [param image] has a pixel of [param colour].
static func _shows_colour(image: Image, colour: Color) -> bool:
	for y: int in image.get_height():
		for x: int in image.get_width():
			if (
				image.get_pixel(x, y).a > 0.0
				and image.get_pixel(x, y).to_rgba32() >> 8 == colour.to_rgba32() >> 8
			):
				return true
	return false


## A main scene played on far enough that an event can be too old to animate, caught up.
func _played_on() -> Main:
	var main: Main = _main(ROOM_LARGE)
	for i: int in World.ANIMATE_TICKS * 3:
		main.simulation.step()
	_frame(main, 1)
	_frame(main, 1)
	assert_false(main.world.catching_up(), "(the world is caught up)")
	return main


## [param monster] made a champion as [method Champions.crown] makes one.
func _crown(monster: Combatant) -> void:
	_crowned.append(monster)
	monster.champion = true
	monster.max_health *= Champions.HEALTH_TIMES
	monster.health = monster.max_health
	monster.damage = roundi(monster.damage * Champions.DAMAGE_TIMES)


## Crowns the first monster of every chamber of the party's stage that holds monsters, and
## returns the chamber holding two or more of one kind, if any, else one holding two or more,
## as [champion, a monster beside it].
func _crown_the_stage(main: Main) -> Array[Combatant]:
	var sim: Simulation = main.simulation
	var depth: int = sim.expedition.depth
	var beside: Array[Combatant] = []
	for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
		var held: Array[Combatant] = sim.expedition.chambers.monsters_in(depth, room.index)
		if held.is_empty() or Content.monster(held[0].def_id).guardian:
			continue
		_crown(held[0])
		for other: Combatant in held.slice(1):
			var kin: bool = other.def_id == held[0].def_id
			var none_kin: bool = beside.is_empty() or beside[1].def_id != beside[0].def_id
			if kin and none_kin or beside.is_empty():
				beside = [held[0], other]
	return beside


## Plays [param main] until its fight holds a champion: that champion, or null.
func _to_the_fight(main: Main, parts: Array[StringName] = [&"hud"]) -> Combatant:
	for i: int in WALK_FRAMES:
		_frame(main, 1, STEP, parts)
		var battle: Battle = main.simulation.expedition.battle
		if battle == null:
			continue
		for monster: Combatant in battle.monsters:
			if monster.champion and monster.is_alive():
				return monster
	return null


## The marks on [param sprite] (its children of that class).
static func _marks_on(sprite: CharacterSprite) -> Array[ChampionMark]:
	var found: Array[ChampionMark] = []
	for child: Node in sprite.get_children():
		if child is ChampionMark:
			found.append(child as ChampionMark)
	return found


## The area whose light [param main]'s world is lit by.
static func _light(main: Main) -> DeepglowTone:
	return UiColours.of_area(main.world.labyrinth_view.area)


## The "Champion!"s showing over fighter [param id].
static func _callouts_over(main: Main, id: int) -> Array[FxText]:
	var found: Array[FxText] = []
	for node: Node2D in main.world.fx.nodes(ChampionEffects.BUDGET):
		var text := node as FxText
		if text != null and text.follow_id == id and text.text == ChampionEffects.CALLOUT:
			found.append(text)
	return found


## An event of [param kind] about champion [param monster], [param ago] ticks back, heard in
## one frame of [param main].
func _hear_of(main: Main, kind: SimEvent.Kind, monster: Combatant, ago: int) -> void:
	var sim: Simulation = main.simulation
	var event := SimEvent.new(
		kind, sim.tick - ago, monster.id, -1, Content.monster_ids().find(monster.def_id)
	)
	sim._events.append(event)
	_frame(main, 0, STEP, [&"hud", &"effects"])


## How many of [param journal]'s lines are [param line].
static func _told(journal: Journal, line: String) -> int:
	var count: int = 0
	for i: int in journal.count():
		if journal.sentence_of(i) == line:
			count += 1
	return count


## Plays [param main] until champion [param id] dies, its effects too: true once it has.
func _until_slain(main: Main, id: int) -> bool:
	for i: int in WALK_FRAMES:
		_frame(main, 1, STEP, [&"hud", &"effects"])
		var battle: Battle = main.simulation.expedition.battle
		var fighter: Combatant = battle.combatant(id) if battle != null else null
		if fighter == null or not fighter.is_alive():
			return true
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_plainly_marked() -> void:
	var main: Main = _main(ROOM_LARGE)
	var beside: Array[Combatant] = _crown_the_stage(main)
	assert_eq(beside.size(), 2, "(a chamber holds a champion and another)")
	if beside.size() < 2:
		return
	for i: int in 20:  # the cast looks the chambers over every quarter of a second
		_frame(main, 0)
	var champion: CharacterSprite = main.world.character(beside[0].id)
	var other: CharacterSprite = main.world.character(beside[1].id)
	assert_not_null(champion, "(the champion stands waiting)")
	assert_not_null(other, "(and the monster beside it)")
	if champion == null or other == null:
		return
	# Its kind's own sheet, a mark on it and on no other.
	var sheet: String = "%s/%s.png" % [CharacterSprite.MONSTERS_DIR, beside[0].def_id]
	assert_eq(SpriteBounds.sheet_of(champion).resource_path, sheet, "its kind's own sheet")
	assert_eq(_marks_on(champion).size(), 1, "one mark on the champion")
	if _marks_on(champion).size() != 1:
		return
	assert_eq(champion.champion, _marks_on(champion)[0], "(the sprite knows it)")
	for id: int in main.world.cast.sprites:
		var sprite: CharacterSprite = main.world.cast.sprites[id]
		var standing: Combatant = main.world.cast.monsters.get(id, null)
		if sprite != champion and (standing == null or not standing.champion):
			assert_eq(_marks_on(sprite).size(), 0, "no mark on %d" % id)
			assert_null(sprite.champion, "nor known on %d" % id)
	var mark: ChampionMark = champion.champion
	var light: DeepglowTone = _light(main)
	# Its lit lines and its ring in its crown's gold, not the area's light its kind's lines are
	# all but drawn in; the monster beside it as before.
	var gold: Color = UiColours.colour(ChampionMark.GOLD)
	var crown: Image = SpriteBounds.image_of(
		PixelSheet.load_sheet(ChampionMark.CROWN_SHEET).part(&"crown").atlas
	)
	assert_true(_shows_colour(crown, gold), "the gold is the crown's own")
	assert_ne(gold, light.hot, "(not the area's hot light)")
	var figure: ShaderMaterial = champion.look.figure
	assert_eq(figure.get_shader_parameter(&"champion_gold") as Color, gold, "its lines in gold")
	var share: float = figure.get_shader_parameter(&"champion_share") as float
	assert_eq(share, ChampionMark.GOLD_SHARE, "most of the way to it")
	assert_between(share, 0.5, 0.95, "(the gold reads, and a little of each line is left)")
	var left: float = other.look.figure.get_shader_parameter(&"champion_share") as float
	assert_eq(left, 0.0, "the other's lines as its kind's")
	var bits: ShaderMaterial = champion.monster.material as ShaderMaterial
	assert_not_null(bits, "the bits its script draws in a look of their own")
	if bits != null:
		assert_eq(bits.get_shader_parameter(&"champion_gold") as Color, gold, "in gold too")
		assert_eq(bits.get_shader_parameter(&"champion_share") as float, share, "as far")
	assert_null(other.monster.material, "the other's bits as its kind's")
	assert_eq(mark.ring_colour(), gold, "a ring of the crown's gold")
	# Waiting: the ring and the crown painted, no bar.
	assert_false(mark.bar_shown(), "no bar while it waits")
	var head: float = SpriteBounds.body_rect(champion).position.y
	assert_lte(mark.crown_box().end.y, head, "the crown over its head")
	ChampionMark.recording = true
	mark.queue_redraw()
	champion.visible = true
	await _frames()
	assert_gt(mark.ring_drawn, 0, "the ring painted")
	assert_ne(mark.crown_drawn.size, Vector2.ZERO, "the crown painted")
	assert_true(mark.strokes.is_empty(), "and no bar")
	ChampionMark.recording = false
	# At rest it draws nothing again, showing all the while: its sprite moves it on as the world
	# does, without the world hiding it in a room still dark.
	var draws: int = mark.draws
	for i: int in QUIET_FRAMES:
		champion.advance(STEP)
		assert_true(mark.is_visible_in_tree(), "(showing at rest)")
		await get_tree().process_frame
	assert_eq(mark.draws, draws, "a waiting mark draws nothing again")
	# The fight: the bar over its head, 24 by 2, full, the crown at its left end.
	var fighting: Combatant = _to_the_fight(main)
	assert_not_null(fighting, "(the party fights a champion)")
	if fighting == null:
		return
	champion = main.world.character(fighting.id)
	mark = champion.champion
	assert_not_null(mark, "(marked in the fight)")
	if mark == null:
		return
	ChampionMark.recording = true
	_frame(main, 0)
	champion.visible = true  # whether or not the room is lit yet
	await _frames()
	assert_true(mark.bar_shown(), "a bar from the fight's start")
	var bar: Rect2 = mark.bar_box()
	assert_eq(bar.size, ChampionMark.BAR_SIZE, "24 by 2")
	assert_eq(ChampionMark.BAR_SIZE, Vector2(24, 2), "(the spec's size)")
	head = SpriteBounds.body_rect(champion).position.y
	assert_lte(bar.end.y, head, "over its head")
	assert_almost_eq(bar.get_center().x, champion.position.x, 1.0, "in its middle")
	assert_almost_eq(mark.crown_box().end.x, bar.position.x, 1.0, "the crown at its left end")
	assert_eq(mark.filled(), 24, "full")
	assert_true(mark.stroke_colours.has(light.hot), "filled in the area's hot light")
	assert_true(mark.stroke_colours.has(light.dim), "on a dark track")
	# Hurt, it empties.
	var battle: Battle = main.simulation.expedition.battle
	battle.combatant(fighting.id).health = battle.combatant(fighting.id).max_health / 2
	_frame(main, 0)
	champion.visible = true
	await _frames()
	assert_eq(mark.filled(), 12, "half full at half health")
	var lit: float = 0.0
	for i: int in mark.strokes.size():
		if mark.stroke_colours[i] == light.hot:
			lit += mark.strokes[i].size.x
	assert_eq(lit, 12.0, "half of it drawn lit")
	# A name over it stands over the bar.
	var ability: AbilityDef = Content.ability(Content.ability_ids()[0])
	main.effects.ability_effects._announce(fighting.id, ability)
	var named: Array[FxText] = []
	for node: Node2D in main.world.fx.nodes(&"ability_name"):
		if (node as FxText).follow_id == fighting.id:
			named.append(node as FxText)
	assert_eq(named.size(), 1, "(a name over it)")
	if not named.is_empty():
		assert_lte(named[0].rect().end.y, mark.crown_box().position.y, "a name stands over it")
	ChampionMark.recording = false
	# To its death.
	battle.combatant(fighting.id).health = 1
	assert_true(_until_slain(main, fighting.id), "(it dies)")
	for i: int in 3:
		_frame(main, 0)
	assert_true(not is_instance_valid(mark) or not mark.bar_shown(), "no bar once it is dead")
	assert_true(not is_instance_valid(mark) or not mark.is_visible_in_tree(), "nor any mark at all")


# --- R2 ------------------------------------------------------------------------


func test_r2_said() -> void:
	var main: Main = _played_on()
	var sim: Simulation = main.simulation
	var journal: Journal = main.hud.journal
	end_fight(sim)
	_frame(main, 1)
	_crown_the_stage(main)
	for i: int in 20:
		_frame(main, 0)
	# Met fresh: the callout over it, over its bar.
	var fighting: Combatant = _to_the_fight(main, [&"hud", &"effects"])
	assert_not_null(fighting, "(the party fights a champion)")
	if fighting == null:
		return
	var callouts: Array[FxText] = _callouts_over(main, fighting.id)
	assert_eq(callouts.size(), 1, "Champion! over it as the fight begins")
	var sprite: CharacterSprite = main.world.character(fighting.id)
	if not callouts.is_empty() and sprite != null and sprite.champion != null:
		var top: float = sprite.champion.crown_box().position.y
		assert_lte(callouts[0].rect().end.y, top, "over its mark")
		# A name that comes to lie on it after it popped (a neighbour's, as wide as a name is):
		# within a frame the callout stands clear of it. Only the words are played, over a
		# champion shown, as a room still dark hides it.
		sprite.visible = true
		main.effects.ability_effects._announce(
			fighting.id, Content.ability(Content.ability_ids()[0])
		)
		main.world.fx.advance(STEP)
		var named: FxText
		for node: Node2D in main.world.fx.nodes(&"ability_name"):
			if (node as FxText).follow_id == fighting.id:
				named = node as FxText
		assert_not_null(named, "(a name over it)")
		if named != null:
			var callout: FxText = callouts[0]
			callout.screen_offset.y += named.rect().position.y - callout.rect().position.y
			callout.set_anchor(main.world.feet_position(fighting.id) + callout.screen_offset)
			assert_true(named.rect().intersects(callout.rect()), "(the name lies on it)")
			main.world.fx.advance(STEP)
			assert_false(named.rect().intersects(callout.rect()), "it gives way to the name")
	# Slain fresh: the gains drawn large, and a line.
	var kind: String = Content.monster(fighting.def_id).display_name
	var line: String = "The party slew a champion %s" % kind
	main.simulation.expedition.battle.combatant(fighting.id).health = 1
	var told: int = _told(journal, line)
	var large: int = 0
	for i: int in WALK_FRAMES:
		_frame(main, 1, STEP, [&"hud", &"effects"])
		for coin: FxCoin in main.effects.coins():
			if coin.scale == Vector2.ONE * ChampionEffects.GAINS_SCALE:
				large += 1
		if large > 0:
			break
	assert_gt(large, 0, "its coins drawn large")
	var motes: int = 0
	for mote: FxMote in main.effects.motes():
		if mote.scale == Vector2.ONE * ChampionEffects.GAINS_SCALE:
			motes += 1
	assert_gt(motes, 0, "its XP drawn large")
	assert_eq(_told(journal, line), told + 1, "the journal's line")
	for i: int in journal.count():
		if journal.sentence_of(i) == line:
			assert_eq(journal.tone_of(i), UiColours.GOLD, "in gold")
			break
	# An ordinary kill's gains as before, once the champion's have reached the purse.
	for crowned: Combatant in _crowned:
		crowned.champion = false
	for i: int in WALK_FRAMES:
		if main.effects.coins().is_empty():
			break
		_frame(main, 1, STEP, [&"hud", &"effects"])
	var ordinary: int = -1
	for i: int in WALK_FRAMES:
		_frame(main, 1, STEP, [&"hud", &"effects"])
		for coin: FxCoin in main.effects.coins():
			assert_eq(coin.scale, Vector2.ONE, "an ordinary kill's coins as before")
		if not main.effects.coins().is_empty():
			ordinary = main.effects.coins().size()
			break
	assert_gt(ordinary, 0, "(an ordinary kill paid)")
	# Stale: the line alone.
	_hear_of(main, SimEvent.Kind.CHAMPION_MET, fighting, World.ANIMATE_TICKS + 1)
	told = _told(journal, line)
	var shown: int = main.world.fx.count(ChampionEffects.BUDGET)
	_hear_of(main, SimEvent.Kind.CHAMPION_SLAIN, fighting, World.ANIMATE_TICKS + 1)
	assert_eq(main.world.fx.count(ChampionEffects.BUDGET), shown, "nothing shows for it")
	assert_eq(_told(journal, line), told + 1, "a stale kill still writes its line")
	assert_eq(journal.sentence_of(0), line, "(the newest)")
	# A stale meeting calls nothing out, over a champion showing.
	var waiting: Array[Combatant] = _crown_the_stage(main)
	for i: int in 20:
		_frame(main, 0, STEP, [&"hud", &"effects"])
	assert_false(waiting.is_empty(), "(a champion waits)")
	if waiting.is_empty():
		return
	assert_not_null(main.world.character(waiting[0].id), "(and shows)")
	_hear_of(main, SimEvent.Kind.CHAMPION_MET, waiting[0], World.ANIMATE_TICKS + 1)
	assert_eq(_callouts_over(main, waiting[0].id).size(), 0, "a stale meeting: no callout")
	_hear_of(main, SimEvent.Kind.CHAMPION_MET, waiting[0], 0)
	assert_eq(_callouts_over(main, waiting[0].id).size(), 1, "(a fresh one calls out)")


func test_r2_said_away() -> void:
	# Half an hour away meets champions: the report counts those slain, as the game's own
	# events of the same half hour do.
	var replay := AwayReplay.new(Simulation.new(Main.SIMULATION_SEED), 1800.0)
	replay.run(60_000_000)
	assert_true(replay.is_done(), "(the replay ran)")
	var twin := Simulation.new(Main.SIMULATION_SEED)
	var slain: int = 0
	for event: SimEvent in run_ticks(twin, replay.total_ticks):
		if event.kind == SimEvent.Kind.CHAMPION_SLAIN:
			slain += 1
	assert_gt(slain, 0, "(champions were slain while away)")
	var rows: Array[AwayStory.Row] = AwayStory.rows(replay.report, replay.simulation.party)
	var texts: Array[String] = []
	for row: AwayStory.Row in rows:
		texts.append(row.text())
	assert_has(texts, "Champions slain %d" % slain, "the report counts them")
	var kills: int = texts.find("Slain %s" % UiFormat.group_thousands(replay.report.kills))
	assert_lt(kills, texts.find("Champions slain %d" % slain), "after the kills")
	# Away with none: no row.
	var quiet := AwayReplay.new(Simulation.new(Main.SIMULATION_SEED), 60.0)
	quiet.run(60_000_000)
	var none := Simulation.new(Main.SIMULATION_SEED)
	for event: SimEvent in run_ticks(none, quiet.total_ticks):
		assert_ne(event.kind, SimEvent.Kind.CHAMPION_SLAIN, "(none slain in a minute)")
	for row: AwayStory.Row in AwayStory.rows(quiet.report, quiet.simulation.party):
		assert_false(row.text().contains("Champion"), "no row: %s" % row.text())


# --- R4 ------------------------------------------------------------------------


func test_r4_the_showcase_plays_one() -> void:
	var show: Showcase = (load("res://game/dev/showcase.tscn") as PackedScene).instantiate()
	add_child_autofree(show)
	await _frames()
	show.set_process(false)
	assert_has(Showcase.names(), &"champion", "a champion's moment")
	show.skip_to(&"champion")
	assert_eq(show.moment(), &"champion", "(its moment shows)")
	var heard: Dictionary[SimEvent.Kind, int] = {}
	var hear := func(event: SimEvent) -> void: heard[event.kind] = heard.get(event.kind, 0) + 1
	show.main.world.sim_event.connect(hear)
	var called: bool = false
	for i: int in 60 * 40:
		show.advance(STEP)
		if show.main.world.fx.count(ChampionEffects.BUDGET) > 0:
			called = true
		if show.evidence.get(&"champion", false) as bool:
			break
	assert_true(show.evidence.get(&"champion", false) as bool, "the moment is seen")
	assert_gt(heard.get(SimEvent.Kind.CHAMPION_MET, 0) as int, 0, "a champion met")
	assert_gt(heard.get(SimEvent.Kind.CHAMPION_SLAIN, 0) as int, 0, "and slain")
	assert_true(called, "its callout shows")
	# Other moments meet none of their own making: the moment before it ends with none marked.
	assert_eq(Showcase.names()[Showcase.names().size() - 1], &"champion", "(the last moment)")


func test_r4_the_wiki_tells_of_them() -> void:
	var page: String = FileAccess.get_file_as_string("res://docs/wiki/monsters.html")
	var champions: int = page.find('id="champions"')
	assert_gt(champions, 0, "(the champions' section)")
	var section: String = page.substr(champions, page.find("<aside", champions) - champions)
	for said: String in ["Champion!", "crown", "ring", "health bar", "The party slew a champion"]:
		assert_string_contains(section, said, "it tells of %s" % said)
	assert_string_contains(section, "sprites/effects/champion_crown.png", "with a picture")
	assert_false(section.contains("Planned"), "no longer planned")
	assert_true(
		FileAccess.file_exists("res://docs/wiki/sprites/effects/champion_crown.png"), "(the copy)"
	)
