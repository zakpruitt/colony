class_name ShellbackRollout
extends ShellbackLook
## Rollout. While it winds up its figure goes into its shell. From the use on that rolls along the
## floor through every enemy as each of its blows lands, to the end of the fight and home, where it
## comes out ("roll", its way a [ShellbackRolling]). Behind it lies a wet line with glints running
## along it, which dries up ("trail"); that act has what the blows do to those they reach as well
## ([class Struck]): a stroke over each as it lands, and a hop as the shell goes through. A guardian
## is too heavy to be put on its back or flattened: it hops a little, and that is all.
##
## Slime Trail: the line stays as long as they are slowed, and strings of it hold on to their feet.
## Bowled Over: they fall over like pins, and lie until the stun ends. Rolling Faster: the coil is a
## blur, with lines of speed behind it and sparks off the floor. Off the Wall: it goes out once
## more, in bounces, each higher than the last, and flies home. Flattened: they are flat for a
## moment, and get up with a spiral printed on them.


## The wet line of one use, and those it rolled over. Times are the act's ages, places pixels.
class Trail:
	extends RefCounted
	## Its two ends, and when it dries up.
	var from: float = 0.0
	var to: float = 0.0
	var dries: float = 0.0
	## Whether it is slimy enough to hold on to feet.
	var thick: bool = false
	## The last blow: whom it reached, and when.
	var those: Reached
	var struck: float = -INF
	## Those of them the shell has yet to come to. Each is in [member each] too.
	var under := PackedInt32Array()
	var each: Dictionary[int, Struck] = {}


## What has been done to one it rolled over, each since or until when.
class Struck:
	extends RefCounted
	var hops: float = -INF
	## It falls over, and gets up again.
	var falls: float = INF
	var rises: float = INF
	## It is flattened; and from when until when it wears the spiral.
	var flat: float = INF
	var wears: float = INF
	var wears_until: float = -INF
	## Strings hold on to it until then, by the floor there.
	var held: float = -INF
	var by: float = 0.0


const ID: StringName = &"rollout"
const SLIME_TRAIL: StringName = &"slime_trail"
const BOWLED_OVER: StringName = &"bowled_over"
const OFF_THE_WALL: StringName = &"off_the_wall"
const FLATTENED: StringName = &"flattened"
## The shell as it rolls, a little smaller than one that lies; the seconds it takes to swell to it.
const ROLLS: float = 10.5
const SWELLS: float = 0.12
## How far past the furthest enemy the fight ends, and how far off that is at least, in tiles.
const PAST: float = 2.0
const NEAREST: float = 3.0
## The wet line: the seconds it stays after the last roll, and takes to dry; and how far one that
## strings hold on to gets before they snap and hold on anew.
const STAYS: float = 0.2
const DRIES: float = 0.8
const SNAPS: float = 10.0
## A hop: its seconds, and its height for a small one; and the seconds after its blow in which the
## shell is come.
const HOP: float = 0.26
const HOPS: float = 9.0
const LATE: float = 0.2
## Falling over: its seconds, how far it springs back as it lies and for how long, and the seconds
## it takes to get up.
const FALLS: float = 0.16
const SPRINGS: float = 0.16
const SPRING: float = 0.14
const GETS_UP: float = 0.28
## Flat: for how long, how flat, and the seconds it takes to spring up again; the size of the
## spiral on it, the seconds that is fresh for, and those from one light on it to the next.
const FLAT: float = 0.38
const HOW_FLAT := Vector2(1.45, 0.2)
const POPS_UP: float = 0.22
const PRINT: float = 7.5
const FRESH: float = 0.45
const LIGHTS: float = 1.3
## The drops it sheds a second as it rolls, and the sparks with Rolling Faster.
const DRIPS: float = 40.0
const SPARKS: float = 60.0
## The lines of speed: how many, how far behind the shell they begin, how long they are at full
## pace (in pixels a second) and how far apart.
const LINES: int = 4
const LINES_FROM: float = 13.0
const LINES_LONG: float = 17.0
const FULL_PACE: float = 260.0
const LINES_APART: float = 5.0
## Seconds of the arc where it strikes the end of the fight.
const FLASH: float = 0.18

## What a print is painted with.
var _stamp := ShellbackShell.new()


func started(event: SimEvent, ability: AbilityDef) -> void:
	wind_in(event, ability)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var blows := PackedFloat32Array()
	var own: AbilityEffect = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	for i: int in own.repeats:
		blows.append(own.delay + i * own.every)
	var again: AbilityEffect = DrawerEffects.added_by(ability, OFF_THE_WALL)
	if again != null:
		blows.append(again.delay)
	var rolling := ShellbackRolling.new()
	var act: ClassDrawer.Act = close(&"roll", event, rolling)
	rolling.shell.radius = ShellbackShell.ON_ARM
	var ends: Vector2 = _ends_of(act)
	rolling.plan(blows, rolling.shell.middle.x, (ends.x + ends.y) * 0.5, _end_of_fight(act, ends))
	rolling.blurred = own.multiplier > Content.ability(ID).effects[0].multiplier

	var trail: Trail = _line(ability, rolling.start, rolling.start)
	trail.dries = rolling.at_home() + STAYS
	drawer.keep(drawer.begin(&"trail", event, trail.dries + DRIES), trail)


## One whose use the game skipped finds no line, and leaves one that dries up at once.
func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"trail", event.source_id)
	if act == null:
		act = drawer.begin(&"trail", event, STROKE)
		var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
		drawer.keep(act, _line(held, act.from.x, _ends_of(act).y))
	var trail := drawer.shape_of(act) as Trail
	var until: float = act.age + effect.seconds
	if augment == ID or augment == OFF_THE_WALL:
		trail.those = those_reached()
		trail.struck = act.age
		trail.under = trail.those.ids.duplicate()
		act.life = maxf(act.life, act.age + STROKE)
	for i: int in drawer.reached_count():
		var id: int = drawer.reached(i)
		var heavy: bool = drawer.world().guardians.has(id)
		if not trail.each.has(id):
			trail.each[id] = Struck.new()
		var struck_one: Struck = trail.each[id]
		match augment:
			SLIME_TRAIL:
				struck_one.held = until
				struck_one.by = drawer.reached_at(i).x
				trail.dries = maxf(trail.dries, until)
			BOWLED_OVER when not heavy:
				struck_one.falls = act.age
				struck_one.rises = until
			FLATTENED:
				struck_one.wears = act.age + FLAT
				struck_one.wears_until = until
				if not heavy:
					struck_one.flat = act.age
					struck_one.rises = minf(struck_one.rises, act.age)
		act.life = maxf(act.life, maxf(until + POPS_UP, trail.dries + DRIES))


## A stun or a mark of its that was shaken off, or ended before its time.
func status_ended(event: SimEvent) -> void:
	for act: ClassDrawer.Act in drawer.acts():
		var trail: Trail = drawer.shape_of(act) as Trail
		if trail == null or act.source != event.source_id or not trail.each.has(event.target_id):
			continue
		var one: Struck = trail.each[event.target_id]
		match event.status:
			AbilityEffect.Status.STUNNED:
				one.rises = minf(one.rises, act.age)
			AbilityEffect.Status.MARKED:
				one.wears_until = minf(one.wears_until, act.age)
			AbilityEffect.Status.SLOWED:
				one.held = minf(one.held, act.age)


func ending(act: ClassDrawer.Act) -> void:
	if act.look != &"trail":
		act.end_tick = 0
		return
	var trail := drawer.shape_of(act) as Trail
	trail.dries = minf(trail.dries, act.age)
	trail.each.clear()
	trail.under.clear()
	act.life = act.age + DRIES


func tick(act: ClassDrawer.Act, delta: float) -> void:
	match act.look:
		GOING_IN:
			wind(act)
		&"roll":
			_roll(act, drawer.shape_of(act) as ShellbackRolling, delta)
		&"trail":
			_move_those(act, drawer.shape_of(act) as Trail)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		GOING_IN:
			draw_winding(act)
		&"roll":
			_draw_rolling(act, drawer.shape_of(act) as ShellbackRolling)
		&"trail":
			_draw_trail(act, drawer.shape_of(act) as Trail)


# --- The way it goes ----------------------------------------------------------------


## The line [param ability] leaves, slimy or not, from [param from] to [param to], dry from its
## first moment on.
static func _line(ability: AbilityDef, from: float, to: float) -> Trail:
	var trail := Trail.new()
	trail.from = minf(from, to)
	trail.to = maxf(from, to)
	trail.thick = DrawerEffects.added_by(ability, SLIME_TRAIL) != null
	return trail


## Where the nearest and the furthest enemy stand, as [param act]'s hero faces them.
func _ends_of(act: ClassDrawer.Act) -> Vector2:
	var near: float = INF
	var far: float = -INF
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for monster: Combatant in battle.monsters:
			if drawer.standing(monster.id):
				var ahead: float = drawer.world().character(monster.id).position.x * act.facing
				near = minf(near, ahead)
				far = maxf(far, ahead)
	if near == INF:
		return Vector2(act.at.x, act.at.x)
	return Vector2(near, far) * act.facing


## The place where the fight ends: some way past the furthest of the enemies at [param ends], as far
## as the floor they fight on goes.
func _end_of_fight(act: ClassDrawer.Act, ends: Vector2) -> float:
	var furthest: float = ends.y * act.facing
	var past: float = maxf(furthest, act.from.x * act.facing + NEAREST * World.TILE)
	past += PAST * World.TILE
	var room: LabyrinthChamber = drawer.world().simulation.expedition.chamber()
	if room != null:
		var columns: Vector2i = room.floor_columns()
		var wall: float = columns.y + 1.0 if act.facing > 0.0 else -float(columns.x)
		past = maxf(minf(past, wall * World.TILE - ROLLS), furthest + ROLLS)
	return past * act.facing


# --- The shell --------------------------------------------------------------------


## Rolls the shell on, its hero in it, and lets that out as it is home. If the figure is no longer
## its own the shell is gone, where it is.
func _roll(act: ClassDrawer.Act, rolling: ShellbackRolling, delta: float) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	var shell: ShellbackShell = rolling.shell
	if sprite == null:
		act.life = 0.0
		if rolling.came_out == INF:
			throw_drops(shell.middle, 6, 40.0, 30.0)
		return
	if act.age >= rolling.at_home():
		if rolling.came_out == INF:
			_lands(shell.middle.x, 4)
		let_out(sprite, act, rolling)
		return
	ShellbackFigure.keep_in(sprite)
	rolling.home = ShellbackFigure.feet_of(sprite).x
	var place: Vector2 = rolling.place(act.age)
	var left: float = clampf((rolling.at_home() - act.age) / SHRINKS, 0.0, 1.0)
	shell.radius = lerpf(ShellbackShell.ON_ARM, ROLLS, back_out(act.age / SWELLS) * left)
	shell.kept = drawer.kept_by(act.source)
	shell.blurred = rolling.blurred
	shell.roll_to(place.x, drawer.floor_row() - roundf(place.y))
	_shed(shell, rolling, act.age, delta)

	var trail_act: ClassDrawer.Act = drawer.find(&"trail", act.source)
	if trail_act != null:
		var trail := drawer.shape_of(trail_act) as Trail
		trail.from = minf(trail.from, shell.middle.x)
		trail.to = maxf(trail.to, shell.middle.x)


## What flies off it as it rolls: drops, sparks off the floor with Rolling Faster, and a burst where
## it strikes the end of the fight and where it comes down.
func _shed(shell: ShellbackShell, rolling: ShellbackRolling, age: float, delta: float) -> void:
	var way: float = signf(rolling.place(age).x - rolling.place(age - 0.02).x)
	var floor_at := Vector2(shell.middle.x, drawer.floor_row() - 2.0)
	var random: RandomNumberGenerator = drawer.rng()
	if random.randf() < DRIPS * delta:
		var up := Vector2(random.randf_range(-30.0, 30.0), -random.randf_range(20.0, 60.0))
		drawer.spark(floor_at, up, tone().colour, DROP_LIFE, DROP_FALLS, DROP_BOUNCES)
	if rolling.blurred and random.randf() < SPARKS * delta:
		var off := Vector2(-way * random.randf_range(60.0, 130.0), -random.randf_range(10.0, 50.0))
		drawer.spark(floor_at, off, spark_colours()[random.randi() % 2], 0.25, 120.0, 0.3)
	if _passed(rolling.at_end(), age, delta):
		throw_drops(shell.middle, 8, 60.0, 20.0)
	for down: float in rolling.thuds:
		if _passed(down, age, delta):
			_lands(shell.middle.x, 6)


## Drops fly up on both sides of where it comes down on the floor.
func _lands(x: float, count: int) -> void:
	for i: int in count:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		drawer.spark(
			Vector2(x + side * 6.0, drawer.floor_row() - 2.0),
			Vector2(side * (30.0 + 12.0 * i), -50.0 - 8.0 * i),
			spark_colours()[i % 4],
			DROP_LIFE,
			DROP_FALLS,
			DROP_BOUNCES
		)


## Whether [param age], which was [param delta] less in the last frame, has just come to
## [param when].
static func _passed(when: float, age: float, delta: float) -> bool:
	return age >= when and age - delta < when


func _draw_rolling(act: ClassDrawer.Act, rolling: ShellbackRolling) -> void:
	if drawer.figures.of(act) == null or rolling.came_out < INF:
		return
	var shell: ShellbackShell = rolling.shell
	if rolling.blurred:
		_draw_speed(shell, rolling, act.age)
	shell.paint(drawer, tone(), tone().dim)
	if rolling.blows.size() > 2:
		var way: float = signf(rolling.end - rolling.start)
		var wall := Vector2(rolling.end, drawer.floor_row() - 1.0 - ROLLS)
		draw_impact(wall, ROLLS, way, (act.age - rolling.at_end()) / FLASH)
		draw_impact(wall, ROLLS, way, (act.age - rolling.at_wall()) / FLASH)


## The lines behind a fast shell, the longer the faster it is.
func _draw_speed(shell: ShellbackShell, rolling: ShellbackRolling, age: float) -> void:
	var gone: float = shell.middle.x - rolling.place(age - 0.05).x
	var pace: float = clampf(absf(gone) / 0.05 / FULL_PACE, 0.0, 1.0)
	var long: int = roundi(LINES_LONG * pace)
	for i: int in LINES:
		var row: int = roundi(shell.middle.y + ROLLS - 3.0 - i * LINES_APART)
		var from: float = shell.middle.x - signf(gone) * (LINES_FROM - i % 2 * 2.0)
		var to: float = from - signf(gone) * (long - i % 2 * 4.0)
		if long > 4:
			drawer.line(Vector2(from, row), Vector2(to, row), tone().hot if i == 1 else tone().dim)


# --- Those it rolls over -------------------------------------------------------------


## Draws each of them where it has been knocked to: up as the shell goes through it, over, or flat.
func _move_those(act: ClassDrawer.Act, trail: Trail) -> void:
	_throw_up(act, trail)
	for id: int in trail.each:
		var sprite: CharacterSprite = drawer.world().character(id)
		if sprite == null or sprite.is_dead():
			continue
		var one: Struck = trail.each[id]
		var over: float = _over(one, act.age)
		var flat: float = _flat(one, act.age)
		var up: float = there_and_back((act.age - one.hops) / HOP) if flat == 0.0 else 0.0
		var down: float = drawer.hover_of(id) * maxf(over, flat)
		if up > 0.0 or over != 0.0 or flat != 0.0:
			var by := Vector2(0.0, down - HOPS * lightness(sprite) * up * (1.0 - 0.5 * over))
			sprite.loans.move_figure(by, over * PI * 0.5)
		if flat != 0.0:
			sprite.loans.squeeze(Vector2.ONE.lerp(HOW_FLAT, flat))


## Those of the last blow the shell has come to by now, or should have, are thrown up.
func _throw_up(act: ClassDrawer.Act, trail: Trail) -> void:
	if trail.under.is_empty():
		return
	var roll: ClassDrawer.Act = drawer.find(&"roll", act.source)
	var rolling: ShellbackRolling = null
	if roll != null and drawer.figures.of(roll) != null:
		rolling = drawer.shape_of(roll) as ShellbackRolling
	for i: int in range(trail.under.size() - 1, -1, -1):
		var id: int = trail.under[i]
		var come: bool = rolling == null or act.age - trail.struck > LATE
		if not come and drawer.standing(id):
			var x: float = drawer.world().character(id).position.x
			var before: float = rolling.place(roll.age - LATE).x
			come = (x - before) * (x - rolling.shell.middle.x) <= 0.0
		if come:
			trail.each[id].hops = act.age
			trail.under.remove_at(i)


## How far over [param one] is at [param age], from 0 as it stands to 1 on its back.
static func _over(one: Struck, age: float) -> float:
	var since: float = age - one.falls
	if since < 0.0 or age >= one.rises + GETS_UP:
		return 0.0
	if age >= one.rises:
		return 0.0 if one.flat <= age else 1.0 - back_out((age - one.rises) / GETS_UP)
	if since < FALLS:
		return pow(since / FALLS, 2.0)
	return (
		1.0
		- (
			SPRING
			* maxf(
				there_and_back((since - FALLS) / SPRINGS), there_and_back((age - one.hops) / HOP)
			)
		)
	)


## How flat [param one] is at [param age], from 0 for not at all to 1.
static func _flat(one: Struck, age: float) -> float:
	var since: float = age - one.flat
	if since < 0.0 or since >= FLAT + POPS_UP:
		return 0.0
	return 1.0 - back_out((since - FLAT) / POPS_UP) if since > FLAT else 1.0


# --- The line it leaves ----------------------------------------------------------------


func _draw_trail(act: ClassDrawer.Act, trail: Trail) -> void:
	var dry: float = clampf((act.age - trail.dries) / DRIES, 0.0, 1.0)
	var rows: int = 1 if trail.thick else 0
	ShellbackSlime.film(drawer, tone(), trail.from, trail.to, act.age, dry, rows)
	if trail.those != null:
		draw_strokes(trail.those, act.from.x, act.age - trail.struck)
		if drawer.find(&"roll", act.source) == null:
			var middle: float = (trail.from + trail.to) * 0.5
			draw_wave(middle, act.age - trail.struck, 0.3, (trail.to - trail.from) * 0.5, 4.0)
	for id: int in trail.each:
		var one: Struck = trail.each[id]
		if not drawer.standing(id):
			continue
		if act.age < one.held and _over(one, act.age) == 0.0:
			_draw_strings(id, one, act.age)
		if act.age < one.falls + STROKE and act.age >= one.falls:
			_draw_fall(id, (act.age - one.falls) / STROKE)
		if act.age < one.wears_until and act.age > one.wears:
			_draw_print(id, act.age - one.wears)


## The strings that hold on to it, where they did or, once it has got away so far that they snap,
## where it is.
func _draw_strings(id: int, one: Struck, age: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var feet: Vector2 = sprite.position
	if absf(feet.x - one.by) > SNAPS:
		one.by = feet.x
	feet.y -= drawer.hover_of(id) * (1.0 - _flat(one, age))
	var half: float = SpriteBounds.body_rect(sprite).size.x * 0.5 - 1.0
	ShellbackSlime.strings(drawer, tone(), feet, half, one.by, age)


## The way the head of one that falls over goes: an arc of dashes from over it to the floor behind.
func _draw_fall(id: int, share: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var tall: float = SpriteBounds.body_rect(sprite).size.y
	var back: float = -sprite.seat.facing
	var last: float = minf(share * 2.0, 1.0)
	var first: float = maxf(share * 2.0 - 1.0, 0.0)
	for i: int in 9:
		var at: float = i / 8.0
		if at < first or at > last:
			continue
		var way: Vector2 = Vector2.UP.rotated(back * at * PI * 0.45) * (tall + 2.0)
		drawer.px(
			Vector2(sprite.position.x, drawer.floor_row() - 1.0) + way,
			Color.WHITE if share < 0.4 else tone().hot
		)


## The spiral it has had on it for [param since] seconds.
func _draw_print(id: int, since: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	_stamp.radius = PRINT
	_stamp.facing = sprite.seat.facing
	_stamp.middle = SpriteBounds.body_rect(sprite).get_center() + sprite.seat.rig_shift()
	_stamp.paint_print(drawer, tone(), since < FRESH, fposmod(since, LIGHTS) / LIGHTS)
