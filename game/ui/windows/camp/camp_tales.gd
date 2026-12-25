class_name CampTales
extends Control
## The camp's voice ([CampScene]): a hero back from a trip with a tale says it ([TripTale]) in the
## game's speech bubble ([SpeechBubble]) over its head for [constant SECONDS], once as the Camp
## opens with it back ([method opened]) and at once if it comes back while the Camp is open. One
## bubble shows at a time; another hero's waits its turn, those back as the Camp opens in seat
## order. A trip with no tale says nothing.
##
## It stands over the scene's figures, inside the scene, so the scene clips it, and its bubble is
## placed at its hero's seat as the scene stands it ([method CampScene.place_of]) every frame it
## shows, so it moves with the pan, and hidden while that seat is out of view, its time running on.
## It takes no mouse. Only [method advance] moves it, and with no bubble showing it neither places
## nor draws anything.

## Seconds a tale is said for.
const SECONDS: float = 5.0
## UI pixels between the top of a figure's head and the tip of its bubble's tail.
const HEAD_GAP: float = 2.0

## The one bubble, shown and hidden again.
var bubble: SpeechBubble
## The hero whose tale shows, or -1; the heroes waiting their turn, first first.
var speaking: int = -1
var waiting: Array[int] = []

var _simulation: Simulation
var _scene: CampScene
## The tale each hero back was heard with since the Camp opened, by hero id: each is said once.
var _heard: Dictionary[int, StringName] = {}
## UI pixels from the speaking hero's feet up to its bubble's tip.
var _rise: float = 0.0


func _init() -> void:
	name = "Tales"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once: the tales of [param simulation]'s heroes, said in [param scene].
func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	bubble = SpeechBubble.new()
	bubble.two_lines = true
	bubble.visible = false
	add_child(bubble)


## The Camp opens: every hero back with a tale will say it again, the first at once.
func opened() -> void:
	_heard.clear()
	waiting.clear()
	_hush()


## Hears which seated heroes are back with a tale, and queues each not heard yet since the Camp
## opened; one no longer back is forgotten. The scene calls it after seating its heroes.
func refresh() -> void:
	if _simulation == null:
		return
	for id: int in _scene.seated:
		var tale: StringName = _simulation.gathering.tale_of(id)
		if tale == &"":
			if _heard.has(id):
				_heard.erase(id)
				waiting.erase(id)
				if speaking == id:
					_hush()
			continue
		if _heard.get(id, &"") == tale:
			continue
		_heard[id] = tale
		if speaking != id and not waiting.has(id):
			waiting.append(id)


## Moves the bubble on by [param delta] seconds: the tale showing ends after [constant SECONDS],
## then the next waiting starts; the one showing stands over its hero.
func advance(delta: float) -> void:
	if speaking >= 0 and not bubble.advance(delta):
		_hush()
	while speaking < 0 and not waiting.is_empty():
		var next: int = waiting.pop_front()
		_say(next)
	if speaking >= 0:
		_place()


## Starts hero [param id]'s tale, unless it no longer sits at the fire.
func _say(id: int) -> void:
	var seat: int = _scene.seated.find(id)
	var hero: Hero = _scene.hero_at(seat)
	var line: String = TripTale.of(_simulation, id) if hero != null else ""
	if line.is_empty():
		return
	speaking = id
	var figure: CharacterSprite = _scene.figures[seat] if seat < _scene.figures.size() else null
	if figure != null:
		var head: float = SpriteBounds.body_rect(figure, Vector2.ZERO).position.y
		_rise = head * CampScene.SCALE - HEAD_GAP
	else:
		_rise = -CampScene.FIGURE_BOX.y * CampScene.SCALE
	bubble.start(id, line, SECONDS)
	_place()


## Stands the bubble over the speaking hero at the pan now, inside the scene; hides it while the
## hero is out of view. [method SpeechBubble.advance] shows it again each frame.
func _place() -> void:
	var seat: int = _scene.seated.find(speaking)
	if seat < 0:
		_hush()
		return
	var feet: Vector2 = _scene.place_of(CampScene.SEAT_SPOTS[seat])
	bubble.place(feet + Vector2(0.0, _rise), _scene.size)
	if not in_view(_scene, feet):
		bubble.visible = false


## True while a speaker whose feet stand at [param feet] is in the part of the camp
## [param scene] shows: a bubble in the camp shows only then.
static func in_view(scene: CampScene, feet: Vector2) -> bool:
	return feet.x >= 0.0 and feet.x <= scene.size.x


func _hush() -> void:
	speaking = -1
	if bubble != null:
		bubble.visible = false
