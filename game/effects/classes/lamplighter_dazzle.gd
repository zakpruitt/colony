class_name LamplighterDazzle
extends LamplighterLook
## Dazzle. Rays are drawn into the lamp as it winds up ("gathers"), and as the ability is used its
## shutter opens for one hard flash ([LamplighterFlash], "flash"). From then on small stars turn
## before the eyes of each enemy it has blinded, and one that misses has struck the other way: it
## turns round with its blow, which comes down behind it ("dazzle").
##
## Double Flash: the shutter goes once more as that lands. Wrong One: each enemy goes for the one
## beside it and is there as the blow lands; one alone swings a blow all the way round itself, and
## it ends on its own head ("cuts"). Behind the Light: a thin rim stands before each ally until its
## shield is gone. White Hot: the edge of each enemy that the rays fell on glows, and burns away
## with the burn. Long Shadows: each enemy it stuns has its own shadow stand up behind it
## ([LamplighterShade]), which holds it by the arms and lies down as it is let go.


## Whom it has done what to, each till an age of the act. Times are the act's age.
class Dazzled:
	extends RefCounted
	var blinded := Lent.new()
	var burned := Lent.new()
	var shielded := Lent.new()
	var held := Lent.new()
	var all: Array[Lent] = [blinded, burned, shielded, held]
	## When each was blinded last, when the burn began, and the hold.
	var blinded_at: float = 0.0
	var burned_at: float = 0.0
	var held_at: float = 0.0
	## When those it has blinded strike each other, and when it flashes again.
	var wrong: float = INF
	var again: float = INF
	## Who has struck the other way, when last, and which way that was.
	var missed: Dictionary[int, float] = {}
	var ways: Dictionary[int, float] = {}


## Where the blows of Wrong One landed, and the way each went.
class Cuts:
	extends RefCounted
	var at := PackedVector2Array()
	var ways := PackedFloat32Array()


const ID: StringName = &"dazzle"
const DOUBLE_FLASH: StringName = &"double_flash"
const WRONG_ONE: StringName = &"wrong_one"
## The act of a wind-up outlives a use that is late by this; the light is gathered so long before a
## second flash.
const SLACK: float = 0.1
const GATHERS: float = 0.3
## The stars before the eyes: how many, turns a second, how far to either side at least and at most
## and how much of the figure's half-width, and how flat they turn. The sparkle as they come.
const STARS: int = 3
const TURNS: float = 1.1
const STARS_WIDE: Vector2 = Vector2(5, 9)
const STARS_SHARE: float = 0.5
const STARS_FLAT: float = 2.0
const ARMS: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
const SPARKLE: float = 0.16
const SPARKLE_OUT: float = 5.0
## A blow that goes the other way: its seconds, how far beside its striker it comes down and how big
## its cut is at least and at most. Its striker swings round so many seconds after it, when its
## figure has struck, and in so many; and how thin that is drawn at least on the way.
const MISS: float = 0.44
const MISS_OFF: float = 1.0
const MISS_CUT: Vector2 = Vector2(9, 18)
const TURNS_AFTER: float = 0.06
const TURNS_IN: float = 0.06
const THIN: float = 0.3
## The lunge at one's neighbour: seconds before the blow lands and after; how far at least and at
## most, and how much of the gap is left. How far one that is alone leans as it swings, and how far
## a guardian, which is too heavy to be moved, shudders.
const LUNGES: float = 0.28
const FALLS_BACK: float = 0.26
const LUNGE: Vector2 = Vector2(4, 18)
const LUNGE_LEFT: float = 14.0
const LEANS: float = 0.18
const SHUDDER: float = 1.0
## The swing of one that is alone: its seconds, how far out it goes round, at most how far, how wide
## it is, how long, and where it begins: before it, a little under level.
const SWINGS: float = 0.34
const SWING_OUT: float = 5.0
const SWING_MOST: float = 27.0
const SWING_WIDE: int = 3
const SWING_LONG: float = 2.6
const SWING_FROM: float = 0.3
## The cut where such a blow lands: its seconds and half its length.
const CUT: float = 0.26
const CUT_HALF: float = 8.0
const CUT_SPARKS: int = 3
const CUT_FAST: float = 60.0
## The rim before an ally: how far before it and how high over the floor, how tall it is, how far it
## bows, and pixels a second that the light on it runs.
const RIM_OFF: float = 12.0
const RIM_FROM: float = 4.0
const RIM_TALL: int = 24
const RIM_BOWS: float = 3.0
const RIM_HOT: float = 0.3
const RIM_RUNS: float = 30.0
## The light on an edge is white for so long, and as long after each second.
const WHITE_FOR: float = 0.2
## The shadow: how many seconds it stands up in and lies down in, and when its arms are round.
const STANDS_IN: float = 0.18
const LIES_IN: float = 0.14
const ARMS_FROM: float = 0.1
const ARMS_IN: float = 0.14

## How far each pixel of the rim bows, from its foot up; and the upright runs that they make: how
## far one bows, its first pixel and how many, and whether it is hot.
var _bows := PackedInt32Array()
var _runs: Array[Vector3i] = []
var _runs_hot: Array[bool] = []
## The feet of all who stand in the light of a flash, and where an edge is, in this frame.
var _feet := PackedFloat32Array()
var _edge := PackedVector2Array()
var _shade := LamplighterShade.new()


func _init(by: LamplighterDrawer) -> void:
	super(by)
	for up: int in RIM_TALL:
		var share: float = (up + 0.5) / RIM_TALL
		var bow: int = roundi(RIM_BOWS * sin(share * PI))
		var hot: bool = absf(share - 0.5) < RIM_HOT
		if up == 0 or bow != _bows[-1] or hot != _runs_hot[-1]:
			_runs.append(Vector3i(bow, up, 0))
			_runs_hot.append(hot)
		_bows.append(bow)
		_runs[-1].z += 1


func started(event: SimEvent, ability: AbilityDef) -> void:
	drawer.begin(&"gathers", event, ability.windup + SLACK)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var gathers: ClassDrawer.Act = drawer.find(&"gathers", event.source_id)
	if gathers != null:
		gathers.life = gathers.age
	_go_off(event)
	var act: ClassDrawer.Act = drawer.begin(ID, event, LamplighterFlash.LASTS)
	var dazzled := Dazzled.new()
	var wrong: AbilityEffect = DrawerEffects.added_by(ability, WRONG_ONE)
	dazzled.wrong = wrong.delay if wrong != null else INF
	var again: AbilityEffect = DrawerEffects.added_by(ability, DOUBLE_FLASH)
	dazzled.again = again.delay if again != null else INF
	drawer.keep(act, dazzled)


func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(ID, event.source_id)
	if act == null:
		return
	var dazzled: Dazzled = drawer.shape_of(act)
	var until: float = act.age + float(event.amount) / Simulation.TICKS_PER_SECOND
	match event.status:
		AbilityEffect.Status.BLINDED:
			dazzled.blinded.lend(event.target_id, until)
			dazzled.blinded_at = act.age
		AbilityEffect.Status.BURNING:
			dazzled.burned.lend(event.target_id, until)
			dazzled.burned_at = act.age
		AbilityEffect.Status.SHIELDED:
			dazzled.shielded.lend(event.target_id, until)
		AbilityEffect.Status.STUNNED:
			dazzled.held.lend(event.target_id, until)
			dazzled.held_at = act.age
	act.life = maxf(act.life, until)


## A shield that is used up takes its rim along.
func status_ended(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(ID, event.source_id)
	if act != null and event.status == AbilityEffect.Status.SHIELDED:
		(drawer.shape_of(act) as Dazzled).shielded.until[event.target_id] = 0.0


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if augment == DOUBLE_FLASH:
		_flash_again(event, effect.seconds)
	elif augment == WRONG_ONE:
		var cuts := Cuts.new()
		for i: int in drawer.reached_count():
			var id: int = drawer.reached(i)
			cuts.at.append(drawer.reached_at(i, true))
			cuts.ways.append(_way_to(id, _beside(id)))
			throw_sparks(cuts.at[i], CUT_SPARKS, CUT_FAST)
		drawer.keep(drawer.begin(&"cuts", event, CUT), cuts)


## The shutter opens for one flash.
func _go_off(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"flash", event, LamplighterFlash.LASTS)
	var lamp: Vector2 = lamp_of(act)
	var walls: Vector2 = walls_beside(Vector2(lamp.x, drawer.floor_row() - 2.0))
	drawer.keep(act, LamplighterFlash.new(drawer.world(), lamp, walls, act.salt))


## The shutter goes once more, and those it reaches are blinded for [param seconds].
func _flash_again(event: SimEvent, seconds: float) -> void:
	_go_off(event)
	var act: ClassDrawer.Act = drawer.find(ID, event.source_id)
	if act == null:
		act = drawer.begin(ID, event, seconds)
		drawer.keep(act, Dazzled.new())
	var dazzled: Dazzled = drawer.shape_of(act)
	dazzled.again = INF
	dazzled.blinded_at = act.age
	for i: int in drawer.reached_count():
		dazzled.blinded.lend(drawer.reached(i), act.age + seconds)
	act.life = maxf(act.life, act.age + seconds)


## One that is blinded has missed: its blow goes away from the one it was meant for.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.MISSED or event.flag:
		return
	var id: int = event.source_id
	for act: ClassDrawer.Act in drawer._acts:
		var dazzled: Dazzled = drawer.shape_of(act) as Dazzled
		if dazzled != null and dazzled.blinded.has(id, act.age):
			dazzled.missed[id] = act.age
			dazzled.ways[id] = -1.0 if feet_of(id).x < feet_of(event.target_id).x else 1.0


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var dazzled: Dazzled = drawer.shape_of(act) as Dazzled
	if dazzled == null:
		return
	for lent: Lent in dazzled.all:
		lent.leave_the_fallen(drawer)
	if _goes_wrong(act, dazzled):
		for id: int in dazzled.blinded.until:
			if drawer.standing(id):
				_go_wrong(id, act.age - dazzled.wrong)
		return
	for id: int in dazzled.missed:
		var since: float = act.age - dazzled.missed[id]
		if since < MISS and drawer.standing(id):
			_turn_round(id, dazzled.ways[id], since)


## True while those it has blinded go for each other, whatever else they were about.
func _goes_wrong(act: ClassDrawer.Act, dazzled: Dazzled) -> bool:
	var till: float = act.age - dazzled.wrong
	return till > -maxf(LUNGES, SWINGS) and till < FALLS_BACK


## Enemy [param id] has swung round after its blow, which went [param way] [param since] seconds
## ago, and turns back: drawn at a width below 0 it faces the other way, and its lunge with it.
func _turn_round(id: int, way: float, since: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null or is_guardian(id):
		_move(id, way * sin(since / MISS * TAU * 2.0) * SHUDDER * 2.0, 0.0)
		return
	var turned: float = minf(since - TURNS_AFTER, MISS - since) / TURNS_IN
	var wide: float = 1.0 - 2.0 * clampf(turned, 0.0, 1.0)
	sprite.loans.squeeze(Vector2(wide if absf(wide) > THIN else THIN, 1.0))
	if wide < -THIN:
		var rig := sprite.get_node(LamplighterShade.RIG) as Node2D
		var lunge: float = (rig.transform * SpriteLoans.FEET).x - SpriteLoans.FEET.x
		_move(id, 2.0 * way * lunge, 0.0)


## Enemy [param id] goes for the one beside it and falls back, its blow landing at [param till] 0;
## one that is alone leans into its swing and is thrown back by it.
func _go_wrong(id: int, till: float) -> void:
	var other: int = _beside(id)
	if other < 0:
		var share: float = clampf((till + SWINGS) / (SWINGS + FALLS_BACK), 0.0, 1.0)
		_move(id, 0.0, LEANS * sin(share * TAU))
		return
	var out: float = 1.0 - DrawerMath.ease_out(till / FALLS_BACK)
	if till <= 0.0:
		out = maxf(1.0 + till / LUNGES, 0.0) ** 2.0
	var apart: float = absf(feet_of(other).x - feet_of(id).x)
	_move(id, _way_to(id, other) * clampf(apart - LUNGE_LEFT, LUNGE.x, LUNGE.y) * out, 0.0)


## Enemy [param id]'s figure is drawn [param across] pixels from its place and [param turned]; a
## guardian's only shudders.
func _move(id: int, across: float, turned: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return
	if is_guardian(id):
		var shakes: bool = absf(across) > SHUDDER or absf(turned) > LEANS / 2.0
		sprite.loans.move_figure(Vector2(signf(across + turned) * SHUDDER if shakes else 0.0, 0.0))
	else:
		sprite.loans.move_figure(Vector2(roundf(across), 0.0), turned)


func ending(act: ClassDrawer.Act) -> void:
	var dazzled: Dazzled = drawer.shape_of(act) as Dazzled
	if dazzled == null:
		return
	var gone: float = act.age + GOES_OUT
	for lent: Lent in dazzled.all:
		lent.end(gone)
	dazzled.wrong = INF
	dazzled.again = INF
	act.life = minf(act.life, gone)


# --- Who stands where ---------------------------------------------------------


## The enemy standing nearest to enemy [param id], or -1 when it is alone.
func _beside(id: int) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null:
		return -1
	var found: int = -1
	var near: float = INF
	var here: float = feet_of(id).x
	for monster: Combatant in battle.monsters:
		if monster.id != id and drawer.standing(monster.id):
			var apart: float = absf(feet_of(monster.id).x - here)
			if apart < near:
				near = apart
				found = monster.id
	return found


## 1 when fighter [param to] stands to the right of enemy [param from], -1 when to its left; with
## nobody there, behind it.
func _way_to(from: int, to: int) -> float:
	if to < 0:
		return -way_of(from)
	return 1.0 if feet_of(to).x >= feet_of(from).x else -1.0


# --- What is seen -------------------------------------------------------------


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"gathers":
			var share: float = act.age / maxf(act.life - SLACK, 0.01)
			LamplighterFlash.gather(drawer, tone(), lamp_of(act), minf(share, 1.0))
		&"flash":
			var flash: LamplighterFlash = drawer.shape_of(act)
			flash.draw(drawer, tone(), lamp_of(act), act.facing, act.age, act.salt)
		&"cuts":
			_draw_cuts(act)
		ID:
			_draw_dazzled(act, drawer.shape_of(act) as Dazzled)


func _draw_dazzled(act: ClassDrawer.Act, dazzled: Dazzled) -> void:
	for id: int in dazzled.burned.until:
		if wears(dazzled.burned, id, act.age):
			_draw_edge(id, act, dazzled.burned.until[id] - act.age, act.age - dazzled.burned_at)
	for id: int in dazzled.held.until:
		if wears(dazzled.held, id, act.age):
			_draw_arms(id, act.age - dazzled.held_at, dazzled.held.until[id] - act.age)
	for id: int in dazzled.blinded.until:
		if _shows(dazzled.blinded, id, act.age):
			_draw_stars(id, act.age, act.age - dazzled.blinded_at)
	for id: int in dazzled.missed:
		var since: float = act.age - dazzled.missed[id]
		if since < MISS and drawer.standing(id) and not _goes_wrong(act, dazzled):
			_draw_miss(id, dazzled.ways[id], since / MISS)
	for id: int in dazzled.shielded.until:
		if _shows(dazzled.shielded, id, act.age):
			_draw_rim(id, act)
	var swung: float = 1.0 + (act.age - dazzled.wrong) / SWINGS
	if swung > 0.0 and swung < 1.0:
		for id: int in dazzled.blinded.until:
			if drawer.standing(id) and _beside(id) < 0:
				_draw_swing(id, swung)
	var gathered: float = 1.0 + (act.age - dazzled.again) / GATHERS
	if gathered > 0.0 and gathered < 1.0:
		LamplighterFlash.gather(drawer, tone(), lamp_of(act), gathered)


## True while fighter [param id] wears what [param lent] lends it at [param age], and in the frames
## it is drawn in when it is about to go.
func _shows(lent: Lent, id: int, age: float) -> bool:
	return wears(lent, id, age) and (lent.has(id, age + GOES_OUT) or not DrawerMath.blinked(age))


func draw_behind(act: ClassDrawer.Act, canvas: LamplighterBehind) -> void:
	if act.look == &"flash":
		_feet.clear()
		for hero: Hero in drawer.world().simulation.party.heroes:
			_add_feet(hero.id)
		var battle: Battle = drawer.world().simulation.expedition.battle
		for monster: Combatant in battle.monsters if battle != null else []:
			_add_feet(monster.id)
		var flash: LamplighterFlash = drawer.shape_of(act)
		flash.light_floor(canvas, tone(), lamp_of(act), act.age, _feet)
	var dazzled: Dazzled = drawer.shape_of(act) as Dazzled
	if dazzled == null:
		return
	for id: int in dazzled.held.until:
		if wears(dazzled.held, id, act.age):
			var sprite: CharacterSprite = drawer.world().character(id)
			var left: float = dazzled.held.until[id] - act.age
			var up: float = minf((act.age - dazzled.held_at) / STANDS_IN, left / LIES_IN)
			var away: float = 1.0 if sprite.position.x >= lamp_of(act).x else -1.0
			_shade.stand(canvas, sprite, DrawerMath.ease_out(up), away, lines.dim)


func _add_feet(id: int) -> void:
	if drawer.standing(id):
		_feet.append(feet_of(id).x)


## Stars turn before the eyes of enemy [param id], which sparkle [param since] it was blinded.
func _draw_stars(id: int, age: float, since: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var eyes: Vector2 = LamplighterBody.of(sprite.look.drawn_sheet).eyes_at(sprite)
	if since < SPARKLE:
		var out: float = roundf(SPARKLE_OUT * (1.0 - since / SPARKLE))
		drawer.line(eyes - Vector2(out, 0.0), eyes + Vector2(out, 0.0), Color.WHITE)
		drawer.line(eyes - Vector2(0.0, out), eyes + Vector2(0.0, out), Color.WHITE)
	var wide: float = SpriteBounds.half_width(sprite) * STARS_SHARE
	wide = clampf(wide, STARS_WIDE.x, STARS_WIDE.y)
	var beat: int = int(age * FLICKERS)
	for star: int in STARS:
		var turn: float = TAU * (age * TURNS + float(star) / STARS)
		var at: Vector2 = (eyes + Vector2(cos(turn) * wide, sin(turn) * STARS_FLAT)).round()
		if (beat + star * 2) % 6 < 3:
			for arm: Vector2 in ARMS:
				drawer.px(at + arm, tone().colour)
		drawer.px(at, Color.WHITE)


## The blow of enemy [param id] comes down beside it, [param way] of it, [param share] of its way
## gone: a cut from over its head to the floor, and the floor struck.
func _draw_miss(id: int, way: float, share: float) -> void:
	var half: float = SpriteBounds.half_width(drawer.world().character(id))
	var cut: float = clampf(half, MISS_CUT.x, MISS_CUT.y)
	var row: float = drawer.floor_row() - 1.0
	var x: float = feet_of(id).x + way * (half + MISS_OFF)
	var head: float = minf(share * 2.5, 1.0)
	var tail: float = clampf(share * 2.5 - 1.0, 0.0, 1.0)
	var steps: int = roundi(cut * 2.0)
	for step: int in steps + 1:
		var along: float = float(step) / steps
		if along >= tail and along <= head:
			var bow: Vector2 = Vector2.from_angle((along - 1.0) * PI / 2.0)
			var at := Vector2(x + bow.x * cut * way, row + bow.y * cut)
			drawer.px(at, Color.WHITE if head < 1.0 else tone().hot)
			drawer.px(at - Vector2(way, 0.0), lines.colour)
	if share > 0.3:
		var out: float = 2.0 + 4.0 * share
		var hits := Vector2(x + way * cut, row)
		drawer.line(hits - Vector2(out, 0.0), hits + Vector2(out, 0.0), lines.colour, 2, 1)


## The edge of enemy [param id] that the rays fell on glows, for [param left] seconds more and
## [param since] seconds from its first: white at first and at each blow of the burn, and the less
## is left, the less of it glows.
func _draw_edge(id: int, act: ClassDrawer.Act, left: float, since: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	var edge: PackedVector2Array = body.edge_of(sprite, lamp_of(act).x > sprite.position.x)
	_edge.resize(edge.size())
	body.bring_to_world(sprite, edge, _edge)
	var beat: int = int(act.age * FLICKERS)
	var kept: float = 1.3 * left / (left + since)
	var white: bool = fposmod(since, 1.0) < WHITE_FOR
	var under: float = drawer.floor_row()
	for index: int in _edge.size():
		if chance(act.salt + id, index) > kept or _edge[index].y >= under:
			continue
		var turn: int = (index + beat) % 5
		var colour: Color = tone().hot if turn < 2 else tone().colour
		drawer.px(_edge[index], Color.WHITE if white or turn == 4 else colour)


## The rim before ally [param id]: a thin bow, and a light that runs up it.
func _draw_rim(id: int, act: ClassDrawer.Act) -> void:
	var way: int = int(act.facing)
	var x: int = roundi(feet_of(id).x) + way * int(RIM_OFF)
	var foot: int = roundi(drawer.floor_row() - RIM_FROM)
	for index: int in _runs.size():
		var run: Vector3i = _runs[index]
		var there := Rect2i(x + way * run.x, foot - run.y - run.z + 1, 1, run.z)
		drawer.px_rect(there, tone().hot if _runs_hot[index] else tone().colour)
	var light: int = int(act.age * RIM_RUNS + id * 7) % (RIM_TALL * 2)
	for up: int in range(maxi(light - 1, 0), mini(light + 2, RIM_TALL)):
		drawer.px(Vector2(x + way * _bows[up], foot - up), Color.WHITE)


## The blow of enemy [param id], which is alone, goes all the way round it, from before it over its
## head: [param share] of the way.
func _draw_swing(id: int, share: float) -> void:
	var half: float = SpriteBounds.half_width(drawer.world().character(id))
	var out: float = roundf(minf(half + SWING_OUT, SWING_MOST))
	var middle: Vector2 = drawer.middle_of(id)
	var way: float = way_of(id)
	var under: float = drawer.floor_row()
	var steps: int = ceili(SWING_LONG * out)
	for step: int in steps:
		var angle: float = SWING_FROM - share * TAU + step / out
		if angle > SWING_FROM:
			break
		var colour: Color = lines.colour
		if step < steps / 6:
			colour = Color.WHITE
		elif step < steps / 2:
			colour = tone().hot
		for in_by: int in SWING_WIDE if step < steps / 2 else 1:
			var at: Vector2 = Vector2.from_angle(angle) * (out - in_by)
			if middle.y + at.y < under - 1.0:
				drawer.px(middle + Vector2(at.x * way, at.y), colour)


## A cut across each that was struck, the way the blow came.
func _draw_cuts(act: ClassDrawer.Act) -> void:
	var cuts: Cuts = drawer.shape_of(act)
	var share: float = act.age / act.life
	var colour: Color = tone().colour
	if share < 0.35:
		colour = Color.WHITE
	elif share < 0.7:
		colour = tone().hot
	for i: int in cuts.at.size():
		var along := Vector2(CUT_HALF * cuts.ways[i], CUT_HALF * 0.6)
		var from: Vector2 = cuts.at[i] - along * (1.0 - maxf(share * 2.0 - 1.0, 0.0))
		var to: Vector2 = cuts.at[i] + along * minf(share * 5.0, 1.0)
		drawer.line(from, to, colour)
		if share < 0.7:
			drawer.line(from + Vector2.DOWN, to + Vector2.DOWN, colour)


## The arms of the shadow of enemy [param id], which come round it [param since] seconds after it
## began to stand up, and go with [param left] seconds to go.
func _draw_arms(id: int, since: float, left: float) -> void:
	var share: float = minf((since - ARMS_FROM) / ARMS_IN, left / LIES_IN)
	if share > 0.0:
		var sprite: CharacterSprite = drawer.world().character(id)
		var half: float = SpriteBounds.half_width(sprite)
		share = DrawerMath.ease_out(share)
		LamplighterShade.hold(drawer, sprite, drawer.middle_of(id), half, share, lines.dim)
