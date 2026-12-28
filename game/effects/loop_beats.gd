class_name LoopBeats
extends RefCounted
## The beats of the loop on screen: LEVEL UP over the heroes who level together, each with its
## rising sparks, z's drifting up from resting heroes, the WIPED and stage-stable banners, the
## light and sparks of every revival (the party's, a revive in a fight, a hero getting up at the
## camp), and a guardian's coming (its name and the depth it guards), its flare each time its fury
## rises and its fall (GUARDIAN SLAIN).
##
## It hears [signal World.sim_event] itself and makes its texts and particles through
## [CombatEffects], which made it and advances it once a frame.

const LEVEL_UP_TIME: float = 1.2
const LEVEL_UP_PARTICLES: int = 22
## LEVEL UP's font multiple, and how far above the heroes' feet it sits, in pixels: clear of the
## numbers that leap from a hero's chest.
const LEVEL_UP_SCALE: int = 2
const LEVEL_UP_RAISE: float = 44.0
## The rows above its place LEVEL UP may take when numbers or names are there, and the pixels
## between two ([method _find_row]): the last is over four heroes struck and healed at once.
const LEVEL_UP_ROWS: int = 7
const LEVEL_UP_ROW: float = 14.0
## The pool's budgets of the words over heroes that stack ([method clear_of_words]): LEVEL UP's
## and a lesson's, and the pixels kept clear between two of them.
const STACKED_BUDGETS: Array[StringName] = [&"combat_text", &"quest_text"]
const STACK_GAP: float = 2.0
## Seconds between a resting hero's z's.
const Z_EVERY: float = 1.1
const BANNER_LIFE_STABLE: float = 2.0
## How far above the middle of the screen the depth banner sits, so it never covers WIPED.
const STABLE_RAISE: float = 40.0
const LIGHT_HEIGHT: int = 56
const LIGHT_LIFE: float = 0.9
## The sparks of a revival, rising from the hero's feet beside its column of light.
const REVIVAL_SPARKS: int = 12
## The longest a revival's spark lives, in seconds, and how far either side of the feet one
## starts, in pixels: within the hero's own width.
const SPARK_LIFE: float = 1.0
const SPARK_SPREAD: float = 5.0
## How high above a standing hero's feet its z's start, in pixels: over its head. A sitting
## hero's start as much lower as its head is.
const Z_HEIGHT: float = 28.0
## A guardian's coming: the name's and the depth line's font multiples, how far above the middle
## of the screen each sits, how long both stay, and the camera's one shake.
const ANNOUNCE_SCALE: int = 4
const ANNOUNCE_LINE_SCALE: int = 2
const ANNOUNCE_RAISE: float = 92.0
const ANNOUNCE_LINE_RAISE: float = 64.0
const ANNOUNCE_LIFE: float = 2.0
const ANNOUNCE_SHAKE: float = 4.0
## A guardian's flare as its fury rises: how far past its body the ring opens, in pixels, its
## sparks, and the longest one lives, in seconds.
const FLARE_PAST: float = 10.0
const FLARE_SPARKS: int = 16
const FLARE_LIFE: float = 0.9
## GUARDIAN SLAIN: its font multiple, how far above the middle it sits and how long it stays.
const SLAIN_SCALE: int = 4
const SLAIN_RAISE: float = 64.0
const SLAIN_LIFE: float = 2.5

var _fx: CombatEffects
var _world: World
var _simulation: Simulation
## Shared with the combat effects, so what they throw goes on as one sequence.
var _rng: RandomNumberGenerator
var _spark_texture: Texture2D
## The last LEVEL UP shown, the tick its heroes levelled on, and who they are.
var _level_word: FxText
var _levelled_at: int = -1
var _levelled: Array[int] = []
## Resting, and each hero's seconds to its next z.
var _resting: bool = false
var _z_in: Dictionary[int, float] = {}
## WIPED, until the party stands; the pool may have freed it.
var _defeat: FxText
## A revival seen this frame, shown once the world has put the heroes back on their feet.
var _revival_due: bool = false


## Call once: texts and particles are made through [param fx], with [param rng] and
## [param spark_texture].
func setup(
	fx: CombatEffects,
	world: World,
	simulation: Simulation,
	rng: RandomNumberGenerator,
	spark_texture: Texture2D
) -> void:
	_fx = fx
	_world = world
	_simulation = simulation
	_rng = rng
	_spark_texture = spark_texture
	world.listeners.hear(
		_on_sim_event,
		[
			SimEvent.Kind.LEVEL_UP,
			SimEvent.Kind.REST_STARTED,
			SimEvent.Kind.REST_ENDED,
			SimEvent.Kind.ENCOUNTER_STARTED,
			SimEvent.Kind.FURY_ROSE,
			SimEvent.Kind.GUARDIAN_SLAIN,
			SimEvent.Kind.PARTY_WIPED,
			SimEvent.Kind.PARTY_REVIVED,
			SimEvent.Kind.REVIVED,
			SimEvent.Kind.STABLE_DEPTH_REACHED
		]
	)
	if not world.fallen_party.rose_at_camp.is_connected(revival_effect):
		world.fallen_party.rose_at_camp.connect(revival_effect)


## Shows a revival seen since the last frame. [CombatEffects] calls it before the bolts'
## trails, and [method advance] after them, so effects join the pool in one order.
func light_revival() -> void:
	if _revival_due:
		_revival_due = false
		_revival_lights()


## The revival effect at hero [param hero_id]'s feet: its column of light, an outer one in the
## hero's class's colour and a white core, and sparks of both rising from the floor and fading.
## The same for every revival: one at the camp, a revive in a fight, and the party's after a wipe.
func revival_effect(hero_id: int) -> void:
	if _world.character(hero_id) == null:
		return
	var feet: Vector2 = _world.feet_position(hero_id)  # on the floor, under a hero still lying
	var own: StringName = _fx.hit_colours.name_of(hero_id)
	if not _light_column(feet, own, 16) or not _light_column(feet, UiColours.WHITE, 8):
		return
	for i: int in REVIVAL_SPARKS:
		var spark: FxParticle = _fx.new_particle(&"revival_spark")
		if spark == null:
			return
		spark.color = UiColours.colour(UiColours.WHITE if i % 3 == 0 else own)
		spark.texture = _spark_texture if i % 4 == 0 else null
		spark.size = 1 + i % 2
		spark.velocity = Vector2(_rng.randf_range(-6.0, 6.0), -_rng.randf_range(30.0, 60.0))
		spark.gravity = -10.0
		spark.life = _rng.randf_range(0.5, SPARK_LIFE)
		var side: float = _rng.randf_range(-SPARK_SPREAD, SPARK_SPREAD)
		spark.start(feet + Vector2(side, -_rng.randf_range(0.0, 3.0)).round())


## A column of revival light [param width] pixels wide standing on [param feet]; false when the
## budget has no room for it.
func _light_column(feet: Vector2, colour: StringName, width: int) -> bool:
	var light: FxParticle = _fx.new_particle(&"light")
	if light == null:
		return false
	light.shape = FxParticle.Shape.COLUMN
	light.color = UiColours.colour(colour)
	light.size = width
	light.height = LIGHT_HEIGHT
	light.life = LIGHT_LIFE
	light.start(feet)
	return true


## Moves the resting heroes' z's on by [param delta] seconds, and shows the words a find held back.
func advance(delta: float) -> void:
	_fx.quest_effects.advance()
	_rest_z(delta)


func _on_sim_event(event: SimEvent) -> void:
	var recent: bool = _world.may_animate(event)
	match event.kind:
		SimEvent.Kind.LEVEL_UP:
			if recent:
				_level_up(event.target_id, event.tick)
		SimEvent.Kind.REST_STARTED:
			_resting = true
			_z_in.clear()
		SimEvent.Kind.REST_ENDED:
			_resting = false
		SimEvent.Kind.ENCOUNTER_STARTED:
			_resting = false
			var guardian: Combatant = CombatEffects.battle_guardian(_simulation)
			if recent and guardian != null:
				_announce(guardian)
		SimEvent.Kind.FURY_ROSE:
			if recent:
				_flare(event.source_id)
		SimEvent.Kind.GUARDIAN_SLAIN:
			if recent:
				_slain()
		SimEvent.Kind.PARTY_WIPED:
			_resting = false
			if recent:
				var lasts: float = GamePace.real(Expedition.REVIVE_SECONDS)
				_defeat = _banner("WIPED", UiColours.BONE, 3, lasts, Vector2.ZERO)
		SimEvent.Kind.PARTY_REVIVED:
			# After a stall the frames' seconds fall behind the clock's, so the word may be left.
			if is_instance_valid(_defeat):
				_world.fx.remove(_defeat)
			if recent:
				_revival_due = true
		SimEvent.Kind.REVIVED:
			if recent:
				revival_effect(event.target_id)
		SimEvent.Kind.STABLE_DEPTH_REACHED:
			if recent:
				var words: String = (
					"%s STABLE" % PlaceText.here(_simulation, event.amount).to_upper()
				)
				_banner(words, UiColours.GOLD, 2, BANNER_LIFE_STABLE, Vector2(0, -STABLE_RAISE))


func _level_up(hero_id: int, tick: int) -> void:
	var hero: CharacterSprite = _world.character(hero_id)
	if hero == null:
		return
	var feet: Vector2 = hero.position
	var colors: Array[StringName] = [
		UiColours.GOLD, UiColours.GOLD, UiColours.WHITE, UiColours.GOLD
	]
	for i: int in LEVEL_UP_PARTICLES:
		var bit: FxParticle = _fx.new_particle(&"rise")
		if bit == null:
			break
		bit.color = UiColours.colour(colors[i % colors.size()])
		bit.texture = _spark_texture if i % 4 == 0 else null
		bit.size = 1 + i % 2
		bit.velocity = Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-75.0, -30.0))
		bit.gravity = -25.0
		bit.life = _rng.randf_range(0.6, LEVEL_UP_TIME)
		bit.start(
			feet + Vector2(_rng.randf_range(-11.0, 11.0), -_rng.randf_range(0.0, 8.0)).round()
		)
	_fx.quest_effects.after_find(_level_words.bind(hero_id, tick))


## LEVEL UP for hero [param hero_id], who levelled on [param tick]: a word of its own, or the one
## showing for others of that tick, moved to be over the middle of them all.
func _level_words(hero_id: int, tick: int) -> void:
	if _world.character(hero_id) == null:
		return
	var showing: bool = is_instance_valid(_level_word) and _world.fx.has(_level_word)
	var joins: bool = showing and tick == _levelled_at
	if not joins:
		_levelled_at = tick
		_levelled.clear()
		_level_word = _fx.new_text(&"banner")
		_level_word.text = "LEVEL UP"
		_level_word.color = UiColours.colour(UiColours.GOLD)
		_level_word.scale_factor = LEVEL_UP_SCALE
		# Over every number, so a fight's numbers never hide it.
		_level_word.z_index = 2
		_level_word.life = LEVEL_UP_TIME
		_level_word.velocity = Vector2(0, -6)
	_levelled.append(hero_id)
	_put_over(_level_word, _levelled)
	clear_of_words(_level_word, _world)
	_find_row(_level_word)
	if not joins:
		_show_big(_level_word, true)


## Puts [param words] at LEVEL UP's height over the middle of heroes [param ids], to keep that place
## by the last of them: the one furthest back moves about least in a fight.
func _put_over(words: FxText, ids: Array[int]) -> void:
	var stand := Rect2(_world.feet_position(ids[0]), Vector2.ZERO)
	for id: int in ids:
		stand = stand.expand(_world.feet_position(id))
	var over := Vector2(stand.get_center().x, stand.position.y - LEVEL_UP_RAISE)
	words.follow_id = ids[-1]
	words.screen_offset = over - _world.feet_position(words.follow_id)
	words.start(over)


## Shows [param words] as a big word ([BigWords]), [param banded] if [CombatEffects] keeps it in
## the band as it moves.
func _show_big(words: FxText, banded: bool = false) -> void:
	_fx.show_text(words)
	_fx.numbers.big_words.add(words, banded)


## Moves [param words], over heroes, to the first of their place and [constant LEVEL_UP_ROWS]
## rows above it that is in view and clear of the numbers and names showing, for as long as both
## show; failing that, clear of them now; failing that, their place. A row on another word is
## passed over.
func _find_row(words: FxText) -> void:
	var small: Array[FxText] = _beside(words)
	if small.is_empty():
		return
	var big: BigWords = _fx.numbers.big_words
	big.settle()
	var others: Array[FxText] = _stacked(words, _world)
	big.join(others)
	var usual: Rect2 = words.rect()
	for lasting: bool in [true, false]:
		for row: int in LEVEL_UP_ROWS + 1:
			var by := Vector2(0, -row * LEVEL_UP_ROW)
			var there := Rect2(usual.position + by, usual.size)
			if not _fx.ability_effects.fits_band(there):
				continue
			if row > 0 and _reached(there, words, others):
				continue
			if _touched(there, small) or (lasting and NumberPlace.meets(words, small, by)):
				continue
			words.screen_offset += by
			words.set_anchor(_world.feet_position(words.follow_id) + words.screen_offset)
			return


## The names showing, and the numbers whose drift can bring them under or over [param words]: in a
## crowd most are over other fighters, and their paths need not be worked out.
func _beside(words: FxText) -> Array[FxText]:
	var found: Array[FxText] = []
	found.assign(_world.fx.nodes(&"ability_name"))
	var mine: Rect2 = words.rect()
	for text: FxText in _fx.texts():
		if text.kind != &"damage" and text.kind != &"heal":
			continue
		var theirs: Rect2 = text.rect()
		# A pop to come makes its box at most half as wide again.
		var reach: float = absf(text.velocity.x) * (text.life - text.age) + theirs.size.x * 0.5
		if theirs.end.x + reach > mine.position.x and theirs.position.x - reach < mine.end.x:
			found.append(text)
	return found


## Whether one of [param others] shares a pixel with [param there] now.
static func _touched(there: Rect2, others: Array[FxText]) -> bool:
	for other: FxText in others:
		if other.rect().intersects(there):
			return true
	return false


## Whether [param words], put with their box on [param there], and one of [param others] come to
## share a pixel as both rise.
static func _reached(there: Rect2, words: FxText, others: Array[FxText]) -> bool:
	for other: FxText in others:
		if _reach(other, words).intersects(there):
			return true
	return false


## Raises [param words], over its hero and not yet shown, clear of every word over a hero showing
## that stacks ([member FxText.stacks]) and of each of [param also] (FxTexts it keeps clear of
## without their stacking), and makes it one: while its box would share a pixel with any of
## theirs, it starts [constant STACK_GAP] pixels above the highest of those it touches, and keeps
## that height over its hero. Each box is taken with the way the two words close on one
## another as they rise at their own speeds, so they stay apart while both show.
static func clear_of_words(words: FxText, world: World, also: Array[Node2D] = []) -> void:
	words.stacks = true
	var others: Array[FxText] = []
	for node: Node2D in also:
		var kept := node as FxText
		if kept != null and kept != words:
			others.append(kept)
	others.append_array(_stacked(words, world))
	for _pass: int in others.size():
		var mine: Rect2 = words.rect()
		var top: float = INF
		for other: FxText in others:
			var theirs: Rect2 = _reach(other, words)
			if theirs.intersects(mine):
				top = minf(top, theirs.position.y)
		if top == INF:
			return
		words.screen_offset.y += top - STACK_GAP - mine.end.y
		words.set_anchor(world.feet_position(words.follow_id) + words.screen_offset)


## The words over heroes showing that stack, [param words] apart.
static func _stacked(words: FxText, world: World) -> Array[FxText]:
	var found: Array[FxText] = []
	for budget: StringName in STACKED_BUDGETS:
		for node: Node2D in world.fx.nodes(budget):
			var text := node as FxText
			if text != null and text != words and text.stacks:
				found.append(text)
	return found


## The box of [param other] now, stretched by as far as it will come towards [param words], up
## or down, while both show.
static func _reach(other: FxText, words: FxText) -> Rect2:
	var both: float = maxf(minf(other.life - other.age, words.life - words.age), 0.0)
	var closing: float = (words.velocity.y - other.velocity.y) * both
	var shape: Rect2 = other.rect()
	if closing > 0.0:
		return shape.grow_individual(0.0, ceilf(closing), 0.0, 0.0)
	return shape.grow_individual(0.0, 0.0, 0.0, ceilf(-closing))


func _banner(
	words: String, color_name: StringName, factor: int, life: float, offset: Vector2
) -> FxText:
	var banner: FxText = _fx.new_text(&"banner")
	banner.text = words
	banner.color = UiColours.colour(color_name)
	banner.scale_factor = factor
	banner.life = life
	banner.on_screen = true
	banner.screen_offset = offset
	banner.start(_fx.screen_middle(offset))
	_show_big(banner)
	return banner


## Its name, large, in the upper middle of the screen, the depth it guards under it, and a shake.
func _announce(guardian: Combatant) -> void:
	var name: String = Content.monster(guardian.def_id).display_name.to_upper()
	var depth: String = PlaceText.here(_simulation, _simulation.expedition.depth).to_upper()
	_guardian_words(
		&"announce", name, UiColours.WHITE, ANNOUNCE_SCALE, ANNOUNCE_RAISE, ANNOUNCE_LIFE
	)
	_guardian_words(
		&"announce",
		"GUARDIAN OF %s" % depth,
		StringName("%s_light" % _simulation.expedition.place),
		ANNOUNCE_LINE_SCALE,
		ANNOUNCE_LINE_RAISE,
		ANNOUNCE_LIFE
	)
	_world.camera.shake(ANNOUNCE_SHAKE)


## The flare of guardian [param guardian_id] as its fury rises: a ring of its area's light opens
## from its middle and sparks of that light rise off its body.
func _flare(guardian_id: int) -> void:
	var guardian: CharacterSprite = _world.character(guardian_id)
	if guardian == null:
		return
	var light: HitColours.Kit = _fx.hit_colours.area()
	var body: Rect2 = SpriteBounds.body_rect(guardian)
	_fx.open_ring(body.get_center(), light.colour, body.size.x / 2.0 + FLARE_PAST)
	var colours: PackedColorArray = [light.hot, light.colour, light.colour, light.dim]
	for i: int in FLARE_SPARKS:
		var spark: FxParticle = _fx.new_particle(&"fury")
		if spark == null:
			return
		spark.color = colours[i % colours.size()]
		spark.texture = _spark_texture if i % 4 == 0 else null
		spark.size = 1 + i % 2
		spark.velocity = Vector2(_rng.randf_range(-16.0, 16.0), -_rng.randf_range(35.0, 80.0))
		spark.gravity = -25.0
		spark.life = _rng.randf_range(0.5, FLARE_LIFE)
		var across: float = _rng.randf_range(body.position.x, body.end.x)
		spark.start(Vector2(across, _rng.randf_range(body.get_center().y, body.end.y)).round())


## GUARDIAN SLAIN, in gold, above the middle of the screen.
func _slain() -> void:
	_guardian_words(
		&"slain", "GUARDIAN SLAIN", UiColours.GOLD, SLAIN_SCALE, SLAIN_RAISE, SLAIN_LIFE
	)


## Words of [param kind] for a guardian, [param raise] pixels above the middle of the screen for
## [param life] seconds, over everything.
func _guardian_words(
	kind: StringName, words: String, color_name: StringName, factor: int, raise: float, life: float
) -> void:
	var shown: FxText = _fx.new_text(kind)
	shown.text = words
	shown.color = UiColours.colour(color_name)
	shown.scale_factor = factor
	shown.z_index = 3
	shown.life = life
	shown.on_screen = true
	shown.screen_offset = Vector2(0, -raise)
	shown.start(_fx.screen_middle(shown.screen_offset))
	_show_big(shown)


func _revival_lights() -> void:
	for hero: Hero in _simulation.party.heroes:
		revival_effect(hero.id)


## While the party rests, a z drifts up from each living hero now and then.
func _rest_z(delta: float) -> void:
	if not _resting:
		return
	var index: int = 0
	for hero: Hero in _simulation.party.heroes:
		index += 1
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite == null or sprite.is_dead():
			continue
		var due: float = _z_in.get(hero.id, 0.15 + 0.27 * index) - delta
		if due > 0.0:
			_z_in[hero.id] = due
			continue
		_z_in[hero.id] = Z_EVERY
		var z: FxText = _fx.new_text(&"z")
		z.text = "z"
		z.color = UiColours.colour(UiColours.BONE)
		z.scale_factor = 2
		z.life = 1.3
		z.velocity = Vector2(5, -16)
		z.sway = 2.0
		z.sway_period = 0.9
		var sat: float = sprite.seat.shown()
		var height: float = (
			Z_HEIGHT * lerpf(1.0, CharacterSprite.SIT_HEIGHT, sat) - CharacterSprite.SIT_DROP * sat
		)
		z.start(sprite.position + Vector2(5, -roundf(height)))
		_fx.show_text(z)
