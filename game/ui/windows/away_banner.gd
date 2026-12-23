class_name AwayBanner
extends Control
## The picture over the report after time away: the heroes going down, in what they wear, on the
## floor of a cave of the area they are in, black against the pool of its light behind them
## ([method CampLight.pool_of]). Words are written at its top left
## ([method write]). It is painted once and holds still.

## UI pixels a sprite's pixel takes, and the picture's height.
const ZOOM: int = 2
const TALL: int = 104
## Sprite pixels: the floor's depth, and between the middles of two heroes.
const FLOOR: int = 7
const APART: int = 27
## Where the words begin, and from one line of them to the next, in UI pixels.
const WORDS_AT: Vector2 = Vector2(8, 6)
const WORDS_PITCH: int = 15
## The light behind them: sprite pixels it reaches, its strength and how far over the floor it is.
const REACH: float = 74.0
const STRENGTH: float = 0.55
const LIGHT_OVER: int = 18
## How far each tooth of the roof hangs, in sprite pixels, a tooth every [constant TOOTH_WIDE].
const TEETH: Array[int] = [9, 4, 13, 6, 2, 7, 3, 5, 2, 4, 8, 3, 11, 6, 14, 5]
const TOOTH_WIDE: int = 14

## Each hero's figure, in the party's order from the left.
var figures: Array[TextureRect] = []
## The light behind them.
var light: CampLight.Light
## The words, in the order they were written.
var words: Array[Label] = []

var _area: StringName
var _pool: Texture2D


## The heroes of [param party] in area [param area] (the first area when there is none of that
## name), in what [param looks] has them wear.
func _init(area: StringName, party: Party, looks: HeroLooks = null) -> void:
	name = "Banner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size.y = TALL
	_area = area if Content.area_ids().has(area) else Content.area_ids()[0]
	light = CampLight.Light.new(&"", Vector2.ZERO, tone_of(_area), REACH, STRENGTH, false)
	_pool = CampLight.pool_of(light, STRENGTH)
	for hero: Hero in party.heroes:
		var figure := TextureRect.new()
		figure.name = "Figure_%d" % hero.id
		figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
		figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figure.texture = HeroPortrait.full_picture(
			hero.def().look(), HeroPortrait.worn_by(hero, looks)
		)
		figure.material = HeroPortrait.look_of(hero, looks)
		if figure.texture != null:
			figure.size = figure.texture.get_size() * ZOOM
		add_child(figure)
		figures.append(figure)
	resized.connect(_stand)


## The name of area [param area]'s light among the UI's colours.
static func tone_of(area: StringName) -> StringName:
	return StringName("%s_light" % area)


## Writes [param line] as the [param row]th line, from 0, at the picture's top left.
func write(line: Label, row: int) -> void:
	add_child(line)
	line.position = WORDS_AT + Vector2(0, row * WORDS_PITCH)
	words.append(line)


## Stands the heroes on the floor, together, right of the middle so the words are clear of them.
func _stand() -> void:
	var floor_y: float = TALL - FLOOR * ZOOM
	for i: int in figures.size():
		var middle: float = _middle() + (i - (figures.size() - 1) / 2.0) * APART * ZOOM
		figures[i].position = Vector2(
			floorf((middle - figures[i].size.x / 2.0) / ZOOM) * ZOOM, floor_y - figures[i].size.y
		)
	queue_redraw()


## The middle of the party, in UI pixels.
func _middle() -> float:
	return floorf(size.x * 0.72 / ZOOM) * ZOOM


func _draw() -> void:
	var floor_y: float = TALL - FLOOR * ZOOM
	draw_rect(Rect2(Vector2.ZERO, size), _rock(1))
	var wide: Vector2 = _pool.get_size() * ZOOM
	var heart := Vector2(_middle(), floor_y - LIGHT_OVER * ZOOM)
	draw_texture_rect(_pool, Rect2(heart - wide / 2.0, wide), false)
	var teeth: int = ceili(size.x / (TOOTH_WIDE * ZOOM))
	for i: int in teeth:
		var hang: int = TEETH[i % TEETH.size()]
		for row: int in hang:
			var half: int = ceili(TOOTH_WIDE / 2.0 * (hang - row) / hang)
			var at: float = (i * TOOTH_WIDE + TOOTH_WIDE / 2 - half) * ZOOM
			draw_rect(Rect2(at, row * ZOOM, half * 2 * ZOOM, ZOOM), _rock(0))
	draw_rect(Rect2(0, floor_y, size.x, FLOOR * ZOOM), _rock(0))
	draw_rect(Rect2(0, floor_y, size.x, ZOOM), _rock(3))
	for step: int in [4, 5, 6]:
		var lit: float = floorf(REACH * (8 - step) / 4.0) * ZOOM
		draw_rect(Rect2(heart.x - lit, floor_y, lit * 2.0, ZOOM), _rock(step))


func _rock(step: int) -> Color:
	return UiColours.colour(StringName("%s_%d" % [_area, step]))
