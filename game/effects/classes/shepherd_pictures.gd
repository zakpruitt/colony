class_name ShepherdPictures
extends RefCounted
## The small pictures the Shepherd's looks are made of, each a [ShepherdStamp] made once for the
## game: the sheep of all kinds, what they carry and leave, and what is worn by those it looks
## after. All look right; a pixel is written as [constant ShepherdStamp.PAINTS] says.

## A sheep without its legs: those are under it in one of the two pairs of rows after it, drawn
## together as it bounds and apart as it lands.
const SHEEP: Array[String] = [
	"...oo.oo.oo.....",
	"..o##o##o##o.m..",
	".o##m#m###m#o##.",
	"o###########W##m",
	"o###########mm..",
	"o###mmm###mmo...",
	".o#m###m#m#o....",
	"..mommommom.....",
]
const LEGS_GATHERED: Array[String] = [
	"...mm...mm......",
	"....m..m........",
]
const LEGS_STRETCHED: Array[String] = [
	"..mm.....mm.....",
	".m.........m....",
]
const RAM: Array[String] = [
	"....mm.mm.mm.mm.....",
	"...m##m##m##m##m....",
	"..m#############oOo.",
	".m#####m###m###oO##o",
	"m#############oO#oO#o",
]
const DOG_RUNS: Array[String] = [
	"m...........mm..",
	".m.........m##m.",
	"..mmmmmmmmm##W#m",
	"...m#######OO##m",
	"...m######OOOmm.",
	"...m#mmmm##Om...",
	"..m#m....m#m....",
	".m#m......m#m...",
]
const DOG_LIES: Array[String] = [
	"...........mm...",
	"..........m##m..",
	"..mmmmmmmm##W#m.",
	".m#######OO###mm",
	"m########OOOmm..",
	"m#mm######OO#mm.",
	".mm.mmmmmmmmmmmm",
]
const BOTTLE: Array[String] = [
	"...O...",
	"..OOO..",
	".ooooo.",
	".o###o.",
	"oWWWWWo",
	"oWWWWWo",
	"oWWWWWo",
	"oWWWWWo",
	"oWWWWWo",
	".ooooo.",
]
const JUMPER: Array[String] = [
	"....ooo....",
	"..oo###oo..",
	".o#m#m#m#o.",
	"o#o#####o#o",
	"o#omm#mmo#o",
	".oo#####oo.",
	"..om#m#mo..",
	"..o#####o..",
	"...ooooo...",
]
const PUFF: Array[String] = [
	"..oo...",
	".o##oo.",
	"o##m##o",
	"o#m###o",
	".oo#oo.",
	"...o...",
]
const CLOUD: Array[String] = [
	"....mmm...mm.....",
	"..mm###mmm##mm...",
	".m####WW#WW###m..",
	"m####WWWWWWOO##m.",
	"m####WWWWWW####m.",
	".m####m#m#m###m..",
	"..mm###mm###mm...",
	"....mmm..mmm.....",
]
const BONES: Array[String] = [
	"..W.....W..",
	"..WWW.WWW..",
	".....W.....",
	"...WWWWW...",
	".....W.....",
	"...WWWWW...",
	".....W.....",
	"....WWW....",
	"...W...W...",
	"...W...W...",
	"...W...W...",
	"..WW..WW...",
]

static var sheep: Array[ShepherdStamp] = []
static var ram: ShepherdStamp
static var bottle: ShepherdStamp
static var jumper: ShepherdStamp
static var puff: ShepherdStamp


## Makes them all, the first time this is asked. The drawer asks as it is made, so that no fight
## waits for it.
static func make_ready() -> void:
	if puff != null:
		return
	sheep.append(ShepherdStamp.of(SHEEP + LEGS_GATHERED, Vector2i(7, 9)))
	sheep.append(ShepherdStamp.of(SHEEP + LEGS_STRETCHED, Vector2i(7, 9)))
	bottle = ShepherdStamp.of(BOTTLE, Vector2i(3, 5))
	jumper = ShepherdStamp.of(JUMPER, Vector2i(5, 4))
	puff = ShepherdStamp.of(PUFF, Vector2i(3, 3))
