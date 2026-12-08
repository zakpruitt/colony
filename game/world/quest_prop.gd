class_name QuestProp
extends RefCounted
## One quest's prop on show, waiting or done: the record [QuestProps] keeps of it, handed out by
## [method QuestProps.at], and the answers to what it shows and where it stands. A place with no
## prop is answered by one prop the props share, which says so: no sprite, no part, not done,
## nothing glinting, and the spot [method QuestProps.spot_in] works out for its place.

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

## Where it stands, as Vector2i(depth, chamber index): set as it is made, and for the prop of a
## place with none by [QuestProps] as it is asked.
var _key: Vector2i = Vector2i(0, -1)
var _world: World
## The props' spots, by place, shared by reference with [QuestProps]: cleared with the props,
## never reassigned.
var _spots: Dictionary[Vector2i, Vector2]
var _glints: PropGlints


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
