class_name AmbienceBuried
extends RefCounted
## What lies in the earth of one level: stones, bones, shells and ore, and near the surface roots,
## each in a tile with earth all round it. [AmbienceLevel] draws them and makes the ore glint.

## The earth is cut into cells this many tiles wide and tall, and each holds at most one buried
## thing, so they are spread evenly: about one per 40 buried tiles, and between one per 30 and
## one per 60.
const DETAIL_CELL: Vector2i = Vector2i(10, 8)
## Tries at finding a buried tile in a cell before leaving it empty.
const DETAIL_TRIES: int = 8
## At depth 1, roots grow in this many rows under the surface.
const ROOT_ROWS: int = 5
## What each stratum holds, in [constant LabyrinthTiles.STRATA] order; repeats weigh more.
const BURIED_KINDS: Array = [
	[&"stone_0", &"stone_1", &"stone_0", &"bone", &"worm", &"ore_copper", &"stone_1"],
	[&"stone_0", &"stone_1", &"bone", &"shell", &"skull", &"ore_copper", &"ore_iron"],
	[&"stone_0", &"stone_1", &"fish", &"shell", &"skull", &"ore_iron", &"ore_gold"],
	[&"stone_1", &"fish", &"skull", &"crystal_ore", &"gem", &"ore_gold", &"crystal_ore"],
]
const ROOTS: Array[StringName] = [&"root_0", &"root_1"]
## Buried things that glint now and then.
const ORES: Array[StringName] = [&"ore_copper", &"ore_iron", &"ore_gold", &"crystal_ore", &"gem"]


## What is buried round the open tiles [param map] of the level at [param depth], in look
## [param band], by world tile, rolled from [param level_seed].
static func place(
	map: AmbienceOpenMap, band: int, depth: int, level_seed: int
) -> Dictionary[Vector2i, StringName]:
	var details: Dictionary[Vector2i, StringName] = {}
	var top: int = map.top()
	var kinds: Array = BURIED_KINDS[band]
	for cell_y: int in range(0, map.rows(), DETAIL_CELL.y):
		for cell_x: int in range(0, Labyrinth.LEVEL_WIDTH, DETAIL_CELL.x):
			for attempt: int in DETAIL_TRIES:
				var roll: int = AmbienceLevel.mix(
					AmbienceLevel.mix(AmbienceLevel.mix(level_seed, 20 + attempt), cell_x), cell_y
				)
				var tile := Vector2i(
					cell_x + roll % DETAIL_CELL.x, top + cell_y + (roll >> 8) % DETAIL_CELL.y
				)
				if tile.x >= Labyrinth.LEVEL_WIDTH or not map.is_buried(tile):
					continue
				var kind: StringName = kinds[(roll >> 16) % kinds.size()]
				if depth == 1 and tile.y < ROOT_ROWS and (roll >> 20) % 4 != 0:
					kind = ROOTS[(roll >> 24) % ROOTS.size()]
				details[tile] = kind
				break
	return details
