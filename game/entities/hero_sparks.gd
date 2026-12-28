class_name HeroSparks
extends Node2D
## Each class's idle extras (docs/style-bible.md): the small, few, slow things that tell them
## apart when nothing is happening. A glint climbs the Knight's blade and sparks lift off it, stars
## twinkle on the Mage's robe, notes drift up from the Bard, spirits wheel round the Witch Doctor's
## staff. What each class shows, where, how often and for how long is [constant HeroExtras.ROWS].
##
## A child of its [CharacterSprite], made by the sprite for a hero's sheet ([method make]), before
## its ribbon. Its clock is its own, moved on by the frame's time in its own [method _process] at
## [constant PROCESS_PRIORITY], after the [World] has placed and posed the heroes. The sprite tells
## it, each pose, whether the figure flashes or has fallen: then, and while the hero is hidden,
## nothing starts, and what is already in the air finishes. While the world catches up after a
## stall nothing moves on or starts, and every piece is gone. What is asked for by no piece alive or
## due is not worked out: a hero with nothing in the air costs a countdown a row.
##
## Every piece is a few whole pixels in the sprite's parent's pixels, divided by the sprite's own
## scale (the world's, for a hero in the [World]), drawn through the inverse of the sprite's
## transform as the ribbon is. A piece fixed to the figure (a glint, a star, anything at the tip)
## is placed anew each frame from the part it is on, posed and mirrored as drawn; a loose one (a
## risen spark, a note, smoke, a drop) keeps its place in the world as the hero moves on.
## Where a class's beat lets frames pass ([RiderBeat]), what is fixed goes with the figure in them,
## and what is loose, on a canvas of its own, stays where it is in the world.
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
	GLINT,
	SHEEN,
	STAR,
	EMBER,
	DOT,
	SPIRIT,
	SPARK,
	MOTE,
	NOTE,
	SMOKE,
	COLD,
	LEAF,
	DROP,
	SHARD,
	RAY,
	CROSS,
}

## Which pieces are laid out in one go: all of them, those fixed to the figure, or the loose ones.
enum Lay { ALL, FIXED, LOOSE }

## Class id -> its rows ([constant HeroExtras.ROWS]).
const EXTRAS: Dictionary[StringName, Array] = HeroExtras.ROWS

## From a pixel's corner to its middle, which is what a pose turns.
const MIDDLE: Vector2 = Vector2(0.5, 0.5)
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
## The looks of a twinkling row, whose light is at sin(pace t + STAR_PHASE phase): shown above x, in
## the class's colour above y and hot above z, dim below. A star goes out between its twinkles; an
## ember only cools.
const STAR_PHASE: float = 2.3
const TWINKLES: Dictionary[int, Vector3] = {
	Look.STAR: Vector3(0.1, 0.45, 0.8),
	Look.EMBER: Vector3(-2.0, -0.2, 0.55),
}
## A glint's cross is open while sin(share of life * PI) is above CROSS_OPEN, two pixels wide above
## CROSS_WIDE; its arms.
const CROSS_OPEN: float = 0.45
const CROSS_WIDE: float = 0.9
const CROSS_ARMS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
## A leaf sways this many pixels to each side, this many radians a second.
const LEAF_SWAY: float = 3.0
const LEAF_PACE: float = 4.0
## Cold air is this many pixels long at first; it thins out behind.
const COLD_LENGTH: int = 3
## The looks of a single loose pixel, each with the share of its life it is hot until (x) and dim
## from (y): a spark cools, a mote stays in the class's colour, a drop has cooled on the floor.
const SPECKS: Dictionary[int, Vector2] = {
	Look.SPARK: Vector2(0.25, 0.7),
	Look.MOTE: Vector2(0.3, INF),
	Look.DROP: Vector2(0.0, 0.5),
}
## A shard's three more pixels while it is two wide.
const SHARD_REST: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]
## A note's pixels from its foot: two along the foot, the stem, and from NOTE_FLAG on its hot flag.
const NOTE: Array[Vector2] = [
	Vector2(0, 0), Vector2(1, 0), Vector2(1, -1), Vector2(1, -2), Vector2(1, -3), Vector2(2, -3)
]
const NOTE_FLAG: int = 4

## The rows of this hero's class, read once.
var _rows: Array[Extra] = []
## Per row: seconds to its next start (0 for a kept row, looked at every frame), and how many pieces
## it has started.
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
## One past the last place that may hold a piece; how many members of kept rows no piece shows.
var _top: int = 0
var _missing: int = 0

## The pixels drawn and their colours, the first [member _drawn] of them. Of those, the first
## [member _own] are drawn here and the rest on [member _aloft].
var _pixels: PackedVector2Array = []
var _colours: PackedColorArray = []
var _drawn: int = 0
var _own: int = 0
var _changed: bool = false
## The canvas of the loose pieces, kept where the world is, for a class whose beat lets frames pass;
## null for one that draws them here with the rest. And the sprite's transform it was last kept by.
var _aloft: Node2D
var _kept_under: Transform2D = Transform2D.IDENTITY

## Per row, the transform from its part's canvas to the world, whether nothing of it shows, and the
## frame both were read for, counted in [member _frame]; and the frame the floor was read for.
var _posed: Array[Transform2D] = []
var _hidden: Array[bool] = []
var _posed_for: PackedInt32Array = []
var _floor_for: int = -1
var _frame: int = 0
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()
## Its colours, and its class's three of them.
var _tone: DeepglowTone
var _colour: Color
var _hot: Color
var _dim: Color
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
## Its hero's companion, which some rows start from; null for none.
var _companion: HeroCompanion
var _world: World
var _flashing: bool = false
var _fallen: bool = false
## The sprite's transform when last drawn.
var _drawn_under: Transform2D = Transform2D.IDENTITY
## When its pieces move on; null for every frame.
var _beat: RiderBeat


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
	var count: int
	var radius: Vector2
	var gap: float
	var tail: int
	var tail_gap: float
	var wobble: float
	var hot: float
	## Its look's row of [constant TWINKLES] or [constant SPECKS], and whether it has one.
	var twinkle: Vector3
	var speck: Vector2
	var twinkles: bool
	var is_speck: bool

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
		count = row.get("count", 0)
		if how == How.TWINKLE:
			count = points.size()
		radius = row.get("radius", Vector2.ZERO)
		gap = row.get("gap", 0.0)
		tail = row.get("tail", 1)
		tail_gap = row.get("tail_gap", 0.0)
		wobble = row.get("wobble", 0.0)
		hot = row.get("hot", 0.0)
		twinkles = how == How.TWINKLE
		twinkle = TWINKLES.get(look, Vector3.ZERO)
		is_speck = SPECKS.has(look)
		speck = SPECKS.get(look, Vector2.ZERO)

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
	sparks.visibility_layer |= WorldGlow.LAYER
	sparks._mirror = mirror
	sparks._rig = rig
	sparks._parts = parts
	sparks._companion = mirror.get_node_or_null(^"Companion") as HeroCompanion
	sparks._take_tone(HeroLooks.class_tone(class_id))
	sparks._beat = RiderBeat.of(class_id)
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
		var held: bool = extra.part.is_empty() or parts.has(extra.part)
		if held or (extra.part == HeroExtras.COMPANION and sparks._companion != null):
			sparks._rows.append(extra)
			if sparks._beat != null and not extra.fixed and sparks._aloft == null:
				sparks._open_aloft()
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
	_read_floor()
	return _floor


## Shows the figure as posed: flashing white when [param flashing], fallen when [param fallen].
func pose(flashing: bool, fallen: bool) -> void:
	_flashing = flashing
	_fallen = fallen


## Lays its pieces in [param tone]'s colours from now on: a hero's colourway put on or taken off.
func dye(tone: DeepglowTone) -> void:
	_take_tone(tone)
	if _sprite != null:
		_lay_pixels()
	queue_redraw()


func _take_tone(tone: DeepglowTone) -> void:
	_tone = tone
	_colour = tone.colour
	_hot = tone.hot
	_dim = tone.dim


func _enter_tree() -> void:
	_sprite = get_parent() as Node2D
	if _box.size == Vector2.ZERO and _sprite is CharacterSprite:
		_box = Rect2(SpriteBounds.box_of(_sprite as CharacterSprite))
	_world = World.above(self)


func _process(delta: float) -> void:
	advance(delta)


## Moves its pieces on by [param delta] seconds (at most [constant MAX_STEP]), starts what is due
## unless the hero is quiet, and lays out what it draws: every frame, or when its class's beat
## ([RiderBeat]) has it. While the world catches up nothing moves on and every piece is gone. Called
## once a frame; tests call it directly.
func advance(delta: float) -> void:
	if _sprite == null:
		return
	if _world != null and _world.catching_up():
		if _alive > 0:
			_clear()
		if _drawn > 0:
			_lay_pixels()
		return
	var seconds: float = minf(delta, MAX_STEP)
	if _beat != null:
		seconds = _beat.due(_mirror, seconds)
		if seconds < 0.0:
			_keep_aloft()
			return
	_clock += seconds
	_frame += 1
	if modulate != _mirror.modulate:
		modulate = _mirror.modulate
	if _alive > 0:
		_move_all(seconds)
	for row: int in _next.size():
		_next[row] -= seconds
		if _next[row] <= 0.0:
			_start_due(row)
	if _alive > 0 or _drawn > 0:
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
	for index: int in _own:
		draw_rect(Rect2(_pixels[index], Vector2.ONE), _colours[index])


func _draw_aloft() -> void:
	_aloft.draw_set_transform(Vector2.ZERO, 0.0, Vector2(_zoom, _zoom))
	for index: int in range(_own, _drawn):
		_aloft.draw_rect(Rect2(_pixels[index], Vector2.ONE), _colours[index])


## Makes the canvas of the loose pieces.
func _open_aloft() -> void:
	_aloft = Node2D.new()
	_aloft.name = "Aloft"
	_aloft.material = material
	_aloft.visibility_layer = visibility_layer
	_aloft.draw.connect(_draw_aloft)
	add_child(_aloft)


## Keeps the loose pieces where they are in the world, however far their hero has gone on.
func _keep_aloft() -> void:
	if _drawn == _own:
		return
	var under: Transform2D = _sprite.transform
	if under != _kept_under:
		_kept_under = under
		_aloft.transform = under.affine_inverse()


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
		if extra.kept():
			_next[row] = 0.0
		_posed_for.append(-1)
		_hidden.append(false)
	_missing = members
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
	_missing = _member_piece.size()
	_alive = 0
	_top = 0


## The transform from row [param row]'s part's canvas to the world as the hero is posed this frame,
## read the first time it is asked for in it, with whether anything of the row shows
## ([member _hidden]).
func _pose_of(row: int) -> Transform2D:
	if _posed_for[row] == _frame:
		return _posed[row]
	_posed_for[row] = _frame
	var size := Vector2(1.0 / _zoom, 1.0 / _zoom)
	var posed: Transform2D = (
		Transform2D(0.0, size, 0.0, Vector2.ZERO) * _sprite.transform * _mirror.transform
	)
	var key: StringName = _rows[row].part
	if key.is_empty():
		posed *= Transform2D(0.0, -_pivot)
	elif key == HeroExtras.COMPANION:
		posed = posed * _companion.transform * Transform2D(0.0, _companion.head())
		_hidden[row] = not _companion.sheds()
	else:
		var part: Sprite2D = _parts[key]
		posed = posed * _rig.transform * part.transform * Transform2D(0.0, part.offset)
		_hidden[row] = HeroPoses.drawn_anew((_sprite as CharacterSprite).look.drawn_sheet, key)
	_posed[row] = posed
	return posed


## Reads the row the hero stands on, once a frame.
func _read_floor() -> void:
	if _floor_for == _frame:
		return
	_floor_for = _frame
	_read_stance()
	_floor = floorf(SpriteBounds.floor_edge(_sprite, _box, _facing < 0.0) / _zoom) - 1.0


## Reads the size the sprite is drawn at, and the way it faces.
func _read_stance() -> void:
	_zoom = maxf(absf(_sprite.scale.y), 0.001)
	_facing = -1.0 if _mirror.scale.x < 0.0 else 1.0


## Ages every piece by [param seconds], ending each at the end of its life; a loose piece moves,
## falls, and stops on the floor it started over.
func _move_all(seconds: float) -> void:
	var last: int = -1
	var seen: int = -1
	var rides: bool = false
	var fall: float = 0.0
	for piece: int in _top:
		var row: int = _row_of[piece]
		if row < 0:
			continue
		_age[piece] += seconds
		if _age[piece] >= _life[piece]:
			_end(piece, row)
			continue
		last = piece
		if row != seen:
			seen = row
			rides = _rows[row].fixed
			fall = _rows[row].fall * seconds
		if rides:
			continue
		var speed: Vector2 = _speed[piece]
		speed.y += fall
		var at: Vector2 = _at[piece] + speed * seconds
		var low: float = _ground[piece] + 0.5
		if at.y > low:
			at.y = low
			speed = Vector2.ZERO
		_speed[piece] = speed
		_at[piece] = at
	_top = last + 1


## Ends [param piece], of row [param row].
func _end(piece: int, row: int) -> void:
	_row_of[piece] = -1
	_alive -= 1
	if _rows[row].kept():
		_member_piece[_first_member[row] + _member_of[piece]] = -1
		_missing += 1


## Starts what is due of row [param row], whose countdown has run out, and counts down anew; while
## the hero is quiet what comes due is let pass.
func _start_due(row: int) -> void:
	var extra: Extra = _rows[row]
	if extra.kept():
		_next[row] = 0.0
		if _missing == 0 or _is_quiet():
			return
		for member: int in extra.count:
			if _member_piece[_first_member[row] + member] < 0:
				_start(row, member)
		return
	var gap: float = extra.every
	if not extra.exact:
		gap *= _rng.randf_range(JITTER.x, JITTER.y)
	_next[row] = maxf(_next[row] + gap, 0.0)
	if _is_quiet():
		return
	_read_floor()
	_pose_of(row)
	if _hidden[row]:
		return
	for i: int in extra.burst:
		_start(row, 0)


## True while nothing starts: the figure flashes, lies fallen or is not seen.
func _is_quiet() -> bool:
	var unseen: bool = not is_visible_in_tree() or _sprite.modulate.a <= 0.0
	return _flashing or _fallen or unseen


## Starts a piece of row [param row] (its [param member], for a kept row) in the first free place;
## none when every place is taken.
func _start(row: int, member: int) -> void:
	var piece: int = _row_of.find(-1)
	if piece < 0:
		return
	_read_floor()
	_top = maxi(_top, piece + 1)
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
		_missing -= 1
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
	_at[piece] = _pose_of(row) * point
	var speed: Vector2 = (
		extra.speed
		+ Vector2(_rng.randf() * extra.speed_spread.x, _rng.randf() * extra.speed_spread.y)
	)
	_speed[piece] = Vector2(speed.x * _facing, speed.y)


## Lays out every live piece's pixels, and asks for a redraw when they, or where the sprite
## stands, changed.
func _lay_pixels() -> void:
	var own: int = _own
	var loose: int = _drawn - _own
	_drawn = 0
	_changed = false
	if _alive > 0:
		_read_stance()
	var loose_from: int = _lay_pieces(Lay.ALL if _aloft == null else Lay.FIXED, 0)
	_own = _drawn
	if _own != own or _changed or (_own > 0 and _sprite.transform != _drawn_under):
		queue_redraw()
	if _aloft == null:
		return
	_changed = false
	_lay_pieces(Lay.LOOSE, loose_from)
	if _drawn - _own != loose or _changed:
		_aloft.queue_redraw()
	_keep_aloft()


## Lays out the pixels of [param which] of the live pieces from place [param from] on, after those
## laid before, and returns the place of the first it passed by. Most pieces are one pixel, laid
## here; the pieces of a row mostly follow each other, so what a row says is read as the row
## changes.
func _lay_pieces(which: Lay, from: int) -> int:
	var first: int = _top
	var most: int = _pixels.size()
	var seen: int = -1
	var passed: bool = false
	var extra: Extra = null
	var posed: Transform2D
	for piece: int in range(from, _top):
		var row: int = _row_of[piece]
		if row < 0:
			continue
		if row != seen:
			seen = row
			extra = _rows[row]
			passed = which == (Lay.LOOSE if extra.fixed else Lay.FIXED)
			if extra.fixed and not passed:
				posed = _pose_of(row)
				_read_floor()
		if passed:
			first = mini(first, piece)
			continue
		var at: Vector2
		var colour: Color
		if extra.twinkles:
			var member: int = _member_of[piece]
			var q: float = sin(extra.pace * _clock + STAR_PHASE * extra.phases[member])
			var steps: Vector3 = extra.twinkle
			if q <= steps.x or _hidden[row]:
				continue
			colour = _hot if q > steps.z else (_colour if q > steps.y else _dim)
			at = (posed * (extra.points[member] + MIDDLE)).floor()
			at.y = minf(at.y, _floor)
		elif extra.fixed:
			_lowest = _floor
			if not _hidden[row]:
				_lay_fixed(piece, extra, posed)
			continue
		else:
			var age: float = _age[piece]
			var share: float = age / _life[piece]
			if share > BLINK_FROM and posmod(floori(age * BLINKS), 2) == 1:
				continue
			if not extra.is_speck:
				_lowest = _ground[piece]
				_lay_loose(piece, extra, share)
				continue
			colour = _hot if share < extra.speck.x else (_colour if share < extra.speck.y else _dim)
			at = _at[piece].floor()
			at.y = minf(at.y, _ground[piece])
		if _drawn < most:
			if _pixels[_drawn] != at or _colours[_drawn] != colour:
				_pixels[_drawn] = at
				_colours[_drawn] = colour
				_changed = true
			_drawn += 1
	return first


## Lays out the pixels of [param piece], which rides its part, as [param posed]: a glint, a light
## along its row's points, a dot or spirit going round, or a cross.
func _lay_fixed(piece: int, extra: Extra, posed: Transform2D) -> void:
	var share: float = _age[piece] / _life[piece]
	match extra.look:
		Look.GLINT, Look.SHEEN:
			if extra.points.is_empty():
				var glint: Vector2 = extra.at.lerp(extra.to, share).round() + MIDDLE
				_put((posed * glint).floor(), Color.WHITE)
			else:
				_lay_run(extra, share, posed)
		Look.DOT, Look.SPIRIT:
			_lay_orbit(piece, extra, posed)
		Look.CROSS:
			var opened: float = sin(share * PI)
			var centre: Vector2 = (posed * (_at[piece] + MIDDLE)).floor()
			_put(centre, Color.WHITE)
			if opened > CROSS_OPEN:
				var reach: int = 2 if opened > CROSS_WIDE else 1
				for arm: Vector2 in CROSS_ARMS:
					for step: int in range(1, reach + 1):
						_put(centre + arm * step, _colour)


## Lays out a light running along its row's points, [param share] of the way: its head enters at the
## first and its tail leaves at the last. A glint is white and then hot, a sheen hot and then in the
## class's colour.
func _lay_run(extra: Extra, share: float, posed: Transform2D) -> void:
	var count: int = extra.points.size()
	var lead: int = floori(share * (count + extra.tail - 1))
	var glint: bool = extra.look == Look.GLINT
	for link: int in extra.tail:
		var at: int = lead - link
		if at < 0 or at >= count:
			continue
		var colour: Color = _hot if glint or link == 0 else _colour
		if glint and link == 0:
			colour = Color.WHITE
		_put((posed * (extra.points[at] + MIDDLE)).floor(), colour)


## Lays out a piece of an orbiting row: a dot, or a spirit with its tail.
func _lay_orbit(piece: int, extra: Extra, posed: Transform2D) -> void:
	var member: int = _member_of[piece]
	var centre: Vector2 = posed * (extra.at + MIDDLE)
	var lift: float = extra.wobble * sin(1.3 * _clock + member)
	for link: int in extra.tail:
		var turn: float = _clock * extra.pace + member * extra.gap - link * extra.tail_gap
		var spot := Vector2(cos(turn) * extra.radius.x * _facing, sin(turn) * extra.radius.y + lift)
		var colour: Color = _hot
		if extra.look == Look.DOT and member % 2 == 1:
			colour = _colour
		elif extra.look == Look.SPIRIT and link > 0:
			colour = _dim if link == extra.tail - 1 else _colour
		_put((centre + spot).floor(), colour)


## Lays out a loose piece of more than one pixel, or that sways, [param share] of the way through
## its life: a note, smoke, cold air, a leaf, a shard or a ray.
func _lay_loose(piece: int, extra: Extra, share: float) -> void:
	var at: Vector2 = _at[piece]
	var age: float = _age[piece]
	match extra.look:
		Look.SMOKE:
			var curl: float = sin(age * 3.0 + _seed[piece]) * (1.0 + age * 2.0)
			_put(Vector2(at.x + curl, at.y).floor(), _colour if share < 0.5 else _dim)
		Look.COLD:
			var rolls: float = sin(age * 3.0 + _seed[piece]) * 1.2
			var wisp: Vector2 = Vector2(at.x + rolls, at.y).floor()
			for step: int in COLD_LENGTH - floori(share * COLD_LENGTH):
				var sunk := Vector2(-step * _facing, floorf(step * 0.4))
				_put(wisp + sunk, _colour if share + step * 0.2 < 0.3 else _dim)
		Look.LEAF:
			var turn: float = age * LEAF_PACE + _seed[piece]
			var tip: Vector2 = Vector2(at.x + sin(turn) * LEAF_SWAY, at.y).floor()
			var leaf: Color = _hot if _seed[piece] < extra.hot * TAU else _colour
			_put(tip, leaf)
			_put(tip + Vector2(1.0 if cos(turn) > 0.0 else -1.0, -1.0), leaf)
		Look.SHARD:
			var corner: Vector2 = at.floor()
			_put(corner, _dim)
			if share < 0.5:
				for step: Vector2 in SHARD_REST:
					_put(corner + step, _dim)
		Look.NOTE:
			var foot: Vector2 = Vector2(at.x + sin(age * 5.0 + _seed[piece]) * 2.0, at.y).round()
			for index: int in NOTE.size():
				_put(foot + NOTE[index], _hot if index >= NOTE_FLAG else _colour)
		Look.RAY:
			var way := Vector2(cos(RAY_ANGLE) * _facing, sin(RAY_ANGLE))
			var ray: Color = Color.WHITE if share < 0.4 else _colour
			for step: int in roundi(RAY_LENGTH * (1.0 - share)) + 1:
				_put((at + way * step).floor(), ray)


## The pixel at canvas point [param point] of [param piece]'s part, posed as drawn.
func _on_part(piece: int, point: Vector2) -> Vector2:
	return (_pose_of(_row_of[piece]) * (point + MIDDLE)).floor()


## The first pixel [param piece] draws now.
func _first_pixel(piece: int) -> Vector2:
	var extra: Extra = _rows[_row_of[piece]]
	match extra.how:
		How.RUN:
			var share: float = _age[piece] / _life[piece]
			if extra.points.is_empty():
				return _on_part(piece, extra.at.lerp(extra.to, share).round())
			var last: int = extra.points.size() - 1
			return _on_part(piece, extra.points[mini(roundi(share * last), last)])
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
