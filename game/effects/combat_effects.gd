class_name CombatEffects
extends Node2D
## Turns simulation events into impact: damage and heal numbers, hit sparks, a shake and
## a hit-stop on a crit, monsters bursting, coins bouncing out and flying to the purse, XP motes,
## bolt trails and a guardian's burst. The numbers are [FightNumbers]'; the beats of the
## loop (a level up, rest, a wipe, a revival, a stable stage, a guardian's coming, its fury and its
## fall) are [LoopBeats]'.
##
## It listens to [signal World.sim_event] and makes its effects through the world's [FxPool]
## ([member World.fx]), on [member World.effects_layer], so they move with the world. Everything
## moves only in [method advance], from elapsed time, so a test can step it exactly;
## [code]_process[/code] calls it once a frame, after the world has synced, and it advances the
## pool. Every effect ends by shrinking, blinking or flying away, and the pool frees it.

## One coin of a gold gain has reached the gold target; amount is that coin's share.
signal coin_collected(amount: int)

# Caps.
## The most numbers on screen at once; a further blow joins a number showing ([FightNumbers]).
const MAX_NUMBERS: int = 40
## The most particles at once; further particles are not made.
const MAX_PARTICLES: int = FxPool.COMBAT

# Numbers.
## Font multiples of a number, and of a large one, a crit's ([FightNumbers] says when it is large).
const NUMBER_SCALE: int = 2
const CRIT_SCALE: int = 3
## Seconds a number lives, and a large one (both under 0.8).
const NUMBER_LIFE: float = 0.7
const CRIT_LIFE: float = 0.78
## A number's leap upward and drift sideways, in pixels per second, and its fall.
const NUMBER_LEAP: float = 95.0
const NUMBER_DRIFT: float = 22.0
const NUMBER_GRAVITY: float = 230.0
## How high on the target a number appears, as a share of the sprite's height above its feet.
const NUMBER_HEIGHT: float = 1.0

# Sparks.
const SPARK_SHEET: String = "res://assets/sprites/fx/spark.png"
const SPARKS_MIN: int = 4
const SPARKS_MAX: int = 8
## A crit throws this many, at least twice the most a hit throws.
const CRIT_SPARKS_MIN: int = 16
const CRIT_SPARKS_MAX: int = 20
const SPARK_GRAVITY: float = 420.0
## Once several hits overlap, use short pinpoints so secondary blows leave the cast legible.
const BUSY_PARTICLES: int = 28
## How high on the target the sparks fly from, as a share of the sprite's height.
const IMPACT_HEIGHT: float = 0.45

# Weight.
## Pixels of camera shake for a crit and for a hero's death.
const CRIT_SHAKE: float = 2.5
const HERO_DEATH_SHAKE: float = 6.0
## Seconds every character's animation stands still on a crit.
const CRIT_FREEZE: float = 0.06

# Bursts.
const BURST_MIN: int = 10
const BURST_MAX: int = 20
const BURST_GRAVITY: float = 380.0
const PUFF_SIZE: int = 14
const PUFF_LIFE: float = 0.3
## A Deepglow monster's burst: every this many of its pieces is in the area's light or hot, and its
## ring opens to its width in these seconds.
const AREA_EVERY: int = 3
const RING_LIFE: float = 0.25
## The pool's budget its rings are under: their own, not the rings of abilities.
const RING_BUDGET: StringName = &"burst_ring"

# Coins.
## One coin per this much gold, at least 1 and at most COINS_MAX.
const GOLD_PER_COIN: int = 5
const COINS_MAX: int = 12

# XP.
## One mote per this much XP, at least 1 and at most MOTES_MAX.
const XP_PER_MOTE: int = 10
const MOTES_MAX: int = 3

# Guardians.
## A guardian's death: a hard shake and a hit-stop.
const GUARDIAN_DEATH_SHAKE: float = 12.0
const GUARDIAN_FREEZE: float = 0.2
## Its burst, in three waves, the first at once: seconds after the death each starts, and how many
## particles each throws, all in the guardian's own colours.
const GUARDIAN_WAVE_TIMES: Array[float] = [0.0, 0.32, 0.64]
const GUARDIAN_WAVE_SIZES: Array[int] = [34, 24, 18]
## The particles its death may make beyond MAX_PARTICLES: exactly its three waves and their
## flashes (two a wave).
const GUARDIAN_ALLOWANCE: int = 34 + 24 + 18 + 6
const GUARDIAN_GRAVITY: float = 300.0
## The coins of its gold: at least GUARDIAN_COINS_MIN, at most GUARDIAN_COINS_MAX.
const GUARDIAN_COINS_MIN: int = 20
const GUARDIAN_COINS_MAX: int = 28
## Where coins fly to, in screen pixels. The HUD sets it.
var gold_screen_target: Vector2 = Vector2(600, 12)
## Where each hero's XP motes fly to, in screen pixels, by hero id: its frame. The HUD sets it;
## a hero with none has its motes fly to its chest.
var frame_screen_targets: Dictionary[int, Vector2] = {}
## The effects of quests and microskills, advanced with these.
var quest_effects: QuestEffects
## Abilities and statuses on screen, advanced with these.
var ability_effects: AbilityEffects
## Resource drops rising and flying to the purse, advanced with these.
var resource_effects: ResourceEffects
## The damage and heal numbers: made, joined and counted there.
var numbers := FightNumbers.new()
## Whose colours each hit, heal and burst takes.
var hit_colours: HitColours

var _world: World
var _simulation: Simulation
## The beats of the loop, advanced with these.
var _beats: LoopBeats
var _trails := BoltTrails.new()
var _rng := RandomNumberGenerator.new()
var _spark_texture: Texture2D

## Where the last monster fell (its feet), for the XP and gold that follow its DIED.
var _fallen_at: Vector2 = Vector2.ZERO
## The champion whose kill's gains are being drawn large ([ChampionEffects]), from its DIED to
## its own gold, which names it and comes after its XP; -1 outside that. A quest's or a cache's
## gold names a hero, so it is never drawn large.
var _large_id: int = -1


func _ready() -> void:
	process_priority = 2  # after the world has synced


func _process(delta: float) -> void:
	advance(delta)


## Call once, before the first advance.
func setup(world: World, simulation: Simulation) -> void:
	_world = world
	_simulation = simulation
	_rng.seed = 10
	hit_colours = HitColours.new(simulation)
	numbers.setup(self, world, _rng, _view_rect)
	_trails.setup(self, world)
	var sheet: PixelSheet = PixelSheet.load_sheet(SPARK_SHEET)
	_spark_texture = sheet.part(&"spark") if sheet != null else null
	FxCoin.prepare()
	if ability_effects == null:
		ability_effects = AbilityEffects.new()
		ability_effects.name = "AbilityEffects"
		add_child(ability_effects)
	ability_effects.hit_colours = hit_colours
	ability_effects.big_words = numbers.big_words
	ability_effects.setup(world, simulation)  # it hears each event first: see _hit
	_world.listeners.hear(
		_on_sim_event,
		[
			SimEvent.Kind.HIT,
			SimEvent.Kind.HEALED,
			SimEvent.Kind.DIED,
			SimEvent.Kind.XP_GAINED,
			SimEvent.Kind.GOLD_GAINED,
			SimEvent.Kind.DEPTH_CHANGED,
			SimEvent.Kind.AREA_CHANGED
		]
	)
	if _beats == null:
		_beats = LoopBeats.new()
	_beats.setup(self, world, simulation, _rng, _spark_texture)  # it hears each event next
	if quest_effects == null:
		quest_effects = QuestEffects.new()
		quest_effects.name = "QuestEffects"
		add_child(quest_effects)
	quest_effects.big_words = numbers.big_words
	quest_effects.setup(world, simulation)
	if resource_effects == null:
		resource_effects = ResourceEffects.new()
		add_child(resource_effects)
	resource_effects.setup(world, _screen_to_world)
	resource_effects.keep = ability_effects.keep_drop_in_band
	if world.class_drawers != null:
		world.class_drawers.listen()  # after the ability effects, which give a blow its colours


## Advances every effect, the world's whole [FxPool] last. Called every frame; tests call it.
func advance(delta: float) -> void:
	if _world == null or _world.fx == null:
		return
	ability_effects.advance(delta)
	resource_effects.advance(delta)
	_beats.light_revival()
	_trails.follow()
	_beats.advance(delta)
	_world.fx.advance(delta)


## How many numbers are on screen.
func live_numbers() -> int:
	return numbers.live()


## How many particles exist.
func live_particles() -> int:
	return _world.fx.count(&"combat") if _world != null and _world.fx != null else 0


## The words and numbers these effects show now, oldest first.
func texts() -> Array[FxText]:
	var found: Array[FxText] = []
	if _world != null and _world.fx != null:
		found.assign(_world.fx.nodes(&"combat_text"))
	return found


## The particles these effects show now, oldest first.
func particles() -> Array[FxParticle]:
	var found: Array[FxParticle] = []
	if _world != null and _world.fx != null:
		found.assign(_world.fx.nodes(&"combat"))
	return found


## The coins on their way now.
func coins() -> Array[FxCoin]:
	var found: Array[FxCoin] = []
	if _world != null and _world.fx != null:
		found.assign(_world.fx.nodes(&"coin"))
	return found


## The XP motes on their way now.
func motes() -> Array[FxMote]:
	var found: Array[FxMote] = []
	if _world != null and _world.fx != null:
		found.assign(_world.fx.nodes(&"mote"))
	return found


## The guardian in [param simulation]'s fight, or null when the fight has none (or there is no
## fight): a monster whose [member MonsterDef.guardian] is true.
static func battle_guardian(simulation: Simulation) -> Combatant:
	if simulation == null or simulation.expedition.battle == null:
		return null
	for monster: Combatant in simulation.expedition.battle.monsters:
		var def: MonsterDef = Content.monster(monster.def_id)
		if def != null and def.guardian:
			return monster
	return null


## True for the combatant id of a guardian seen in a fight.
func is_guardian(id: int) -> bool:
	return _world.guardians.has(id)


# --- Events --------------------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	var recent: bool = _world.may_animate(event)
	match event.kind:
		SimEvent.Kind.HIT:
			if recent:
				_hit(event)
		SimEvent.Kind.HEALED:
			if recent and event.amount >= 1:
				_healed(event)
		SimEvent.Kind.DIED:
			_died(event, recent)
		SimEvent.Kind.XP_GAINED:
			if recent:
				_xp(event)
		SimEvent.Kind.GOLD_GAINED:
			if recent:
				_gold(event)
			else:
				coin_collected.emit(event.amount)
		SimEvent.Kind.DEPTH_CHANGED, SimEvent.Kind.AREA_CHANGED:
			QuestPayout.drop_waves(_world.fx)


func _hit(event: SimEvent) -> void:
	var crit: bool = event.flag
	var on_monster: bool = event.target_id >= Expedition.FIRST_MONSTER_ID
	var color_name: StringName = (
		UiColours.WHITE if on_monster else hit_colours.name_of(event.target_id)
	)
	if crit:
		color_name = UiColours.GOLD
	color_name = ability_effects.number_color(event, color_name)  # a status's own
	numbers.show_number(event.target_id, event.amount, &"damage", color_name, crit)
	var target: CharacterSprite = _world.character(event.target_id)
	if target == null:
		return
	var feet: Vector2 = target.position
	var away: float = 1.0
	var attacker: CharacterSprite = _world.character(event.source_id)
	if attacker != null and not is_equal_approx(attacker.position.x, feet.x):
		away = signf(feet.x - attacker.position.x)
	var up: float = roundf(SpriteBounds.height_on(target, IMPACT_HEIGHT))
	var impact: Vector2 = target.loans.seen_at(feet + Vector2(-away * 3.0, -up))
	var count: int = (
		_rng.randi_range(CRIT_SPARKS_MIN, CRIT_SPARKS_MAX)
		if crit
		else _rng.randi_range(SPARKS_MIN, SPARKS_MAX)
	)
	var kit: HitColours.Kit = hit_colours.of(event.source_id)
	var colors: PackedColorArray = kit.crit if crit else kit.sparks
	var quiet: bool = not crit and live_particles() >= BUSY_PARTICLES
	for i: int in count:
		var spark: FxParticle = new_particle(&"spark")
		if spark == null:
			break
		spark.color = colors[i % colors.size()]
		spark.texture = _spark_texture if i % 2 == 0 else null
		spark.size = 3 if crit and i % 3 == 0 else 2
		var speed: float = _rng.randf_range(60.0, 150.0) * (1.4 if crit else 1.0)
		var angle: float = _rng.randf_range(-1.1, 0.35)
		spark.velocity = Vector2(cos(angle) * speed * away, sin(angle) * speed)
		spark.gravity = SPARK_GRAVITY
		spark.life = _rng.randf_range(0.22, 0.4) * (1.3 if crit else 1.0)
		spark.floor_y = feet.y
		spark.start(impact, quiet)
	flash_at(impact, kit.crit_flash if crit else kit.flash, 11 if crit else (3 if quiet else 5))
	if crit:
		_world.camera.shake(CRIT_SHAKE)
		_world.freeze(CRIT_FREEZE)


func _healed(event: SimEvent) -> void:
	var color_name: StringName = ability_effects.number_color(event, UiColours.BONE)
	numbers.show_number(event.target_id, event.amount, &"heal", color_name, false)
	var target: CharacterSprite = _world.character(event.target_id)
	if target == null:
		return
	var height: float = SpriteBounds.canvas_height(target)
	var lift: float = SpriteBounds.hover(target)
	var sparkles: PackedColorArray = hit_colours.of(event.source_id).sparkles
	var quiet: bool = live_particles() >= BUSY_PARTICLES
	for i: int in 6:
		var sparkle: FxParticle = new_particle(&"sparkle")
		if sparkle == null:
			break
		sparkle.color = sparkles[i % 2]
		sparkle.texture = _spark_texture if i % 3 == 0 else null
		sparkle.size = 1 + i % 2
		sparkle.velocity = Vector2(_rng.randf_range(-12.0, 12.0), _rng.randf_range(-40.0, -15.0))
		sparkle.life = _rng.randf_range(0.4, 0.7)
		var around := Vector2(
			_rng.randf_range(-9.0, 9.0), -_rng.randf_range(2.0, height * 0.8) - lift
		)
		sparkle.start(target.position + around.round(), quiet)


func _died(event: SimEvent, recent: bool) -> void:
	var dying: CharacterSprite = _world.character(event.source_id)
	if event.source_id < Expedition.FIRST_MONSTER_ID:
		if recent:
			_world.camera.shake(HERO_DEATH_SHAKE)
		return
	if dying == null:
		return
	_fallen_at = dying.position
	if not recent:
		return
	var fighter: Combatant = _world.cast.monsters.get(event.source_id, null)
	_large_id = event.source_id if fighter != null and fighter.champion else -1
	var body: HitColours.Body = hit_colours.body(fighter.def_id if fighter != null else &"", dying)
	if is_guardian(event.source_id):
		_guardian_death(dying, body)
	else:
		_burst(dying, body)


func _burst(dying: CharacterSprite, body: HitColours.Body) -> void:
	var feet: Vector2 = dying.position
	var middle: Vector2 = feet + Vector2(0, -roundf(body.height * 0.4 + SpriteBounds.hover(dying)))
	var colors: PackedColorArray = body.colours
	if colors.is_empty():
		colors = PackedColorArray([hit_colours.blank])
	# A Deepglow monster bursts in the area's light too, and a ring of it opens from its middle.
	var area: HitColours.Kit = hit_colours.area() if dying.look.is_deepglow() else null
	if area != null:
		open_ring(middle, area.colour, body.half_width)
	var count: int = _rng.randi_range(14, 18)
	count = clampi(count, BURST_MIN, BURST_MAX)
	for i: int in count:
		var bit: FxParticle = new_particle(&"burst")
		if bit == null:
			break
		bit.color = colors[_rng.randi_range(0, colors.size() - 1)]
		if area != null and i % AREA_EVERY == 0:
			bit.color = area.hot if i % (2 * AREA_EVERY) == 0 else area.colour
		bit.size = _rng.randi_range(2, 3)
		var angle: float = _rng.randf_range(PI * 1.05, PI * 1.95)
		var speed: float = _rng.randf_range(70.0, 170.0)
		bit.velocity = Vector2(cos(angle), sin(angle)) * speed
		bit.gravity = BURST_GRAVITY
		bit.floor_y = feet.y
		bit.bounce = 0.35
		bit.life = _rng.randf_range(0.55, 0.95)
		var spread := Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0))
		bit.start(middle + spread.round())
	var puff: FxParticle = new_particle(&"puff")
	if puff != null:
		puff.shape = FxParticle.Shape.PUFF
		puff.color = area.dim if area != null else hit_colours.smoke
		puff.size = PUFF_SIZE
		puff.life = PUFF_LIFE
		puff.velocity = Vector2(0, -12)
		puff.start(middle)


func _xp(event: SimEvent) -> void:
	if _world.character(event.target_id) == null:
		return
	var count: int = clampi(event.amount / XP_PER_MOTE, 1, MOTES_MAX)
	for i: int in count:
		var mote := FxMote.new()
		mote.name = "XpMote"
		mote.hero_id = event.target_id
		mote.scale = _gain_scale(_large_id >= 0)
		mote.velocity = Vector2(_rng.randf_range(-60.0, 60.0), _rng.randf_range(-130.0, -80.0))
		mote.age = -0.06 * i
		mote.start(
			_gain_origin(event, _fallen_at) + Vector2(_rng.randf_range(-4.0, 4.0), -10.0).round()
		)
		mote.target = _mote_target.bind(mote.hero_id)
		mote.arrived.connect(_mote_arrived)
		_world.fx.add(mote, &"mote")


func _gold(event: SimEvent) -> void:
	var source: CharacterSprite = _world.character(event.source_id)
	var feet: Vector2 = _gain_origin(event, source.position if source != null else _fallen_at)
	var guardian: bool = is_guardian(event.source_id)
	var count: int = guardian_coin_count(event.amount) if guardian else coin_count(event.amount)
	var kill: bool = event.source_id >= Expedition.FIRST_MONSTER_ID  # a cache's, a quest's: gold
	var flash: Color = hit_colours.area().hot if kill else Color.TRANSPARENT
	var large: bool = _large_id >= 0 and event.source_id == _large_id
	if large:
		_large_id = -1
	for i: int in count:
		var coin := FxCoin.new()
		coin.name = "Coin"
		coin.share = coin_share(event.amount, count, i)
		coin.scale = _gain_scale(large)
		coin.floor_y = feet.y - 4.0
		coin.velocity = Vector2(_rng.randf_range(-75.0, 75.0), _rng.randf_range(-170.0, -100.0))
		coin.rest_time = 0.35 + 0.05 * i
		if guardian:
			# A fountain: higher and wider, and they leave for the purse in a long stream.
			coin.velocity = Vector2(
				_rng.randf_range(-130.0, 130.0), _rng.randf_range(-260.0, -150.0)
			)
			coin.rest_time = 0.6 + 0.04 * i
		coin.age = _rng.randf_range(0.0, 0.3)
		coin.start(feet + Vector2(_rng.randf_range(-3.0, 3.0), -12.0).round())
		coin.flash = flash
		coin.target = _purse
		coin.arrived.connect(coin_collected.emit)
		_world.fx.add(coin, &"coin")


## How large coins or motes are drawn: a champion's kill's ([param large]) large.
static func _gain_scale(large: bool) -> Vector2:
	return Vector2.ONE * (ChampionEffects.GAINS_SCALE if large else 1.0)


## Where the coins or motes of [param event] start: the cache that paid them, else
## [param otherwise].
func _gain_origin(event: SimEvent, otherwise: Vector2) -> Vector2:
	var cache: Vector2 = SideProps.origin(_world, event)
	return cache if cache.is_finite() else otherwise


## How many coins a gain of [param amount] gold shows: one per GOLD_PER_COIN, 1 to COINS_MAX.
static func coin_count(amount: int) -> int:
	return clampi(amount / GOLD_PER_COIN, 1, COINS_MAX)


## How many coins a guardian's gain of [param amount] gold shows: one per GOLD_PER_COIN,
## GUARDIAN_COINS_MIN to GUARDIAN_COINS_MAX.
static func guardian_coin_count(amount: int) -> int:
	return clampi(amount / GOLD_PER_COIN, GUARDIAN_COINS_MIN, GUARDIAN_COINS_MAX)


## The share of coin [param index] of [param count] in a gain of [param amount]: equal shares,
## the remainder spread one each over the first coins, so the shares add up to the amount.
static func coin_share(amount: int, count: int, index: int) -> int:
	return amount / count + (1 if index < amount % count else 0)


# --- Guardians -----------------------------------------------------------------


## The biggest moment in the game: a hard shake, a hit-stop, then the guardian bursting in three
## waves of its own colours, each opening with a flash.
func _guardian_death(dying: CharacterSprite, body: HitColours.Body) -> void:
	_world.camera.shake(GUARDIAN_DEATH_SHAKE)
	_world.freeze(GUARDIAN_FREEZE)
	var feet: Vector2 = dying.position
	var height: float = body.height
	var middle: Vector2 = feet + Vector2(0, -roundf(height * 0.45 + SpriteBounds.hover(dying)))
	# Its colours as often as its sheet uses them, so the burst reads as the guardian's body.
	var colors: PackedColorArray = body.weighted
	if colors.is_empty():
		colors = PackedColorArray([hit_colours.blank])
	var area: HitColours.Kit = hit_colours.area() if dying.look.is_deepglow() else null
	for i: int in GUARDIAN_WAVE_TIMES.size():
		var wave := FxGuardianWave.new()
		wave.count = GUARDIAN_WAVE_SIZES[i]
		wave.index = i
		wave.middle = middle
		wave.feet_y = feet.y
		wave.reach = Vector2(maxf(height * 0.4, 6.0), maxf(height * 0.35, 6.0))
		wave.colors = colors
		wave.area = area
		wave.width = body.half_width
		if i == 0:
			_burst_wave(wave)
			continue
		var later := QuestPayout.Wave.new()
		later.due = GUARDIAN_WAVE_TIMES[i]
		later.throw = _burst_wave.bind(wave)
		_world.fx.add(later, QuestPayout.WAVES)


func _burst_wave(wave: FxGuardianWave) -> void:
	wave.burst(self, _rng, _spark_texture)


# --- Making effects ------------------------------------------------------------


## A new text of [param kind], not yet shown: [method show_text] puts it on the layer once it is
## placed.
func new_text(kind: StringName) -> FxText:
	var made := FxText.new()
	made.name = "Text"
	made.kind = kind
	made.follow = _keep_text
	return made


## Puts [param text] on the effects layer.
func show_text(text: FxText) -> void:
	_world.fx.add(text, &"combat_text")


## After each advance: a banner stays in the middle of the screen, a text over a fighter stays over
## it, and every text but a banner keeps off the health bars.
func _keep_text(text: FxText) -> bool:
	if text.on_screen:
		text.jolt = _world.camera.offset if _world.camera != null else Vector2.ZERO
		text.set_anchor(screen_middle(text.screen_offset) - text.jolt)
		return true
	if text.follow_id >= 0 and _world.character(text.follow_id) != null:
		text.set_anchor(_world.feet_position(text.follow_id) + text.screen_offset)
	if text.band.has_area():
		text.band = WordBand.of(_world.camera, true)
	text.position += WordBand.shift(text.rect(), WordBand.of(_world.camera))
	return true


## A new particle on the effects layer, or null at the cap, raised by [param allowance] (only a
## guardian's death passes one).
func new_particle(kind: StringName, allowance: int = 0) -> FxParticle:
	var made := FxParticle.new()
	made.name = "Particle"
	made.kind = kind
	return made if _world.fx.add(made, &"combat", allowance) else null


## A round ring of [param colour] opening from [param at] out to [param reach] pixels in
## [constant RING_LIFE]: a Deepglow monster's burst, a wave of a guardian's, or its flare as its
## fury rises.
func open_ring(at: Vector2, colour: Color, reach: float) -> void:
	var ring := FxRing.new()
	ring.name = "Ring"
	ring.color = colour
	ring.reach = maxf(reach, FxRing.START)
	ring.life = RING_LIFE
	ring.flat = 1.0
	ring.position = at.round()
	_world.fx.add(ring, RING_BUDGET)


## A bright square that shrinks away in a moment, where something struck or arrived.
func flash_at(at: Vector2, color: Color, size: int) -> void:
	var flash: FxParticle = new_particle(&"flash")
	if flash == null:
		return
	flash.shape = FxParticle.Shape.PUFF
	flash.color = color
	flash.size = size
	flash.life = 0.12
	flash.start(at)


# --- Reading the world ---------------------------------------------------------


## The world pixel [param offset] screen pixels from the middle of the screen, where a banner
## stays.
func screen_middle(offset: Vector2) -> Vector2:
	return _screen_to_world(_view_size() * 0.5 + offset)


## Where hero [param hero_id]'s XP motes fly to: its frame on the screen when the HUD has said where
## that is, else a point on its chest; not finite once the hero has no sprite.
func _mote_target(hero_id: int) -> Vector2:
	if _world.character(hero_id) == null:
		return Vector2.INF
	if frame_screen_targets.has(hero_id):
		return _screen_to_world(frame_screen_targets[hero_id])
	return _world.feet_position(hero_id) + Vector2(0, -14)


func _mote_arrived(at: Vector2) -> void:
	flash_at(at, UiColours.colour(UiColours.BONE), 5)


## Where coins fly to now, in world pixels.
func _purse() -> Vector2:
	return _screen_to_world(gold_screen_target)


## The distinct opaque colours of a sheet ([method HitColours.sheet_colors]).
static func sheet_colors(sheet: Texture2D) -> PackedColorArray:
	return HitColours.sheet_colors(sheet)


func _view_size() -> Vector2:
	var camera: WorldCamera = _world.camera
	if camera != null and camera.is_inside_tree():
		return camera.get_viewport_rect().size
	return WorldCamera.FALLBACK_VIEW


## The part of the world on screen now.
func _view_rect() -> Rect2:
	var top_left: Vector2 = _screen_to_world(Vector2.ZERO)
	return Rect2(top_left, _screen_to_world(_view_size()) - top_left)


## The world pixel under the screen pixel [param screen], through the world's camera.
func _screen_to_world(screen: Vector2) -> Vector2:
	var camera: WorldCamera = _world.camera
	if camera == null:
		return screen
	return camera.position + camera.offset + (screen - _view_size() * 0.5) / camera.zoom
