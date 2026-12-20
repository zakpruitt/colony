extends Control
## The view beyond the hero or an ability. All shapes are on a two-pixel grid.
## This canvas stays put when a node flashes, a stat rolls or the mouse moves.
## The hero's view (no variant) is a framed picture: an [code]edge[/code] border round it, its sky
## lit from its top edge down, so it reads as a picture wherever it stands; an ability's fades
## into the page above it.

const RIDGE: Array[int] = [5, 7, 11, 6, 4, 6, 3, 8, 10, 5, 3, 7, 6, 11, 8, 4]
const STARS: Array[Vector2i] = [
	Vector2i(7, 6),
	Vector2i(17, 12),
	Vector2i(24, 4),
	Vector2i(42, 8),
	Vector2i(61, 17),
	Vector2i(71, 5),
	Vector2i(83, 10),
	Vector2i(93, 3)
]
var _light: Color
var _sky: Color
var _stone: Color
var _night: Color
var _variant: int
var _figure: TextureRect


func _init(tint: StringName, variant: int = -1) -> void:
	name = "Landscape"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_variant = variant
	_light = UiColours.colour(tint)
	_sky = UiColours.over(tint, 0.18, UiColours.MID)
	_stone = UiColours.colour(UiColours.MID)
	_night = UiColours.colour(UiColours.FILL)
	if variant < 0:
		_figure = TextureRect.new()
		_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(_figure)


## Use the same sheet, dye, crown and material as the portrait in the header.
func dress(hero: Hero, looks: HeroLooks) -> void:
	_figure.texture = HeroPortrait.full_picture(
		hero.def().look(), HeroPortrait.worn_by(hero, looks)
	)
	_figure.material = HeroPortrait.look_of(hero, looks)
	fit()


func fit() -> void:
	if _figure.texture == null:
		return
	var scale_by: float = minf(
		3,
		floorf(
			minf((size.y - 12) / _figure.texture.get_height(), size.x / _figure.texture.get_width())
		)
	)
	_figure.size = _figure.texture.get_size() * maxf(scale_by, 1)
	_figure.position = Vector2(
		floorf((size.x - _figure.size.x) * 0.5), size.y - 13 - _figure.size.y
	)


func _draw() -> void:
	var w: int = floori(size.x / 2)
	var h: int = floori(size.y / 2)
	var mid: int = w / 2
	var tall: bool = _variant < 0
	var floor_y: int = h - 7 if tall else h
	draw_set_transform(Vector2.ZERO, 0, Vector2(2, 2))
	# The sky is stepped, from the dark ceiling to the last light at the horizon.
	for band: int in 7:
		var y: int = floor_y * band / 7
		var bottom: int = floor_y * (band + 1) / 7
		var light: float = (band + 1) / 7.0 if tall else band / 6.0
		draw_rect(Rect2(0, y, w, bottom - y), _night.lerp(_sky, light))
	if tall:
		_disc(mid, floor_y / 2, mini(mid - 4, 24), _night.lerp(_sky, 0.81))
		_disc(mid, floor_y / 2, mini(mid - 6, 22), _sky.lerp(_light, 0.22))
	elif _variant == 1 or _variant == 2:
		var moon: int = 15 if _variant == 1 else w - 15
		_disc(moon, 12, 5, _sky.lerp(_light, 0.53))
		_disc(moon + 2, 10, 5, _night.lerp(_sky, 0.36))
	for star: Vector2i in STARS:
		var x: int = posmod(star.x + maxi(_variant, 0) * 17, 100) * w / 100
		var y: int = int(star.y * (1.7 if tall else 1.0))
		draw_rect(Rect2(x, y, 1, 1), _sky.lerp(_light, 0.45))
		if star.y == 5 or star.y == 12:
			draw_rect(Rect2(x - 1, y, 3, 1), _sky.lerp(_light, 0.32))
			draw_rect(Rect2(x, y - 1, 1, 3), _light)
	for x: int in range(0, w, 2):
		var a: int = posmod(x / 6 + 3 * _variant, RIDGE.size())
		var step: int = RIDGE[a] + (x % 6) * (RIDGE[(a + 1) % RIDGE.size()] - RIDGE[a]) / 6
		var high: int = step + absi(mid - x) / 7
		draw_rect(Rect2(x, floor_y - high, mini(2, w - x), high), _stone)
	for side: int in [-1, 1]:
		var ledge: int = mid + side * (mid - 10)
		var height: int = (19 if tall else 10) + posmod((_variant + 2) * side * 7, 9)
		if tall or (_variant == 0 and side < 0) or (_variant == 3 and side > 0):
			_tower(ledge, floor_y, height)
			_tower(ledge - side * 5, floor_y, height - 5)
		else:
			_pine(ledge + side * 4, floor_y, height)
			_pine(ledge - side * 3, floor_y, height - 3)
		for j: int in mini(mid, 18):
			var rise: int = maxi(1, (18 - j) / 3 + RIDGE[(j + 4) % RIDGE.size()] / 3)
			draw_rect(Rect2(j if side < 0 else w - j - 1, floor_y - rise, 1, rise), _night)
		if tall:
			for j: int in 7:
				var length: int = 3 + RIDGE[j] * 2 - j
				draw_rect(Rect2(j if side < 0 else w - j - 1, 0, 1, length), _night)
	if tall:
		draw_rect(Rect2(0, floor_y, w, 7), _night)
		draw_rect(Rect2(mid - 18, floor_y, 36, 1), _sky)
		draw_rect(Rect2(mid - 12, floor_y, 24, 1), _light.lerp(_sky, 0.45))
		draw_rect(Rect2(mid - 15, floor_y + 2, 30, 1), _stone)
		draw_rect(Rect2(mid - 9, floor_y + 4, 18, 1), _stone)
	draw_set_transform(Vector2.ZERO)
	if tall:
		var edge: Color = UiColours.colour(UiColours.EDGE)
		var box: Vector2 = size.floor()
		draw_rect(Rect2(0, 0, box.x, 1), edge)
		draw_rect(Rect2(0, box.y - 1, box.x, 1), edge)
		draw_rect(Rect2(0, 0, 1, box.y), edge)
		draw_rect(Rect2(box.x - 1, 0, 1, box.y), edge)


func _disc(x: int, y: int, r: int, ink: Color) -> void:
	for dy: int in range(-r, r + 1):
		var dx: int = roundi(sqrt(float(r * r - dy * dy)))
		draw_rect(Rect2(x - dx, y + dy, 2 * dx + 1, 1), ink)


func _pine(x: int, floor_y: int, high: int) -> void:
	for row: int in high:
		var half: int = mini(row / 3, 4) - (1 if row % 5 == 0 and row > 0 else 0)
		draw_rect(Rect2(x - half, floor_y - high + row, 2 * half + 1, 1), _night)


func _tower(x: int, floor_y: int, high: int) -> void:
	var y: int = floor_y - high
	draw_rect(Rect2(x - 2, y, 5, high), _night)
	draw_rect(Rect2(x - 3, y, 7, 2), _night)
	for i: int in 3:
		draw_rect(Rect2(x - 2 + i, y - i * 2 - 2, 5 - i * 2, 2), _night)
	draw_rect(Rect2(x, y + 2, 1, 2), _light.lerp(_sky, 0.42))
	draw_rect(Rect2(x, y + 6, 1, 1), _sky)
