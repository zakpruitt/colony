class_name AmbienceWays
extends RefCounted
## What stands and hangs in the tunnels between a level's rooms: small things of the area, a few
## steps apart, clear of ladders, doorways and gates. None is in a room, so none has a lamp to
## wait for and none gives light.

const TILE: int = LabyrinthView.TILE
## Columns from one place a thing may be to the next, and the chance in a hundred it is taken.
const EVERY: int = 3
const PERCENT: int = 70
## Pixels of a hanging thing sunk into the ragged ceiling, and of a puddle into the floor.
const HUNG: float = 2.0
const SUNK: float = 2.0
const SALT: int = 7000

## For each look of earth, in [constant LabyrinthTiles.STRATA] order, the things its tunnels
## hold: the kind, the sheet, the part, whether it hangs, and whether it shines on its own.
const TABLE: Array[Array] = [
	[
		[&"mushroom", "mushroom", "brown", false, false],
		[&"roots", "roots", "short", true, false],
		[&"mushroom", "mushroom", "red", false, false],
		[&"stalagmite", "stalagmite", "loam_small", false, false],
		[&"puddle", "puddle", "water", false, false],
		[&"roots", "roots", "fork", true, false],
	],
	[
		[&"pot", "urn", "pot", false, false],
		[&"stalagmite", "stalagmite", "clay_small", false, false],
		[&"crate", "crate", "broken", false, false],
		[&"bones", "bones", "pile", false, false],
		[&"puddle", "puddle", "water", false, false],
	],
	[
		[&"skull", "bones", "skull", false, false],
		[&"bones", "bones", "pile", false, false],
		[&"alcove", "crypt", "alcove_candle", false, false],
		[&"alcove", "crypt", "alcove_candle", false, false],
		[&"alcove", "crypt", "alcove_skull", false, false],
	],
	[
		[&"crystal", "crystal", "cyan", false, false],
		[&"stalagmite", "stalagmite", "deep_small", false, false],
		[&"stalactite", "stalactite", "deep_short", true, false],
		[&"glow_mushroom", "mushroom", "glow_cyan", false, true],
		[&"stalactite", "stalactite", "deep_mid", true, false],
	],
]


## The things in the tunnels of [param level]'s route, drawn as [param view] draws it with look
## [param band], rolled from [param level_seed].
static func things(
	view: LabyrinthView, level: LabyrinthLevel, band: int, level_seed: int
) -> Array[AmbienceProp]:
	var held: Array[Rect2] = kept(view, level)
	var found: Array[AmbienceProp] = []
	for tunnel: Rect2i in level.tunnels:
		for x: int in range(tunnel.position.x + 1, tunnel.end.x - 1, EVERY):
			var roll: int = AmbienceLevel.mix(
				AmbienceLevel.mix(level_seed, SALT + tunnel.position.y), x
			)
			if roll % 100 >= PERCENT:
				continue
			var thing: AmbienceProp = _thing(TABLE[band], roll >> 8, x, tunnel)
			var clear: bool = true
			for box: Rect2 in held:
				clear = clear and not box.intersects(thing.rect)
			if clear:
				found.append(thing)
	return found


static func _thing(rows: Array, roll: int, x: int, tunnel: Rect2i) -> AmbienceProp:
	var row: Array = rows[roll % rows.size()]
	var kind: StringName = row[0]
	var sheet_name: String = row[1]
	var part: String = row[2]
	var hangs: bool = row[3]
	var shines: bool = row[4]
	var sheet: PixelSheet = PixelSheet.load_sheet(AmbienceLevel.DIR + sheet_name + ".png")
	var picture: AtlasTexture = sheet.part(StringName(part))
	var size := Vector2(sheet.size)
	var floor_px: float = tunnel.end.y * TILE
	var at := Vector2(x * TILE + floorf((TILE - size.x) * 0.5) + (roll >> 6) % 5 - 2, 0.0)
	var anchor: AmbienceProp.Anchor = AmbienceProp.Anchor.FLOOR
	if hangs:
		anchor = AmbienceProp.Anchor.CEILING
		at.y = tunnel.position.y * TILE - HUNG
	elif kind == &"alcove":
		anchor = AmbienceProp.Anchor.BACK
		at.y = floor_px - (AmbienceLevel.TORCH_ROWS_ABOVE_FLOOR + 1) * TILE
	else:
		at.y = floor_px - size.y + (SUNK if kind == &"puddle" else 0.0)
	var box: Rect2i = SpriteBounds.opaque(picture)
	var thing := AmbienceProp.new(
		kind, -1, Rect2(at + Vector2(box.position), Vector2(box.size)), anchor
	)
	thing.drawn_at = at
	thing.decor = true
	if shines:
		thing.frames.append(picture)
	else:
		thing.texture = picture
	return thing


## What nothing in a tunnel may meet, nor the work on any wall: the level's ladders and four rows
## over each, its doorways and the gates of its side paths, in world pixels.
static func kept(view: LabyrinthView, level: LabyrinthLevel) -> Array[Rect2]:
	var held: Array[Rect2] = []
	for ladder: Rect2i in level.ladders + level.side_ladders():
		var reach: Rect2i = ladder.grow_individual(0, 4, 0, 0)
		held.append(Rect2(reach.position * TILE, reach.size * TILE))
	held.append_array(view.doorways(level.depth))
	for path: SidePath in level.side_paths:
		var gate: Vector2 = WorldPlaces.feet(path.course.point_at(path.gate_at))
		held.append(Rect2(gate - Vector2(TILE, TILE * 3), Vector2(TILE * 2, TILE * 3)))
	return held
