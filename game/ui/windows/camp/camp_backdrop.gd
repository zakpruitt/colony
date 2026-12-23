class_name CampBackdrop
extends RefCounted
## What [CampScene] paints behind the camp, in sprite pixels: a dusk sky in bands, lightest at
## the horizon, a few stars, a far ridge, the cliff at the scene's left with the labyrinth's dark
## mouth at [code]mouth[/code], the ground, and the fire's warm pool on it. Every colour is a
## [UiColours] name. Behind where a figure stands (up to [constant FIGURE_TALL] over the ground)
## each band is lighter than [code]mid[/code], so a black figure reads against it.
##
## The camp is wider than the view when it reaches further than half of it right of the fire
## ([member CampScene.reach]): the ground, the cliff, the mouth and the pool move with the pan, the
## ridge at [constant RIDGE_DEPTH] of it and the sky and its stars not at all, so the camp slides
## in front of them. The ridge's pattern repeats for as far as the pan reaches, and the ground runs
## from the cliff, the camp's left end, to the view's right edge; at pan 0 each is what a camp no
## wider than its view paints.

## The sky's bands, from the horizon up: each colour and how far over the ground its band's top
## stands. Above the last the sky is [code]fill[/code].
const SKY: Array[StringName] = [
	&"claypits_5", &"old_crypt_4", &"old_crypt_3", &"old_crypt_2", &"old_crypt_1"
]
const SKY_RISE: Array[int] = [6, 18, 38, 52, 70]
## How tall a figure stands, in sprite pixels: every band under it is lighter than mid.
const FIGURE_TALL: int = 32
## The stars: how many, and the least height over the ground they stand at.
const STARS: int = 16
const STARS_OVER: int = 40
## The far ridge's heights over the ground, a point every RIDGE_STEP pixels, between them a slope.
const RIDGE: Array[int] = [4, 7, 5, 9, 6, 3, 5, 8, 10, 7, 4, 6, 9, 5, 3, 6]
const RIDGE_STEP: int = 26
## The backdrop's layers in the order they are painted: [member CampScene.painted_from] holds
## where each begins in [member CampScene.painted].
const LAYERS: Array[StringName] = [
	&"sky", &"stars", &"ridge", &"cliff", &"mouth", &"ground", &"pool"
]
## The share of the pan the ridge moves by.
const RIDGE_DEPTH: float = 0.25
## The cliff: its height at the scene's left edge, the columns over which it falls to the ground,
## and the mouth's half width and height.
const CLIFF_TALL: int = 64
const CLIFF_REACH: int = 48
const MOUTH_HALF: int = 8
const MOUTH_TALL: int = 18
## The fire's pool on the ground: each ring's colour, half width and depth, outermost first.
const POOL: Array[StringName] = [&"claypits_2", &"claypits_3", &"ember_dim"]
const POOL_HALF: Array[int] = [62, 40, 18]
const POOL_DEEP: Array[int] = [6, 4, 2]


## Paints the backdrop of [param scene], [param size] UI pixels, its ground line at sprite row
## [param ground], its middle at sprite column [param mid] and the view [param pan] sprite pixels
## right of the fire.
static func paint(
	scene: CampScene, size: Vector2, ground: float, mid: float, pan: float = 0.0
) -> void:
	var wide: float = ceilf(size.x / CampScene.SCALE)
	var tall: float = ceilf(size.y / CampScene.SCALE)
	scene.painted_from.fill(0)
	if wide < 1.0 or tall < 1.0:
		return
	_begin(scene, &"sky")
	_sky(scene, wide, ground)
	_begin(scene, &"stars")
	_stars(scene, wide, ground)
	_begin(scene, &"ridge")
	_ridge(scene, wide, ground, floorf(pan * RIDGE_DEPTH))
	_begin(scene, &"cliff")
	_cliff(scene, mid + CampSpots.at(&"mouth"), ground, pan)
	_begin(scene, &"ground")
	var dirt: Color = _c(&"old_crypt_2")
	scene.paint(-pan, ground + 1, wide + pan, tall - ground - 1, dirt)
	scene.paint(-pan, ground + 1, wide + pan, 1, _c(&"old_crypt_3"))
	_begin(scene, &"pool")
	for ring: int in POOL.size():
		var half: int = POOL_HALF[ring]
		var deep: int = POOL_DEEP[ring]
		for row: int in deep:
			var across: float = floorf(half * sqrt(1.0 - pow(float(row) / deep, 2.0)))
			var x: float = mid - pan - across
			scene.paint(x, ground + 1 + row, across * 2.0, 1, _c(POOL[ring]))


## Notes that [param layer] begins at the next rect [param scene] paints.
static func _begin(scene: CampScene, layer: StringName) -> void:
	scene.painted_from[LAYERS.find(layer)] = scene.painted.size()


static func _c(colour_name: StringName) -> Color:
	return UiColours.colour(colour_name)


## The bands, the highest first so each nearer one is painted over it, a row of dashes at each
## band's top so the bands meet in a dither.
static func _sky(scene: CampScene, wide: float, ground: float) -> void:
	scene.paint(0, 0, wide, ground + 1, _c(UiColours.FILL))
	for band: int in range(SKY.size() - 1, -1, -1):
		var top: float = maxf(ground - SKY_RISE[band], 0.0)
		scene.paint(0, top, wide, ground + 1 - top, _c(SKY[band]))
		if top <= 0.0:
			continue
		for x: int in range(band % 2 * 2, int(wide), 4):
			scene.paint(x, top - 1, 2, 1, _c(SKY[band]))
			scene.paint(x + 2, top - 2, 1, 1, _c(SKY[band]))


static func _stars(scene: CampScene, wide: float, ground: float) -> void:
	var room: int = int(ground) - STARS_OVER
	if room < 2:
		return
	for i: int in STARS:
		var x: int = (i * 53 + 17) % int(wide)
		var y: int = 1 + (i * i * 7 + i * 5) % room
		var colour: StringName = UiColours.BONE if i % 3 == 0 else UiColours.SOFT
		scene.paint(x, y, 1, 1, _c(colour))


## The far hills along the horizon, in columns two pixels wide, the pattern's column
## [param shift] at the view's left edge.
static func _ridge(scene: CampScene, wide: float, ground: float, shift: float) -> void:
	var first: int = int(shift) - int(shift) % 2
	for x: int in range(first, int(shift + wide), 2):
		var at: int = (x / RIDGE_STEP) % (RIDGE.size() - 1)
		var share: float = float(x % RIDGE_STEP) / RIDGE_STEP
		var rise: int = roundi(lerpf(RIDGE[at], RIDGE[at + 1], share))
		scene.paint(x - shift, ground + 1 - rise, 2, rise, _c(&"old_crypt_3"))


## The cliff rising at the camp's left end, falling to the ground past the mouth, with the
## mouth's dark arch at the camp's column [param mouth]; each [param pan] to the left.
static func _cliff(scene: CampScene, mouth: float, ground: float, pan: float) -> void:
	var reach: int = int(mouth) + CLIFF_REACH / 2
	for x: int in reach:
		var share: float = float(x) / reach
		var rise: int = roundi(CLIFF_TALL * (1.0 - share * share))
		rise += (x * 7 % 5) - 2
		var top: float = maxf(ground + 1 - rise, 0.0)
		scene.paint(x - pan, top, 1, ground + 1 - top, _c(&"old_crypt_2"))
		scene.paint(x - pan, top, 1, 1, _c(&"old_crypt_3"))
	_begin(scene, &"mouth")
	for row: int in MOUTH_TALL:
		# The arch's top is round: a row over the mouth's half width up is as wide as a circle's.
		var over: float = float(MOUTH_HALF - row) / MOUTH_HALF
		var half: float = MOUTH_HALF
		if over > 0.0:
			half = floorf(MOUTH_HALF * sqrt(1.0 - over * over))
		if half <= 0.0:
			continue
		var y: float = ground + 1 - MOUTH_TALL + row
		scene.paint(mouth - pan - half, y, half * 2.0, 1, _c(UiColours.FILL))
