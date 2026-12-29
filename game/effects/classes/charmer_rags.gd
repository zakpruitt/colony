class_name CharmerRags
extends RefCounted
## What of its skin the Charmer leaves on its enemies: a scrap that sticks over a face
## ([method lay_scrap]) and loose folds that hang on the arms ([method lay_folds]). Each is laid in
## the ink of the look that shows it.

## How far a scrap reaches past the eyes to each side, and over and under them; its lowest row is
## torn.
const PAST: float = 1.0
const OVER: float = 1.0
const UNDER: float = 3.0
## How fast its loose end flutters, in radians a second, how far, and how much later each row does.
const FLUTTERS: float = 7.0
const FLUTTERED: float = 1.4
const LATER: float = 0.9
## A sleeve far too long, on each arm of a body so wide each way: half its width and how deep it
## hangs; how much of that on narrower and on wider ones.
const USUAL: float = 5.0
const SLEEVE := Vector2(1.6, 5.0)
const SIZES := Vector2(1.0, 1.7)
## How fast it swings and how far, and how far under the eyes it begins.
const SWINGS: float = 5.0
const SWUNG: float = 1.3
const FROM: float = 1.0


## A scrap over the eyes in box [param eyes], [param age] seconds after it stuck there, torn as
## [param salt] has it.
static func lay_scrap(
	ink: PixelInk, eyes: Rect2, age: float, salt: int, worn: DeepglowTone
) -> void:
	var top: float = roundf(eyes.position.y - OVER)
	var rows: int = roundi(eyes.size.y + OVER + UNDER)
	var left: float = roundf(eyes.position.x - PAST)
	var wide: int = roundi(eyes.size.x + 2.0 * PAST)
	for y: int in rows:
		var loose: float = maxf(y - OVER, 0.0) / rows
		var swing: float = roundf(FLUTTERED * loose * sin(FLUTTERS * age - LATER * y + salt % 7))
		if y == 0:
			ink.run(Vector2(left + 1.0, top), wide - 2, worn.colour)
			continue
		if y == rows - 1:
			for x: int in range(salt % 2, wide, 3):
				ink.run(Vector2(left + x + swing, top + y), mini(2, wide - x), worn.colour)
			continue
		var torn: int = roundi(CharmerLook.chance(salt, y))
		ink.run(Vector2(left + torn + swing, top + y), wide - torn, worn.dim)
		ink.put(Vector2(left + torn + swing, top + y), worn.colour)


## The folds on both arms of [param body], whose eyes are in box [param eyes], [param age] seconds
## after they were hung there: two sleeves far too long for it, [param dark] but for their edges.
static func lay_folds(
	ink: PixelInk, body: Rect2, eyes: Rect2, age: float, worn: DeepglowTone, dark: Color
) -> void:
	var half: float = body.size.x / 2.0
	var size: Vector2 = (SLEEVE * clampf(half / USUAL, SIZES.x, SIZES.y)).round()
	var top: float = roundf(minf(eyes.end.y + FROM, body.end.y - size.y))
	for side: float in [-1.0, 1.0]:
		var arm: float = body.get_center().x + side * (half - 0.5)
		var swing: float = SWUNG * sin(SWINGS * age + side)
		for y: int in int(size.y):
			var share: float = y / (size.y - 1.0)
			var wide: float = size.x * (0.4 + 0.6 * sqrt(share))
			var middle: float = arm + swing * share * share
			var from: float = roundf(middle - wide)
			var across: int = maxi(roundi(middle + wide) - int(from), 2)
			if y == int(size.y) - 1:
				ink.run(Vector2(from + 1.0, top + y), maxi(across - 2, 2), worn.colour)
				continue
			ink.run(Vector2(from, top + y), across, worn.dim)
			if y > 0 and across > 2:
				ink.run(Vector2(from + 1.0, top + y), across - 2, dark)
