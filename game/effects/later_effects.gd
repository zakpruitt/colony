class_name LaterEffects
extends Node2D
## The plain look of every effect that comes later ([method AbilityEffect.comes_later]), until a
## class's own replaces it ability by ability:
##
## - EFFECT_LAID with a radius (a patch on the floor, an area that waits or repeats) lays a mark
##   on the fight room's floor, as far each way from its place as its radius, cut at the room's
##   walls (one wholly outside the room lays nothing). It is in the user's class colour, dim (a
##   monster's: the area's light), lasts until the simulation's tick reaches the end
##   of the life the event gives, then fades over [constant FADE_SECONDS] of real time. It never
##   moves.
## - EFFECT_LANDED brightens, for [constant FLASH_SECONDS], the mark of the same user, ability and
##   effect nearest its place, and bursts: a ring out to its radius (no further than the nearer
##   wall) for one with a radius, a small flash at aiming height for one with none. Bursts are
##   passing effects in [member World.fx].
##
## An ability a class's drawer draws ([method ClassDrawers.takes]) has neither.
##
## The size and place come from the event, never from [method Content.ability]: a hero's ability
## is an augmented copy, wider and with more effects than the stored one.
##
## A child of the [World] just before [member World.effects_layer], at its height and on the
## glow's layer too ([constant WorldGlow.LAYER]). The world advances it after each sync's events;
## every mark is cleared when the fight ends, the party wipes or the world catches up.

## The most marks at once: a new one past it takes the oldest's place.
const MAX_MARKS: int = 12
## Seconds a mark takes to fade once its life is over, and stays bright after a landing.
const FADE_SECONDS: float = 0.25
const FLASH_SECONDS: float = 0.2
## The pool's budget the bursts are counted in.
const BUDGET: StringName = &"ability"
## A landing's ring: its seconds; a flash on a fighter: its seconds and size in pixels.
const RING_LIFE: float = 0.35
const FLASH_LIFE: float = 0.15
const FLASH_SIZE: int = 7
## The least a ring reaches, in pixels, however near a wall it lands.
const RING_LEAST: float = 4.0
## Pixels between the motes along a mark's top.
const MOTE_GAP: int = 3
## Ability id -> { effect index -> Callable(world: World, event: SimEvent) } for an ability's own
## look, asked before the plain one is drawn.
const OWN: Dictionary[StringName, Dictionary] = {}

## The table asked, [constant OWN] to begin with; a test may put a look in.
var own: Dictionary[StringName, Dictionary] = OWN.duplicate()
## How many times it has asked to be redrawn: the tests read that a still mark is not.
var redraws: int = 0

var _world: World
var _marks: Array[Mark] = []
## The tones asked for once, by class id and by area id.
var _class_tones: Dictionary[StringName, DeepglowTone] = {}
var _area_tones: Dictionary[StringName, DeepglowTone] = {}


## One mark on the floor.
class Mark:
	extends RefCounted
	## The fighter who laid it, its ability and the effect's index there.
	var source: int = -1
	var ability_id: StringName = &""
	var index: int = 0
	## Its place, how far it reaches each way from it, in pixels, and the pixels it covers once cut
	## at the room's walls (x the left, y the right).
	var centre: float = 0.0
	var reach: float = 0.0
	var span: Vector2 = Vector2.ZERO
	## The pixel row of the floor it lies on.
	var floor_y: float = 0.0
	var tone: DeepglowTone
	## The simulation tick its life ends on; then the real seconds into its fade, and of brightness
	## left.
	var end_tick: int = 0
	var faded: float = 0.0
	var flash: float = 0.0


## Call once: it hears [param world]'s events from then on.
func setup(world: World) -> void:
	_world = world
	name = "LaterEffects"
	z_index = World.EFFECTS_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER
	if not _world.sim_event.is_connected(_on_sim_event):
		_world.sim_event.connect(_on_sim_event)


## How many marks are on the floor.
func marks() -> int:
	return _marks.size()


## The marks on the floor, oldest first.
func shown() -> Array[Mark]:
	return _marks.duplicate()


## The colour [param mark] is drawn in now, its fade apart.
func colour_of(mark: Mark) -> Color:
	var share: float = clampf(mark.flash / FLASH_SECONDS, 0.0, 1.0)
	return mark.tone.dim.lerp(mark.tone.hot, share)


## Moves the fades and brightness on by [param delta] real seconds (a mark's life is the
## simulation's ticks); with [param catching_up] (a stall), clears
## every one. The world calls it after each sync's events.
func advance(delta: float, catching_up: bool) -> void:
	if catching_up:
		_clear()
		return
	var changing: bool = false
	var kept: int = 0
	var now: int = _world.simulation.tick
	for mark: Mark in _marks:
		if mark.flash > 0.0:
			mark.flash -= delta
			changing = true
		if now >= mark.end_tick:
			mark.faded += delta
			changing = true
		if mark.faded < FADE_SECONDS:
			_marks[kept] = mark
			kept += 1
	_marks.resize(kept)
	if changing:
		_redraw()


func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.EFFECT_LAID, SimEvent.Kind.EFFECT_LANDED:
			if not _world.may_animate(event):
				return
			if _world.class_drawers != null and _world.class_drawers.takes(event.ability_id):
				return  # its class's drawer draws it
			if own.has(event.ability_id) and own[event.ability_id].has(event.target_id):
				var look: Callable = own[event.ability_id][event.target_id]
				look.call(_world, event)
			elif event.kind == SimEvent.Kind.EFFECT_LAID:
				_lay(event)
			else:
				_land(event)
		SimEvent.Kind.ENCOUNTER_ENDED, SimEvent.Kind.PARTY_WIPED:
			_clear()
		SimEvent.Kind.AREA_CHANGED, SimEvent.Kind.DEPTH_CHANGED:
			_clear()


func _lay(event: SimEvent) -> void:
	if event.radius <= 0.0:
		return
	var reach: float = event.radius * World.TILE
	var span: Vector2 = _cut(event.x * World.TILE, reach)
	if span.y <= span.x:
		return
	var mark := Mark.new()
	mark.source = event.source_id
	mark.ability_id = event.ability_id
	mark.index = event.target_id
	mark.centre = event.x * World.TILE
	mark.reach = reach
	mark.span = span
	mark.floor_y = WorldPlaces.fight_line(_world.simulation.expedition)
	mark.tone = _tone_of(event.source_id)
	mark.end_tick = event.tick + event.amount
	if _marks.size() >= MAX_MARKS:
		_marks.remove_at(0)
	_marks.append(mark)
	_redraw()


func _land(event: SimEvent) -> void:
	var at: float = event.x * World.TILE
	var floor_y: float = WorldPlaces.fight_line(_world.simulation.expedition)
	var tone: DeepglowTone = _tone_of(event.source_id)
	var mark: Mark = _mark_of(event, at)
	if mark != null:
		mark.flash = FLASH_SECONDS
		_redraw()
	if event.radius > 0.0:
		var walls: Vector2 = _cut(at, INF)
		var room: float = minf(at - walls.x, walls.y - at)
		var ring := FxRing.new()
		ring.name = "LaterRing"
		ring.color = tone.colour
		ring.reach = maxf(minf(event.radius * World.TILE, room), RING_LEAST)
		ring.life = RING_LIFE
		ring.position = Vector2(at, floor_y - 1.0)
		_world.fx.add(ring, BUDGET)
		return
	var flash := FxParticle.new()
	flash.name = "LaterFlash"
	flash.kind = &"later_flash"
	flash.shape = FxParticle.Shape.PUFF
	flash.color = tone.hot
	flash.size = FLASH_SIZE
	flash.life = FLASH_LIFE
	if _world.fx.add(flash, BUDGET):
		flash.start(Vector2(at, floor_y - World.AIM_HEIGHT))


## The mark of the same user, ability and effect as [param event] (a landing) nearest
## [param at], in pixels, or null.
func _mark_of(event: SimEvent, at: float) -> Mark:
	var found: Mark = null
	for mark: Mark in _marks:
		var same: bool = mark.source == event.source_id and mark.index == event.target_id
		if not same or mark.ability_id != event.ability_id:
			continue
		if found == null or absf(mark.centre - at) < absf(found.centre - at):
			found = mark
	return found


## The pixels from [param at] less [param reach] to [param at] plus it, cut at the walls of the
## fight's room (its floor row is open from wall to wall); uncut with no room.
func _cut(at: float, reach: float) -> Vector2:
	var span := Vector2(at - reach, at + reach)
	var room: LabyrinthChamber = _world.simulation.expedition.chamber()
	if room == null:
		return span
	span.x = maxf(span.x, room.rect.position.x * World.TILE)
	span.y = minf(span.y, room.rect.end.x * World.TILE)
	return span


## The tone of fighter [param id]'s marks: a hero's class, else the area's light.
func _tone_of(id: int) -> DeepglowTone:
	var hero: Hero = null
	if id >= 0 and id < Expedition.FIRST_MONSTER_ID:
		hero = _world.simulation.party.hero(id)
	if hero != null:
		if not _class_tones.has(hero.class_id):
			_class_tones[hero.class_id] = Deepglow.of_class(hero.class_id)
		return _class_tones[hero.class_id]
	var area: StringName = _world.simulation.expedition.place
	if not _area_tones.has(area):
		_area_tones[area] = Deepglow.of_area(area)
	return _area_tones[area]


func _clear() -> void:
	if _marks.is_empty():
		return
	_marks.clear()
	_redraw()


func _redraw() -> void:
	redraws += 1
	queue_redraw()


func _draw() -> void:
	for mark: Mark in _marks:
		var colour: Color = colour_of(mark)
		colour.a = 1.0 - clampf(mark.faded / FADE_SECONDS, 0.0, 1.0)
		var left: float = roundf(mark.span.x)
		var right: float = roundf(mark.span.y)
		var y: float = roundf(mark.floor_y)
		if right <= left:
			continue
		draw_rect(Rect2(left, y - 1.0, right - left, 2.0), colour)
		var x: float = left + 1.0 + float(mark.index % MOTE_GAP)
		while x < right - 1.0:
			draw_rect(Rect2(x, y - 2.0, 1.0, 1.0), colour)
			x += MOTE_GAP
		draw_rect(Rect2(left, y - 3.0, 1.0, 2.0), colour)
		draw_rect(Rect2(right - 1.0, y - 3.0, 1.0, 2.0), colour)
