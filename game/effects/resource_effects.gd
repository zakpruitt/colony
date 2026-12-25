class_name ResourceEffects
extends Node
## Resource drops on screen, as gold's coins are: each
## [constant SimEvent.Kind.RESOURCE_GAINED] still recent puts a few [FxResource] icons where the
## monster fell (over the hero who finished a quest, or on the cache that held them), which
## rise, hang and fly to the
## resource's place beside the gold (a fine or a grand quest's is one large picture rising from
## its prop, its count beside it), and each one's share is counted in as it arrives
## ([signal resource_collected]). A drop too old to animate is counted in at once.
##
## [CombatEffects] makes it; its icons are on [member World.effects_layer], through the world's
## [FxPool], which moves them.

## One icon has reached its place: [param index] is the resource's position in
## [method Content.resource_ids], [param amount] the icon's share. A drop too old to animate is
## told here too, with no icon.
signal resource_collected(index: int, amount: int)
## An icon of the resource at [param index] has flown to its place and landed, after its
## [signal resource_collected]; never for a drop counted in at once.
signal resource_landed(index: int)

## A drop of this many or more shows this many icons; fewer, one icon each.
const ICONS_MAX: int = 5
## Pixels above a fallen monster's feet the icons start, and between them across.
const START_RAISE: float = 10.0
const SPREAD: float = 5.0
## How large the one picture of a fine or a grand quest's drop and its count are drawn at the normal
## zoom (the close one draws them as large on the screen), the seconds the count stays, and the
## pool's budget it is under.
const HAUL_SCALE: int = 2
const COUNT_LIFE: float = 1.3
const COUNT_BUDGET: StringName = &"resource_count"

## Where each resource's icons fly to, in screen pixels, by its position in
## [method Content.resource_ids]; the HUD sets it. One with no place flies to
## [member fallback_target].
var targets: Dictionary[int, Vector2] = {}
var fallback_target: Vector2 = Vector2(600, 12)
## Called with each icon after it moves, to keep it where it may be. [CombatEffects] sets it.
var keep: Callable

var _world: World
## Turns a screen pixel into the world pixel under it, through the world's camera.
var _to_world: Callable
## Where each character that fell lately stood, by id: a monster's sprite may be gone by the time
## its drop is heard.
var _fallen_at: Dictionary[int, Vector2] = {}
## The hero who did a fine or a grand quest this frame, whose next drop is that quest's, or -1; and
## where the drop rises from.
var _finder: int = -1
var _find_at: Vector2 = Vector2.ZERO


## How many a picture is of: it keeps beside [member icon] as it rises, and a moment more in its
## place under the find's words once that has flown.
class Count:
	extends FxText
	var icon: FxResource
	## Where it stands from the picture's middle.
	var beside: Vector2 = Vector2.ZERO
	## Where the picture is to be under the find's words ([method ResourceEffects._place_under]).
	var place: Callable

	func advance(delta: float) -> bool:
		if is_instance_valid(icon) and icon.phase == FxResource.Phase.RISE:
			set_anchor(icon.position + beside)
		else:
			icon = null
			var at: Vector2 = place.call()
			if at.is_finite():
				set_anchor(at + beside)
		return super(delta)


func _init() -> void:
	name = "ResourceEffects"


## Call once, before the first advance. [param to_world] turns a screen pixel into the world
## pixel under it ([CombatEffects] gives its own).
func setup(world: World, to_world: Callable) -> void:
	_world = world
	_to_world = to_world
	_world.listeners.hear(
		_on_sim_event, [SimEvent.Kind.DIED, SimEvent.Kind.QUEST_DONE, SimEvent.Kind.RESOURCE_GAINED]
	)


## Forgets where fighters fell, and the quest done, before this frame. [CombatEffects] calls it
## each frame.
func advance(_delta: float) -> void:
	_fallen_at.clear()
	_finder = -1


## The icons on their way.
func live_icons() -> Array[FxResource]:
	var found: Array[FxResource] = []
	if _world != null and _world.fx != null:
		found.assign(_world.fx.nodes(&"resource"))
	return found


## How many icons a drop of [param amount] shows: one each, at most [constant ICONS_MAX].
static func icon_count(amount: int) -> int:
	return clampi(amount, 1, ICONS_MAX)


func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.DIED:
		_fallen_at[event.source_id] = _world.feet_position(event.source_id)
		return
	if event.kind == SimEvent.Kind.QUEST_DONE:
		_found(event)
		return
	if event.kind != SimEvent.Kind.RESOURCE_GAINED:
		return
	var finds: bool = _finder >= 0 and event.source_id == _finder
	_finder = -1
	if not _world.may_animate(event) or _world.fx == null:
		resource_collected.emit(event.target_id, event.amount)
		return
	if finds:
		_haul(event)
		return
	var feet: Vector2 = SideProps.origin(_world, event)
	if not feet.is_finite():
		feet = _world.feet_position(event.source_id)
	if feet == Vector2.ZERO:
		feet = _fallen_at.get(event.source_id, Vector2.ZERO)
	if feet == Vector2.ZERO:
		resource_collected.emit(event.target_id, event.amount)
		return
	var count: int = icon_count(event.amount)
	for i: int in count:
		var across: float = (i - (count - 1) / 2.0) * SPREAD
		var share: int = CombatEffects.coin_share(event.amount, count, i)
		_icon(event.target_id, share, feet + Vector2(across, -START_RAISE).round())


## An icon of the resource at [param index] carrying [param amount], rising from [param at].
func _icon(index: int, amount: int, at: Vector2) -> FxResource:
	var icon := FxResource.new(index, amount)
	icon.name = "Resource"
	icon.start(at)
	icon.target = _target.bind(index)
	icon.follow = keep
	icon.arrived.connect(_on_icon_arrived)
	_world.fx.add(icon, &"resource")
	return icon


## A quest is done: a fine or a grand one's drop, told next, rises from its prop as one picture.
func _found(event: SimEvent) -> void:
	_finder = -1
	if event.grade == QuestDef.Size.PLAIN or _world.quest_props == null:
		return
	var key: Vector2i = _world.quest_props.party_chamber()
	if key.y >= 0:
		_finder = event.source_id
		_find_at = _world.quest_props.at(key.x, key.y).spot()


## All of [param event]'s drop as one large picture with its count beside it: it rises from the prop
## to the line kept for it under the find's words.
func _haul(event: SimEvent) -> void:
	var icon: FxResource = _icon(
		event.target_id, event.amount, _find_at - Vector2(0.0, START_RAISE)
	)
	var factor: int = HAUL_SCALE
	if _world.camera != null:
		factor /= _world.camera.zoom_level()
	icon.scale = Vector2.ONE * factor
	icon.visibility_layer &= ~WorldGlow.LAYER  # this large, its own glow turns it to a white slab
	icon.z_index = 2
	var count := Count.new()
	count.name = "ResourceCount"
	count.kind = &"count"
	count.icon = icon
	count.text = "+%s" % UiFormat.group_thousands(event.amount)
	count.color = UiColours.colour(UiColours.BONE)
	count.scale_factor = factor
	count.outline = true
	count.pops = false
	count.z_index = 2
	count.life = COUNT_LIFE
	count.beside = Vector2(
		ResourceIcon.SIZE.x * factor * 0.5 + 2.0 - count.box_at(0.0).position.x,
		-count.box_at(0.0).get_center().y
	)
	# The middle of the picture and its count together, from the picture's own.
	var across: float = count.beside.x + count.box_at(0.0).end.x
	across = (across - ResourceIcon.SIZE.x * factor * 0.5) * 0.5
	count.place = _place_under.bind(Vector2(-across, count.box_at(0.0).size.y * 0.5 + factor))
	icon.follow = _carry.bind(icon.position, count.place)
	count.start(icon.position + count.beside)
	_world.fx.add(count, COUNT_BUDGET)


## Where the middle of a find's picture is to be, [param off] the top of its line; not finite once
## the find's words are gone.
func _place_under(off: Vector2) -> Vector2:
	var effects := get_parent() as CombatEffects
	return effects.quest_effects.haul_place() + off if effects != null else Vector2.INF


## Has [param icon] rise from [param from] to where [param place] says, and wait there to fly.
func _carry(icon: FxResource, from: Vector2, place: Callable) -> void:
	if icon.phase != FxResource.Phase.RISE:
		if keep.is_valid():
			keep.call(icon)
		return
	var goal: Vector2 = place.call()
	if not goal.is_finite():
		return
	var risen: float = 1.0 - pow(1.0 - clampf(icon.age / FxResource.RISE_SECONDS, 0.0, 1.0), 2.0)
	var at: Vector2 = from.lerp(goal, risen)
	icon.start_position = at + Vector2(0.0, FxResource.RISE_PIXELS * risen)
	icon.position = at.round()


func _on_icon_arrived(index: int, amount: int) -> void:
	resource_collected.emit(index, amount)
	resource_landed.emit(index)


## Where the icons of the resource at [param index] fly to now, in world pixels.
func _target(index: int) -> Vector2:
	var screen: Vector2 = targets.get(index, fallback_target)
	return _to_world.call(screen) if _to_world.is_valid() else screen
