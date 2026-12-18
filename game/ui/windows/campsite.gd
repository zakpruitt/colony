extends Control
## The party at the fire. The sky and buildings share a two-pixel grid. The figures
## keep their native pixels so hats and worn effects fit even in the smaller room.

const BUILD_AT: Array[int] = [1, 5, 15, 30, 60, 100, 150, 200]
const SLOTS: Array[int] = [-23, -12, 12, 23]
const RIDGE: Array[int] = [8, 14, 9, 11, 6, 8, 5, 9, 7, 13, 9, 15, 10]
const FLAME: Array[String] = [
	"    r  ", "   rr  ", "   or  ", " r oo r", " ryor r", "rooyoor", "royyyor", " oyyyo "
]

var _sim: Simulation
var _upgrades: Array[StringName]
var _looks: HeroLooks
var _figures: Array[TextureRect] = []
var _party := ShownValues.new()
var _built: int = -1
var _night: Color = UiColours.colour(UiColours.FILL)
var _stone: Color = UiColours.colour(UiColours.MID)
var _fire: Color = UiColours.colour(&"knight")
var _light: Color = UiColours.colour(UiColours.GOLD)
var _dusk: Color = UiColours.over(&"knight", 0.3, UiColours.EDGE)


func setup(simulation: Simulation, world: World) -> void:
	name = "Campsite"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 48
	clip_contents = true
	_sim = simulation
	_upgrades = Content.upgrade_ids()
	if world != null:
		_looks = world.looks
	if _looks != null:
		_looks.changed.connect(_dress.unbind(1))
	for offset: int in SLOTS:
		var figure := TextureRect.new()
		figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
		figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		figure.flip_h = offset > 0
		add_child(figure)
		_figures.append(figure)
	resized.connect(_dress)


func refresh() -> void:
	var ranks: int = 0
	for id: StringName in _upgrades:
		ranks += _sim.upgrades.rank(id)
	var built: int = 0
	for threshold: int in BUILD_AT:
		if ranks >= threshold:
			built += 1
	if _built != built:
		_built = built
		queue_redraw()
	_party.begin()
	for hero: Hero in _sim.party.heroes:
		_party.see(hero.id)
	if _party.changed():
		_dress()


func _dress() -> void:
	for i: int in _figures.size():
		var figure: TextureRect = _figures[i]
		figure.visible = i < _sim.party.heroes.size()
		if not figure.visible:
			continue
		var hero: Hero = _sim.party.heroes[i]
		figure.texture = HeroPortrait.full_picture(
			hero.def().look(), HeroPortrait.worn_by(hero, _looks)
		)
		figure.material = HeroPortrait.look_of(hero, _looks)
		figure.size = figure.texture.get_size()
		var x: float = floorf(size.x / 2) + SLOTS[i] * 2
		figure.position = Vector2(x - floorf(figure.size.x / 2), 44 - figure.size.y)


func _draw() -> void:
	var w: int = floori(size.x / 2)
	var mid: int = w / 2
	draw_set_transform(Vector2(0, -2), 0, Vector2(2, 2))
	for band: int in 7:
		draw_rect(Rect2(0, band * 3, w, 3), _night.lerp(_dusk, band / 6.0))
	for i: int in 39:
		var x: int = (i * 47 + 7) % w
		var y: int = (i * i + 3 * i + 1) % 13
		draw_rect(Rect2(x, y, 1, 1), _dusk.lerp(_light, 0.38))
	for dy: int in range(-5, 6):
		var r: int = roundi(sqrt(25.0 - dy * dy))
		draw_rect(Rect2(mid - 54 - r, 7 + dy, 2 * r + 1, 1), _dusk.lerp(_light, 0.8))
	for x: int in range(0, w, 2):
		var i: int = (x / 18) % (RIDGE.size() - 1)
		var rise: int = RIDGE[i] + (RIDGE[i + 1] - RIDGE[i]) * (x % 18) / 18
		draw_rect(Rect2(x, 21 - rise, 2, rise), _stone)
	for side: int in [-1, 1]:
		for i: int in 10:
			var h: int = 6 + (i * 7 % 9) + i / 2
			_pine(mid + side * (52 + 5 * i), h, _night)
		for i: int in 3:
			if _built >= 3 + i * 2 + (1 if side > 0 else 0):
				_tower(mid + side * (63 + i * 9), 14 + (i * 5 + side) % 7)
		if side < 0 or _built > 0:
			_tent(mid + side * 43, side)
		if _built >= 2:
			var post: int = mid + side * 29
			draw_rect(Rect2(post, 9, 1, 13), _night)
			draw_rect(Rect2(post - 2, 10, 5, 1), _night)
			draw_rect(Rect2(post - 1, 11, 3, 3), _fire)
			draw_rect(Rect2(post, 11, 1, 2), _light)
	draw_rect(Rect2(0, 21, w, 6), _night)
	for i: int in 3:
		var span: int = 29 - i * 9
		draw_rect(Rect2(mid - span, 21 + i, span * 2, 1), _night.lerp(_fire, 0.1 + 0.12 * i))
		draw_rect(Rect2(mid - 7 + i * 2, 24 + i, 14 - i * 4, 1), _dusk)
	_fireplace(mid)


func _pine(x: int, h: int, ink: Color) -> void:
	for j: int in h:
		var half: int = j / 4 + (j % 4) / 3
		draw_rect(Rect2(x - half, 21 - h + j, half * 2 + 1, 1), ink)


func _tent(x: int, side: int) -> void:
	for j: int in 12:
		var half: int = j * 3 / 4
		var left: int = x - half + mini(0, side * 10)
		draw_rect(Rect2(left, 9 + j, 11 + half * 2, 1), _dusk)
		draw_rect(Rect2(x - half, 9 + j, 1 + half * 2, 1), _fire.lerp(_stone, 0.37))
		var door: int = j / 3
		draw_rect(Rect2(x - door, 9 + j, 1 + 2 * door, 1), _night)
		draw_rect(Rect2(x - side * half, 9 + j, 1, 1), _light)
	draw_rect(Rect2(x, 6, 1, 5), _night)
	draw_rect(Rect2(x - 1, 19, 3, 2), _dusk)


func _tower(x: int, h: int) -> void:
	var top: int = 21 - h
	draw_rect(Rect2(x - 3, top, 7, h), _night)
	for i: int in 4:
		draw_rect(Rect2(x - 3 + i * 2, top - 2, 1, 2), _night)
	for i: int in 2:
		draw_rect(Rect2(x - 1 + i * 2, top + 2, 1, 2), _light)


func _fireplace(x: int) -> void:
	for i: int in 5:
		draw_rect(Rect2(x + (i * 5 % 9) - 4, 6 + i * 2, 1, 1), _fire)
	for j: int in FLAME.size():
		for i: int in FLAME[j].length():
			var pixel: String = FLAME[j][i]
			if pixel == " ":
				continue
			var ink: Color = _fire if pixel == "r" else _light
			if pixel == "y":
				ink = UiColours.colour(&"gold_hot")
			draw_rect(Rect2(x + i - 3, 15 + j, 1, 1), ink)
	for side: int in [-1, 1]:
		draw_rect(Rect2(x + side * 4 - 1, 22, 3, 2), _stone)
		draw_rect(Rect2(x + side * 4 - 1, 22, 3, 1), _dusk)
