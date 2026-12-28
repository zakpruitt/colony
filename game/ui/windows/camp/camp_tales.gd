class_name CampTales
extends CampPiece
## The camp's voice ([CampScene]): a hero back from a trip with a tale says it ([TripTale]) in the
## game's speech bubble ([SpeechBubble]) over its head for [constant SECONDS], once as the Camp
## opens with it back ([method opened]) and at once if it comes back while the Camp is open. One
## bubble shows at a time; another hero's waits its turn, those back as the Camp opens in seat
## order. As a tale is told once, a hero out of view waits to be looked at, and nobody begins while
## the camp is looked along ([method CampPan.is_moving]): it would glide on and leave the tale to
## nobody. A trip with no tale says nothing.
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

## The tale each hero back was heard with since the Camp opened, by hero id: each is said once.
var _heard: Dictionary[int, StringName] = {}
## UI pixels from the speaking hero's feet up to its bubble's tip.
var _rise: float = 0.0


func _init() -> void:
	super()
	name = "Tales"


func setup(simulation: Simulation, scene: CampScene) -> void:
	super(simulation, scene)
	bubble = SpeechBubble.new()
	bubble.two_lines = true
	bubble.visible = false
	add_child(bubble)


## Every hero back with a tale will say it again, the first at once.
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
## then the first waiting in view starts; the one showing stands over its hero. In no time at all
## none starts: what opens the Camp may yet have it look elsewhere.
func advance(delta: float) -> void:
	if speaking >= 0 and not bubble.advance(delta):
		_hush()
	var still: bool = delta > 0.0 and not _scene.looking.is_moving()
	var next: int = 0
	while still and speaking < 0 and next < waiting.size():
		if _is_out_of_view(waiting[next]):
			next += 1
		else:
			_say(waiting.pop_at(next) as int)
	if speaking >= 0:
		_place()


## Starts hero [param id]'s tale, unless it no longer stands at camp.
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


## True while hero [param id] stands at camp where the player does not see it.
func _is_out_of_view(id: int) -> bool:
	var seat: int = _scene.seated.find(id)
	return seat >= 0 and not in_view(_scene, _scene.place_of(CampScene.SEAT_SPOTS[seat]))


func _hush() -> void:
	speaking = -1
	if bubble != null:
		bubble.visible = false
