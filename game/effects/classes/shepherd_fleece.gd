class_name ShepherdFleece
extends ShepherdLook
## Fleece. While it winds up, wool gathers in the crook's curl, and a ball of it is tossed over to
## the ally ("gather"). There it puffs up into a ball with a head and feet, for as long as it is to
## take blows ("wool"): each one sinks in and knocks a tuft or two out, and the ball gets thinner as
## its shield is used. One that is used up before its time flies apart, but for a few clumps.
## On the beat of the heal it bursts, and there are tufts everywhere.
##
## Winter Coat: a ball half as big again, over the head too, with a slit for the eyes. Woolly
## Jumpers: a small one on each of the others. Static: small sparks jump about on the wool, and at
## each of its blows a forked one goes over to the enemy it strikes. Warm in There: steam comes out
## at the top each time the ally mends. Springy: the wool gives, springs back out and sends a clump
## of itself at the enemy that is thrown.


## The wool of one use. Times are the act's ages.
class Wool:
	extends RefCounted
	var thick: bool = false
	## Where its ally's feet are, or were when it was last seen standing.
	var at: Vector2 = Vector2.ZERO
	## When it is to burst, when it has, and since when it takes no blows any more.
	var due: float = 0.0
	var burst: float = INF
	var thin: float = INF
	## The points its shield began with, and the share of them still to be used.
	var full: float = 0.0
	var left: float = 1.0
	## The blows that sank into it: when, and from which side.
	var blows := PackedVector2Array()
	## The pixels of its ally's sheet in which the eyes are; empty when the sheet says of none.
	var eyes: Rect2 = Rect2()
	## When the wool shocks somebody, and the last time it did: when, and where.
	var shocks := PackedFloat32Array()
	var shocked: float = -INF
	var struck: Vector2 = Vector2.ZERO
	## When it springs, and where the one stands that it throws.
	var springs: float = INF
	var thrown: Vector2 = Vector2.INF
	## When its ally has mended under it.
	var breaths := PackedFloat32Array()
	var jumpers: Array[Jumper] = []


## The ball being tossed over.
class Toss:
	extends RefCounted
	var thick: bool = false
	## When it is there.
	var due: float = 0.0

	func _init(ability: AbilityDef) -> void:
		thick = DrawerEffects.added_by(ability, WINTER_COAT) != null
		due = ability.windup


## A thin jumper on one of the others.
class Jumper:
	extends RefCounted
	var who: int = -1
	var at: Vector2 = Vector2.ZERO
	var since: float = 0.0
	var until: float = 0.0
	## When it came apart.
	var gone: float = INF


const ID: StringName = &"fleece"
const WINTER_COAT: StringName = &"winter_coat"
const STATIC: StringName = &"static"
const SPRINGY: StringName = &"springy"
## The ball tossed over: when in the wind-up it goes, how high, and how fast it turns; the tufts it
## trails, and how far behind it each is, as a share of the way.
const TOSS_FROM: float = 0.1
const TOSS_OVER: float = 9.0
const TOSS_TURNS: float = 14.0
const TRAILS: int = 6
const TRAILS_BY: float = 0.07
## How far over the feet the ball begins.
const FEET: float = 1.5
## A blow: for how long the ball wobbles, how far and how fast; the tufts it knocks out and their
## speed. A jumper loses fewer.
const WOBBLES: float = 0.4
const WOBBLE: float = 0.16
const WOBBLE_FAST: float = 26.0
const KNOCKED: int = 5
const KNOCKED_OUT: float = 75.0
const MOST_BLOWS: int = 5
## What is left on somebody whose wool was used up: a clump at each of these, from the feet, and the
## shape of each; and the tufts and the speed of what flew off then.
const LEFT_ON: PackedVector2Array = [
	Vector2(-7, -9), Vector2(7, -6), Vector2(-4, -17), Vector2(6, -15)
]
const LEFT_SHAPES: PackedVector2Array = [
	Vector2(1.2, 1.1), Vector2(1, 1), Vector2(0.9, 0.8), Vector2(1.1, 0.9)
]
const USED_UP: Vector2 = Vector2(18, 110)
## The burst: its tufts and their speed, for the plain coat, for the thick one and for what is left
## of one that was used up; how long its shell is seen as it flies apart, and how far that goes, as
## a share of its size; how high the ally hops in it, and for how long.
const BURSTS: PackedVector2Array = [Vector2(28, 150), Vector2(40, 190), Vector2(16, 110)]
const SHELL: float = 0.12
const SHELL_OUT: float = 0.7
const HOPS: float = 6.0
const HOP_TAKES: float = 0.35
## Seconds past its time that it waits for its heal, before it goes without.
const LATE: float = 0.25
## A jumper: how far over the feet its middle is, the seconds it takes to be pulled on, and the
## tufts it comes apart in.
const JUMPER_UP: float = 13.0
const PULLED_ON: float = 0.12
const JUMPER_TUFTS: int = 6
## Sparks on the wool: seconds of each, and how far out they jump. A shock: its seconds, those it is
## white for, how far apart its corners are and how far to a side they stand. The sparks stand up to
## so far round from its top, in radians, as there is the floor under it.
const CRACKLES: float = 0.09
const CRACKLE_OUT: float = 6.0
const CRACKLE_ROUND: float = 1.9
const SHOCK: float = 0.24
const SHOCK_WHITE: float = 0.08
const CORNERS: float = 7.0
const CORNERS_ASIDE: float = 4.0
## Before it springs: how long the wool gives, and how far down; after: for how long it swings and
## how far. The clump it throws is on its way for so long.
const GIVES: float = 0.25
const GIVEN: float = 0.3
const SWINGS: float = 0.45
const SWING: float = 0.28
const CLUMP: float = 0.16
const CLUMP_TUFTS: int = 9
## Steam: seconds a breath is seen, how far it rises, how long its wisps are and where they stand.
const BREATH: float = 0.9
const BREATH_UP: float = 11.0
const WISP: int = 6
const WISPS: Array[int] = [-5, 0, 5]


func started(event: SimEvent, ability: AbilityDef) -> void:
	drawer.keep(drawer.begin(&"gather", event, ability.windup + 0.1), Toss.new(ability))


func used(event: SimEvent, ability: AbilityDef) -> void:
	var gather: ClassDrawer.Act = drawer.find(&"gather", event.source_id)
	if gather != null:
		gather.life = 0.0
	_grow(drawer.begin(&"wool", event, 0.0), ability)


## The wool of [param ability] on the target of [param act], which shows it from the use on.
func _grow(act: ClassDrawer.Act, ability: AbilityDef) -> Wool:
	var wool := Wool.new()
	wool.thick = DrawerEffects.added_by(ability, WINTER_COAT) != null
	wool.at = feet_of(act.target, act.at)
	wool.due = DrawerEffects.own_later(ability, AbilityEffect.Does.HEAL).delay
	wool.eyes = _eyes_of(act.target)
	var shocks: AbilityEffect = DrawerEffects.added_by(ability, STATIC)
	for i: int in maxi(shocks.repeats, 1) if shocks != null else 0:
		wool.shocks.append(shocks.delay + i * shocks.every)
	var springs: AbilityEffect = DrawerEffects.added_by(ability, SPRINGY)
	wool.springs = springs.delay if springs != null else INF
	act.life = wool.due + LATE + ShepherdTufts.LAST
	drawer.keep(act, wool)
	return wool


## The pixels of fighter [param id]'s sheet that its eyes are in, one more on every side.
func _eyes_of(id: int) -> Rect2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return Rect2()
	var found := Rect2()
	for eye: Vector2i in PixelSheet.load_sheet(sprite.look.sheet_path).eyes(&"head"):
		var there := Rect2(eye, Vector2.ONE)
		found = found.merge(there) if found.has_area() else there
	return found.grow(1.0) if found.has_area() else found


## Its ally is given the shield that it is, and everybody else who gets one has a jumper.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"wool", event.source_id)
	if act == null or event.status != AbilityEffect.Status.SHIELDED:
		return
	if event.target_id == act.target:
		var wool := drawer.shape_of(act) as Wool
		wool.full = maxf(wool.full, event.strength)
		return
	var jumper := Jumper.new()
	jumper.who = event.target_id
	jumper.at = feet_of(event.target_id)
	jumper.since = act.age
	jumper.until = act.age + float(event.amount) / Simulation.TICKS_PER_SECOND
	(drawer.shape_of(act) as Wool).jumpers.append(jumper)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"wool", event.source_id)
	if act == null:
		act = _pick_up(event, effect)
	var wool := drawer.shape_of(act) as Wool
	if augment == STATIC:
		wool.shocked = act.age
		wool.struck = drawer.reached_at(0, true)
	else:
		_burst(act, wool)


## The wool of a use that the game skipped, as old as it would be by now, on whoever has it on.
func _pick_up(event: SimEvent, effect: AbilityEffect) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"wool", event, 0.0)
	act.age = effect.delay
	if effect.does == AbilityEffect.Does.HEAL:
		act.target = drawer.reached(0)
	for hero: Hero in drawer.world().simulation.party.heroes:
		var shield: CombatStatus = status_on(hero.id, AbilityEffect.Status.SHIELDED)
		if act.target >= 0 or shield == null or shield.ability_id != ID:
			continue
		act.target = hero.id
		act.age = float(event.tick - shield.begin_tick) / Simulation.TICKS_PER_SECOND
	_grow(act, drawer.world().class_drawers.held_by(event.source_id, ID))
	return act


## A blow on somebody in wool sinks in, and one that mends under it breathes out.
func heard(event: SimEvent) -> void:
	for act: ClassDrawer.Act in drawer._acts:
		var wool: Wool = drawer.shape_of(act) as Wool
		if wool == null or wool.burst < INF:
			continue
		if event.kind == SimEvent.Kind.HEALED:
			var mends: bool = event.status == AbilityEffect.Status.MENDING
			if mends and event.ability_id == ID and event.target_id == act.target:
				wool.breaths.append(act.age)
		elif event.target_id == act.target and (event.flag or event.kind == SimEvent.Kind.HIT):
			var from: Vector2 = feet_of(event.source_id, wool.at)
			wool.blows.append(Vector2(act.age, -1.0 if from.x < wool.at.x else 1.0))
			if wool.blows.size() > MOST_BLOWS:
				wool.blows.remove_at(0)


func ending(act: ClassDrawer.Act) -> void:
	var wool: Wool = drawer.shape_of(act) as Wool
	if wool == null:
		return
	wool.springs = INF if act.age < wool.springs else wool.springs
	for jumper: Jumper in wool.jumpers:
		jumper.gone = minf(jumper.gone, act.age)
	if wool.burst == INF:
		_burst(act, wool)


func _burst(act: ClassDrawer.Act, wool: Wool) -> void:
	wool.burst = act.age
	act.life = maxf(act.life, act.age + ShepherdTufts.LAST)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var wool: Wool = drawer.shape_of(act) as Wool
	if wool == null:
		return
	var stands: bool = drawer.standing(act.target)
	if stands:
		wool.at = feet_of(act.target)
	if wool.burst < INF:
		_hop(act, wool)
	elif not stands or act.age > wool.due + LATE:
		_burst(act, wool)
	else:
		_wear_thin(act, wool)
		if wool.thick and wool.thin == INF and act.age > ShepherdWool.GROWS[1]:
			if wool.eyes.has_area():
				drawer.show_face(act.target, wool.eyes)
		else:
			drawer.show_face(act.target)
	if wool.springs < act.age and wool.thrown == Vector2.INF:
		wool.thrown = _place_to_throw(act)
	for jumper: Jumper in wool.jumpers:
		_wear(jumper, act.age)


## Notes how much of the shield is left. Another's may be the one that is on: the wool is worn as
## long as there is any.
func _wear_thin(act: ClassDrawer.Act, wool: Wool) -> void:
	if wool.thin < INF:
		return
	var shield: CombatStatus = status_on(act.target, AbilityEffect.Status.SHIELDED)
	if shield == null:
		wool.thin = act.age
		return
	wool.full = maxf(wool.full, shield.amount)
	wool.left = shield.amount / maxf(wool.full, 1.0)


## Whoever the wool has burst off hops.
func _hop(act: ClassDrawer.Act, wool: Wool) -> void:
	var share: float = (act.age - wool.burst) / HOP_TAKES
	var sprite: CharacterSprite = drawer.world().character(act.target)
	if share < 1.0 and sprite != null and wool.thin == INF:
		sprite.loans.move_figure(Vector2(0.0, -HOPS * sin(PI * share)))


## Follows the one that has [param jumper] on, until that comes apart.
func _wear(jumper: Jumper, age: float) -> void:
	if jumper.gone < INF:
		return
	var stands: bool = drawer.standing(jumper.who)
	if stands:
		jumper.at = feet_of(jumper.who)
	var shield: CombatStatus = status_on(jumper.who, AbilityEffect.Status.SHIELDED)
	if not stands or shield == null or age >= jumper.until:
		jumper.gone = age


## Where the enemy is that the wool of [param act] throws, its middle.
func _place_to_throw(act: ClassDrawer.Act) -> Vector2:
	var id: int = nearest_to(act.source)
	return drawer.middle_of(id) if id >= 0 else Vector2.INF


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"gather":
		_draw_toss(act)
		return
	var wool := drawer.shape_of(act) as Wool
	for jumper: Jumper in wool.jumpers:
		_draw_jumper(act, jumper)
	var chest: Vector2 = _middle_of(wool)
	if wool.burst == INF:
		chest = _draw_ball(act, wool)
	else:
		var burst: Vector2 = BURSTS[2 if wool.thin < INF else int(wool.thick)]
		_fly_apart(act, wool, act.age - wool.burst, burst, wool.thin == INF)
	if wool.thin < INF:
		_fly_apart(act, wool, act.age - wool.thin, USED_UP, true)
	for i: int in wool.blows.size():
		var side: float = wool.blows[i].y
		var out: Vector2 = chest + Vector2(side * _half(act, wool).x, 0.0)
		var since: float = act.age - wool.blows[i].x
		var salt: int = act.salt + int(wool.blows[i].x * 100.0)
		ShepherdTufts.draw(drawer, paints, out, since, KNOCKED, KNOCKED_OUT, salt, side)
	_draw_sparks(act, wool, chest)
	_draw_clump(act, wool, chest)


## Wool gathers in the crook's curl, and goes over to the ally in a ball that loses a few tufts.
func _draw_toss(act: ClassDrawer.Act) -> void:
	var toss := drawer.shape_of(act) as Toss
	if act.age < TOSS_FROM:
		var grown: float = maxf(act.age / TOSS_FROM, 0.4)
		ShepherdPictures.puff.draw(drawer, crook_of(act), paints, 1.0, Vector2.ONE * grown)
		return
	var gone: float = minf((act.age - TOSS_FROM) / (toss.due - TOSS_FROM), 1.0)
	for i: int in TRAILS:
		var late: float = gone - (i + 1) * TRAILS_BY
		if late > 0.0:
			ShepherdTufts.one(drawer, _on_its_way(act, late), paints[3 if i < 3 else 2], i)
	var ball: ShepherdStamp = ShepherdWool.ball(0, toss.thick)
	ball.draw(drawer, _on_its_way(act, gone), paints, act.facing, Vector2.ONE, act.age * TOSS_TURNS)


## Where what is tossed over is, [param gone] of its way to where it begins to grow.
func _on_its_way(act: ClassDrawer.Act, gone: float) -> Vector2:
	var thick: bool = (drawer.shape_of(act) as Toss).thick
	var to: Vector2 = feet_of(act.target, act.at)
	to.y -= FEET + ShepherdWool.half_of(0, thick).y
	return crook_of(act).lerp(to, gone) - Vector2(0.0, TOSS_OVER * sin(PI * gone))


## Where the middle of [param wool] is, or was, over whoever has it on, at its full size.
func _middle_of(wool: Wool) -> Vector2:
	return wool.at - Vector2(0.0, FEET + ShepherdWool.half_of(ShepherdWool.GROWN, wool.thick).y)


## It flies apart, [param since] seconds ago: its [param shell] in pieces, and as many tufts as
## [param burst] says, that fast.
func _fly_apart(
	act: ClassDrawer.Act, wool: Wool, since: float, burst: Vector2, shell: bool
) -> void:
	var half: Vector2 = ShepherdWool.half_of(ShepherdWool.GROWN, wool.thick)
	if shell and since < SHELL:
		var out: float = 1.0 + SHELL_OUT * since / SHELL
		var foot: Vector2 = wool.at - Vector2(0.0, FEET + half.y * out)
		ShepherdWool.shell().draw(drawer, foot, paints, 1.0, half / ShepherdWool.SHELL * out)
	var salt: int = act.salt + int(burst.x)
	var middle: Vector2 = _middle_of(wool)
	ShepherdTufts.draw(drawer, paints, middle, since, int(burst.x), burst.y, salt, 0.0, half * 0.8)


## Half the width and the height the ball of [param wool] has now.
func _half(act: ClassDrawer.Act, wool: Wool) -> Vector2:
	if wool.thin < INF:
		return ShepherdWool.half_of(0, wool.thick)
	return ShepherdWool.half_of(ShepherdWool.size_at(act.age, wool.left), wool.thick)


## The ball about its ally as that is drawn in this frame, a slit in it for the eyes when it goes
## over the head too, and the steam at its top. Returns where its middle is.
func _draw_ball(act: ClassDrawer.Act, wool: Wool) -> Vector2:
	var body: Vector2 = feet_of(act.target, wool.at) + shift_of(act.target)
	var shape: Vector2 = _given(act, wool)
	var half: Vector2 = _half(act, wool)
	var middle: Vector2 = body - Vector2(0.0, FEET + half.y * shape.y)
	if wool.thin < INF:
		for i: int in LEFT_ON.size():
			var looks: float = -1.0 if i % 2 == 0 else 1.0
			ShepherdPictures.puff.draw(drawer, body + LEFT_ON[i], paints, looks, LEFT_SHAPES[i])
		return middle
	var step: int = ShepherdWool.size_at(act.age, wool.left)
	ShepherdWool.ball(step, wool.thick).draw(drawer, middle, paints, 1.0, shape)
	if wool.thick and act.age > ShepherdWool.GROWS[1]:
		_draw_slit(act, wool, body)
	for breath: float in wool.breaths:
		_draw_breath(middle - Vector2(0.0, half.y * shape.y + 1.0), act.age - breath)
	return middle


## How the ball is squeezed: it wobbles after a blow, and gives and swings as it springs.
func _given(act: ClassDrawer.Act, wool: Wool) -> Vector2:
	var shape := Vector2.ONE
	var since: float = act.age - wool.blows[-1].x if not wool.blows.is_empty() else INF
	if since < WOBBLES:
		var in_by: float = WOBBLE * sin(WOBBLE_FAST * since) * (1.0 - since / WOBBLES)
		shape += Vector2(-in_by, in_by * 0.6)
	since = act.age - wool.springs
	if since > -GIVES and since < 0.0:
		var down: float = DrawerMath.ease_out(1.0 + since / GIVES)
		shape *= Vector2(1.0 + GIVEN * 0.5 * down, 1.0 - GIVEN * down)
	elif since >= 0.0 and since < SWINGS:
		var up: float = SWING * cos(TAU * since / SWINGS * 1.5) * (1.0 - since / SWINGS)
		shape *= Vector2(1.0 - up * 0.5, 1.0 + up)
	return shape


## The slit the eyes look out of; two white ones for somebody whose sheet has none.
func _draw_slit(act: ClassDrawer.Act, wool: Wool, body: Vector2) -> void:
	var sprite: CharacterSprite = drawer.world().character(act.target)
	var middle: Vector2 = body - Vector2(-1.0, 21.0)
	var wide: int = 6
	if wool.eyes.has_area() and sprite != null:
		var head := sprite.get_node("Mirror/Rig/head") as Sprite2D
		var seen: Vector2 = head.global_transform * (head.offset + wool.eyes.get_center())
		middle = sprite.position + seen - sprite.global_position
		wide = int(wool.eyes.size.x)
	var box := Rect2i(roundi(middle.x - wide * 0.5) - 1, roundi(middle.y - 0.5) - 2, wide + 2, 5)
	drawer.px_rect(box.grow_individual(-1, 0, -1, 0), lines.colour)
	drawer.px_rect(box.grow_individual(0, -1, 0, -1), lines.colour)
	drawer.px_rect(box.grow(-1), drawer.dark)
	if not wool.eyes.has_area():
		for aside: int in [-2, 1]:
			drawer.px(Vector2(box.get_center()) + Vector2(aside, 0.0), Color.WHITE)


## A breath of steam, [param since] seconds after it came out at [param top]: wisps that wave as
## they rise, and thin out from below.
func _draw_breath(top: Vector2, since: float) -> void:
	if since >= BREATH:
		return
	var share: float = since / BREATH
	var up: float = BREATH_UP * DrawerMath.ease_out(share)
	for wisp: int in WISPS:
		var long: int = roundi(WISP * minf(share * 5.0, 1.0) * minf((1.0 - share) * 2.0, 1.0))
		for i: int in long:
			var aside: float = 1.4 * sin(i * 1.1 + since * 9.0 + wisp)
			var at := Vector2(top.x + wisp + aside, top.y - up - i + absf(wisp) * 0.4)
			drawer.px(at, lines.hot if share < 0.35 else lines.colour)


# --- What it does to the enemies -------------------------------------------------------


## The sparks that jump about on the wool while there is a shock to come, more of them just before
## it, and the last shock.
func _draw_sparks(act: ClassDrawer.Act, wool: Wool, middle: Vector2) -> void:
	var since: float = act.age - wool.shocked
	if since < SHOCK:
		var colour: Color = Color.WHITE if since < SHOCK_WHITE else lines.hot
		if since > SHOCK * 0.65:
			colour = lines.colour
		var salt: int = act.salt + int(since / SHOCK * 3.0)
		var over: Vector2 = (wool.struck - middle).normalized() * _half(act, wool)
		_fork(middle + over, wool.struck, salt, colour)
	if wool.shocks.is_empty() or act.age > wool.shocks[-1] or wool.burst < INF:
		return
	var next: float = INF
	for shock: float in wool.shocks:
		if shock > act.age:
			next = minf(next, shock - act.age)
	var beat: int = int(act.age / CRACKLES)
	var half: Vector2 = _half(act, wool)
	for i: int in 3 if next < 0.25 else 1 + beat % 2:
		var turn: float = ShepherdTufts.share(act.salt + beat, i) * 2.0 - 1.0
		var out := Vector2.UP.rotated(CRACKLE_ROUND * turn)
		var from: Vector2 = middle + out * half
		var bend: Vector2 = from + out.rotated(0.9 if i % 2 == 0 else -0.9) * CRACKLE_OUT * 0.5
		var to: Vector2 = from + out * CRACKLE_OUT
		drawer.line(from, bend, Color.WHITE)
		drawer.line(bend, to, lines.hot)


## A forked spark from [param from] to [param to], its corners as [param salt] has them.
func _fork(from: Vector2, to: Vector2, salt: int, colour: Color) -> void:
	var count: int = maxi(ceili(from.distance_to(to) / CORNERS), 2)
	var aside: Vector2 = (to - from).normalized().orthogonal() * CORNERS_ASIDE
	var last: Vector2 = from
	for i: int in range(1, count + 1):
		var corner: Vector2 = from.lerp(to, float(i) / count)
		if i < count:
			corner += aside * (ShepherdTufts.share(salt, i) * 2.0 - 1.0)
		drawer.line(last, corner, colour)
		if i == count / 2 or i == count - 1:
			var side: float = 1.0 if i % 2 == 0 else -1.0
			var branch: Vector2 = (corner - last).rotated(0.8 * side) * 1.1
			drawer.line(corner, corner + branch, lines.colour)
		last = corner


## The clump of wool the ball throws as it springs, which comes apart on the enemy it throws back.
func _draw_clump(act: ClassDrawer.Act, wool: Wool, middle: Vector2) -> void:
	var since: float = act.age - wool.springs
	if since < -CLUMP or since >= ShepherdTufts.LAST:
		return
	if since < 0.0:
		var to: Vector2 = _place_to_throw(act)
		if to != Vector2.INF:
			var at: Vector2 = middle.lerp(to, 1.0 + since / CLUMP)
			ShepherdPictures.puff.draw(drawer, at, paints, 1.0, Vector2.ONE, since * 12.0)
	elif wool.thrown != Vector2.INF:
		var way: float = 1.0 if wool.thrown.x > middle.x else -1.0
		ShepherdTufts.draw(
			drawer, paints, wool.thrown, since, CLUMP_TUFTS, KNOCKED_OUT, act.salt + 7, way
		)


# --- Jumpers -----------------------------------------------------------------------------


## A jumper on whoever has it on, or the tufts it has come apart in.
func _draw_jumper(act: ClassDrawer.Act, jumper: Jumper) -> void:
	var middle: Vector2 = jumper.at - Vector2(0.0, JUMPER_UP)
	if jumper.gone < INF:
		var since: float = act.age - jumper.gone
		var salt: int = act.salt + jumper.who
		ShepherdTufts.draw(drawer, paints, middle, since, JUMPER_TUFTS, KNOCKED_OUT, salt)
		return
	middle = feet_of(jumper.who, jumper.at) + shift_of(jumper.who) - Vector2(0.0, JUMPER_UP)
	var on: float = clampf((act.age - jumper.since) / PULLED_ON, 0.0, 1.0)
	var shape := Vector2(1.0, lerpf(0.4, 1.0, on))
	ShepherdPictures.jumper.draw(drawer, middle, paints, facing_of(jumper.who), shape)
