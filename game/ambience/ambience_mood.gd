class_name AmbienceMood
extends RefCounted
## How dark each earth stratum is and what colour light takes there, and
## the light formula. [code]light.gdshaderinc[/code] draws the same formula on the GPU;
## [method light_at] computes it here so tests can read it. Change one, change both.
##
## Light is a colour the world is multiplied by: white is unlit, black is pitch dark. Underground
## it starts at the stratum's ambient colour, and each light adds its colour along a smooth curve
## that thins out to nothing at its reach, with no ring and no rim. On screen that curve is cut
## into [constant LEVELS] even levels, chosen pixel by pixel through a 4x4 ordered dither laid on
## the world ([method dithered]), so it stays pixel art. Where pools overlap the strongest light
## wins, channel by channel.

## How many steps the black over what the party has not seen comes off in (the veil's edge).
const STEPS: int = 3
## How many even levels of strength a light is drawn in.
const LEVELS: int = 16
## The 4x4 ordered dither, row by row: each pixel's threshold, in sixteenths. A pixel whose
## strength lies between two levels takes the upper one where the share past the lower is
## above its threshold, so any 4x4 block averages to the strength.
const DITHER: PackedInt32Array = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
## The light everything has with no lamp near it, the same in every stratum: dark and without a
## hue of its own, so an area's colour comes from its cave and its lamps.
const AMBIENT: Color = Color(0.34, 0.34, 0.37)
## Daylight seeping into the first rows of earth under the surface: how many pixels down each
## band of it reaches, and how much light it adds.
const DAYLIGHT_DEPTHS: Array[float] = [12.0, 28.0, 48.0]
const DAYLIGHT_LEVELS: Array[float] = [0.35, 0.2, 0.1]
## How much of a light reaches each tile: all of it in open space, half on a tile touching
## open space (a wall's face, the floor's crust), none in the earth beyond. Read per tile, so
## the lit shape is the chamber's shape and no ring is drawn over solid rock.
const EDGE_EXPOSURE: float = 0.5
const EARTH_EXPOSURE: float = 0.0
## Per stratum, how much brighter solid earth is than open space where no lamp reaches (scaled
## by how little lamplight reaches). None: the back wall is lighter than the rock, so a room
## reads as a pocket in it without lifting the earth.
const EARTH_LIFT: Array[float] = [0.0, 0.0, 0.0, 0.0]
## The area whose colours each stratum wears, in LabyrinthTiles.STRATA order.
const AREA_OF_BAND: Array[StringName] = [&"mossy_hollow", &"claypits", &"old_crypt", &"ember_deep"]
## The level height in world pixels.
const LEVEL_PIXELS: float = Labyrinth.LEVEL_HEIGHT * LabyrinthView.TILE


## The stratum index (0 loam, 1 clay, 2 stone, 3 deep) of a depth, as the earth is drawn.
static func band(depth: int) -> int:
	return LabyrinthTiles.STRATA.find(LabyrinthTiles.stratum(depth))


## The depth whose band holds the world pixel row [param y] (1 above ground).
static func depth_at(y: float) -> int:
	return maxi(1, floori(y / LEVEL_PIXELS) + 1)


## The light everything at [param depth] has with no lamp near it.
static func ambient_color(depth: int) -> Color:
	return band_ambient(band(depth))


## The ambient light of stratum [param index] (0 loam, 1 clay, 2 stone, 3 deep).
static func band_ambient(_index: int) -> Color:
	return AMBIENT


## The colour of torchlight at [param depth], at full strength.
static func light_tint(depth: int) -> Color:
	return band_tint(band(depth))


## The colour of torchlight in stratum [param index], at full strength: the light of the area
## whose colours it wears.
static func band_tint(index: int) -> Color:
	return Deepglow.of_area(AREA_OF_BAND[index]).colour


## The colour of the glow added near a flame in stratum [param index] (see glow.gdshader): the
## first glow colour of the area whose colours it wears.
static func band_glow(index: int) -> Color:
	return Deepglow.flora(AREA_OF_BAND[index])[0]


## How much of a light reaches [param distance] pixels from it: all of it within [param core]
## pixels, then a smooth curve, [code]a * a * (3 - 2a)[/code] with [code]a[/code] the share of
## the way in from [param radius], to none at it and past it.
static func falloff(distance: float, radius: float, core: float = 0.0) -> float:
	if radius <= core or distance >= radius:
		return 0.0
	var a: float = 1.0 - maxf(distance - core, 0.0) / (radius - core)
	return a * a * (3.0 - 2.0 * a)


## The level the picture shows at a world pixel for a strength: falloff, dithered. One of
## [constant LEVELS] even levels, the nearer below or above [param strength] by the dither's
## threshold at [param world_pixel], so the pattern stays put on the world as the camera moves.
static func dithered(strength: float, world_pixel: Vector2i) -> float:
	var scaled: float = clampf(strength, 0.0, 1.0) * LEVELS
	var lower: float = floorf(scaled)
	var cell: int = posmod(world_pixel.y, 4) * 4 + posmod(world_pixel.x, 4)
	var threshold: float = (DITHER[cell] + 0.5) / 16.0
	var level: float = lower + (1.0 if scaled - lower > threshold else 0.0)
	return level / LEVELS


## The daylight seeping down to world pixel row [param y]: all of it above ground, a few bands
## in the first rows of earth, none deeper.
static func daylight(y: float) -> float:
	if y < 0.0:
		return 1.0
	for i: int in DAYLIGHT_DEPTHS.size():
		if y < DAYLIGHT_DEPTHS[i]:
			return DAYLIGHT_LEVELS[i]
	return 0.0


## The light at a world pixel from the ambient darkness, daylight and [param lights], of which
## a share of [param exposure] reaches it (see [constant EDGE_EXPOSURE]). Each channel is
## between 0 and 1. With a [param look] (a stage shown as its own place) there is no sky
## and no daylight, and the look's stratum and stage set the ambient light.
static func light_at(
	world_pixels: Vector2,
	lights: Array[AmbienceLight],
	exposure: float = 1.0,
	look: ZoneLook = null
) -> Color:
	# Lights are sampled at pixel centres, as the shader does.
	var point := Vector2(floorf(world_pixels.x) + 0.5, floorf(world_pixels.y) + 0.5)
	var sun: float = daylight(point.y) if look == null else 0.0
	if sun >= 1.0:
		return Color.WHITE
	var index: int = band(depth_at(point.y)) if look == null else look.band
	var lift: float = sun + EARTH_LIFT[index] * (1.0 - exposure)
	var ambient: Color = band_ambient(index) if look == null else look.ambient()
	var total: Color = ambient + Color(lift, lift, lift, 0.0)
	total += lamps_at(point, lights, exposure)
	return Color(minf(total.r, 1.0), minf(total.g, 1.0), minf(total.b, 1.0))


## The lamps' light at a pixel centre whose tile takes [param exposure] of it: the strongest of
## them in each channel, not their sum. A light with a core (the party's) lights open space only.
static func lamps_at(point: Vector2, lights: Array[AmbienceLight], exposure: float = 1.0) -> Color:
	var strongest := Color(0, 0, 0, 0)
	for light: AmbienceLight in lights:
		var taken: float = exposure
		if light.core > 0.0:
			taken = 1.0 if exposure >= 1.0 else 0.0
		var reach: float = falloff(point.distance_to(light.position), light.radius, light.core)
		if reach > 0.0 and taken > 0.0:
			var c: Color = light.color * (light.energy * reach * taken)
			strongest = Color(
				maxf(strongest.r, c.r), maxf(strongest.g, c.g), maxf(strongest.b, c.b), 0.0
			)
	return strongest


## How much of the world shows through the black over what the party has not seen, 0 (black) to
## 1: [param nearness] is how near the pixel is to something seen ([method
## AmbienceSeen.nearness_at]), cut into [constant STEPS] steps; [param party] is how much of the
## party's light reaches it ([method falloff]), which the black does not cover.
static func unveiled(nearness: float, party: float) -> float:
	var shown: float = floorf(nearness * STEPS + 0.5) / STEPS
	return 1.0 - (1.0 - shown) * (1.0 - party)


## How bright a light colour looks, 0 to 1.
static func brightness(light: Color) -> float:
	return 0.299 * light.r + 0.587 * light.g + 0.114 * light.b
