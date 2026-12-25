class_name QuestPayout
extends RefCounted
## What a done quest throws, by its size: its prop bursting in its own colours, and its own payoff
## (coins out of an opened chest to who opened it, a stone's runes flaring and sending motes to each
## living hero, dust from under a forced door, a snip where the wire was, light rising from a mended
## wanderer). A plain quest throws it once. A fine one throws twice the pieces, wider; a grand one
## four times, wider still, half of them at once and the rest in two waves after ([Wave], a node
## of the pool like the pieces, so what is still to come is dropped by taking its budget's nodes:
## [method drop_waves]).
##
## [QuestEffects] makes it and tells it of each quest done. The pieces are all under the pool's
## [code]quest[/code] budget. Beside them are the pieces a grand quest's room answers with, which
## [QuestReveal] puts on the prop: its light flaring ([Flare]) and its ring of motes flying apart
## ([RingBurst]).

## The budgets of a throw's pieces, and of the waves still to come, a guardian's with them.
const PIECES: StringName = &"quest"
const WAVES: StringName = &"quest_wave"
## How many times a plain quest's pieces each size throws at once, and how much further.
const AT_ONCE: Array[int] = [1, 2, 2]
const WIDER: Array[float] = [1.0, 1.35, 1.6]
## Seconds from a grand quest's end to each later wave, as many pieces as a plain quest's.
const LATER: Array[float] = [0.45, 0.9]
## The burst of the prop, and the puff in the middle of it.
const BURST_MIN: int = 12
const BURST_MAX: int = 16
const GRAVITY: float = 360.0
## The coins out of an opened chest: how many, how high over the floor they leave, and the seconds
## each lies longer than the one before.
const COINS_MIN: int = 5
const COINS_MAX: int = 8
const COIN_RAISE: float = 8.0
const COIN_REST: float = 0.45
const COIN_NEXT: float = 0.06
## The flare of a stone's runes: how high, how large, how long, and its sparks.
const RUNE_RAISE: float = 14.0
const FLARE_SIZE: int = 14
const FLARE_LIFE: float = 0.35
const FLARE_SPARKS: int = 8
## The snip where a wire was cut: how high over the floor, and its sparks.
const SNIP_RAISE: float = 3.0
const SNIP_SPARKS: int = 5
## The dust at a door's foot: how many puffs, and how far from its middle.
const DUST_PUFFS: int = 3
const DUST_SPREAD: float = 6.0
## The motes a wanderer's thanks throw, as many as its heal light holds, which is a plain one's.
const THANKS_MOTES: int = QuestStory.LIGHT_MOTES

var _world: World
var _simulation: Simulation
var _rng: RandomNumberGenerator


## One quest done: what its throws are made from, worked out once.
class Payment:
	extends RefCounted
	var quest: StringName
	var size: QuestDef.Size = QuestDef.Size.PLAIN
	## The hero who led the work.
	var opener: int = -1
	## The prop's foot, in world pixels, and how tall it is.
	var feet: Vector2 = Vector2.ZERO
	var height: float = 0.0
	## The prop's colours, and the area's light.
	var colours: PackedColorArray = []
	var light: DeepglowTone


## A wave still to come, of a grand quest's payout or a guardian's burst ([CombatEffects]): nothing
## to see, gone as it throws. A stall or a change of place drops it.
class Wave:
	extends FxNode
	var due: float = 0.0
	var throw: Callable

	func _init() -> void:
		name = "QuestWave"

	func advance(delta: float) -> bool:
		due -= delta
		if due > 0.0:
			return true
		throw.call()
		return false


## The light on a grand quest's prop as it is done: out to twice its width and back over
## [constant SETTLE] seconds, then away as any found quest's light goes.
class Flare:
	extends FxQuest.Light
	const PEAK: float = 0.14
	const SETTLE: float = 0.8
	const TIMES: float = 2.0
	const OPEN_ROWS: float = 4.0 * World.TILE

	func across() -> float:
		if age < PEAK:
			var up: float = 1.0 - age / PEAK
			return roundf(full * lerpf(TIMES, 1.0, up * up))
		if age < SETTLE:
			return roundf(
				full * lerpf(TIMES, 1.0, smoothstep(0.0, 1.0, (age - PEAK) / (SETTLE - PEAK)))
			)
		return roundf(full * clampf(1.0 - (age - SETTLE) / FADE, 0.0, 1.0))

	## True from the start: it goes by itself, and at once in a catch-up.
	func is_fading() -> bool:
		return true

	func advance(delta: float) -> bool:
		age += delta
		if across() != _drawn:
			queue_redraw()
		return age < SETTLE + FADE

	## No higher than a room is sure to be open, so it never lights the earth over a low one.
	func _row(row: int, half: float, tint: Color) -> void:
		if row < OPEN_ROWS:
			super(row, half, tint)


## The ring of motes round a grand quest's prop flying apart from where each was, each with a short
## tail, until it goes out.
class RingBurst:
	extends FxMove
	const LIFE: float = 0.6
	## How far a mote has gone at the end, as a share of the ring's own size.
	const REACH: float = 3.4
	## How far behind its head a tail's pixels are, as a share of the way.
	const TAIL: Array[float] = [0.05, 0.1]

	var colour: Color = Color.WHITE
	var hot: Color = Color.WHITE
	## How far round the ring had gone, in radians.
	var turned: float = 0.0

	func _init() -> void:
		name = "QuestRingBurst"

	func advance(delta: float) -> bool:
		age += delta
		queue_redraw()
		return age < LIFE

	func _draw() -> void:
		_begin_draw()
		var left: float = 1.0 - clampf(age / LIFE, 0.0, 1.0)
		var gone: float = 1.0 - left * left
		for i: int in FxQuest.Dressing.MOTES:
			var way := Vector2.from_angle(turned + TAU * i / FxQuest.Dressing.MOTES)
			for behind: float in TAIL:
				_block(_at(way, maxf(gone - behind, 0.0)), Vector2.ONE, colour)
			_block(_at(way, gone), Vector2.ONE * (2.0 if left > 0.35 else 1.0), hot)

	## Where a mote that set off [param way] is once it has gone [param share] of its way: over the
	## floor, which one flying down runs along.
	static func _at(way: Vector2, share: float) -> Vector2:
		var out: Vector2 = way * FxQuest.Dressing.RING * lerpf(1.0, REACH, share)
		return Vector2(out.x, minf(out.y - FxQuest.Dressing.RING_RAISE, -2.0))


func _init(world: World, simulation: Simulation, rng: RandomNumberGenerator) -> void:
	_world = world
	_simulation = simulation
	_rng = rng


## [param paid] is done: throws what its size does now, and has the rest come after.
func pay(paid: Payment) -> void:
	_throw(paid, AT_ONCE[paid.size], true)
	if paid.size != QuestDef.Size.GRAND:
		return
	for seconds: float in LATER:
		var wave := Wave.new()
		wave.due = seconds
		wave.throw = _throw.bind(paid, 1, false)
		_world.fx.add(wave, WAVES)


## Takes every wave still to come off [param fx].
static func drop_waves(fx: FxPool) -> void:
	for wave: Node2D in fx.nodes(WAVES):
		fx.remove(wave)


## What a quest of [param def] paid, in words: [param amount] gold, or XP to each hero.
static func words(def: QuestDef, amount: int) -> String:
	var unit: String = "XP each" if def.reward == QuestDef.Reward.XP else "gold"
	return "+%s %s" % [UiFormat.group_thousands(amount), unit]


## A particle of [param kind] under the quest budget, or null when it is spent.
func particle(kind: StringName) -> FxParticle:
	var made := FxParticle.new()
	made.name = "QuestParticle"
	made.kind = kind
	return made if _world.fx.add(made, PIECES) else null


## [param count] puffs of dust in [param light] at a door's [param foot], thrown [param wide] times
## as far as a shove throws them.
func dust(foot: Vector2, light: DeepglowTone, count: int = DUST_PUFFS, wide: float = 1.0) -> void:
	for i: int in count:
		var puff: FxParticle = particle(&"door_dust")
		if puff == null:
			return
		puff.shape = FxParticle.Shape.PUFF
		puff.color = light.dim if i % 2 == 0 else light.colour
		puff.size = _rng.randi_range(3, 5)
		puff.life = _rng.randf_range(0.35, 0.55)
		puff.velocity = Vector2(_rng.randf_range(-14.0, 14.0) * wide, -_rng.randf_range(4.0, 10.0))
		var side: float = _rng.randf_range(-DUST_SPREAD, DUST_SPREAD) * wide
		puff.start((foot + Vector2(side, -1.0)).round())


## Throws [param times] a plain quest's pieces for [param paid]; [param first] as it is done.
func _throw(paid: Payment, times: int, first: bool) -> void:
	_burst(paid, times)
	match paid.quest:
		&"locked_chest":
			_spill_coins(paid, times)
		&"rune_stone":
			_flare(paid, times)
		&"tripwire":
			_snip(paid, times)
		&"stuck_door":
			# A plain door's dust is its shoves'.
			if paid.size != QuestDef.Size.PLAIN:
				dust(paid.feet, paid.light, DUST_PUFFS * times, WIDER[paid.size])
		&"hurt_wanderer":
			# The first of its motes are its heal light's.
			_thank(paid, times - 1 if first else times)


## The prop's colours flying out from its middle, with a puff.
func _burst(paid: Payment, times: int) -> void:
	if paid.colours.is_empty():
		return
	var middle: Vector2 = paid.feet + Vector2(0, -roundf(paid.height * 0.5))
	var wide: float = WIDER[paid.size]
	for i: int in _rng.randi_range(BURST_MIN, BURST_MAX) * times:
		var bit: FxParticle = particle(&"quest_burst")
		if bit == null:
			break
		bit.color = paid.colours[_rng.randi_range(0, paid.colours.size() - 1)]
		bit.size = _rng.randi_range(2, 3)
		var angle: float = _rng.randf_range(PI * 1.1, PI * 1.9)
		bit.velocity = Vector2(cos(angle), sin(angle)) * _rng.randf_range(60.0, 150.0) * wide
		bit.gravity = GRAVITY
		bit.floor_y = paid.feet.y
		bit.bounce = 0.35
		bit.life = _rng.randf_range(0.5, 0.9)
		bit.start(
			middle + Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0)).round()
		)
	var puff: FxParticle = particle(&"quest_puff")
	if puff == null:
		return
	puff.shape = FxParticle.Shape.PUFF
	puff.color = paid.light.dim
	puff.size = CombatEffects.PUFF_SIZE
	puff.life = CombatEffects.PUFF_LIFE
	puff.velocity = Vector2(0, -12)
	puff.start(middle)


## Coins spill out of the open chest, bounce, and fly to who opened it.
func _spill_coins(paid: Payment, times: int) -> void:
	var wide: float = WIDER[paid.size]
	for i: int in _rng.randi_range(COINS_MIN, COINS_MAX) * times:
		var coin := FxCoin.new()
		coin.name = "ChestCoin"
		coin.share = 0
		coin.floor_y = paid.feet.y - 1.0
		coin.velocity = Vector2(
			_rng.randf_range(-70.0, 70.0) * wide, _rng.randf_range(-170.0, -110.0) * sqrt(wide)
		)
		coin.rest_time = COIN_REST + COIN_NEXT * i / times
		coin.age = _rng.randf_range(0.0, 0.3)
		coin.start(paid.feet + Vector2(_rng.randf_range(-3.0, 3.0), -COIN_RAISE).round())
		coin.target = _hero_chest.bind(paid.opener, paid.feet)
		_world.fx.add(coin, PIECES)


## The stone's runes flare, and motes of XP drift from it to each living hero.
func _flare(paid: Payment, times: int) -> void:
	var runes: Vector2 = paid.feet + Vector2(0, -RUNE_RAISE)
	var wide: float = WIDER[paid.size]
	var flare: FxParticle = particle(&"rune_flare")
	if flare != null:
		flare.shape = FxParticle.Shape.PUFF
		flare.color = paid.light.colour
		flare.size = FLARE_SIZE
		flare.life = FLARE_LIFE
		flare.start(runes)
	for i: int in FLARE_SPARKS * times:
		var spark: FxParticle = particle(&"rune_flare")
		if spark == null:
			break
		spark.color = paid.light.hot if i % 2 == 0 else paid.light.colour
		spark.size = 1 + i % 2
		var angle: float = TAU * (i + _rng.randf()) / (FLARE_SPARKS * times)
		spark.velocity = Vector2.from_angle(angle) * _rng.randf_range(30.0, 60.0) * wide
		spark.life = _rng.randf_range(0.3, 0.5)
		spark.start(runes.round())
	for hero: Hero in _simulation.party.heroes:
		if not hero.is_alive() or _world.character(hero.id) == null:
			continue
		for i: int in times:
			var mote := FxMote.new()
			mote.name = "StoneMote"
			mote.hero_id = hero.id
			mote.velocity = Vector2(
				_rng.randf_range(-30.0, 30.0) * wide, _rng.randf_range(-70.0, -40.0) * wide
			)
			mote.start(runes + Vector2(_rng.randf_range(-3.0, 3.0), 0.0).round())
			mote.target = _hero_chest.bind(hero.id, Vector2.INF)
			_world.fx.add(mote, PIECES)


## A small bright snip where the wire was cut.
func _snip(paid: Payment, times: int) -> void:
	var at: Vector2 = paid.feet + Vector2(0, -SNIP_RAISE)
	var flash: FxParticle = particle(&"snip")
	if flash != null:
		flash.shape = FxParticle.Shape.PUFF
		flash.color = paid.light.hot
		flash.size = 5
		flash.life = 0.15
		flash.start(at)
	for i: int in SNIP_SPARKS * times:
		var spark: FxParticle = particle(&"snip")
		if spark == null:
			break
		spark.color = paid.light.hot if i % SNIP_SPARKS == 0 else paid.light.colour
		spark.size = 1
		var angle: float = _rng.randf_range(PI * 1.05, PI * 1.95)
		spark.velocity = Vector2(cos(angle), sin(angle)) * _rng.randf_range(40.0, 80.0)
		spark.velocity *= WIDER[paid.size]
		spark.gravity = GRAVITY
		spark.floor_y = paid.feet.y
		spark.life = _rng.randf_range(0.2, 0.35)
		spark.start(at.round())


## Motes in the mender's colours rise from the wanderer on its feet.
func _thank(paid: Payment, times: int) -> void:
	var mender: Hero = _simulation.party.hero(paid.opener)
	if times < 1 or mender == null:
		return
	var tone: DeepglowTone = _world.looks.tone_of(mender.class_id)
	var wide: float = WIDER[paid.size]
	for i: int in THANKS_MOTES * times:
		var mote: FxParticle = particle(&"thanks_mote")
		if mote == null:
			return
		mote.color = tone.hot if i % 2 == 0 else tone.colour
		mote.size = 1 + i % 2
		mote.velocity = Vector2(
			_rng.randf_range(-16.0, 16.0) * wide, -_rng.randf_range(30.0, 55.0) * wide
		)
		mote.life = _rng.randf_range(0.5, 0.8)
		var off := Vector2(_rng.randf_range(-6.0, 6.0), -_rng.randf_range(2.0, 14.0))
		mote.start((paid.feet + off).round())


## Where a coin or mote for hero [param hero_id] flies to now: its chest; [param otherwise] once
## it is gone.
func _hero_chest(hero_id: int, otherwise: Vector2) -> Vector2:
	if _world.character(hero_id) == null:
		return otherwise
	return _world.feet_position(hero_id) + Vector2(0, -QuestEffects.CHEST_HEIGHT)
