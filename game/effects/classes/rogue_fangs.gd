class_name RogueFangs
extends RogueLook
## Crossed Fangs. At the use three dim afterimages of the dash stand between the Rogue and its
## target, thinning one after another ("dash"), and the first cut crosses the target ("cross");
## the second cut crosses it the other way at the ability's second cut, and the cross stays on the
## target for [constant CROSS_LIFE] after it, hot, then the class colour, then dim, dripping: drops
## fall from it and lie on the floor a moment. It goes with the target if the target dies.
##
## Third Fang lands as a third cut, level, through the cross; Flurry as four short fast cuts, each
## at another angle and each with a spark. With Deep Cuts the cross drips for as long as the bleed
## lasts.


## The cuts of one cross.
class Cuts:
	extends RefCounted
	## Each cut: its half length across and down in pixels (its slope), the act's age at its
	## making, and its seconds bright (0 for one that stays as long as the cross).
	var cuts := PackedVector4Array()
	## The tick of the use: a landing of its own on that tick is the first cut, drawn at the use.
	var used_tick: int = 0
	## The act's age as the cross was whole (its second cut), or -1 before.
	var crossed: float = -1.0
	## Game seconds since the last drop.
	var dripped: float = 0.0
	## How many Flurry cuts have come.
	var flurried: int = 0
	## Whether Deep Cuts keeps the cross dripping for its bleed.
	var deep: bool = false
	var marked: bool = false
	var weakened: bool = false


## The afterimages of one dash.
class Ghosts:
	extends RefCounted
	## Each afterimage's x, and its height.
	var at := PackedVector2Array()


const ID: StringName = &"crossed_fangs"
## A cut's half length across and down, in pixels.
const CUT: Vector2 = Vector2(9, 7)
## Third Fang's level cut, and a Flurry cut's half length.
const LEVEL: float = 11.0
const SHORT: float = 5.0
## The angles of Flurry's four cuts, in degrees from level.
const FLURRY_ANGLES: Array[float] = [25.0, -65.0, 80.0, -20.0]
## Seconds a cut is white, then wide; a Flurry cut's seconds; a later cut's seconds bright.
const WHITE: float = 0.05
const WIDE: float = 0.1
const FLURRY_LIFE: float = 0.16
const CUT_LIFE: float = 0.3
## Seconds the cross stays after its second cut, and the shares of them it is hot, then the class
## colour, then dim; those it blinks out over.
const CROSS_LIFE: float = 0.6
const HOT_SHARE: float = 0.25
const COLOUR_SHARE: float = 0.6
const GOING: float = 0.1
## Seconds between drops from the cross while it is bright, then after.
const DRIP_EVERY: float = 0.07
const DRIP_SLOW: float = 0.2
## Drops sprayed at the second cut; sparks of a Flurry cut.
const CROSS_SPRAY: int = 8
const FLURRY_SPARKS: int = 3
## The afterimages: how many, their seconds, the seconds between one thinning and the next, the
## share of the Rogue's height they stand.
const GHOSTS: int = 3
const GHOST_LIFE: float = 0.22
const GHOST_APART: float = 0.06
const GHOST_TALL: float = 0.8


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var dash: ClassDrawer.Act = drawer.begin(&"dash", event, GHOST_LIFE + GHOST_APART * GHOSTS)
	var ghosts := Ghosts.new()
	var tall: float = roundf(drawer.height_of(event.source_id) * GHOST_TALL)
	for i: int in GHOSTS:
		var x: float = roundf(lerpf(dash.from.x, dash.at.x, (i + 1.0) / (GHOSTS + 1.0)))
		ghosts.at.append(Vector2(x, tall))
	drawer.keep(dash, ghosts)
	var second: float = 0.0
	var last: float = 0.0
	var bleed: float = 0.0
	for effect: AbilityEffect in ability.effects:
		if effect.lands != AbilityEffect.Lands.TARGET:
			continue
		if effect.does == AbilityEffect.Does.DAMAGE and effect.repeats > 1 and effect.delay <= 0.0:
			second = effect.every
		if effect.does == AbilityEffect.Does.DAMAGE and effect.comes_later():
			last = maxf(last, effect.delay + (maxi(effect.repeats, 1) - 1) * effect.every)
		if (
			effect.does == AbilityEffect.Does.STATUS
			and effect.status == AbilityEffect.Status.BLEEDING
		):
			bleed = maxf(bleed, effect.seconds)
	var cross: ClassDrawer.Act = drawer.begin(&"cross", event, second + CROSS_LIFE)
	cross.at = drawer.middle_of(event.target_id)
	var cuts := Cuts.new()
	cuts.used_tick = event.tick
	# The first cut opens a landing in the tick of the use. Immediate statuses can
	# follow within that landing, so the single target's marks come from the held cut.
	cuts.marked = DrawerEffects.added_by(ability, &"opening") != null
	cuts.weakened = DrawerEffects.added_by(ability, &"exposed") != null
	cuts.cuts.append(Vector4(-CUT.x, -CUT.y, 0.0, 0.0))
	drawer.keep(cross, cuts)
	if last > second:
		cross.end_tick = event.tick + Combatant.seconds_to_ticks(last) + PAST_LAST
	if DrawerEffects.added_by(ability, &"deep_cuts") != null:
		cuts.deep = true
		cross.end_tick = maxi(cross.end_tick, event.tick + Combatant.seconds_to_ticks(bleed))


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var cross: ClassDrawer.Act = drawer.find(&"cross", event.source_id)
	var cuts: Cuts = drawer.shape_of(cross) as Cuts if cross != null else null
	if cuts == null:
		return
	match augment:
		ID:
			if event.tick == cuts.used_tick or cuts.crossed >= 0.0:
				return
			cuts.cuts.append(Vector4(CUT.x, -CUT.y, cross.age, 0.0))
			cuts.crossed = cross.age
			cross.life = cross.age + CROSS_LIFE
			drawer.spray(cross.at, CROSS_SPRAY, -cross.facing, tone())
		&"third_fang":
			cuts.cuts.append(Vector4(LEVEL, 0.0, cross.age, CUT_LIFE))
			cross.life = maxf(cross.life, cross.age + CUT_LIFE)
		&"flurry":
			var angle: float = deg_to_rad(FLURRY_ANGLES[cuts.flurried % FLURRY_ANGLES.size()])
			cuts.flurried += 1
			var half := Vector2(cos(angle) * SHORT, sin(angle) * SHORT)
			cuts.cuts.append(Vector4(half.x, half.y, cross.age, FLURRY_LIFE))
			cross.life = maxf(cross.life, cross.age + FLURRY_LIFE)
			var spot: Vector2 = cross.at + half
			for i: int in FLURRY_SPARKS:
				var rng: RandomNumberGenerator = drawer.rng()
				var out := Vector2(rng.randf_range(-60.0, 60.0), -rng.randf_range(30.0, 80.0))
				drawer.spark(spot, out, tone().hot if i > 0 else Color.WHITE, 0.25, 300.0)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look != &"cross":
		return
	if not drawer.standing(act.target):
		act.end_tick = -1
		act.life = act.age
		return
	act.at = drawer.middle_of(act.target)
	var cuts: Cuts = drawer.shape_of(act) as Cuts
	if cuts == null:
		return
	cuts.dripped += delta
	var bright: bool = cuts.crossed < 0.0 or act.age - cuts.crossed < CROSS_LIFE
	if not bright and not cuts.deep:
		return
	var every: float = DRIP_EVERY if bright else DRIP_SLOW
	if cuts.dripped < every:
		return
	cuts.dripped = 0.0
	var rng: RandomNumberGenerator = drawer.rng()
	var along: float = rng.randf_range(-1.0, 1.0)
	var spot := Vector2(act.at.x + along * CUT.x, act.at.y + absf(along) * CUT.y)
	drawer.drop(spot, Vector2(rng.randf_range(-6.0, 6.0), 0.0), tone())


## A cross kept for a bleed or for cuts still to come plays out, as the fight ends, the moments
## its cross and its cuts already made have left.
func ending(act: ClassDrawer.Act) -> void:
	if act.look != &"cross" or act.end_tick < 0:
		return
	var cuts: Cuts = drawer.shape_of(act) as Cuts
	act.end_tick = -1
	act.life = act.age
	if cuts == null:
		return
	var crossed: float = cuts.crossed if cuts.crossed >= 0.0 else act.age
	act.life = maxf(act.life, crossed + CROSS_LIFE)
	for i: int in cuts.cuts.size():
		var cut: Vector4 = cuts.cuts[i]
		act.life = maxf(act.life, cut.z + cut.w)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"dash":
			_draw_ghosts(act)
		&"cross":
			_draw_cross(act)


## The afterimages, dim, every other row, each thinning from three pixels to one and going.
func _draw_ghosts(act: ClassDrawer.Act) -> void:
	var ghosts: Ghosts = drawer.shape_of(act) as Ghosts
	if ghosts == null:
		return
	var feet: int = roundi(act.from.y) - 1
	for i: int in ghosts.at.size():
		var t: float = act.age - GHOST_APART * i
		var wide: int = 3 - floori(clampf(t / GHOST_LIFE, 0.0, 1.0) * 3.0)
		if t < 0.0 or wide <= 0:
			continue
		var ghost: Vector2 = ghosts.at[i]
		var left: int = roundi(ghost.x) - wide / 2

		var eye := Vector2(ghost.x + 2 * act.facing, feet - ghost.y + 3)
		drawer.px_line(eye, eye + Vector2(-act.facing * 5, -1), tone().colour)
		drawer.px(eye, tone().hot)
		drawer.px_line(eye + Vector2(0, 1), eye + Vector2(-act.facing * 8, -4), tone().dim)
		for y: int in range(0, int(ghost.y), 2):
			var shoulder: bool = y > ghost.y * 0.35 and y < ghost.y * 0.8
			var lean: int = roundi(act.facing * (float(y) / ghost.y - 0.6) * 9)
			var cape: int = wide if shoulder else 0
			var x: int = left + lean - (cape if act.facing > 0 else 0)
			drawer.px_rect(Rect2i(x, feet - y, wide + cape, 1), tone().dim)


## The cuts: the cross's two in white, hot, the class colour and dim as it ages, blinking out
## after [constant CROSS_LIFE] unless Deep Cuts keeps them; the later ones bright for a moment.
func _draw_cross(act: ClassDrawer.Act) -> void:
	var cuts: Cuts = drawer.shape_of(act) as Cuts
	if cuts == null:
		return
	if act.end_tick < 0 and act.life - act.age < GOING and DrawerMath.blinked(act.age):
		return
	_draw_wound(act, cuts)
	var held: float = act.age - cuts.crossed if cuts.crossed >= 0.0 else 0.0
	var shown: bool = cuts.deep or held < CROSS_LIFE
	if not cuts.deep and CROSS_LIFE - held < GOING and DrawerMath.blinked(act.age):
		shown = false
	var colour: Color = tone().hot
	if held > CROSS_LIFE * COLOUR_SHARE:
		colour = tone().dim
	elif held > CROSS_LIFE * HOT_SHARE:
		colour = tone().colour
	for i: int in cuts.cuts.size():
		var cut: Vector4 = cuts.cuts[i]
		var age: float = act.age - cut.z
		if (cut.w > 0.0 and age >= cut.w) or (cut.w <= 0.0 and not shown):
			continue
		var half := Vector2(cut.x, cut.y)
		var own: Color = colour if cut.w <= 0.0 else tone().hot
		if age < WHITE:
			own = Color.WHITE
		drawer.px_line(act.at - half, act.at + half, own)
		if age < WIDE:
			drawer.px_line(
				act.at - half + Vector2.DOWN, act.at + half + Vector2.DOWN, tone().colour
			)
		if cut.w > 0.0:
			var through: Vector2 = act.at + half * (1.0 + 1.2 * age / cut.w)
			drawer.px_line(act.at + half, through, tone().colour)
			drawer.px(through, tone().hot)


func _draw_wound(act: ClassDrawer.Act, cuts: Cuts) -> void:
	var t: float = minf(1.0, act.age / 0.75)
	for side: int in [-1, 1]:
		if cuts.deep:
			var tear := act.at + Vector2(side * 4, 3)
			var depth: float = 4 + 2 * sin(act.age * 12 + side * 2)
			drawer.px_line(tear, tear + Vector2(0, depth), tone().colour)
			drawer.px(tear + Vector2(1, depth), tone().dim)
		if cuts.marked and t < 1.0:
			var tip := act.at + Vector2(side * (10 + 6 * pow(1.0 - t, 4)), 0)
			drawer.px_line(tip, tip + Vector2(side * 3, -3), tone().colour)
			drawer.px_line(tip, tip + Vector2(side * 3, 3), tone().colour)
			drawer.px(tip, tone().hot)
		if cuts.weakened and t < 1.0:
			var broken := act.at + Vector2(side * (2 + 6 * t), -10 + 5 * t * t)
			var end := broken + Vector2(side * 4, -3 + 5 * t)
			drawer.px_line(broken, end, tone().hot if t < 0.4 else tone().colour)
			drawer.px_line(end + Vector2(0, -2), end + Vector2(0, 2), tone().dim)
