class_name ShepherdPictures
extends RefCounted
## The small pictures the Shepherd's looks are made of, each a [ShepherdStamp] made once for the
## game: the sheep of all kinds, what they carry and leave, and what is worn by those it looks
## after. All look right; a pixel is written as [constant ShepherdStamp.PAINTS] says.

## A sheep without its legs: those are under it in one of the two pairs of rows after it, drawn
## together as it bounds and apart as it lands.
const SHEEP: Array[String] = [
	"...OO.OO.OO.....",
	"..O##O##O##O.o..",
	".O##m#m###m#O##.",
	"O###########W##o",
	"O###########oo..",
	"o###mmm###mmo...",
	".o#m###m#m#o....",
	"..oooooooooo....",
]
const LEGS_GATHERED: Array[String] = [
	"...mm...mm......",
	"....m..m........",
]
const LEGS_STRETCHED: Array[String] = [
	"..mm.....mm.....",
	".m.........m....",
]
## The ram, with its legs under it and out, and the dog as it runs, with them out, coming in and
## under it, and as it lies, and pricks up its ears.
const RAM: Array[String] = [
	"....mm..mm..mm...........",
	"..mm##mm##mm##mm.........",
	".m##############m.OOOO...",
	"m#m####m####m####O####O..",
	"m################O#OO#O..",
	"m###m####m####m##O#O##Om.",
	"m#################O##OO#m",
	".m###m####m####m###OO###m",
	".m################m##W##m",
	"..mm##mm####mm##mm.m####m",
	"....mm.mm..mm.mm....mmmm.",
	".....mm.m...m.mm.........",
	"......mm....mm...........",
]
const RAM_OUT: Array[String] = [
	"....mm..mm..mm...........",
	"..mm##mm##mm##mm.........",
	".m##############m.OOOO...",
	"m#m####m####m####O####O..",
	"m################O#OO#O..",
	"m###m####m####m##O#O##Om.",
	"m#################O##OO#m",
	".m###m####m####m###OO###m",
	".m################m##W##m",
	"..mm##mm####mm##mm.m####m",
	"..mmmm..mmmm..mmm...mmmm.",
	".mm.mm.........m.mm......",
	"mm...m..........m..mm....",
]
const DOG_OUT: Array[String] = [
	"...............mm.....",
	"mm............m##mm...",
	"m#mm.........m##W##mm.",
	".m##mmmmmmmmm##OO####m",
	"..mm##########OOO#mmm.",
	"....m########OOO#m....",
	"....m##mmmmm##O##m....",
	"..mm##m.....mm##mm....",
	".m##mm........mm##mm..",
	"mmmm............mmmmm.",
]
const DOG_COMES_IN: Array[String] = [
	"...............mm.....",
	"..............m##mm...",
	"mm...........m##W##mm.",
	"m##mmmmmmmmmm##OO####m",
	".mm###########OOO#mmm.",
	"...m#########OOO#m....",
	"...m##m##m#m##O#m.....",
	"...m#m.m#mm#m##m......",
	"....m#m.m#m.m##m......",
	".....mm.mmm..mm.......",
]
const DOG_IN: Array[String] = [
	"...............mm.....",
	"..............m##mm...",
	"mmm..........m##W##mm.",
	"m###mmmmmmmmm##OO####m",
	".mmm##########OOO#mmm.",
	"....m########OOO#m....",
	"....m##mm####mm#m.....",
	"...m##m.m#mm##mm......",
	"....m##m###mm##m......",
	".....mmmmm.mmmm.......",
]
const DOG_LIES: Array[String] = [
	"....................",
	"...........mm.mm....",
	"..........m##m##m...",
	"..........m##W###mm.",
	"....mmmm..m##OO####m",
	"..mm####mmm#OOO#mmm.",
	".m########m#OOO#m...",
	"m##########OOO##m...",
	"m##m#######OO###mmm.",
	"mm#m##mmmmm#######Om",
	".mmmmmm...mmmmmmmmmm",
]
const DOG_PRICKS: Array[String] = [
	"...........m...m....",
	"..........m#m.m#m...",
	"..........m##m##m...",
	"..........m##W###mm.",
	"....mmmm..m##OO####m",
	"..mm####mmm#OOO#mmm.",
	".m########m#OOO#m...",
	"m##########OOO##m...",
	"m##m#######OO###mmm.",
	"mm#m##mmmmm#######Om",
	".mmmmmm...mmmmmmmmmm",
]
const BOTTLE: Array[String] = [
	".OOO.",
	"..O..",
	".OOO.",
	"o###o",
	"oWWWo",
	"oWWWo",
	"oWWWo",
	"oWWWo",
	"oWWWo",
	"ooooo",
]
## What is left on the lip of somebody who drank from it: of plain milk, and of full cream.
const MOUSTACHE: Array[String] = [
	".WWWWW.",
	"W.....W",
]
const BIG_MOUSTACHE: Array[String] = [
	"W..WW.WW..W",
	".WWWW.WWWW.",
	"..WW...WW..",
]
## The arm of somebody that is stronger for a while, bent to show it: the right one.
const ARM: Array[String] = [
	"....oooo..",
	"...o#m##o.",
	"...o####o.",
	"....oo##o.",
	"......o#o.",
	".ooo..o##o",
	"o#mOo.o##o",
	"o##mOoo##o",
	"o########o",
	".o######o.",
	"..oooooo..",
]
const JUMPER: Array[String] = [
	"....OOOOO....",
	"..oo#####oo..",
	".o#omOmOmo#o.",
	"o#oo#####oo#o",
	"o#o.mOmOm.o#o",
	"OOO.o###o.OOO",
	"....OOOOO....",
]
const PUFF: Array[String] = [
	"..oo...",
	".o##oo.",
	"o##m##o",
	"o#m###o",
	".oo#oo.",
	"...o...",
]
const TUFT: Array[String] = [
	"..oo.",
	".o##o",
	"o#m#o",
	"o##o.",
	".oo..",
]
## The dust round two that hit each other, as it rolls.
const SCUFFLE: Array[String] = [
	".......oooo..........",
	"...ooo#####oo.ooo....",
	"..o###oo#####o###o...",
	".o##o###o##oo##o##o..",
	".o#o##o##o#o###o##oo.",
	"o##o##oo#o##oo#######o",
	"o###oo###o####o##oo##o",
	".o#####oo##oo###o##o#o",
	"o##oo#######o###o####o",
	"o#o##o##oo##o##oo##oo.",
	".o#######o#o######o...",
	"..ooo##oo###oo##oo....",
	".....oo..ooo..oo......",
]
const SCUFFLE_ON: Array[String] = [
	"......ooo...oo.......",
	"....oo###ooo##ooo....",
	"..oo#####o####o##o...",
	".o###ooo###oo######o.",
	".o##o###o#o##o##oo##o",
	"o###o#o#o####o#o##o#o",
	"o####o##o##oo###o##o.",
	".o##o#oo##o##o####o..",
	"o##o####o##o##o##o#o.",
	"o###oo#####o#####o##o",
	".o####ooo###ooo####o.",
	"..ooo##o#o####o##oo..",
	".....oo...oooo.oo....",
]
## A cloud somebody dreams, with a sheep in it.
const DREAM: Array[String] = [
	".....oooo..oooo....",
	"...oo####oo####oo..",
	"..o##############o.",
	".o###OO#OO########o",
	"o###O##O##O#OO####o",
	"o###O######OO#O###o",
	"o###O########OO###o",
	".o###OOOOOOOO####o.",
	"..o###O####O###oo..",
	"...ooo#######oo....",
	"......ooooooo......",
	"....oo.............",
	"....oo.............",
	"..oo...............",
]
## The glove of somebody that hits: it hits the way it looks.
const FIST: Array[String] = [
	"...OOO..",
	"m.OOOOO.",
	"m#OOOOOO",
	"m#OOOOOO",
	"m.O##OO.",
	"..OOO...",
]
## What rises from somebody asleep, and with heavy eyelids.
const ZED: Array[String] = [
	"OOOOO",
	"...O.",
	"..O..",
	".O...",
	"OOOOO",
]
const BIG_ZED: Array[String] = [
	"OOOOOOO",
	"OOOOOOO",
	"....OO.",
	"...OO..",
	"..OO...",
	".OO....",
	"OOOOOOO",
	"OOOOOOO",
]
## A question mark, and the numbers from 1 to 6.
const NUMBERS: Array[Array] = [
	[
		".OOOOO.",
		"OOOOOOO",
		"OO...OO",
		".....OO",
		"....OOO",
		"...OOO.",
		"...OO..",
		"...OO..",
		".......",
		"...OO..",
		"...OO..",
	],
	[
		"..OOO..",
		".OOOO..",
		"OO.OO..",
		"...OO..",
		"...OO..",
		"...OO..",
		"...OO..",
		"...OO..",
		"...OO..",
		"OOOOOOO",
		"OOOOOOO",
	],
	[
		".OOOOO.",
		"OOOOOOO",
		"OO...OO",
		".....OO",
		"....OOO",
		"..OOOO.",
		".OOO...",
		"OOO....",
		"OO.....",
		"OOOOOOO",
		"OOOOOOO",
	],
	[
		".OOOOO.",
		"OOOOOOO",
		"OO...OO",
		".....OO",
		"..OOOO.",
		"..OOOO.",
		".....OO",
		".....OO",
		"OO...OO",
		"OOOOOOO",
		".OOOOO.",
	],
	[
		"....OOO",
		"...OOOO",
		"..OO.OO",
		".OO..OO",
		"OO...OO",
		"OO...OO",
		"OOOOOOO",
		"OOOOOOO",
		".....OO",
		".....OO",
		".....OO",
	],
	[
		"OOOOOOO",
		"OOOOOOO",
		"OO.....",
		"OO.....",
		"OOOOOO.",
		"OOOOOOO",
		".....OO",
		".....OO",
		"OO...OO",
		"OOOOOOO",
		".OOOOO.",
	],
	[
		".OOOOO.",
		"OOOOOOO",
		"OO.....",
		"OO.....",
		"OOOOOO.",
		"OOOOOOO",
		"OO...OO",
		"OO...OO",
		"OO...OO",
		"OOOOOOO",
		".OOOOO.",
	],
]
const BONES: Array[String] = [
	"..W.......W..",
	"..WWWWWWWWW..",
	".W....W....W.",
	".W..WWWWW..W.",
	".W....W....W.",
	"W...WWWWW...W",
	"W.....W.....W",
	"....WWWWW....",
	"......W......",
	"....WWWWW....",
	"....W...W....",
	"....W...W....",
	"....W...W....",
	"....W...W....",
	"...WW...WW...",
]
## The first and the last row of the milk in a bottle.
const MILK: Vector2i = Vector2i(4, 8)
## How many gulps empty one.
const GULPS: int = 3

static var sheep: Array[ShepherdStamp] = []
## With its legs under it, and out.
static var rams: Array[ShepherdStamp] = []
static var dog_runs: Array[ShepherdStamp] = []
## With its ears down, and up.
static var dog_lies: Array[ShepherdStamp] = []
## A bottle that is full, and one after each gulp, held by the middle of its teat.
static var bottles: Array[ShepherdStamp] = []
static var moustache: ShepherdStamp
static var big_moustache: ShepherdStamp
static var arm: ShepherdStamp
static var bones: ShepherdStamp
static var jumper: ShepherdStamp
## A ball of loose wool, and a smaller one.
static var puff: ShepherdStamp
static var tuft: ShepherdStamp
static var dream: ShepherdStamp
static var scuffle: Array[ShepherdStamp] = []
static var fist: ShepherdStamp
static var zed: ShepherdStamp
static var big_zed: ShepherdStamp
## A question mark first, then the numbers from 1 on.
static var numbers: Array[ShepherdStamp] = []


## Makes them all, the first time this is asked. The drawer asks as it is made, so that no fight
## waits for it.
static func make_ready() -> void:
	if puff != null:
		return
	sheep.append(ShepherdStamp.of(SHEEP + LEGS_GATHERED, Vector2i(7, 9)))
	sheep.append(ShepherdStamp.of(SHEEP + LEGS_STRETCHED, Vector2i(7, 9)))
	rams.append(ShepherdStamp.of(RAM, Vector2i(12, 12)))
	rams.append(ShepherdStamp.of(RAM_OUT, Vector2i(12, 12)))
	for rows: Array[String] in [DOG_OUT, DOG_COMES_IN, DOG_IN]:
		dog_runs.append(ShepherdStamp.of(rows, Vector2i(11, 9)))
	for rows: Array[String] in [DOG_LIES, DOG_PRICKS]:
		dog_lies.append(ShepherdStamp.of(rows, Vector2i(10, 10)))
	for gulp: int in GULPS + 1:
		bottles.append(ShepherdStamp.of(_drunk(gulp), Vector2i(2, 0)))
	moustache = ShepherdStamp.of(MOUSTACHE, Vector2i(3, 0))
	big_moustache = ShepherdStamp.of(BIG_MOUSTACHE, Vector2i(5, 1))
	arm = ShepherdStamp.of(ARM, Vector2i(0, 8))
	bones = ShepherdStamp.of(BONES, Vector2i(6, 18))
	jumper = ShepherdStamp.of(JUMPER, Vector2i(6, 3))
	dream = ShepherdStamp.of(DREAM, Vector2i(9, 5))
	scuffle.append(ShepherdStamp.of(SCUFFLE, Vector2i(10, 6)))
	scuffle.append(ShepherdStamp.of(SCUFFLE_ON, Vector2i(10, 6)))
	fist = ShepherdStamp.of(_in_black(FIST), Vector2i(4, 3))
	zed = ShepherdStamp.of(_over_black(ZED), Vector2i(2, 2))
	big_zed = ShepherdStamp.of(_over_black(BIG_ZED), Vector2i(3, 4))
	for rows: Array in NUMBERS:
		numbers.append(ShepherdStamp.of(_in_black(rows), Vector2i(4, 6)))
	tuft = ShepherdStamp.of(TUFT, Vector2i(2, 2))
	puff = ShepherdStamp.of(PUFF, Vector2i(3, 3))


## The bottle after [param gulp] gulps out of it: tipped up as it is, it empties from its base.
static func _drunk(gulp: int) -> Array[String]:
	var rows: Array[String] = BOTTLE.duplicate()
	var left: int = roundi(float(MILK.y - MILK.x + 1) * (GULPS - gulp) / GULPS)
	for row: int in range(MILK.x + left, MILK.y + 1):
		rows[row] = rows[row].replace("W", "#")
	return rows


## [param rows] with a black line round everything in them.
static func _in_black(rows: Array) -> Array[String]:
	var wide: int = (rows[0] as String).length() + 2
	var lined: Array[String] = []
	for y: int in rows.size() + 2:
		var row: String = ""
		for x: int in wide:
			var own: String = _pixel(rows, x - 1, y - 1)
			if own == ".":
				for beside: int in 9:
					if _pixel(rows, x - 2 + beside % 3, y - 2 + beside / 3) != ".":
						own = "#"
			row += own
		lined.append(row)
	return lined


## [param rows] with a black shadow under everything in them, a pixel to the right and down.
static func _over_black(rows: Array[String]) -> Array[String]:
	var shaded: Array[String] = []
	for y: int in rows.size() + 1:
		var row: String = ""
		for x: int in rows[0].length() + 1:
			var own: String = _pixel(rows, x, y)
			row += "#" if own == "." and _pixel(rows, x - 1, y - 1) != "." else own
		shaded.append(row)
	return shaded


## The character at [param x] of row [param y] of [param rows], a "." past their edges.
static func _pixel(rows: Array, x: int, y: int) -> String:
	if y < 0 or y >= rows.size() or x < 0 or x >= (rows[y] as String).length():
		return "."
	return (rows[y] as String)[x]
