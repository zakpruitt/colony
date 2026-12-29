class_name CharmerBigSofty
extends CharmerLook
## Big Softy. The snake leaves the hood and grows: its head goes round the party and its body lies
## down behind it, in two loops ([CharmerCoil]), half of each behind the figures and half before
## them ("coil"). Its head stays over the last, toward the enemies, and flicks its tongue. A blow
## that a shield takes meets its scales, which ripple. As the shields end, or its hero needs the
## snake for something else, it draws together into a scarf.
## That much of it gives no light ([method unlit]): what shines is a blow running off over its back,
## its eye, and the frost.
##
## Another Loop: a third loop, and the head looks over the top of it. Cold Blood: the scales go
## pale, and cold air runs off them along the floor, round the feet of whoever it slows ("cold").
## Tight Squeeze: a loop of it closes round each that came too close ("squeezed"). Head on Your
## Lap: the head lies on the loops beside the ally that mends. Tail End: the tail sweeps along the
## floor under their feet and lays them on their backs ("swept").


## What one use has going on. Times are of its act, in game seconds.
class Softy:
	extends RefCounted
	var coil := CharmerCoil.new()
	## When it was used, below 0 while it winds up, and the tick of that.
	var used: float = -1.0
	var from: int = 0
	## Until when the shields may hold, until when something of it goes on whatever they do, and until
	## when its scales are pale.
	var shields: float = 0.0
	var works: float = 0.0
	var pale: float = 0.0
	## The effects of the loops round each enemy and of the tail, null without them, and how many
	## times those loops have closed.
	var squeeze: AbilityEffect
	var squeezed: int = 0
	var tail: AbilityEffect
	var swept: bool = false
	## How far out that is on its way under their feet, from 0 to 1, and to how far off.
	var out: float = 0.0
	var far: float = 0.0
	## On which side of the ally that mends its head lies, 1 for the right.
	var side: float = 1.0
	## Whether it draws together.
	var goes: bool = false


## Those a landing reached, what a loop round each lies about ([method _held]), and until when what
## it did to them lasts, in seconds of its act; and how far off the last stands that the cold is on.
class Struck:
	extends RefCounted
	var ids := PackedInt32Array()
	var held: Array[Rect2] = []
	var lasts: float = INF
	var far: float = 0.0


const ID: StringName = &"big_softy"
const ANOTHER_LOOP: StringName = &"another_loop"
const COLD_BLOOD: StringName = &"cold_blood"
const TIGHT_SQUEEZE: StringName = &"tight_squeeze"
const HEAD_ON_YOUR_LAP: StringName = &"head_on_your_lap"
const TAIL_END: StringName = &"tail_end"
## In how many seconds it draws together as its shields end, and as its hero needs it.
const SHRINKS: float = 0.45
const HURRIES: float = 0.18
## Bits that fly off its scales at a blow: how many, how fast and how long for.
const BITS: int = 3
const FAST: float = 60.0
const BIT_LIFE: float = 0.3
## The light that runs off over its back from there: how long it is, and how fast.
const SHINE: int = 12
const SHINES: float = 300.0
## How far from the ally that mends the middle of its head lies at the most: beside that one's
## body. It lies halfway to a neighbour that is nearer.
const BESIDE: float = 14.0
## The glints on its pale scales: how many at a time, and how many times a second they change.
const GLINTS: int = 7
const GLINTS_GO: float = 5.0
## A loop round an enemy: how thick it is each way and how deep, how far past the body it lies, how
## much wider it is open, the seconds it closes in, and those it is seen for after that.
const LOOP: float = 1.3
const LOOP_DEEP: float = 2.6
const LOOP_PAST: float = 2.0
const LOOP_OPEN: float = 0.8
const CLOSES: float = 0.3
const OPENS: float = 0.3
## How far one is squeezed as it closes, and how far a guardian, who cannot be, shudders.
const PRESSED := Vector2(0.72, 1.14)
const SHUDDERS: float = 1.0
## The tail along the floor: how thick it is each way at the loops and at its tip, how far it goes
## past the last it sweeps, and in how many seconds out and back.
const TAIL := Vector2(2.6, 0.4)
const TAIL_PAST: float = 8.0
const SWEEPS: float = 0.2
const TAIL_BACK: float = 0.3
## Seconds one falls over in and gets up in, and how high it is thrown for it.
const FALLS: float = 0.14
const RISES: float = 0.16
const THROWN: float = 7.0
## Cold air: how many wisps go by at a time, how far they go, how fast, how long each is, and how
## high over the floor the highest is.
const WISPS: int = 9
const COLD_FAR: float = 48.0
const DRIFTS: float = 20.0
const WISP: int = 4
const WISP_UP: float = 5.0

var _ring := CharmerSnake.new()
var _top := CharmerInk.new()
var _tail_line: PackedVector2Array = []
var _tail_radii: PackedFloat32Array = []


func _init(by: CharmerDrawer) -> void:
	super(by)
	_tail_line.resize(CharmerCoil.STRETCHES + 1)
	_tail_radii.resize(CharmerCoil.STRETCHES + 1)


func dress() -> void:
	super()
	_ring.dress(tone(), drawer.dark)


func started(event: SimEvent, ability: AbilityDef) -> void:
	_lies_down(event, ability, ability.windup + SLACK)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.find(&"coil", event.source_id)
	if act == null or (drawer.shape_of(act) as Softy).used >= 0.0:
		act = _lies_down(event, ability, INF)
	var softy := drawer.shape_of(act) as Softy
	act.life = INF
	softy.used = act.age
	softy.from = event.tick
	softy.squeeze = DrawerEffects.added_by(ability, TIGHT_SQUEEZE)
	softy.tail = DrawerEffects.added_by(ability, TAIL_END)
	for effect: AbilityEffect in ability.effects:
		if effect.status == AbilityEffect.Status.SHIELDED:
			softy.shields = maxf(softy.shields, act.age + effect.seconds)
		elif effect.comes_later():
			var lands: int = DrawerEffects.last_landing(effect, event.tick)
			softy.works = maxf(softy.works, act.age + when(lands, event.tick) + OPENS)
		elif effect.status == AbilityEffect.Status.MENDING:
			softy.works = maxf(softy.works, act.age + effect.seconds)
	var cold: AbilityEffect = DrawerEffects.added_by(ability, COLD_BLOOD)
	if cold != null:
		softy.pale = act.age + cold.seconds


## The snake leaves the hood and lies down round the party.
func _lies_down(event: SimEvent, ability: AbilityDef, life: float) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"coil", event, life)
	drawer.figures.take(act)
	var softy := Softy.new()
	softy.coil.way = act.facing
	if DrawerEffects.added_by(ability, ANOTHER_LOOP) != null:
		softy.coil.turns += 1.0
	drawer.keep(act, softy)
	_place(act, softy, 0.0)
	return act


## Big as it is, it draws together when its wind-up is cut short too.
func dropped(act: ClassDrawer.Act) -> bool:
	_draw_together(act, drawer.shape_of(act) as Softy, HURRIES)
	return true


## Somebody is slowed by the cold, or mends with its head on the lap.
func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.MENDING:
		var act: ClassDrawer.Act = drawer.find(&"coil", event.source_id)
		if act != null:
			act.target = event.target_id
			var softy := drawer.shape_of(act) as Softy
			var right: bool = _room_beside(act.target, 1.0) >= _room_beside(act.target, -1.0)
			softy.side = 1.0 if right else -1.0
	elif event.status == AbilityEffect.Status.SLOWED:
		var act: ClassDrawer.Act = drawer.find(&"cold", event.source_id)
		if act == null or act.age > 0.0:
			act = drawer.begin(&"cold", event, when(event.amount, 0))
			drawer.keep(act, Struck.new())
		(drawer.shape_of(act) as Struck).ids.append(event.target_id)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"coil", event.source_id)
	var softy: Softy = drawer.shape_of(act) as Softy if act != null else null
	var those := Struck.new()
	for id: int in those_reached().ids:
		if not drawer.faces.is_inside(id):  # whoever is has nothing round it, and lies nowhere
			those.ids.append(id)
	if augment == TIGHT_SQUEEZE:
		for id: int in those.ids:
			those.held.append(_held(id))
		drawer.keep(drawer.begin(&"squeezed", event, OPENS), those)
		if softy != null:
			var since: float = when(event.tick, softy.from) - effect.delay
			softy.squeezed = roundi(since / effect.every) + 1
	elif augment == TAIL_END:
		those.lasts = effect.seconds
		drawer.keep(drawer.begin(&"swept", event, effect.seconds + RISES), those)
		if softy != null:
			softy.swept = true


## A shield of one of the party has taken a blow: it met the scales.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.MISSED or not event.flag:
		return
	for act: ClassDrawer.Act in drawer._acts:
		if act.look != &"coil":
			continue
		var softy := drawer.shape_of(act) as Softy
		if softy.used < 0.0 or softy.goes:
			continue
		softy.coil.strike(drawer.middle_of(event.source_id).x)
		var at: Vector2 = softy.coil.struck_place()
		var dice: RandomNumberGenerator = drawer.rng()
		for i: int in BITS:
			var out := Vector2(
				softy.coil.way * dice.randf_range(0.3, 1.0), -dice.randf_range(0.2, 1.0)
			)
			drawer.spark(at, out * FAST, tone().hot, BIT_LIFE, 2.0 * FAST)


func ending(act: ClassDrawer.Act) -> void:
	match act.look:
		&"coil":
			_draw_together(act, drawer.shape_of(act) as Softy, HURRIES)
		&"cold":
			act.end_tick = -1
			act.life = act.age + HURRIES
			(drawer.shape_of(act) as Struck).lasts = act.life
		&"swept":
			DrawerMath.play_out(act, TAIL_BACK)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	match act.look:
		&"coil":
			_tend(act, drawer.shape_of(act) as Softy, delta)
		&"squeezed":
			_press(act, drawer.shape_of(act) as Struck)
		&"swept":
			_lay_over(act, drawer.shape_of(act) as Struck)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"coil":
			_draw_coil(act, drawer.shape_of(act) as Softy)
		&"cold":
			_draw_cold(act, drawer.shape_of(act) as Struck)
		&"squeezed":
			for held: Rect2 in (drawer.shape_of(act) as Struck).held:
				_lay_loop(held, 0.0, _opened(act.age))
				_ring.over.draw_on(drawer)
		&"swept":
			_draw_tail(act.from.x, act.facing, 1.0 - act.age / TAIL_BACK, _furthest(act))


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	match act.look:
		&"coil":
			_draw_closing(act, drawer.shape_of(act) as Softy, canvas)
		&"squeezed":
			for held: Rect2 in (drawer.shape_of(act) as Struck).held:
				_lay_loop(held, 0.0, _opened(act.age))
				_ring.behind.draw_on(canvas)


func unlit(act: ClassDrawer.Act, behind: bool) -> CharmerInk:
	if act.look != &"coil":
		return null
	return snake.behind if behind else snake.over


# --- The loops round the party ----------------------------------------------------


## Moves the snake on, and has it draw together once nothing keeps it.
func _tend(act: ClassDrawer.Act, softy: Softy, delta: float) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null and sprite.companion != null:
		sprite.companion.take()
	elif sprite == null and not softy.goes:
		_draw_together(act, softy, HURRIES)
	if softy.used >= 0.0 and not softy.goes and act.age >= softy.works:
		if act.age >= softy.shields or not _is_anybody_shielded():
			_draw_together(act, softy, SHRINKS)
	_place(act, softy, delta)
	softy.coil.lap = NAN
	if act.target != act.source and has_status(act.target, AbilityEffect.Status.MENDING):
		var room: float = _room_beside(act.target, softy.side)
		var x: float = drawer.world().character(act.target).position.x
		softy.coil.lap = x + softy.side * minf(room / 2.0, BESIDE)
		softy.coil.looks = -softy.side
	softy.coil.advance(delta)


## How far it is from hero [param id] to the next to the right of it, or to the left for a
## [param side] of -1; INF for the last on that side.
func _room_beside(id: int, side: float) -> float:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var room: float = INF
	if battle == null or not drawer.standing(id):
		return room
	var x: float = drawer.world().character(id).position.x
	for hero: Combatant in battle.heroes:
		if hero.id != id and drawer.standing(hero.id):
			var off: float = (drawer.world().character(hero.id).position.x - x) * side
			room = minf(room, off) if off > 0.0 else room
	return room


func _draw_together(act: ClassDrawer.Act, softy: Softy, seconds: float) -> void:
	if softy.goes:
		return
	softy.goes = true
	softy.coil.draw_together(seconds)
	act.end_tick = -1
	act.life = act.age + seconds


## Whether one of the heroes has a shield.
func _is_anybody_shielded() -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for hero: Combatant in battle.heroes:
			if hero.is_alive() and hero.has_status(AbilityEffect.Status.SHIELDED):
				return true
	return false


## Has it lie where the party stands.
func _place(act: ClassDrawer.Act, softy: Softy, delta: float) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var least: float = INF
	var most: float = -INF
	if battle != null:
		for hero: Combatant in battle.heroes:
			if drawer.standing(hero.id):
				var x: float = drawer.world().character(hero.id).position.x
				least = minf(least, x)
				most = maxf(most, x)
	if least > most:
		least = act.from.x
		most = act.from.x
	var sprite: CharacterSprite = drawer.world().character(act.source)
	var feet: Vector2 = sprite.position if sprite != null else act.from
	var scarf: Vector2 = feet - Vector2(0.0, CharmerCoil.SCARF)
	softy.coil.place(least, most, drawer.floor_row() - 1.0, scarf, delta)


func _draw_coil(act: ClassDrawer.Act, softy: Softy) -> void:
	snake.pale = act.age < softy.pale
	softy.coil.lay(snake)
	_draw_shine(act, softy)
	_top.clear()
	softy.coil.lay_head(snake, _top)
	if not softy.coil.is_head_behind():
		_top.draw_on(drawer)
	if softy.goes:
		var left: float = (act.life - act.age) / HURRIES
		_draw_tail(softy.coil.struck_place().x, act.facing, softy.out * left, softy.far)
		return
	if softy.used < 0.0:
		return
	var gone: float = _closing(act, softy)
	if gone >= 0.0:
		for enemy: Combatant in enemies():
			if would_reach(softy.squeeze, act.source, act.source, enemy.id):
				_lay_loop(_held(enemy.id), 1.0 - gone)
				_ring.over.draw_on(drawer)
	softy.out = 0.0
	if softy.tail != null and not softy.swept:
		var left: float = softy.used + softy.tail.delay - act.age
		if left < SWEEPS:
			softy.out = minf(1.0, minf(1.0 - left / SWEEPS, 1.0 + (left + SLACK) / TAIL_BACK))
			softy.far = _furthest_of(act, softy)
			_draw_tail(softy.coil.struck_place().x, act.facing, softy.out, softy.far)


## The light that runs off over its back from a blow, and the glints on its pale scales.
func _draw_shine(act: ClassDrawer.Act, softy: Softy) -> void:
	var coil: CharmerCoil = softy.coil
	if softy.used < 0.0 or softy.goes or not coil.is_laid():
		return
	ink.clear()
	var from: float = coil.middle + coil.way * coil.half
	for i: int in SHINE:
		var gone: float = coil.since_struck() * SHINES - i
		if gone >= 0.0 and gone < 2.0 * coil.half:
			var at: Vector2 = coil.back_at(from - coil.way * gone).round()
			ink.put(at, Color.WHITE if i < 4 else tone().hot)
	if act.age < softy.pale:
		for i: int in GLINTS:
			var turn: int = int(act.age * GLINTS_GO + chance(act.salt, i))
			var x: float = (2.0 * chance(turn * GLINTS + i, 1) - 1.0) * coil.half * 0.95
			var back: float = coil.back_at(coil.middle + x).y + 1.0
			var y: float = lerpf(back, coil.floor_at, chance(turn * GLINTS + i, 2))
			ink.put(Vector2(coil.middle + x, y).round(), Color.WHITE)
	ink.draw_on(drawer)


# --- A loop round an enemy --------------------------------------------------------


## How far the next loops round the enemies have closed, from 0 to 1, or -1 when none do. Closed,
## they stay until their landing is shown, or has reached nobody.
func _closing(act: ClassDrawer.Act, softy: Softy) -> float:
	if softy.squeeze == null:
		return -1.0
	var since: float = act.age - softy.used - softy.squeeze.delay
	var next: int = maxi(softy.squeezed, ceili((since - SLACK) / softy.squeeze.every))
	if next >= softy.squeeze.repeats:
		return -1.0
	var gone: float = (since - next * softy.squeeze.every + CLOSES) / CLOSES
	return minf(gone, 1.0) if gone >= 0.0 else -1.0


## What of the snake's head and of the loops that close is behind the figures.
func _draw_closing(act: ClassDrawer.Act, softy: Softy, canvas: DrawerCanvas) -> void:
	if softy.coil.is_head_behind():
		_top.draw_on(canvas)
	if softy.used < 0.0 or softy.goes:
		return
	var gone: float = _closing(act, softy)
	if gone < 0.0:
		return
	for enemy: Combatant in enemies():
		if would_reach(softy.squeeze, act.source, act.source, enemy.id):
			_lay_loop(_held(enemy.id), 1.0 - gone)
			_ring.behind.draw_on(canvas)


## What a loop round fighter [param id] lies about: as wide as its body, its middle where a blow
## strikes it, its lower edge the row it stands on. Empty when there is nobody to lie about.
func _held(id: int) -> Rect2:
	if drawer.faces.is_inside(id) or drawer.world().character(id) == null:
		return Rect2()
	var body: Rect2 = drawer.faces.body_of(id)
	var foot: float = foot_row(id)
	var up: float = foot - seen_middle(id).y
	return Rect2(body.position.x, foot - 2.0 * up, body.size.x, 2.0 * up)


## How far a loop is off again [param since] seconds after it closed, from 0 to 1.
static func _opened(since: float) -> float:
	return clampf(since / OPENS * 2.0 - 1.0, 0.0, 1.0)


## Lays the loop about [param held] ([method _held]), [param open] of the way open, from 0 to 1: it
## comes up round the body from the floor as it closes. [param off] of it, from its beginning, has
## slipped off again, going down to the floor.
func _lay_loop(held: Rect2, open: float, off: float = 0.0) -> void:
	_ring.clear()
	if not held.has_area():
		return
	var foot: float = held.end.y
	var loose: float = maxf(open, off)
	var wide: float = (held.size.x / 2.0 + LOOP_PAST) * (1.0 + LOOP_OPEN * loose)
	var middle := Vector2(held.get_center().x, lerpf(held.get_center().y, foot - 1.0, loose))
	_ring.floor_at = foot
	_ring.thick = Vector2.ONE * LOOP
	var gone: float = 0.0
	for half: int in 2:
		var from: float = clampf(2.0 * off - half, 0.0, 1.0)
		if from == 1.0:
			continue
		for i: int in _tail_line.size():
			var turn: float = (
				PI * (1.0 + half + lerpf(from, 1.0, float(i) / (_tail_line.size() - 1)))
			)
			_tail_line[i] = middle + Vector2(cos(turn) * wide, sin(turn) * LOOP_DEEP)
			_tail_radii[i] = LOOP
		var into: CharmerInk = _ring.behind if half == 0 else _ring.over
		gone = _ring.lay_part(_tail_line, _tail_radii, _tail_line.size(), gone, into)


## Whoever a loop closed round is pressed thin; a guardian shudders. The loop goes with it, and
## falls open where one stood that has fallen.
func _press(act: ClassDrawer.Act, those: Struck) -> void:
	var pressed: Vector2 = Vector2.ONE.lerp(PRESSED, 1.0 - _opened(act.age))
	for i: int in those.ids.size():
		var id: int = those.ids[i]
		if not drawer.standing(id):
			continue
		those.held[i] = _held(id)
		var loans: SpriteLoans = drawer.world().character(id).loans
		if drawer.world().guardians.has(id):
			loans.move_figure(Vector2(SHUDDERS if int(act.age * 30.0) % 2 == 0 else 0.0, 0.0))
		else:
			loans.squeeze(pressed)


# --- Its tail ---------------------------------------------------------------------


## How far, in pixels, the furthest of those the tail swept stands from its hero.
func _furthest(act: ClassDrawer.Act) -> float:
	var far: float = 0.0
	for id: int in (drawer.shape_of(act) as Struck).ids:
		if drawer.world().character(id) != null:
			far = maxf(far, (drawer.world().character(id).position.x - act.from.x) * act.facing)
	return far


## And of those it is about to sweep, from the end of the loops.
func _furthest_of(act: ClassDrawer.Act, softy: Softy) -> float:
	var x: float = softy.coil.struck_place().x
	var last: int = furthest_reached(softy.tail, act.source, act.source, x, act.facing)
	return (drawer.world().character(last).position.x - x) * act.facing if last >= 0 else 0.0


## The tail along the floor from [param x] on to the side [param way], [param out] of the way out,
## from 0 to 1, to [param far] pixels from there and past it.
func _draw_tail(x: float, way: float, out: float, far: float) -> void:
	if out <= 0.0 or far <= 0.0:
		return
	var long: float = (far + TAIL_PAST) * DrawerMath.ease_out(out)
	var low: float = drawer.floor_row() - 1.0
	for i: int in _tail_line.size():
		var share: float = float(i) / (_tail_line.size() - 1)
		_tail_radii[i] = lerpf(TAIL.x, TAIL.y, share)
		var bow: float = 2.0 * sin(5.0 * share - 9.0 * out) * share
		_tail_line[i] = Vector2(x + way * long * share, low - _tail_radii[i] - 1.0 - maxf(bow, 0.0))
	_ring.clear()
	_ring.floor_at = low
	_ring.thick = Vector2.ONE * LOOP
	_ring.lay_part(_tail_line, _tail_radii, _tail_line.size(), 0.0, _ring.over)
	_ring.over.draw_on(drawer)


## Whoever the tail swept from its feet lies on its back until it is itself again; a guardian
## shudders.
func _lay_over(act: ClassDrawer.Act, those: Struck) -> void:
	for id: int in those.ids:
		if not drawer.standing(id):
			continue
		var loans: SpriteLoans = drawer.world().character(id).loans
		if drawer.world().guardians.has(id):
			if act.age < OPENS:
				loans.move_figure(Vector2(SHUDDERS if int(act.age * 30.0) % 2 == 0 else 0.0, 0.0))
			continue
		if not has_status(id, AbilityEffect.Status.STUNNED):
			those.lasts = minf(those.lasts, act.age)
		var over: float = clampf(act.age / FALLS, 0.0, 1.0)
		over -= clampf((act.age - those.lasts) / RISES, 0.0, 1.0)
		if over > 0.0:
			var up: float = THROWN * sin(PI * minf(act.age / FALLS, 1.0))
			loans.move_figure(Vector2(0.0, -up).round(), over * PI / 2.0)


# --- The cold ---------------------------------------------------------------------


## Cold air along the floor, from the loops to the last one it slows, and round the feet of each. It
## thins out as the fight ends.
func _draw_cold(act: ClassDrawer.Act, those: Struck) -> void:
	ink.clear()
	var low: float = drawer.floor_row() - 1.0
	if those.lasts == INF:
		those.far = 0.0
	for id: int in those.ids:
		if not has_status(id, AbilityEffect.Status.SLOWED) or not drawer.faces.is_there(id):
			continue
		var x: float = drawer.world().character(id).position.x
		those.far = maxf(those.far, (x - act.from.x) * act.facing)
		for i: int in 3:
			var turn: float = act.age * 3.0 + i * TAU / 3.0
			var at := Vector2(x + 9.0 * cos(turn), low - 1.0 - 1.5 * i)
			ink.run(
				(at - Vector2(WISP / 2.0, 0.0)).round(), WISP, tone().hot if i == 0 else tone().dim
			)
	var from: float = act.from.x + act.facing * CharmerCoil.PAST
	var goes: float = minf(those.far, COLD_FAR) - CharmerCoil.PAST
	if goes > 0.0:
		for i: int in ceili(WISPS * minf((those.lasts - act.age) / HURRIES, 1.0)):
			var gone: float = fposmod(act.age * DRIFTS + i * goes / WISPS * 2.0, goes)
			var up: float = WISP_UP * chance(i, 3) * (0.6 + 0.4 * sin(2.0 * act.age + i))
			var at := Vector2(from + act.facing * gone, low - up).round()
			ink.run(at, WISP - i % 2, tone().hot if i % 3 == 0 else tone().dim)
	ink.draw_on(drawer)
