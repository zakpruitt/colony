extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/316-a-find-paid-out/spec.md, one per requirement.
##
## Most work a quest to its end over a flat party, the work under way given the size wanted, and
## watch what its QUEST_DONE throws, says and moves.

const CHEST: StringName = &"locked_chest"
const STONE: StringName = &"rune_stone"
const DOOR: StringName = &"stuck_door"
const WIRE: StringName = &"tripwire"
const WANDERER: StringName = &"hurt_wanderer"
const PLAIN: QuestDef.Size = QuestDef.Size.PLAIN
const FINE: QuestDef.Size = QuestDef.Size.FINE
const GRAND: QuestDef.Size = QuestDef.Size.GRAND
const SIZES: Array[QuestDef.Size] = [PLAIN, FINE, GRAND]
## How many times a plain quest's pieces each size throws.
const TIMES: Array[int] = [1, 2, 4]
const REVEAL: StringName = &"quest_reveal"
const SHOWCASE_SCENE: String = "res://game/dev/showcase.tscn"

var _bubbles: SpeechBubbles
## The room of the quest worked, as Vector2i(stage, chamber index).
var _room: Vector2i = Vector2i(0, -1)
## What the quest just done told: its QUEST_DONE and its RESOURCE_GAINED.
var _done: SimEvent
var _haul: SimEvent
## How far across from the prop the last burst's pieces went, in pixels.
var _reach: float = 0.0

# --- Helpers -------------------------------------------------------------------


## The party at work on [param quest], as one of [param size], [param left] ticks from its end.
func _at_work(quest: StringName, size: QuestDef.Size, left: int = 12) -> bool:
	var sim: Simulation = _party_short_of(quest)
	if sim == null:
		return false
	_show(sim, true)
	_bubbles = SpeechBubbles.new()
	add_child_autofree(_bubbles)
	_world.bubbles = _bubbles
	assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, 260), "(%s begins)" % quest)
	_room = _world.quest_props.party_chamber()
	sim.expedition.work._size = size
	_pass_seconds(1.5)
	sim.expedition.work.hurry(left)
	return true


## [method _at_work], played to the frame its QUEST_DONE is told in.
func _finish(quest: StringName, size: QuestDef.Size) -> bool:
	if not _at_work(quest, size):
		return false
	assert_true(_play_until(SimEvent.Kind.QUEST_DONE, 40), "(%s is done)" % quest)
	_note_events()
	assert_eq(_done.grade, int(size), "(of that size)")
	return true


func _note_events() -> void:
	_done = null
	_haul = null
	for event: SimEvent in _events:
		if event.kind == SimEvent.Kind.QUEST_DONE:
			_done = event
		elif event.kind == SimEvent.Kind.RESOURCE_GAINED:
			_haul = event


func _close() -> void:
	_world.free()
	_fx.free()


func _spot() -> Vector2:
	return _world.quest_props.at(_room.x, _room.y).spot()


## What [param seconds] from now throw under the quest budget: by kind (coins as &"coin", motes as
## &"mote"), the second each piece came.
## [member _reach] is how far the burst's went.
func _thrown(seconds: float) -> Dictionary[StringName, Array]:
	var seen: Dictionary[int, bool] = {}
	var found: Dictionary[StringName, Array] = {}
	_reach = 0.0
	var most: int = 0
	for i: int in roundi(seconds / STEP):
		for node: Node2D in _world.fx.nodes(&"quest"):
			var kind: StringName = _kind_of(node)
			if kind == &"quest_burst":
				_reach = maxf(_reach, absf(node.position.x - _spot().x))
			if seen.has(node.get_instance_id()):
				continue
			seen[node.get_instance_id()] = true
			if not found.has(kind):
				found[kind] = []
			found[kind].append(i * STEP)
		most = maxi(most, _world.fx.count(&"quest"))
		_play_frame()
	assert_lt(most, FxPool.QUEST, "inside the quest budget, no piece refused")
	return found


static func _kind_of(node: Node2D) -> StringName:
	if node is FxCoin:
		return &"coin"
	if node is FxMote:
		return &"mote"
	return (node as FxParticle).kind


## The moments, a wave each, that [param born] (seconds, ascending) fall in.
static func _waves_of(born: Array) -> Array[float]:
	var found: Array[float] = []
	for at: float in born:
		if found.is_empty() or at - found[-1] > 0.2:
			found.append(at)
	return found


## The quests' words showing, by what they say.
func _quest_words() -> Dictionary[String, FxText]:
	var found: Dictionary[String, FxText] = {}
	for node: Node2D in _world.fx.nodes(&"quest_text"):
		var text := node as FxText
		found[text.text] = text
	return found


func _lights() -> Array[FxQuest.Light]:
	var found: Array[FxQuest.Light] = []
	for node: Node2D in _world.fx.nodes(REVEAL):
		if node is FxQuest.Light:
			found.append(node as FxQuest.Light)
	return found


func _ring_bursts() -> Array[QuestPayout.RingBurst]:
	var found: Array[QuestPayout.RingBurst] = []
	for node: Node2D in _world.fx.nodes(REVEAL):
		if node is QuestPayout.RingBurst:
			found.append(node as QuestPayout.RingBurst)
	return found


## Notes into [param seen] each hero cheering now.
func _note_cheers(seen: Dictionary[int, bool]) -> void:
	for hero: Hero in _sim.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite != null and sprite.moves.names().has(CharacterMoves.CHEER):
			seen[hero.id] = true


# --- R1 ------------------------------------------------------------------------


func test_r1_the_payout_grows_with_the_size() -> void:
	var heroes: int = 0
	var reaches: Array[float] = []
	for size: QuestDef.Size in SIZES:
		var times: int = TIMES[size]
		if not _finish(CHEST, size):
			return
		var chest: Dictionary[StringName, Array] = _thrown(2.0)
		assert_between(chest[&"coin"].size(), 5 * times, 8 * times, "size %d: coins" % size)
		assert_between(chest[&"quest_burst"].size(), 12 * times, 16 * times, "size %d" % size)
		reaches.append(_reach)
		var waves: Array[float] = _waves_of(chest[&"coin"])
		assert_eq(waves.size(), 3 if size == GRAND else 1, "size %d: its waves" % size)
		assert_eq(_waves_of(chest[&"quest_burst"]).size(), waves.size(), "its burst's too")
		assert_between(waves[-1], 0.0, 1.1, "size %d: over about a second" % size)
		_close()
		if not _finish(STONE, size):
			return
		heroes = _sim.party.heroes.size()
		var stone: Dictionary[StringName, Array] = _thrown(2.0)
		assert_eq(stone[&"mote"].size(), heroes * times, "size %d: a stone's motes" % size)
		assert_between(stone[&"rune_flare"].size(), 8 * times, 9 * times, "size %d" % size)
		_close()
	assert_gt(reaches[FINE], reaches[PLAIN] * 1.15, "a fine one's throw is wider")
	assert_gt(reaches[GRAND], reaches[FINE], "a grand one's wider still")


func test_r1_a_door_a_wire_and_a_wanderer_pay_by_size_too() -> void:
	var own: Dictionary[StringName, StringName] = {
		DOOR: &"door_dust", WIRE: &"snip", WANDERER: &"thanks_mote"
	}
	for quest: StringName in own:
		var counts: Array[int] = []
		for size: QuestDef.Size in SIZES:
			if not _finish(quest, size):
				return
			var seen: Dictionary[StringName, Array] = _thrown(2.0)
			counts.append(seen[own[quest]].size() if seen.has(own[quest]) else 0)
			if size == GRAND:
				assert_eq(_waves_of(seen[own[quest]]).size(), 3, "%s: in three waves" % quest)
			_close()
		assert_gt(counts[FINE], counts[PLAIN], "%s: a fine one's more" % quest)
		assert_gte(counts[GRAND], counts[FINE] * 2, "%s: a grand one's twice that" % quest)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_grand_find_is_named() -> void:
	var opened: Dictionary[StringName, String] = {CHEST: "Chest opened", STONE: "Runes read"}
	var pays: Dictionary[StringName, String] = {CHEST: "+%s gold", STONE: "+%s XP each"}
	var gold: Color = UiColours.colour(UiColours.GOLD)
	for quest: StringName in opened:
		for size: QuestDef.Size in SIZES:
			if not _finish(quest, size):
				return
			var amount: String = pays[quest] % UiFormat.group_thousands(_done.amount)
			var said: Dictionary[String, FxText] = _quest_words()
			var big: Array[FxText] = _fx.quest_effects.big_words.showing
			if size == PLAIN:
				assert_eq(said.keys(), [opened[quest]], "a plain one's words as before")
				assert_eq(said[opened[quest]].scale_factor, 2, "and their size")
			elif size == FINE:
				assert_has(said, "Fine find", "a fine one is named")
				assert_has(said, amount, "with what it paid")
				assert_eq(said[amount].scale_factor, 2, "at twice the font's size")
				assert_false(said[amount].on_screen, "over the prop")
				assert_almost_eq(said[amount].position.x, _spot().x, 1.0, "over the prop")
				assert_lt(said["Fine find"].rect().end.y, said[amount].rect().position.y + 2.0)
				assert_true(big.has(said[amount]) and big.has(said["Fine find"]), "big words")
				assert_does_not_have(said, "GRAND FIND")
			else:
				assert_has(said, "GRAND FIND", "a grand one is named large")
				assert_has(said, amount, "with what it paid")
				for words: String in ["GRAND FIND", amount]:
					assert_eq(said[words].color, gold, "%s in gold" % words)
					assert_true(said[words].on_screen, "%s fixed to the screen" % words)
					assert_true(big.has(said[words]), "%s: a big word" % words)
				assert_gte(said[amount].rect().position.y, said["GRAND FIND"].rect().end.y, "under")
			_close()


func test_r2_a_grand_find_keeps_clear_of_the_others() -> void:
	for zoom: int in [1, 2]:
		if not _at_work(CHEST, GRAND, 45):
			return
		_world.camera.set_zoom_level(zoom)
		_pass_seconds(0.5)
		var banner: FxText = _fx.new_text(&"banner")
		banner.text = "MOSSY HOLLOW 2 STABLE"
		banner.scale_factor = 2
		banner.life = 9.0
		banner.on_screen = true
		banner.screen_offset = Vector2(0, -64)
		banner.start(_fx.screen_middle(banner.screen_offset))
		_fx.show_text(banner)
		_fx.quest_effects.big_words.add(banner)
		assert_true(_play_until(SimEvent.Kind.QUEST_DONE, 40), "(done under a banner)")
		var words: Array[FxText] = []
		for text: FxText in _quest_words().values():
			if text.on_screen:
				words.append(text)
		assert_eq(words.size(), 2, "both lines are up")
		for i: int in 40:
			_play_frame()
			for word: FxText in words:
				assert_false(word.rect().intersects(banner.rect()), "clear at zoom %d" % zoom)
			assert_false(words[0].rect().intersects(words[1].rect()), "and of each other")
		_close()


## A find's name, what it paid and its resource's count, over a chest and over a stone whose heroes
## all level by it: no other word is on them, nor they on one another, as long as they show.
func test_r2_a_finds_words_lie_on_no_others() -> void:
	for quest: StringName in [CHEST, STONE]:
		for size: QuestDef.Size in [FINE, GRAND]:
			for zoom: int in [1, 2]:
				if not _at_work(quest, size, 45):
					return
				_world.camera.set_zoom_level(zoom)
				_pass_seconds(0.5)
				for hero: Hero in _sim.party.heroes:
					hero.xp = Hero.xp_for_level(hero.level + 1) - 1
				assert_true(_play_until(SimEvent.Kind.QUEST_DONE, 60), "(done)")
				_watch_find("%s, size %d, zoom %d" % [quest, size, zoom], quest == STONE)
				_close()


func _watch_find(what: String, levels: bool) -> void:
	assert_eq(_has(_events, SimEvent.Kind.LEVEL_UP), levels, "(%s: levels)" % what)
	var find: Array[FxText] = []
	find.assign(_quest_words().values())
	assert_eq(find.size(), 2, "%s: its name and its pay, and no other words" % what)
	var lain: Dictionary[String, bool] = {}
	var counted: bool = false
	var frames: int = 0
	while _quest_words().values().has(find[1]) and frames < 200:
		frames += 1
		var words: Array[FxText] = _every_word()
		for word: FxText in words:
			var of_find: bool = find.has(word) or word.kind == &"count"
			counted = counted or word.kind == &"count"
			for other: FxText in words:
				if of_find and other != word and word.rect().intersects(other.rect()):
					lain["%s on %s" % [other.text, word.text]] = true
		_play_frame()
	assert_between(frames * STEP, 1.8, 2.4, "%s: for their whole life" % what)
	assert_true(counted, "%s: the resource's count was up" % what)
	assert_eq(lain.keys(), [], "%s: nothing on them" % what)
	var after: Array[String] = []
	for i: int in 3:
		for word: FxText in _every_word():
			after.append(word.text)
		_play_frame()
	assert_eq(after.has("LEVEL UP"), levels, "%s: LEVEL UP comes as they go" % what)


## Every word on the effects layer now.
func _every_word() -> Array[FxText]:
	var found: Array[FxText] = []
	for node: Node in _world.effects_layer.get_children():
		if node is FxText and not node.is_queued_for_deletion():
			found.append(node as FxText)
	return found


# --- R3 ------------------------------------------------------------------------


func test_r3_the_room_answers() -> void:
	for size: QuestDef.Size in SIZES:
		if not _at_work(CHEST, size, 30):
			return
		var fallen: Hero = _sim.party.heroes[3]
		fallen.health = 0
		assert_eq(_lights().size(), 1, "(lit)")
		var wide: float = _lights()[0].across()
		assert_true(_play_until(SimEvent.Kind.QUEST_DONE, 40), "(done)")
		var lead: int = _events.filter(_is_done)[0].source_id
		assert_ne(_bubbles.line_of(lead), "", "the lead says its line")
		var cheers: Dictionary[int, bool] = {}
		_note_cheers(cheers)
		assert_eq(cheers.size(), 0, "nobody cheers before it is said")
		assert_eq(_ring_bursts().size(), 1 if size == GRAND else 0, "size %d: the ring" % size)
		assert_eq(_lights().size(), 1, "size %d: one light, still" % size)
		var widest: float = 0.0
		for i: int in roundi(0.8 / STEP):
			_play_frame()
			_note_cheers(cheers)
			for light: FxQuest.Light in _lights():
				widest = maxf(widest, light.across())
		if size != GRAND:
			assert_lte(widest, wide, "size %d: no flare" % size)
			_pass_seconds(0.5)
			_note_cheers(cheers)
			assert_eq(cheers.size(), 0, "size %d: no cheer" % size)
			_close()
			continue
		assert_almost_eq(widest, wide * 2.0, 1.0, "twice its width at the flare")
		assert_lte(_lights()[0].across(), wide + 1.0, "and back after 0.8 s")
		for i: int in roundi(0.9 / STEP):
			_play_frame()
			_note_cheers(cheers)
		assert_eq(_lights().size(), 0, "then gone")
		assert_eq(_ring_bursts().size(), 0, "the ring too")
		for hero: Hero in _sim.party.heroes:
			assert_eq(cheers.has(hero.id), hero != fallen, "hero %d" % hero.id)
		_close()


static func _is_done(event: SimEvent) -> bool:
	return event.kind == SimEvent.Kind.QUEST_DONE


## A scan that takes the prop away in the very sync that tells the quest done.
func test_r3_the_light_flares_when_a_scan_came_first() -> void:
	if not _at_work(CHEST, GRAND, 30):
		return
	var wide: float = _lights()[0].across()
	var done: bool = false
	for i: int in 40 * FRAMES_PER_TICK:
		_world.cast.scan_due = true
		_world.cast.scan()
		done = _has(_play_frame(), SimEvent.Kind.QUEST_DONE)
		if done:
			break
	assert_true(done, "(done)")
	_pass_seconds(0.12)
	assert_eq(_lights().size(), 1, "one light")
	assert_gt(_lights()[0].across(), wide * 1.7, "flaring")


func test_r3_the_flare_goes_with_the_area() -> void:
	if not _finish(CHEST, GRAND):
		return
	_pass_seconds(0.12)
	assert_eq([_lights().size(), _ring_bursts().size()], [1, 1], "(flaring)")
	_world.quest_props.reveal.clear()
	assert_eq([_lights().size(), _ring_bursts().size()], [0, 0], "nothing left behind")
	assert_eq(_world.fx.count(QuestPayout.WAVES), 0, "nor to come")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_resource_is_seen() -> void:
	for size: QuestDef.Size in SIZES:
		if not _at_work(CHEST, size):
			return
		var counted: Array[int] = []
		_fx.resource_effects.resource_collected.connect(
			func(_index: int, amount: int) -> void: counted.append(amount)
		)
		assert_true(_play_until(SimEvent.Kind.QUEST_DONE, 40), "(done)")
		_note_events()
		var icons: Array[FxResource] = _fx.resource_effects.live_icons()
		var count: String = "+%s" % UiFormat.group_thousands(_haul.amount)
		if size == PLAIN:
			assert_eq(icons.size(), ResourceEffects.icon_count(_haul.amount), "as before")
			assert_does_not_have(_counts(), count, "with no count")
			_close()
			continue
		assert_eq(icons.size(), 1, "size %d: one picture" % size)
		assert_eq(icons[0].share, _haul.amount, "carrying it all")
		assert_almost_eq(icons[0].position.x, _spot().x, 8.0, "from the prop")
		assert_has(_counts(), count, "with its count")
		var before: float = icons[0].position.y
		_pass_seconds(0.4)
		assert_lt(icons[0].position.y, before - 8.0, "it rises")
		_pass_seconds(3.0)
		assert_eq(counted, [_haul.amount] as Array[int], "counted in once")
		assert_eq(_counts().size(), 0, "no count left hanging")
		_close()


## The counts showing beside a quest's resource.
func _counts() -> Array[String]:
	var found: Array[String] = []
	for node: Node2D in _world.fx.nodes(&"resource_count"):
		found.append((node as FxText).text)
	return found


# --- R5 ------------------------------------------------------------------------


func test_r5_it_keeps_the_frames_rules() -> void:
	# Done within a stall: all at once, nothing said, thrown or left to come.
	if not _at_work(CHEST, GRAND, 60):
		return
	_events.clear()
	for i: int in 60 + World.STALL_TICKS:
		_sim.step()
	_play_frame(false)
	assert_true(_world.catching_up(), "(caught up)")
	assert_true(_has(_events, SimEvent.Kind.QUEST_DONE), "(done in it)")
	assert_true(_world.quest_props.at(_room.x, _room.y).is_done(), "the prop is done")
	assert_eq(_quest_words().size(), 0, "no words")
	_nothing_plays("done in a stall")
	_pass_seconds(1.2)
	assert_eq(_quest_words().size(), 0, "nor later")
	_nothing_plays("nor later")
	_close()
	# An event too old to animate, with no catching up to clear away after it.
	if not _at_work(CHEST, GRAND, 60):
		return
	var revealed: int = _world.fx.count(REVEAL)
	var old := SimEvent.new()
	old.kind = SimEvent.Kind.QUEST_DONE
	old.grade = GRAND
	old.tick = _sim.tick - World.ANIMATE_TICKS - 1
	assert_false(_world.catching_up(), "(not catching up)")
	assert_gt(revealed, 0, "(its light is there)")
	_world.quest_props.reveal.paid(_world.quest_props.at(_room.x, _room.y), old)
	assert_eq(_world.fx.count(REVEAL), revealed, "no ring for an old event")
	for node: Node2D in _world.fx.nodes(REVEAL):
		assert_false(node is QuestPayout.Flare, "nor a flare")
	_close()
	# A stall in the middle of a payout: what is still to come does not.
	if not _finish(CHEST, GRAND):
		return
	assert_eq(_world.fx.count(QuestPayout.WAVES), 2, "(two waves to come)")
	_play_frame()
	var coins: int = _coins()
	for i: int in World.STALL_TICKS + 1:
		_sim.step()
	_play_frame(false)
	assert_eq(_world.fx.count(QuestPayout.WAVES), 0, "no wave is left")
	assert_eq(_lights().size(), 0, "nor the flare")
	var cheers: Dictionary[int, bool] = {}
	for i: int in 80:
		_play_frame(false)
		_note_cheers(cheers)
		assert_lte(_coins(), coins, "no more coins")
	assert_eq(cheers.size(), 0, "and nobody cheers late")
	_close()
	# Settled, a frame makes nothing.
	if not _finish(STONE, GRAND):
		return
	_pass_seconds(4.5)
	_nothing_plays("settled")
	var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for i: int in 200:
		_world.quest_props.reveal.advance(STEP)
		_world.quest_props.story.advance(STEP)
		_fx.resource_effects.advance(STEP)
		_world.fx.advance(STEP)
	assert_eq(Performance.get_monitor(Performance.OBJECT_COUNT), before, "nothing made")


func _coins() -> int:
	var found: int = 0
	for node: Node2D in _world.fx.nodes(&"quest"):
		found += 1 if node is FxCoin else 0
	return found


func _nothing_plays(when: String) -> void:
	for budget: StringName in [&"quest", QuestPayout.WAVES, REVEAL, &"resource_count", &"resource"]:
		assert_eq(_world.fx.count(budget), 0, "%s: %s" % [when, budget])


# --- R6 ------------------------------------------------------------------------


func test_r6_the_showcase_shows_it() -> void:
	var showcase := (load(SHOWCASE_SCENE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(&"quest_grand")
	var world: World = showcase.main.world
	var named: bool = false
	var ended: bool = false
	var waves: int = 0
	for i: int in 1500:
		showcase.advance(STEP)
		if showcase.moment() != &"quest_grand":
			break
		var up: bool = false
		for word: FxText in showcase.main.effects.numbers.big_words.showing:
			up = up or word.text == "GRAND FIND"
		waves = maxi(waves, world.fx.count(QuestPayout.WAVES))
		ended = ended or (named and not up)
		named = named or up
	var seen: bool = showcase.evidence.get(&"quest_grand", false)
	assert_true(seen, "the grand chest is done")
	assert_true(named, "GRAND FIND is up")
	assert_eq(waves, 2, "its waves come")
	assert_true(ended, "and the moment runs on until it has gone")
