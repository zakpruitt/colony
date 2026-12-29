class_name ShepherdLamb
extends Node2D
## The Shepherd's lamb out of its place, on a canvas of its own in its hero's light: the ordinary
## strike has one that it butts with, and the drawer one that its looks send on errands. Whoever
## runs it asks for the companion in every frame in which it does ([method HeroCompanion.take]),
## and says each time how it holds itself and where its nose is ([method put]). It is drawn anew
## only when it holds its legs or its head another way, and moves with its canvas until then.

## How far its nose is ahead of the middle of it, about which it turns round.
const NOSE_AHEAD: float = 4.0
## Its bounds at a run and at a trot: how long each is, in pixels, and how high.
const RUNS: Vector2 = Vector2(22, 4)
const TROTS: Vector2 = Vector2(13, 2)
## The dust it kicks up: the flecks as it sets off at a run and as it begins any other bound; from
## how far behind its nose, and how they fly and fall.
const DUST: int = 6
const DUST_BOUND: int = 4
const HIND: float = 7.0
const DUST_AWAY: Vector2 = Vector2(6.0, 34.0)
const DUST_UP: Vector2 = Vector2(18.0, 54.0)
const DUST_LIFE: Vector2 = Vector2(0.3, 0.6)
const DUST_FALL: float = 120.0

## The colours of the ground it kicks up, by the area's id: worked out once for the game.
static var _grounds: Dictionary[StringName, PackedColorArray] = {}

## 1 when it looks right, -1 left, and how it holds its legs.
var looks: float = 1.0
var stance: ShepherdCompanion.Stance = ShepherdCompanion.Stance.STANDING
## Where its nose is from its hero's feet, as it stands in its place.
var nose: Vector2 = Vector2.ZERO
## Where its nose is in the world.
var at: Vector2 = Vector2.ZERO
## The colours of its dust; none for those of the ground it is on.
var dust := PackedColorArray()

var _by: DrawerCanvas
var _hero: int = -1
## How far down its head is, and how it holds its legs and its head in the picture its canvas has.
var _nods: int = 0
var _drawn: Vector2i = Vector2i.ZERO
## How many bounds of the run it is on it has begun.
var _begun: int = 0
## Whether it has been put anywhere since the last frame ended.
var _is_put: bool = false


## Call once, as [param canvas] is set up: it is drawn behind what that draws, by [param painter]
## ([method paint]), and its dust is sparks of that canvas.
func stand_by(canvas: DrawerCanvas, painter: Callable = paint) -> void:
	_by = canvas
	draw.connect(painter)
	name = "Lamb"
	show_behind_parent = true
	visibility_layer = canvas.visibility_layer
	visible = false
	canvas.add_child(self)
	if not _grounds.is_empty():
		return
	for area: StringName in Content.area_ids():
		var ground: PackedColorArray = []
		for named: StringName in AmbienceAir.TABLE[ZoneLook.of(area, 1).band][AmbienceAir.GROUND]:
			ground.append(Deepglow.colour(named))
		_grounds[area] = ground


## It is the lamb of [param sprite], a Shepherd with the id [param id], from now on.
func leave(id: int, sprite: CharacterSprite) -> void:
	_hero = id
	material = sprite.look.figure
	nose = (sprite.companion as ShepherdCompanion).nose()
	_drawn.x = -1
	set_off()


## The next bound is the first of a run.
func set_off() -> void:
	_begun = 0


## How high it is [param gone] bounds into its run, each [param height] high. It holds its legs so
## until it is put somewhere, and kicks up the ground as it begins a bound, behind its nose at
## [param from] on the floor: [param first] flecks for the first of them.
func bound(from: Vector2, gone: float, height: float, first: int = DUST_BOUND) -> float:
	var lifted: float = roundf(height * sin(PI * fposmod(gone, 1.0)))
	stance = ShepherdCompanion.Stance.GATHERED
	if lifted >= ceilf(height * 0.5):
		stance = ShepherdCompanion.Stance.STRETCHED
	if gone >= _begun:
		_kick(from, first if _begun == 0 else DUST_BOUND)
		_begun = floori(gone) + 1
	return lifted


## Its nose is at [param nose_at] in this frame, and its head [param nods] pixels down.
func put(nose_at: Vector2, nods: int = 0) -> void:
	at = nose_at
	_nods = nods
	_is_put = true
	visible = true
	position = (nose_at - Vector2(looks * nose.x, nose.y)).round()
	scale.x = looks
	var held := Vector2i(stance, nods)
	if held != _drawn:
		_drawn = held
		queue_redraw()


## A frame is over: it is seen in the next one only if it is put somewhere again.
func end_frame() -> void:
	if not _is_put and visible:
		visible = false
	_is_put = false


## Kicks up [param count] flecks of the ground behind it, one in two of them two pixels wide.
func _kick(from: Vector2, count: int) -> void:
	var stage: World = _by.world()
	var rng: RandomNumberGenerator = _by.rng()
	var ground: PackedColorArray = dust
	if ground.is_empty():
		ground = _grounds[stage.labyrinth_view.area]
	for i: int in count:
		var away: float = rng.randf_range(DUST_AWAY.x, DUST_AWAY.y)
		var flung := Vector2(-looks * away, -rng.randf_range(DUST_UP.x, DUST_UP.y))
		var tint: Color = ground[i % ground.size()]
		var spot := Vector2(from.x - looks * HIND, from.y)
		var life: float = rng.randf_range(DUST_LIFE.x, DUST_LIFE.y)
		for wide: int in 1 + i % 2:
			_by.spark(spot + Vector2(wide, 0.0), flung, tint, life, DUST_FALL)


## Paints it as it holds itself, whenever its canvas is drawn.
func paint() -> void:
	var sprite: CharacterSprite = _by.world().character(_hero)
	if sprite != null and sprite.companion != null:
		(sprite.companion as ShepherdCompanion).draw_on(self, stance, Vector2.ZERO, _nods)
