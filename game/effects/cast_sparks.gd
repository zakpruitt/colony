extends DrawerCanvas
## Short accents behind the ability shapes. A flurry landing together has a single
## point of contact per victim, even if several abilities reach it in the same frame: the
## heaviest of them. Every contact is a confirmed blow or heal, never a prediction at release.
##
## A heavy blow (at least [constant AbilityEffects.HEAVY] times its striker's damage) bites: black
## opens round where it lands for its first moment and long hot spikes stand out of the black; with
## more than [constant CROWDED] contacts showing it is drawn as an ordinary one.
##
## Under every caster the floor gathers light: two short runs close on its feet through the
## wind-up and are thrown out again at the use, further for a heavy ability than a light one. A
## wind-up that is lost lets its light go.

const LIMIT: int = 32
const CONTACT_LIFE: float = 0.26
const RAYS: Array[Vector2] = [
	Vector2(1, -0.53), Vector2(0.65, 0.65), Vector2(-0.5, -0.42), Vector2(-0.32, 0.55)
]

## A heavy blow's black, in pixels across and up from its middle, and the share of a contact's life
## it shows; its spikes' ways out, in shares of [constant SPIKE] pixels.
const BITE := Vector2(11, 8)
const BITE_LIFE: float = 0.34
const SPIKE: float = 17.0
const SPIKES: Array[Vector2] = [
	Vector2(1.3, -0.18), Vector2(-0.75, 0.12), Vector2(0.3, -0.85), Vector2(0.45, 0.75)
]
const CROWDED: int = 2
## The gathered light: how far out it starts for a light ability and a heavy one, how near the feet
## it comes, a run's length, the pixels past its start it is thrown and the seconds that takes.
const GATHER_LIGHT: float = 13.0
const GATHER_HEAVY: float = 24.0
const GATHER_NEAR: float = 3.0
const GATHER_RUN: float = 6.0
const THROWN_PAST: float = 6.0
const THROWN_LIFE: float = 0.24


## The light one caster gathers.
class Gather:
	var caster: int
	var ability: StringName
	var at: Vector2
	var palette: DeepglowTone
	var heavy: bool
	## Game seconds since the wind-up began, of how many; and since the use, -1 before it.
	var age: float = 0.0
	var windup: float = 0.1
	var thrown: float = -1.0


class Flash:
	var at: Vector2
	var palette: DeepglowTone
	var age: float = 0.0
	var facing: float = 1.0
	var target: int
	var healing: bool
	var heavy: bool


## At most one a caster.
var gathers: Array[Gather] = []
var flashes: Array[Flash] = []


func _init() -> void:
	z_index = World.EFFECTS_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER


## Takes a blow or heal that a use of ability [param id] dealt there and then, or one of a later
## landing that the drawer's [LandingBook] settled.
func contact(drawer: ClassDrawer, event: SimEvent, id: StringName) -> void:
	if event.kind != SimEvent.Kind.HIT and event.kind != SimEvent.Kind.HEALED:
		return
	var look: AbilityLook = drawer._looks.get(id)
	if look == null or look._look_canvas == null:
		return
	if drawer.world().character(event.target_id) == null:
		return
	var healing: bool = event.kind == SimEvent.Kind.HEALED
	var heavy: bool = not healing and _is_heavy(drawer.world(), event, id)
	for i: int in range(flashes.size() - 1, -1, -1):
		var other: Flash = flashes[i]
		if other.age > 0.0:
			break
		if other.target == event.target_id and other.healing == healing:
			if heavy and not other.heavy:
				other.heavy = true
				other.palette = look.tone()
			return
	var flash := Flash.new()
	flash.at = drawer.middle_of(event.target_id)
	flash.target = event.target_id
	flash.palette = look.tone()
	flash.healing = healing
	flash.heavy = heavy
	var source: CharacterSprite = drawer.world().character(event.source_id)
	if source != null and source.position.x > flash.at.x:
		flash.facing = -1.0
	if flashes.size() >= LIMIT:
		flashes.pop_front()
	flashes.append(flash)
	_redraw()


## The caster of [param event] (an ABILITY_STARTED of [param ability], one [param drawer] draws)
## begins to gather light; what it gathered before is let go.
func gather(drawer: ClassDrawer, event: SimEvent, ability: AbilityDef) -> void:
	lose(event.source_id)
	var look: AbilityLook = drawer._looks.get(ability.id)
	var user: CharacterSprite = drawer.world().character(event.source_id)
	if look == null or look._look_canvas == null or user == null:
		return
	var made := Gather.new()
	made.caster = event.source_id
	made.ability = ability.id
	made.at = Vector2(user.position.x, drawer.floor_row() - 1.0)
	made.palette = look.tone()
	made.heavy = AbilityEffects.is_heavy(ability)
	made.windup = maxf(ability.windup, 0.1)
	gathers.append(made)
	_redraw()


## Fighter [param id] uses [param ability_id]: the light it gathered for it is thrown out.
func throw(id: int, ability_id: StringName) -> void:
	for made: Gather in gathers:
		if made.caster == id and made.ability == ability_id:
			made.thrown = 0.0


## Lets go of the light fighter [param id] was gathering for a use that has not come.
func lose(id: int) -> void:
	for i: int in range(gathers.size() - 1, -1, -1):
		if gathers[i].caster == id:
			gathers.remove_at(i)
			_redraw()


## The fight is over: what waits on a use goes, what was thrown plays out.
func fight_over() -> void:
	for i: int in range(gathers.size() - 1, -1, -1):
		if gathers[i].thrown < 0.0:
			gathers.remove_at(i)
			_redraw()


## Clears everything when the world jumps.
func clear() -> void:
	if not (flashes.is_empty() and gathers.is_empty()):
		flashes.clear()
		gathers.clear()
		_redraw()


## Ages in the same game seconds as the class drawers.
func advance(delta: float) -> void:
	if flashes.is_empty() and gathers.is_empty():
		return
	for i: int in range(gathers.size() - 1, -1, -1):
		var made: Gather = gathers[i]
		made.age += delta * GamePace.RATE
		if made.thrown >= 0.0:
			made.thrown += delta * GamePace.RATE
		# A use that never comes is let go a moment after it was due.
		if made.thrown >= THROWN_LIFE or (made.thrown < 0.0 and made.age > made.windup + 0.3):
			gathers.remove_at(i)
	for i: int in range(flashes.size() - 1, -1, -1):
		var flash: Flash = flashes[i]
		flash.age += delta * GamePace.RATE
		if flash.age >= CONTACT_LIFE:
			flashes.remove_at(i)
	_redraw()


func _draw() -> void:
	if recording:
		recorded.clear()
	for made: Gather in gathers:
		_draw_gather(made)
	var crowded: bool = flashes.size() > CROWDED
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
		if flash.heavy and not crowded:
			_draw_bite(flash, t)
			continue
		for ray: Vector2 in RAYS:
			var axis := Vector2(ray.x * flash.facing, ray.y)
			var tip: Vector2 = flash.at + axis * (4.0 + 10.0 * travel)
			px_line(tip - axis * 6.0 * (1.0 - t), tip, ink.colour if t < 0.3 else ink.dim)
			px(tip, bright if t < 0.75 else ink.dim)


## A heavy blow [param t] of its life old: a black four-pointed hole in the light, and spikes that
## stand out of it at once and are eaten from the middle out.
func _draw_bite(flash: Flash, t: float) -> void:
	var ink: DeepglowTone = flash.palette
	if t < BITE_LIFE:
		var size: Vector2 = BITE * (1.0 - t / BITE_LIFE * 0.4)
		var x: int = roundi(flash.at.x)
		var y: int = roundi(flash.at.y)
		for row: int in range(-roundi(size.y), roundi(size.y) + 1):
			var share: float = 1.0 - absf(row) / size.y
			var half: int = roundi(size.x * share * share)
			px_rect(Rect2i(x - half, y + row, half * 2 + 1, 1), dark)
	var out: float = 0.75 + 0.25 * DrawerMath.ease_out(t * 2.0)
	var eaten: float = lerpf(0.3, 1.0, t)
	var lead: Color = Color.WHITE if t < 0.2 else ink.hot
	for spike: Vector2 in SPIKES:
		var axis := Vector2(spike.x * flash.facing, spike.y) * SPIKE
		var root: Vector2 = flash.at + axis * out * eaten
		var tip: Vector2 = flash.at + axis * out
		px_line(root, tip, lead if t < 0.5 else ink.colour)
		if t < 0.35:
			px_line(root + Vector2.DOWN, root.lerp(tip, 0.5) + Vector2.DOWN, ink.colour)


## The runs of light on the floor either side of a caster: closing on its feet, brighter as they
## near, then thrown out and eaten from behind.
func _draw_gather(made: Gather) -> void:
	var far: float = GATHER_HEAVY if made.heavy else GATHER_LIGHT
	var ink: DeepglowTone = made.palette
	var near: float
	var run: float = GATHER_RUN
	var colour: Color
	if made.thrown < 0.0:
		var t: float = minf(made.age / made.windup, 1.0)
		near = lerpf(far, GATHER_NEAR, t * t)
		colour = ink.colour if t < 0.6 else ink.hot
	else:
		var t: float = made.thrown / THROWN_LIFE
		near = lerpf(GATHER_NEAR, far + THROWN_PAST, DrawerMath.ease_out(t))
		run = GATHER_RUN * 1.5 * (1.0 - t) + 1.0
		colour = Color.WHITE if t < 0.25 else ink.colour
	var x: int = roundi(made.at.x)
	var y: int = roundi(made.at.y)
	var from: int = roundi(near)
	var long: int = maxi(roundi(run), 1)
	for side: int in [-1, 1]:
		var low: int = x + from if side > 0 else x - from - long + 1
		px_rect(Rect2i(low, y, long, 1), colour)
		if made.heavy:
			var lead: int = x + side * from
			px_rect(Rect2i(lead, y - 3, 1, 3), colour)


## True if [param event], a HIT credited to [param ability_id], is a heavy blow: at least
## [constant AbilityEffects.HEAVY] times its striker's damage, or, once the battle is gone, one of
## an ability that deals them.
static func _is_heavy(stage: World, event: SimEvent, ability_id: StringName) -> bool:
	var battle: Battle = stage.simulation.expedition.battle
	var striker: Combatant = battle.combatant(event.source_id) if battle != null else null
	if striker == null:
		return AbilityEffects.is_heavy(Content.ability(ability_id))
	return event.amount >= striker.damage * AbilityEffects.HEAVY
