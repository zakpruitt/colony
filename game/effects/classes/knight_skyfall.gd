class_name KnightSkyfall
extends AbilityLook
## Skyfall's look, drawn by the [KnightDrawer], which hands it Skyfall's events and acts.
##
## Through the wind-up embers rise from the floor round the Knight. At the use, where it lands (at
## its target): a wave runs along the floor both ways out to the radius the Knight holds;
## [constant COLUMNS] columns of flame stand up along the floor across that radius, the nearest
## [constant COLUMN_TALL] tall and each further one [constant COLUMN_SHORTER] shorter, each
## starting [constant COLUMN_LAG] after the one inside it, hot in their lower middle and wavering;
## a crown of flame ([constant CROWN]) splashes up from the landing itself, cut out of the light by
## a black rim as it starts; black shards and sparks are thrown up; and the floor is left cracked,
## a jagged dim line with a few hot specks across the radius, for [constant CRACK_LIFE].
##
## Flame Columns: at each landing of its patch the columns stand up again across the patch's
## radius, and the crack stays at least as long as the patch, its specks hot until its last
## landing. Shockwave: a second wave, two pixels tall, runs out to its radius as it lands.

const ID: StringName = &"skyfall"
## Embers rising round the Knight each game second of its wind-up, how far to either side, and
## the pixels above the floor they start within.
const WIND_EMBERS: float = 30.0
const WIND_SPREAD: float = 11.0
const WIND_LOW: float = 5.0
## Game seconds a wave takes to run out.
const WAVE_LIFE: float = 0.4
## The columns: how many, where the first stands (in steps from the landing, toward the Knight's
## facing; a step is a third of the radius), the tallest's height and how much shorter each
## further one is, the game seconds each waits after the one inside it, and each one's life.
const COLUMNS: int = 6
const COLUMN_FIRST: int = -2
const COLUMN_STEPS: float = 3.0
const COLUMN_TALL: float = 26.0
const COLUMN_SHORTER: float = 4.0
const COLUMN_LAG: float = 0.07
const COLUMN_LIFE: float = 0.4
## A column's share of its height that is three pixels wide, and that is hot down its middle.
const COLUMN_WIDE: float = 0.45
const COLUMN_HOT: float = 0.6
## The crown: how far each tongue's tip curls (toward the Knight's facing) and its height, and how
## far apart they stand and how wide they are; its seconds; the share of them it is rimmed in
## black, and the share after which it leaves the floor.
const CROWN: Array[Vector2] = [
	Vector2(-13, 15), Vector2(-7, 24), Vector2(2, 38), Vector2(8, 26), Vector2(14, 17)
]
const CROWN_APART: float = 6.0
const CROWN_WIDE: float = 2.6
const CROWN_LIFE: float = 0.34
const CROWN_RIMMED: float = 0.35
const CROWN_LEAVES: float = 0.3
## Black shards thrown up at the landing, and the longest one flies.
const SHARDS: int = 8
const SHARD_LIFE: float = 0.7
const SHARD_GRAVITY: float = 320.0
## Sparks thrown up at the landing.
const LANDING_SPARKS: int = 18
## Game seconds the floor stays cracked; the share of its pixels that are specks; the game
## seconds a plain crack's specks stay hot; the share of its life when it starts blinking out.
const CRACK_LIFE: float = 3.0
const CRACK_SPECKS: float = 0.12
const CRACK_HOT: float = 1.0
const CRACK_GOING: float = 0.6

var _drawer: KnightDrawer
var _shard_colour: Color
var _spark_colours: Array[Color] = []


func _init(drawer: KnightDrawer) -> void:
	_drawer = drawer
	_shard_colour = Deepglow.colour(&"fill")


## Skyfall's wind-up has begun.
func started(event: SimEvent, ability: AbilityDef) -> void:
	_drawer.begin(&"rise", event, maxf(ability.windup, 0.1))


## Skyfall is used, as [param ability] (its user's, augments and all): one act for the landing
## (its wave, columns, shards and Shockwave's wave) and one for the crack.
func used(event: SimEvent, ability: AbilityDef) -> void:
	_end_rise(event.source_id)
	if ability.effects.is_empty() or _drawer._world.character(event.source_id) == null:
		return
	var radius: float = maxf(ability.effects[0].radius, 0.5) * World.TILE
	var landing: KnightDrawer.Look = _drawer.begin_look(&"landing", event, SHARD_LIFE)
	_stand_columns(landing, landing.at, radius)
	landing.life = maxf(landing.life, SHARD_LIFE)
	_throw_sparks(landing.at, landing.facing)
	var crack: KnightDrawer.Look = _drawer.begin_look(&"crack", event, CRACK_LIFE)
	crack.at = landing.at
	crack.reach = radius
	var ticks: int = Combatant.seconds_to_ticks(CRACK_LIFE)
	for effect: AbilityEffect in ability.effects:
		if effect.lands == AbilityEffect.Lands.GROUND and effect.comes_later():
			var wait: int = Combatant.seconds_to_ticks(effect.delay) if effect.delay > 0.0 else 0
			var last: int = (
				wait + (maxi(effect.repeats, 1) - 1) * Combatant.seconds_to_ticks(effect.every)
			)
			crack.hot_until = event.tick + last
			ticks = maxi(ticks, last)
		elif effect.does == AbilityEffect.Does.PUSH:
			landing.shock = maxf(effect.radius, 0.5) * World.TILE
	crack.end_tick = event.tick + ticks
	crack.life = ticks / float(Simulation.TICKS_PER_SECOND)
	_shape_crack(crack)


## A later landing of Skyfall that reached someone: [param effect] as it lands.
func landed(event: SimEvent, effect: AbilityEffect, _augment: StringName) -> void:
	if effect.lands != AbilityEffect.Lands.GROUND:
		return
	var columns: ClassDrawer.Act = _drawer.begin(&"columns", event, 0.0)
	_stand_columns(columns, columns.at, maxf(event.radius, 0.5) * World.TILE)


## The embers a wind-up sheds as it ages by [param delta].
func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look != &"rise":
		return
	var rng: RandomNumberGenerator = _drawer._rng
	if rng.randf() >= delta * WIND_EMBERS:
		return
	var at := Vector2(
		act.from.x + rng.randf_range(-WIND_SPREAD, WIND_SPREAD),
		_drawer._floor() - 1.0 - rng.randf() * WIND_LOW
	)
	var rise := Vector2(0.0, -rng.randf_range(40.0, 90.0))
	_drawer.spark(at, rise, _drawer._ember(), 0.4)


## Anchor the weight and ignition to those who actually received them.
func status(event: SimEvent) -> void:
	var landing: KnightDrawer.Look = _drawer.find(&"landing", event.source_id) as KnightDrawer.Look
	if landing == null:
		return
	match event.status:
		AbilityEffect.Status.BURNING:
			landing.burning.append(event.target_id)
		AbilityEffect.Status.SLOWED:
			landing.hindered.append(event.target_id)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"landing":
			var landing: KnightDrawer.Look = act as KnightDrawer.Look
			_draw_columns(act)
			if act.age < WAVE_LIFE:
				_drawer.draw_wave(act.at, act.reach, act.age / WAVE_LIFE, &"wave")
				if landing.shock > 0.0:
					_drawer.draw_wave(act.at, landing.shock, act.age / WAVE_LIFE, &"wave_tall")
			_draw_crown(act)
			_draw_shards(act)
			_drawer.draw_contacts(landing)
		&"columns":
			_draw_columns(act)
			_draw_spires(act)
		&"crack":
			_draw_crack(act as KnightDrawer.Look)


## The game seconds column [param index] (0 the first) waits after the landing, and its height.
static func column_start(index: int) -> float:
	return absi(COLUMN_FIRST + index) * COLUMN_LAG


static func column_height(index: int) -> float:
	return COLUMN_TALL - absi(COLUMN_FIRST + index) * COLUMN_SHORTER


## Where column [param index] of [param act] stands on the floor.
static func column_x(act: ClassDrawer.Act, index: int) -> float:
	return act.at.x + (COLUMN_FIRST + index) * act.reach / COLUMN_STEPS * act.facing


func _stand_columns(act: ClassDrawer.Act, at: Vector2, radius: float) -> void:
	act.at = Vector2(roundf(at.x), _drawer._floor())
	act.reach = radius
	var latest: float = 0.0
	for index: int in COLUMNS:
		latest = maxf(latest, column_start(index))
	act.life = latest + COLUMN_LIFE


func _end_rise(id: int) -> void:
	for act: ClassDrawer.Act in _drawer._acts:
		if act.look == &"rise" and act.source == id:
			act.life = 0.0


func _throw_sparks(at: Vector2, facing: float) -> void:
	if _spark_colours.is_empty():
		var worn: DeepglowTone = _drawer.tone()
		_spark_colours.assign([Color.WHITE, worn.hot, worn.colour, worn.colour])
	var rng: RandomNumberGenerator = _drawer._rng
	var from := Vector2(at.x + 6.0 * facing, at.y - 2.0)
	for i: int in LANDING_SPARKS:
		var angle: float = -PI * rng.randf_range(0.08, 0.92)
		var speed: float = rng.randf_range(60.0, 210.0)
		var velocity := Vector2(cos(angle) * speed + facing * 40.0, sin(angle) * speed)
		var colour: Color = _spark_colours[i % _spark_colours.size()]
		_drawer.spark(
			from, velocity, colour, rng.randf_range(0.4, 1.2), CombatEffects.SPARK_GRAVITY, 0.45
		)


## Each column rises fast, sinks back and wavers, three pixels wide in its lower part.
func _draw_columns(act: ClassDrawer.Act) -> void:
	var worn: DeepglowTone = _drawer.tone()
	var base: int = roundi(act.at.y) - 1
	for index: int in COLUMNS:
		var share: float = (act.age - column_start(index)) / COLUMN_LIFE
		if share <= 0.0 or share >= 1.0:
			continue
		var height: float = (
			column_height(index) * sin(minf(1.0, share * 1.6) * PI * 0.5) * (1.0 - share * share)
		)
		var x: int = roundi(column_x(act, index))
		if index == -COLUMN_FIRST:
			var tip := Vector2(x, base - height + 1)
			_drawer.px_line(tip, Vector2(x, base), worn.colour)
			if height > 10:
				var cross := tip + Vector2(0, 5)
				_drawer.px_line(cross - Vector2(3, 0), cross + Vector2(3, 0), worn.hot)
		for y: int in ceili(height):
			var wide: int = 1 if y < height * COLUMN_WIDE else 0
			var waver: int = roundi(sin(y * 0.7 + act.age * 30.0 + index) * (y / 12.0))
			for side: int in range(-wide, wide + 1):
				var hot: bool = side == 0 and y < height * COLUMN_HOT
				var edge: Color = worn.colour if side == 0 or y % 4 == 0 else worn.dim
				_drawer.px(Vector2(x + side + waver, base - y), worn.hot if hot else edge)


## The crown at the landing: tongues of flame at their height at once, that curl outward, taper to
## their tips and tear off the floor from below; white, then hot, down the middle.
func _draw_crown(act: ClassDrawer.Act) -> void:
	var share: float = act.age / CROWN_LIFE
	if share >= 1.0:
		return
	var worn: DeepglowTone = tone()
	if share < CROWN_RIMMED:
		_draw_tongues(act, 4.5, _drawer.dark)
	_draw_tongues(act, CROWN_WIDE, worn.colour if share < 0.7 else worn.dim)
	_draw_tongues(act, 1.0, Color.WHITE if share < 0.2 else worn.hot)


func _draw_tongues(act: ClassDrawer.Act, wide: float, colour: Color) -> void:
	for row: Rect2i in tongues(act, wide):
		_drawer.px_rect(row, colour)


## The rows of the crown's tongues at [param act]'s age, [param wide] pixels either side at the
## root; none once it has gone.
static func tongues(act: ClassDrawer.Act, wide: float = CROWN_WIDE) -> Array[Rect2i]:
	var rows: Array[Rect2i] = []
	var share: float = act.age / CROWN_LIFE
	if share >= 1.0:
		return rows
	var out: float = 0.85 + 0.15 * DrawerMath.ease_out(minf(share * 2.0, 1.0))
	var left: float = clampf((share - CROWN_LEAVES) / (1.0 - CROWN_LEAVES), 0.0, 1.0)
	for i: int in CROWN.size():
		var tall: float = CROWN[i].y * out
		var foot: float = act.at.x + (i - CROWN.size() / 2) * CROWN_APART * act.facing
		for row: int in range(roundi(tall * left), roundi(tall)):
			var up: float = row / tall
			var half: int = roundi(wide * (1.0 - up) * (0.6 + 0.4 * sin(up * PI + 0.5)))
			var x: int = roundi(foot + CROWN[i].x * act.facing * up * up)
			rows.append(Rect2i(x - half, roundi(act.at.y) - 2 - row, half * 2 + 1, 1))
	return rows


## Each shard flies from a steady start by its act's salt, falls to the floor and blinks out: two
## pixels square for the first half of its flight, then one.
func _draw_shards(act: ClassDrawer.Act) -> void:
	var floor_y: float = act.at.y - 1.0
	for index: int in SHARDS:
		var life: float = 0.4 + 0.3 * KnightDrawer._blink(act.salt, index, 3)
		var t: float = act.age
		if t >= life or (t > life * 0.75 and int(t * 20.0) % 2 == 1):
			continue
		var x0: float = act.at.x + (KnightDrawer._blink(act.salt, index, 0) - 0.5) * 20.0
		var vx: float = (KnightDrawer._blink(act.salt, index, 1) - 0.5) * 110.0
		var vy: float = -30.0 - KnightDrawer._blink(act.salt, index, 2) * 60.0
		var y: float = minf(floor_y + vy * t + 0.5 * SHARD_GRAVITY * t * t, floor_y)
		var size: int = 2 if t < life * 0.5 else 1
		_drawer.px_rect(
			Rect2i(roundi(x0 + vx * t), roundi(y) - size + 1, size, size), _shard_colour
		)


## Works out the crack's pixels once: a jagged line on the floor across its reach, now on the
## floor's top row and now on the one under, a few of its pixels specks.
func _shape_crack(crack: KnightDrawer.Look) -> void:
	var y: int = roundi(crack.at.y)
	for x: int in range(roundi(crack.at.x - crack.reach), roundi(crack.at.x + crack.reach) + 1):
		var row: int = y - 1 if KnightDrawer._blink(crack.salt, floori(x / 3.0), 8) < 0.5 else y
		crack.pixels.append(Vector2(x, row))
		crack.blinks.append(KnightDrawer._blink(crack.salt, x, 7))
		var speck: bool = KnightDrawer._blink(crack.salt, x, 9) < CRACK_SPECKS
		crack.kinds.append(1 if speck else 0)


## The crack: dim, its specks hot while they are, its pixels blinking out one by one as it goes.
func _draw_crack(crack: KnightDrawer.Look) -> void:
	var worn: DeepglowTone = _drawer.tone()
	var share: float = crack.age / maxf(crack.life, 0.01)
	var going: float = clampf((share - CRACK_GOING) / (1.0 - CRACK_GOING), 0.0, 1.0)
	var hot: bool = crack.age < CRACK_HOT or _drawer._world.simulation.tick <= crack.hot_until
	var speck: Color = worn.hot if hot else worn.colour
	for i: int in crack.pixels.size():
		if crack.blinks[i] >= going:
			var place: Vector2 = crack.pixels[i]
			_drawer._put(int(place.x), int(place.y), speck if crack.kinds[i] == 1 else worn.dim)


## Each return erupts in a pair of tall forked pillars over the lower fire.
func _draw_spires(act: ClassDrawer.Act) -> void:
	var t: float = act.age / act.life
	var height: float = 34 * sin(PI * sqrt(t))
	for side: int in [-1, 1]:
		var foot := act.at + Vector2(side * act.reach * 0.45, -1)
		var sway: float = sin(t * TAU) * side * 4
		var elbow := foot + Vector2(side * 4, -height * 0.55)
		var tip := foot + Vector2(sway, -height)
		var inner := foot + Vector2(-side * 3, -height * 0.4)
		_drawer.px_line(foot, elbow, tone().colour)
		_drawer.px_line(elbow, tip, tone().hot)
		_drawer.px_line(foot, inner, tone().dim)
		_drawer.px_line(inner, tip, tone().colour)
		_drawer.px_line(foot, foot.lerp(tip, 0.8), tone().hot)
		_drawer.px_line(elbow, tip + Vector2(side * 8, height * 0.2), tone().colour)
		_drawer.px_line(elbow, tip + Vector2(side * 5, height * 0.35), tone().dim)
