class_name CrossingVeil
extends Control
## The dark between places: it covers the world, under the rest of the HUD,
## as dark as [method ZoneCrossing.darkness] says, with the crossing's title in the middle,
## smaller on a journey, where the party is seen on its way under it.
## The [Hud] that holds it refreshes it at the end of each of its frames, after the world has
## synced; tests call [method refresh].

## The veil's colour, at full darkness.
const INK: StringName = UiColours.FILL
## The title's colour and how many times the font's size it is drawn, and on a journey.
const TITLE_COLOUR: StringName = UiColours.GOLD
const TITLE_SCALE: int = 2
const JOURNEY_SCALE: int = 1
## How far above the middle of the screen the title sits, in pixels.
const TITLE_RAISE: float = 12.0

## The title as shown.
var title_label: Label

var _world: World


func _init() -> void:
	name = "CrossingVeil"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = HudFrame.SCREEN
	title_label = PixelText.label("", TITLE_COLOUR)
	title_label.name = "Title"
	title_label.scale = Vector2.ONE * TITLE_SCALE
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_label)


## Call once: the veil follows [param world]'s crossing.
func setup(world: World) -> void:
	_world = world
	refresh()


## How dark the veil is, 0 to 1.
func darkness() -> float:
	return _darkness_now()


## Brings the veil and its title up to date with the world's crossing. Hidden with no crossing
## dark and nothing to name, it has nothing to do.
func refresh() -> void:
	var dark: float = _darkness_now()
	var named: bool = _world != null and _world.crossing != null and _world.crossing.title() != ""
	var needed: bool = dark > 0.0 or named
	if not needed and not visible:
		return
	visible = needed
	var text: String = _world.crossing.title() if named else ""
	if named:
		var run: Expedition = _world.simulation.expedition
		var journey: bool = run.state == Expedition.State.JOURNEYING
		title_label.scale = Vector2.ONE * (JOURNEY_SCALE if journey else TITLE_SCALE)
	if title_label.text != text:
		title_label.text = text
		title_label.reset_size()
	var width: float = PixelText.width(text) * title_label.scale.x
	var height: float = PixelText.SIZE * title_label.scale.y
	title_label.position = ((size - Vector2(width, height)) / 2.0 - Vector2(0, TITLE_RAISE)).round()
	queue_redraw()


func _darkness_now() -> float:
	if _world == null or _world.crossing == null:
		return 0.0
	return _world.crossing.darkness()


func _draw() -> void:
	var ink: Color = UiColours.colour(INK)
	ink.a = _darkness_now()
	draw_rect(Rect2(Vector2.ZERO, size), ink)
