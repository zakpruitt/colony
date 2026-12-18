extends DrawerCanvas
## Short accents behind the ability shapes. A flurry landing together has a single
## point of contact per victim, even if several abilities reach it in the same frame.
## Every light here is a confirmed blow or heal, never a prediction at release.

const LIMIT: int = 32
const CONTACT_LIFE: float = 0.26
const RAYS: Array[Vector2] = [
	Vector2(1, -0.53), Vector2(0.65, 0.65), Vector2(-0.5, -0.42), Vector2(-0.32, 0.55)
]


class Flash:
	var at: Vector2
	var palette: DeepglowTone
	var age: float = 0.0
	var facing: float = 1.0
	var target: int
	var healing: bool


var flashes: Array[Flash] = []


func _init() -> void:
	z_index = World.EFFECTS_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER


## Takes an immediate hit from AbilityCredit or a later one settled by LandingBook.
func contact(drawer: ClassDrawer, event: SimEvent, id: StringName) -> void:
	if event.kind != SimEvent.Kind.HIT and event.kind != SimEvent.Kind.HEALED:
		return
	var look: AbilityLook = drawer._looks.get(id)
	if look == null or look._look_canvas == null:
		return
	if drawer.world().character(event.target_id) == null:
		return
	var healing: bool = event.kind == SimEvent.Kind.HEALED
	for i: int in range(flashes.size() - 1, -1, -1):
		var other: Flash = flashes[i]
		if other.age > 0.0:
			break
		if other.target == event.target_id and other.healing == healing:
			return
	var flash := Flash.new()
	flash.at = drawer.middle_of(event.target_id)
	flash.target = event.target_id
	flash.palette = look.tone()
	flash.healing = healing
	var source: CharacterSprite = drawer.world().character(event.source_id)
	if source != null and source.position.x > flash.at.x:
		flash.facing = -1.0
	if flashes.size() >= LIMIT:
		flashes.pop_front()
	flashes.append(flash)
	_redraw()


## Clears the contact layer when the world jumps.
func clear() -> void:
	if not flashes.is_empty():
		flashes.clear()
		_redraw()


## Ages in the same game seconds as the class drawers.
func advance(delta: float) -> void:
	if flashes.is_empty():
		return
	for i: int in range(flashes.size() - 1, -1, -1):
		var flash: Flash = flashes[i]
		flash.age += delta * GamePace.RATE
		if flash.age >= CONTACT_LIFE:
			flashes.remove_at(i)
	_redraw()


func _draw() -> void:
	if recording:
		recorded.clear()
	for flash: Flash in flashes:
		var t: float = flash.age / CONTACT_LIFE
		var ink: DeepglowTone = flash.palette
		var bright: Color = ink.hot if t < 0.28 else ink.colour
		var travel: float = t * (2.0 - t)
		if flash.healing:
			var centre: Vector2 = flash.at + Vector2.UP * (8.0 * travel)
			var arm: int = roundi(3.0 * (1.0 - t))
			var p := Vector2i(centre.round())
			px_rect(Rect2i(p.x - arm, p.y, arm * 2 + 1, 1), bright)
			px_rect(Rect2i(p.x, p.y - arm, 1, arm * 2 + 1), bright)
			px(centre, ink.hot)
			continue
		for ray: Vector2 in RAYS:
			var axis := Vector2(ray.x * flash.facing, ray.y)
			var tip: Vector2 = flash.at + axis * (4.0 + 10.0 * travel)
			px_line(tip - axis * 6.0 * (1.0 - t), tip, ink.colour if t < 0.3 else ink.dim)
			px(tip, bright if t < 0.75 else ink.dim)
