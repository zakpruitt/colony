extends MainFixture
## Acceptance tests for specs/198-a-kills-frame-fits/spec.md, one per requirement.
##
## R1 and R5 are measures, in the pull request. The busiest frames of a fight are a kill (hits,
## deaths, gains of experience and gold, statuses ending) and a cast landing on several: these
## play the whole main scene through such frames, made here or found in play, and look at what
## the game's listeners were called for and what they started.

const LEVEL: int = 20
## The monsters a made kill's frame needs, and the targets a found cast reaches.
const KILLED: int = 3
const REACHED: int = 4
const MAGE: int = 3
const COMET: StringName = &"comet_fall"
## The listeners of the world's events, by script and method, in the order they hear one, as the
## game had them before each said what it hears.
const ORDER: PackedStringArray = [
	"side_props.gd._on_sim_event",
	"quest_props.gd._on_sim_event",
	"quest_story.gd._on_sim_event",
	"camp_view.gd._on_sim_event",
	"bard_drawer.gd._on_sim_event",
	"cleric_drawer.gd._on_sim_event",
	"knight_drawer.gd._on_sim_event",
	"mage_drawer.gd._on_sim_event",
	"ranger_drawer.gd._on_sim_event",
	"rogue_drawer.gd._on_sim_event",
	"tinker_drawer.gd._on_sim_event",
	"witch_doctor_drawer.gd._on_sim_event",
	"roster_arrivals.gd._on_sim_event",
	"ability_effects.gd._on_sim_event",
	"status_marks.gd._on_sim_event",
	"combat_effects.gd._on_sim_event",
	"loop_beats.gd._on_sim_event",
	"quest_effects.gd._on_sim_event",
	"resource_effects.gd._on_sim_event",
	"class_drawers.gd._on_sim_event",
	"boss_bar_view.gd._on_sim_event",
	"shop_window.gd._on_sim_event",
	"roster_tab.gd._on_sim_event",
	"journal.gd._on_sim_event",
	"tally_window.gd._on_sim_event",
	"area_news.gd._on_sim_event",
	"goals.gd._on_sim_event",
	"defeat_note.gd._on_sim_event",
	"hud.gd._on_sim_event",
	"sound_player.gd._on_sim_event",
	"hero_windows.gd._on_sim_event",
	"milestones.gd._on_sim_event",
]
## The fingerprints of what the made frames start, as the game started it before this spec.
const KILL_PRINT: String = "60c4876429bb8d916655fad1b875b9d9"
const CAST_PRINT: String = "2d58883da8fc5612f086193ea21a8663"

## Each event told, in order, and the listeners each was heard by, by script and method.
var _told: Array[SimEvent] = []
var _heard_by: Dictionary[SimEvent, PackedStringArray] = {}


func before_each() -> void:
	super()
	CharacterSprite._created = 0  # each sprite's phase, so what an effect starts from, is the same
	_told.clear()
	_heard_by.clear()


# --- Helpers -------------------------------------------------------------------


## A main scene whose party is of [constant LEVEL], in a fight with at least [param monsters]
## monsters the world shows, at rest: every frame since has told nothing.
func _fighting_main(monsters: int) -> Main:
	var main: Main = _main(ROOM_SMALL)
	raise_party(main.simulation, LEVEL)
	var enough: Callable = func() -> bool: return _alive(main).size() >= monsters
	assert_true(step_until(main.simulation, enough, LIMIT_TICKS_5_MIN), "a fight of %d" % monsters)
	for i: int in 3:
		_frame(main, 0)  # the world catches up, then holds
	for id: int in _alive(main):
		assert_not_null(main.world.character(id), "monster %d is shown" % id)
	return main


## The living monsters of [param main]'s fight, by id.
static func _alive(main: Main) -> Array[int]:
	var found: Array[int] = []
	var battle: Battle = main.simulation.expedition.battle
	if battle == null:
		return found
	for monster: Combatant in battle.monsters:
		if monster.is_alive():
			found.append(monster.id)
	return found


## The heroes going down in [param main], by id.
static func _heroes(main: Main) -> Array[int]:
	var found: Array[int] = []
	for hero: Hero in main.simulation.party.heroes:
		found.append(hero.id)
	return found


## A kill's frame: four hits on two monsters, three deaths, twelve gains of experience, three of
## gold and a dozen statuses ending, all told this tick.
func _kill_events(main: Main) -> Array[SimEvent]:
	var now: int = main.simulation.tick
	var monsters: Array[int] = _alive(main)
	var heroes: Array[int] = _heroes(main)
	var events: Array[SimEvent] = []
	var amounts: Array[int] = [140, 265, 90, 75]
	for i: int in 4:
		var hit := SimEvent.new(SimEvent.Kind.HIT, now, heroes[i], monsters[i / 2], amounts[i])
		hit.flag = i == 1
		events.append(hit)
		if i % 2 == 1:
			events.append_array(_kill_of(monsters[i / 2], heroes, now))
	events.append_array(_kill_of(monsters[2], heroes, now))
	var statuses: Array[int] = [
		AbilityEffect.Status.SHIELDED, AbilityEffect.Status.MIGHTY, AbilityEffect.Status.HASTED
	]
	for i: int in 12:
		var ended := SimEvent.new(SimEvent.Kind.STATUS_ENDED, now, heroes[i % 4], heroes[i % 4])
		ended.status = statuses[i % statuses.size()]
		events.append(ended)
	return events


## The death of [param monster] and what it pays [param heroes].
static func _kill_of(monster: int, heroes: Array[int], now: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = [SimEvent.new(SimEvent.Kind.DIED, now, monster)]
	for hero: int in heroes:
		events.append(SimEvent.new(SimEvent.Kind.XP_GAINED, now, monster, hero, 34))
	events.append(SimEvent.new(SimEvent.Kind.GOLD_GAINED, now, monster, -1, 42))
	return events


## A cast's frame: the Mage's comet landing on four monsters, a hit and a burn on each, told
## this tick.
static func _cast_events(main: Main) -> Array[SimEvent]:
	var now: int = main.simulation.tick
	var monsters: Array[int] = _alive(main)
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, now, MAGE, monsters[0])
	used.ability_id = COMET
	var landed := SimEvent.new(SimEvent.Kind.EFFECT_LANDED, now, MAGE, monsters[0])
	landed.ability_id = COMET
	landed.x = main.simulation.expedition.battle.combatant(monsters[0]).x
	landed.radius = 2.5
	var events: Array[SimEvent] = [used, landed]
	for i: int in REACHED:
		var hit := SimEvent.new(SimEvent.Kind.HIT, now, MAGE, monsters[i], 180 + 37 * i)
		hit.ability_id = COMET
		events.append(hit)
		var burning := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, now, MAGE, monsters[i], 30)
		burning.ability_id = COMET
		burning.status = AbilityEffect.Status.BURNING
		events.append(burning)
	return events


## What [param main] shows after a frame: everything on the effects layer and in the pool (each
## text's words, place and colour, each particle's, coin's and mote's place and velocity), the
## sounds asked for and the words of the frame's panels, a line each.
static func _fingerprint(main: Main, sounds: Array[StringName]) -> PackedStringArray:
	var lines: PackedStringArray = []
	for node: Node in main.world.effects_layer.get_children():
		var effect: Node2D = node as Node2D
		var line: String = "%s %s" % [_kind_of(effect), effect.position]
		if effect is FxText:
			var text: FxText = effect
			line += " '%s' %s %s" % [text.text, text.color.to_html(), text.velocity]
		elif effect is FxParticle:
			var particle: FxParticle = effect
			line += " %s %s %d" % [particle.velocity, particle.color.to_html(), particle.size]
		elif effect is FxCoin:
			line += " %s" % (effect as FxCoin).velocity
		elif effect is FxMote:
			line += " %s hero %d" % [(effect as FxMote).velocity, (effect as FxMote).hero_id]
		lines.append(line)
	lines.append("sounds %s" % [sounds])
	_words_under(main.hud, lines)
	_words_under(main.ui, lines)
	return lines


## The class and kind of an effect node, for a fingerprint.
static func _kind_of(effect: Node2D) -> String:
	var kind: Variant = effect.get(&"kind")
	return "%s:%s" % [PerfSteps.script_of(effect), kind if kind != null else ""]


## The words of every label seen under [param node], in tree order, into [param lines].
static func _words_under(node: Node, lines: PackedStringArray) -> void:
	var label: Label = node as Label
	if label != null and label.is_visible_in_tree() and not label.text.is_empty():
		lines.append("label %s" % label.text)
	for child: Node in node.get_children():
		_words_under(child, lines)


## Puts a spy before every listener of [param main]'s world events, keeping their order: each
## call is written into [member _heard_by]. Returns the listeners' names, in order.
func _spy_on_listeners(main: Main) -> PackedStringArray:
	var names: PackedStringArray = []
	var told: Signal = main.world.sim_event
	var listeners: Array[Callable] = []
	for connection: Dictionary in told.get_connections():
		listeners.append(connection["callable"])
	for listener: Callable in listeners:
		told.disconnect(listener)
	for listener: Callable in listeners:
		var label: String = (
			"%s.%s" % [PerfSteps.script_of(listener.get_object()), listener.get_method()]
		)
		names.append(label)
		told.connect(_spied(listener, label))
	told.connect(_noted)
	return names


## [param listener], with each call noted first under [param label].
func _spied(listener: Callable, label: String) -> Callable:
	return func(event: SimEvent) -> void:
		if not _heard_by.has(event):
			_heard_by[event] = PackedStringArray()
		_heard_by[event].append(label)
		listener.call(event)


func _noted(event: SimEvent) -> void:
	_told.append(event)


# --- R2 ------------------------------------------------------------------------


func test_r2_listeners_hear_in_the_order_they_did() -> void:
	var main: Main = _main(ROOM_SMALL)
	raise_party(main.simulation, LEVEL)
	_frame(main, 0)
	var order: PackedStringArray = _spy_on_listeners(main)
	var seen: Dictionary[SimEvent.Kind, bool] = {}
	var wanted: Array[SimEvent.Kind] = [
		SimEvent.Kind.DIED, SimEvent.Kind.ABILITY_USED, SimEvent.Kind.QUEST_STARTED
	]
	for i: int in LIMIT_TICKS_10_MIN / 4:
		_frame(main, 4)
		for event: SimEvent in _told:
			seen[event.kind] = true
		if wanted.all(func(kind: SimEvent.Kind) -> bool: return seen.has(kind)):
			break
	for kind: SimEvent.Kind in wanted:
		assert_true(seen.has(kind), "a %s was heard" % SimEvent.Kind.keys()[kind])
	assert_eq(order, ORDER, "the listeners, in their order")
	var every: Dictionary[String, bool] = {}
	for event: SimEvent in _told:
		var heard: PackedStringArray = _heard_by.get(event, PackedStringArray())
		var last: int = -1
		for label: String in heard:
			every[label] = true
			var place: int = order.find(label)
			assert_gt(place, last, "%s heard %s in its place" % [label, event.kind])
			last = place
	assert_eq(every.size(), order.size(), "every listener heard something")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_kills_frame_starts_what_it_did() -> void:
	var main: Main = _fighting_main(KILLED)
	main.sound.drain_started()
	main.simulation._events.append_array(_kill_events(main))
	_frame(main, 0)
	var lines: PackedStringArray = _fingerprint(main, main.sound.drain_started())
	assert_eq(
		"\n".join(lines).md5_text(),
		KILL_PRINT,
		"the frame starts what it did:\n%s" % "\n".join(lines)
	)
	assert_eq(main.effects.live_numbers(), 4, "a number for each hit")
	assert_eq(main.effects.motes().size(), 36, "three motes for each gain of experience")
	assert_gt(main.effects.coins().size(), 3, "coins for each gain of gold")


func test_r4_a_cast_landing_on_four_starts_what_it_did() -> void:
	var main: Main = _fighting_main(REACHED)
	main.sound.drain_started()
	main.simulation._events.append_array(_cast_events(main))
	_frame(main, 0)
	var lines: PackedStringArray = _fingerprint(main, main.sound.drain_started())
	assert_eq(
		"\n".join(lines).md5_text(),
		CAST_PRINT,
		"the frame starts what it did:\n%s" % "\n".join(lines)
	)
	assert_eq(main.effects.live_numbers(), REACHED, "a number for each hit")
