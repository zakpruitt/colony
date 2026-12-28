class_name ShepherdCompanion
extends HeroCompanion
## The Shepherd's lamb: the sheet's `pet`, on legs that move. It stands behind its hero and hops
## twice in a row every few seconds, runs when its hero walks, and lies down when it falls, out of
## the way of its hero's back, at its head. It blinks as its hero does.

enum Stance { STANDING, GATHERED, STRETCHED, LYING }

const PART: StringName = &"pet"
## On the part's canvas: its body, its two legs, and where its nose is.
const BODY: Rect2 = Rect2(0, 25, 9, 5)
const HIND_LEG: Rect2 = Rect2(1, 30, 1, 2)
const FORE_LEG: Rect2 = Rect2(4, 30, 1, 2)
const NOSE: Vector2 = Vector2(8.5, 27.5)
## Of its body, the head and the rest: apart only when it puts its head down.
const HEAD: Rect2 = Rect2(6, 25, 3, 5)
const TRUNK: Rect2 = Rect2(0, 25, 6, 5)
## The pair of hops: the seconds from one to the next, when in them it comes, and how long and how
## high each hop is.
const HOPS_EVERY: float = 5.0
const HOPS_AT: float = 3.0
const HOP_SECONDS: float = 0.35
const HOP_HEIGHT: float = 5.0
## Bounds a second as it runs, how high each is, and the height its legs are stretched from.
const BOUNDS_PER_SECOND: float = 5.0
const BOUND_HEIGHT: float = 4.0
const STRETCHED_FROM: float = 2.0
## How many pixels it runs back from under a hero falling onto it.
const ASIDE: float = 26.0
## Seconds after its hero's fall it lies down, when the hero has not toppled over by then; and how
## far over a hero is on its back, the sine of its turn, which a node keeps only so exactly.
const LIES_AFTER: float = 0.2
const TOPPLED: float = 0.999

## Per rimmed texture of the part, the lamb's picture with its eyes open and with them shut.
static var _pictures: Dictionary[Texture2D, Array] = {}

## How it holds its legs, and how many whole pixels over the floor it is.
var stance: Stance = Stance.STANDING
var lift: float = 0.0

## The sheet's part, which holds the picture drawn now, of the part's whole canvas.
var _lamb: Sprite2D
var _open: Texture2D
var _shut: Texture2D
var _blinking: bool = false
## Pixels it stands further back than its place.
var _aside: float = 0.0
## Seconds into its bound: it lands before it stands still.
var _bound: float = 0.0
var _fell_for: float = 0.0


func dress(textures: Dictionary[StringName, Texture2D]) -> void:
	super(textures)
	var pair: Array = _pictures_of(textures.get(PART, null) as AtlasTexture)
	if pair.is_empty():
		return
	_open = pair[0]
	_shut = pair[1]
	blink(_blinking)


func blink(shut: bool) -> void:
	_blinking = shut
	if _lamb == null:
		return
	_lamb.texture = _shut if shut else _open
	queue_redraw()


## Draws it on [param canvas] holding its legs as [param pose_held] and its head [param nods] pixels
## down, its hero's feet at [param feet] when it stands in its place, as it draws itself.
func draw_on(canvas: CanvasItem, pose_held: Stance, feet: Vector2, nods: int = 0) -> void:
	if _lamb == null or _lamb.texture == null:
		return
	var corner: Vector2 = feet - Vector2(_sheet.pivot)
	var sunk := Vector2.ZERO
	if pose_held == Stance.LYING:
		sunk.y = HIND_LEG.size.y  # its legs are under it
	else:
		var spread: float = 0.0
		if pose_held == Stance.STRETCHED:
			spread = 1.0
		elif pose_held == Stance.GATHERED:
			spread = -1.0
		_draw_piece(canvas, HIND_LEG, corner + Vector2(-spread, 0.0))
		_draw_piece(canvas, FORE_LEG, corner + Vector2(spread, 0.0))
	if nods == 0:
		_draw_piece(canvas, BODY, corner + sunk)
		return
	_draw_piece(canvas, HEAD, corner + sunk + Vector2(0.0, nods))
	_draw_piece(canvas, TRUNK, corner + sunk)


## Its nose from its hero's feet, as it stands in its place.
func nose() -> Vector2:
	return NOSE - Vector2(_sheet.pivot)


func _begin() -> void:
	_lamb = _take_part(PART)


func _move(delta: float) -> void:
	_stand(self)
	var over: float = absf(sin(_sprite.rotation))
	_fell_for = _fell_for + delta if _fallen else 0.0
	var held: Stance = Stance.STANDING
	var high: float = 0.0
	var toppling: bool = over > 0.0 and over < TOPPLED
	if over >= TOPPLED or (_fell_for >= LIES_AFTER and not toppling):
		held = Stance.LYING
		_bound = 0.0
	elif toppling or _walking > 0.0 or _bound > 0.0:
		var before: float = _bound
		_bound = fposmod(_bound + delta * BOUNDS_PER_SECOND, 1.0)
		if _bound < before and not toppling and _walking <= 0.0:
			_bound = 0.0  # landed, with nowhere to run
		else:
			high = roundf(BOUND_HEIGHT * sin(PI * _bound))
			held = Stance.STRETCHED if high >= STRETCHED_FROM else Stance.GATHERED
	else:
		high = roundf(HOP_HEIGHT * _hop_share())
	_show(held, high, roundf(ASIDE * over))


## How high in its hop it is, from 0 to 1.
func _hop_share() -> float:
	var into: float = (fposmod(clock, HOPS_EVERY) - HOPS_AT) / HOP_SECONDS
	if into <= 0.0 or into >= 2.0:
		return 0.0
	var share: float = fposmod(into, 1.0)
	return 4.0 * share * (1.0 - share)


func _show(held: Stance, high: float, aside: float) -> void:
	if held == stance and high == lift and aside == _aside:
		return
	stance = held
	lift = high
	_aside = aside
	queue_redraw()


func head() -> Vector2:
	return nose() - Vector2(_aside, lift)


func _draw() -> void:
	draw_on(self, stance, Vector2(-_aside, -lift))


## Draws [param piece] of the part's canvas with the canvas's corner at [param corner].
func _draw_piece(canvas: CanvasItem, piece: Rect2, corner: Vector2) -> void:
	canvas.draw_texture_rect_region(
		_lamb.texture, Rect2(corner + piece.position, piece.size), piece
	)


## The lamb's two pictures cut from [param rimmed], its part as the figure's parts are lit: its eyes
## open and shut. Made once for each; empty for no picture.
func _pictures_of(rimmed: AtlasTexture) -> Array:
	if rimmed == null:
		return []
	if _pictures.has(rimmed):
		return _pictures[rimmed]
	var pair: Array = []
	var sheet: Image = SpriteBounds.image_of(rimmed.atlas)
	if sheet != null:
		var picture: Image = sheet.get_region(Rect2i(rimmed.region))
		picture.convert(Image.FORMAT_RGBA8)
		pair.append(ImageTexture.create_from_image(picture))
		for eye: Vector2i in _sheet.eyes(PART):
			picture.set_pixelv(eye, Deepglow.colour(&"fill"))
		pair.append(ImageTexture.create_from_image(picture))
	_pictures[rimmed] = pair
	return pair
