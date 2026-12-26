class_name MageLance
extends MageLook
## Star Lance. Through the wind-up short rays fall inward to the orb at the staff's tip and, for
## its last part, a thin dim dashed line marks the aim from the orb to the target ("aim"). At the
## use ("lance") a straight beam joins orb and target, three rows wide then one, white then the
## class colour, gone in [constant BEAM_LIFE]; a four-pointed flash stands on the target, its
## arms shrinking over [constant MageLook.FLASH_LIFE]; [constant TWINKLES] twinkles are left along
## the beam's path and go out one by one within a second.
##
## Piercing Light puts a small flash on each fighter beside the target that it struck. Twin Lance
## and Third Star each land as a thinner beam and a flash ("bolt"). Lingering Glare and Blinding
## kindle tongues of light and close a luminous eye across the target.
##
## The aim waits on the fight; the beams, flashes and twinkles play out.


## What one wind-up shows: the rays' angles and where each is in its fall.
class Aim:
	extends RefCounted
	## Seconds of the wind-up.
	var windup: float = 0.0
	var angles := PackedVector2Array()
	var phases := PackedFloat32Array()


## What one use shows as it goes.
class Lance:
	extends RefCounted
	var glare: bool = false
	var blind: bool = false
	## Each beam's start (the act's age), ends, and whether it is the wide one.
	var beam_since := PackedFloat32Array()
	var beam_from := PackedVector2Array()
	var beam_to := PackedVector2Array()
	var beam_wide := PackedByteArray()
	## Each flash's start, place and arm, and the fighter it stands on.
	var flash_since := PackedFloat32Array()
	var flash_at := PackedVector2Array()
	var flash_long := PackedFloat32Array()
	var flash_on := PackedInt32Array()
	## Each twinkle's place and life.
	var twinkle_at := PackedVector2Array()
	var twinkle_life := PackedFloat32Array()


const ID: StringName = &"star_lance"
## Rays: how many at once, seconds of each one's fall, pixels out it starts, its fall's speed
## and its length.
const RAYS: int = 6
const RAY_LIFE: float = 0.25
const RAY_FROM: float = 22.0
const RAY_SPEED: float = 70.0
const RAY_LONG: float = 8.0
## The share of the wind-up after which the aim is marked, and its dashes.
const AIM_FROM: float = 0.4
## Seconds the aim may outlast the wind-up, frames apart from the use that ends it.
const AIM_SLACK: float = 0.3
const DASH_ON: int = 1
const DASH_OFF: int = 3
const DASH_SPEED: float = 40.0
## The beam's seconds, its white share and its wide share.
const BEAM_LIFE: float = 0.4
const BEAM_WHITE: float = 0.4
const BEAM_WIDE: float = 0.55
## The flashes' arms: on the target, beside it (Piercing Light), and a later lance's.
const FLASH_LONG: float = 16.0
const FLASH_BESIDE: float = 7.0
const FLASH_LATER: float = 11.0
const TWINKLES: int = 7
## A twinkle's life, least and most: they go out one by one within the second.
const TWINKLE_SHORT: float = 0.3
const TWINKLE_LONG: float = 1.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"aim", event, ability.windup + AIM_SLACK)
	act.from = MageDrawer.orb(act.from, act.facing)
	act.at = drawer.middle_of(event.target_id)
	var aim := Aim.new()
	aim.windup = ability.windup
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in RAYS:
		var angle: float = TAU * (i + rng.randf_range(0.0, 0.8)) / RAYS
		aim.angles.append(Vector2(cos(angle), sin(angle)))
		aim.phases.append(RAY_LIFE * i / RAYS)
	drawer.keep(act, aim)


func used(event: SimEvent, _ability: AbilityDef) -> void:
	var aim: ClassDrawer.Act = drawer.find(&"aim", event.source_id)
	if aim != null:
		aim.life = aim.age  # the use has come
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"lance", event, TWINKLE_LONG)
	act.from = MageDrawer.orb(act.from, act.facing)
	act.at = drawer.middle_of(event.target_id)
	var lance := Lance.new()
	_beam(lance, 0.0, act.from, act.at, true)
	_flash(lance, 0.0, act.at, FLASH_LONG, act.target)
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in TWINKLES:
		var share: float = rng.randf_range(0.1, 0.95)
		var spot: Vector2 = act.from.lerp(act.at, share)
		lance.twinkle_at.append(Vector2(roundf(spot.x), roundf(spot.y)))
		var life: float = lerpf(TWINKLE_SHORT, TWINKLE_LONG, (i + rng.randf()) / TWINKLES)
		lance.twinkle_life.append(life)
	drawer.keep(act, lance)


## Twin Lance and Third Star: a thinner beam from the orb as it is now to the one it reached, and
## a flash there.
func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	if augment != &"twin_lance" and augment != &"third_star":
		return
	var act: ClassDrawer.Act = drawer.begin(&"bolt", event, BEAM_LIFE)
	var user: CharacterSprite = drawer.world().character(event.source_id)
	act.target = drawer.reached(0)
	act.reach = -1.0 if augment == &"twin_lance" else 1.0
	if user != null:
		act.facing = signf(drawer.middle_of(act.target).x - user.position.x)
		act.from = MageDrawer.orb(user.position, act.facing if act.facing != 0.0 else 1.0)
	act.at = drawer.middle_of(act.target)


## Piercing Light: a small flash on each fighter beside the target the use struck.
func status(event: SimEvent) -> void:
	var act := drawer.find(&"lance", event.source_id)
	if act == null or act.target != event.target_id:
		return
	var lance := drawer.shape_of(act) as Lance
	if event.status == AbilityEffect.Status.BURNING:
		lance.glare = true
	if event.status == AbilityEffect.Status.WEAKENED:
		lance.blind = true


func struck(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"lance", event.source_id)
	var lance: Lance = drawer.shape_of(act) as Lance if act != null else null
	if lance == null or event.target_id == act.target or lance.flash_on.has(event.target_id):
		return
	if drawer.world().character(event.target_id) == null:
		return
	_beam(lance, act.age, act.at, drawer.middle_of(event.target_id), false)
	_flash(lance, act.age, drawer.middle_of(event.target_id), FLASH_BESIDE, event.target_id)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look != &"aim":
		return
	var user: CharacterSprite = drawer.world().character(act.source)
	if user != null:
		act.from = MageDrawer.orb(user.position, act.facing)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"aim":
		_draw_aim(act)
		return
	if act.look == &"bolt":
		var offset := Vector2(0, act.reach * 11.0 * (1.0 - act.age / act.life))
		_draw_line(act.from, act.at, act.age, false)
		drawer.line(act.from + offset, act.at, tone().colour)
		drawer.star(act.from + offset, 2, tone().hot)
		flash_at(act.at, act.age, FLASH_LATER)
		return
	var lance: Lance = drawer.shape_of(act) as Lance
	if lance == null:
		return
	if lance.glare or lance.blind:
		_draw_glare(act, lance)
	for i: int in lance.twinkle_at.size():
		_draw_twinkle(lance.twinkle_at[i], act.age / lance.twinkle_life[i])
	for i: int in lance.beam_since.size():
		var since: float = act.age - lance.beam_since[i]
		_draw_line(lance.beam_from[i], lance.beam_to[i], since, lance.beam_wide[i] == 1)
	for i: int in lance.flash_since.size():
		flash_at(lance.flash_at[i], act.age - lance.flash_since[i], lance.flash_long[i])


func _beam(lance: Lance, since: float, from: Vector2, to: Vector2, wide: bool) -> void:
	lance.beam_since.append(since)
	lance.beam_from.append(from)
	lance.beam_to.append(to)
	lance.beam_wide.append(1 if wide else 0)


func _flash(lance: Lance, since: float, at: Vector2, long: float, on: int) -> void:
	lance.flash_since.append(since)
	lance.flash_at.append(at)
	lance.flash_long.append(long)
	lance.flash_on.append(on)


## The rays falling into the orb, and the dashed aim in the wind-up's last part.
func _draw_aim(act: ClassDrawer.Act) -> void:
	var aim: Aim = drawer.shape_of(act) as Aim
	if aim == null:
		return
	for i: int in aim.angles.size():
		var u: float = fposmod(act.age + aim.phases[i], RAY_LIFE) / RAY_LIFE
		var direction: Vector2 = aim.angles[i]
		var out: float = RAY_FROM - RAY_SPEED * RAY_LIFE * u
		var start: Vector2 = act.from + direction * out
		var long: float = RAY_LONG * (1.0 - u)
		if long < 1.0:
			continue
		var colour: Color = Color.WHITE if u < 0.4 else tone().colour
		drawer.line(start, start - direction * long, colour)
	var radius := 12.0 * (1.0 - clampf(act.age / aim.windup, 0, 1))
	var closing := Vector2(radius * 0.45, radius)
	var turned: Vector3 = DrawerCanvas.dashes(closing, 4, 2, act.age * 4.0)
	drawer.ring(act.from, closing, tone().colour, turned)
	if act.age >= aim.windup * AIM_FROM:
		var phase: int = -int(act.age * DASH_SPEED)
		drawer.line(act.from, act.at, tone().dim, DASH_ON, DASH_OFF, phase)


## A beam [param since] seconds old from [param from] to [param to]; the [param wide] one three
## rows wide at first.
func _draw_line(from: Vector2, to: Vector2, since: float, wide: bool) -> void:
	if since < 0.0 or since >= BEAM_LIFE:
		return
	var u: float = since / BEAM_LIFE
	var colour: Color = Color.WHITE if u < BEAM_WHITE else tone().colour
	if wide and u < BEAM_WIDE:
		drawer.line(from + Vector2.UP, to + Vector2.UP, tone().colour)
		drawer.line(from + Vector2.DOWN, to + Vector2.DOWN, tone().colour)
	if wide and u < 0.65:
		var prism := from.lerp(to, DrawerMath.ease_out(u * 1.52))
		var offset := Vector2(0.0, 8.0 * sin(u * PI / 0.65))
		for side: float in [-1.0, 1.0]:
			var tip := prism + offset * side
			drawer.line(prism - Vector2(5, 0), tip, tone().dim)
			drawer.line(tip, prism + Vector2(5, 0), tone().colour)
	drawer.line(from, to, colour)


## A twinkle [param share] of its life old: a white point whose arms grow and go as it brightens
## and fades.
func _draw_twinkle(at: Vector2, share: float) -> void:
	if share >= 1.0:
		return
	var bright: float = sin(share * PI)
	if bright < 0.15:
		return
	var arm: int = 0
	if bright > 0.45:
		arm = 2 if bright > 0.9 else 1
	drawer.star(at, arm, tone().colour)


func _draw_glare(act: ClassDrawer.Act, lance: Lance) -> void:
	var at := drawer.middle_of(act.target) if drawer.standing(act.target) else act.at
	if lance.glare:
		for i: int in 3:
			var phase := fmod(act.age * 2.7 + i * 0.4, 1.0)
			var base := at + Vector2((i - 1) * 5, 5)
			var tip := base + Vector2(sin(phase * TAU) * 2, -12 * phase)
			drawer.line(base, tip, tone().dim)
			drawer.star(tip, 1, tone().colour)
	if lance.blind:
		var eye := at + Vector2.UP * 5.0
		var width := 12.0 - act.age * 6.0
		for side: float in [-1.0, 1.0]:
			var corner := eye + Vector2(side * width, 0)
			var lid := 5.0 * (1.0 - DrawerMath.ease_out(act.age * 2.0))
			drawer.line(corner, eye + Vector2.UP * lid, tone().colour)
			drawer.line(corner, eye - Vector2.UP * lid, tone().hot)
			drawer.line(corner, corner + Vector2(side * 2.0, 3), tone().dim)
