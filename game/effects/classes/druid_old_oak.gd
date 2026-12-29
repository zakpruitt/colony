class_name DruidOldOak
extends DruidLook
## Old Oak. The Druid plants its log, and lights run along the floor to the middle of the party
## ("planting"). From the use on an oak of light grows out of the floor there, behind the figures
## ("oak", [class Oak]): its trunk, its boughs, and a crown over all their heads ([DruidCrown]). A
## light goes up the trunk and through the leaves before each heal, and falls from them on every
## ally; between, the leaves are calm. It goes after the last of what it does, from the top down.
##
## Squirrel: one sits on a bough and throws nuts at the enemies ([DruidSquirrel]). Falling Leaves
## and Ripe Acorns: one big leaf, and at the end an acorn, falls on the head of each ally
## ([DruidWindfall]). Another Ring: its trunk is one ring thicker with every heal. Cool Shade: the
## shade of its crown reaches out over the enemies and falls on them.


## What one use has grown, and what comes of it at which age of its act.
class Oak:
	extends RefCounted
	## Its trunk's foot on the floor, how far its crown reaches each way, and that.
	var foot: Vector2 = Vector2.ZERO
	var half: float = 0.0
	var crown: DruidCrown
	## What heals, when each of its heals comes, and how many have.
	var heals: AbilityEffect
	var beats := PackedFloat32Array()
	var healed: int = 0
	## Whom the light that falls now is for, when it is on them, and whether that is known.
	var light_to := PackedInt32Array()
	var lands: float = -INF
	var is_sure: bool = false
	## Whether each heal adds a ring to its trunk, and when it begins to go.
	var has_rings: bool = false
	var goes: float = 0.0
	var squirrel: DruidSquirrel
	## The leaves and the acorns, where it has them.
	var windfalls: Array[DruidWindfall] = []
	## What its shade does, the crown of that, on whom it falls, when, and when it goes.
	var cools: AbilityEffect
	var shade: DruidCrown
	var shade_foot: Vector2 = Vector2.ZERO
	var shade_on := PackedInt32Array()
	var shade_falls: float = INF
	var shade_goes: float = INF


const ID: StringName = &"old_oak"
const SQUIRREL: StringName = &"squirrel"
const FALLING_LEAVES: StringName = &"falling_leaves"
const ANOTHER_RING: StringName = &"another_ring"
const COOL_SHADE: StringName = &"cool_shade"
const RIPE_ACORNS: StringName = &"ripe_acorns"
## How far its crown reaches each way at least and at most, and past the allies at its ends; and for
## how many seconds the party is taken to walk on from the use: it stands among them as it heals.
const REACHES := Vector2(32.0, 58.0)
const PAST: float = 10.0
const WALK_ON: float = 1.2
## The seconds before its trunk comes and those that takes, and when its crown sprouts.
const STIRS: float = 0.06
const RISES: float = 0.3
const SPROUTS: float = 0.24
## The seconds it stands after the last of what it does, those in which it goes, and those of them
## before its trunk does.
const STAYS: float = 0.25
const FADES: float = 0.7
const TRUNK_LAST: float = 0.3
## The trunk: how high it is, how wide each way over its roots, the most rings it takes on, for how
## long a new one is bright, how far its roots go each way, how far aside it is looked for ground,
## how high its boughs leave it and end, and how far it is seen to go into the leaves.
const TALL: int = 38
const WIDE: float = 2.6
const MOST_RINGS: int = 6
const RINGS_BRIGHT: float = 0.12
const ROOTS: float = 6.0
const ASIDE: Array[float] = [0.0, -8.0, 8.0, -16.0, 16.0, -24.0, 24.0]
const BOUGHS_FROM: float = 19.0
const BOUGHS_TO: float = 36.0
const INTO_LEAVES: float = 3.0
## How far out each bough of a side reaches, as a share of the crown, and how much wider that is for
## its boughs to be a picture of their own.
const BOUGHS: Array[float] = [0.35, 0.72]
const BOUGHS_STEP: int = 4
## The light of a heal: seconds before it in which it goes up the trunk, those of its fall before
## and after, how far over the floor it falls from, how many drops of it fall on each, how wide, and
## how long one is.
const CLIMBS: float = 0.22
const FALLS: float = 0.3
const FALLS_ON: float = 0.16
const FALLS_FROM: float = 46.0
const DROPS: int = 5
const DROPS_WIDE: float = 7.0
const DROP_LONG: int = 4
## The lights that run along the floor as it is planted, and the wave from the log: its seconds, how
## far it goes each way, and how far ahead of the Druid it begins.
const RUNS: float = 0.3
const PLANTS: float = 0.4
const PLANTS_WIDE: float = 40.0
const LOG_AHEAD: float = 9.0
## The seconds before it falls from which the shade reaches out, those that takes, how far past the
## enemies it does, and how far under the crown it begins.
const SHADES_AHEAD: float = 0.45
const SHADES: float = 0.25
const SHADES_PAST: float = 12.0
const SHADES_UNDER: float = 8.0

## The trunk with no ring more, one, and so on; the boughs of one side of the narrowest crown, of a
## wider one, and so on; what falls from the leaves with a heal, and with the last of them, which is
## gone as the crown is.
static var _trunks: Array[DruidStamp] = []
static var _boughs: Array[DruidStamp] = []
static var _fall: DruidLeaves
static var _last_fall: DruidLeaves


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	DruidCrown.make_ready()
	DruidSquirrel.make_ready()
	DruidWindfall.make_ready()
	if not _trunks.is_empty():
		return
	for rings: int in MOST_RINGS + 1:
		_trunks.append(_trunk_of(rings))
	for wider: int in range(0, int(REACHES.y - REACHES.x) + BOUGHS_STEP, BOUGHS_STEP):
		_boughs.append(_boughs_of(REACHES.x + wider))
	_fall = DruidLeaves.new(DruidLeaves.LEAF, 7, 44.0, 5.0, 1.8, 24.0)
	_last_fall = DruidLeaves.new(DruidLeaves.LEAF, 7, 44.0, 5.0, STAYS + FADES, 24.0)


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = begin(&"planting", event, ability.windup + SLACK)
	var oak := Oak.new()
	_place(oak, act.from.x)
	drawer.keep(act, oak)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var planting: ClassDrawer.Act = drawer.find(&"planting", event.source_id)
	var act: ClassDrawer.Act = begin(&"oak", event, 0.0)
	if planting != null:
		planting.life = 0.0
	_lay_out(act, ability)


## Stands [param oak], whose Druid is at [param user], where the fight will have the party: in the
## middle of where they are bound for, or on the nearest earth to that where a ladder goes down, its
## crown over them there and where they are now. All of it stays inside the room.
func _place(oak: Oak, user: float) -> void:
	var now: Vector2 = ground.party_in(0.0, user)
	var then: Vector2 = ground.party_in(WALK_ON, user)
	var all := Vector2(minf(now.x, then.x), maxf(now.y, then.y))
	var room: Vector2 = ground.room()
	var middle: float = (then.x + then.y) / 2.0
	var inside: Vector2 = room + Vector2(1.0, -1.0) * ceilf(_reach_over(all, middle))
	middle = roundf(clampf(middle, inside.x, inside.y))
	for aside: float in ASIDE:
		var x: float = middle + aside
		if x >= inside.x and x <= inside.y and _has_roots_in(Vector2(x, drawer.floor_row() - 1.0)):
			middle = x
			break
	oak.foot = Vector2(middle, drawer.floor_row() - 1.0)
	oak.half = minf(_reach_over(all, middle), minf(middle - room.x, room.y - middle))


## How far a crown over [param middle] reaches each way to be over [param all], from the first of
## them to the last.
static func _reach_over(all: Vector2, middle: float) -> float:
	return clampf(maxf(middle - all.x, all.y - middle) + PAST, REACHES.x, REACHES.y)


func _has_roots_in(foot: Vector2) -> bool:
	var root := Vector2(ROOTS, 0.0)
	return ground.has_earth(foot - root) and ground.has_earth(foot + root)


## The oak that [param act] shows from now on, and what [param ability] does in time.
func _lay_out(act: ClassDrawer.Act, ability: AbilityDef) -> Oak:
	var oak := Oak.new()
	drawer.keep(act, oak)
	_place(oak, act.from.x)
	oak.crown = DruidCrown.new(oak.half, act.salt, ground.room_over.bind(oak.foot))
	oak.heals = DrawerEffects.own_later(ability, AbilityEffect.Does.HEAL)
	_add_beats(oak, oak.heals)
	var more: AbilityEffect = DrawerEffects.added_by(ability, ANOTHER_RING)
	oak.has_rings = more != null
	_add_beats(oak, more)
	for effect: AbilityEffect in ability.effects:
		var last: int = DrawerEffects.last_landing(effect, 0)
		oak.goes = maxf(oak.goes, float(last) / Simulation.TICKS_PER_SECOND)
	var throws: AbilityEffect = DrawerEffects.added_by(ability, SQUIRREL)
	if throws != null:
		oak.squirrel = DruidSquirrel.new(throws, oak.foot, oak.half, act.facing)
	for id: StringName in [FALLING_LEAVES, RIPE_ACORNS]:
		var falls: AbilityEffect = DrawerEffects.added_by(ability, id)
		if falls != null:
			oak.windfalls.append(DruidWindfall.new(falls, id == RIPE_ACORNS))
	oak.cools = DrawerEffects.added_by(ability, COOL_SHADE)
	if oak.cools != null:
		oak.shade_falls = oak.cools.delay
		oak.shade_goes = oak.cools.delay + oak.cools.seconds
		oak.goes = maxf(oak.goes, oak.shade_goes)
	oak.goes += STAYS
	act.life = oak.goes + FADES
	return oak


static func _add_beats(oak: Oak, effect: AbilityEffect) -> void:
	if effect == null:
		return
	for i: int in maxi(effect.repeats, 1):
		oak.beats.append(effect.delay + i * effect.every)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"oak", event.source_id)
	if act == null:
		act = _late(event, effect)
	var oak := drawer.shape_of(act) as Oak
	match augment:
		ID, ANOTHER_RING:
			oak.healed += 1
			if oak.healed > oak.beats.size():
				oak.beats.append(act.age)
			oak.light_to = those_reached()
			oak.lands = act.age
			oak.is_sure = true
		SQUIRREL:
			if oak.squirrel == null:
				oak.squirrel = DruidSquirrel.new(effect, oak.foot, oak.half, act.facing)
			oak.squirrel.strike(drawer.reached_at(0, true), act.age)
		FALLING_LEAVES, RIPE_ACORNS:
			_windfall_of(oak, effect, augment).land(those_reached(), act.age)
		COOL_SHADE:
			_spread_shade(oak, those_reached(), act.salt)
			oak.shade_falls = act.age
			oak.shade_goes = act.age + effect.seconds


## What [param effect] of [param augment] drops from [param oak], which has it from now on if its
## use was without the augment.
static func _windfall_of(oak: Oak, effect: AbilityEffect, augment: StringName) -> DruidWindfall:
	for each: DruidWindfall in oak.windfalls:
		if each.is_acorn == (augment == RIPE_ACORNS):
			return each
	oak.windfalls.append(DruidWindfall.new(effect, augment == RIPE_ACORNS))
	return oak.windfalls[-1]


## The oak of a use that the game skipped, as it stands by now.
func _late(event: SimEvent, effect: AbilityEffect) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = begin(&"oak", event, 0.0)
	act.age = age_of_use(event, effect)
	var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	var oak: Oak = _lay_out(act, held)
	for beat: float in oak.beats:
		oak.healed += 1 if beat < act.age - SLACK else 0
	return act


## Nothing more comes of it: it goes now, and what was on its way does not land. What has just
## landed is seen to its end.
func ending(act: ClassDrawer.Act) -> void:
	if act.look != &"oak":
		act.end_tick = 0
		return
	var oak := drawer.shape_of(act) as Oak
	oak.goes = minf(oak.goes, act.age)
	act.life = oak.goes + FADES
	for each: DruidWindfall in oak.windfalls:
		if each.is_sure:
			act.life = maxf(act.life, each.lands + each.lasts())
	if oak.squirrel != null:
		oak.squirrel.stop()
	if not oak.is_sure:
		oak.light_to.clear()
	if act.age < oak.shade_falls:
		oak.shade_on.clear()


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var oak := drawer.shape_of(act) as Oak
	if act.look != &"oak":
		_place(oak, act.from.x)
		return
	for beat: float in oak.beats:
		if act.age >= beat - FALLS and act.age < beat and oak.lands < beat and act.age < oak.goes:
			oak.light_to = all_found(act, oak.heals)
			oak.lands = beat
			oak.is_sure = false
	if act.age >= oak.goes:
		return
	if oak.squirrel != null:
		oak.squirrel.aim_at(self, act, act.age)
	for each: DruidWindfall in oak.windfalls:
		if each.to.is_empty() and act.age >= each.lands - each.ahead():
			each.to = all_found(act, each.effect)
	if oak.cools != null and oak.shade == null and act.age >= oak.shade_falls - SHADES_AHEAD:
		_spread_shade(oak, all_found(act, oak.cools), act.salt)


## The shade reaches from the crown's edge out over fighters [param ids], on whichever side of it
## they stand.
func _spread_shade(oak: Oak, ids: PackedInt32Array, salt: int) -> void:
	oak.shade_on = ids
	if oak.shade != null or ids.is_empty():
		return
	var left: float = oak.foot.x + oak.half - SHADES_UNDER
	var right: float = oak.foot.x - oak.half + SHADES_UNDER
	for id: int in ids:
		var x: float = drawer.world().character(id).position.x
		left = minf(left, x - SHADES_PAST)
		right = maxf(right, x + SHADES_PAST)
	oak.shade_foot = Vector2(roundf((left + right) / 2.0), oak.foot.y)
	var ceiling: Callable = ground.room_over.bind(oak.shade_foot)
	oak.shade = DruidCrown.new((right - left) / 2.0, salt + 3, ceiling)


# --- How it looks -------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var oak := drawer.shape_of(act) as Oak
	if act.look == &"planting":
		_draw_lights_run(act, oak, canvas)
		return
	var gone: float = act.age - oak.goes
	_draw_trunk(oak, canvas, act.age)
	_draw_crown(oak, canvas, act.age, false)
	if oak.squirrel != null:
		oak.squirrel.paint(self, canvas, act.age, act.age - SPROUTS, gone)
	for i: int in oak.healed:
		var is_last: bool = i == oak.beats.size() - 1
		var there: float = 1.0 if is_last else 1.0 - clampf(gone / FADES, 0.0, 1.0)
		var falls: DruidLeaves = _last_fall if is_last else _fall
		var from: Vector2 = oak.foot - Vector2(0.0, 40.0)
		falls.paint(canvas, inks, from, act.age - oak.beats[i], act.salt + i, 0, there)


func draw_calm(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	if act.look != &"oak":
		return
	var oak := drawer.shape_of(act) as Oak
	if oak.shade != null:
		var out: float = act.age - oak.shade_falls + SHADES_AHEAD
		var left: float = act.age - minf(oak.shade_goes, oak.goes)
		oak.shade.paint_shade(self, canvas, oak.shade_foot, out / SHADES, left, oak.foot.x)
	if act.age < oak.goes + TRUNK_LAST:
		_draw_boughs(oak, canvas, act.age - SPROUTS)
	_draw_crown(oak, canvas, act.age, true)


func draw(act: ClassDrawer.Act) -> void:
	if act.look != &"oak":
		return
	var oak := drawer.shape_of(act) as Oak
	var log_at: float = act.from.x + LOG_AHEAD * act.facing
	DrawerEffects.floor_wave(drawer, log_at, act.age, PLANTS, PLANTS_WIDE, tone())
	if act.age <= oak.lands + SLACK or oak.is_sure:
		_draw_falling(act, oak, oak.light_to, act.age - oak.lands, false)
	_draw_falling(act, oak, oak.shade_on, act.age - oak.shade_falls, true)
	for each: DruidWindfall in oak.windfalls:
		each.paint(self, oak.foot, act.age, act.salt, act.age - oak.goes)
	if oak.squirrel != null:
		oak.squirrel.paint_nut(self, act.age)


## The heal that a light goes up for or falls from now, or the last there was.
static func _beat_at(oak: Oak, age: float) -> float:
	var found: float = -INF
	for beat: float in oak.beats:
		if beat - CLIMBS * 2.0 <= age and beat - CLIMBS * 2.0 < oak.goes:
			found = maxf(found, beat)
	return found


## The lights that run along the floor from both ends of the party to where the trunk will come.
func _draw_lights_run(act: ClassDrawer.Act, oak: Oak, canvas: DrawerCanvas) -> void:
	var share: float = clampf(act.age / RUNS, 0.0, 1.0)
	for side: int in SIDES:
		var from: float = oak.foot.x + side * oak.half
		var to: Vector2 = Vector2(lerpf(from, oak.foot.x, share * share), oak.foot.y)
		var tail: Vector2 = Vector2(lerpf(from, to.x, share), oak.foot.y)
		canvas.line(tail, to, inks[1], 2, 2)
		canvas.line(to, to + Vector2(side * 4.0, 0.0), inks[3])


## The leaves of it that glow, or with [param still] those that do not. A heal's light comes into
## them from the top of the trunk, and is through them as it falls on the allies.
func _draw_crown(oak: Oak, canvas: DrawerCanvas, age: float, still: bool) -> void:
	var lit_for: float = age - _beat_at(oak, age) + CLIMBS
	oak.crown.paint(self, canvas, oak.foot, age - SPROUTS, lit_for, age - oak.goes, still)


## Its trunk, up to the leaves once they are out.
func _draw_trunk(oak: Oak, canvas: DrawerCanvas, age: float) -> void:
	var up: float = DrawerMath.ease_out((age - STIRS) / RISES)
	if up <= 0.0:
		return
	var rings: int = mini(oak.healed, MOST_RINGS) if oak.has_rings else 0
	var under := Vector2(0.0, roundf((1.0 - up) * TALL))
	var top: float = TALL
	if age >= SPROUTS + DruidCrown.COMES:
		top = minf(oak.crown.begins + INTO_LEAVES, TALL)
	var gone: float = age - oak.goes - TRUNK_LAST
	top = minf(top, TALL * (1.0 - gone / (FADES - TRUNK_LAST)))
	var within: Rect2i = DruidStamp.ANYWHERE
	within.position.y = roundi(oak.foot.y - top)
	var is_new: bool = rings > 0 and age - oak.beats[rings - 1] < RINGS_BRIGHT
	var worn: PackedColorArray = bright if is_new else inks
	_trunks[rings].paint(canvas, worn, oak.foot + under, false, 1.0, within)
	var climbs: float = (age - _beat_at(oak, age) + CLIMBS * 2.0) / CLIMBS
	if climbs >= 0.0 and climbs < top / TALL:
		var half: int = roundi(WIDE + rings)
		var at := Vector2i(roundi(oak.foot.x) - half, roundi(oak.foot.y - climbs * TALL))
		canvas.px_rect(Rect2i(at, Vector2i(half * 2 + 1, 2)), inks[4])
		canvas.px_rect(Rect2i(at + Vector2i(0, 2), Vector2i(half * 2 + 1, 2)), inks[3])


## Its boughs, two to each side of a wide crown, [param since] seconds after that sprouted.
func _draw_boughs(oak: Oak, canvas: DrawerCanvas, since: float) -> void:
	var out: float = DrawerMath.ease_out(since / RISES)
	if since <= 0.0:
		return
	var fork: Vector2 = oak.foot - Vector2(0.0, BOUGHS_FROM)
	if out >= 1.0:
		var grown: DruidStamp = _boughs[roundi((oak.half - REACHES.x) / BOUGHS_STEP)]
		for side: int in SIDES:
			grown.paint(canvas, inks, fork + Vector2(side, 0), side < 0)
		return
	for side: int in SIDES:
		for reach: float in BOUGHS:
			var to := Vector2(side * oak.half * reach, BOUGHS_FROM - BOUGHS_TO) * out
			canvas.line(fork + Vector2(side, 1), fork + to + Vector2(0, 1), inks[0])
			canvas.line(fork + Vector2(side, 0), fork + to, inks[2])


## The light that falls from the leaves on each of [param ids], or with [param dim] the shade: at
## its head [param since] seconds ago, then down to its feet.
func _draw_falling(
	act: ClassDrawer.Act, oak: Oak, ids: PackedInt32Array, since: float, dim: bool
) -> void:
	var share: float = (since + FALLS) / (FALLS + FALLS_ON)
	if share < 0.0 or share >= 1.0:
		return
	var from: float = oak.foot.y - FALLS_FROM
	for i: int in ids.size():
		if not drawer.standing(ids[i]):
			continue
		var x: float = drawer.world().character(ids[i]).position.x
		for drop: int in DROPS:
			var late: float = share - 0.18 * chance(act.salt + i, drop)
			var down: float = pow(maxf(late, 0.0) / 0.82, 1.6) * FALLS_FROM
			if late <= 0.0 or down >= FALLS_FROM:
				continue
			var aside: float = (float(drop) / (DROPS - 1) - 0.5) * 2.0 * DROPS_WIDE
			var tip := Vector2i(roundi(x + aside), roundi(from + down))
			var tall: int = mini(DROP_LONG, roundi(down) + 1)
			drawer.px_rect(Rect2i(tip.x, tip.y - tall, 1, tall), inks[0 if dim else 2])
			drawer.px_rect(Rect2i(tip.x, tip.y - 1, 1, 2), inks[1 if dim else 4])


# --- Its pictures -------------------------------------------------------------


## The trunk with [param rings] rings more, held by the middle of its foot: dark, its edges lit and
## its bark in short upright strokes, black round it.
static func _trunk_of(rings: int) -> DruidStamp:
	var reach: int = ceili(WIDE) + rings + 6
	var rows := PackedStringArray()
	for up: int in range(TALL - 1, -1, -1):
		var wide: float = WIDE + rings + (maxf(4.6 - up * 1.3, 0.0) if up < 6 else 0.0)
		var row: String = ""
		for x: int in range(-reach, reach + 1):
			var off: float = absf(x - roundf(sin(up * 0.16) * 1.2))
			if off > wide + 1.0:
				row += "."
			elif off > wide:
				row += "#"
			elif off > wide - 1.0:
				row += "o"
			else:
				row += "m" if chance(x + 90, up / 4) > 0.55 else "#"
		rows.append(row)
	return DruidStamp.new(rows, Vector2i(reach, TALL - 1))


## The boughs to one side of a crown that reaches [param half] pixels each way, held by where they
## leave the trunk: a line each, black under it.
static func _boughs_of(half: float) -> DruidStamp:
	var inked: Dictionary[Vector2i, String] = {}
	for ink: String in ["#", "o"]:
		for reach: float in BOUGHS:
			var to := Vector2(half * reach, BOUGHS_FROM - BOUGHS_TO)
			var steps: int = ceili(maxf(to.x, -to.y))
			for step: int in steps + 1:
				var place := Vector2i((to * step / steps).round())
				inked[place + (Vector2i.DOWN if ink == "#" else Vector2i.ZERO)] = ink
	var rows := PackedStringArray()
	for y: int in range(int(BOUGHS_FROM - BOUGHS_TO), 2):
		var row: String = ""
		for x: int in ceili(half * BOUGHS[-1]) + 1:
			row += inked.get(Vector2i(x, y), ".")
		rows.append(row)
	return DruidStamp.new(rows, Vector2i(0, int(BOUGHS_TO - BOUGHS_FROM)))
