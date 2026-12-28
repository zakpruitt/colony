class_name CharmerCompanion
extends HeroCompanion
## The Charmer's scarf, which is a snake: it lies over the hood, looks out over its hero's head and
## trails behind as a ribbon does. Its head sways, looks back now and then and flicks its tongue,
## and bands of its colour run along it to the tail. It lies still while its hero lies fallen.
##
## The head and the neck, as far as where the tail hangs from, are in the pixels of the hero's head,
## and over it; the tail is in those of its [HeroChain], behind every hero as a ribbon is.

const HEAD: StringName = &"head"
## The hood's pixels the neck goes over, from where the tail hangs to the last before its head, and
## where, from the head's own pixel, it comes in.
const OVER: Array[Vector2] = [
	Vector2(6, 17), Vector2(5, 13), Vector2(6, 8), Vector2(9, 3), Vector2(13, 1)
]
const NAPE: Vector2 = Vector2(-3, -2)
## Where its head is at rest, how far it sways, across and up, at how many radians a second, and
## where on that it starts.
const REST: Vector2 = Vector2(21.0, 2.5)
const SWAY: Vector2 = Vector2(1.3, 1.2)
const SWAY_PACE: Vector2 = Vector2(1.2, 1.9)
const SWAY_FROM: Vector2 = Vector2(0.0, 1.0)
## Seconds from one look back to the next, and when in them it looks back and ahead again.
const LOOKS_EVERY: float = 7.0
const LOOKS_BACK: float = 4.6
const LOOKS_AHEAD: float = 6.0
## Seconds from one flick of its tongue to the next, how long one is, and how long the fork stays up
## or down in it.
const TONGUE_EVERY: float = 2.6
const TONGUE: float = 0.32
const FORK: float = 0.08
## How far the bands run a second, in pixels.
const BAND_PACE: float = 7.0
## The tail: its links, how long each is, how much lower than the one before it hangs, and how many
## times as high as cloth it swings.
const LINKS: int = 15
const LINK: float = 2.0
const HANG: float = 0.8
const SWING: float = 1.7
## The most pixels its neck and its tail have, and its body stretched out from where the tail hangs;
## and how far down the tail it is three pixels thick, and two.
const NECK_PIXELS: int = 40
const TAIL_PIXELS: int = 44
const STRETCHED: int = 150
const THICK: int = 14
const THIN: int = 27

## Its body over the hood and its head, in the pixels of the hero's head, and its tail, in its
## chain's.
var neck := PixelTube.new(NECK_PIXELS, -1, NECK_PIXELS, NECK_PIXELS)
var face := PixelInk.new()
var tail := PixelTube.new(TAIL_PIXELS, 1, THICK, THIN)
## Its body for whoever shows it stretched out ([method take_head]): painted as the rest is, and
## laid and drawn by them.
var stretched := PixelTube.new(STRETCHED, -1, STRETCHED, STRETCHED)
## The pixel of the hero's head that its own is at, and whether it looks back.
var at: Vector2 = Vector2.INF
var looking_back: bool = false
## True while somebody else shows its neck and its head ([method take_head]).
var headless: bool = false

var _on_head: Node2D
var _behind: Node2D
var _chain: HeroChain
var _line: PackedVector2Array = []
## Seconds it has been awake: they stand still while its hero lies fallen.
var _awake: float = 0.0
## Where on its wave the tail starts, in radians.
var _wave: float = 0.0
## Its tongue: 0 in, 1 out with its fork down, 2 with it up.
var _tongue: int = 0
## The colours of its edges and its upper edges, as last painted.
var _edge: Color = Color.TRANSPARENT
var _lit: Color = Color.TRANSPARENT


func head() -> Vector2:
	return _spot_on(HEAD, at)


## Somebody else shows its neck and its head in this frame, while its tail hangs where it does.
## Whoever does asks in every frame, as for all of it.
func take_head() -> void:
	_sprite.loans.ask_companion()
	if not headless:
		headless = true
		_see_ridden()


func give_back() -> void:
	super()
	if headless:
		headless = false
		_see_ridden()


## Its tail's links, as [HeroChain] has them.
func links() -> PackedVector2Array:
	return _chain.links


func dress(textures: Dictionary[StringName, Texture2D]) -> void:
	super(textures)
	if _lit != _rimmed(tone, _sprite.look.top):  # a pose is dressed too, in the same light
		_paint()


func dye(worn: DeepglowTone) -> void:
	super(worn)
	_paint()


func _begin() -> void:
	_awake = clock
	_wave = TAU * clock / SPREAD
	_chain = HeroChain.new(_sheet, LINKS, LINK, HANG)
	_line.append_array(OVER)
	_line.append_array([Vector2.ZERO, Vector2.ZERO])
	_on_head = _open_canvas(_draw_head, HEAD)
	_behind = _open_canvas(func() -> void: tail.draw_on(_behind))
	_paint()
	_look_about()


func _move(delta: float) -> void:
	if not down:
		_awake += delta
	_look_about()
	_trail(delta)


## Moves its head and its bands to where they are by now, and lays anew what of them has moved.
func _look_about() -> void:
	var swayed := Vector2(
		sin(SWAY_PACE.x * _awake + SWAY_FROM.x), sin(SWAY_PACE.y * _awake + SWAY_FROM.y)
	)
	var now: Vector2 = (REST + SWAY * swayed).round()
	var into: float = fposmod(_awake, LOOKS_EVERY)
	var back: bool = into > LOOKS_BACK and into < LOOKS_AHEAD
	into = fposmod(_awake, TONGUE_EVERY)
	var tongue: int = 0 if into >= TONGUE or down else 1 + (floori(into / FORK) + 1) % 2
	var step: int = floori(_awake * BAND_PACE) % PixelTube.EVERY
	if now == at and back == looking_back and tongue == _tongue and step == neck.step:
		return
	if now != at:
		_line[-2] = now + NAPE
		_line[-1] = now
		neck.lay(_line)
	if now != at or back != looking_back or tongue != _tongue:
		at = now
		looking_back = back
		_tongue = tongue
		_lay_face()
	neck.step = step
	tail.step = step
	_on_head.queue_redraw()


## Moves its tail on by [param delta] seconds, as [HeroCloth] moves a ribbon.
func _trail(delta: float) -> void:
	var part: Sprite2D = _parts[HEAD]
	var seen: Transform2D = _sprite.transform * _mirror.transform
	var hung: Vector2 = part.transform * (part.offset + OVER[0] + CENTRE)
	var zoom: float = HeroChain.zoom_of(_sprite)
	_chain.sway = 0.0 if down else SWING
	_chain.follow(
		_sprite, _mirror.scale.x < 0.0, seen * (_rig.transform * hung) / zoom, delta, _wave
	)
	tail.lay(_chain.links)
	var grid: Transform2D = (
		seen.affine_inverse() * Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2.ZERO)
	)
	if _behind.transform != grid:
		_behind.transform = grid
	if _behind.z_as_relative != _sprite.z_as_relative:
		_behind.z_as_relative = _sprite.z_as_relative  # false in the world, whose order a ribbon has
		_behind.z_index = 0 if _behind.z_as_relative else HeroCloth.Z
	_behind.queue_redraw()


func _draw_head() -> void:
	neck.draw_on(_on_head)
	face.draw_on(_on_head)


## Lays its head, turned the way it looks.
func _lay_face() -> void:
	face.clear()
	lay_head(face, at, looking_back)
	if _tongue > 0:
		var fork: int = -1 if _tongue == 2 else 0
		_put(face, at, looking_back, Rect2i(4, 0, 1, 1), tone.hot)
		_put(face, at, looking_back, Rect2i(5, fork, 1, 1), tone.hot)
		_put(face, at, looking_back, Rect2i(5, fork + 1, 1, 1), tone.colour)


## Lays a head of its in [param ink], its own pixel at [param spot], turned back with [param back]:
## black with the figure's rim, one eye in it. With [param bites] its jaws are open, a pixel each
## way, and a fang shows in each.
func lay_head(ink: PixelInk, spot: Vector2, back: bool, bites: bool = false) -> void:
	var fill: Color = Deepglow.colour(&"fill")
	var bone: Color = Deepglow.colour(&"bone")
	var gape: int = 1 if bites else 0
	_put(ink, spot, back, Rect2i(-1, -2 - gape, 4, 1), _lit)
	_put(ink, spot, back, Rect2i(-2, -1 - gape, 1, 1), _lit if back else fill)
	_put(ink, spot, back, Rect2i(-1, -1 - gape, 4, 1), fill)
	_put(ink, spot, back, Rect2i(0, -1 - gape, 1, 1), bone)
	_put(ink, spot, back, Rect2i(3, -1 - gape, 1, 1), _lit)
	_put(ink, spot, back, Rect2i(-2, 0, 1, 1), _edge)
	_put(ink, spot, back, Rect2i(-1, 1 + gape, 4, 1), _edge)
	if not bites:
		_put(ink, spot, back, Rect2i(-1, 0, 3, 1), fill)
		_put(ink, spot, back, Rect2i(2, 0, 1, 1), tone.dim)
		_put(ink, spot, back, Rect2i(3, 0, 1, 1), tone.colour)
		return
	_put(ink, spot, back, Rect2i(-1, 0, 2, 1), fill)
	_put(ink, spot, back, Rect2i(1, 0, 1, 1), tone.dim)
	for jaw: int in range(-1, 2, 2):
		_put(ink, spot, back, Rect2i(-1, jaw, 3, 1), fill)
		_put(ink, spot, back, Rect2i(2, jaw, 1, 1), tone.colour)
		_put(ink, spot, back, Rect2i(3, jaw, 1, 1), bone)


## Puts [param row], a row of a head's pixels from its own pixel at [param spot], toward its nose,
## in [param colour] into [param ink]; the other way with [param back].
static func _put(ink: PixelInk, spot: Vector2, back: bool, row: Rect2i, colour: Color) -> void:
	var from: int = -(row.end.x - 1) if back else row.position.x
	ink.run(spot + Vector2(from, row.position.y), row.size.x, colour)


## Shows [param canvas] when [param seen], but for its neck and head while somebody else does.
func _let_see(canvas: Node2D, seen: bool) -> void:
	super(canvas, seen and not (headless and canvas == _on_head))


## Paints it in the colours its hero wears, lit from above as its hero is.
func _paint() -> void:
	_edge = _rimmed(tone, Color.BLACK)
	_lit = _rimmed(tone, _sprite.look.top)
	for body: PixelTube in [neck, tail, stretched]:
		body.paint(tone, _edge, _lit)
	if at != Vector2.INF:
		_lay_face()
	for canvas: Node2D in _canvases:
		canvas.queue_redraw()
