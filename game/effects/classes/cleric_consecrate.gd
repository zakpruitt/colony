class_name ClericConsecrate
extends ClericLook
## Consecrate. At the use ("strip") a short white line stands on the floor at the planted staff's
## foot for [constant PLANT_LIFE], and a strip of floor across the radius held under the target
## turns gold, opening over [constant OPENING]: a hot line on the floor's top row with a line of
## the class colour over it, hot ends [constant EDGE] pixels long and a dim row over its middle,
## cut at the room's walls as drawn, motes rising off it, plain on the floor all its life. It stays
## for as long as the ability has landings to come. At each landing it flares: the whole line white
## for [constant FLARE_LIFE], light standing up off the strip in thin rays from its middle outward
## ([constant CURTAIN_LIFE]), and a short flame over where each fighter it struck within its span
## stood, for [constant FLAME_LIFE].
##
## Wider Ground widens the strip with the radius. Longer Rite keeps it through its three more
## landings, flaring at each. Pyre stands flames along the whole strip, twice as tall, for
## [constant PYRE_LIFE] at its landing, and the strip goes out after. Blessed Floor and Sanctified
## raise a small ring over each ally they reach at the use ("hallows").
##
## The strip waits on the fight; a flare, a flame and the rings play out.


## What one strip shows as it goes.
class Strip:
	extends Pulse.Host
	## Pixels from its middle to its ends, each way, cut at the room's walls.
	var left: float = 0.0
	var right: float = 0.0
	## The tick its last landing is due on.
	var last_tick: int = -1
	## The act's age at the last flare and at Pyre's landing, and how many flares it has made.
	var flared: float = -INF
	var pyre: float = -INF
	var flares: int = 0
	var extensions: int = 0
	## Where the fighters the last flare struck stood, the first [member struck_count]: each one's
	## feet's x as the landing was told (a fighter the flare kills is marked dead before it draws).
	var struck_x := PackedFloat32Array()
	var struck_count: int = 0
	## Game seconds of motes owed.
	var shed: float = 0.0


## The allies Blessed Floor and Sanctified reached, the first [member count], and the tick they
## did.
class Blessing:
	extends RefCounted
	var allies := PackedInt32Array()
	var count: int = 0
	var tick: int = -1


const ID: StringName = &"consecrate"
## The augments whose landings keep the strip after the ability's own.
const KEEPING: Array[StringName] = [&"longer_rite", &"pyre"]
## The planted staff's line: its seconds, its height, its white share.
const PLANT_LIFE: float = 0.35
const PLANT_TALL: int = 7
const PLANT_WHITE: float = 0.3
## The strip: seconds to open, its hot ends' length, its dim middle's share of it, motes a second.
const OPENING: float = 0.15
const EDGE: int = 3
const MIDDLE: float = 0.6
const MOTES: float = 20.0
## A flare: seconds the line is white, and the flames over those struck: their seconds and
## height.
const FLARE_LIFE: float = 0.15
const FLAME_LIFE: float = 0.3
const FLAME_TALL: float = 7.0
## The rays at a flare: their seconds, how far apart they stand, their least and most height, and
## the share of their seconds the ends of the strip wait after its middle.
const CURTAIN_LIFE: float = 0.3
const CURTAIN_APART: int = 5
const CURTAIN_TALL: Vector2 = Vector2(9, 24)
const CURTAIN_LAG: float = 0.4
## Pyre: its flames' seconds, how far apart they stand, and their height.
const PYRE_LIFE: float = 0.5
const PYRE_APART: int = 4
const PYRE_TALL: float = FLAME_TALL * 2.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"plant", event, ability.windup)
	act.at = ClericDrawer.staff_foot(act.from, act.facing)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var aimed: CharacterSprite = drawer.world().character(event.target_id)
	var own: AbilityEffect = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	if aimed == null or own == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"strip", event, INF)
	act.at = Vector2(aimed.position.x, drawer.floor_row())
	act.from = ClericDrawer.staff_foot(act.from, act.facing)
	act.reach = own.radius * World.TILE
	var strip := Strip.new()
	strip.struck_x.resize(ClericLook.MOST)
	strip.last_tick = DrawerEffects.last_landing(own, event.tick)
	for augment: StringName in KEEPING:
		var more: AbilityEffect = DrawerEffects.added_by(ability, augment)
		if more != null:
			strip.last_tick = maxi(strip.last_tick, DrawerEffects.last_landing(more, event.tick))
	act.end_tick = strip.last_tick + PAST_LAST
	drawer.keep(act, strip)
	_cut(act, strip)


## Where the ground lies, as the battle lays it.
func laid(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"strip", event.source_id)
	var strip: Strip = drawer.shape_of(act) as Strip if act != null else null
	if strip == null or act.age > 0.0:
		return
	act.at.x = event.x * World.TILE
	_cut(act, strip)


## Each landing flares the strip standing where it lands (a use before may still be landing
## elsewhere), a flame over each fighter it struck within the strip's span (the Cleric's own
## shot may kill a fighter elsewhere in the tick); Pyre's stands its flames. The last lets the
## strip go after.
func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find_on(&"strip", event.source_id, -2, event.x * World.TILE)
	var strip: Strip = drawer.shape_of(act) as Strip if act != null else null
	if strip == null:
		return
	strip.flared = act.age
	strip.flares += 1
	if augment == &"longer_rite":
		strip.extensions += 1
	strip.struck_count = 0
	var slack: float = World.TILE * 0.5
	for i: int in drawer.reached_count():
		var x: float = drawer.reached_at(i).x
		var inside: bool = (
			x >= act.at.x - strip.left - slack and x <= act.at.x + strip.right + slack
		)
		if inside and strip.struck_count < ClericLook.MOST:
			strip.struck_x[strip.struck_count] = x
			strip.struck_count += 1
	var after: float = FLAME_LIFE
	if augment == &"pyre":
		strip.pyre = act.age
		after = PYRE_LIFE
	if event.tick >= strip.last_tick or augment == &"pyre":
		act.end_tick = -1
		act.life = act.age + after


## A flare and its flames under way play out; the strip's waiting ends with the fight.
func ending(act: ClassDrawer.Act) -> void:
	var strip: Strip = drawer.shape_of(act) as Strip
	if act.look != &"strip" or strip == null:
		return
	DrawerMath.play_out(act, maxf(strip.flared + FLAME_LIFE, strip.pyre + PYRE_LIFE))


## Blessed Floor and Sanctified: a ring rising over each ally reached as the use came.
func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.SHIELDED:
		Pulse.add(drawer, event, &"strip", &"sanctified", _bless)
	elif event.status == AbilityEffect.Status.MENDING:
		Pulse.add(drawer, event, &"strip", &"blessed_floor", _bless)
	var helps: bool = event.status == AbilityEffect.Status.MENDING
	if not helps and event.status != AbilityEffect.Status.SHIELDED:
		return
	var act: ClassDrawer.Act = drawer.find(&"hallows", event.source_id)
	var blessing: Blessing = drawer.shape_of(act) as Blessing if act != null else null
	if blessing == null or blessing.tick != event.tick:
		act = drawer.begin(&"hallows", event, ClericLook.UP_LIFE)
		blessing = Blessing.new()
		blessing.tick = event.tick
		blessing.allies.resize(ClericLook.MOST)
		drawer.keep(act, blessing)
	for i: int in blessing.count:
		if blessing.allies[i] == event.target_id:
			return
	if blessing.count < ClericLook.MOST:
		blessing.allies[blessing.count] = event.target_id
		blessing.count += 1


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var strip: Strip = drawer.shape_of(act) as Strip
	if act.look != &"strip" or strip == null or act.age - strip.pyre < PYRE_LIFE:
		return
	strip.shed += delta
	var every: float = 1.0 / MOTES
	var rng: RandomNumberGenerator = drawer.rng()
	while strip.shed >= every:
		strip.shed -= every
		var x: float = act.at.x + rng.randf_range(-strip.left, strip.right)
		var velocity := Vector2(rng.randf_range(-3.0, 3.0), -rng.randf_range(18.0, 40.0))
		var colour: Color = tone().hot if rng.randi() % 3 == 0 else tone().colour
		drawer.spark(Vector2(x, act.at.y - 2.0), velocity, colour, rng.randf_range(0.4, 0.8))


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"plant":
		var t: float = act.age / act.life
		var p := act.at + Vector2(0, -3.0 - (1.0 - t * t) * 17.0)
		drawer.ring(p, Vector2(9.0 - 5.0 * t, 2), tone().colour)
		_star(p, 1.0 + t * 4.0)
		return
	if act.look == &"hallows":
		var blessing: Blessing = drawer.shape_of(act) as Blessing
		if blessing != null:
			for i: int in blessing.count:
				ring_up(blessing.allies[i], act.age)
		return
	var strip: Strip = drawer.shape_of(act) as Strip
	if strip == null:
		return
	_draw_plant(act)
	var open: float = DrawerMath.ease_out(act.age / OPENING)
	var left: int = roundi(strip.left * open)
	var right: int = roundi(strip.right * open)
	var x: int = roundi(act.at.x)
	var row: int = roundi(act.at.y) - 1
	var since: float = act.age - strip.flared
	var flaring: bool = since < FLARE_LIFE
	var pyre: float = act.age - strip.pyre
	var wide: int = left + right + 1
	drawer.px_rect(Rect2i(x - left, row, wide, 1), Color.WHITE if flaring else tone().hot)
	drawer.px_rect(Rect2i(x - left, row - 1, wide, 1), tone().colour if flaring else tone().dim)
	var edge: int = mini(EDGE, wide)
	drawer.px_rect(Rect2i(x - left, row - 2, edge, 2), tone().hot)
	drawer.px_rect(Rect2i(x + right - edge + 1, row - 2, edge, 2), tone().hot)
	var middle_l: int = roundi(left * MIDDLE)
	var middle_r: int = roundi(right * MIDDLE)
	var over: Color = tone().hot if flaring else tone().dim
	drawer.px_rect(Rect2i(x - middle_l, row - 2, middle_l + middle_r + 1, 1), over)
	if pyre >= PYRE_LIFE:
		for side: int in [-1, 1]:
			var edge_at := Vector2(x + (right if side > 0 else -left), row - 3)
			drawer.line(edge_at, edge_at + Vector2.UP * 4, tone().dim)
			_star(edge_at + Vector2.UP * 4, 2.0 if flaring else 1.0)
			for i: int in strip.extensions:
				var offset: float = (i + 1.0) * 6.0
				if offset < (right if side > 0 else left):
					_star(edge_at + Vector2(-side * offset, -2), 2.0)
	if since < CURTAIN_LIFE and pyre >= PYRE_LIFE:
		_draw_curtain(x, Vector2i(left, right), row - 3, since / CURTAIN_LIFE, strip.flares)
	if since < FLAME_LIFE and pyre >= PYRE_LIFE:
		for i: int in strip.struck_count:
			_flame(roundi(strip.struck_x[i]), row - 2, FLAME_TALL, since / FLAME_LIFE, i)
	if pyre < PYRE_LIFE:
		var k: int = 0
		for fx: int in range(x - left, x + right + 1, PYRE_APART):
			_flame(fx, row - 2, PYRE_TALL, pyre / PYRE_LIFE, k)
			k += 1


## Light standing up off the strip about column [param x], [param ends] pixels either way, from row
## [param row], [param share] of a flare old: thin rays, steady heights by [param turn], hot at the
## foot, each lifting off the strip as it goes.
func _draw_curtain(x: int, ends: Vector2i, row: int, share: float, turn: int) -> void:
	var most: float = maxf(maxi(ends.x, ends.y), 1.0)
	for off: int in range(-ends.x, ends.y + 1, CURTAIN_APART):
		var late: float = absf(off) / most * CURTAIN_LAG
		var t: float = (share - late) / (1.0 - CURTAIN_LAG)
		if t < 0.0 or t >= 1.0:
			continue
		var tall: float = lerpf(
			CURTAIN_TALL.x, CURTAIN_TALL.y, posmod(off * 7 + turn * 5, 11) / 10.0
		)
		var top: int = roundi(tall * DrawerMath.ease_out(t * 1.6))
		var foot: int = roundi(tall * maxf(t - 0.35, 0.0) / 0.65)
		if top <= foot:
			continue
		var middle: int = (top + foot) / 2
		drawer.px_rect(Rect2i(x + off, row - top, 1, top - middle), tone().colour)
		drawer.px_rect(Rect2i(x + off, row - middle, 1, middle - foot), tone().hot)


## A flame standing up from row [param row] at column [param x], [param tall] at most,
## [param share] of its life old: up, flickering by [param salt], then sinking.
func _flame(x: int, row: int, tall: float, share: float, salt: int) -> void:
	var rise: float = minf(share / 0.25, 1.0) * (1.0 - maxf(share - 0.6, 0.0) / 0.4)
	var flicker: float = 0.75 + 0.25 * sin(share * 40.0 + salt * 1.7)
	var high: int = roundi(tall * rise * flicker)
	if high <= 0:
		return
	var low: int = roundi(high * 0.6)
	drawer.px_rect(Rect2i(x, row - low + 1, 1, low), tone().colour)
	drawer.px_rect(Rect2i(x, row - high + 1, 1, high - low), tone().hot)
	drawer.px_rect(Rect2i(x, row - high, 1, 1), Color.WHITE)


## The planted staff's short line at its foot, white then hot, gone in [constant PLANT_LIFE].
func _draw_plant(act: ClassDrawer.Act) -> void:
	if act.age >= PLANT_LIFE:
		return
	var share: float = act.age / PLANT_LIFE
	var tall: int = maxi(roundi(PLANT_TALL * (1.0 - share * share)), 1)
	var colour: Color = Color.WHITE if share < PLANT_WHITE else tone().hot
	var foot := Vector2i(roundi(act.from.x), roundi(act.at.y) - 1)
	drawer.px_rect(Rect2i(foot.x, foot.y - tall + 1, 1, tall), colour)


## Cuts the strip at the room's walls as drawn.
func _cut(act: ClassDrawer.Act, strip: Strip) -> void:
	var where: Array = ClericDrawer.room_of(drawer.world())
	var from := Vector2(act.at.x, act.at.y - 2.0)
	var wall_l: float = ClericDrawer.ray_end(where, from, Vector2.LEFT).x
	var wall_r: float = ClericDrawer.ray_end(where, from, Vector2.RIGHT).x
	strip.left = minf(act.reach, maxf(act.at.x - wall_l, 0.0))
	strip.right = minf(act.reach, maxf(wall_r - act.at.x - 1.0, 0.0))
