class_name HeroStrike
extends DrawerFighters
## How the hero of one class strikes: what it throws, sends or does on the way to the one it
## strikes, and the way back, drawn in whole world pixels beside the class's drawer. A class has a
## strike of its own when there is a script named for its id beside this one ([constant STRIKE]);
## the strike of a class without one is a swing and, from further off, the streak of a [Bolt].
##
## [Bolts] makes it with the world and tells it of each strike of its hero: the wind-up beginning
## ([method begin]), the shot leaving ([method launch]), the blow or the heal landing
## ([method land]), and whatever cuts it short. A script of its own hears of each in a hook
## ([method _began], [method _threw], [method _struck], [method _lost]), says in its
## [code]_init[/code] how long its ways are and how its figure swings, and shows the rest by the
## clock: [method _borrow] asks for what the strike borrows of its hero in this frame,
## [method _place] says where what it throws is ([member at]) and [method _draw_strike] paints.
##
## The clock is the simulation's: [member now] is its tick with the part of the next one gone by.
## A strike is on its way out from [member leaves], at its target from the very frame in which the
## tick its blow lands on is stepped ([member lands]), and back by [member home], before its hero
## winds up again. So a strike heard late is shown from where it would be. A blow that lands as its
## wind-up ends has only the wind-up to get there.
##
## A strike that has lost its point is seen to its end ([method turn_back]): what is out
## ([method _is_out]) goes home from where it is ([member there]), and a new wind-up takes it up
## from wherever it still is ([member late]). One whose hero falls, or has something else to do, is
## gone at once ([method let_go]), with nothing to undo: what it borrows is lent for a frame
## ([SpriteLoans]), and what it shows is painted from nothing. While a drawer has its hero's figure,
## or some of it, it gives way: that strike is a swing and a streak like any other's
## ([member declined]).

enum Stage {
	## Nothing shows but sparks still flying.
	REST,
	## Winding up, what it throws in its hero's hands still.
	WINDING,
	## On the way out.
	OUT,
	## Landed, and on the way back.
	BACK,
}

## The script of a class's strike, by its id.
const STRIKE: String = "res://game/effects/classes/%s_strike.gd"
## The least of a wind-up, in ticks, that comes before what it throws leaves.
const LEAST_WINDING: float = 1.0
## The least ticks what it throws takes to come back, however fast its hero strikes, and from a
## strike that has lost its point.
const LEAST_BACK: float = 1.0
const LEAST_TURNED: float = 2.0

## Of the band of a [method smear], from its inside to its outside: the share gone at its tail, and
## the share from which it is hot.
const SMEAR_THINS: float = 0.8
const SMEAR_HOT: float = 0.55

## Each script found, by class id: kept, so that a world built later reads none again.
static var _scripts: Dictionary[StringName, GDScript] = {}

## How far its strike has got.
var stage: Stage = Stage.REST
## Who strikes whom, by their ids; a strike at one of its own mends.
var hero: int = -1
var target: int = -1
## The tick it is, with the part of the next gone by.
var now: float = 0.0
## The ticks its wind-up began and ends on, what it throws leaves on and lands on, and has come
## home on: not known until it is thrown, or lands with nothing thrown.
var began: float = 0.0
var due: float = 0.0
var leaves: float = 0.0
var lands: float = 0.0
var home: float = INF
## The tick its hero's strike is thrown on that is a streak, as this could not show it; -1 for none.
var declined: int = -1
## True in the frame a shot it draws lands in, and where: [BoltTrails] flashes there.
var arrived: bool = false
var struck_at: Vector2 = Vector2.ZERO
## True for a strike that has lost its point, on its way home with nobody struck.
var turned: bool = false
## Whether its hero has somewhere to go: it walks on, or the fight is over.
var walks: bool = false
## Where what it throws is, in the world's pixels; INF before it is shown.
var at: Vector2 = Vector2.ZERO
## Where that strikes the other one, or, once it has [member turned], where it turned round.
var there: Vector2 = Vector2.ZERO
## Where what the strike before this one threw still was as this one began; INF when it was home.
var late: Vector2 = Vector2.INF
## Where its hero's feet are, those of the one it strikes, and where a blow strikes that one, each
## as this frame has them; those of one that has fallen, where it stood.
var from: Vector2 = Vector2.ZERO
var foot: Vector2 = Vector2.ZERO
var mark: Vector2 = Vector2.ZERO
## How far the body of the one it strikes reaches to either side of its feet.
var half: float = 0.0
## 1 when it strikes to the right, -1 to the left.
var way: float = 1.0

## The least ticks its way out is shown for: one from close by leaves before its wind-up ends.
var _least_out: float = 2.0
## The most ticks its way back takes.
var _most_back: float = 6.0
## How its figure swings ([constant CharacterSprite.MELEE_SWING]).
var _swing: Dictionary[StringName, Vector2] = CharacterSprite.RANGED_SWING

## Its hero's sprite as it began, by its instance: a hero that takes that one's place, its id with
## it, has nothing to do with this strike.
var _sprite_id: int = 0
## True once its shot has left, and once its blow has been told of.
var _thrown: bool = false
var _landed: bool = false
## How far each body struck in this fight reaches, by id: measured once, as the heights are.
var _halves: Dictionary[int, float] = {}
## The parts of its hero's figure, of the sprite they were last asked of.
var _figure: Dictionary[StringName, Sprite2D] = {}
var _figure_of: CharacterSprite


## The script of class [param id]'s strike, or null for a class without one of its own.
static func script_of(id: StringName) -> GDScript:
	var path: String = STRIKE % id
	if not _scripts.has(id) and ResourceLoader.exists(path):
		_scripts[id] = load(path)
	return _scripts.get(id, null)


## Call once: it stands beside [param stage_of]'s effects layer from then on, under the class
## drawers, the numbers and the names.
func setup(stage_of: World) -> void:
	_world = stage_of
	_follow_looks()
	tone()
	name = "%sStrike" % String(class_id()).to_pascal_case()
	z_index = World.EFFECTS_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER
	_rng.seed = hash(class_id())
	_world.add_child(self)
	_world.move_child(self, _world.effects_layer.get_index())


# --- What Bolts tells it ------------------------------------------------------


## Its hero winds up ([param event], an ATTACK_STARTED), and its shot will take [param flight]
## ticks from where the two stand (0 for a blow that lands as the wind-up ends). False, and nothing
## shows, while the last one's shot is still in the air.
func begin(event: SimEvent, flight: int) -> bool:
	var sprite: CharacterSprite = _world.character(event.source_id)
	if sprite == null or (stage == Stage.OUT and event.tick < lands):
		declined = event.tick + event.amount
		return false
	declined = -1
	_set_out(event, event.tick, event.amount, flight)
	sprite.play_attack(_seconds_to(_falls_on()), true, _swing)
	_began()
	return true


## The shot of [param event], a PROJECTILE_LAUNCHED, leaves. False when it is not this strike's to
## show ([member declined]).
func launch(event: SimEvent) -> bool:
	if event.tick == declined:
		return false
	if stage == Stage.REST or event.tick != int(due):
		# Its wind-up was not heard of: it is shown from here on.
		var fighter: Combatant = _fighter(event.source_id)
		if fighter == null or _world.character(event.source_id) == null:
			return false
		_set_out(event, event.tick - fighter.windup_ticks, fighter.windup_ticks, event.amount)
		_began()
	lands = event.tick + event.amount
	leaves = minf(leaves, event.tick)
	_thrown = true
	_come_home()
	_threw()
	return true


## The blow or the heal has landed, or missed ([param event]).
func land(event: SimEvent) -> void:
	_landed = true
	if _thrown:
		arrived = true
	else:
		_come_home()
	_struck(event)


## Whether [param event], of a blow or a heal of its hero's, is this strike's landing.
func is_landing(event: SimEvent) -> bool:
	if stage == Stage.REST or turned or _landed or event.tick != int(lands):
		return false
	return event.target_id == target and event.status < 0 and not event.later


## Whether nothing shows of it any more, no spark either.
func is_still() -> bool:
	return stage == Stage.REST and sparks() == 0


## Fighter [param id] has fallen: nothing of its own strike shows any more, and one on its way to it
## has lost its point.
func fell(id: int) -> void:
	if id == hero:
		let_go()
	elif id == target:
		turn_back()


## The strike has lost its point: the one it strikes fell to another, its hero walks on or the
## fight is over. What is out goes home from where it is; nothing else of it shows from now on. One
## that has landed is on its way home as it is.
func turn_back() -> void:
	if stage == Stage.REST or stage == Stage.BACK or _landed:
		return
	if not _is_out() or not at.is_finite():
		let_go()
		return
	var sprite: CharacterSprite = _world.character(hero)
	if sprite != null:
		sprite.cancel_attack()
	home = now + maxf(_way_home(), LEAST_TURNED)
	leaves = minf(leaves, now)
	lands = now
	there = at
	turned = true
	stage = Stage.BACK
	_lost()


## Nothing of the strike shows from now on, whatever it was doing: its hero has fallen, or has
## something else to do.
func let_go() -> void:
	if stage == Stage.REST:
		return
	if not _thrown:
		declined = int(due)
	var pending: bool = not turned and not _landed
	var sprite: CharacterSprite = _world.character(hero)
	if sprite != null:
		sprite.cancel_attack()
	_end()
	if pending:
		_lost()


## The fight is over: no strike has a point any more, and what was measured in it is let go.
func fight_over() -> void:
	turn_back()
	declined = -1
	_heights.clear()
	_halves.clear()


# --- Each frame ---------------------------------------------------------------


## It is [param tick] now, [param delta] real seconds after the last frame: how far the strike has
## got, and whether it goes on. Called once the drawers have moved on, before the heroes do.
func advance(delta: float, tick: float) -> void:
	now = tick
	if stage != Stage.REST:
		var sprite: CharacterSprite = _world.character(hero)
		var fighter: Combatant = _fighter(hero)
		walks = fighter == null or fighter.state == Combatant.State.MOVING
		if sprite == null or sprite.is_dead() or sprite.get_instance_id() != _sprite_id:
			let_go()
		elif sprite.loans.is_lent():
			_give_way(sprite)
		else:
			if not _thrown and (walks or (now >= due and lands > due)):
				turn_back()  # it walks, or its wind-up ended with nothing thrown
			_move_on()
	if sparks() > 0:
		_fly_sparks(delta * GamePace.RATE)
		_redraw()


## Asks for what the strike borrows in this frame: called when every strike has seen whether its
## hero is somebody else's.
func borrow() -> void:
	if stage != Stage.REST:
		_borrow(_world.character(hero))


## Everyone is where this frame has them: where what it throws is, and its picture.
func follow() -> void:
	var sprite: CharacterSprite = _world.character(hero)
	if sprite == null:
		let_go()
	if stage == Stage.REST:
		return
	from = sprite.position
	if not turned:
		_look_at_target()
	_place()
	struck_at = late if arrived and stage == Stage.WINDING else at
	_redraw()


## Where in the world pixel [param pixel] of part [param key] of its hero's sheet is drawn, as the
## figure is posed now, not rounded to a whole pixel.
func on_figure(key: StringName, pixel: Vector2) -> Vector2:
	return _part_seen(key) * pixel


## What puts the pixels of part [param key] of its hero's sheet where they are drawn, as
## [method on_figure] does with one of them.
func _part_seen(key: StringName) -> Transform2D:
	var sprite: CharacterSprite = _world.character(hero)
	if sprite == null:
		return Transform2D(Vector2.ZERO, Vector2.ZERO, from)
	if sprite != _figure_of:
		_figure_of = sprite
		_figure.clear()
	if not _figure.has(key):
		_figure[key] = sprite.get_node("Mirror/Rig/%s" % key)
	var part: Sprite2D = _figure[key]
	var seen: Transform2D = _world.global_transform.affine_inverse() * part.global_transform
	seen = seen.translated_local(part.offset + HeroCompanion.CENTRE)
	return seen.translated(-HeroCompanion.CENTRE)


## 1 when its hero faces right, -1 left: the way it strikes, but for one that walks on.
func _faces() -> float:
	var sprite: CharacterSprite = _world.character(hero)
	return way if sprite == null else float(sprite.seat.facing)


## Where its hero's companion is, in its place ([method HeroCompanion.place]).
func _companion_at() -> Vector2:
	var sprite: CharacterSprite = _world.character(hero)
	return from if sprite == null or sprite.companion == null else sprite.companion.place()


## The pixel its hero's companion is on there, for one whose place is told by its pixel's corner:
## in the mirror that is the pixel's other side.
func _companion_pixel() -> Vector2:
	return _companion_at() - Vector2(1.0 if _faces() < 0.0 else 0.0, 0.0)


## Where what comes from its hero's side strikes the other: [param into] pixels inside its body, as
## high as its middle.
func _near_side(into: float) -> Vector2:
	return Vector2(mark.x - way * maxf(half - into, 0.0), mark.y)


## Where a thing that runs along its hero's floor from [param start] is with [param gone] of its
## way to [param end] behind it: on the floor until share [param leaps], and up from there, or down,
## to where it strikes.
static func run_at(start: Vector2, end: Vector2, gone: float, leaps: float) -> Vector2:
	var leapt: float = clampf(inverse_lerp(leaps, 1.0, gone), 0.0, 1.0)
	return Vector2(lerpf(start.x, end.x, gone), lerpf(start.y, end.y, leapt))


## How far it is, from 0 to 1, from tick [param start] to tick [param end].
func gone_by(start: float, end: float) -> float:
	return clampf((now - start) / maxf(end - start, 0.001), 0.0, 1.0)


## Works out the points of a crescent that [method _smear] is to paint, to both sides: what a script
## that swings something asks in its [code]_init[/code], for no fight to wait for them.
func _know_arc(radii: Vector2, sweep: Vector2) -> void:
	for side: float in [1.0, -1.0]:
		_crescent(radii.x, radii.y, sweep.x * side, sweep.y * side)


## Paints what a swung thing leaves in the air about [param centre]: a crescent between
## [param radii], swept from [param sweep]'s x to its y in degrees (0 straight up, growing the way
## its hero strikes). It is lit from share [param tail] of the sweep to share [param head], and
## thins toward its tail.
func _smear(centre: Vector2, radii: Vector2, sweep: Vector2, tail: float, head: float) -> void:
	if head <= tail:
		return
	var shape: Array = _crescent(radii.x, radii.y, sweep.x * way, sweep.y * way)
	var offsets: PackedVector2Array = shape[0]
	var shares: PackedVector2Array = shape[1]
	var worn: DeepglowTone = tone()
	var middle := Vector2i(centre.round())
	var thins: float = SMEAR_THINS / (head - tail)
	for i: int in offsets.size():
		var along: float = shares[i].x
		var across: float = shares[i].y
		if along < tail or along > head or across < (head - along) * thins:
			continue
		var lit: Color = worn.hot if across > SMEAR_HOT else worn.colour
		_put(middle.x + int(offsets[i].x), middle.y + int(offsets[i].y), lit)


# --- What a class's own script fills in ---------------------------------------


## The tick its figure's swing falls on: as what it throws leaves.
func _falls_on() -> float:
	return leaves


## Its hero has begun to wind up; also as its shot leaves, when nothing was heard of its wind-up.
func _began() -> void:
	pass


## Its shot has left.
func _threw() -> void:
	pass


## Its blow or heal has landed, or missed ([param _event]).
func _struck(_event: SimEvent) -> void:
	pass


## The strike has come to nothing: with [member turned], what is out begins its way home, or goes
## out where it is; without, nothing of it shows any more.
func _lost() -> void:
	pass


## Whether what it throws is out of its place, or not yet whole again in it: what a strike that has
## lost its point sends home, and the next one takes up from where it is.
func _is_out() -> bool:
	return stage >= Stage.OUT


## The ticks home from where it is, as far out as from the one it was to strike.
func _way_home() -> float:
	var place: float = _companion_at().x
	var whole: float = maxf(absf(there.x - place), 1.0)
	return _most_back * minf(absf(at.x - place) / whole, 1.0)


## Where what it throws is as it strikes the other one, from where that one stands.
func _strikes_at() -> Vector2:
	return mark


## Asks [param _sprite], its hero's, for the pose and the companion it needs in this frame.
func _borrow(_sprite: CharacterSprite) -> void:
	pass


## Says where what it throws is in this frame ([member at]), and sheds what it sheds.
func _place() -> void:
	at = mark


## Paints the strike as it is, with the px functions.
func _draw_strike() -> void:
	pass


# --- Inside -------------------------------------------------------------------


## Its hero wears other colours: they are worked out now, for no strike to wait for them.
func _on_looks_changed(changed: StringName) -> void:
	super(changed)
	tone()


func _draw() -> void:
	if recording:
		recorded.clear()
	if stage != Stage.REST:
		_draw_strike()
	for i: int in _spark_at.size():
		px(_spark_at[i], _spark_colour[i])


## The strike of [param event] is on: its wind-up began on tick [param start] and takes
## [param windup] ticks, and its shot [param flight].
func _set_out(event: SimEvent, start: int, windup: int, flight: int) -> void:
	var is_late: bool = stage != Stage.REST and _is_out() and start < home
	late = Vector2.INF
	if is_late:
		late = there if stage == Stage.OUT else at  # one in the air has landed on this very tick
	at = late
	hero = event.source_id
	target = event.target_id
	stage = Stage.WINDING
	began = start
	due = start + windup
	lands = due + flight
	leaves = maxf(lands - maxf(flight, _least_out), minf(began + LEAST_WINDING, due))
	home = INF
	turned = false
	walks = false
	_thrown = false
	_landed = false
	var sprite: CharacterSprite = _world.character(hero)
	_sprite_id = sprite.get_instance_id()
	from = sprite.position
	_look_at_target()


func _end() -> void:
	stage = Stage.REST
	turned = false
	arrived = false
	_redraw()


## Where the one it strikes is, while it stands. Once the strike is on its way back, which way it
## was thrown is settled.
func _look_at_target() -> void:
	var sprite: CharacterSprite = _world.character(target)
	if sprite == null or sprite.is_dead():
		return
	foot = sprite.position
	mark = middle_of(target)
	if not _halves.has(target):
		_halves[target] = SpriteBounds.half_width(sprite)
	half = _halves[target]
	if foot.x != from.x and now < lands:
		way = signf(foot.x - from.x)
	there = _strikes_at()


## Works out when it is back: as soon as it can be, and before its hero may wind up again.
func _come_home() -> void:
	var fighter: Combatant = _fighter(hero)
	var wait: float = _most_back
	if fighter != null:
		wait = _world.simulation.tick + fighter.ready_tick - _battle().tick - lands
	home = lands + clampf(wait, LEAST_BACK, _most_back)


## The stage it has got to by the clock.
func _move_on() -> void:
	if now >= lands and home == INF:
		_come_home()  # its landing was not told of
	if now < leaves:
		stage = Stage.WINDING
	elif now < lands:
		stage = Stage.OUT
	elif now < home:
		stage = Stage.BACK
	else:
		_end()


## A drawer has the figure of [param sprite], its hero's, or some of it: nothing shows of the strike
## from now on, and before its shot has left it is a streak, its hero swinging as any other would.
func _give_way(sprite: CharacterSprite) -> void:
	var winding: bool = now < due and not turned
	let_go()
	if winding:
		sprite.play_attack(_seconds_to(due), lands > due)


## The real seconds from the tick shown to [param tick]; 0 for one gone by.
func _seconds_to(tick: float) -> float:
	return maxf(GamePace.real_of_ticks(tick - _world.simulation.tick), 0.0)


func _battle() -> Battle:
	return _world.simulation.expedition.battle


func _fighter(id: int) -> Combatant:
	var battle: Battle = _battle()
	return battle.combatant(id) if battle != null else null
