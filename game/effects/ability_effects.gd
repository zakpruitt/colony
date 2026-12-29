class_name AbilityEffects
extends Node
## Abilities on screen: what a fighter's action or passive is and does, told plainly.
##
## - An ability's name rises over its fighter in the hero's (or a monster's) colour, at most
##   [constant MAX_NAMES] stacked over one fighter. An action is named as its wind-up begins, a
##   passive as it fires.
## - An action's wind-up lights its fighter (a pulsing glow for its length) and performs its
##   move; a heavy blow throws a larger spark, damage to many a ring on the floor (none for an
##   ability a class's drawer draws, [method ClassDrawers.takes], or a guardian's look,
##   [method GuardianLooks.takes]), a push kicks dust at the
##   feet of the foes the events say it landed on (its target, and whoever its ability's other
##   effects reached in that tick) and of any it threw that nothing else of it reached, as they
##   slide; one that comes later than its use kicks it up as it lands. A heal shows the heal effect
##   [CombatEffects] already draws for every HEALED, and a revive stands the fallen hero up
##   ([method FallenParty.stand]), even one revived in the frame it fell.
## - The statuses are [StatusMarks], drawn from [member statuses]; a status's damage number takes
##   the colour of the hero who put it there ([method number_color]).
## - A strike that misses shows [code]Miss[/code], damage a shield absorbs [code]Blocked[/code]
##   (once a second for one shield, however many blows it takes).
## - A champion met is called out ([ChampionEffects]), and names over a champion stand over its
##   mark ([method ChampionMark.room_over]).
##
## It listens to [signal World.sim_event] before [CombatEffects] does (that one asks it the colour
## of a number), and makes its names, words, rings and particles through the world's [FxPool].
## Everything moves from elapsed time, so a test can step it exactly. Names, words and
## [CombatEffects]' numbers keep inside the band between the HUD's top and bottom, so they never
## cover a health bar.

# Names.
## Seconds a name shows, and how fast it drifts up, in pixels a second.
const NAME_LIFE: float = 1.2
const NAME_DRIFT: float = 8.0
## Seconds after which a name has been read, and goes if it lies over a number; and those it then
## has left, one blink of the two a text goes with.
const NAME_READ: float = 0.5
const NAME_GOES: float = FxText.BLINK_TIME / 2.0
## A box that holds every place a text can be.
const EVERYWHERE := Rect2(-1e6, -1e6, 2e6, 2e6)
## Pixels between the top of a fighter's head and its first name, room for the status marks
## between; and between two names stacked over one fighter.
const NAME_RAISE: float = 12.0
const NAME_STEP: float = 8.0
## How fast names that have come up against one another part, in pixels a second.
const NAME_LIFT: float = 60.0
## How near over a name a big word holds it down, in pixels: as high as two names under it.
const NAME_HELD: float = 20.0
## Where a name may start, in pixels from its place over its fighter, centred ones first: never
## so far that it stops reading as its fighter's.
const NAME_SPOTS: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(0, -9),
	Vector2(0, -18),
	Vector2(14, 0),
	Vector2(-14, 0),
	Vector2(14, -9),
	Vector2(-14, -9),
	Vector2(26, 0),
	Vector2(-26, 0),
	Vector2(18, -18),
	Vector2(-18, -18),
	Vector2(26, -9),
	Vector2(-26, -9),
	Vector2(0, -27),
	Vector2(26, -27),
	Vector2(-26, -27),
	Vector2(0, -36),
]
## The moments ahead, in seconds, at which a number showing is looked at for a name's spot.
const NAME_LOOKS: Array[float] = [0.0, 0.15, 0.3]
## The most names over one fighter at once.
const MAX_NAMES: int = 2
## Pixels a name or word keeps clear of the HUD's bands and the screen's sides.
const BAND_MARGIN: float = 2.0

# Wind-ups.
## The glow's colour on a figure with no colour of its own (a Deepglow figure glows in its own
## hot colour), its least and most, and how many times a second it pulses.
const GLOW_COLOR: StringName = UiColours.WHITE
const GLOW_LOW: float = 0.25
const GLOW_HIGH: float = 0.6
const GLOW_RATE: float = 6.0

# Landings.
## A damage effect at least this many times the fighter's damage is a heavy blow.
const HEAVY: float = 1.5
## The heavy blow's flash, in pixels, and how many large shards it throws.
const HEAVY_FLASH: int = 15
const HEAVY_SHARDS: int = 10
## A ring's seconds, and its reach in tiles when its effect reaches everyone.
const RING_LIFE: float = 0.4
const RING_EVERYONE: float = 4.0
## Seconds a pushed fighter's dust kicks, and the puffs it sheds in each: 21 a push.
const DUST_SECONDS: float = 0.35
const DUST_RATE: float = 60.0
## The share of a push's length a fighter must have gone since the last frame to have been thrown:
## less than all of it, as one running in takes a step back the same tick, and more than a step.
const THROWN: float = 0.5
## The most particles these effects make at once.
const MAX_PARTICLES: int = FxPool.ABILITY

# Misses.
const MISS_LIFE: float = 0.6
const MISS_LEAP: float = 45.0
const MISS_GRAVITY: float = 90.0

## The Deepglow colour a status washes its bearer toward ([StatusMarks]).
const STATUS_COLORS: Dictionary[int, StringName] = {
	AbilityEffect.Status.BURNING: &"ember",
	AbilityEffect.Status.BLEEDING: &"rogue",
}

## The statuses on every fighter.
var statuses: StatusBook = StatusBook.new()
## The marks of the statuses, beside the effects layer.
var marks: StatusMarks
## Whose colours a heavy blow and a ward take: [CombatEffects]' own, or one of its own when it
## has none; handed on to [member marks].
var hit_colours: HitColours
## A champion's callout as it is met ([ChampionEffects]).
var champions: ChampionEffects = ChampionEffects.new()
## The big words showing, which names keep off: [CombatEffects]' own, or none.
var big_words := BigWords.new()

var _world: World
var _simulation: Simulation
var _rng := RandomNumberGenerator.new()
var _spark_texture: Texture2D
## Per fighter winding up an action: real seconds of wind-up left, and whom it is aimed at.
var _glows: Dictionary[int, float] = {}
var _aims: Dictionary[int, int] = {}
var _glow_time: float = 0.0
## Per fighter winding up: its glow's colour, fetched as the wind-up begins.
var _glow_colours: Dictionary[int, Color] = {}
## [constant GLOW_COLOR], looked up once.
var _old_glow: Color = UiColours.colour(GLOW_COLOR)
## Per fighter: the action named as its wind-up began, so its landing is not named again.
var _announced: Dictionary[int, StringName] = {}
## Per pushed fighter: seconds of dust left.
var _dust: Dictionary[int, float] = {}
## The push being told: its fighter, its ability and its tick (a push lands on its target and on
## whoever that ability's other effects reach in the same tick).
var _pushing: Dictionary[int, StringName] = {}
var _push_tick: int = -1
## Per fighter: the tick a Blocked last showed over it.
var _blocked: Dictionary[int, int] = {}
## Of the names being parted, the highest first: the box of each, whether it has no room to rise,
## and the pixels it is to go down, or up if negative. Kept, so that a frame makes no lists of them.
var _name_boxes: Array[Rect2] = []
var _names_held: Array[bool] = []
var _name_ways: PackedFloat32Array = []


## Call once, before the first advance, and before [CombatEffects] listens to [param world].
func setup(world: World, simulation: Simulation) -> void:
	_world = world
	_simulation = simulation
	_rng.seed = 56
	if hit_colours == null:
		hit_colours = HitColours.new(simulation)
	var sheet: PixelSheet = PixelSheet.load_sheet(CombatEffects.SPARK_SHEET)
	_spark_texture = sheet.part(&"spark") if sheet != null else null
	_world.listeners.hear(_on_sim_event)
	champions.setup(world)
	if marks == null:
		marks = StatusMarks.new()
		marks.name = "StatusMarks"
		# Beside the effects layer, not in it (the layer holds only passing effects, and empties
		# when nothing happens): at its height over the darkness, just before it so under every
		# number, name and spark.
		marks.z_index = World.EFFECTS_Z
		marks.z_as_relative = false
		_world.add_child(marks)
		_world.move_child(marks, _world.effects_layer.get_index())
	marks.hit_colours = hit_colours  # one object answers whose light it is, for the whole fight
	marks.setup(world, statuses)


## Advances the glows, the dust and the marks by [param delta] real seconds; the pool moves the
## rest. [CombatEffects] calls it each frame.
func advance(delta: float) -> void:
	if _world == null or _world.fx == null:
		return
	hit_colours.telling(-1, &"")  # the frame's blows are told
	_glow_time += delta
	_advance_glows(delta)
	_advance_dust(delta)
	marks.advance(delta)
	_tend_names(delta)


## Whether [param box] (world pixels) is inside the band between the HUD's top and bottom.
func fits_band(box: Rect2) -> bool:
	return _band_shift(box) == Vector2.ZERO


## Keeps [param icon] (a resource drop) inside that band while it rises and hangs where the
## fighter fell; one flying to its place beside the gold crosses the screen to get there, as a coin
## does, and is left alone.
func keep_drop_in_band(icon: FxResource) -> void:
	if icon.phase == FxResource.Phase.RISE:
		var box := Rect2(icon.position - ResourceIcon.SIZE / 2.0, ResourceIcon.SIZE)
		icon.position += _band_shift(box)


## The name of the colour a damage or heal number of [param event] is drawn in: for damage a
## burning or bleeding status did, the class's of the hero who put the status there;
## [param fallback] otherwise, and when no hero did.
func number_color(event: SimEvent, fallback: StringName) -> StringName:
	if STATUS_COLORS.has(event.status):
		var own: StringName = hit_colours.name_of(event.source_id, event.ability_id)
		return fallback if own == UiColours.WHITE else own
	return fallback


## The names showing over fighter [param id], lowest first.
func names_over(id: int) -> Array[String]:
	var found: Array[String] = []
	var names: Array[FxText] = _names()
	for slot: int in MAX_NAMES:
		for text: FxText in names:
			if text.follow_id == id and text.slot == slot:
				found.append(text.text)
	return found


## Every name and word showing.
func texts() -> Array[FxText]:
	var found: Array[FxText] = _names()
	for word: Node2D in _world.fx.nodes(&"ability_word"):
		found.append(word as FxText)
	return found


## How many particles of [param kind] these effects have now.
func particles(kind: StringName) -> int:
	var count: int = 0
	for particle: Node2D in _world.fx.nodes(&"ability"):
		if (particle as FxParticle).kind == kind:
			count += 1
	return count


## Every particle these effects have now.
func all_particles() -> Array[FxParticle]:
	var found: Array[FxParticle] = []
	found.assign(_world.fx.nodes(&"ability"))
	return found


## The rings showing.
func rings() -> Array[FxRing]:
	var found: Array[FxRing] = []
	found.assign(_world.fx.nodes(&"ring"))
	return found


## True while fighter [param id] is lit for an action's wind-up.
func is_glowing(id: int) -> bool:
	return _glows.has(id)


# --- Events --------------------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	statuses.observe(event)
	if event.kind == SimEvent.Kind.HIT or event.kind == SimEvent.Kind.HEALED:
		var of_status: bool = event.status >= 0
		var dealt_by: StringName = event.ability_id if of_status else _dealt_at_once(event)
		hit_colours.telling(event.source_id, dealt_by)
	else:
		hit_colours.telling(-1, &"")
	var recent: bool = _world.may_animate(event)
	if event.tick != _push_tick:
		_pushing.clear()
	if _pushing.get(event.source_id, &"") != &"" and recent:
		_pushed_by(event)
	match event.kind:
		SimEvent.Kind.ABILITY_STARTED:
			_started(event, recent)
		SimEvent.Kind.ABILITY_USED:
			_used(event, recent)
		SimEvent.Kind.EFFECT_LANDED:
			if recent:
				_landed(event)
		SimEvent.Kind.HIT:
			if recent:
				_heavy(event)
		SimEvent.Kind.MISSED:
			if recent:
				_miss(event)
		SimEvent.Kind.DIED:
			_died(event.source_id)
		SimEvent.Kind.CHAMPION_MET:
			if recent:
				champions.call_out(event)
		SimEvent.Kind.STATUS_BEGAN:
			if event.status in AbilityEffect.HOLDING:
				# A fighter held still loses its wind-up: it never swings at nothing after.
				_stop_glow(event.target_id, true)
				var held: CharacterSprite = _world.character(event.target_id)
				if held != null:
					held.cancel_attack()
		SimEvent.Kind.ENCOUNTER_ENDED, SimEvent.Kind.PARTY_WIPED, SimEvent.Kind.AREA_CHANGED:
			_forget_fight()
		SimEvent.Kind.DEPTH_CHANGED:
			_forget_fight()


func _forget_fight() -> void:
	for id: int in _glows.keys():
		_stop_glow(id, true)
	_announced.clear()
	_dust.clear()
	_pushing.clear()
	_blocked.clear()


## An action's wind-up begins: its fighter glows for its length, and it is named.
func _started(event: SimEvent, recent: bool) -> void:
	var ability: AbilityDef = Content.ability(event.ability_id)
	var sprite: CharacterSprite = _world.character(event.source_id)
	if ability == null or sprite == null:
		return
	var age: int = _simulation.tick - event.tick
	var left: float = GamePace.real_of_ticks(maxi(event.amount - age, 0))
	_glows[event.source_id] = left
	_aims[event.source_id] = event.target_id
	_glow_colours[event.source_id] = _glow_colour(event.source_id, sprite)
	_light(event.source_id)
	if not recent:
		return
	_announce(event.source_id, ability)  # its fighter's move is the World's to play
	_announced[event.source_id] = ability.id


## An action lands or a passive fires: it is named (an action only if its wind-up was not), and
## what it does there is shown.
func _used(event: SimEvent, recent: bool) -> void:
	var ability: AbilityDef = _held_ability(event.source_id, event.ability_id)
	if ability == null:
		return
	if ability.is_action():
		_stop_glow(event.source_id, false)
	var named: bool = ability.is_action() and _announced.get(event.source_id, &"") == ability.id
	_announced.erase(event.source_id)
	if not recent:
		return
	if not named:
		_announce(event.source_id, ability)
	var square: bool = _has_look(ability.id)
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.DAMAGE and _many(effect) and not square:
			_ring(event, effect)
			break
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.PUSH and not effect.comes_later():
			_pushing[event.source_id] = ability.id
			_push_tick = event.tick
			if effect.lands in [AbilityEffect.Lands.TARGET, AbilityEffect.Lands.AROUND_TARGET]:
				_dust[event.target_id] = DUST_SECONDS
			_dust_thrown(event, effect)
			break


## An effect that comes later than its use lands: a push kicks up its dust.
func _landed(event: SimEvent) -> void:
	var ability: AbilityDef = _held_ability(event.source_id, event.ability_id)
	if ability == null or event.target_id >= ability.effects.size():
		return
	var effect: AbilityEffect = ability.effects[event.target_id]
	if effect.does == AbilityEffect.Does.PUSH:
		_dust_thrown(event, effect)


## The ability whose use dealt [param event] there and then ([method ClassDrawers.dealt_at_once]).
func _dealt_at_once(event: SimEvent) -> StringName:
	return _world.class_drawers.dealt_at_once(event) if _world.class_drawers != null else &""


## [param ability_id] as fighter [param id] holds it, augments and all
## ([method ClassDrawers.held_by]).
func _held_ability(id: int, ability_id: StringName) -> AbilityDef:
	if _world.class_drawers == null:
		return Content.ability(ability_id)
	return _world.class_drawers.held_by(id, ability_id)


## True if a class's drawer or a guardian's look draws [param ability_id], landing and all.
func _has_look(ability_id: StringName) -> bool:
	if _world.class_drawers != null and _world.class_drawers.takes(ability_id):
		return true
	return _world.guardian_looks != null and _world.guardian_looks.takes(ability_id)


## True if [param effect] lands on more than its target.
static func _many(effect: AbilityEffect) -> bool:
	match effect.lands:
		AbilityEffect.Lands.AROUND_TARGET:
			return effect.radius > 0.0
		AbilityEffect.Lands.ENEMIES, AbilityEffect.Lands.ALLIES:
			return true
	return false


## True if [param ability] deals a heavy blow: a damage effect of at least HEAVY times the
## fighter's damage.
static func is_heavy(ability: AbilityDef) -> bool:
	if ability == null:
		return false
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.DAMAGE and effect.multiplier >= HEAVY:
			return true
	return false


## A heavy blow's flash in its striker's hot and shards in its colours and white
## ([member hit_colours]); none for an ability with a look of its own, which is the blow.
func _heavy(event: SimEvent) -> void:
	var ability_id: StringName = _dealt_at_once(event)
	if ability_id == &"" or _has_look(ability_id):
		return
	if not is_heavy(_held_ability(event.source_id, ability_id)):
		return
	var kit: HitColours.Kit = hit_colours.of(event.source_id)
	var target: CharacterSprite = _world.character(event.target_id)
	if target == null:
		return
	var feet: Vector2 = target.position
	var impact: Vector2 = (
		feet + Vector2(0, -roundf(SpriteBounds.height_on(target, CombatEffects.IMPACT_HEIGHT)))
	)
	var flash: FxParticle = _particle(&"heavy")
	if flash != null:
		flash.shape = FxParticle.Shape.PUFF
		flash.color = kit.hot
		flash.size = HEAVY_FLASH
		flash.life = 0.16
		flash.start(impact)
	for i: int in HEAVY_SHARDS:
		var shard: FxParticle = _particle(&"heavy")
		if shard == null:
			break
		shard.color = kit.shards[i % kit.shards.size()]
		shard.texture = _spark_texture if i % 2 == 0 else null
		shard.size = 4 if i % 3 == 0 else 3
		var angle: float = TAU * (i + _rng.randf()) / HEAVY_SHARDS
		shard.velocity = Vector2.from_angle(angle) * _rng.randf_range(110.0, 190.0)
		shard.gravity = CombatEffects.SPARK_GRAVITY
		shard.floor_y = feet.y
		shard.life = _rng.randf_range(0.3, 0.5)
		shard.start(impact)


## A ring on the floor from the target (an effect round it) or the fighter (one on every enemy).
func _ring(event: SimEvent, effect: AbilityEffect) -> void:
	var at_target: bool = effect.lands == AbilityEffect.Lands.AROUND_TARGET
	var from: CharacterSprite = _world.character(event.target_id if at_target else event.source_id)
	if from == null:
		return
	var ring := FxRing.new()
	ring.name = "Ring"
	ring.color = _fighter_color(event.source_id, event.ability_id)
	ring.reach = (effect.radius if effect.radius > 0.0 else RING_EVERYONE) * World.TILE
	ring.life = RING_LIFE
	ring.position = from.position + Vector2(0, -1)
	_world.fx.add(ring, &"ring")


## [param event] follows a push by its fighter in the same tick: if it is that ability's (a status
## it put on, a blow it dealt) on a foe, its receiver was pushed too, and kicks dust. What the
## ability gives its fighter's own side (a guard, a mending) pushes nobody.
func _pushed_by(event: SimEvent) -> void:
	var ability: StringName = _pushing[event.source_id]
	var landed: bool = false
	match event.kind:
		SimEvent.Kind.STATUS_BEGAN:
			landed = event.ability_id == ability
		SimEvent.Kind.HIT, SimEvent.Kind.MISSED:
			landed = event.status < 0 and event.ability_id == ability
	if landed and event.target_id >= 0 and _are_foes(event.source_id, event.target_id):
		_dust[event.target_id] = DUST_SECONDS


## Dust for whoever [param push] of [param event]'s ability threw that no other effect of it may
## reach, as a push can be wider than the blow it comes with and has no event of its own. Whom it
## reaches is the simulation's to say, so they are known by what it did: a foe it now has further
## from the pusher than where it had it last frame ([member WorldCast.goals], not yet set again as
## events are told). Its picture is no measure of that, as it trails whoever runs.
func _dust_thrown(event: SimEvent, push: AbilityEffect) -> void:
	var battle: Battle = _simulation.expedition.battle
	var pusher: Combatant = battle.combatant(event.source_id) if battle != null else null
	if pusher == null:
		return
	var least: float = push.push_tiles * World.TILE * THROWN
	for fighter: Combatant in battle.fighters():
		if fighter.team == pusher.team or not fighter.is_alive():
			continue
		var now: float = fighter.x * World.TILE
		var before: Vector2 = _world.cast.goals.get(fighter.id, Vector2(now, 0.0))
		var away: float = signf(fighter.x - pusher.x)
		if (now - before.x) * away > least:
			_dust[fighter.id] = DUST_SECONDS


## True if fighters [param one] and [param other] are on opposite sides.
static func _are_foes(one: int, other: int) -> bool:
	return (one < Expedition.FIRST_MONSTER_ID) != (other < Expedition.FIRST_MONSTER_ID)


func _miss(event: SimEvent) -> void:
	var target: CharacterSprite = _world.character(event.target_id)
	if target == null:
		return
	if event.flag:
		# One Blocked a second over a shield, however many blows it takes.
		var last: int = _blocked.get(event.target_id, -Simulation.TICKS_PER_SECOND)
		if event.tick - last < Simulation.TICKS_PER_SECOND:
			return
		_blocked[event.target_id] = event.tick
	var word := FxText.new()
	word.name = "Word"
	word.kind = &"miss"
	word.text = "Blocked" if event.flag else "Miss"
	word.color = UiColours.colour(UiColours.BONE if event.flag else UiColours.SOFT)
	word.scale_factor = 1
	word.life = MISS_LIFE
	word.velocity = Vector2(_rng.randf_range(-10.0, 10.0), -MISS_LEAP)
	word.gravity = MISS_GRAVITY
	word.z_index = 1
	word.follow = _keep_word
	var height: float = SpriteBounds.height_on(target, CombatEffects.NUMBER_HEIGHT)
	word.start(target.position + Vector2(0, -roundf(height)))
	_world.fx.add(word, &"ability_word")


## Keeps [param text], a Miss or a Blocked, inside the band as it leaps ([member FxText.follow]).
func _keep_word(text: FxText) -> bool:
	text.position += _band_shift(text.rect())
	return true


func _died(id: int) -> void:
	_stop_glow(id, true)
	_dust.erase(id)
	_blocked.erase(id)
	for attacker: int in _aims.keys():
		if _aims[attacker] == id and _glows.has(attacker):
			_stop_glow(attacker, true)  # the simulation drops a wind-up whose target died


# --- Names ---------------------------------------------------------------------


## Names [param ability] over fighter [param id]: a name already showing there starts again; a
## third pushes out the oldest.
func _announce(id: int, ability: AbilityDef) -> void:
	if _world.character(id) == null:
		return
	var over: Array[FxText] = []
	for text: FxText in _names():
		if text.follow_id == id:
			if text.text == ability.display_name:
				text.age = 0.0
				text.life = NAME_LIFE
				return
			over.append(text)
	var taken: Dictionary[int, bool] = {}
	for text: FxText in over:
		taken[text.slot] = true
	if over.size() >= MAX_NAMES:
		var oldest: FxText = over[0]
		for text: FxText in over:
			if text.age > oldest.age:
				oldest = text
		taken.erase(oldest.slot)
		_world.fx.remove(oldest)
	var slot: int = 0
	while taken.has(slot):
		slot += 1
	var name_text := FxText.new()
	name_text.name = "Name"
	name_text.kind = &"name"
	name_text.text = ability.display_name
	name_text.color = _fighter_color(id, ability.id)
	name_text.scale_factor = 1
	name_text.pops = false
	name_text.outline = true
	name_text.life = NAME_LIFE
	name_text.velocity = Vector2(0, -NAME_DRIFT)
	name_text.follow_id = id
	name_text.z_index = 2
	name_text.slot = slot
	name_text.follow = _keep_name
	_place_name(name_text)
	# A free row to start in; [method _part_names] keeps it clear as the fighters move.
	_find_room(name_text)
	_keep_name(name_text)
	_world.fx.add(name_text, &"ability_name")


## Moves [param name_text] to the first of [constant NAME_SPOTS] where it lies over no other name
## and no number, now or as the number rises ([constant NAME_LOOKS]), and on no big word; with
## none, to the one where it covers least, a name counting for more than any big word and either
## for more than any number.
func _find_room(name_text: FxText) -> void:
	var numbers: Array[FxText] = []
	for node: Node2D in _world.fx.nodes(&"combat_text"):
		var number := node as FxText
		if _is_number(number):
			numbers.append(number)
	var names: Array[FxText] = _names()
	big_words.settle()
	# Beside a big word a name goes first: one may touch the word, but never another name.
	var name_counts: float = 100.0 if big_words.showing.is_empty() else 1000000.0
	var best := Vector2.ZERO
	var least: float = INF
	for spot: Vector2 in NAME_SPOTS:
		name_text.screen_offset = spot
		_place_name(name_text)
		var box: Rect2 = name_text.rect().grow(1.0)
		var covered: float = 1000.0 * big_words.covered(box)
		for other: FxText in names:
			covered += name_counts * box.intersection(other.rect()).get_area()
		for number: FxText in numbers:
			for later: float in NAME_LOOKS:
				if number.age + later < number.life:
					covered += box.intersection(number.rect_at(number.age + later)).get_area()
		if covered < least:
			least = covered
			best = spot
		if covered == 0.0:
			break
	name_text.screen_offset = best
	_place_name(name_text)


## Parts the names that have come up against one another, and has those that have been read make
## room for the numbers. Called before the pool moves on, while every text is where the last frame
## drew it: from inside the pool's advance a name would lie over numbers that no frame shows under
## it. A name alone is found where the pool holds it, so a frame with one makes no list of them.
func _tend_names(delta: float) -> void:
	var count: int = _world.fx.count(&"ability_name")
	if count == 1:
		_make_room(_world.fx.touching(&"ability_name", EVERYWHERE))
	elif count > 1:
		var names: Array[FxText] = _names()
		_part_names(names, delta)
		for text: FxText in names:
			_make_room(text)


## Parts [param names] that have come up against one another, as their fighters close on one
## another: of two the upper one, whichever is older, rises off the other. If it has no room to, as
## a big word is over it ([method _is_held]) or a name that has none itself, the lower one goes
## down. Each goes at [constant NAME_LIFT] for [param delta] seconds at most, so none jumps, and
## stays where that leaves it.
func _part_names(names: Array[FxText], delta: float) -> void:
	names.sort_custom(_is_over)
	_name_boxes.resize(names.size())
	_names_held.resize(names.size())
	_name_ways.resize(names.size())
	for i: int in names.size():
		var box: Rect2 = names[i].rect()
		var held: bool = _is_held(box)
		_name_ways[i] = 0.0
		for j: int in i:
			var over: Rect2 = _name_boxes[j]
			# A pixel more than the gap two keep, or it would rise onto that one again, and tremble.
			held = held or _names_held[j] and box.grow(2.0).intersects(over)
			if not box.grow(1.0).intersects(over):
				continue
			var apart: float = over.end.y + 1.0 - box.position.y
			if _names_held[j]:
				_name_ways[i] = maxf(_name_ways[i], apart)
			else:
				_name_ways[j] = minf(_name_ways[j], -apart)
		_name_boxes[i] = box
		_names_held[i] = held
	var most: float = NAME_LIFT * delta
	for i: int in names.size():
		names[i].screen_offset.y += clampf(_name_ways[i], -most, most)


## Whether name [param a] is the one that gives way upwards to [param b]: the higher one, or of two
## at one height the younger.
static func _is_over(a: FxText, b: FxText) -> bool:
	var apart: float = a.position.y - b.position.y
	return apart < 0.0 or apart == 0.0 and a.order > b.order


## Whether a big word stands so near over the name in [param box] that it would be lifted onto it.
func _is_held(box: Rect2) -> bool:
	var over := Rect2(box.position - Vector2(0, NAME_HELD), Vector2(box.size.x, NAME_HELD))
	return big_words.covered(over) > 0.0


## The name [param text] (or null) goes if it has been read and lies over a number: it blinks out
## where it is, sooner than at its end.
func _make_room(text: FxText) -> void:
	if text == null or text.age < NAME_READ or text.life - text.age <= NAME_GOES:
		return
	if _is_on_number(text.rect()):
		text.life = text.age + NAME_GOES


## Whether [param box] shares a pixel with a number as the last frame drew it: one made or grown
## since then has moved on before it is seen so.
func _is_on_number(box: Rect2) -> bool:
	for node: Node2D in _world.fx.nodes(&"combat_text"):
		var text := node as FxText
		var drawn: bool = text.visible and text.age > maxf(text.grown_at, 0.0)
		if drawn and _is_number(text) and text.rect().intersects(box):
			return true
	return false


static func _is_number(text: FxText) -> bool:
	return text.kind == &"damage" or text.kind == &"heal"


## The names showing, oldest first.
func _names() -> Array[FxText]:
	var found: Array[FxText] = []
	found.assign(_world.fx.nodes(&"ability_name"))
	return found


## Puts [param text] over its fighter's head in its slot, inside the band; false (it goes) once
## the fighter is gone or carried off, as nothing is left over a place where nobody stands.
func _place_name(text: FxText) -> bool:
	var sprite: CharacterSprite = _world.character(text.follow_id)
	if sprite == null or not sprite.visible or sprite.loans.is_away():
		return false
	var anchor: Vector2 = _name_anchor(text)
	text.set_anchor(anchor)
	var shift: Vector2 = _band_shift(text.rect())
	if shift != Vector2.ZERO:
		text.set_anchor(anchor + shift)
	return true


## Where [param text] belongs over its fighter, who stands, whatever the band says.
func _name_anchor(text: FxText) -> Vector2:
	var sprite: CharacterSprite = _world.character(text.follow_id)
	var head: float = SpriteBounds.body_rect(sprite).position.y - ChampionMark.room_over(sprite)
	var over := Vector2(sprite.position.x, head - NAME_RAISE - text.slot * NAME_STEP)
	return over + text.screen_offset


## Keeps [param text] over its fighter ([method _place_name]) and off every big word that showed
## before it did: it steps aside by as little as takes it clear of the word and of every other
## name, and stays there, so it does not jump back once the word has gone. A shake of the camera
## is left out of it: what it moves comes back.
func _keep_name(text: FxText) -> bool:
	if not _place_name(text):
		return false
	if big_words.showing.is_empty():
		return true
	var band: Rect2 = WordBand.of(_world.camera, true)
	var box: Rect2 = text.rect()
	box.position += text.position_from(_name_anchor(text), text.age) - text.position
	var shift: Vector2 = WordBand.shift(box, band)
	box.position += shift
	var word: FxText = big_words.under(box, text.order)
	if word == null:
		return true
	var others: Array[Rect2] = []
	for other: FxText in _names():
		if other != text:
			others.append(other.rect().grow(1.0))
	var way: Vector2 = big_words.way_off(word, box, others, band)
	if way != Vector2.ZERO:
		text.screen_offset += shift + way
		_place_name(text)
	return true


## The name colour of fighter [param id] using [param ability_id]: a hero's class's colour (or
## the skin's it wears on the ability), a monster's most vivid sheet colour, or white.
func _fighter_color(id: int, ability_id: StringName) -> Color:
	if id < Expedition.FIRST_MONSTER_ID:
		return UiColours.colour(hit_colours.name_of(id, ability_id))
	var sprite: CharacterSprite = _world.character(id)
	return _vivid(sprite) if sprite != null else UiColours.colour(UiColours.WHITE)


## The most vivid colour of [param sprite]'s sheet.
func _vivid(sprite: CharacterSprite) -> Color:
	var sheet: Texture2D = SpriteBounds.sheet_of(sprite)
	return UiColours.colour(UiColours.WHITE) if sheet == null else SheetColours.of(sheet).vivid


# --- Ongoing -------------------------------------------------------------------


func _light(id: int) -> void:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return
	var wave: float = 0.5 + 0.5 * sin(_glow_time * TAU * GLOW_RATE)
	var colour: Color = _glow_colours.get(id, _old_glow)
	sprite.look.set_glow(colour, lerpf(GLOW_LOW, GLOW_HIGH, wave))


## The colour fighter [param id], shown as [param sprite], glows in: a Deepglow hero's class's hot,
## a Deepglow monster's area's hot ([HitColours] keeps both), anything else white.
func _glow_colour(id: int, sprite: CharacterSprite) -> Color:
	return hit_colours.of(id).hot if sprite.look.is_deepglow() else _old_glow


func _advance_glows(delta: float) -> void:
	for id: int in _glows.keys():
		_glows[id] -= delta
		if _glows[id] <= 0.0:
			_stop_glow(id, false)
		else:
			_light(id)


## Puts out the glow of [param id]; [param cancel] also ends its swing short.
func _stop_glow(id: int, cancel: bool) -> void:
	if not _glows.has(id):
		return
	_glows.erase(id)
	_aims.erase(id)
	var colour: Color = _glow_colours.get(id, _old_glow)
	_glow_colours.erase(id)
	var sprite: CharacterSprite = _world.character(id)
	if sprite != null:
		sprite.look.set_glow(colour, 0.0)
		if cancel:
			sprite.cancel_attack()


## Sheds the dust of every fighter pushed: a puff each time what is left of its seconds passes
## another [constant DUST_RATE]th of one, however long the frame. A frame as long as the whole dust
## (a stall) sheds none, nor does one that is carried off, and so is not on the floor.
func _advance_dust(delta: float) -> void:
	for id: int in _dust.keys():
		var before: int = _puffs_left(_dust[id])
		_dust[id] -= delta
		var sprite: CharacterSprite = _world.character(id)
		if sprite != null and not sprite.loans.is_away() and delta < DUST_SECONDS:
			for i: int in before - _puffs_left(_dust[id]):
				_shed_puff(sprite)
		if _dust[id] <= 0.0 or sprite == null:
			_dust.erase(id)


## How many puffs are still to come of [param seconds] of dust. The sliver added keeps a frame that
## is exactly one puff long from shedding none or two.
static func _puffs_left(seconds: float) -> int:
	return maxi(floori(seconds * DUST_RATE + 0.001), 0)


func _shed_puff(sprite: CharacterSprite) -> void:
	var puff: FxParticle = _particle(&"dust")
	if puff != null:
		puff.shape = FxParticle.Shape.PUFF
		puff.color = hit_colours.earth() if _rng.randi_range(0, 1) == 0 else hit_colours.smoke
		puff.size = _rng.randi_range(3, 5)
		puff.life = _rng.randf_range(0.25, 0.4)
		puff.velocity = Vector2(_rng.randf_range(-12.0, 12.0), _rng.randf_range(-14.0, -4.0))
		puff.start(sprite.position + Vector2(_rng.randf_range(-5.0, 5.0), -2.0).round())


# --- Making and placing --------------------------------------------------------


func _particle(kind: StringName) -> FxParticle:
	var made := FxParticle.new()
	made.name = "Particle"
	made.kind = kind
	return made if _world.fx.add(made, &"ability") else null


## The move that keeps [param rect] (world pixels) inside the band of the screen between the
## HUD's top and bottom bands, in whole pixels.
func _band_shift(rect: Rect2) -> Vector2:
	return WordBand.shift(rect, WordBand.of(_world.camera))
