class_name RangerLongshot
extends RangerLook
## Longshot. Through the wind-up the arrow is lit on the string ("nock"): a hot point at the bow
## that grows. At the use ("shot") a streak crosses from the bow to the target in
## [constant STREAK_CROSS] and is eaten from its tail, and a dozen leaves fall along its path,
## drifting; the arrow stays in the target ("arrow"), a short hot line with a dim shaft, quivering
## for [constant QUIVER] and gone after [constant ARROW_LIFE], or with the target if it dies;
## sparks fly from each fighter it strikes.
##
## Split Shaft lands as a second, thinner streak (drawn by the shot) and a second arrow beside the
## first (by the arrow). With Pierce the streak carries on past the target to the radius held.
## Thorn Burst stands thorns up across its radius ("thorns"), grown in [constant THORN_GROW] and
## held to [constant THORN_LIFE]. Leaf Whirl circles leaves low over the floor for as long as its
## patch lasts ("whirl"), flaring them hot at each landing.


## A shot's leaves and its second streak.
class Shot:
	extends RefCounted
	## Each leaf's start (x, y), drift and fall in pixels a second.
	var leaves := PackedVector4Array()
	## Each leaf's seconds.
	var lives := PackedFloat32Array()
	## The shot's age as Split Shaft's streak set off (-1 for none), and its ends.
	var split_at: float = -1.0
	var split_from: Vector2 = Vector2.ZERO
	var split_to: Vector2 = Vector2.ZERO


## The arrows in one target.
class Arrows:
	extends RefCounted
	## Each arrow's head against the target's feet.
	var places := PackedVector2Array()
	## The act's age as each struck.
	var since := PackedFloat32Array()
	var pinned: float = 0.0


## A whirl's leaves.
class Whirl:
	extends RefCounted
	## Each leaf's way out from the middle in pixels, turn in radians a second, and start angle.
	var leaves := PackedVector3Array()
	## The act's age at its last landing.
	var flared: float = -INF


## Thorn Burst's thorns.
class Thorns:
	extends RefCounted
	## Each thorn's x, height and lean in pixels.
	var thorns := PackedVector3Array()


const ID: StringName = &"longshot"
## Seconds the streak's head takes to cross, when its tail sets off, and its life.
const STREAK_CROSS: float = 0.08
const STREAK_TAIL: float = 0.1
const STREAK_LIFE: float = 0.26
## Seconds the streak is white, then wide.
const STREAK_WHITE: float = 0.1
const STREAK_WIDE: float = 0.15
## An arrow in its target: its seconds, those it quivers for and those it blinks out over; how far
## its shaft stands out and its hot head's length, in pixels.
const ARROW_LIFE: float = 1.5
const QUIVER: float = 0.5
const ARROW_GOING: float = 0.25
const SHAFT: float = 8.0
const HEAD: float = 2.0
## Pixels a split arrow stands from the first.
const SPLIT_BESIDE: Vector2 = Vector2(-1, 3)
## The leaves along the streak: how many, their longest seconds, and the share of those they
## blink over.
const LEAVES: int = 12
const LEAF_LIFE: float = 1.5
const LEAF_GOING: float = 0.2
## Sparks from each fighter struck.
const STRUCK_SPARKS: int = 10
## Thorn Burst: seconds to grow, life, pixels between thorns, and the tallest.
const THORN_GROW: float = 0.15
const THORN_LIFE: float = 0.65
const THORN_STEP: int = 3
const THORN_TALL: float = 7.0
## Leaf Whirl: leaves, turns a second (radians), and a landing's seconds hot.
const WHIRL_LEAVES: int = 10
const WHIRL_TURN: float = 2.6
const WHIRL_FLARE: float = 0.3
## Tiles: the least reach a look on the floor is drawn across.
const NEAR_TILE: float = 0.5


func started(event: SimEvent, ability: AbilityDef) -> void:
	var nock := drawer.begin(&"nock", event, maxf(ability.windup, 0.1))
	nock.reach = 2.0 if DrawerEffects.added_by(ability, &"split_shaft") != null else 1.0


func used(event: SimEvent, ability: AbilityDef) -> void:
	var nock: ClassDrawer.Act = drawer.find(&"nock", event.source_id)
	if nock != null:
		drawer.end(nock)
	var aimed: CharacterSprite = drawer.world().character(event.target_id)
	if aimed == null:
		return
	var shot: ClassDrawer.Act = drawer.begin(&"shot", event, LEAF_LIFE)
	var hit: Vector2 = drawer.middle_of(event.target_id)
	shot.from = RangerDrawer.bow(shot)
	shot.at = hit
	for effect: AbilityEffect in ability.effects:
		if effect.lands == AbilityEffect.Lands.AROUND_TARGET and effect.radius > 0.0:
			shot.at = Vector2(hit.x + shot.facing * effect.radius * World.TILE, hit.y)
	drawer.keep(shot, _leaves(shot))
	var arrow: ClassDrawer.Act = drawer.begin(&"arrow", event, ARROW_LIFE)
	var arrows := Arrows.new()
	arrows.places.append(hit - aimed.position + Vector2(-arrow.facing * 2.0, 0.0))
	arrows.since.append(0.0)
	drawer.keep(arrow, arrows)
	var patch: AbilityEffect = RangerLook.patch_of(ability)
	if patch != null:
		var whirl: ClassDrawer.Act = drawer.begin(&"whirl", event, INF)
		whirl.at = Vector2(whirl.at.x, drawer.floor_row())
		whirl.reach = maxf(patch.radius, NEAR_TILE) * World.TILE
		whirl.end_tick = DrawerEffects.last_landing(patch, event.tick) + RangerLook.PAST_LAST
		drawer.keep(whirl, _whirl(whirl))


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		&"split_shaft":
			_split(event)
		&"thorn_burst":
			var thorns: ClassDrawer.Act = drawer.begin(&"thorns", event, THORN_LIFE)
			thorns.reach = maxf(event.radius, NEAR_TILE) * World.TILE
			drawer.keep(thorns, _thorns(thorns))
		&"leaf_whirl":
			var whirl: ClassDrawer.Act = drawer.find(&"whirl", event.source_id)
			var leaves: Whirl = drawer.shape_of(whirl) as Whirl if whirl != null else null
			if leaves != null:
				leaves.flared = whirl.age


func status(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.STUNNED:
		return
	var arrow := drawer.find(&"arrow", event.source_id)
	if arrow != null and arrow.target == event.target_id:
		var arrows := drawer.shape_of(arrow) as Arrows
		arrows.pinned = float(event.amount) / Simulation.TICKS_PER_SECOND


func struck(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HIT or drawer.world().character(event.target_id) == null:
		return
	var away: float = drawer.toward_foes(event.source_id)
	# Multiple enemies may stand together inside Pierce or Leaf Whirl.
	var count := STRUCK_SPARKS if drawer.sparks() < 16 else 3
	drawer.burst(drawer.middle_of(event.target_id), count, away, tone())


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look != &"arrow":
		return
	var target: CharacterSprite = drawer.world().character(act.target)
	if target == null or target.is_dead():
		act.life = act.age
		return
	act.at = target.position


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"nock":
			_draw_nock(act)
		&"shot":
			if act.age < STREAK_LIFE:
				_draw_streak(act.from, act.at, act.age, true)
			var shot: Shot = drawer.shape_of(act) as Shot
			if shot == null:
				return
			if shot.split_at >= 0.0 and act.age - shot.split_at < STREAK_LIFE:
				_draw_streak(shot.split_from, shot.split_to, act.age - shot.split_at, false)
			_draw_leaves(act, shot)
		&"arrow":
			var arrows: Arrows = drawer.shape_of(act) as Arrows
			if arrows != null:
				if act.age < arrows.pinned:
					_draw_pin(act, arrows)
				for i: int in arrows.places.size():
					_draw_arrow(act, act.at + arrows.places[i], act.age - arrows.since[i])
		&"thorns":
			_draw_thorns(act)
		&"whirl":
			_draw_whirl(act)


## Split Shaft lands: a second arrow beside the first, and a thinner streak to it.
func _split(event: SimEvent) -> void:
	var arrow: ClassDrawer.Act = drawer.find(&"arrow", event.source_id)
	var arrows: Arrows = drawer.shape_of(arrow) as Arrows if arrow != null else null
	if arrows == null:
		return
	var beside: Vector2 = SPLIT_BESIDE * Vector2(arrow.facing, 1.0)
	arrows.places.append(arrows.places[0] + beside)
	arrows.since.append(arrow.age)
	arrow.life = maxf(arrow.life, arrow.age + ARROW_LIFE)
	var shot: ClassDrawer.Act = drawer.find(&"shot", event.source_id)
	var leaves: Shot = drawer.shape_of(shot) as Shot if shot != null else null
	if leaves != null:
		leaves.split_at = shot.age
		leaves.split_from = shot.from
		leaves.split_to = arrow.at + arrows.places[0] + beside


## The leaves along [param shot]'s path: where each starts and how it drifts and falls.
func _leaves(shot: ClassDrawer.Act) -> Shot:
	var made := Shot.new()
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in LEAVES:
		var start: Vector2 = shot.from.lerp(shot.at, rng.randf())
		start.y += rng.randf_range(-1.5, 1.5)
		var drift: float = rng.randf_range(4.0, 12.0) * shot.facing
		made.leaves.append(Vector4(start.x, start.y, drift, rng.randf_range(5.0, 11.0)))
		made.lives.append(LEAF_LIFE * rng.randf_range(0.66, 1.0))
	return made


## The whirl's leaves: how far out each circles, how fast, from where.
func _whirl(whirl: ClassDrawer.Act) -> Whirl:
	var made := Whirl.new()
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in WHIRL_LEAVES:
		var out: float = whirl.reach * rng.randf_range(0.45, 1.0)
		var turn: float = WHIRL_TURN * (1.0 + 0.15 * (i % 3))
		made.leaves.append(Vector3(out, turn, TAU * i / WHIRL_LEAVES))
	return made


## Thorn Burst's thorns across the reach: each one's height and lean.
func _thorns(thorns: ClassDrawer.Act) -> Thorns:
	var made := Thorns.new()
	var rng: RandomNumberGenerator = drawer.rng()
	var right: int = roundi(thorns.at.x + thorns.reach)
	for x: int in range(roundi(thorns.at.x - thorns.reach), right + 1, THORN_STEP):
		var tall: float = roundf(rng.randf_range(3.0, THORN_TALL))
		made.thorns.append(Vector3(x, tall, roundf(rng.randf_range(-1.5, 1.5))))
	return made


## The arrow on the string: drawn back as the wind-up goes, its point growing hot.
func _draw_nock(act: ClassDrawer.Act) -> void:
	var share: float = clampf(act.age / act.life, 0.0, 1.0)
	var f: float = act.facing
	var tip: Vector2 = RangerDrawer.bow(act) - Vector2(f * (1.0 + 3.0 * share), 0.0)
	var string: Vector2 = tip - Vector2(f * 8.0, 0.0)
	for side: float in [-1.0, 1.0]:
		var limb: Vector2 = RangerDrawer.bow(act) + Vector2(-f * 2.0, side * (9.0 + 4.0 * share))
		drawer.px_line(limb, string, tone().dim)
		drawer.px_line(limb, RangerDrawer.bow(act) + Vector2(f * 3.0, side * 3.0), tone().colour)
		drawer.px(limb.lerp(string, share), tone().hot)
	drawer.px_line(string, tip - Vector2(f, 0.0), tone().dim)
	if act.reach > 1.0:
		drawer.px_line(string + Vector2.DOWN, tip + Vector2(f, 4), tone().colour)
		drawer.px(tip + Vector2(f, 4), tone().hot)
	if share > 0.7:
		drawer.px(tip, Color.WHITE)
		drawer.px(tip + Vector2(f, 0.0), tone().hot)
	else:
		drawer.px(tip, tone().hot)
	if share > 0.35:
		drawer.px(tip + Vector2(0.0, -1.0), tone().hot)
		drawer.px(tip + Vector2(0.0, 1.0), tone().hot)


## A streak from [param from] to [param to] [param age] seconds old: its head crossing, its tail
## following and eating it; with [param wide], three pixels across at first.
func _draw_streak(from: Vector2, to: Vector2, age: float, wide: bool) -> void:
	var head: float = DrawerMath.ease_out(clampf(age / STREAK_CROSS, 0.0, 1.0))
	var tail: float = clampf((age - STREAK_TAIL) / (STREAK_LIFE - STREAK_TAIL), 0.0, 1.0)
	if tail >= head:
		return
	var back: Vector2 = from.lerp(to, tail)
	var front: Vector2 = from.lerp(to, head)
	var colour: Color = Color.WHITE if age < STREAK_WHITE else tone().hot
	if age > STREAK_WIDE + STREAK_WHITE:
		colour = tone().colour
	drawer.px_line(back, front, colour)
	if age < STREAK_WIDE:
		var forward := (to - from).normalized()
		for side: float in [-1.0, 1.0]:
			var barb: Vector2 = (
				front - forward * 6.0 + forward.orthogonal() * side * (4.0 if wide else 2.0)
			)
			drawer.px_line(barb, front, tone().hot)
			drawer.px_line(barb, barb - forward * 4.0, tone().dim)
	if wide and age < STREAK_WIDE:
		drawer.px_line(back + Vector2.DOWN, front + Vector2.DOWN, tone().colour)
		drawer.px_line(back + Vector2.UP, front + Vector2.UP, tone().colour)


## An arrow stuck at [param at] for [param age] seconds: a short hot head and a dim shaft standing
## out toward the shooter, quivering at first, blinking out at the end.
func _draw_arrow(act: ClassDrawer.Act, at: Vector2, age: float) -> void:
	if age < 0.0 or age >= ARROW_LIFE:
		return
	if age > ARROW_LIFE - ARROW_GOING and DrawerMath.blinked(age):
		return
	var f: float = act.facing
	var quiver: float = 0.0
	if age < QUIVER:
		quiver = roundf(sin(age * 60.0) * 2.0 * (1.0 - age / QUIVER))
	drawer.px_line(at, at - Vector2(f * HEAD, 0.0), tone().hot)
	var end: Vector2 = at + Vector2(-f * SHAFT, quiver - 1.0)
	drawer.px_line(at - Vector2(f * (HEAD + 1.0), 0.0), end, tone().dim)
	drawer.px(end + Vector2(-f, -1.0), tone().colour)
	drawer.px(end + Vector2(-f, 1.0), tone().colour)


## The leaves along a streak's path, drifting down and blinking out each at its own time.
func _draw_leaves(act: ClassDrawer.Act, shot: Shot) -> void:
	var t: float = act.age
	var floor_y: float = drawer.floor_row() - 1.0
	for i: int in shot.leaves.size():
		var life: float = shot.lives[i]
		if t >= life or (t > life * (1.0 - LEAF_GOING) and DrawerMath.blinked(t + i * 0.03)):
			continue
		var leaf: Vector4 = shot.leaves[i]
		var turn: float = t * 4.0 + i * 1.7
		var x: float = leaf.x + leaf.z * t + sin(turn) * 3.0
		drawer.leaf(
			Vector2(x, minf(leaf.y + leaf.w * t, floor_y)), cos(turn) > 0.0, tone().colour, tone()
		)


## Thorns standing up from the floor, white-tipped as they come.
func _draw_thorns(act: ClassDrawer.Act) -> void:
	var thorns: Thorns = drawer.shape_of(act) as Thorns
	if thorns == null:
		return
	var grown: float = clampf(act.age / THORN_GROW, 0.0, 1.0)
	var y: float = roundf(act.at.y) - 1.0
	var tip: Color = Color.WHITE if act.age < THORN_GROW else tone().hot
	for i: int in thorns.thorns.size():
		var thorn: Vector3 = thorns.thorns[i]
		var spread: float = absf(thorn.x - act.at.x) / act.reach
		var rise: float = clampf(grown * 1.5 - spread * 0.5, 0.0, 1.0)
		var tall: float = roundf(thorn.y * rise * clampf((act.life - act.age) * 6.0, 0.0, 1.0))
		if tall < 1.0:
			continue
		var top := Vector2(thorn.x + thorn.z, y - tall)
		drawer.px_line(Vector2(thorn.x, y), top + Vector2.DOWN, tone().colour)
		if tall > 3.0:
			drawer.px_line(Vector2(thorn.x + 1.0, y), top + Vector2(1, 3), tone().dim)
		drawer.px(top, tip)


## The whirl's leaves circling low over the floor, hot for a moment at each landing.
func _draw_whirl(act: ClassDrawer.Act) -> void:
	var whirl: Whirl = drawer.shape_of(act) as Whirl
	if whirl == null:
		return
	var floor_y: float = roundf(act.at.y) - 2.0
	var flare: float = act.age - whirl.flared
	for i: int in whirl.leaves.size():
		var leaf: Vector3 = whirl.leaves[i]
		var angle: float = act.age * leaf.y + leaf.z
		var rise: float = (1.0 + sin(angle)) * 2.0 + i % 3
		var at := Vector2(act.at.x + cos(angle) * leaf.x, floor_y - rise)
		var colour: Color = tone().colour if sin(angle) >= 0.0 else tone().dim
		if flare < WHIRL_FLARE:
			colour = Color.WHITE if flare < WHIRL_FLARE * 0.3 else tone().hot
			var back := angle - 0.35 * (1.0 - flare / WHIRL_FLARE)
			drawer.px_line(Vector2(act.at.x + cos(back) * leaf.x, at.y + 1.0), at, tone().dim)
		drawer.leaf(at, cos(angle) < 0.0, colour, tone())


func _draw_pin(act: ClassDrawer.Act, arrows: Arrows) -> void:
	var head: Vector2 = act.at + arrows.places[0]
	var taut: float = DrawerMath.ease_out(minf(1.0, act.age * 6.0))
	for side: float in [-1.0, 1.0]:
		var anchor := Vector2(head.x + side * 9.0, act.at.y - 1.0)
		var tip := head.lerp(anchor, taut)
		drawer.px_line(head, tip, tone().colour if taut < 1.0 else tone().dim)
		drawer.px_line(tip - Vector2(side * 3.0, 0), tip, tone().hot)
		drawer.px_line(tip - Vector2(side * 2.0, 3), tip, tone().colour)
