class_name EnforcerLook
extends AbilityLook
## The look of one of the Enforcer's abilities: what [EnforcerDrawer] hands the ability's events and
## acts to. Shared by the four: one act for a wind-up and the use it comes to ([method wind_up],
## [method use]), its age the seconds since the use, below 0 before it; the ice, and where the rink
## ends ([method end_of_rink]); and whom a landing reached ([class Reached]).


## Those a landing reached, each with where it was struck.
class Reached:
	extends RefCounted
	var ids := PackedInt32Array()
	var at := PackedVector2Array()


## Seconds a wind-up's act is kept past its time, for the use to find it.
const SLACK: float = 0.1
## The far end of the rink: how far past the furthest enemy it is, and how far off from the
## Enforcer at least, in pixels, and how near to the wall of the room.
const PAST: float = 26.0
const NEAREST: float = 64.0
const OFF_THE_WALL: float = 10.0
## Lines of speed: how many, how far behind the middle they begin, how long they are at full pace
## and how far one is over the next, in pixels.
const SPEED_LINES: int = 5
const SPEED_FROM: float = 10.0
const SPEED_LONG: float = 20.0
const SPEED_APART: float = 5.0
## How much of its colour a line is painted in, over its dim. The glow lightens what is lit
## ([WorldGlow]), and this pale a colour to white; painted so it comes out as the colour itself.
const UNDER_GLOW: float = 0.6

var drawer: EnforcerDrawer
## The ability's tone, its colour as lines are painted in it ([constant UNDER_GLOW]).
var lines := DeepglowTone.new()


func _init(by: EnforcerDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	lines.colour = tone().dim.lerp(tone().colour, UNDER_GLOW)
	lines.hot = tone().hot
	lines.dim = tone().dim


## Paints on [param _canvas], behind the figures, what [param _act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


# --- A wind-up and its use ----------------------------------------------------


## The act [param look] of the wind-up of [param ability] that [param event] tells of, which has the
## figure from now on.
func wind_up(look: StringName, event: SimEvent, ability: AbilityDef) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(look, event, SLACK)
	act.age = -ability.windup
	drawer.figures.take(act)
	return act


## The act [param look] of the use of [param event], for [param life] seconds from now on: the one
## its wind-up began, or a new one where that was not seen.
func use(look: StringName, event: SimEvent, life: float) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.find(look, event.source_id)
	if act == null or act.life != SLACK:
		act = drawer.begin(look, event, life)
	act.age = 0.0
	act.life = life
	drawer.figures.take(act)
	return act


## The seconds that had gone by since its use as [param event], a landing of [param effect], came:
## worked out from what is still to land of that use, or taken for the last of it.
func age_of_use(event: SimEvent, effect: AbilityEffect) -> float:
	var simulation: Simulation = drawer.world().simulation
	var battle: Battle = simulation.expedition.battle
	var last: int = DrawerEffects.last_landing(effect, 0)
	var every: int = maxi(Combatant.seconds_to_ticks(effect.every), 1)
	if battle != null:
		var came: int = battle.tick - (simulation.tick - event.tick)  # by the fight's own clock
		for echo: BattleEchoes.Echo in battle.echoes:
			if echo.user.id != event.source_id or echo.ability.id != event.ability_id:
				continue
			var held: AbilityEffect = echo.ability.effects[echo.index]
			var to_last: int = echo.due + (echo.left - 1) * echo.every
			var since: int = came - (to_last - DrawerEffects.last_landing(held, 0))
			if since <= last and (last - since) % every == 0:
				return float(since) / Simulation.TICKS_PER_SECOND
	return float(last) / Simulation.TICKS_PER_SECOND


## Whether [param act] has just come to its age [param when], [param delta] after the last frame.
static func passed(act: ClassDrawer.Act, when: float, delta: float) -> bool:
	return act.age >= when and act.age - delta < when


# --- Its figure ---------------------------------------------------------------


## Whether the Enforcer of [param act] walks or winds a strike of its own up: what it would glide
## or swing in, a pose of its move's, it is not held in then.
func is_busy(act: ClassDrawer.Act) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(act.source) if battle != null else null
	return fighter == null or fighter.state == Combatant.State.MOVING or is_striking(act)


## Whether the Enforcer of [param act] winds up a strike of its own.
func is_striking(act: ClassDrawer.Act) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(act.source) if battle != null else null
	if fighter == null:
		return true
	return fighter.state == Combatant.State.WINDUP and fighter.pending_action == null


## Has the figure [param sprite], which [param act] has, glide over the ice in column [param x] in
## this frame, leaning [param by] radians the way it looks, its arm and its stick at the angles of
## [param holds]; [param turned] round, it looks back the way it came. Its fighter's steps carry it
## along, and a strike of its own it does as it stands, where it is.
func skate(
	act: ClassDrawer.Act,
	sprite: CharacterSprite,
	x: float,
	by: float,
	holds: Vector2,
	turned: bool = false
) -> void:
	EnforcerStick.take_puck(sprite)
	sprite.loans.move_figure(Vector2(roundf(x) - roundf(sprite.position.x), 0.0))
	if turned:
		sprite.loans.squeeze(Vector2(-1.0, 1.0))
	if not is_striking(act):
		EnforcerStick.lean(sprite, by)
		EnforcerStick.turn(sprite, holds.x, holds.y)


## Where [param place] of the sheet is drawn by [param sprite], on its part [param part], as it is
## posed and lent now: the world's whole pixel.
func on_figure(sprite: CharacterSprite, part: NodePath, place: Vector2) -> Vector2:
	var drawn := sprite.get_node(part) as Sprite2D
	var whole: Transform2D = drawer.global_transform.affine_inverse() * drawn.global_transform
	return (whole.translated_local(drawn.offset + Vector2(0.5, 0.5)) * place).floor()


# --- The rink -----------------------------------------------------------------


## The columns of the nearest and the furthest enemy standing, as [param act]'s hero faces them;
## where it aimed, with none.
func ends_of_them(act: ClassDrawer.Act) -> Vector2:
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


## The column of the far end of the rink that [param act] is played on: some way past the furthest
## of the enemies, where the fight has it or where its figure is yet, with [param room_for] pixels
## left to the wall. Whoever stands there itself stands before what is at the end.
func end_of_rink(act: ClassDrawer.Act, room_for: float = OFF_THE_WALL) -> float:
	var way: float = act.facing
	var furthest: float = -INF
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for monster: Combatant in battle.monsters:
			if drawer.standing(monster.id):
				var sprite: CharacterSprite = drawer.world().character(monster.id)
				var at: float = maxf(sprite.position.x * way, monster.x * World.TILE * way)
				furthest = maxf(furthest, at + SpriteBounds.half_width(sprite))
	if furthest == -INF:
		furthest = act.at.x * way
	var end: float = maxf(furthest + PAST, act.from.x * way + NEAREST)
	return roundf(minf(end, _wall_ahead(way) - room_for)) * way


## How far [param way] the wall of the room is, in pixels from the world's column 0; no end of it
## out of a room.
func _wall_ahead(way: float) -> float:
	var room: LabyrinthChamber = drawer.world().simulation.expedition.chamber()
	if room == null:
		return INF
	var columns: Vector2i = room.floor_columns()
	return (columns.y + 1.0 if way > 0.0 else -float(columns.x)) * World.TILE


## Where the Enforcer of [param act] stands, or stood as it began.
func feet_of(act: ClassDrawer.Act) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	return sprite.position if sprite != null else act.from


## Lines of speed behind something that goes [param way] past [param at], a pixel over the ice:
## [param how] fast, 0 to 1, at [param now].
func draw_speed(at: Vector2, way: float, how: float, now: float) -> void:
	for i: int in SPEED_LINES:
		var flickers: float = 0.75 + 0.25 * sin(now * 60.0 + i * 2.1)
		var long: float = SPEED_LONG * how * flickers * (1.0 if i % 2 == 0 else 0.7)
		if long >= 2.0:
			var from := Vector2(
				at.x - way * (SPEED_FROM + i % 2 * 5.0), at.y - 3.0 - i * SPEED_APART
			)
			var lit: Color = tone().hot if i % 2 == 0 else lines.colour
			drawer.line(from, from - Vector2(way * long, 0.0), lit)


## Steady chance: 0 to 1, always the same for [param index] of an act with [param salt].
static func chance(salt: int, index: int) -> float:
	return float(hash(Vector2i(salt, index)) & 0xffff) / 65536.0


# --- Whom it reaches ----------------------------------------------------------


## Whom the landing being handed to this look reached.
func those_reached() -> Reached:
	var those := Reached.new()
	for i: int in drawer.reached_count():
		those.ids.append(drawer.reached(i))
		those.at.append(drawer.reached_at(i, true))
	return those


## Where the [param index]th of [param those] is struck: on it while it stands.
func struck_at(those: Reached, index: int) -> Vector2:
	var id: int = those.ids[index]
	return drawer.middle_of(id) if drawer.standing(id) else those.at[index]


## Whether fighter [param id] has status [param kind] now.
func has_status(id: int, kind: AbilityEffect.Status) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	return fighter != null and fighter.is_alive() and fighter.has_status(kind)


# --- Curves -------------------------------------------------------------------


## Eases [param share] (0 to 1) out past its end and back to it.
static func back_out(share: float) -> float:
	var left: float = clampf(share, 0.0, 1.0) - 1.0
	return 1.0 + 3.2 * left * left * left + 2.2 * left * left


## 0 at both ends of [param share] from 0 to 1 and before and after them, 1 in the middle.
static func there_and_back(share: float) -> float:
	return sin(PI * share) if share > 0.0 and share < 1.0 else 0.0
