class_name QuestEffects
extends Node
## The effects of quests and microskills: a done quest's prop bursting in its own colours under
## words in the reward's colour, with its own payoff (coins out of an opened chest, a stone's runes
## flaring and sending a mote to each living hero, a snip where the wire was; a wanderer's is its
## heal light, [QuestStory]'s), dust at a stuck door's foot at each shove, a miss's muted "Needs
## <microskill>" rising from the prop, a sprung trap's bone "Sprung!" with a shake and every hero
## flashing, "Learned <microskill>" over a hero, and "QUEST!" popping over each hero who takes on
## a quest or opens a gate; and of side paths: "Needs a <microskill>"
## rising from a gate nobody can open, and a cache bursting into sparks as it opens. The coins and
## XP of a reward come from their own events, through [CombatEffects].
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
## The burst of a done quest's prop.
const BURST_MIN: int = 12
const BURST_MAX: int = 16
const BURST_GRAVITY: float = 360.0
## The coins out of an opened chest: how many, and how high over the floor they leave.
const CHEST_COINS_MIN: int = 5
const CHEST_COINS_MAX: int = 8
const CHEST_RAISE: float = 8.0
## The XP motes leaving a read stone, and the flare of its runes: how high, how large, how long.
const RUNE_RAISE: float = 14.0
const FLARE_SIZE: int = 14
const FLARE_LIFE: float = 0.35
const FLARE_SPARKS: int = 8
## The snip where a wire was cut: how high over the floor, and its sparks.
const SNIP_RAISE: float = 3.0
const SNIP_SPARKS: int = 5
## The dust a shove at a door raises at its foot: how many puffs, and how far from its middle.
const DUST_PUFFS: int = 3
const DUST_SPREAD: float = 6.0
## Pixels above a hero's feet a chest's coin or a stone's mote flies to.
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

## The big words showing, these among them: every word at [constant DONE_SCALE] or larger.
var big_words := BigWords.new()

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
	_world.listeners.hear(
		_on_sim_event,
		[
			SimEvent.Kind.QUEST_FOUND,
			SimEvent.Kind.QUEST_STARTED,
			SimEvent.Kind.GATE_STARTED,
			SimEvent.Kind.QUEST_DONE,
			SimEvent.Kind.QUEST_MISSED,
			SimEvent.Kind.MICROSKILL_LEARNED,
			SimEvent.Kind.GATE_SEALED,
			SimEvent.Kind.CACHE_OPENED
		]
	)
	var props: QuestProps = _world.quest_props
	if props != null and not props.worked.is_connected(_on_worked):
		props.worked.connect(_on_worked)


## The particles these effects show now.
func live_particles() -> int:
	return _world.fx.count(&"quest")


func _on_sim_event(event: SimEvent) -> void:
	if _world.quest_props == null or not _world.may_animate(event):
		return
	match event.kind:
		SimEvent.Kind.QUEST_FOUND:
			if event.flag and event.grade == QuestDef.Size.GRAND:
				_grand()
		SimEvent.Kind.QUEST_STARTED:
			for id: int in QuestWork.workers(_simulation.expedition):
				_call_out(id, CALLOUTS[event.grade])
		SimEvent.Kind.GATE_STARTED:
			_call_out(event.source_id)
		SimEvent.Kind.QUEST_DONE:
			_done(_quest(event.target_id), event.source_id)
		SimEvent.Kind.QUEST_MISSED:
			if event.flag:
				_sprung(_quest(event.target_id))
			else:
				_missed(_quest(event.target_id), event.amount)
		SimEvent.Kind.MICROSKILL_LEARNED:
			_learned(event.source_id, event.target_id)
		SimEvent.Kind.GATE_SEALED:
			_sealed(event.target_id, event.amount)
		SimEvent.Kind.CACHE_OPENED:
			_cache_opened(event.amount)


## A GRAND QUEST, in gold high on the screen, over any big word already fixed there.
func _grand() -> void:
	var text := FxText.new()
	text.name = "GrandQuest"
	text.kind = &"banner"
	text.text = GRAND_WORDS
	text.color = UiColours.colour(UiColours.GOLD)
	text.scale_factor = GRAND_SCALE
	text.outline = true
	text.z_index = 3
	text.life = GRAND_LIFE
	text.on_screen = true
	text.screen_offset = Vector2(0, -GRAND_RAISE)
	text.follow = _keep_grand
	text.start(Vector2.ZERO)
	if not _world.fx.add(text, &"quest_text"):
		return
	var others: Array[FxText] = big_words.showing.duplicate()
	big_words.add(text)
	big_words.settle()
	for word: FxText in others:
		if word.on_screen and word.rect().intersects(text.rect()):
			text.screen_offset.y -= text.rect().end.y - word.rect().position.y + BigWords.GAP
			big_words.settle()


## Keeps the grand quest's words at their place on the screen as the camera moves.
func _keep_grand(text: FxText) -> bool:
	text.jolt = _world.camera.offset if _world.camera != null else Vector2.ZERO
	big_words.settle()
	return true


## [param quest] is done by [param opener], its lead.
func _done(quest: StringName, opener: int) -> void:
	var def: QuestDef = Content.quest(quest)
	if def == null:
		return
	var at: Vector2 = _prop_spot()
	var height: float = _prop_height(quest)
	var colour: StringName = REWARD_COLOURS.get(def.reward, UiColours.GOLD)
	var words: String = QuestProps.DONE_WORDS.get(quest, def.display_name)
	_words(words, colour, DONE_SCALE, DONE_LIFE, at + Vector2(0, -height - OVER_PROP))
	_burst(quest, at, height)
	match quest:
		&"locked_chest":
			_spill_coins(at, opener)
		&"rune_stone":
			_flare(at)
		&"tripwire":
			_snip(at)


## A shove at a stuck door (a cycle of the worker's pose) puffs dust at the door's foot.
func _on_worked(_hero_id: int) -> void:
	if _simulation.expedition.work.quest() != &"stuck_door":
		return
	var foot: Vector2 = _prop_spot()
	var light: DeepglowTone = _light()
	for i: int in DUST_PUFFS:
		var puff: FxParticle = _particle(&"door_dust")
		if puff == null:
			return
		puff.shape = FxParticle.Shape.PUFF
		puff.color = light.dim if i % 2 == 0 else light.colour
		puff.size = _rng.randi_range(3, 5)
		puff.life = _rng.randf_range(0.35, 0.55)
		puff.velocity = Vector2(_rng.randf_range(-14.0, 14.0), -_rng.randf_range(4.0, 10.0))
		puff.start((foot + Vector2(_rng.randf_range(-DUST_SPREAD, DUST_SPREAD), -1.0)).round())


## Coins spill out of the open chest, bounce, and fly to [param opener], who opened it.
func _spill_coins(feet: Vector2, opener: int) -> void:
	for i: int in _rng.randi_range(CHEST_COINS_MIN, CHEST_COINS_MAX):
		var coin := FxCoin.new()
		coin.name = "ChestCoin"
		coin.share = 0
		coin.floor_y = feet.y - 1.0
		coin.velocity = Vector2(_rng.randf_range(-70.0, 70.0), _rng.randf_range(-170.0, -110.0))
		coin.rest_time = 0.45 + 0.06 * i
		coin.age = _rng.randf_range(0.0, 0.3)
		coin.start(feet + Vector2(_rng.randf_range(-3.0, 3.0), -CHEST_RAISE).round())
		coin.target = _hero_chest.bind(opener, feet)
		_world.fx.add(coin, &"quest")


## The stone's runes flare, and a mote of XP drifts from it to each living hero.
func _flare(feet: Vector2) -> void:
	var runes: Vector2 = feet + Vector2(0, -RUNE_RAISE)
	var light: DeepglowTone = _light()
	var flare: FxParticle = _particle(&"rune_flare")
	if flare != null:
		flare.shape = FxParticle.Shape.PUFF
		flare.color = light.colour
		flare.size = FLARE_SIZE
		flare.life = FLARE_LIFE
		flare.start(runes)
	for i: int in FLARE_SPARKS:
		var spark: FxParticle = _particle(&"rune_flare")
		if spark == null:
			break
		spark.color = light.hot if i % 2 == 0 else light.colour
		spark.size = 1 + i % 2
		var angle: float = TAU * (i + _rng.randf()) / FLARE_SPARKS
		spark.velocity = Vector2.from_angle(angle) * _rng.randf_range(30.0, 60.0)
		spark.life = _rng.randf_range(0.3, 0.5)
		spark.start(runes.round())
	for hero: Hero in _simulation.party.heroes:
		if not hero.is_alive() or _world.character(hero.id) == null:
			continue
		var mote := FxMote.new()
		mote.name = "StoneMote"
		mote.hero_id = hero.id
		mote.velocity = Vector2(_rng.randf_range(-30.0, 30.0), _rng.randf_range(-70.0, -40.0))
		mote.start(runes + Vector2(_rng.randf_range(-3.0, 3.0), 0.0).round())
		mote.target = _hero_chest.bind(hero.id, Vector2.INF)
		_world.fx.add(mote, &"quest")


## A small bright snip where the wire was cut.
func _snip(feet: Vector2) -> void:
	var at: Vector2 = feet + Vector2(0, -SNIP_RAISE)
	var light: DeepglowTone = _light()
	var flash: FxParticle = _particle(&"snip")
	if flash != null:
		flash.shape = FxParticle.Shape.PUFF
		flash.color = light.hot
		flash.size = 5
		flash.life = 0.15
		flash.start(at)
	for i: int in SNIP_SPARKS:
		var spark: FxParticle = _particle(&"snip")
		if spark == null:
			break
		spark.color = light.hot if i == 0 else light.colour
		spark.size = 1
		var angle: float = _rng.randf_range(PI * 1.05, PI * 1.95)
		spark.velocity = Vector2(cos(angle), sin(angle)) * _rng.randf_range(40.0, 80.0)
		spark.gravity = BURST_GRAVITY
		spark.floor_y = feet.y
		spark.life = _rng.randf_range(0.2, 0.35)
		spark.start(at.round())


## Where a coin or mote for hero [param hero_id] flies to now: its chest; [param otherwise] once
## it is gone.
func _hero_chest(hero_id: int, otherwise: Vector2) -> Vector2:
	if _world.character(hero_id) == null:
		return otherwise
	return _world.feet_position(hero_id) + Vector2(0, -CHEST_HEIGHT)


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


func _learned(hero_id: int, skill_index: int) -> void:
	var skills: Array[StringName] = Content.microskill_ids()
	if skill_index < 0 or skill_index >= skills.size() or _world.character(hero_id) == null:
		return
	var skill: MicroskillDef = Content.microskill(skills[skill_index])
	var text: FxText = _words(
		"Learned %s" % skill.display_name, LEARNED_COLOUR, LEARNED_SCALE, LEARNED_LIFE, Vector2.ZERO
	)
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
	LoopBeats.clear_of_words(text, _world, callouts)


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
		spark.gravity = BURST_GRAVITY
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


## The prop's colours flying out from its middle, with a puff.
func _burst(quest: StringName, feet: Vector2, height: float) -> void:
	var colours: PackedColorArray = _prop_colours(quest)
	if colours.is_empty():
		return
	var middle: Vector2 = feet + Vector2(0, -roundf(height * 0.5))
	for i: int in _rng.randi_range(BURST_MIN, BURST_MAX):
		var bit: FxParticle = _particle(&"quest_burst")
		if bit == null:
			break
		bit.color = colours[_rng.randi_range(0, colours.size() - 1)]
		bit.size = _rng.randi_range(2, 3)
		var angle: float = _rng.randf_range(PI * 1.1, PI * 1.9)
		bit.velocity = Vector2(cos(angle), sin(angle)) * _rng.randf_range(60.0, 150.0)
		bit.gravity = BURST_GRAVITY
		bit.floor_y = feet.y
		bit.bounce = 0.35
		bit.life = _rng.randf_range(0.5, 0.9)
		bit.start(
			middle + Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0)).round()
		)
	var puff: FxParticle = _particle(&"quest_puff")
	if puff == null:
		return
	puff.shape = FxParticle.Shape.PUFF
	puff.color = _light().dim
	puff.size = CombatEffects.PUFF_SIZE
	puff.life = CombatEffects.PUFF_LIFE
	puff.velocity = Vector2(0, -12)
	puff.start(middle)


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
	var made := FxParticle.new()
	made.name = "QuestParticle"
	made.kind = kind
	return made if _world.fx.add(made, &"quest") else null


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
