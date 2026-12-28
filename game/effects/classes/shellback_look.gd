class_name ShellbackLook
extends AbilityLook
## The look of one of the Shellback's abilities: what [ShellbackDrawer] hands the ability's events
## and acts to. Shared by the four: how the figure goes into its shell ([method go_in]) and comes out
## again ([method come_out]), where the closed shell stands, the wave along the floor, and whom a
## landing reached ([class Reached]).


## Those a landing reached, each with where it was struck.
class Reached:
	extends RefCounted
	var ids := PackedInt32Array()
	var at := PackedVector2Array()


const BARE: StringName = &"bare"
## Where the middle of its shell is on the Shellback's sheet, and the part of the figure it is on.
const ON_SHEET := Vector2(21.5, 20.5)
const ARM: NodePath = ^"Mirror/Rig/arm"
## How far ahead of the feet the middle of a shell no bigger than on its arm lies on the floor.
const AHEAD: float = 5.0
## Going in: the shares of the way there by which its eyes are in and from which the rest of it
## follows, and how much of its width and height is left then, all of it behind the shell.
const EYES_IN: float = 0.45
const REST_FROM: float = 0.3
const IN_IT := Vector2(0.25, 0.35)
## Coming out: how much of it is there at first, the seconds until it is whole, and those from which
## and until which its eyes come.
const FIRST_OUT := Vector2(0.7, 0.45)
const WHOLE_IN: float = 0.16
const EYES_FROM: float = 0.12
const EYES_OUT: float = 0.4
## Seconds a wind-up's act is kept past its time, for the use to find it.
const SLACK: float = 0.1
## A wave along the floor: how wide its crest is, and the share of its way from which it sinks.
const CREST: int = 7
const SINKS: float = 0.45
## The stroke over one that a landing struck: its seconds, and how far it reaches each way.
const STROKE: float = 0.25
const STROKE_LONG: float = 7.0
const STROKE_TILTS: float = 3.0

var drawer: ShellbackDrawer


func _init(by: ShellbackDrawer) -> void:
	drawer = by


## [param event] of the fight, of one of [constant ShellbackDrawer.HEARD], done to the Shellback.
func heard(_event: SimEvent) -> void:
	pass


## How far through the wind-up [param act] is, from 0 to 1: one begun to last [constant SLACK]
## longer than that.
static func wound(act: ClassDrawer.Act) -> float:
	return clampf(act.age / (act.life - SLACK), 0.0, 1.0)


## The figure of [param sprite] is [param share] (0 to 1) of the way into its shell, which the look
## paints: the eyes first, then the rest of it. To be asked in every frame of it.
func go_in(sprite: CharacterSprite, share: float) -> void:
	sprite.hold_pose(BARE)
	sprite.companion.take()
	(sprite.companion as ShellbackCompanion).draw_in(minf(share / EYES_IN, 1.0))
	var rest: float = clampf((share - REST_FROM) / (1.0 - REST_FROM), 0.0, 1.0)
	sprite.loans.squeeze(Vector2.ONE.lerp(IN_IT, rest * rest))


## The figure of [param sprite] comes out of its shell, out since [param since] seconds. To be asked
## in every frame until [constant EYES_OUT].
func come_out(sprite: CharacterSprite, since: float) -> void:
	var eyes: float = clampf((since - EYES_FROM) / (EYES_OUT - EYES_FROM), 0.0, 1.0)
	(sprite.companion as ShellbackCompanion).draw_in(1.0 - minf(back_out(eyes), 1.0))
	var share: float = clampf(since / WHOLE_IN, 0.0, 1.0)
	if share < 1.0:
		sprite.loans.squeeze(FIRST_OUT.lerp(Vector2.ONE, back_out(share)))


## Where the middle of the shell on the arm of [param sprite] is.
func on_arm(sprite: CharacterSprite) -> Vector2:
	var arm := sprite.get_node(ARM) as Sprite2D
	return sprite.position + arm.global_transform * (arm.offset + ON_SHEET) - sprite.global_position


## Where the feet of [param sprite] are, as a blow or its own strike has moved it.
func feet_of(sprite: CharacterSprite) -> Vector2:
	return sprite.position + Vector2(sprite.seat.rig_shift().x, minf(sprite.moves.shift.y, 0.0))


## Has [param shell], as big as it is now, lie on the floor by [param feet], rolled there from where
## it was: a whole one at its hero's own place, a smaller one so much nearer to where its arm has it.
func lay_by(shell: ShellbackShell, feet: Vector2) -> void:
	var small: float = inverse_lerp(ShellbackShell.WHOLE, ShellbackShell.ON_ARM, shell.radius)
	shell.roll_to(feet.x + AHEAD * shell.facing * clampf(small, 0.0, 1.0), feet.y)


## What the hero with [param id] has kept of the damage dealt to it, as a share of its health.
func kept_by(id: int) -> float:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	if fighter == null or fighter.max_health <= 0:
		return 0.0
	return float(fighter.memory.kept) / fighter.max_health


## A wave of slime along the floor from [param x], a crest running out each way to [param half]
## pixels, [param tall] pixels high, [param since] seconds into its [param life].
func draw_wave(x: float, since: float, life: float, half: float, tall: float) -> void:
	if since < 0.0 or since >= life:
		return
	var share: float = since / life
	var reach: int = roundi(half * DrawerMath.ease_out(share))
	var high: float = tall * minf((1.0 - share) / (1.0 - SINKS), 1.0)
	var row: int = roundi(drawer.floor_row())
	for i: int in CREST:
		var up: int = roundi(high * sin(PI * minf((i + 1.0) / (CREST * 0.5 + 1.0), 1.0) * 0.5))
		if i > CREST / 2:
			up = roundi(high * (CREST - i) / (CREST * 0.5))
		if up <= 0 or reach - i < 0:
			continue
		for side: int in [-1, 1]:
			var column: int = roundi(x) + side * (reach - i)
			drawer.px_rect(Rect2i(column, row - up, 1, 1), tone().hot)
			drawer.px_rect(Rect2i(column, row - up + 1, 1, mini(up - 1, 1)), tone().colour)
			drawer.px_rect(Rect2i(column, row - up + 2, 1, maxi(up - 2, 0)), tone().dim)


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


## A stroke over each of [param those], [param since] seconds after they were struck from
## [param x].
func draw_strokes(those: Reached, x: float, since: float) -> void:
	if since >= STROKE:
		return
	var share: float = since / STROKE
	for i: int in those.ids.size():
		var at: Vector2 = struck_at(those, i)
		var side: float = signf(x - at.x)
		var from := Vector2(side * STROKE_LONG, -STROKE_TILTS + 2.0 * share)
		var to := Vector2(-side * STROKE_LONG * (1.0 - share), STROKE_TILTS - 2.0 * share)
		drawer.line(at + from, at + to, Color.WHITE if share < 0.4 else tone().hot)


## Eases [param share] (0 to 1) out past its end and back to it.
static func back_out(share: float) -> float:
	var left: float = clampf(share, 0.0, 1.0) - 1.0
	return 1.0 + 3.2 * left * left * left + 2.2 * left * left
