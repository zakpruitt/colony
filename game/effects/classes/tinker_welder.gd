class_name TinkerWelder
extends TinkerLook
## Arc Welder. At the use a jagged arc joins the Tinker's torch (its wrench's tip) and the target
## and holds, jagging anew [constant JAG] times a second, until the last landing the Tinker holds
## for it ("arc"); at each of its landings sparks shower off the weld point and fall. At its own
## last landing, the hot weld, it overloads: the arc goes white and thick for
## [constant OVERLOAD] and a square burst opens on the target. The arc follows both ends and ends
## if either dies; a flare the target's killing landing began plays out toward where it stood.
##
## Long Arc's four more landings shower sparks the same, the arc held through them. Chain Arc
## jumps a second arc from the target to the fighter it struck at each of its two landings. Flash
## holds a white square across its radius for a tenth of a second at its landing. Patch Up raises a
## small square of the class colour over each ally it mends ("patch"). Slag drips from the
## weld as beads of hot metal.
##
## The arc waits on the fight; an overload, a chain begun, a burst and the squares play out.


## What an arc keeps: the act's age at its overload and at Chain Arc's jump (-INF for none), and
## the fighter that jump struck.
class Held:
	extends TinkerLook.Kept
	var overload: float = -INF
	var chained: float = -INF
	var chain_to: int = -1
	var extended: float = -INF
	var pulse: float = -INF


## The allies Patch Up mended.
class Mended:
	extends TinkerLook.Kept
	var over := PackedInt32Array()


const ID: StringName = &"arc_welder"
## The arc: its points, how often it jags anew (times a second), how far its outer and inner
## strands are thrown aside (pixels), and the share of frames the outer strand is out.
const POINTS: int = 7
const JAG: float = 12.0
const OUTER: float = 14.0
const INNER: float = 6.0
const FLICKER: float = 0.15
## Seconds the arc is white and thick at the weld; pixels from the target's middle toward the
## Tinker the weld point is.
const OVERLOAD: float = 0.12
const WELD_SIDE: float = 2.0
## Sparks at each landing, and at the weld; the weld's burst (pixels from middle to side) and its
## ones and zeros.
const SPARKS: int = 7
const WELD_SPARKS: int = 12
const WELD_HALF: float = 13.0
const BITS: int = 14
## Seconds a chained arc shows.
const CHAIN: float = 0.15
## Patch Up: its seconds, the pixels its squares rise and their size from middle to side.
const PATCH_LIFE: float = 0.7
const PATCH_RISE: float = 10.0
const PATCH_HALF: int = 2
## Tiles: the least reach a square is drawn across.
const NEAR_TILE: float = 0.5


func started(event: SimEvent, ability: AbilityDef) -> void:
	var preheat := drawer.begin(&"preheat", event, ability.windup)
	preheat.from = TinkerDrawer.on_figure(preheat.from, TinkerDrawer.TORCH, preheat.facing)


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"arc", event, INF)
	act.end_tick = TinkerLook.last_of(ability, event.tick) + PAST_LAST
	_follow(act)
	drawer.keep(act, Held.new())


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if augment == &"patch_up":
		var patch: ClassDrawer.Act = drawer.begin(&"patch", event, PATCH_LIFE)
		var mended := Mended.new()
		for i: int in drawer.reached_count():
			var id: int = drawer.reached(i)
			if drawer.standing(id):
				mended.over.append(id)
		drawer.keep(patch, mended)
	var act: ClassDrawer.Act = drawer.find_of(&"arc", event.source_id, ID)
	if augment == &"flash":
		_flash(event, round_target(act, event))
	var arc: Held = drawer.shape_of(act) as Held if act != null else null
	if arc == null:
		return
	match augment:
		ID:
			if effect.repeats > 1:
				arc.pulse = act.age
				drawer.shower(act.at, SPARKS, -act.facing, tone())
			else:
				arc.overload = act.age
				flare_for(act, arc, event, OVERLOAD)
				var middle: Vector2 = drawer.middle_of(act.target)
				open_square(burst_at(event, middle), middle, WELD_HALF, BITS)
				drawer.shower(act.at, WELD_SPARKS, -act.facing, tone())
		&"long_arc":
			arc.extended = act.age
			arc.pulse = act.age
			drawer.shower(act.at, SPARKS, -act.facing, tone())
		&"slag":
			var splash := burst_at(event, act.at)
			var burst := drawer.shape_of(splash) as TinkerBurst
			burst.slag = act.at
			burst.slag_at = splash.age
			burst.busy = maxf(burst.busy, splash.age + 0.8)
			splash.life = maxf(splash.life, burst.busy)
		&"chain_arc":
			arc.chained = act.age
			arc.chain_to = drawer.reached(0)
			flare_for(act, arc, event, CHAIN)
	seen_last(act, event)


## Flash's white square of [param landing], across its radius with its middle at [param centre]. It
## shows though the arc went with its target.
func _flash(landing: SimEvent, centre: Vector2) -> void:
	var flash: ClassDrawer.Act = burst_at(landing, centre)
	var burst: TinkerBurst = drawer.shape_of(flash) as TinkerBurst
	if burst == null:
		return
	var half: float = maxf(landing.radius, NEAR_TILE) * World.TILE
	burst.square(centre, flash.age, half, TinkerBurst.Kind.FLASH)
	flash.life = maxf(flash.life, burst.ends())


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"arc":
		var user: CharacterSprite = drawer.world().character(act.source)
		if user == null or user.is_dead():
			act.end_tick = -1
			act.life = act.age
			return
		if act.end_tick >= 0 and not drawer.standing(act.target):
			target_gone(act)
		_follow(act)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"preheat":
			var gap := 2.0 + 9.0 * (1.0 - act.age / act.life)
			var pole := Vector2.UP * gap
			TinkerPaint.arc(
				drawer,
				act.from - pole,
				act.from + pole,
				5,
				act.salt + int(act.age * JAG),
				6,
				tone().hot
			)
			for side: float in [-1.0, 1.0]:
				drawer.px(act.from + pole * side, Color.WHITE)
		&"arc":
			_draw_arc(act)
		&"patch":
			_draw_patch(act)
		_:
			super(act)


## Puts the arc's ends on the user's torch and the target's weld point.
func _follow(act: ClassDrawer.Act) -> void:
	var user: CharacterSprite = drawer.world().character(act.source)
	if user != null:
		act.from = TinkerDrawer.on_figure(user.position, TinkerDrawer.TORCH, act.facing)
	act.at = drawer.middle_of(act.target) - Vector2(act.facing * WELD_SIDE, 0.0)


func _draw_arc(act: ClassDrawer.Act) -> void:
	var arc: Held = drawer.shape_of(act) as Held
	if arc == null:
		return
	var frame: int = int(act.age * JAG)
	var key: int = act.salt + frame * 7
	var white: bool = act.age - arc.overload < OVERLOAD
	if white or TinkerPaint.noise(key, 99) >= FLICKER:
		var outer: Color = tone().hot if white else tone().colour
		TinkerPaint.arc(drawer, act.from, act.at, POINTS, key + 1, OUTER, outer)
	var inner: Color = Color.WHITE if white else tone().hot
	TinkerPaint.arc(drawer, act.from, act.at, POINTS, key, INNER, inner, 2 if white else 1)
	var pulse := (act.age - arc.pulse) / 0.18
	if pulse < 1.0:
		var at := act.from.lerp(act.at, pulse)
		var radius := 2 if arc.extended > -INF else 1
		TinkerPaint.outline(drawer, TinkerPaint.square(at, radius), tone().hot)
		if arc.extended > -INF:
			var fork := Vector2.UP * sin(pulse * PI) * 10.0
			TinkerPaint.arc(drawer, at + fork, at - fork, 6, key, 6, tone().colour)
	var x: int = roundi(act.at.x)
	var y: int = roundi(act.at.y)
	drawer.px_rect(Rect2i(x - 1, y - 1, 3, 3), tone().hot)
	drawer.px_rect(Rect2i(x, y, 1, 1), Color.WHITE)
	if act.age - arc.chained < CHAIN and drawer.knows(arc.chain_to):
		var to: Vector2 = drawer.middle_of(arc.chain_to)
		if act.at.distance_squared_to(to) < 25:
			var split := act.at + Vector2(13 * act.facing, -9)
			TinkerPaint.arc(drawer, act.at, split, POINTS, key + 3, OUTER, tone().colour)
			TinkerPaint.arc(drawer, split, to, POINTS, key + 2, OUTER, tone().hot)
		else:
			TinkerPaint.arc(drawer, act.at, to, POINTS, key + 2, OUTER, tone().hot)


## Over each ally Patch Up mended, a small square of the class colour rising, blinking out at
## the end.
func _draw_patch(act: ClassDrawer.Act) -> void:
	var mended: Mended = drawer.shape_of(act) as Mended
	if mended == null:
		return
	var share: float = act.age / PATCH_LIFE
	if share > 0.75 and int(act.age * 18.0) % 2 == 1:
		return
	var rise: float = roundf(PATCH_RISE * share)
	for id: int in mended.over:
		if not drawer.standing(id):
			continue
		var at: Vector2 = drawer.middle_of(id) - Vector2(0.0, rise)
		TinkerPaint.outline(drawer, TinkerPaint.square(at, PATCH_HALF), tone().colour)
		TinkerPaint.line(drawer, at + Vector2.UP, at + Vector2.DOWN, tone().hot)
		TinkerPaint.line(drawer, at + Vector2.LEFT, at + Vector2.RIGHT, tone().hot)
		for side: float in [-1.0, 1.0]:
			var edge := at + Vector2(side * (4.0 + 4 * (1.0 - share)), 0)
			TinkerPaint.line(drawer, edge + Vector2.UP * 3, edge + Vector2.DOWN * 3, tone().dim)
