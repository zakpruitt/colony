class_name QuestProp
extends RefCounted
## One quest's prop on show, waiting or done: the record [QuestProps] keeps of it, handed out by
## [method QuestProps.at], and the answers to what it shows and where it stands. A place with no
## prop is answered by one prop the props share, which says so: no sprite, no part, not done,
## nothing glinting, and the spot [method QuestProps.spot_in] works out for its place.

## The own pixels of each prop's texture asked for, by the texture and which way it faces.
static var _shapes: Dictionary[String, Array] = {}

## Its sprite while its quest waits; null once done, or with no prop.
var sprite: Sprite2D
## Its sprite, waiting or done.
var figure: Sprite2D
## The dressing round it, and the runes lit over a stone.
var dressed: Node2D
var runes: Sprite2D
## How it looks; null with no prop.
var looks: QuestLooks
## The part it shows now (&"locked", &"open", &"hurt", ...), or &"" with no prop.
var part: StringName = &""
## For a mended wanderer: seconds since it was mended, and the way it walks off (0: it
## does not).
var since: float = 0.0
var way: int = 0
## The left and right walls of the room's open floor, in world pixels.
var room: Vector2 = Vector2.ZERO
## The runes lit over a stone (0 to 4).
var runes_lit: int = 0
## Pixels from its feet to the top of its sheet.
var top: float = 0.0
## True while it stirs: its glint is held back, as it draws the eye itself.
var stirring: bool = false:
	set(value):
		stirring = value
		_glints.hush(_key, value)

## Where it stands, as Vector2i(depth, chamber index): set as it is made, and for the prop of a
## place with none by [QuestProps] as it is asked.
var _key: Vector2i = Vector2i(0, -1)
var _world: World
## The props' spots, by place, shared by reference with [QuestProps]: cleared with the props,
## never reassigned.
var _spots: Dictionary[Vector2i, Vector2]
var _glints: PropGlints
## Its own [method shape], once asked for.
var _shape: Array[PackedVector2Array] = []


func _init(
	key: Vector2i, world: World, spots: Dictionary[Vector2i, Vector2], glints: PropGlints
) -> void:
	_key = key
	_world = world
	_spots = spots
	_glints = glints


## True while it shows done (shown, but no longer waiting); the wanderer while it walks off.
func is_done() -> bool:
	return figure != null and sprite == null


## The rune overlay lit over a stone (&"rune_1" to &"rune_4"), or &"" with none.
func overlay() -> StringName:
	if runes == null or not runes.visible:
		return &""
	return QuestProps.RUNES[runes_lit - 1]


## The sprites of the dressing round it.
func dressing() -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	if dressed != null:
		for child: Node in dressed.get_children():
			found.append(child as Sprite2D)
	return found


## The sparkle part glinting on it now ([code]&"small"[/code] or [code]&"big"[/code]), or
## [code]&""[/code] when it has none: in the party's light, between two pulses, or with no prop.
func glint_part() -> StringName:
	return _glints.part(_key)


## True when it waits out of the party's light, so it carries a glint (which may be between two
## pulses).
func is_glinting() -> bool:
	return _glints.in_the_dark(sprite)


## Its top where it stands now (a done wanderer wherever it has walked), in world pixels;
## [constant Vector2.INF] with no prop. The wanderer speaks from there.
func head() -> Vector2:
	if not is_instance_valid(figure):
		return Vector2.INF
	return figure.position - Vector2(0.0, top)


## Where a quest's prop stands in its chamber, in world pixels ([method QuestProps.spot_in]),
## worked out once.
func spot() -> Vector2:
	if not _spots.has(_key):
		_spots[_key] = QuestProps.spot_in(_world.labyrinth_view, _key.x, _key.y)
	return _spots[_key]


## Shows [param state]'s part of its look.
func show_part(state: StringName) -> void:
	if part == state:
		return
	part = state
	figure.texture = QuestProps.sheet_of(looks.quest).part(looks.part_name(state))


## Lights [param count] of a stone's runes over it; nothing for a prop with none.
func light_runes(count: int) -> void:
	if runes == null:
		return
	runes.visible = count > 0
	if count > 0 and runes_lit != count:
		runes.texture = QuestProps.sheet_of(looks.quest).part(
			looks.part_name(QuestProps.RUNES[count - 1])
		)
	runes_lit = count


## Draws it [param by] pixels off its place, which stays where it is.
func shift(by: Vector2) -> void:
	figure.offset = (
		Vector2(0.0, -top) + Vector2(-QuestProps.sheet_of(looks.quest).pivot.x, 0.0) + by
	)


## Pixels from its foot to the top of what it draws as it waits.
func crown() -> float:
	return float(shape().size())


## The pixels it draws as it waits: for each row up from the floor, the runs of them from its
## foot, each its first pixel and the one past its last. Read from the sheet once a look, and kept,
## so asking again makes nothing.
func shape() -> Array[PackedVector2Array]:
	if not _shape.is_empty():
		return _shape
	var waiting: StringName = looks.part_name(QuestLooks.WAITING[looks.quest])
	var named: String = "%s/%s/%s" % [looks.quest, waiting, looks.mirrored]
	if not _shapes.has(named):
		_shapes[named] = _read_shape(QuestProps.sheet_of(looks.quest), waiting, looks.mirrored)
	_shape = _shapes[named]
	return _shape


static func _read_shape(
	sheet: PixelSheet, part_name: StringName, mirrored: bool
) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	var atlas: AtlasTexture = sheet.part(part_name)
	var image: Image = SpriteBounds.image_of(atlas.atlas)
	var box: Rect2i = SpriteBounds.opaque(atlas)
	var corner := Vector2i(atlas.region.position)
	for up: int in sheet.pivot.y - box.position.y + 1:
		var runs: PackedVector2Array = []
		var from: int = -1
		for x: int in sheet.size.x + 1:
			var column: int = sheet.size.x - 1 - x if mirrored else x
			var drawn: bool = (
				x < sheet.size.x
				and image.get_pixelv(corner + Vector2i(column, sheet.pivot.y - up)).a > 0.0
			)
			if drawn and from < 0:
				from = x
			elif not drawn and from >= 0:
				runs.append(Vector2(from - sheet.pivot.x, x - sheet.pivot.x))
				from = -1
		found.append(runs)
	return found
