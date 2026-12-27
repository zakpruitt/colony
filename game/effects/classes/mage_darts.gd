class_name MageDarts
extends MageLook
## Orbit Darts ("orbit"). At the use as many stars as the hero holds darts circle the Mage on a
## faint flat ring, each trailing three dimmer points; at each of the ability's dart landings one
## peels off, curves up and into the target in [constant FLIGHT], a straight bright streak behind it
## in its last third, and ends there in sparks and a four-pointed star, the last in a larger one. A
## star that has left is no longer on the ring.
##
## Seven Stars circles seven, the two more leaving at its landings. With Scatter each dart's
## spark is struck from every fighter beside the target that its landing reached. Supernova opens
## a ring of light across its radius from the target with a four-pointed flash ("nova"). Star Ward
## circles a ring of small stars round the Mage for as long as its shield lasts ("ward"). Guiding
## Star turns a sight around the marked target.
##
## The stars still circling and the ward wait on the fight; a dart in the air, its flash and the
## nova play out.


## The stars of one use.
class Orbit:
	extends RefCounted
	## Each star's place round the ring (radians), the act's age as it left (-1 on the ring),
	## where it left from, its landing star's arm, and whether it has arrived.
	var offset := PackedFloat32Array()
	var left := PackedFloat32Array()
	var from := PackedVector2Array()
	var flash := PackedFloat32Array()
	var arrived := PackedByteArray()
	## The next star to leave.
	var next: int = 0
	## The tick the last dart is due on.
	var last_tick: int = -1
	## The act's age as the fight ended: no star is drawn on the ring after it.
	var over: float = INF
	## Scatter: the fighters beside the target each dart's landing reached, the act's age its
	## spark is due at, and how many have had theirs.
	var beside := PackedInt32Array()
	var beside_due := PackedFloat32Array()
	var beside_done: int = 0
	var guiding: bool = false
	var scatter_at: float = -INF
	var scatter_reach: float = 0.0


const ID: StringName = &"orbit_darts"
## The ring: its middle over the Mage's feet, its radii, how fast the stars go round (radians a
## second), the trail's points' spacing (seconds behind).
const RING_UP: float = 20.0
const RING_ACROSS: float = 2.0
const RING: Vector2 = Vector2(15, 8)
const TURN: float = 4.0
const TRAIL: float = 0.03
## A dart's seconds from the ring to the target, and how high its curve rises past its start.
const FLIGHT: float = 0.15
const RISE: Vector2 = Vector2(18, -26)
## The streak behind a dart: the share of its flight it shows from, its pixels, and the seconds it
## hangs after the dart has landed, drawn in to the target.
const STREAK_FROM: float = 0.64
const STREAK: float = 16.0
const STREAK_HANGS: float = 0.1
## A landing star's arm in pixels, the last one's (Supernova's flash's too), its seconds, and the
## sparks of each.
const SPARK_FLASH: float = 6.0
const LAST_FLASH: float = 12.0
const STAR_LIFE: float = 0.24
const SPARKS: int = 4
const LAST_SPARKS: int = 10
## Supernova: its seconds and its ring's dashes.
const NOVA_LIFE: float = 0.5
## Star Ward: its stars, their ring round the Mage's middle and their turning.
const WARD_STARS: int = 8
const WARD: Vector2 = Vector2(12, 5)
const WARD_TURN: float = 2.5


func started(event: SimEvent, ability: AbilityDef) -> void:
	var gather := drawer.begin(&"gather", event, ability.windup)
	gather.reach = ability.effects[0].repeats
	var extra := DrawerEffects.added_by(ability, &"seven_stars")
	if extra != null:
		gather.reach += extra.repeats


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"orbit", event, INF)
	act.at = drawer.middle_of(event.target_id)
	var orbit := Orbit.new()
	var count: int = 0
	for augment: StringName in [ID, &"seven_stars"]:
		var darts: AbilityEffect = (
			DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
			if augment == ID
			else DrawerEffects.added_by(ability, augment)
		)
		if darts == null:
			continue
		count += maxi(darts.repeats, 1)
		orbit.last_tick = maxi(orbit.last_tick, DrawerEffects.last_landing(darts, event.tick))
	for i: int in count:
		orbit.offset.append(TAU * i / count)
		orbit.left.append(-1.0)
		orbit.from.append(Vector2.ZERO)
		orbit.flash.append(SPARK_FLASH)
		orbit.arrived.append(0)
	act.end_tick = orbit.last_tick + PAST_LAST
	drawer.keep(act, orbit)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		ID, &"seven_stars":
			_peel(event)
		&"scatter":
			var act: ClassDrawer.Act = drawer.find(&"orbit", event.source_id)
			var orbit: Orbit = drawer.shape_of(act) as Orbit if act != null else null
			if orbit == null:
				return
			orbit.scatter_at = act.age
			orbit.scatter_reach = effect.radius * World.TILE
			for i: int in drawer.reached_count():
				if drawer.reached(i) != act.target:
					orbit.beside.append(drawer.reached(i))
					orbit.beside_due.append(act.age + FLIGHT)
		&"supernova":
			var nova: ClassDrawer.Act = drawer.begin(&"nova", event, NOVA_LIFE)
			var target: ClassDrawer.Act = drawer.find(&"orbit", event.source_id)
			nova.target = target.target if target != null else drawer.reached(0)
			nova.at = drawer.middle_round(nova.target, event)
			nova.reach = maxf(event.radius, effect.radius) * World.TILE


## Star Ward's shield: the ward's stars, for its seconds unless it breaks first.
func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.MARKED:
		var act := drawer.find(&"orbit", event.source_id)
		if act != null and event.target_id == act.target:
			var orbit := drawer.shape_of(act) as Orbit
			orbit.guiding = true
		return
	if event.status != AbilityEffect.Status.SHIELDED or event.target_id != event.source_id:
		return
	var plain: AbilityDef = Content.ability(ID)
	var seconds: float = 0.0
	for augment: AugmentDef in plain.augments:
		if augment.id == &"star_ward" and not augment.adds.is_empty():
			seconds = augment.adds[0].seconds
	var old: ClassDrawer.Act = drawer.find(&"ward", event.source_id)
	if old != null:
		old.end_tick = -1
		old.life = old.age
	var ward: ClassDrawer.Act = drawer.begin(&"ward", event, INF)
	ward.end_tick = event.tick + Combatant.seconds_to_ticks(seconds)


func status_ended(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.SHIELDED:
		return
	var ward: ClassDrawer.Act = drawer.find(&"ward", event.target_id)
	if ward != null and ward.end_tick >= 0:
		ward.end_tick = -1
		ward.life = ward.age


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var user: CharacterSprite = drawer.world().character(act.source)
	if act.look == &"ward":
		if user == null or user.is_dead():
			act.end_tick = -1
			act.life = act.age
		return
	var orbit: Orbit = drawer.shape_of(act) as Orbit
	if act.look != &"orbit" or orbit == null:
		return
	if user != null:
		act.from = user.position
	if drawer.standing(act.target):
		act.at = drawer.middle_of(act.target)
	for i: int in orbit.left.size():
		if orbit.left[i] < 0.0 or orbit.arrived[i] == 1 or act.age < orbit.left[i] + FLIGHT:
			continue
		orbit.arrived[i] = 1
		var last: bool = orbit.flash[i] == LAST_FLASH
		_burst(act.at, LAST_SPARKS if last else SPARKS)
	while orbit.beside_done < orbit.beside.size():
		if act.age < orbit.beside_due[orbit.beside_done]:
			break
		var id: int = orbit.beside[orbit.beside_done]
		if drawer.standing(id):
			_burst(drawer.middle_of(id), 2)
		orbit.beside_done += 1


## Darts in the air and their flashes play out; the stars still circling, and the ward, end with
## the fight.
func ending(act: ClassDrawer.Act) -> void:
	var orbit: Orbit = drawer.shape_of(act) as Orbit
	if act.look != &"orbit" or orbit == null:
		return
	var done: float = 0.0
	for since: float in orbit.left:
		if since >= 0.0:
			done = maxf(done, since + FLIGHT + FLASH_LIFE)
	orbit.over = act.age
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"gather":
			var share := DrawerMath.ease_out(act.age / act.life)
			var at := MageDrawer.orb(act.from, act.facing).lerp(
				ring_middle(act.from, act.facing), share
			)
			for i: int in int(act.reach):
				var angle := TAU * i / act.reach + (act.age - act.life) * TURN
				drawer.star(at + Vector2(cos(angle), sin(angle)) * RING * share, 1, tone().colour)
		&"ward":
			_draw_ward(act)
		&"nova":
			_draw_nova(act)
		&"orbit":
			_draw_orbit(act)


## The ring's middle for a Mage standing at [param feet], facing [param facing].
static func ring_middle(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(RING_ACROSS * facing, -RING_UP)


## Where star [param index] of [param orbit] is on its ring at [param age].
func on_ring(act: ClassDrawer.Act, orbit: Orbit, index: int, age: float) -> Vector2:
	var angle: float = age * TURN + orbit.offset[index]
	var middle: Vector2 = ring_middle(act.from, act.facing)
	return middle + Vector2(cos(angle) * RING.x, sin(angle) * RING.y)


## How many stars of [param act] (an "orbit") are still on the ring.
func circling(act: ClassDrawer.Act) -> int:
	var orbit: Orbit = drawer.shape_of(act) as Orbit
	if orbit == null or act.age >= orbit.over:
		return 0
	return orbit.left.size() - orbit.next


## Where a dart that left from [param from] is, [param share] of its way to [param to]: curving
## up and over into it.
func dart_at(from: Vector2, to: Vector2, facing: float, share: float) -> Vector2:
	var bend: Vector2 = from + Vector2(RISE.x * facing, RISE.y)
	var a: Vector2 = from.lerp(bend, share)
	var b: Vector2 = bend.lerp(to, share)
	return a.lerp(b, share)


func _peel(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"orbit", event.source_id)
	var orbit: Orbit = drawer.shape_of(act) as Orbit if act != null else null
	if orbit == null or orbit.next >= orbit.left.size():
		return
	var index: int = orbit.next
	orbit.next += 1
	orbit.left[index] = act.age
	orbit.from[index] = on_ring(act, orbit, index, act.age)
	if event.tick >= orbit.last_tick or orbit.next == orbit.left.size():
		orbit.flash[index] = LAST_FLASH
		act.end_tick = -1
		# Longer than its star: Supernova lands within this and asks this act for its target.
		act.life = act.age + FLIGHT + FLASH_LIFE


func _burst(at: Vector2, count: int) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		var velocity := Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-70.0, 10.0))
		var colour: Color = Color.WHITE if i == 0 and count >= SPARKS else tone().colour
		drawer.spark(at, velocity, colour, rng.randf_range(0.2, 0.45), 120.0, 0.3)


func _draw_orbit(act: ClassDrawer.Act) -> void:
	var orbit: Orbit = drawer.shape_of(act) as Orbit
	if orbit == null:
		return
	if orbit.guiding:
		for i: int in 4:
			var spoke := Vector2.RIGHT.rotated(PI * (i * 0.5 + 0.25) + act.age * 2.0)
			var point := act.at + spoke * 9.0
			drawer.line(point, point - spoke * 4.0, tone().colour)
			drawer.px(point, tone().hot)
	if act.age - orbit.scatter_at < FLIGHT:
		var spread := DrawerMath.ease_out((act.age - orbit.scatter_at) / FLIGHT)
		for side: float in [-1.0, 1.0]:
			var end := act.at + Vector2(side * orbit.scatter_reach, -5.0) * spread
			drawer.line(act.at.lerp(end, spread * 0.7), end, tone().colour)
			drawer.star(end, 1, tone().hot)
		for k: int in range(orbit.beside_done, orbit.beside.size()):
			if drawer.standing(orbit.beside[k]):
				drawer.line(act.at, drawer.middle_of(orbit.beside[k]), tone().dim, 3, 2)
	if circling(act) > 0:
		var middle: Vector2 = ring_middle(act.from, act.facing)
		drawer.ring(middle, RING, tone().dim, DrawerCanvas.dashes(RING, 2, 3, act.age * 0.6))
	for i: int in orbit.left.size():
		var since: float = orbit.left[i]
		if since < 0.0:
			if act.age < orbit.over:
				_draw_star(act, orbit, i)
			continue
		var flight: float = (act.age - since) / FLIGHT
		if flight >= STREAK_FROM:
			_draw_landing(act, orbit, i, flight)
		else:
			var head: Vector2 = dart_at(orbit.from[i], act.at, act.facing, flight)
			var back: float = maxf(flight - 0.25, 0.0)
			var tail: Vector2 = dart_at(orbit.from[i], act.at, act.facing, back)
			var mid := dart_at(orbit.from[i], act.at, act.facing, (flight + back) * 0.5)
			drawer.line(tail, mid, tone().dim)
			drawer.line(mid, head, tone().colour)
			if orbit.flash[i] == LAST_FLASH:
				drawer.line(mid + Vector2.UP, head, tone().hot)
			drawer.star(head, 1, tone().colour)


## Dart [param index] in the last of its flight ([param flight] shares of it, past 1 once it has
## landed): its streak, straight behind it, then drawn in to where it landed, and its star.
func _draw_landing(act: ClassDrawer.Act, orbit: Orbit, index: int, flight: float) -> void:
	var share: float = minf(flight, 1.0)
	var from: Vector2 = orbit.from[index]
	var head: Vector2 = dart_at(from, act.at, act.facing, share)
	var way: Vector2 = (head - dart_at(from, act.at, act.facing, share - 0.05)).normalized()
	var since: float = (flight - 1.0) * FLIGHT
	var long: float = STREAK * (1.0 - clampf(since / STREAK_HANGS, 0.0, 1.0))
	if long >= 1.0:
		var tail: Vector2 = head - way * long
		var last: bool = orbit.flash[index] == LAST_FLASH
		if last:
			drawer.line(tail.lerp(head, 0.3) + Vector2.UP, head + Vector2.UP, tone().colour)
			drawer.line(tail.lerp(head, 0.3) + Vector2.DOWN, head + Vector2.DOWN, tone().colour)
		drawer.line(tail, head, tone().colour)
		drawer.line(tail.lerp(head, 0.45), head, tone().hot)
	if flight < 1.0:
		drawer.star(head, 1, tone().colour)
	elif since < STAR_LIFE:
		_draw_landed_star(act.at, since / STAR_LIFE, orbit.flash[index])


## A four-pointed star at [param at], [param share] of its life old: white arms [param long] pixels
## out at first, its hollow sides in the class colour, never under the floor.
func _draw_landed_star(at: Vector2, share: float, long: float) -> void:
	var arm: int = maxi(roundi(long * (1.0 - share * share)), 1)
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	var low: int = mini(arm, roundi(drawer.floor_row()) - 1 - y)
	var lead: Color = Color.WHITE if share < 0.5 else tone().colour
	for row: int in range(-arm, low + 1):
		var side: int = roundi(pow(sqrt(arm) - sqrt(absf(row)), 2.0))
		if row != 0 and side > 0:
			drawer.px_rect(Rect2i(x - side, y + row, side * 2 + 1, 1), tone().colour)
		var core: int = arm if row == 0 else side / 2
		drawer.px_rect(Rect2i(x - core, y + row, core * 2 + 1, 1), lead)


## A star on the ring, its arms pulsing, three dimmer points trailing it.
func _draw_star(act: ClassDrawer.Act, orbit: Orbit, index: int) -> void:
	for q: int in range(4, 1, -1):
		var behind: Vector2 = on_ring(act, orbit, index, act.age - q * TRAIL)
		drawer.px(behind, tone().dim if q == 4 else tone().colour)
	var pulse: float = sin(act.age * 9.0 + index)
	drawer.star(on_ring(act, orbit, index, act.age), 1 if pulse > -0.4 else 0, tone().colour)


## Supernova: a ring opening across its radius from the target, dashed as it goes, and a flash.
func _draw_nova(act: ClassDrawer.Act) -> void:
	var share: float = act.age / NOVA_LIFE
	var radius: float = lerpf(4.0, act.reach, DrawerMath.ease_out(share))
	var colour: Color = Color.WHITE if share < 0.25 else tone().colour
	var wide := Vector2(radius, radius * 0.7)
	if share < 0.6:
		drawer.ring(act.at, wide, colour)
	else:
		drawer.ring(act.at, wide, tone().dim, DrawerCanvas.dashes(wide, 2, 2))
	for i: int in 8:
		var ray: Vector2 = Vector2.RIGHT.rotated(TAU * i / 8.0 + share * 0.65) * wide
		drawer.line(
			act.at + ray * share, act.at + ray, tone().colour if share < 0.6 else tone().dim
		)
	flash_at(act.at, act.age, LAST_FLASH)


## Star Ward: small stars circling the Mage's middle.
func _draw_ward(act: ClassDrawer.Act) -> void:
	var user: CharacterSprite = drawer.world().character(act.source)
	if user == null:
		return
	var middle: Vector2 = drawer.middle_of(act.source)
	drawer.ring(middle, WARD, tone().dim, DrawerCanvas.dashes(WARD, 4, 3, act.age * WARD_TURN))
	for i: int in WARD_STARS:
		var angle: float = act.age * WARD_TURN + TAU * i / WARD_STARS
		var at: Vector2 = middle + Vector2(cos(angle) * WARD.x, sin(angle) * WARD.y)
		drawer.star(at, 1 if sin(angle) > 0.0 else 0, tone().colour)
