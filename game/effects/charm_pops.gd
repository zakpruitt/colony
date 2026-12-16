class_name CharmPops
extends RefCounted
## A worn charm seen at work: as its passive fires ([constant SimEvent.Kind.ABILITY_USED] with a
## charm's id, which no ability's name or move answers), its picture pops over the wearer's head
## for [constant LIFE] seconds. [AbilityEffects] asks for one only for an event
## [method World.may_animate] allows. A pop is a [CharmPops.Pop] in [member World.fx] under the
## abilities' budget, kept inside the band the fight's names keep to, and a hero gets at most one
## every [constant SPACING] seconds of its events: a charm that fires on every blow shows now and
## then, not on each.

## The budget a pop is counted under.
const BUDGET: StringName = &"ability"
## Seconds a pop shows, and the fewest real seconds between two pops over one fighter.
const LIFE: float = 0.5
const SPACING: float = 1.0
## Pixels between the top of the wearer's head and the picture's foot: the room the status marks
## and a name's first line take.
const RAISE: float = 12.0
## The pop: from [constant FROM] of its size to [constant PEAK] at [constant PEAK_SECONDS], back
## to its size by [constant SETTLED_SECONDS].
const FROM: float = 0.6
const PEAK: float = 1.25
const PEAK_SECONDS: float = 0.08
const SETTLED_SECONDS: float = 0.16

var _world: World
## Moves a box (a rectangle of the effects layer) back inside the fight's band: the shift it
## needs. Unset: kept where it is.
var _keep: Callable
## The tick of the last pop over each fighter, by its id.
var _last: Dictionary[int, int] = {}


## Call once: pops go in [param world]'s effects, each kept in the band by [param keep] (a box in,
## its shift out).
func setup(world: World, keep: Callable) -> void:
	_world = world
	_keep = keep


## Pops the picture of the charm [param event] names over its fighter: false, and nothing shown,
## for an id that is no charm, a fighter not shown, one popped under [constant SPACING] seconds
## before, or the budget spent. The caller has asked whether the event may animate.
func pop(event: SimEvent) -> bool:
	if not _may_pop(event):
		return false
	var picture: Texture2D = UiIcon.picture(event.ability_id)
	if picture == null:
		return false
	var made := Pop.new()
	made.name = "CharmPop"
	made.texture = picture
	made.follow_id = event.source_id
	made.world = _world
	made.keep = _keep
	made.follow()
	if not _world.fx.add(made, BUDGET):
		return false
	_last[event.source_id] = event.tick
	return true


## True when [param event] names a charm, its fighter shows, it had no pop in the last
## [constant SPACING] seconds and the budget has room: asked before a node is made.
func _may_pop(event: SimEvent) -> bool:
	if _world == null or _world.fx == null or Content.charm(event.ability_id) == null:
		return false
	var sprite: CharacterSprite = _world.character(event.source_id)
	if sprite == null or not sprite.visible:
		return false
	if _last.has(event.source_id):
		if event.tick - _last[event.source_id] < GamePace.ticks_in(SPACING):
			return false
	return _world.fx.count(BUDGET) < FxPool.CAPS[BUDGET]


## One charm's picture over its wearer: it follows the wearer's head, swells and settles as it
## comes, and is gone after [constant LIFE] seconds.
class Pop:
	extends FxNode

	## The fighter it is over, and the picture.
	var follow_id: int = -1
	var texture: Texture2D
	var world: World
	var keep: Callable
	var age: float = 0.0
	## The size it was last drawn at, as a share of the picture's.
	var _drawn: float = -1.0

	func advance(delta: float) -> bool:
		age += delta
		if age >= LIFE:
			return false
		if not follow():
			return false
		var size: float = swell()
		if size != _drawn:
			_drawn = size
			queue_redraw()
		return true

	## Stands over its fighter's head, inside the band: false when the fighter is gone.
	func follow() -> bool:
		var sprite: CharacterSprite = world.character(follow_id)
		if sprite == null or not sprite.visible:
			return false
		var half: Vector2 = UiIcon.PICTURE_SIZE / 2.0
		position = Vector2(sprite.position.x, CharmPops.head_top(sprite) - RAISE - half.y)
		if keep.is_valid():
			var shift: Vector2 = keep.call(box())
			position += shift
		position = position.round()
		return true

	## The picture's place at its own size, on the effects layer.
	func box() -> Rect2:
		var half: Vector2 = UiIcon.PICTURE_SIZE / 2.0
		return Rect2(position - half, UiIcon.PICTURE_SIZE)

	## How large it is drawn now, as a share of the picture's size.
	func swell() -> float:
		if age < PEAK_SECONDS:
			return lerpf(FROM, PEAK, age / PEAK_SECONDS)
		if age < SETTLED_SECONDS:
			return lerpf(PEAK, 1.0, (age - PEAK_SECONDS) / (SETTLED_SECONDS - PEAK_SECONDS))
		return 1.0

	func _draw() -> void:
		var shown: Vector2 = (UiIcon.PICTURE_SIZE * swell()).round()
		draw_texture_rect(texture, Rect2((-shown / 2.0).round(), shown), false)


## The top of [param sprite]'s head on screen, a hat's top when it wears one higher.
static func head_top(sprite: CharacterSprite) -> float:
	var top: float = SpriteBounds.body_rect(sprite).position.y
	var hat: Rect2i = sprite.look.crowned.box
	if hat.size != Vector2i.ZERO:
		top = minf(top, roundf(SpriteBounds.top_of(sprite, hat, sprite.position.y)))
	return top
