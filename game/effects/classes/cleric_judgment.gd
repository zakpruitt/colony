class_name ClericJudgment
extends ClericLook
## Judgment. Through the wind-up ("judge") a double ring is drawn on the floor under the target,
## dashed and turning opposite ways, the inner hot, opening to [constant RING] pixels across (the
## radius with Wider Light), a short mark standing at each end of the outer; a small halo comes
## down from high over the target toward its head. At the use ("column") a column of light
## stands in the rings from the floor up past the target to the ceiling of the room as it is
## drawn (at most [constant COLUMN_MOST] pixels), its bands as [method ClericLook.column] lays
## them, [constant COLUMN_HALF] pixels each side (more with Wider Light), thinning to nothing over
## [constant COLUMN_LIFE]; motes rise off it and two rings rise off the floor and shrink away.
##
## Wider Light stands each fighter beside the target that it struck in a thin light of its own.
## Second Column stands a second, thinner column at its landing ("second"). Halo stands a small
## halo over each ally it reaches for [constant HALO_LIFE] ("halos"). Verdict and Sentence show
## descending scales and closing brackets on the target, respectively.
##
## The rings and halo of the wind-up wait on the use (and end with the fight); a column, its
## rings and the halos play out.


## What one Judgment shows: the rings' radius and the column's measures, worked out as it began.
class Light:
	extends Pulse.Host
	## Seconds of the wind-up, the rings' radius and the column's half-width in pixels.
	var windup: float = 0.0
	var reach: float = 0.0
	var half: int = 0
	## The column's top row, worked out once.
	var top: float = 0.0
	## Wider Light: the fighters beside the target it struck, the first [member lit_count]: each
	## one's id, its light's top row and its feet when struck (it may die of the blow).
	var lit := PackedInt32Array()
	var lit_top := PackedFloat32Array()
	var lit_feet := PackedVector2Array()
	var lit_count: int = 0


## The allies Halo reached, the first [member count], and the tick it did.
class Halos:
	extends RefCounted
	var allies := PackedInt32Array()
	var count: int = 0
	var tick: int = -1


const ID: StringName = &"judgment"
## The rings: the outer's radius without Wider Light, the inner's share of it, how flat each is
## (its half-height; the front half of each is drawn hot over it), the share of the wind-up they
## take to open, and how fast each turns.
const RING: float = 14.0
const INNER: float = 0.57
const RING_DOWN: float = 4.0
const INNER_DOWN: float = 2.5
const OPENING: float = 0.9
const OUTER_TURN: float = 1.2
const INNER_TURN: float = -1.6
## The halo of the wind-up (a [constant ClericLook.HALO] outline): the share of it it starts at,
## and how high over the head it starts and ends.
const HALO_FROM: float = 0.2
const HALO_HIGH: float = 34.0
const HALO_LOW: float = 4.0
## Seconds the wind-up's look may outlast it, frames apart from the use that ends it.
const SLACK: float = 0.3
## The column: its half-width for the plain rings (it grows with them, to [constant
## COLUMN_WIDEST] at most: 9 pixels in all, so the glow pass does not turn it into a white bar),
## its seconds, its height at most, and how long the rings on the floor stay after the use.
const COLUMN_HALF: float = 3.0
const COLUMN_WIDEST: int = 4
const COLUMN_LIFE: float = 0.4
const COLUMN_MOST: float = 110.0
const FLOOR_STAYS: float = 0.5
## The rings rising off the column: seconds between them, each one's seconds, how far it rises.
const RISE_APART: float = 0.15
const RISE_LIFE: float = 0.58
const RISE_HIGH: float = 30.0
## Motes off the column at the use.
const MOTES: int = 12
## Wider Light's light on each fighter beside: its half-width and how far over the head it goes.
const LIT_HALF: int = 1
const LIT_ABOVE: float = 10.0
## Second Column's half-width as a share of the column's.
const SECOND_SHARE: float = 0.5
## Halo's halos: their seconds and how far over the head they stand.
const HALO_LIFE: float = 0.8
const HALO_OVER: float = 3.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"judge", event, ability.windup + SLACK)
	act.at = Vector2(act.at.x, drawer.floor_row())
	var light := Light.new()
	light.windup = ability.windup
	light.reach = _ring_radius(ability)
	drawer.keep(act, light)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var judge: ClassDrawer.Act = drawer.find(&"judge", event.source_id)
	if judge != null:
		judge.life = judge.age  # the use has come
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"column", event, RISE_APART + RISE_LIFE)
	act.at = Vector2(act.at.x, drawer.floor_row())
	var light := Light.new()
	light.reach = _ring_radius(ability)
	light.half = mini(roundi(COLUMN_HALF * light.reach / RING), COLUMN_WIDEST)
	light.top = _top(act.at, event.target_id)
	light.lit.resize(ClericLook.MOST)
	light.lit_top.resize(ClericLook.MOST)
	light.lit_feet.resize(ClericLook.MOST)
	act.life = maxf(act.life, FLOOR_STAYS)
	drawer.keep(act, light)
	var rng: RandomNumberGenerator = drawer.rng()
	var middle: Vector2 = drawer.middle_of(event.target_id)
	for i: int in MOTES:
		var spot := Vector2(act.at.x + rng.randf_range(-light.half, light.half), middle.y + 6.0)
		var velocity := Vector2(0.0, -rng.randf_range(30.0, 80.0))
		var colour: Color = tone().colour if i % 3 else tone().hot
		drawer.spark(spot, velocity, colour, rng.randf_range(0.5, 0.9))


## Wider Light: a thin light on each fighter beside the target that the use struck.
func struck(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HIT:
		return
	var act: ClassDrawer.Act = drawer.find(&"column", event.source_id)
	var light: Light = drawer.shape_of(act) as Light if act != null else null
	if light == null or act.age > 0.0 or event.target_id == act.target:
		return
	var sprite: CharacterSprite = drawer.world().character(event.target_id)
	if sprite == null or light.lit_count >= ClericLook.MOST:
		return
	for i: int in light.lit_count:
		if light.lit[i] == event.target_id:
			return
	light.lit[light.lit_count] = event.target_id
	light.lit_top[light.lit_count] = drawer.head_of(event.target_id).y - LIT_ABOVE
	light.lit_feet[light.lit_count] = sprite.position
	light.lit_count += 1


## Second Column: a thinner column where it landed.
func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	if augment != &"second_column":
		return
	var act: ClassDrawer.Act = drawer.begin(&"second", event, COLUMN_LIFE)
	var light := Light.new()
	var ability: AbilityDef = Content.ability(ID)
	light.reach = maxf(RING, event.radius * World.TILE)
	var full: float = mini(roundi(COLUMN_HALF * light.reach / RING), COLUMN_WIDEST)
	light.half = maxi(roundi(full * SECOND_SHARE), 1)
	light.top = _top(act.at, -1)
	light.windup = ability.windup
	drawer.keep(act, light)


## Halo: a halo over each ally it reached as the use came.
func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.WEAKENED:
		Pulse.add(drawer, event, &"column", &"verdict", _sentence)
	elif event.status == AbilityEffect.Status.MARKED:
		Pulse.add(drawer, event, &"column", &"sentence", _sentence)
	if event.status != AbilityEffect.Status.MENDING:
		return
	var act: ClassDrawer.Act = drawer.find(&"halos", event.source_id)
	var halos: Halos = drawer.shape_of(act) as Halos if act != null else null
	if halos == null or halos.tick != event.tick:
		act = drawer.begin(&"halos", event, HALO_LIFE)
		halos = Halos.new()
		halos.tick = event.tick
		halos.allies.resize(ClericLook.MOST)
		drawer.keep(act, halos)
	for i: int in halos.count:
		if halos.allies[i] == event.target_id:
			return
	if halos.count < ClericLook.MOST:
		halos.allies[halos.count] = event.target_id
		halos.count += 1


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look != &"judge" or not drawer.standing(act.target):
		return
	act.at.x = drawer.world().character(act.target).position.x


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"judge":
			_draw_judge(act)
		&"column":
			_draw_column(act)
		&"second":
			var light: Light = drawer.shape_of(act) as Light
			if light != null:
				_draw_light(act.at, light.top, light.half, act.age)
				var t: float = act.age / COLUMN_LIFE
				for side: int in [-1, 1]:
					var tip := act.at + Vector2(side * light.reach * sin(t * PI), -3)
					drawer.line(tip, tip + Vector2(-side * 5, -10 * (1.0 - t)), tone().colour)
		&"halos":
			_draw_halos(act)


## The halo of the wind-up's height over the floor at [param act]'s age, or -1 before it shows.
func halo_height(act: ClassDrawer.Act) -> float:
	var light: Light = drawer.shape_of(act) as Light
	if light == null or light.windup <= 0.0:
		return -1.0
	var share: float = (act.age / light.windup - HALO_FROM) / (1.0 - HALO_FROM)
	if share < 0.0:
		return -1.0
	var head: float = drawer.floor_row() - drawer.head_of(act.target).y
	var down: float = clampf(share, 0.0, 1.0)
	return head + lerpf(HALO_HIGH, HALO_LOW, down * down)


## The rings' radius as Judgment is held: Wider Light's radius, or [constant RING].
func _ring_radius(ability: AbilityDef) -> float:
	var wider: AbilityEffect = DrawerEffects.added_by(ability, &"wider_light")
	if wider == null:
		return RING
	return maxf(RING, wider.radius * World.TILE)


## The top row of a column standing at [param floor_at]: the room's ceiling over it as drawn,
## no more than [constant COLUMN_MOST] up, and at least past fighter [param id]'s head.
func _top(floor_at: Vector2, id: int) -> float:
	var from := Vector2(floor_at.x, floor_at.y - 2.0)
	var ceiling: float = (
		ClericDrawer.ray_end(ClericDrawer.room_of(drawer.world()), from, Vector2.UP).y
	)
	var top: float = maxf(ceiling, floor_at.y - COLUMN_MOST)
	if id >= 0:
		top = minf(top, drawer.head_of(id).y - LIT_ABOVE)
	return roundf(top)


func _draw_judge(act: ClassDrawer.Act) -> void:
	var light: Light = drawer.shape_of(act) as Light
	if light == null:
		return
	var open: float = DrawerMath.ease_out(act.age / maxf(light.windup * OPENING, 0.01))
	_draw_rings(act.at, light.reach * open, act.age)
	var stub: int = roundi(light.reach * open)
	var row: int = roundi(act.at.y)
	var x: int = roundi(act.at.x)
	if stub > 2:
		for side: int in range(-1, 2, 2):
			drawer.px_rect(Rect2i(x + side * stub, row - 5, 1, 1), tone().colour)
			drawer.px_rect(Rect2i(x + side * stub, row - 4, 1, 2), tone().hot)
	var high: float = halo_height(act)
	if high < 0.0:
		return
	var share: float = clampf(act.age / light.windup, 0.0, 1.0)
	var colour: Color = tone().colour if share < 0.7 else tone().hot
	drawer.ring(Vector2(act.at.x, act.at.y - roundf(high)), ClericLook.HALO, colour)


func _draw_rings(at: Vector2, reach: float, age: float) -> void:
	if reach < 1.0:
		return
	var middle := Vector2(at.x, at.y - RING_DOWN)
	var outer := Vector2(reach, RING_DOWN)
	var turned: Vector3 = DrawerCanvas.dashes(outer, 8, 2, age * OUTER_TURN)
	drawer.ring(middle, outer, tone().colour, turned)
	drawer.ring(middle, outer, tone().hot, turned, DrawerCanvas.LOWER_HALF)
	var inner := Vector2(reach * INNER, INNER_DOWN)
	turned = DrawerCanvas.dashes(inner, 5, 2, age * INNER_TURN)
	drawer.ring(middle, inner, tone().colour, turned)
	drawer.ring(middle, inner, tone().hot, turned, DrawerCanvas.LOWER_HALF)


func _draw_column(act: ClassDrawer.Act) -> void:
	var light: Light = drawer.shape_of(act) as Light
	if light == null:
		return
	if act.age < FLOOR_STAYS:
		_draw_rings(act.at, light.reach, act.age)
	for k: int in 2:
		var since: float = act.age - k * RISE_APART
		if since < 0.0 or since >= RISE_LIFE:
			continue
		var share: float = since / RISE_LIFE
		var y: float = act.at.y - 4.0 - roundf(RISE_HIGH * DrawerMath.ease_out(share))
		var wide: float = (light.reach * 0.7 - 4.0 * share) * (1.0 if k == 0 else 0.8)
		var colour: Color = tone().colour if share < 0.6 else tone().dim
		drawer.ring(Vector2(act.at.x, y), Vector2(maxf(wide, 1.0), 1.5), colour)
	_draw_light(act.at, light.top, light.half, act.age)
	if act.age < COLUMN_LIFE:
		var shoulder := Vector2(act.at.x, maxf(light.top + 4.0, act.at.y - 24.0))
		var span: float = light.reach * 0.86 * sin(PI * act.age / COLUMN_LIFE)
		for s: int in [-1, 1]:
			var edge := shoulder + Vector2(s * span, 0)
			drawer.line(shoulder + Vector2(s, 0), edge, tone().colour)
			_star(edge, 2.0)
	for i: int in light.lit_count:
		_draw_light(light.lit_feet[i], light.lit_top[i], LIT_HALF, act.age)


## A column [param since] seconds old from [param bottom] up to [param top], [param half] wide
## each side at first, thinning to nothing over [constant COLUMN_LIFE].
func _draw_light(bottom: Vector2, top: float, half: int, since: float) -> void:
	if since < 0.0 or since >= COLUMN_LIFE:
		return
	var left: int = roundi(half * (1.0 - since / COLUMN_LIFE))
	column(Vector2(bottom.x, bottom.y - 1.0), top, left)


## Halo: a small halo standing over each ally reached that still stands, blinking out at the end.
func _draw_halos(act: ClassDrawer.Act) -> void:
	var halos: Halos = drawer.shape_of(act) as Halos
	if halos == null:
		return
	var share: float = act.age / act.life
	if share > 0.8 and int(act.age * 20.0) % 2 == 1:
		return
	var colour: Color = tone().hot if share < 0.25 else tone().colour
	for i: int in halos.count:
		var id: int = halos.allies[i]
		if drawer.standing(id):
			var over: Vector2 = drawer.head_of(id) - Vector2(0.0, HALO_OVER)
			drawer.ring(over, ClericLook.HALO, colour)


func _sentence(part: StringName, id: int, t: float) -> void:
	var at: Vector2 = drawer.middle_of(id)
	var span: float = sin(PI * t)
	for side: int in [-1, 1]:
		if part == &"verdict":
			var tip := at + Vector2(side * 3, t * 10)
			drawer.line(tip, tip + Vector2(side * 5, -5) * span, tone().colour)
			drawer.line(tip, tip + Vector2(side * 4, 1) * span, tone().hot)
		else:
			var point := at + Vector2(side * (16 - 10 * span), -4)
			for dy: int in [-1, 1]:
				drawer.line(point, point + Vector2(side * 4, dy * 4), tone().colour)
			drawer.px(point, tone().hot)
