class_name HeroSparks
extends Node2D
## Each class's idle extras (docs/style-bible.md): the small, few, slow things that tell the eight
## apart when nothing is happening. A glint climbs the Knight's blade and sparks lift off it, stars
## twinkle on the Mage's robe, notes drift up from the Bard, spirits wheel round the Witch Doctor's
## staff. What each class shows, where, how often and for how long is [constant EXTRAS].
##
## A child of its [CharacterSprite], made by the sprite for a hero's sheet ([method make]), before
## its ribbon. Its clock is its own, moved on by the frame's time in its own [method _process] at
## [constant PROCESS_PRIORITY], after the [World] has placed and posed the heroes. The sprite tells
## it, each pose, whether the figure flashes or has fallen: then, and while the hero is hidden,
## nothing starts, and what is already in the air finishes. While the world catches up after a
## stall nothing moves on or starts, and every piece is gone.
##
## Every piece is a few whole pixels in the sprite's parent's pixels, divided by the sprite's own
## scale (the world's, for a hero in the [World]), drawn through the inverse of the sprite's
## transform as the ribbon is. A piece fixed to the figure (a glint, a star, anything at the tip)
## is placed anew each frame from the part it is on, posed and mirrored as drawn; a loose one (a
## risen spark, a note, a leaf, smoke, a drop) keeps its place in the world as the hero moves on.
## A fixed piece goes no lower than the row the hero stands on, a loose one no lower than the row
## it stood on as the piece started. It draws with a material of its own, and the sprite hands it
## the figure's tint and glow as they change; it takes the figure's fade. Pieces live in arrays
## made once, at most [constant MAX_PIECES] of them; it is drawn again only when what it shows has
## changed.

## How a row of [constant EXTRAS] makes its pieces: a glint running along a part every so often,
## stars twinkling at fixed points, pieces circling a point, or pieces started at a rate.
enum How { RUN, TWINKLE, ORBIT, EMIT }
## How a piece is drawn.
enum Look {
	GLINT, STAR, DOT, SPIRIT, FIREFLY, SPARK, MOTE, NOTE, LEAF, SMOKE, DROP, SHARD, RAY, CROSS
}

const MAX_PIECES: int = 24
## The most pixels one piece draws: a glint's cross at its widest.
const PIECE_PIXELS: int = 9
## After the World (1): the heroes are placed and posed this frame.
const PROCESS_PRIORITY: int = 20
## The longest frame it moves by, in seconds: a stall does not fling its pieces.
const MAX_STEP: float = 0.1
## Seconds a kept piece (a star, a circling spark) lives before it is started anew.
const KEPT_LIFE: float = 4.0
## A row started at a rate starts every 1/rate seconds, each gap between these shares of that.
const JITTER: Vector2 = Vector2(0.6, 1.4)
## The share of its life after which a loose piece blinks out, and how many times a second.
const BLINK_FROM: float = 0.8
const BLINKS: float = 20.0
## The length in pixels of a falling star's ray, and the way it points (facing right).
const RAY_LENGTH: float = 7.0
const RAY_ANGLE: float = 0.5
## A star twinkles at sin(pace t + STAR_PHASE phase): shown above STAR_SHOWN, in the class colour
## above STAR_LIT and hot above STAR_HOT, dim below.
const STAR_PHASE: float = 2.3
const STAR_SHOWN: float = 0.1
const STAR_LIT: float = 0.45
const STAR_HOT: float = 0.8
## A glint's cross is open while sin(share of life * PI) is above CROSS_OPEN, two pixels wide above
## CROSS_WIDE; its arms.
const CROSS_OPEN: float = 0.45
const CROSS_WIDE: float = 0.9
const CROSS_ARMS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
## A shard's three more pixels while it is two wide.
const SHARD_REST: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]
## A note's pixels from its foot: two along the foot, the stem, and from NOTE_FLAG on its hot flag.
const NOTE: Array[Vector2] = [
	Vector2(0, 0), Vector2(1, 0), Vector2(1, -1), Vector2(1, -2), Vector2(1, -3), Vector2(2, -3)
]
const NOTE_FLAG: int = 4
## The share of its life after which a drop on the floor has cooled to the class's dim colour.
const DROP_COOLED: float = 0.5

## Class id -> its rows. Each row is one kind of piece: `kind` names it, `how` and `look` say what
## it is, `part` is the part it starts on or rides (empty: the feet, which mirror but do not lean).
## Points are canvas pixels of the class's 32x32 sheet at rest; the feet are its pivot, 15,31.
## RUN: a white pixel `from` -> `to` over `life` seconds every `every`. TWINKLE: `points`, each with
## its `phases`, at `sin(pace t + 2.3 phase)`. ORBIT: `count` pieces round `at`, `radius` (and
## `radius_step` more each), `pace` (and `pace_step` more each) radians a second, `gap` radians
## apart, its height turning `rise` times as fast, with a tail of `tail` pixels `tail_gap` apart, a
## `wobble` of pixels, shown while `sin(2.2 t + 1.9 i)` is above `shown`. EMIT: `burst` pieces
## `rate` times a second (exactly every `every` seconds, if given) from `at` plus up to `spread`,
## moving at `speed` plus up to `speed_spread` pixels a second (x turned with the facing), pulled
## down by `fall`, living `life` plus up to `life_spread` seconds; `fixed` rides the part instead.
const EXTRAS: Dictionary[StringName, Array] = {
	&"knight":
	[
		{
			"kind": &"glint",
			"how": How.RUN,
			"look": Look.GLINT,
			"part": &"weapon",
			"from": Vector2(21, 20),
			"to": Vector2(21, 2),
			"life": 0.45,
			"every": 2.6,
		},
		{
			"kind": &"spark",
			"how": How.EMIT,
			"look": Look.SPARK,
			"part": &"weapon",
			"at": Vector2(20, 2),
			"spread": Vector2(2, 18),
			"speed": Vector2(4, -32),
			"speed_spread": Vector2(10, 18),
			"fall": -30.0,
			"life": 0.5,
			"life_spread": 0.5,
			"rate": 5.0,
		},
	],
	&"mage":
	[
		{
			"kind": &"hat_star",
			"how": How.TWINKLE,
			"look": Look.STAR,
			"part": &"head",
			"points": [Vector2(16, 4), Vector2(14, 7)],
			"phases": [0.0, 2.1],
			"pace": 1.7,
		},
		{
			"kind": &"robe_star",
			"how": How.TWINKLE,
			"look": Look.STAR,
			"part": &"body",
			"points":
			[Vector2(11, 24), Vector2(18, 27), Vector2(12, 28), Vector2(15, 25), Vector2(19, 23)],
			"phases": [1.2, 3.3, 5.1, 0.6, 2.7],
			"pace": 1.7,
		},
		{
			"kind": &"orb_mote",
			"how": How.ORBIT,
			"look": Look.DOT,
			"part": &"weapon",
			"at": Vector2(20, 2),
			"count": 2,
			"radius": Vector2(6, 2.4),
			"pace": 2.6,
			"gap": PI,
		},
		{
			"kind": &"falling_star",
			"how": How.EMIT,
			"look": Look.RAY,
			"part": &"",
			"at": Vector2(-1, -15),
			"spread": Vector2(18, 8),
			"speed": Vector2(62, 34),
			"life": 0.32,
			"rate": 0.45,
		},
	],
	&"rogue":
	[
		{
			"kind": &"glint",
			"how": How.RUN,
			"look": Look.GLINT,
			"part": &"weapon",
			"from": Vector2(19, 18),
			"to": Vector2(20, 11),
			"life": 0.3,
			"every": 3.1,
		},
		{
			"kind": &"drop",
			"how": How.EMIT,
			"look": Look.DROP,
			"part": &"weapon",
			"at": Vector2(21, 19),
			"fall": 300.0,
			"life": 1.5,
			"rate": 1.3,
		},
		{
			"kind": &"shard",
			"how": How.EMIT,
			"look": Look.SHARD,
			"part": &"",
			"at": Vector2(6, 17),
			"spread": Vector2(10, 10),
			"speed": Vector2(-14, -18),
			"speed_spread": Vector2(8, 10),
			"life": 0.5,
			"life_spread": 0.3,
			"rate": 4.0,
		},
	],
	&"cleric":
	[
		{
			"kind": &"sun_spark",
			"how": How.ORBIT,
			"look": Look.DOT,
			"part": &"weapon",
			"at": Vector2(20, 4),
			"count": 4,
			"radius": Vector2(7, 7),
			"pace": 0.9,
			"gap": PI / 2.0,
		},
		{
			"kind": &"mote",
			"how": How.EMIT,
			"look": Look.MOTE,
			"part": &"weapon",
			"at": Vector2(16, 6),
			"spread": Vector2(8, 0),
			"speed": Vector2(-3, -20),
			"speed_spread": Vector2(6, 10),
			"life": 0.9,
			"rate": 3.0,
		},
		{
			"kind": &"robe_glint",
			"how": How.EMIT,
			"look": Look.CROSS,
			"part": &"body",
			"fixed": true,
			"at": Vector2(9, 1),
			"spread": Vector2(14, 24),
			"life": 0.4,
			"rate": 1.1,
		},
	],
	&"ranger":
	[
		{
			"kind": &"firefly",
			"how": How.ORBIT,
			"look": Look.FIREFLY,
			"part": &"",
			"at": Vector2(13, 15),
			"count": 3,
			"radius": Vector2(12, 8),
			"radius_step": Vector2(3, 2),
			"pace": 0.9,
			"pace_step": 0.23,
			"gap": 2.4,
			"rise": 1.6,
			"shown": -0.35,
		},
		{
			"kind": &"leaf",
			"how": How.EMIT,
			"look": Look.LEAF,
			"part": &"",
			"at": Vector2(5, 1),
			"spread": Vector2(16, 6),
			"speed": Vector2(-7, 8),
			"speed_spread": Vector2(4, 4),
			"life": 2.2,
			"rate": 0.9,
		},
	],
	&"bard":
	[
		{
			"kind": &"note",
			"how": How.EMIT,
			"look": Look.NOTE,
			"part": &"",
			"at": Vector2(17, 7),
			"spread": Vector2(10, 0),
			"speed": Vector2(6, -24),
			"speed_spread": Vector2(8, 8),
			"life": 1.1,
			"every": 0.55,
		},
	],
	&"tinker":
	[
		{
			"kind": &"pack_spark",
			"how": How.EMIT,
			"look": Look.SPARK,
			"part": &"body",
			"at": Vector2(6, 17),
			"speed": Vector2(-50, -80),
			"speed_spread": Vector2(40, 50),
			"fall": 300.0,
			"life": 0.4,
			"life_spread": 0.4,
			"rate": 0.9,
			"burst": 4,
		},
	],
	&"witch_doctor":
	[
		{
			"kind": &"spirit",
			"how": How.ORBIT,
			"look": Look.SPIRIT,
			"part": &"weapon",
			"at": Vector2(22, 5),
			"count": 3,
			"radius": Vector2(8, 3.6),
			"pace": 2.1,
			"gap": TAU / 3.0,
			"tail": 4,
			"tail_gap": 0.26,
			"wobble": 1.5,
		},
		{
			"kind": &"smoke",
			"how": How.EMIT,
			"look": Look.SMOKE,
			"part": &"head",
			"at": Vector2(12, 0),
			"spread": Vector2(6, 0),
			"speed": Vector2(-2, -14),
			"speed_spread": Vector2(0, 5),
			"life": 1.5,
			"rate": 3.0,
		},
	],
}

## The rows of this hero's class, read once.
var _rows: Array[Extra] = []
## Per row: seconds to its next start, and how many pieces it has started.
var _next: PackedFloat32Array = []
var _started: PackedInt32Array = []
## Per kept member (rows' members in order), the piece showing it, or -1; and each row's first.
var _member_piece: PackedInt32Array = []
var _first_member: PackedInt32Array = []

## Per piece: its row (-1 when free), its member, age and life in seconds, its place (a loose
## piece's in the world, a fixed one's on its part's canvas), its speed and a number of its own.
var _row_of: PackedInt32Array = []
var _member_of: PackedInt32Array = []
var _age: PackedFloat32Array = []
var _life: PackedFloat32Array = []
var _at: PackedVector2Array = []
var _speed: PackedVector2Array = []
var _seed: PackedFloat32Array = []
## Per piece, the row it may go no lower than: a loose piece's is the floor the hero stood on as
## it started, so a hero climbing on leaves it where it fell.
var _ground: PackedFloat32Array = []
var _alive: int = 0

## The pixels drawn and their colours, the first [member _drawn] of them.
var _pixels: PackedVector2Array = []
var _colours: PackedColorArray = []
var _drawn: int = 0
var _changed: bool = false

## Per row, the transform from its part's canvas to the world, this frame.
var _posed: Array[Transform2D] = []
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()
var _tone: DeepglowTone
var _pivot: Vector2 = Vector2.ZERO
## The body at rest, facing right, in pixels from the pivot pixel.
var _box: Rect2 = Rect2()
var _floor: float = 0.0
## The row the pixels being laid out may go no lower than.
var _lowest: float = 0.0
var _facing: float = 1.0
var _zoom: float = 1.0
var _sprite: Node2D
var _mirror: Node2D
var _rig: Node2D
var _parts: Dictionary[StringName, Sprite2D] = {}
var _world: World
var _flashing: bool = false
var _fallen: bool = false
## The sprite's transform when last drawn.
var _drawn_under: Transform2D = Transform2D.IDENTITY


## One row of [constant EXTRAS], read into typed fields.
class Extra:
	var kind: StringName
	var how: int
	var look: int
	var part: StringName
	var fixed: bool
	var at: Vector2
	var to: Vector2
	var spread: Vector2
	var speed: Vector2
	var speed_spread: Vector2
	var fall: float
	var life: float
	var life_spread: float
	var every: float
	var exact: bool
	var burst: int
	var points: Array[Vector2] = []
	var phases: Array[float] = []
	var pace: float
	var pace_step: float
	var count: int
	var radius: Vector2
	var radius_step: Vector2
	var gap: float
	var rise: float
	var tail: int
	var tail_gap: float
	var wobble: float
	var shown: float

	func _init(row: Dictionary) -> void:
		kind = row["kind"]
		how = row["how"]
		look = row["look"]
		part = row.get("part", &"")
		fixed = row.get("fixed", how != How.EMIT)
		at = row.get("at", row.get("from", Vector2.ZERO))
		to = row.get("to", Vector2.ZERO)
		spread = row.get("spread", Vector2.ZERO)
		speed = row.get("speed", Vector2.ZERO)
		speed_spread = row.get("speed_spread", Vector2.ZERO)
		fall = row.get("fall", 0.0)
		life = row.get("life", KEPT_LIFE)
		life_spread = row.get("life_spread", 0.0)
		exact = row.has("every")
		var rate: float = row.get("rate", 1.0)
		every = row.get("every", 1.0 / rate)
		burst = row.get("burst", 1)
		for point: Vector2 in row.get("points", []):
			points.append(point)
		for phase: float in row.get("phases", []):
			phases.append(phase)
		pace = row.get("pace", 0.0)
		pace_step = row.get("pace_step", 0.0)
		count = row.get("count", 0)
		if how == How.TWINKLE:
			count = points.size()
		radius = row.get("radius", Vector2.ZERO)
		radius_step = row.get("radius_step", Vector2.ZERO)
		gap = row.get("gap", 0.0)
		rise = row.get("rise", 1.0)
		tail = row.get("tail", 1)
		tail_gap = row.get("tail_gap", 0.0)
		wobble = row.get("wobble", 0.0)
		shown = row.get("shown", -2.0)

	## True for a row whose pieces are kept showing, started anew as each ends.
	func kept() -> bool:
		return how == How.TWINKLE or how == How.ORBIT


## The extras of a hero of [param class_id] drawn from [param sheet], whose parts are
## [param parts] under [param mirror] and [param rig], the [param place]-th sprite made; null for
## a class with no row in [constant EXTRAS]. The caller adds it as a child of the sprite.
static func make(
	class_id: StringName,
	sheet: PixelSheet,
	mirror: Node2D,
	rig: Node2D,
	parts: Dictionary[StringName, Sprite2D],
	place: int
) -> HeroSparks:
	if not EXTRAS.has(class_id):
		return null
	var sparks := HeroSparks.new()
	sparks.name = "Sparks"
	sparks.process_priority = PROCESS_PRIORITY
	sparks._mirror = mirror
	sparks._rig = rig
	sparks._parts = parts
	sparks._tone = HeroLooks.class_tone(class_id)
	sparks._pivot = Vector2(sheet.pivot)
	sparks._rng.seed = hash(place) + 1350
	sparks._clock = sparks._rng.randf_range(0.0, 10.0)
	var look := ShaderMaterial.new()
	look.shader = CharacterSprite.FLASH_SHADER
	HeroMaterial.wear(look, HeroMaterial.of(class_id), true)
	look.set_shader_parameter("keep_dark", true)  # a hero with extras is on a Deepglow sheet
	sparks.material = look
	for row: Dictionary in EXTRAS[class_id]:
		var extra := Extra.new(row)
		if extra.part.is_empty() or parts.has(extra.part):
			sparks._rows.append(extra)
	sparks._lay_out()
	return sparks


## The pieces alive now.
func alive() -> int:
	return _alive


## How many pieces of [param kind] it has started.
func started(kind: StringName) -> int:
	var total: int = 0
	for index: int in _rows.size():
		if _rows[index].kind == kind:
			total += _started[index]
	return total


## Where each piece of [param kind] alive now is, in the same pixels as [method pixels]: a loose
## piece's place in the world, a fixed one's first pixel.
func places(kind: StringName) -> PackedVector2Array:
	var found: PackedVector2Array = []
	for piece: int in MAX_PIECES:
		var row: int = _row_of[piece]
		if row < 0 or _rows[row].kind != kind:
			continue
		found.append(_at[piece] if not _rows[row].fixed else _first_pixel(piece))
	return found


## The pixels it draws now, in its sprite's parent's pixels divided by the sprite's scale.
func pixels() -> PackedVector2Array:
	return _pixels.slice(0, _drawn)


## The colours of [method pixels], in order.
func colours() -> PackedColorArray:
	return _colours.slice(0, _drawn)


## The row of pixels the hero stands on, in the same pixels as [method pixels].
func floor_row() -> float:
	return _floor


## Shows the figure as posed: flashing white when [param flashing], fallen when [param fallen].
func pose(flashing: bool, fallen: bool) -> void:
	_flashing = flashing
	_fallen = fallen


## Lays its pieces in [param tone]'s colours from now on: a hero's colourway put on or taken off.
func dye(tone: DeepglowTone) -> void:
	_tone = tone
	if _sprite != null:
		_lay_pixels()
	queue_redraw()


func _enter_tree() -> void:
	_sprite = get_parent() as Node2D
	if _box.size == Vector2.ZERO and _sprite is CharacterSprite:
		_box = Rect2(SpriteBounds.box_of(_sprite as CharacterSprite))
	_world = null
	var above: Node = _sprite
	while above != null and _world == null:
		_world = above as World
		above = above.get_parent()


func _process(delta: float) -> void:
	advance(delta)


## Moves its pieces on by [param delta] seconds (at most [constant MAX_STEP]), starts what is due
## unless the hero is quiet, and lays out what it draws. While the world catches up nothing moves
## on and every piece is gone. Called once a frame; tests call it directly.
func advance(delta: float) -> void:
	if _sprite == null:
		return
	if _world != null and _world.catching_up():
		if _alive > 0:
			_clear()
		_lay_pixels()
		return
	var seconds: float = minf(delta, MAX_STEP)
	_clock += seconds
	_measure()
	if modulate != _mirror.modulate:
		modulate = _mirror.modulate
	var quiet: bool = _flashing or _fallen or not is_visible_in_tree()
	quiet = quiet or _sprite.modulate.a <= 0.0
	for piece: int in MAX_PIECES:
		if _row_of[piece] >= 0:
			_move(piece, seconds)
	for row: int in _rows.size():
		_start_due(row, seconds, quiet)
	_lay_pixels()


func _draw() -> void:
	if _sprite == null:
		return
	_drawn_under = _sprite.transform
	draw_set_transform_matrix(
		(
			_sprite.transform.affine_inverse()
			* Transform2D(0.0, Vector2(_zoom, _zoom), 0.0, Vector2.ZERO)
		)
	)
	for index: int in _drawn:
		draw_rect(Rect2(_pixels[index], Vector2.ONE), _colours[index])


## Makes its arrays, once.
func _lay_out() -> void:
	_next.resize(_rows.size())
	_started.resize(_rows.size())
	_first_member.resize(_rows.size())
	_posed.resize(_rows.size())
	var members: int = 0
	for row: int in _rows.size():
		var extra: Extra = _rows[row]
		_first_member[row] = members
		members += extra.count if extra.kept() else 0
		_next[row] = _rng.randf_range(0.0, extra.every)
	_member_piece.resize(members)
	_member_piece.fill(-1)
	_row_of.resize(MAX_PIECES)
	_row_of.fill(-1)
	_member_of.resize(MAX_PIECES)
	_age.resize(MAX_PIECES)
	_life.resize(MAX_PIECES)
	_at.resize(MAX_PIECES)
	_speed.resize(MAX_PIECES)
	_seed.resize(MAX_PIECES)
	_ground.resize(MAX_PIECES)
	_pixels.resize(MAX_PIECES * PIECE_PIXELS)
	_colours.resize(MAX_PIECES * PIECE_PIXELS)


## Every piece gone at once.
func _clear() -> void:
	_row_of.fill(-1)
	_member_piece.fill(-1)
	_alive = 0


## Reads how the sprite stands this frame: its scale, facing and floor, and each row's part posed.
func _measure() -> void:
	_zoom = maxf(absf(_sprite.scale.y), 0.001)
	_facing = -1.0 if _mirror.scale.x < 0.0 else 1.0
	var world: Transform2D = (
		Transform2D(0.0, Vector2(1.0 / _zoom, 1.0 / _zoom), 0.0, Vector2.ZERO)
		* _sprite.transform
		* _mirror.transform
	)
	for row: int in _rows.size():
		var key: StringName = _rows[row].part
		if key.is_empty():
			_posed[row] = world * Transform2D(0.0, -_pivot)
		else:
			var part: Sprite2D = _parts[key]
			_posed[row] = world * _rig.transform * part.transform * Transform2D(0.0, part.offset)
	_floor = floorf(_floor_edge()) - 1.0


## The bottom edge of the row the hero stands on: its body's lowest corner at rest as the sprite
## is placed now (its feet standing, its back lying).
func _floor_edge() -> float:
	var left: float = _box.position.x
	var right: float = _box.end.x
	if _facing < 0.0:
		# Mirrored about the middle of the pivot pixel.
		left = 1.0 - _box.end.x
		right = 1.0 - _box.position.x
	var placed: Transform2D = _sprite.transform
	var low: float = (placed * Vector2(left, _box.position.y)).y
	low = maxf(low, (placed * Vector2(right, _box.position.y)).y)
	low = maxf(low, (placed * Vector2(left, _box.end.y)).y)
	low = maxf(low, (placed * Vector2(right, _box.end.y)).y)
	return low / _zoom


## Ages [param piece] by [param seconds], ending it at the end of its life; a loose piece moves,
## falls, and stops on the floor it started over.
func _move(piece: int, seconds: float) -> void:
	_age[piece] += seconds
	var row: int = _row_of[piece]
	var extra: Extra = _rows[row]
	if _age[piece] >= _life[piece]:
		_row_of[piece] = -1
		_alive -= 1
		if extra.kept():
			_member_piece[_first_member[row] + _member_of[piece]] = -1
		return
	if extra.fixed:
		return
	var speed: Vector2 = _speed[piece] + Vector2(0.0, extra.fall * seconds)
	var at: Vector2 = _at[piece] + speed * seconds
	if at.y > _ground[piece] + 0.5:
		at.y = _ground[piece] + 0.5
		speed = Vector2.ZERO
	_speed[piece] = speed
	_at[piece] = at


## Counts down to row [param row]'s next start by [param seconds] and starts what is due, unless
## the hero is [param quiet]: then what comes due is let pass.
func _start_due(row: int, seconds: float, quiet: bool) -> void:
	var extra: Extra = _rows[row]
	if extra.kept():
		if quiet:
			return
		for member: int in extra.count:
			if _member_piece[_first_member[row] + member] < 0:
				_start(row, member)
		return
	_next[row] -= seconds
	if _next[row] > 0.0:
		return
	var gap: float = extra.every
	if not extra.exact:
		gap *= _rng.randf_range(JITTER.x, JITTER.y)
	_next[row] = maxf(_next[row] + gap, 0.0)
	if quiet:
		return
	for i: int in extra.burst:
		_start(row, 0)


## Starts a piece of row [param row] (its [param member], for a kept row) in the first free place;
## none when every place is taken.
func _start(row: int, member: int) -> void:
	var piece: int = _row_of.find(-1)
	if piece < 0:
		return
	var extra: Extra = _rows[row]
	_row_of[piece] = row
	_member_of[piece] = member
	_age[piece] = 0.0
	_life[piece] = extra.life + _rng.randf() * extra.life_spread
	_seed[piece] = _rng.randf() * TAU
	_speed[piece] = Vector2.ZERO
	_ground[piece] = _floor
	_alive += 1
	_started[row] += 1
	if extra.kept():
		_member_piece[_first_member[row] + member] = piece
		_at[piece] = extra.at
		return
	if extra.how == How.RUN:
		_at[piece] = extra.at
		return
	var point: Vector2 = (
		extra.at + Vector2(_rng.randf() * extra.spread.x, _rng.randf() * extra.spread.y)
	)
	if extra.fixed:
		_at[piece] = point
		return
	_at[piece] = _posed[row] * point
	var speed: Vector2 = (
		extra.speed
		+ Vector2(_rng.randf() * extra.speed_spread.x, _rng.randf() * extra.speed_spread.y)
	)
	_speed[piece] = Vector2(speed.x * _facing, speed.y)


## Lays out every live piece's pixels, and asks for a redraw when they, or where the sprite
## stands, changed.
func _lay_pixels() -> void:
	var before: int = _drawn
	_drawn = 0
	_changed = false
	for piece: int in MAX_PIECES:
		if _row_of[piece] >= 0:
			_lay_piece(piece)
	if _drawn != before or _changed or (_drawn > 0 and _sprite.transform != _drawn_under):
		queue_redraw()


## Lays out the pixels of [param piece].
func _lay_piece(piece: int) -> void:
	var extra: Extra = _rows[_row_of[piece]]
	var share: float = _age[piece] / _life[piece]
	var tone: DeepglowTone = _tone
	_lowest = _floor if extra.fixed else _ground[piece]
	match extra.look:
		Look.GLINT:
			_put(_on_part(piece, extra.at.lerp(extra.to, share).round()), Color.WHITE)
		Look.STAR:
			var member: int = _member_of[piece]
			var q: float = sin(extra.pace * _clock + STAR_PHASE * extra.phases[member])
			if q > STAR_SHOWN:
				var star: Color = tone.dim
				if q > STAR_HOT:
					star = tone.hot
				elif q > STAR_LIT:
					star = tone.colour
				_put(_on_part(piece, extra.points[member]), star)
		Look.DOT, Look.SPIRIT, Look.FIREFLY:
			_lay_orbit(piece, extra)
		Look.CROSS:
			var opened: float = sin(share * PI)
			var centre: Vector2 = _on_part(piece, _at[piece])
			_put(centre, Color.WHITE)
			if opened > CROSS_OPEN:
				var reach: int = 2 if opened > CROSS_WIDE else 1
				for arm: Vector2 in CROSS_ARMS:
					for step: int in range(1, reach + 1):
						_put(centre + arm * step, tone.colour)
		_:
			if share > BLINK_FROM and posmod(floori(_age[piece] * BLINKS), 2) == 1:
				return
			_lay_loose(piece, extra, share)


## Lays out a piece of an orbiting row: a dot, a spirit with its tail, or a firefly.
func _lay_orbit(piece: int, extra: Extra) -> void:
	var member: int = _member_of[piece]
	if extra.look == Look.FIREFLY and sin(2.2 * _clock + 1.9 * member) <= extra.shown:
		return
	var centre: Vector2 = _posed[_row_of[piece]] * (extra.at + Vector2(0.5, 0.5))
	var radius: Vector2 = extra.radius + extra.radius_step * member
	var pace: float = extra.pace + extra.pace_step * member
	var lift: float = extra.wobble * sin(1.3 * _clock + member)
	for link: int in extra.tail:
		var turn: float = _clock * pace + member * extra.gap - link * extra.tail_gap
		var spot := Vector2(
			cos(turn) * radius.x * _facing, sin(turn * extra.rise) * radius.y + lift
		)
		var colour: Color = _tone.hot
		if extra.look == Look.DOT and member % 2 == 1:
			colour = _tone.colour
		elif extra.look == Look.SPIRIT and link > 0:
			colour = _tone.dim if link == extra.tail - 1 else _tone.colour
		_put((centre + spot).floor(), colour)


## Lays out a loose piece, [param share] of the way through its life: a spark, a mote, a note, a
## leaf, smoke, a drop, a shard or a ray.
func _lay_loose(piece: int, extra: Extra, share: float) -> void:
	var at: Vector2 = _at[piece]
	var age: float = _age[piece]
	var tone: DeepglowTone = _tone
	match extra.look:
		Look.SPARK:
			var spark: Color = tone.dim
			if share < 0.25:
				spark = tone.hot
			elif share < 0.7:
				spark = tone.colour
			_put(at.floor(), spark)
		Look.MOTE:
			_put(at.floor(), tone.hot if share < 0.3 else tone.colour)
		Look.SMOKE:
			var curl: float = sin(age * 3.0 + _seed[piece]) * (1.0 + age * 2.0)
			_put(Vector2(at.x + curl, at.y).floor(), tone.colour if share < 0.5 else tone.dim)
		Look.DROP:
			_put(at.floor(), tone.dim if share > DROP_COOLED else tone.colour)
		Look.SHARD:
			var corner: Vector2 = at.floor()
			_put(corner, tone.dim)
			if share < 0.5:
				for step: Vector2 in SHARD_REST:
					_put(corner + step, tone.dim)
		Look.NOTE:
			var foot: Vector2 = Vector2(at.x + sin(age * 5.0 + _seed[piece]) * 2.0, at.y).round()
			for index: int in NOTE.size():
				_put(foot + NOTE[index], tone.hot if index >= NOTE_FLAG else tone.colour)
		Look.LEAF:
			var sway: float = age * 4.0 + _seed[piece]
			var leaf: Vector2 = Vector2(at.x + sin(sway) * 3.0, at.y).round()
			_put(leaf, tone.colour)
			_put(leaf + Vector2(1.0 if cos(sway) > 0.0 else -1.0, -1.0), tone.dim)
		Look.RAY:
			var way := Vector2(cos(RAY_ANGLE) * _facing, sin(RAY_ANGLE))
			var ray: Color = Color.WHITE if share < 0.4 else tone.colour
			for step: int in roundi(RAY_LENGTH * (1.0 - share)) + 1:
				_put((at + way * step).floor(), ray)


## The pixel at canvas point [param point] of [param piece]'s part, posed as drawn.
func _on_part(piece: int, point: Vector2) -> Vector2:
	return (_posed[_row_of[piece]] * (point + Vector2(0.5, 0.5))).floor()


## The first pixel [param piece] draws now.
func _first_pixel(piece: int) -> Vector2:
	var extra: Extra = _rows[_row_of[piece]]
	match extra.how:
		How.RUN:
			return _on_part(piece, extra.at.lerp(extra.to, _age[piece] / _life[piece]).round())
		How.TWINKLE:
			return _on_part(piece, extra.points[_member_of[piece]])
	return _on_part(piece, _at[piece])


## Draws [param pixel] in [param colour], kept above [member _lowest], noting when it changed.
func _put(pixel: Vector2, colour: Color) -> void:
	if _drawn >= _pixels.size():
		return
	var kept := Vector2(pixel.x, minf(pixel.y, _lowest))
	if _pixels[_drawn] != kept or _colours[_drawn] != colour:
		_pixels[_drawn] = kept
		_colours[_drawn] = colour
		_changed = true
	_drawn += 1
