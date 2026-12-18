class_name WitchDoctorBigJuju
extends WitchDoctorLook
## Big Juju ("skull"). At the use a great dark skull (the sheet's skull and jaw at three times
## their size, its bone dim, its eyes lit) forms run by run over the target in [constant FORM],
## hovering [constant HOVER] pixels over the floor and bobbing, with smoke rising off it, and opens
## its jaw as its landing comes near. At the landing, when it reaches someone, it drops
## [constant DROP_BY] pixels in [constant DROP] and bites down: a wave runs along the floor at the
## target across the landing's radius, [constant MOTES] motes are thrown up, and the skull
## dissolves, gone [constant GONE] after the landing. A landing that reached no one lets the skull
## dissolve where it hangs, with no wave.
##
## Bigger Juju's wave spans its wider radius. Aftershock throws a second wave and motes across its
## radius where the skull fell, at its landing, with no skull. Skull's Favour raises a mote over
## each ally it reaches. Jawbreaker bites into each victim. Dread opens a pair of eyes.
##
## The hovering skull ends with the fight; one that has bitten, a wave and the motes play out.


## What one Big Juju shows as it goes.
class Skull:
	extends Pulse.Host
	## The column the skull hangs over (the target's, followed while it stands, until it bites).
	var x: float = 0.0
	## The act's age its landing is due at, and that landing's tick; the tick of the last landing
	## held.
	var due: float = 0.0
	var due_tick: int = -1
	var last_tick: int = -1
	## The bite: its start (the act's age), and its wave's half-width; -INF before.
	var bite_since: float = -INF
	var wave_half: float = 0.0
	var bigger: bool = false
	## Aftershock: its start, place and half-width.
	var shock_since: float = -INF
	var shock_x: float = 0.0
	var shock_half: float = 0.0
	## The act's age it began to dissolve where it hangs at, and the fight ended at.
	var fade_since: float = -INF
	var cut: float = INF
	## Game seconds of smoke owed.
	var shed: float = 0.0


const ID: StringName = &"big_juju"
## Seconds it takes to form; its top over the floor as it hovers, and how far and how fast it
## bobs; the pixels it drops by and the seconds it takes.
const FORM: float = 0.25
const HOVER: float = 60.0
const BOB: float = 1.5
const BOB_SPEED: float = 4.0
const DROP_BY: float = 23.0
const DROP: float = 0.1
## The jaw: seconds before the landing it begins to open and is open, how far it opens, and the
## pixels under the skull's top it hangs from.
const OPENS: float = 0.4
const OPEN: float = 0.15
const OPEN_BY: float = 8.0
const JAW_AT: int = 21
## The stamps' size, and the skull's left from the column it hangs over.
const SIZE: int = 3
const LEFT: int = -10
## Seconds after the bite (or after it began to dissolve) the skull is gone.
const GONE: float = 0.35
## The wave and the motes at the bite and Aftershock's.
const WAVE_LIFE: float = 0.45
const MOTES: int = 14
const MOTE_SPREAD: float = 10.0
## Smoke off the hovering skull: puffs a second.
const SMOKE_RATE: float = 16.0
## The sheet's skull and jaw.
const SKULL: Array[String] = [
	".#####.", "#######", "#oo#oo#", "#oo#oo#", "###.###", ".#####.", ".#.#.#."
]
const JAW: Array[String] = [".#.#.#.", ".#####."]

## The skull and its jaw, as runs.
var skull := WitchDoctorStamp.new(SKULL, SIZE, "o")
var jaw := WitchDoctorStamp.new(JAW, SIZE)


func used(event: SimEvent, ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var shape := Skull.new()
	shape.x = drawer.world().character(event.target_id).position.x
	var own: AbilityEffect = ability.effects[0]
	shape.bigger = own.radius > Content.ability(ID).effects[0].radius
	shape.due = own.delay
	shape.due_tick = DrawerEffects.last_landing(own, event.tick)
	shape.last_tick = shape.due_tick
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later():
			shape.last_tick = maxi(shape.last_tick, DrawerEffects.last_landing(effect, event.tick))
	var act: ClassDrawer.Act = drawer.begin(&"skull", event, INF)
	act.end_tick = shape.last_tick + WitchDoctorLook.PAST_LAST
	drawer.keep(act, shape)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	if augment in [&"jawbreaker", &"dread", &"skulls_favour"]:
		Pulse.add(drawer, event, &"skull", augment, _curse)
	if augment == &"skulls_favour":
		for i: int in drawer.reached_count():
			mote_over(drawer.reached(i), event.tick)
		return
	var act: ClassDrawer.Act = drawer.find(&"skull", event.source_id)
	var shape: Skull = drawer.shape_of(act) as Skull if act != null else null
	if shape == null:
		return
	var floor_y: float = drawer.floor_row()
	match augment:
		ID:
			if shape.bite_since != -INF or shape.fade_since != -INF:
				return
			shape.bite_since = act.age
			shape.x = event.x * World.TILE
			shape.wave_half = event.radius * World.TILE
			motes(Vector2(shape.x, floor_y - 4.0), MOTES, MOTE_SPREAD, 60.0)
		&"aftershock":
			shape.shock_since = act.age
			shape.shock_x = event.x * World.TILE
			shape.shock_half = event.radius * World.TILE
			motes(Vector2(shape.shock_x, floor_y - 4.0), MOTES / 2, shape.shock_half * 0.5, 50.0)
		_:
			return
	if event.tick >= shape.last_tick:
		act.end_tick = -1
		act.life = act.age + maxf(GONE, WAVE_LIFE)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var shape: Skull = drawer.shape_of(act) as Skull
	if shape == null:
		return
	var hanging: bool = shape.bite_since == -INF and shape.fade_since == -INF
	if hanging and drawer.world().simulation.tick > shape.due_tick + 1:
		_dissolve(act, shape)
		hanging = false
	if not hanging or act.age >= shape.cut:
		return
	if drawer.standing(act.target):
		shape.x = drawer.world().character(act.target).position.x
	shape.shed += delta
	var top: float = skull_top(shape, act.age)
	while shape.shed >= 1.0 / SMOKE_RATE:
		shape.shed -= 1.0 / SMOKE_RATE
		smoke(Vector2(shape.x, top + 4.0), 1, 11.0)


## A hovering skull ends; one that has bitten or is dissolving, its wave and Aftershock's play out.
func ending(act: ClassDrawer.Act) -> void:
	var shape: Skull = drawer.shape_of(act) as Skull
	if shape == null:
		return
	if shape.bite_since == -INF and shape.fade_since == -INF:
		shape.cut = act.age
	var done: float = maxf(shape.bite_since + maxf(GONE, WAVE_LIFE), shape.fade_since + GONE)
	done = maxf(done, shape.shock_since + WAVE_LIFE)
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"staff_light":
		_staff_light(act)
		return
	var shape: Skull = drawer.shape_of(act) as Skull
	if shape == null:
		return
	if act.age < shape.cut:
		var shown: float = WitchDoctorLook.share_of(act.age, 0.0, FORM)
		var going: float = maxf(shape.bite_since + DROP, shape.fade_since)
		if going > -INF:
			var end: float = shape.fade_since + GONE
			if shape.bite_since != -INF:
				end = shape.bite_since + GONE
			shown = minf(shown, 1.0 - WitchDoctorLook.share_of(act.age, going, end))
		if shown > 0.0:
			_draw_skull(act, shape, shown)
	DrawerEffects.floor_wave(
		drawer, shape.x, act.age - shape.bite_since, WAVE_LIFE, shape.wave_half, tone()
	)
	DrawerEffects.floor_wave(
		drawer, shape.shock_x, act.age - shape.shock_since, WAVE_LIFE, shape.shock_half, tone()
	)
	var after: float = (act.age - shape.shock_since) / WAVE_LIFE
	if after < 1.0:
		for side: int in [-1, 1]:
			for k: int in 4:
				var f: float = after - k * 0.08
				if f > 0.0:
					var p := Vector2(
						shape.shock_x + side * shape.shock_half * f, drawer.floor_row() - 1
					)
					line(p, p + Vector2(side * 3, -8) * sin(PI * f), tone().colour)


## The skull's top row at the act's age [param age]: hovering and bobbing, then dropping at the
## bite.
func skull_top(shape: Skull, age: float) -> float:
	var hover: float = drawer.floor_row() - HOVER + sin(age * BOB_SPEED) * BOB
	if shape.bite_since == -INF:
		return roundf(hover)
	var drop: float = WitchDoctorLook.ease_in((age - shape.bite_since) / DROP)
	return roundf(hover + DROP_BY * drop)


## How far its jaw is open at [param age] (0 shut, 1 open): opening as the landing comes near,
## shutting as it bites.
static func jaw_open(shape: Skull, age: float) -> float:
	var open: float = DrawerMath.ease_out(
		WitchDoctorLook.share_of(age, shape.due - OPENS, shape.due - OPEN)
	)
	if shape.bite_since != -INF:
		open *= 1.0 - WitchDoctorLook.share_of(age, shape.bite_since, shape.bite_since + DROP)
	return open


## The landing reached no one: the skull dissolves where it hangs.
func _dissolve(act: ClassDrawer.Act, shape: Skull) -> void:
	shape.fade_since = act.age
	if shape.last_tick <= shape.due_tick:
		act.end_tick = -1
		act.life = act.age + GONE


func _draw_skull(act: ClassDrawer.Act, shape: Skull, shown: float) -> void:
	var top: int = roundi(skull_top(shape, act.age))
	var open: float = jaw_open(shape, act.age)
	var left: int = roundi(shape.x) + LEFT
	var eyes: Color = tone().hot if open > 0.5 else tone().colour
	skull.draw(drawer, Vector2i(left, top), tone().dim, eyes, shown)
	var jaw_top: int = top + JAW_AT + roundi(open * OPEN_BY)
	jaw.draw(drawer, Vector2i(left, jaw_top), tone().dim, tone().dim, shown)
	if shown < 0.6:
		return
	for side: int in [-1, 1]:
		var root := Vector2(shape.x + side * 8, top + 4)
		var claw := Vector2(shape.x + side * 5, jaw_top)
		line(claw, claw + Vector2.UP * (2.0 + open * 4.0), tone().colour)
		line(root, root + Vector2(-side * 5, 2), tone().colour)
		if shape.bigger:
			var bend := root + Vector2(side * 7, 2)
			var tip := bend + Vector2(side * 4, -10)
			for i: int in 4:
				var d := Vector2.DOWN * i
				line(root + d, bend + d, tone().colour if i == 0 else tone().dim)
				line(bend + d, tip, tone().dim)
			line(bend, tip, tone().colour)
			drawer.px(tip, tone().hot)
