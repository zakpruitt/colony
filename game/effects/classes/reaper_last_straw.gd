class_name ReaperLastStraw
extends ReaperLook
## The Last Straw. The blade lights up while it winds up ("lights"), and a line as thin as a hair
## goes over all heads to the weakest enemy, wherever it stands: one thin cut. From the use on
## ("straw") its light runs down to the floor and back along it into the blade, which stays full of
## it until the second swing: then one huge pale cut comes down on whoever is the nearest ("fall").
##
## Straw by Straw: the light goes once round the blade, and the second cut stands twice as tall.
## Waste Nothing: a thread of it goes into the hood and the eyes flare. Pick of the Crop: a second
## thin cut on the one beside the first, and its light comes too. Passed Round: it jumps from the
## blade to each ally's weapon ("passed"). Cold Feet: they lean back, with frost at their feet, for
## as long as they are held ("cold").


## One thin cut: whom it found, where, and when, in game seconds after the use; and how long its
## light takes back to the blade.
class Found:
	extends RefCounted
	var id: int = -1
	var at: Vector2 = Vector2.ZERO
	var when: float = 0.0
	var returns: float = 0.0


## What one use has under way.
class Straw:
	extends RefCounted
	var cuts: Array[Found] = []
	## The second cut's effect, when it falls, and whether the scythe has been drawn back for it; and
	## as it comes down, on which spot of the floor, and how tall it stands there.
	var second: AbilityEffect
	var falls: float = 0.0
	var swung: bool = false
	var on: Vector2 = Vector2.ZERO
	var tall: float = 0.0
	## The blade takes more light, and some of it goes to the Reaper.
	var more: bool = false
	var heals: bool = false
	## When the fight was over.
	var over: float = INF


## The second cut as it has come down: on whom, and how tall it stands there.
class Fall:
	extends RefCounted
	var those: Reached
	var tall: float = 0.0


## The allies the light is passed to, and the box of each one's weapon on its sheet.
class Passed:
	extends RefCounted
	var ids := PackedInt32Array()
	var weapons: Array[Rect2] = []


const ID: StringName = &"last_straw"
const WASTE_NOTHING: StringName = &"waste_nothing"
const PICK: StringName = &"pick_of_the_crop"
## The line that finds somebody: how long before the cut it sets out, how long after it has closed,
## and how far over every head it passes.
const HAIR_FROM: float = 0.12
const HAIR_GONE: float = 0.14
const HAIR_OVER: float = 9.0
## The thin cut: from where to where about the middle of whoever it is on, away from the Reaper and
## down, how long it stands whole, and when it has closed.
const CUT_FROM := Vector2(11.0, -13.0)
const CUT_TO := Vector2(-11.0, 11.0)
const CUT_STANDS: float = 0.07
const CUT_GONE: float = 0.26
## Its light on the way back: when it leaves the cut, how long it takes to the blade at most, the
## share of that in which it is down on the floor, and how far behind its head it still glows, in
## shares too.
const LEAVES: float = 0.04
const RETURNS: float = 0.4
const DOWN_BY: float = 0.08
const TRAIL: float = 0.5
## Where before the Reaper's feet it leaves the floor, and what goes up from there: how many
## sparks, how long each takes, how long after the one before, and how far round its robe they go.
const COMES_UP: float = 7.0
const MOTES: int = 6
const MOTE_RISES: float = 0.13
const MOTE_AFTER: float = 0.03
const MOTE_BOWS: float = 9.0
## The blade once it is full: the pixels that the light over it stands off, and how long after the
## second cut it goes out; and how long the light takes to run out of it once the fight is over.
const FULL_OFF: float = 1.0
const GOES_OUT: float = 0.1
const RUNS_OUT: float = 0.2
## The light once round it, off its middle line, and the seconds that takes.
const ROUND_OFF: float = 3.0
const ROUND: float = 0.3
const ROUND_TAIL: int = 6
## The thread into the hood: its seconds, its length in shares of the way, how far up it bows, where
## in the hood it goes, and for how long the eyes flare.
const THREAD: float = 0.34
const THREAD_LONG: int = 9
const THREAD_STEP: float = 0.05
const THREAD_BOWS: float = 9.0
const IN_THE_HOOD := Vector2(16.0, 10.0)
const FLARES: float = 0.5
## How far off its shoulder the blade goes at the first swing, at the second, and at that one with
## more light in it.
const RADIUS: float = 25.0
const RADIUS_PALE: float = 28.0
const RADIUS_MORE: float = 33.0
## The second cut: how tall it stands, over an enemy that is taller, and under the roof; and for its
## height, how thick it is, from how far before its enemy it comes and how far it bows past it, of a
## half turn how much; how long before the blow it sets out, stands whole after it, and when it has
## closed.
const TALL: float = 33.0
const OVER_IT: float = 6.0
const UNDER_ROOF: float = 2.0
const THICK: float = 0.27
const FROM_BEFORE: float = 0.45
const BOWS_PAST: float = 0.8
const BOWS: float = 0.8
const FALLS_FROM: float = 0.09
const FALL_STANDS: float = 0.08
const FALL_GONE: float = 0.34
## The share of its height over which it comes to a point where it opens or closes.
const POINTED: float = 0.4
## Its wave along the floor: its seconds, and how far it runs for the cut's height.
const WAVE: float = 0.36
const WAVE_WIDE: float = 0.9
const FALL_SPARKS: int = 7
## The light that jumps to an ally: the seconds it takes, how high it jumps, how long its tail is;
## and how long it takes along the weapon, and the share of that which is lit at once.
const JUMPS: float = 0.22
const JUMPS_HIGH: float = 14.0
const JUMP_TAIL: int = 4
const RUNS_UP: float = 0.26
const RUN_LONG: float = 0.45

var _swung: ReaperSmear = ReaperSmear.of(RADIUS)
var _swung_pale: ReaperSmear = ReaperSmear.of(RADIUS_PALE)
var _swung_more: ReaperSmear = ReaperSmear.of(RADIUS_MORE)
## How high over the floor the line passes over the heads there are, or were last.
var _passes: float = 0.0


func started(event: SimEvent, _ability: AbilityDef) -> void:
	drawer.begin(&"lights", event, windup_of(event) + SLACK)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var going: ClassDrawer.Act = drawer.find(&"lights", event.source_id)
	if going != null:
		going.life = 0.0
	var straw := Straw.new()
	straw.second = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	straw.falls = straw.second.delay
	straw.more = is_stronger(ability)
	straw.heals = DrawerEffects.added_by(ability, WASTE_NOTHING) != null
	_find(straw, event.target_id, drawer.middle_of(event.target_id), 0.0)
	var act: ClassDrawer.Act = drawer.begin(&"straw", event, straw.falls + SMEAR_GONE)
	drawer.keep(act, straw)
	drawer.figures.take(act)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if effect.does == AbilityEffect.Does.STATUS:
		if effect.status == AbilityEffect.Status.MIGHTY:
			_pass_round(event)
		else:
			drawer.keep(drawer.begin(&"cold", event, effect.seconds), those_reached())
	elif augment == PICK:
		_take_another(event)
	else:
		_come_down(event)


## What has been cut closes, and what light is on its way gets there; no second cut comes.
func ending(act: ClassDrawer.Act) -> void:
	super(act)
	if act.look == &"straw":
		(drawer.shape_of(act) as Straw).over = act.age
	elif act.look == &"cold":
		act.life = minf(act.life, act.age + HELD_LEANS_IN)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"straw":
		var straw := drawer.shape_of(act) as Straw
		var sprite: CharacterSprite = drawer.figures.of(act)
		if sprite == null:
			return
		_keep(sprite)
		var until: float = straw.falls - act.age
		if not straw.swung and until < DRAWN_BACK:
			straw.swung = true
			swing(sprite, until)
	elif act.look == &"cold":
		lean_back((drawer.shape_of(act) as Reached).ids, act.age, act.life)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"lights":
			_draw_lights(act)
		&"straw":
			_draw_straw(act, drawer.shape_of(act) as Straw)
		&"fall":
			_draw_fall(act, drawer.shape_of(act) as Fall)
		&"passed":
			_draw_passed(act, drawer.shape_of(act) as Passed)
		&"cold":
			for id: int in (drawer.shape_of(act) as Reached).ids:
				if has_status(id, AbilityEffect.Status.STUNNED):
					draw_cold(id, act.age)


# --- The thin cuts --------------------------------------------------------------


## A thin cut of [param straw] is on fighter [param id], at [param at], [param when] seconds after
## the use. Its light is home before the scythe comes down again.
static func _find(straw: Straw, id: int, at: Vector2, when: float) -> void:
	var found := Found.new()
	found.id = id
	found.at = at
	found.when = when
	var left: float = straw.falls - SMEAR_FROM - when - LEAVES - MOTE_RISES
	found.returns = minf(RETURNS, left)
	straw.cuts.append(found)


## The one beside the first is cut too: by the same use, or by one that is not seen any more.
func _take_another(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"straw", event.source_id)
	if act == null:
		act = drawer.begin(&"straw", event, CUT_GONE)
		drawer.keep(act, Straw.new())
	var straw := drawer.shape_of(act) as Straw
	for i: int in drawer.reached_count():
		_find(straw, drawer.reached(i), drawer.reached_at(i, true), act.age)


## The blade as it winds up: the light runs along it to its tip, and just before the use the line
## that finds the weakest sets out from there.
func _draw_lights(act: ClassDrawer.Act) -> void:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite == null:
		return
	var windup: float = act.life - SLACK
	draw_blade(sprite, tone().hot, act.age / maxf(windup * 0.6, 0.01))
	draw_smear(sprite, _swung, act.age - windup)
	if drawer.standing(act.target):
		_draw_hair(sprite, drawer.middle_of(act.target), act, act.age - windup)


func _draw_straw(act: ClassDrawer.Act, straw: Straw) -> void:
	var sprite: CharacterSprite = _drawn_on(act)
	for found: Found in straw.cuts:
		if drawer.standing(found.id):
			found.at = drawer.middle_of(found.id)
		var since: float = act.age - found.when
		_draw_thin_cut(found.at, act.facing, since)
		if sprite != null:
			_draw_hair(sprite, found.at, act, since)
			if found.returns > 0.0:
				_draw_returning(sprite, found, act.facing, since - LEAVES)
	if sprite == null:
		return
	draw_smear(sprite, _swung, act.age, false, straw.over)
	if straw.heals:
		_draw_thread(sprite, act.age)
	if straw.falls > 0.0:
		_draw_full_blade(sprite, straw, act.age)
		var smear: ReaperSmear = _swung_more if straw.more else _swung_pale
		draw_smear(sprite, smear, act.age - straw.falls, true, straw.over - straw.falls)
		_draw_coming_down(act, straw)


## The line from the blade of [param sprite] to the thin cut on [param at], [param since] seconds
## after that one: over every head on the way, and as high still when that cut has felled the last.
func _draw_hair(sprite: CharacterSprite, at: Vector2, act: ClassDrawer.Act, since: float) -> void:
	if since <= -HAIR_FROM or since >= HAIR_GONE:
		return
	var from: Vector2 = on_blade(sprite, 1.0)
	var to: Vector2 = at + CUT_FROM * Vector2(act.facing, 1.0)
	var heads: Rect2 = box_of_enemies()
	if heads.size.x > 0.0:
		_passes = drawer.floor_row() - heads.position.y + HAIR_OVER
	var over: float = minf(minf(from.y, to.y), drawer.floor_row() - _passes)
	var bend: float = over - (from.y + to.y) * 0.5
	var part := Vector2(
		clampf(since / HAIR_GONE, 0.0, 1.0), clampf(1.0 + since / HAIR_FROM, 0.0, 1.0)
	)
	var worn: Color = Color.WHITE if since < 0.0 else tone().hot
	ReaperCut.draw_row(self, from, to, bend, part, worn)


## The thin cut itself through [param at], [param since] seconds after it: down toward the Reaper,
## one row of white.
func _draw_thin_cut(at: Vector2, facing: float, since: float) -> void:
	if since < 0.0 or since >= CUT_GONE:
		return
	var from: Vector2 = at + CUT_FROM * Vector2(facing, 1.0)
	var to: Vector2 = at + CUT_TO * Vector2(facing, 1.0)
	to.y = minf(to.y, drawer.floor_row() - 1.0)
	var closed: float = clampf((since - CUT_STANDS) / (CUT_GONE - CUT_STANDS), 0.0, 1.0)
	from = from.lerp(to, closed)
	drawer.line(from + Vector2.DOWN, to, tone().hot)
	drawer.line(from, to, Color.WHITE)


## The light of the thin cut [param found] on its way back into the blade of [param sprite],
## [param since] seconds after it left: down to the floor and along it, a bright head and the floor
## aglow behind it, and up into the blade in sparks.
func _draw_returning(sprite: CharacterSprite, found: Found, facing: float, since: float) -> void:
	var share: float = since / found.returns
	if share <= 0.0:
		return
	var row: float = drawer.floor_row() - 1.0
	var cut: Vector2 = found.at + CUT_TO * Vector2(facing, 1.0)
	var home := Vector2(sprite.position.x + COMES_UP * facing, row)
	var from: float = lerpf(cut.x, home.x, clampf(share - TRAIL, 0.0, 1.0))
	var to: float = lerpf(cut.x, home.x, clampf(inverse_lerp(DOWN_BY, 1.0, share), 0.0, 1.0))
	if share < DOWN_BY:
		drawer.line(cut, cut.lerp(Vector2(cut.x, row), share / DOWN_BY), tone().hot)
	elif share < 1.0 + TRAIL:
		for part: int in 3:
			var worn: Color = _inks[1 + part]
			drawer.line(Vector2(lerpf(from, to, part / 3.0), row), Vector2(to, row), worn)
		drawer.line(Vector2(lerpf(from, to, 0.6), row - 1), Vector2(to, row - 1), tone().colour)
		if share < 1.0:
			drawer.px_rect(Rect2i(roundi(to) - 1, roundi(row) - 2, 4, 3), Color.WHITE)
	var blade: Vector2 = on_blade(sprite, 0.6)
	for i: int in MOTES:
		var risen: float = (since - found.returns - i * MOTE_AFTER) / MOTE_RISES
		if risen > 0.0 and risen < 1.0:
			var at: Vector2 = home.lerp(blade, risen)
			at.x += facing * MOTE_BOWS * sin(PI * risen)
			drawer.px(at, Color.WHITE if i % 2 == 0 else tone().hot)


# --- Its figure -------------------------------------------------------------------


## The thread of light from the blade of [param sprite] into its hood, and its eyes, [param age]
## seconds after the use.
func _draw_thread(sprite: CharacterSprite, age: float) -> void:
	if age < FLARES:
		draw_eyes(sprite, 1.0, Color.WHITE, true)
	var share: float = age / THREAD
	if share >= 1.0 + THREAD_LONG * THREAD_STEP:
		return
	var from: Vector2 = on_blade(sprite, 0.8)
	var to: Vector2 = on_figure(sprite, HEAD, IN_THE_HOOD)
	var over := (from + to) * 0.5 - Vector2(0.0, THREAD_BOWS)
	for i: int in THREAD_LONG:
		var here: float = share - i * THREAD_STEP
		if here <= 0.0 or here >= 1.0:
			continue
		var at: Vector2 = from.lerp(over, here).lerp(over.lerp(to, here), here)
		drawer.px(at, Color.WHITE if i == 0 else tone().hot if i < 4 else tone().colour)


## The blade of [param sprite], [param age] seconds after the use: lit still as the light comes
## back, full of it from then on, and out soon after the second cut. As the fight is over it runs
## out of the blade, from the tip to the haft.
func _draw_full_blade(sprite: CharacterSprite, straw: Straw, age: float) -> void:
	var left: float = 1.0 - clampf((age - straw.over) / RUNS_OUT, 0.0, 1.0)
	var out: float = straw.falls + GOES_OUT
	if left <= 0.0 or (age >= out and straw.over >= out):
		return
	var home: float = LEAVES + RETURNS + MOTE_RISES * 0.5
	if age < home:
		draw_blade(sprite, tone().colour, left)
		return
	var full: float = minf((age - home) / GOES_OUT, left)
	_draw_beside_blade(sprite, FULL_OFF, tone().hot, full)
	if straw.more:
		_draw_beside_blade(sprite, FULL_OFF * 2.0, tone().colour, full)
	draw_blade(sprite, Color.WHITE, left)
	if not straw.more or age >= home + ROUND:
		return
	for i: int in ROUND_TAIL:
		var share: float = (age - home) / ROUND - i * 0.03
		if share > 0.0:
			var side: float = 1.0 if share < 0.5 else -1.0
			var along: float = share * 2.0 if share < 0.5 else 2.0 - share * 2.0
			var at: Vector2 = on_figure(sprite, SCYTHE, _beside_blade(along, side * ROUND_OFF))
			drawer.px(at, Color.WHITE if i < 2 else tone().hot if i < 4 else tone().colour)


## A line [param off] pixels outside the blade of [param sprite], along [param share] of it.
func _draw_beside_blade(sprite: CharacterSprite, off: float, worn: Color, share: float) -> void:
	var placed: Transform2D = _placed(sprite, SCYTHE)
	var last: Vector2 = (placed * _beside_blade(0.0, off)).floor()
	for i: int in range(1, BLADE.size()):
		var along: float = minf(float(i) / (BLADE.size() - 1), share)
		var to: Vector2 = (placed * _beside_blade(along, off)).floor()
		drawer.line(last, to, worn)
		last = to


## The place on the sheet that is [param off] pixels outside the blade, away from the haft, at
## [param share] of its length.
static func _beside_blade(share: float, off: float) -> Vector2:
	var along: Vector2 = _along_blade(share + 0.15) - _along_blade(share - 0.15)
	return _along_blade(share) - along.normalized().orthogonal() * off


# --- The second cut -----------------------------------------------------------------


## The second cut on its way down to whoever is the nearest now, until it lands. As the fight is
## over it comes no further, and closes.
func _draw_coming_down(act: ClassDrawer.Act, straw: Straw) -> void:
	var since: float = minf(act.age, straw.over) - straw.falls
	if since <= -FALLS_FROM or drawer.find(&"fall", act.source) != null:
		return
	if straw.over == INF:
		var id: int = would_find(act, straw.second)
		if id < 0:
			return
		straw.on = Vector2(drawer.middle_of(id).x, drawer.floor_row())
		straw.tall = _tall_on(id, straw.more)
	var closed: float = _closed_by(act.age - straw.over)
	var part := Vector2(closed * closed, minf(1.0 + since / FALLS_FROM, 1.0))
	if straw.tall > 0.0:
		_draw_pale_cut(straw.on, act.facing, straw.tall, part)


## The share of its time to close that the second cut has had, [param since] seconds after it began
## to.
static func _closed_by(since: float) -> float:
	return clampf(since / (FALL_GONE - FALL_STANDS), 0.0, 1.0)


## The second cut lands: sparks fly from the floor.
func _come_down(event: SimEvent) -> void:
	var fall := Fall.new()
	fall.those = those_reached()
	var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	fall.tall = _tall_on(fall.those.ids[0], held != null and is_stronger(held))
	drawer.keep(drawer.begin(&"fall", event, maxf(FALL_GONE, WAVE)), fall)
	for i: int in FALL_SPARKS:
		var flies := Vector2(drawer.rng().randf_range(-60.0, 60.0), 0.0)
		flies.y = -drawer.rng().randf_range(50.0, 110.0)
		var at := Vector2(fall.those.at[0].x + flies.x * 0.1, drawer.floor_row() - 2.0)
		drawer.spark(at, flies, spark_colours()[i % 4], 0.5, 220.0, 0.3)


func _draw_fall(act: ClassDrawer.Act, fall: Fall) -> void:
	var at := Vector2(struck_at(fall.those, 0).x, drawer.floor_row())
	var closed: float = _closed_by(act.age - FALL_STANDS)
	if closed < 1.0:
		_draw_pale_cut(at, act.facing, fall.tall, Vector2(closed * closed, 1.0))
	DrawerEffects.floor_wave(drawer, at.x, act.age, WAVE, fall.tall * WAVE_WIDE, tone())


## How tall the second cut stands on fighter [param id]: over its head if it is a big one, and so
## much taller again with [param more] light in it, as far as the roof lets it.
func _tall_on(id: int, more: bool) -> float:
	var sprite: CharacterSprite = drawer.world().character(id)
	var tall: float = TALL
	if sprite != null:
		tall = maxf(tall, SpriteBounds.body_rect(sprite).size.y + OVER_IT)
	tall += TALL if more else 0.0
	return minf(tall, drawer.floor_row() - _room().position.y - UNDER_ROOF)


## The second cut down to the floor at [param at], [param tall] rows of it, of which those are seen
## from [param part]'s share x of the way down to its y: it hangs over from the Reaper's side
## ([param facing] away from it) and bows past its enemy, thick in the middle, its edge white.
func _draw_pale_cut(at: Vector2, facing: float, tall: float, part: Vector2) -> void:
	var rows: int = roundi(tall)
	var wide: float = minf(tall, TALL * 1.5)
	var way: int = roundi(facing)
	var top: int = roundi(at.y) - rows
	for row: int in range(ceili(part.x * (rows - 1)), floori(part.y * (rows - 1)) + 1):
		var share: float = float(row) / (rows - 1)
		var out: float = wide * (BOWS_PAST * sin(share * PI * BOWS) - FROM_BEFORE)
		var edge: int = roundi(at.x + facing * out)
		var tip: float = share - part.x if part.x > 0.0 else POINTED
		tip = minf(tip, part.y - share if part.y < 1.0 else POINTED)
		var full: float = wide * THICK * pow(sin(PI * share), 0.7)
		var thick: int = maxi(roundi(full * clampf(tip / POINTED, 0.0, 1.0)), 1)
		var white: int = maxi(roundi(thick * 0.5), 1)
		_draw_run(edge, top + row, -way, white, Color.WHITE)
		_draw_run(edge - way * white, top + row, -way, maxi(thick - white, 0), tone().hot)
		if thick > 2:
			_draw_run(edge - way * thick, top + row, -way, 1, tone().colour)


## [param long] pixels of row [param y] from [param x] on, toward [param way].
func _draw_run(x: int, y: int, way: int, long: int, colour: Color) -> void:
	if long > 0:
		drawer.px_rect(Rect2i(x if way > 0 else x - long + 1, y, long, 1), colour)


# --- What it does to the others -------------------------------------------------------


## The light is passed to all that [param event] reached.
func _pass_round(event: SimEvent) -> void:
	var passed := Passed.new()
	for id: int in those_reached().ids:
		var ally: CharacterSprite = drawer.world().character(id)
		if ally != null and id != event.source_id:
			passed.ids.append(id)
			passed.weapons.append(box_of(ally, SCYTHE))
	drawer.keep(drawer.begin(&"passed", event, JUMPS + RUNS_UP), passed)


## The light jumps from the blade to the weapon of each ally, and runs along it. The Reaper's own
## has it.
func _draw_passed(act: ClassDrawer.Act, passed: Passed) -> void:
	var reaper: CharacterSprite = drawer.world().character(act.source)
	if reaper == null:
		return
	var from: Vector2 = on_blade(reaper, 0.7)
	for i: int in passed.ids.size():
		if not drawer.standing(passed.ids[i]):
			continue
		var ally: CharacterSprite = drawer.world().character(passed.ids[i])
		if act.age >= JUMPS:
			_draw_on_weapon(ally, passed.weapons[i], (act.age - JUMPS) / RUNS_UP)
			continue
		var to: Vector2 = _on_weapon(ally, passed.weapons[i], 0.0)
		for tail: int in JUMP_TAIL:
			var share: float = act.age / JUMPS - tail * 0.07
			if share > 0.0:
				var at: Vector2 = from.lerp(to, share)
				at.y -= 4.0 * JUMPS_HIGH * share * (1.0 - share)
				drawer.px(at, Color.WHITE if tail < 2 else tone().hot)


## The light [param share] of its way along the weapon of [param sprite], which is [param box] of
## its sheet, from its lower end to its upper one.
func _draw_on_weapon(sprite: CharacterSprite, box: Rect2, share: float) -> void:
	if share <= 0.0 or share >= 1.0:
		return
	var far: float = share * (1.0 + RUN_LONG)
	var from: Vector2 = _on_weapon(sprite, box, clampf(far - RUN_LONG, 0.0, 1.0))
	var to: Vector2 = _on_weapon(sprite, box, clampf(far, 0.0, 1.0))
	drawer.line(from + Vector2.RIGHT, to + Vector2.RIGHT, tone().hot)
	drawer.line(from, to, Color.WHITE)


## The place on the weapon of [param sprite], as it is held now, that is [param share] of the way up
## through the middle of its [param box].
func _on_weapon(sprite: CharacterSprite, box: Rect2, share: float) -> Vector2:
	var row: float = lerpf(box.end.y - 1.0, box.position.y, share)
	return on_figure(sprite, SCYTHE, Vector2(box.get_center().x, row))
