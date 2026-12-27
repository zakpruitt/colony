class_name QuestEffects
extends Node
## The effects of quests and microskills: a done quest's prop bursting and paying by its size
## ([QuestPayout]) under words in the reward's colour, a fine one's saying what it paid and a grand
## one's named large on the screen; dust at a stuck door's foot at each shove, a miss's muted "Needs
## <microskill>" rising from the prop, a sprung trap's bone "Sprung!" with a shake and every hero
## flashing, "Learned <microskill>" over a hero, "<microskill>: <rank>" over the hero whose work
## reached the rank, and "QUEST!" popping over each hero who takes on a quest or opens a gate; and
## of side paths: "Needs a <microskill>" rising from a gate nobody can open, and a cache
## bursting into sparks as it opens. The coins and XP of a reward come from their own events,
## through [CombatEffects].
##
## [CombatEffects] makes it. It listens to [signal World.sim_event] and makes its words and
## particles through the world's [FxPool], at most [constant MAX_PARTICLES] particles at once.
## An event that may not animate ([method World.may_animate]) shows nothing.
##
## Every particle is in a Deepglow colour: the work's dust, flares, sparks and puffs in the light
## of the area the party is in ([method _light]), whatever pays in gold. The words are
## [code]gold[/code] for something gained, [code]bone[/code] or [code]soft[/code] otherwise.

## The word over a hero who takes on a quest or a gate, and its colour.
const CALLOUT: String = "QUEST!"
## The same by the quest's size ([enum QuestDef.Size]).
const CALLOUTS: Array[String] = [CALLOUT, "FINE QUEST!", "GRAND QUEST!"]
## What the find of a grand quest somebody can do says, how large, how far above the middle of the
## screen and for how long.
const GRAND_WORDS: String = "A GRAND QUEST"
const GRAND_SCALE: int = 3
const GRAND_RAISE: float = 92.0
const GRAND_LIFE: float = 1.8
## What a grand quest done says, large, and what it paid under it: how large each is at the normal
## zoom (the close one draws them as large on the screen), how far above the middle of the screen
## the first is, and for how long both.
const FIND_WORDS: String = "GRAND FIND"
const FIND_SCALE: int = 4
const FIND_RAISE: float = 118.0
const FIND_PAY_SCALE: int = 2
const FIND_LIFE: float = 2.2
## What a fine quest done says over what it paid, for how long both, and the least height they
## stand at: over the heroes' heads, and the room (in pixels of the screen) their bubbles take.
const FINE_WORDS: String = "Fine find"
const FINE_LIFE: float = 2.0
const FINE_OVER: float = 34.0
const BUBBLE_ROOM: float = 22.0
## The room under what a find paid for its resource and count ([ResourceEffects]), in pixels of the
## screen at the normal zoom, and the gap over them.
const HAUL_ROOM: float = 20.0
const HAUL_GAP: float = 2.0
const CALLOUT_COLOUR: StringName = UiColours.GOLD
const CALLOUT_SCALE: int = 2
## Its pop: from [constant CALLOUT_FROM] of its size to [constant CALLOUT_PEAK] and back to its
## size, over [constant CALLOUT_RISE] and [constant CALLOUT_SETTLE] seconds. Then it holds for
## [constant CALLOUT_HOLD] seconds, drifting up [constant CALLOUT_DRIFT] pixels, and blinks out:
## gone before the lead says its first line at the work spot.
const CALLOUT_FROM: float = 0.6
const CALLOUT_PEAK: float = 1.25
const CALLOUT_RISE: float = 0.1
const CALLOUT_SETTLE: float = 0.05
const CALLOUT_HOLD: float = 0.9
const CALLOUT_DRIFT: float = 4.0
const CALLOUT_LIFE: float = CALLOUT_RISE + CALLOUT_SETTLE + CALLOUT_HOLD + FxText.BLINK_TIME
## Pixels between the top of its hero's body and its baseline.
const CALLOUT_RAISE: float = 10.0
## The pool's budget the words are counted under.
const CALLOUT_BUDGET: StringName = &"quest_callout"
## Pixels kept between words stacked over one hero.
const STACK_GAP: float = 2.0
## The budgets of the words and names a "QUEST!" keeps clear of over its hero.
const CROWD_BUDGETS: Array[StringName] = [&"quest_text", &"ability_name"]
## The most particles these effects make at once.
const MAX_PARTICLES: int = FxPool.QUEST
## The words' font multiples: a done quest and a sprung trap large, a miss and a lesson small.
const DONE_SCALE: int = 2
const MISS_SCALE: int = 1
const LEARNED_SCALE: int = 1
## Seconds each kind of words stays.
const DONE_LIFE: float = 1.6
const MISS_LIFE: float = 1.8
const SPRUNG_LIFE: float = 1.2
const LEARNED_LIFE: float = 2.0
const SEALED_LIFE: float = 2.0
## The sparks of a cache opening: how many, their Deepglow colours (what pays is gold), and how
## high over its floor they start.
const CACHE_SPARKS_MIN: int = 16
const CACHE_SPARKS_MAX: int = 22
const CACHE_COLOURS: Array[StringName] = [&"gold", &"gold_hot", &"gold"]
const CACHE_RAISE: float = 8.0
## How fast the words rise, in pixels per second.
const RISE: float = 14.0
## Pixels between the top of a prop and the baseline of its words.
const OVER_PROP: float = 6.0
## How far above a hero's feet "Learned ..." sits: over LEVEL UP, which comes with it.
const LEARNED_RAISE: float = LoopBeats.LEVEL_UP_RAISE + 16.0
## Pixels above a hero's feet a chest's coin or a stone's mote flies to ([QuestPayout]).
const CHEST_HEIGHT: float = 14.0
## The camera's shake when a trap springs (a crit is 2.5, a hero's death 6).
const SPRUNG_SHAKE: float = 5.0
## The words' colours: a miss's, a trap's, a lesson's; a done quest's by its reward.
const MISS_COLOUR: StringName = UiColours.SOFT
const SPRUNG_COLOUR: StringName = UiColours.BONE
const LEARNED_COLOUR: StringName = UiColours.GOLD
const REWARD_COLOURS: Dictionary[QuestDef.Reward, StringName] = {
	QuestDef.Reward.GOLD: UiColours.GOLD,
	QuestDef.Reward.XP: UiColours.BONE,
}

## The big words showing, these among them: every word at [constant DONE_SCALE] or larger, and a
## lesson.
var big_words := BigWords.new()
## What a done quest throws.
var payout: QuestPayout

## The line under a fine or a grand find's name, while it shows; and what waits for it to go
## ([method after_find]).
var _find_pay: FxText
var _after_find: Array[Callable] = []

var _world: World
var _simulation: Simulation
var _rng := RandomNumberGenerator.new()
## What each "QUEST!" showing keeps clear of ([method _crowding]), dropped as it leaves the pool.
## Worked out again only when the count of words, names or "QUEST!"s changes, into the same
## arrays: a frame compares boxes only.
var _crowds: Dictionary[FxText, Array] = {}
## The counts of the quest words, ability names and "QUEST!"s when [member _crowds] was worked out.
var _crowd_counts: Vector3i = Vector3i(-1, -1, -1)


## Call once, before the first advance.
func setup(world: World, simulation: Simulation) -> void:
	_world = world
	_simulation = simulation
	_rng.seed = 28
	payout = QuestPayout.new(world, simulation, _rng)
	_world.listeners.hear(
		_on_sim_event,
		[
			SimEvent.Kind.QUEST_FOUND,
			SimEvent.Kind.QUEST_STARTED,
			SimEvent.Kind.GATE_STARTED,
			SimEvent.Kind.QUEST_DONE,
			SimEvent.Kind.QUEST_MISSED,
			SimEvent.Kind.MICROSKILL_LEARNED,
			SimEvent.Kind.SKILL_RANKED,
			SimEvent.Kind.GATE_SEALED,
			SimEvent.Kind.CACHE_OPENED
		]
	)
	var props: QuestProps = _world.quest_props
	if props != null and not props.worked.is_connected(_on_worked):
		props.worked.connect(_on_worked)


## Calls [param show], which puts words over a hero or high on the screen, once no find's words
## show: at once when none do. The close zoom has no room for both.
func after_find(show: Callable) -> void:
	if is_find_up():
		_after_find.append(show)
	else:
		show.call()


## Shows what waited, once the find's words are gone; a catch-up drops it. [LoopBeats] calls it each
## frame.
func advance() -> void:
	if _after_find.is_empty():
		return
	if _world.catching_up():
		_after_find.clear()
	elif not is_find_up():
		var due: Array[Callable] = _after_find
		_after_find = []
		for show: Callable in due:
			show.call()


## Whether the words of a fine or a grand quest done show.
func is_find_up() -> bool:
	return is_instance_valid(_find_pay) and not _find_pay.is_queued_for_deletion()


## Where a find's resource goes: the middle of the top of the line kept free under what it paid; not
## finite when no find's words show.
func haul_place() -> Vector2:
	if not is_find_up():
		return Vector2.INF
	return Vector2(_find_pay.position.x, _find_pay.rect().end.y + HAUL_GAP)


## The particles these effects show now.
func live_particles() -> int:
	return _world.fx.count(&"quest")


func _on_sim_event(event: SimEvent) -> void:
	if _world.quest_props == null or not _world.may_animate(event):
		return
	match event.kind:
		SimEvent.Kind.QUEST_FOUND:
			if event.flag and event.grade == QuestDef.Size.GRAND:
				after_find(_grand)
		SimEvent.Kind.QUEST_STARTED:
			for id: int in QuestWork.workers(_simulation.expedition):
				_call_out(id, CALLOUTS[event.grade])
		SimEvent.Kind.GATE_STARTED:
			_call_out(event.source_id)
		SimEvent.Kind.QUEST_DONE:
			_done(event)
		SimEvent.Kind.QUEST_MISSED:
			if event.flag:
				_sprung(_quest(event.target_id))
			else:
				_missed(_quest(event.target_id), event.amount)
		SimEvent.Kind.MICROSKILL_LEARNED:
			after_find(_lesson.bind(event.source_id, event.target_id, "Learned %s"))
		SimEvent.Kind.SKILL_RANKED:
			after_find(_ranked.bind(event.source_id, event.target_id, event.amount))
		SimEvent.Kind.GATE_SEALED:
			_sealed(event.target_id, event.amount)
		SimEvent.Kind.CACHE_OPENED:
			_cache_opened(event.amount)


## A GRAND QUEST, in gold high on the screen, over any big word already fixed there.
func _grand() -> void:
	_lift_clear([_fixed(GRAND_WORDS, GRAND_SCALE, GRAND_RAISE, GRAND_LIFE)])


## A big word fixed to the screen, in gold, [param raise] pixels above its middle.
func _fixed(words: String, factor: int, raise: float, life: float) -> FxText:
	var text := FxText.new()
	text.name = "GrandQuest"
	text.kind = &"banner"
	text.text = words
	text.color = UiColours.colour(UiColours.GOLD)
	text.scale_factor = factor
	text.outline = true
	text.z_index = 3
	text.life = life
	text.on_screen = true
	text.screen_offset = Vector2(0, -raise)
	text.follow = _keep_fixed
	text.start(Vector2.ZERO)
	_world.fx.add(text, &"quest_text")
	big_words.add(text)
	return text


## Raises [param lines], words fixed to the screen, together until none lies on another big word
## fixed there, nor the [param below] pixels kept free under each.
func _lift_clear(lines: Array[FxText], below: float = 0.0) -> void:
	big_words.settle()
	for _pass: int in big_words.showing.size():
		var lift: float = 0.0
		for word: FxText in big_words.showing:
			if not word.on_screen or lines.has(word):
				continue
			for line: FxText in lines:
				var kept: Rect2 = line.rect().grow_individual(0.0, 0.0, 0.0, below)
				if word.rect().intersects(kept):
					lift = maxf(lift, kept.end.y - word.rect().position.y + BigWords.GAP)
		if lift == 0.0:
			return
		for line: FxText in lines:
			_raise(line, lift)
		big_words.settle()


## Moves [param text], fixed to the screen, up by [param by] of the world's pixels.
func _raise(text: FxText, by: float) -> void:
	text.screen_offset.y -= by * (_world.camera.zoom.y if _world.camera != null else 1.0)


## Keeps words fixed to the screen at their place on it as the camera moves.
func _keep_fixed(text: FxText) -> bool:
	text.jolt = _world.camera.offset if _world.camera != null else Vector2.ZERO
	big_words.settle()
	return true


## The quest [param event] tells of is done: its prop bursts and pays by its size, under words that
## say what was done. A fine one's or a grand one's name it and say what it paid instead.
func _done(event: SimEvent) -> void:
	var quest: StringName = _quest(event.target_id)
	var def: QuestDef = Content.quest(quest)
	if def == null:
		return
	var paid := QuestPayout.Payment.new()
	paid.quest = quest
	paid.size = event.grade as QuestDef.Size
	paid.opener = event.source_id
	paid.feet = _prop_spot()
	paid.height = _prop_height(quest)
	paid.colours = _prop_colours(quest)
	paid.light = _light()
	payout.pay(paid)
	var colour: StringName = REWARD_COLOURS.get(def.reward, UiColours.GOLD)
	match paid.size:
		QuestDef.Size.FINE:
			_name_fine(QuestPayout.words(def, event.amount), colour, paid)
		QuestDef.Size.GRAND:
			_name_grand(QuestPayout.words(def, event.amount))
		_:
			var over: Vector2 = paid.feet + Vector2(0, -paid.height - OVER_PROP)
			var opened: String = QuestProps.DONE_WORDS.get(quest, def.display_name)
			_words(opened, colour, DONE_SCALE, DONE_LIFE, over)


## Fine find over [param pay], standing over the prop and the heroes' bubbles, its resource's line
## under them.
func _name_fine(pay: String, colour: StringName, paid: QuestPayout.Payment) -> void:
	var height: float = maxf(paid.height, FINE_OVER) + (BUBBLE_ROOM + HAUL_ROOM) / _zoom()
	var over: Vector2 = paid.feet + Vector2(0, -height - HAUL_GAP)
	_find_pay = _words(pay, colour, DONE_SCALE, FINE_LIFE, over)
	var named: FxText = _words(FINE_WORDS, UiColours.GOLD, DONE_SCALE, FINE_LIFE, over)
	for text: FxText in [_find_pay, named]:
		text.pops = false
		text.velocity = Vector2.ZERO
	over.y -= _find_pay.rect().end.y - over.y
	_find_pay.start(over)
	over.y += _find_pay.rect().position.y - named.rect().end.y
	named.start(over)


## GRAND FIND high on the screen over [param pay], its resource's line under them.
func _name_grand(pay: String) -> void:
	var find: FxText = _fixed(FIND_WORDS, FIND_SCALE / _zoom(), FIND_RAISE, FIND_LIFE)
	_find_pay = _fixed(pay, FIND_PAY_SCALE / _zoom(), FIND_RAISE, FIND_LIFE)
	_find_pay.pops = false
	big_words.settle()
	_raise(_find_pay, _find_pay.rect().position.y - find.rect().end.y)
	_lift_clear([find, _find_pay], HAUL_GAP + HAUL_ROOM / _zoom())


## The camera's zoom level: 1, or 2 for the close view.
func _zoom() -> int:
	return _world.camera.zoom_level() if _world.camera != null else 1


## A shove at a stuck door (a cycle of the worker's pose) puffs dust at the door's foot.
func _on_worked(_hero_id: int) -> void:
	if _simulation.expedition.work.quest() == &"stuck_door":
		payout.dust(_prop_spot(), _light())


func _missed(quest: StringName, skill_index: int) -> void:
	var skills: Array[StringName] = Content.microskill_ids()
	if skill_index < 0 or skill_index >= skills.size():
		return
	var skill: MicroskillDef = Content.microskill(skills[skill_index])
	var props: QuestProps = _world.quest_props
	var top: float = maxf(_prop_height(quest), props.reveal.mark_top(props.party_chamber()))
	var at: Vector2 = _prop_spot() + Vector2(0, -top - OVER_PROP)
	_words("Needs %s" % skill.display_name, MISS_COLOUR, MISS_SCALE, MISS_LIFE, at)


func _sprung(quest: StringName) -> void:
	var at: Vector2 = _prop_spot() + Vector2(0, -_prop_height(quest) - OVER_PROP)
	_words("Sprung!", SPRUNG_COLOUR, DONE_SCALE, SPRUNG_LIFE, at)
	_world.camera.shake(SPRUNG_SHAKE)
	# Every hero flashes as a hit does, even one too hurt to lose more (no HIT for it).
	for hero: Hero in _simulation.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite != null and not sprite.is_dead():
			sprite.play_hit()


## The party reached [param rank] in a skill by work hero [param hero_id] led: said clear of the
## words of the quest just done too, which rise beside that hero.
func _ranked(hero_id: int, skill_index: int, rank: int) -> void:
	var said: String = "%s: " + RankWords.name_of(rank)
	_lesson(hero_id, skill_index, said, _world.fx.nodes(&"quest_text"))


## [param said], with the name of the skill at [param skill_index] put in it, over hero
## [param hero_id]: clear of every word over a hero, of the abilities' names showing and of each of
## [param also]. Numbers and names that come while it shows keep off it.
func _lesson(hero_id: int, skill_index: int, said: String, also: Array[Node2D] = []) -> void:
	var skills: Array[StringName] = Content.microskill_ids()
	if skill_index < 0 or skill_index >= skills.size() or _world.character(hero_id) == null:
		return
	var words: String = said % Content.microskill(skills[skill_index]).display_name
	var text: FxText = _words(words, LEARNED_COLOUR, LEARNED_SCALE, LEARNED_LIFE, Vector2.ZERO)
	text.velocity = Vector2(0, -4)
	text.z_index = 2
	text.follow_id = hero_id
	text.screen_offset = Vector2(0, -LEARNED_RAISE)
	text.follow = _keep_over_hero
	text.start(_world.feet_position(hero_id) + text.screen_offset)
	# Over every "QUEST!", not only its hero's: a neighbour's may be stacked where it would start.
	# Then clear of those and of every word that stacks at once, so neither move undoes the other.
	var callouts: Array[Node2D] = []
	if _world.fx.count(CALLOUT_BUDGET) > 0:
		callouts = _world.fx.nodes(CALLOUT_BUDGET)
		_stack(text, callouts)
	callouts.append_array(also)
	callouts.append_array(_world.fx.nodes(&"ability_name"))
	LoopBeats.clear_of_words(text, _world, callouts)
	big_words.add(text)


## "QUEST!" pops over hero [param hero_id], who takes something on; one already there starts
## again.
func _call_out(hero_id: int, words: String = CALLOUT) -> void:
	var sprite: CharacterSprite = _world.character(hero_id)
	if sprite == null:
		return
	var showing: Array[FxText] = _callouts_over(hero_id)
	if not showing.is_empty():
		showing[0].age = 0.0
		return
	var text := FxText.new()
	text.name = "QuestCallout"
	text.kind = &"callout"
	text.text = words
	text.color = UiColours.colour(CALLOUT_COLOUR)
	text.scale_factor = CALLOUT_SCALE
	text.outline = true
	text.pops = false
	text.grow_from = CALLOUT_FROM
	text.grow_peak = CALLOUT_PEAK
	text.grow_rise = CALLOUT_RISE
	text.grow_settle = CALLOUT_SETTLE
	text.life = CALLOUT_LIFE
	text.velocity = Vector2(0, -CALLOUT_DRIFT / CALLOUT_HOLD)
	text.z_index = 2
	text.follow_id = hero_id
	var head: float = SpriteBounds.body_rect(sprite, Vector2.ZERO).position.y
	text.screen_offset = Vector2(0, head - CALLOUT_RAISE)
	text.follow = _keep_callout
	text.start(_world.feet_position(hero_id) + text.screen_offset)
	var crowd: Array[FxText] = []
	_crowding(text, crowd)
	_stack(text, crowd)
	if _world.fx.add(text, CALLOUT_BUDGET):
		big_words.add(text)
		_crowds[text] = crowd
		text.tree_exiting.connect(_forget_crowd.bind(text))


## "Needs a <microskill>" rising from the gate nobody can open.
func _sealed(gate_index: int, skill_index: int) -> void:
	var props: SideProps = _world.side_props
	var words: String = GateTip.sealed_line(skill_index)
	var index: int = props.nearest(gate_index) if props != null else -1
	if index < 0 or words.is_empty():
		return
	var stage: int = _simulation.expedition.depth
	var height: float = maxf(SideProps.height_of(props.gate_at(stage, index).sprite), 16.0)
	var at: Vector2 = props.gate_at(stage, index).spot() + Vector2(0, -height - OVER_PROP)
	_words(words, MISS_COLOUR, MISS_SCALE, SEALED_LIFE, at)


## The cache of side path [param index] on the party's stage bursts into sparks.
func _cache_opened(index: int) -> void:
	if _world.side_props == null:
		return
	var feet: Vector2 = _world.side_props.cache_at(_simulation.expedition.depth, index).spot()
	var middle: Vector2 = feet + Vector2(0, -CACHE_RAISE)
	for i: int in _rng.randi_range(CACHE_SPARKS_MIN, CACHE_SPARKS_MAX):
		var spark: FxParticle = _particle(&"cache_spark")
		if spark == null:
			break
		spark.color = Deepglow.colour(CACHE_COLOURS[i % CACHE_COLOURS.size()])
		spark.size = 2 + i % 2
		var angle: float = _rng.randf_range(PI * 1.1, PI * 1.9)
		spark.velocity = Vector2(cos(angle), sin(angle)) * _rng.randf_range(70.0, 170.0)
		spark.gravity = QuestPayout.GRAVITY
		spark.floor_y = feet.y
		spark.bounce = 0.35
		spark.life = _rng.randf_range(0.45, 0.85)
		spark.start(
			middle + Vector2(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-3.0, 3.0)).round()
		)


## After each advance, a text over a hero stays over it while it is there.
func _keep_over_hero(text: FxText) -> bool:
	if _world.character(text.follow_id) != null:
		text.set_anchor(_world.feet_position(text.follow_id) + text.screen_offset)
	return true


## As [method _keep_over_hero], and a "QUEST!" that a word it keeps clear of has reached moves up
## over that word: names over a hero rise faster than it does, and workers walk into one another.
func _keep_callout(text: FxText) -> bool:
	if _world.character(text.follow_id) == null:
		return true
	_keep_over_hero(text)
	_count_crowds()
	if _crowds.has(text):
		_stack(text, _crowds[text], 0.0)
	return true


## Moves [param text], over its hero, up over each of [param others] (FxTexts, some perhaps
## freed since) it comes within [param reach] pixels of, to [constant STACK_GAP] above it, and
## gives it the slot over the highest of them it is moved over. A word being placed reaches out
## the whole gap; one already showing moves only once it overlaps, so the pixel either way its
## rounded place and a neighbour's may differ by never sends it leaping over the other.
func _stack(text: FxText, others: Array, reach: float = STACK_GAP) -> void:
	for _pass: int in others.size():
		var moved: bool = false
		var mine: Rect2 = text.rect()
		for i: int in others.size():
			var held: Variant = others[i]
			if not is_instance_valid(held):
				continue
			var other: FxText = held
			var theirs: Rect2 = other.rect()
			if not theirs.grow(reach).intersects(mine):
				continue
			text.screen_offset.y += theirs.position.y - STACK_GAP - mine.end.y
			text.slot = maxi(text.slot, other.slot + 1)
			text.set_anchor(_world.feet_position(text.follow_id) + text.screen_offset)
			moved = true
			break
		if not moved:
			return


func _forget_crowd(callout: FxText) -> void:
	_crowds.erase(callout)


## Works out [member _crowds] again when a word, name or "QUEST!" has come or gone since it last
## was; nothing otherwise.
func _count_crowds() -> void:
	var fx: FxPool = _world.fx
	var counts := Vector3i(
		fx.count(CROWD_BUDGETS[0]), fx.count(CROWD_BUDGETS[1]), fx.count(CALLOUT_BUDGET)
	)
	if counts == _crowd_counts:
		return
	_crowd_counts = counts
	for callout: FxText in _crowds:
		_crowding(callout, _crowds[callout])


## Fills [param into] with what [param callout], a "QUEST!", keeps clear of: the words and names
## over its hero, and each "QUEST!" older than it (two workers side by side would have theirs on
## top of one another). Never a younger one: heroes bob apart as they walk, and two words each
## keeping clear of the other would leapfrog up the screen.
func _crowding(callout: FxText, into: Array) -> void:
	into.clear()
	for budget: StringName in CROWD_BUDGETS:
		for node: Node2D in _world.fx.nodes(budget):
			var text := node as FxText
			if text != null and text.follow_id == callout.follow_id:
				into.append(text)
	for node: Node2D in _world.fx.nodes(CALLOUT_BUDGET):
		if node == callout:
			break
		into.append(node)


## The "QUEST!" words over hero [param hero_id].
func _callouts_over(hero_id: int) -> Array[FxText]:
	var found: Array[FxText] = []
	if _world.fx.count(CALLOUT_BUDGET) == 0:
		return found
	for node: Node2D in _world.fx.nodes(CALLOUT_BUDGET):
		var text := node as FxText
		if text.follow_id == hero_id:
			found.append(text)
	return found


## Words rising from [param at] (the centre of their baseline).
func _words(words: String, colour: StringName, factor: int, life: float, at: Vector2) -> FxText:
	var text := FxText.new()
	text.name = "QuestText"
	text.kind = &"quest"
	text.text = words
	text.color = UiColours.colour(colour)
	text.scale_factor = factor
	text.z_index = 2
	text.life = life
	text.velocity = Vector2(0, -RISE)
	text.start(at)
	_world.fx.add(text, &"quest_text")
	if factor >= DONE_SCALE:
		big_words.add(text)
	return text


func _particle(kind: StringName) -> FxParticle:
	return payout.particle(kind)


## How many "QUEST!" words show now (for tests).
func callouts_shown() -> int:
	return _world.fx.count(CALLOUT_BUDGET)


# --- Reading -------------------------------------------------------------------


func _quest(index: int) -> StringName:
	var ids: Array[StringName] = Content.quest_ids()
	return ids[index] if index >= 0 and index < ids.size() else &""


## Where the prop of the quest just met stands: in the chamber the party is in.
func _prop_spot() -> Vector2:
	var key: Vector2i = _world.quest_props.party_chamber()
	if key.y < 0:
		return _world.feet_position(_simulation.party.heroes[0].id)
	return _world.quest_props.at(key.x, key.y).spot()


func _prop_height(quest: StringName) -> float:
	var sheet: PixelSheet = QuestProps.sheet_of(quest)
	return float(sheet.size.y) if sheet != null else 16.0


## The colours of [param quest]'s prop as it shows here: its sheet's, drawn in
## [constant PropLight.HOME]'s light, with that light swapped for this area's as
## [method PropLight.material] swaps it.
func _prop_colours(quest: StringName) -> PackedColorArray:
	var sheet: PixelSheet = QuestProps.sheet_of(quest)
	if sheet == null:
		return PackedColorArray()
	var part: AtlasTexture = sheet.part(StringName(sheet.part_names[0]))
	var colours: PackedColorArray = HitColours.sheet_colors(part.atlas)
	var home: DeepglowTone = Deepglow.of_area(PropLight.HOME)
	var here: DeepglowTone = _light()
	var from: PackedStringArray = [
		home.colour.to_html(false), home.hot.to_html(false), home.dim.to_html(false)
	]
	var to: PackedColorArray = [here.colour, here.hot, here.dim]
	for i: int in colours.size():
		var swapped: int = from.find(colours[i].to_html(false))
		if swapped >= 0:
			colours[i] = to[swapped]
	return colours


## The light of the area the party is in: the work's dust, flares, sparks and puffs take it.
func _light() -> DeepglowTone:
	var place: StringName = _simulation.expedition.place
	return Deepglow.of_area(place if place != &"" else PropLight.HOME)
