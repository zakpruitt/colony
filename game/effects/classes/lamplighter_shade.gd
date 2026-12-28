class_name LamplighterShade
extends RefCounted
## The shadow of an enemy that stands up behind it and holds it by the arms: the figure's own
## outline in black with its edges lit, risen off the floor where the light threw it and taller than
## its owner ([method stand]), and two arms that reach down round that from its shoulders
## ([method hold]).

## Its parts hang here on a monster's sprite.
const RIG: NodePath = ^"Mirror/Rig"
## How far behind its owner it stands, how much wider it is, and how many pixels it looks over it;
## how many times as tall it is at least and at most.
const OFF: float = 4.0
const WIDER: float = 1.12
const LOOKS_OVER: float = 11.0
const TALLER: Vector2 = Vector2(1.25, 1.75)
## Thrown along the floor: how far it lies over for each pixel of its height, and how flat.
const THROWN: float = 1.3
const FLAT: float = 0.12
## Edge pixels as far apart as this are of two parts, with no line between them.
const GAP: float = 6.0
## An arm: how thick it is on a figure how wide to either side, from what share of the shadow's
## height, how far outside its owner, and how far in it reaches.
const THICK: Vector2i = Vector2i(3, 5)
const PER_THICK: float = 5.0
const SHOULDER: float = 0.72
const OUTSIDE: float = 2.0
const REACHES: float = 0.45

## Where an edge is in this frame.
var _edge := PackedVector2Array()


## Draws the shadow of [param sprite] on [param canvas], [param up] of the way from lying on the
## floor to standing. [param away] is the way it is thrown, and [param lit] the colour of its edges.
func stand(
	canvas: DrawerCanvas, sprite: CharacterSprite, up: float, away: float, lit: Color
) -> void:
	var feet: Vector2 = sprite.position
	var tall: float = lerpf(FLAT, _taller(_height(sprite)), up)
	var leans: float = -away * (1.0 - up) * THROWN
	var stands := Transform2D(
		Vector2(WIDER, 0.0), Vector2(leans, tall), feet + Vector2(away * OFF, 0.0)
	)
	stands = stands.translated_local(-feet)
	var here: Vector2 = sprite.position - sprite.global_position
	var rig: Node = sprite.get_node(RIG)
	for index: int in rig.get_child_count():
		var part := rig.get_child(index) as Sprite2D
		if part != null and part.is_visible_in_tree() and part.texture != null:
			canvas.draw_set_transform_matrix(stands * part.global_transform.translated(here))
			canvas.draw_texture(part.texture, part.offset, canvas.dark)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	for side: int in 2:
		var edge: PackedVector2Array = body.edge_of(sprite, side == 1)
		_edge.resize(edge.size())
		body.bring_to_world(sprite, edge, _edge)
		_trace(canvas, stands, lit)


## Draws the edge that was read last where [param stands] takes it, over the floor.
func _trace(canvas: DrawerCanvas, stands: Transform2D, lit: Color) -> void:
	var under: float = canvas.floor_row() - 1.0
	var had := Vector2.INF
	for spot: Vector2 in _edge:
		var at: Vector2 = stands * spot
		if at.y > under:
			return
		if had.distance_to(at) < GAP:
			canvas.line(had, at, lit)
		else:
			canvas.px(at, lit)
		had = at


## Draws its arms round [param sprite] on [param canvas], [param share] of the way to its owner's
## arms. That one's middle is at [param middle], and it is [param half] wide to either side.
static func hold(
	canvas: DrawerCanvas,
	sprite: CharacterSprite,
	middle: Vector2,
	half: float,
	share: float,
	lit: Color
) -> void:
	var tall: float = _height(sprite)
	tall *= _taller(tall)
	var thick: int = clampi(roundi(half / PER_THICK), THICK.x, THICK.y)
	for side: int in 2:
		var way: float = -1.0 if side == 0 else 1.0
		var shoulder := Vector2(middle.x + way * (half + OUTSIDE), sprite.position.y)
		shoulder.y -= tall * SHOULDER
		var hand: Vector2 = shoulder.lerp(middle + Vector2(way * half * REACHES, 0.0), share)
		_arm(canvas, Vector2i(shoulder.round()), Vector2i(hand.round()), thick, lit)
		for finger: int in 3:
			var tip: Vector2 = hand + Vector2(-way * (2 - absi(finger - 1)), finger * 2 - 1)
			canvas.px(tip, canvas.dark)
			canvas.px(tip + Vector2(-way, 0.0), lit)


## An arm from [param from] to [param to], [param thick] pixels thick and black between two edges in
## [param lit]: laid a column at a time, as far down as it goes in that.
static func _arm(
	canvas: DrawerCanvas, from: Vector2i, to: Vector2i, thick: int, lit: Color
) -> void:
	var wide: int = maxi(absi(to.x - from.x), 1)
	for column: int in absi(to.x - from.x) + 1:
		var x: int = from.x + column * signi(to.x - from.x)
		var enters: float = lerpf(from.y, to.y, clampf((column - 0.5) / wide, 0.0, 1.0))
		var leaves: float = lerpf(from.y, to.y, clampf((column + 0.5) / wide, 0.0, 1.0))
		var top: int = roundi(minf(enters, leaves))
		var rows: int = maxi(roundi(maxf(enters, leaves)) - top, 1)
		canvas.px_rect(Rect2i(x, top - 1, 1, 1), lit)
		canvas.px_rect(Rect2i(x, top, 1, thick), canvas.dark)
		canvas.px_rect(Rect2i(x, top + thick, 1, rows), lit)


## How many times as tall as a figure [param height] pixels high its shadow is.
static func _taller(height: float) -> float:
	return clampf(1.0 + LOOKS_OVER / height, TALLER.x, TALLER.y)


static func _height(sprite: CharacterSprite) -> float:
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	return maxf(sprite.position.y - body.top_of(sprite).y, 1.0)
