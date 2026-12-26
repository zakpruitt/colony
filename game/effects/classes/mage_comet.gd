class_name MageComet
extends MageLook
## Comet Fall ("comets"). At the use a dashed ring on the floor marks where the comet will land,
## across the radius held, brightening as the landing nears; for its last [constant FALL] the
## comet comes down a steep line onto it from the Mage's side, a white head with a bright tail
## and motes shedding off it, arriving at the ability's landing. There a star of light stands and
## rays are thrown up from it in a fan ([constant RAYS]), a wave runs along the
## floor to the radius, sparks fly, and a crater is left ("crater"): a short glowing line on the
## floor, a share of the radius across, that dims over [constant CRATER_LIFE].
##
## Bigger Comets widens the ring, the wave and the crater with the radius. Fourth Comet is a
## second comet, marked and falling the same, at its landing, leaving a crater of its own. With
## Craters the crater stays for as long as its patch lasts (Smoulder's landing being the patch's
## last) and flares hot at each of its landings; Smoulder stands flames up from it across its
## radius for [constant FLAME_LIFE]. Impact slams two prongs over each stunned fighter.
##
## A comet's mark and one not yet falling, and a crater's patch, wait on the fight; a comet in the
## air, its wave and a plain crater play out.


## The comets of one use.
class Comets:
	extends RefCounted
	## Each comet's seconds from the use to its landing, its place (x), its radius in pixels, the
	## act's age as it landed (-1 before), and the tick it is due on.
	var due := PackedFloat32Array()
	var x := PackedFloat32Array()
	var reach := PackedFloat32Array()
	var landed := PackedFloat32Array()
	var ticks := PackedInt32Array()
	## The act's age as the fight ended: a comet not falling by then is not drawn.
	var over: float = INF
	## Game seconds of motes owed.
	var shed: float = 0.0
	## The fall's way down, one pixel long, from the Mage's side.
	var down: Vector2 = Vector2.ZERO
	## The tick the craters' patch's last landing is due on (-1 for no patch held).
	var patch_tick: int = -1
	var impact := PackedVector2Array()
	var stunned_at: float = -INF


## The craters of one use.
class Crater:
	extends RefCounted
	## Each crater's place (x), half its length, and the act's age when it was dug.
	var x := PackedFloat32Array()
	var half := PackedFloat32Array()
	var since := PackedFloat32Array()
	## The act's age at the patch's last flare, and Smoulder's flames.
	var flared: float = -INF
	var flamed: float = -INF
	## Smoulder's flames: where each stands from its place, and how tall.
	var flame_at := PackedFloat32Array()
	var flame_tall := PackedFloat32Array()
	var flame_x: float = 0.0
	## The tick the patch's last landing is due on (-1 for no patch held).
	var last_tick: int = -1


const ID: StringName = &"comet_fall"
## Seconds the mark shows before its landing, and the fall's.
const MARK: float = 0.6
const FALL: float = 0.38
## The fall: pixels across and down it starts from its landing, the tail's length, and a hot
## inner tail's share of it.
const FALL_ACROSS: float = 34.0
const FALL_DOWN: float = 70.0
const TAIL: float = 34.0
const HOT_TAIL: float = 0.6
## Motes shed a second while falling.
const MOTES: float = 60.0
## The wave's seconds, its band's length, sparks at the landing.
const WAVE_LIFE: float = 0.4
const WAVE_BAND: float = 12.0
const LANDING_SPARKS: int = 14
## The rays thrown up at the landing: each one's lean from upright (degrees) and length against the
## radius, the least and most the radius counts for, their seconds, and the star's arms.
const RAYS: Array[Vector2] = [
	Vector2(-72, 0.75),
	Vector2(-49, 1.1),
	Vector2(-25, 0.8),
	Vector2(0, 1.35),
	Vector2(25, 0.8),
	Vector2(49, 1.1),
	Vector2(72, 0.75)
]
const RAYS_LEAST: float = 24.0
const RAYS_MOST: float = 38.0
const RAYS_LIFE: float = 0.32
const STAR_ARM: float = 14.0
## The crater: its length as a share of the radius, its seconds without a patch, a flare's.
const CRATER_SHARE: float = 0.35
const CRATER_LIFE: float = 1.5
const FLARE_LIFE: float = 0.3
## Smoulder: how many flames across the radius, their seconds, their height (least, most).
const FLAMES: int = 9
const FLAME_LIFE: float = 0.5
const FLAME_SHORT: float = 5.0
const FLAME_TALL: float = 11.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	var gather := drawer.begin(&"gather", event, ability.windup)
	gather.from = MageDrawer.orb(gather.from, gather.facing)
	gather.reach = 2.0 if DrawerEffects.added_by(ability, &"fourth_comet") != null else 1.0


func used(event: SimEvent, ability: AbilityDef) -> void:
	var aimed: CharacterSprite = drawer.world().character(event.target_id)
	if aimed == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"comets", event, INF)
	act.at = Vector2(aimed.position.x, drawer.floor_row())
	var comets := Comets.new()
	comets.down = Vector2(FALL_ACROSS * act.facing, FALL_DOWN).normalized()
	var own: AbilityEffect = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	var fourth: AbilityEffect = DrawerEffects.added_by(ability, &"fourth_comet")
	var last: int = event.tick
	for effect: AbilityEffect in [own, fourth]:
		if effect == null:
			continue
		comets.due.append(effect.delay)
		comets.x.append(act.at.x)
		comets.reach.append(effect.radius * World.TILE)
		comets.landed.append(-1.0)
		comets.ticks.append(event.tick + Combatant.seconds_to_ticks(effect.delay))
		last = maxi(last, comets.ticks[comets.ticks.size() - 1])
	act.end_tick = last + PAST_LAST
	for augment: StringName in [&"craters", &"smoulder"]:
		var patch: AbilityEffect = DrawerEffects.added_by(ability, augment)
		if patch != null:
			comets.patch_tick = maxi(
				comets.patch_tick, DrawerEffects.last_landing(patch, event.tick)
			)
	drawer.keep(act, comets)


## Where a comet will land, as the battle lays it: its mark and its landing stand there.
func laid(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"comets", event.source_id)
	var comets: Comets = drawer.shape_of(act) as Comets if act != null else null
	if comets == null:
		return
	for i: int in comets.ticks.size():
		if comets.ticks[i] == event.tick + event.amount:
			comets.x[i] = event.x * World.TILE
			return


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		&"impact":
			var act := drawer.find(&"comets", event.source_id)
			if act == null:
				return
			var comets := drawer.shape_of(act) as Comets
			comets.stunned_at = act.age
			for i: int in drawer.reached_count():
				if drawer.standing(drawer.reached(i)):
					comets.impact.append(drawer.head_of(drawer.reached(i)))
		ID, &"fourth_comet":
			_comet_landed(event, augment == &"fourth_comet")
		&"craters", &"smoulder":
			var act: ClassDrawer.Act = drawer.find(&"crater", event.source_id)
			var crater: Crater = drawer.shape_of(act) as Crater if act != null else null
			if crater == null:
				return
			if augment == &"craters":
				crater.flared = act.age
			else:
				_flames(crater, event, effect)
				crater.flamed = act.age
			if event.tick >= crater.last_tick:
				act.end_tick = -1
				act.life = act.age + maxf(FLARE_LIFE, FLAME_LIFE if augment == &"smoulder" else 0.0)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var comets: Comets = drawer.shape_of(act) as Comets
	if act.look != &"comets" or comets == null:
		return
	comets.shed += delta
	var every: float = 1.0 / MOTES
	if comets.shed < every:
		return
	var rng: RandomNumberGenerator = drawer.rng()
	while comets.shed >= every:
		comets.shed -= every
		for i: int in comets.due.size():
			var head: Vector2 = _head(act, comets, i)
			if is_nan(head.x):
				continue
			var spot := head + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
			var velocity := Vector2(rng.randf_range(-20.0, 0.0), rng.randf_range(-30.0, -10.0))
			var colour: Color = tone().colour if rng.randi() % 2 == 0 else tone().hot
			drawer.spark(spot, velocity, colour, rng.randf_range(0.3, 0.6))


## A comet in the air and a wave play out; a mark and a comet not yet falling end with the fight,
## as does a crater's patch.
func ending(act: ClassDrawer.Act) -> void:
	if act.look == &"crater":
		return  # a plain crater plays out; one waiting on its patch ends (its end tick is set)
	var comets: Comets = drawer.shape_of(act) as Comets
	if comets == null:
		return
	var done: float = 0.0
	for i: int in comets.due.size():
		if comets.landed[i] >= 0.0:
			done = maxf(done, comets.landed[i] + WAVE_LIFE)
		elif act.age >= comets.due[i] - FALL:
			done = maxf(done, comets.due[i])
	comets.over = act.age
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"gather":
		var lift := DrawerMath.ease_out(act.age / act.life)
		for i: int in int(act.reach):
			var offset := Vector2((1 - i * 2) * act.facing * lift * 12.0, -58.0 * lift * lift)
			var star := act.from + offset
			drawer.line(star - offset * 0.36, star, tone().colour)
			drawer.star(star, 3, tone().hot)
		return
	if act.look == &"crater":
		_draw_crater(act)
		return
	var comets: Comets = drawer.shape_of(act) as Comets
	if comets == null:
		return
	var floor_y: float = act.at.y
	var stun := (act.age - comets.stunned_at) / WAVE_LIFE
	if stun < 1.0:
		for head_at: Vector2 in comets.impact:
			for side: float in [-1.0, 1.0]:
				var corner := head_at + Vector2(side * (9.0 - 6.0 * stun), -6.0 + 10.0 * stun)
				drawer.line(corner, corner - Vector2(side * 5.0, 3.0), tone().hot)
				drawer.line(corner, corner + Vector2(side * 2.0, -7.0), tone().colour)
	for i: int in comets.due.size():
		var x: float = comets.x[i]
		var reach: float = comets.reach[i]
		var landed_at: float = comets.landed[i]
		var due: float = comets.due[i]
		if landed_at < 0.0 and act.age >= due - MARK and act.age < due and act.age < comets.over:
			var near: float = (act.age - (due - MARK)) / MARK
			var colour: Color = tone().colour if near > 0.5 else tone().dim
			var mark := Vector2(reach, 1.5)
			var turned: Vector3 = DrawerCanvas.dashes(mark, 5, 2, act.age * 2.0)
			drawer.ring(Vector2(x, floor_y - 2.0), mark, colour, turned)
		var head: Vector2 = _head(act, comets, i)
		if not is_nan(head.x):
			var down := comets.down * Vector2(1.0 if i == 0 else -1.0, 1.0)
			var girth := clampf(reach / 10.0, 3.0, 7.0)
			for side: float in [-1.0, 1.0]:
				var rim := head + down.orthogonal() * girth * side
				drawer.line(head + down * girth, rim, tone().hot)
				drawer.line(rim, head - down * TAIL * (1.1 + side * 0.25), tone().colour)
				drawer.line(
					rim - down * 5.0, rim - down * TAIL, tone().dim, 3, 3, int(act.age * 32.0)
				)
			drawer.line(head - down * TAIL, head, tone().colour)
			var inner: Vector2 = head + Vector2(1.0, 0.0)
			drawer.line(inner - down * TAIL * HOT_TAIL, inner, tone().hot)
			drawer.px_rect(Rect2i(roundi(head.x) - 1, roundi(head.y) - 1, 3, 3), Color.WHITE)
			drawer.star(head, 4, Color.WHITE)
		if landed_at >= 0.0 and act.age - landed_at < WAVE_LIFE:
			_draw_wave(x, floor_y, reach, (act.age - landed_at) / WAVE_LIFE)
			_draw_rays(Vector2(x, floor_y - 2.0), reach, (act.age - landed_at) / RAYS_LIFE)


## Where comet [param index]'s head is now, or NAN across for one not in the air.
func _head(act: ClassDrawer.Act, comets: Comets, index: int) -> Vector2:
	var due: float = comets.due[index]
	var start: float = due - FALL
	if act.age < start or act.age >= due or comets.landed[index] >= 0.0 or start > comets.over:
		return Vector2(NAN, NAN)
	var left: float = 1.0 - (act.age - start) / FALL
	var end := Vector2(comets.x[index], act.at.y - 4.0)
	var facing := act.facing if index == 0 else -act.facing
	return end - Vector2(FALL_ACROSS * facing, FALL_DOWN) * left * (1.35 - left * 0.35)


func _comet_landed(event: SimEvent, fourth: bool) -> void:
	var act: ClassDrawer.Act = drawer.find(&"comets", event.source_id)
	var comets: Comets = drawer.shape_of(act) as Comets if act != null else null
	if comets == null:
		return
	var index: int = comets.due.size() - 1 if fourth else 0
	if comets.landed[index] >= 0.0:
		return
	comets.landed[index] = act.age
	comets.reach[index] = event.radius * World.TILE
	var rng: RandomNumberGenerator = drawer.rng()
	var at := Vector2(comets.x[index], act.at.y - 2.0)
	for i: int in LANDING_SPARKS:
		var velocity := Vector2(rng.randf_range(-90.0, 90.0), rng.randf_range(-110.0, -30.0))
		var colour: Color = tone().hot if i % 3 == 0 else tone().colour
		drawer.spark(at, velocity, colour, rng.randf_range(0.3, 0.8), 300.0, 0.45)
	_crater(act, comets, event, index)
	var all: bool = true
	for each: float in comets.landed:
		all = all and each >= 0.0
	if all or event.tick >= comets.ticks[comets.ticks.size() - 1]:
		act.end_tick = -1
		act.life = act.age + WAVE_LIFE


## Leaves comet [param index]'s crater: a new crater act for the use's first, a second crater in
## it for the next.
func _crater(comets_act: ClassDrawer.Act, comets: Comets, event: SimEvent, index: int) -> void:
	var act: ClassDrawer.Act = drawer.find(&"crater", event.source_id)
	var crater: Crater = drawer.shape_of(act) as Crater if act != null else null
	if crater == null or crater.since.size() >= comets.due.size() or index == 0:
		act = drawer.begin(&"crater", event, CRATER_LIFE)
		act.facing = comets_act.facing
		crater = Crater.new()
		crater.last_tick = comets.patch_tick
		if crater.last_tick >= 0:
			act.life = INF
			act.end_tick = crater.last_tick + PAST_LAST
		drawer.keep(act, crater)
	crater.x.append(comets.x[index])
	crater.half.append(maxf(comets.reach[index] * CRATER_SHARE, 3.0))
	crater.since.append(act.age)
	if crater.last_tick < 0:
		act.life = act.age + CRATER_LIFE


## Smoulder's flames across its radius from where it landed, worked out once.
func _flames(crater: Crater, event: SimEvent, effect: AbilityEffect) -> void:
	crater.flame_x = event.x * World.TILE
	if not crater.flame_at.is_empty():
		return
	var reach: float = maxf(event.radius, effect.radius) * World.TILE
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in FLAMES:
		var share: float = (i + 0.5) / FLAMES * 2.0 - 1.0
		crater.flame_at.append(roundf(share * reach + rng.randf_range(-1.5, 1.5)))
		crater.flame_tall.append(rng.randf_range(FLAME_SHORT, FLAME_TALL))


## The wave [param share] of its life along the floor from [param x] out to [param reach]: a hot
## band at its front, the class colour at its tips.
func _draw_wave(x: float, floor_y: float, reach: float, share: float) -> void:
	var front: float = reach * DrawerMath.ease_out(share)
	var band: float = WAVE_BAND * (1.0 - share) + 2.0
	for side: float in [-1.0, 1.0]:
		var base := Vector2(x + side * front, floor_y - 1)
		var peak := base + Vector2(-side * 4, -11.0 * sin(PI * share))
		drawer.line(base, peak, tone().colour)
		drawer.line(peak, base - Vector2(side * 8, 0), tone().dim)
	var row: int = roundi(floor_y) - 1
	var outer: int = roundi(front)
	var inner: int = maxi(roundi(front - band), 0)
	var left: int = roundi(x)
	drawer.px_rect(Rect2i(left - outer, row, outer - inner + 1, 1), tone().hot)
	drawer.px_rect(Rect2i(left + inner, row, outer - inner + 1, 1), tone().hot)
	var tip: int = mini(4, outer - inner + 1)
	drawer.px_rect(Rect2i(left - outer, row - 1, tip, 1), tone().colour)
	drawer.px_rect(Rect2i(left + outer - tip + 1, row - 1, tip, 1), tone().colour)


## The light a comet throws up from [param at] as it lands, [param share] of its life: straight
## rays eaten from the floor out, hot then the class colour, round a star that shrinks.
func _draw_rays(at: Vector2, reach: float, share: float) -> void:
	if share >= 1.0:
		return
	var long: float = clampf(reach, RAYS_LEAST, RAYS_MOST)
	var out: float = 0.6 + 0.4 * DrawerMath.ease_out(share * 2.0)
	var eaten: float = 0.2 + 0.8 * maxf(share - 0.15, 0.0) / 0.85
	var colour: Color = tone().hot if share < 0.5 else tone().colour
	for ray: Vector2 in RAYS:
		var way: Vector2 = Vector2.UP.rotated(deg_to_rad(ray.x))
		var tip: Vector2 = at + way * long * ray.y * out
		var root: Vector2 = at + way * long * ray.y * out * eaten
		drawer.line(root, tip, colour)
	var arm: float = STAR_ARM * (1.0 - share)
	drawer.flash(at - Vector2(0.0, 4.0), arm, arm * 0.4, tone().hot)


func _draw_crater(act: ClassDrawer.Act) -> void:
	var crater: Crater = drawer.shape_of(act) as Crater
	if crater == null:
		return
	var row: int = roundi(act.at.y) - 1
	var flaring: bool = act.age - crater.flared < FLARE_LIFE
	for i: int in crater.x.size():
		var since: float = act.age - crater.since[i]
		if crater.last_tick < 0 and since >= CRATER_LIFE:
			continue
		var middle: Color = tone().colour
		var outer: Color = tone().dim
		if since < CRATER_LIFE * 0.2 or flaring:
			middle = Color.WHITE
			outer = tone().hot
		elif since < CRATER_LIFE * 0.5:
			middle = tone().hot
			outer = tone().colour
		elif crater.last_tick < 0 and since > CRATER_LIFE * 0.8:
			middle = tone().dim
		var half: int = roundi(crater.half[i])
		var inner: int = maxi(half / 2, 1)
		var x: int = roundi(crater.x[i])
		drawer.px_rect(Rect2i(x - half, row, half * 2 + 1, 1), outer)
		drawer.px_rect(Rect2i(x - inner, row, inner * 2 + 1, 1), middle)
		if flaring:
			for side: float in [-1.0, 1.0]:
				var edge := Vector2(x + side * half, row)
				var heat := sin(PI * (act.age - crater.flared) / FLARE_LIFE)
				drawer.line(edge, edge + Vector2(side * 3, -6.0 * heat), tone().hot)
			drawer.px_rect(Rect2i(x - inner, row - 1, inner * 2 + 1, 1), tone().hot)
	var flame: float = act.age - crater.flamed
	if flame < FLAME_LIFE:
		_draw_flames(crater, row, flame / FLAME_LIFE)


## Smoulder's flames [param share] of their life: standing up, flickering, then sinking.
func _draw_flames(crater: Crater, row: int, share: float) -> void:
	var rise: float = minf(share / 0.3, 1.0) * (1.0 - maxf(share - 0.6, 0.0) / 0.4)
	for i: int in crater.flame_at.size():
		var flicker: float = 0.75 + 0.25 * sin(share * 40.0 + i * 1.7)
		var tall: int = roundi(crater.flame_tall[i] * rise * flicker)
		if tall <= 0:
			continue
		var x: int = roundi(crater.flame_x + crater.flame_at[i])
		var low: int = roundi(tall * 0.6)
		drawer.px_rect(Rect2i(x, row - low + 1, 1, low), tone().colour)
		drawer.px_rect(Rect2i(x, row - tall + 1, 1, tall - low), tone().hot)
		var crest := Vector2(x, row - tall)
		drawer.line(crest, crest + Vector2(sin(share * 10 + i) * 3, -tall * 0.6), tone().colour)
		drawer.px(crest, Color.WHITE)
