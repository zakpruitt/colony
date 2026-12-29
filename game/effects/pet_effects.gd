class_name PetEffects
extends RefCounted
## A pet's help on screen, one shot for each [constant SimEvent.Kind.PET_ACTED] that
## [method World.may_animate] allows ([PetView] asks): Gloop's glob arcs high to the monster and
## bursts on it, Wick's mote of light drifts to the hero and sinks into it, Singe's spark streaks
## straight to the monster and catches. Each is a [PetEffects.Shot] in [member World.fx] under the
## abilities' budget, in the pet's colours ([method Deepglow.of_pet]), its flight and its burst
## over within [constant LONGEST] seconds. The numbers that follow are the fight's own.

## The budget a pet's effects are counted under.
const BUDGET: StringName = &"ability"
## The longest a help plays, flight and burst, in seconds.
const LONGEST: float = 0.55
## Per pet: what its shot and its burst are called, the seconds the shot flies, how high its
## path bows over the straight line (pixels), and how many bits it bursts into.
const SHOTS: Dictionary[StringName, Array] = {
	&"gloop": [&"pet_glob", 0.32, 16.0, 8],
	&"wick": [&"pet_mote", 0.36, 6.0, 4],
	&"singe": [&"pet_spark", 0.22, 3.0, 6],
}
## How long a burst's bits live, and how fast they fly out.
const BURST_LIFE: float = 0.18
const BURST_SPEED: float = 60.0
## How far up a fighter's canvas a shot lands: its middle.
const LANDS_AT: float = 0.5
## How many of a shot's last places its tail is drawn through.
const TRAIL: int = 4
## The dim corners round a mote's cross.
const HALO: Array[Vector2] = [Vector2(-2, -2), Vector2(1, -2), Vector2(-2, 1), Vector2(1, 1)]


## Sends pet [param pet_id]'s shot from [param from] (a point of the effects layer) to fighter
## [param target_id] in [param world]. False when nothing is sent: an unknown pet, a fighter not
## shown, or the budget spent.
static func play(world: World, pet_id: StringName, from: Vector2, target_id: int) -> bool:
	var row: Array = SHOTS.get(pet_id, [])
	var target: CharacterSprite = world.character(target_id)
	if row.is_empty() or target == null:
		return false
	var shot := Shot.new()
	shot.kind = row[0]
	shot.flight = row[1]
	shot.bow = row[2]
	shot.bits = row[3]
	shot.tone = Deepglow.of_pet(pet_id)
	shot.world = world
	shot.target_id = target_id
	shot.from = from
	shot.lands_up = SpriteBounds.height_on(target, LANDS_AT)
	shot.to = target.position + world.cast.position - Vector2(0.0, shot.lands_up)
	shot.position = from.round()
	return world.fx.add(shot, BUDGET)


## One pet's shot: it flies from [member from] to its fighter along a bow, following the fighter
## as it moves, then bursts into [member bits] bits there and is done.
class Shot:
	extends FxNode

	## What it is: [code]pet_glob[/code], [code]pet_mote[/code] or [code]pet_spark[/code]; its
	## burst's bits are called the same.
	var kind: StringName
	var flight: float
	var bow: float
	var bits: int
	var tone: DeepglowTone
	var world: World
	var target_id: int
	var from: Vector2
	var to: Vector2
	## How far over its fighter's feet it lands, unless something has that inside.
	var lands_up: float
	var age: float = 0.0
	## Where it was the last [constant TRAIL] frames, newest first, drawn as its tail.
	var _behind: PackedVector2Array = []
	var _black: Color = Deepglow.colour(&"fill")

	func _ready() -> void:
		_behind.resize(TRAIL)
		_behind.fill(position)

	func advance(delta: float) -> bool:
		age += delta
		var target: CharacterSprite = world.character(target_id)
		if target != null:
			to = target.loans.seen_at(target.position - Vector2(0.0, lands_up))
			to += world.cast.position
		if age < flight:
			var share: float = age / flight
			var at: Vector2 = from.lerp(to, share) - Vector2(0.0, sin(share * PI) * bow)
			for i: int in range(TRAIL - 1, 0, -1):
				_behind[i] = _behind[i - 1]
			_behind[0] = position
			position = at.round()
			queue_redraw()
			return true
		_burst()
		return false

	func _burst() -> void:
		for i: int in bits:
			var bit := FxParticle.new()
			bit.kind = kind
			bit.color = tone.hot if i % 2 == 0 else tone.colour
			bit.size = 2 if i % 2 == 0 else 1
			var turn: float = TAU * float(i) / float(bits) + 0.4
			bit.velocity = Vector2(cos(turn), sin(turn) - 0.4) * BURST_SPEED
			bit.drag = 6.0
			bit.life = BURST_LIFE
			if not world.fx.add(bit, BUDGET):
				return
			bit.start(to)

	## A glob is a blob ringed in black, so it reads against a green cave and the fight's sparks;
	## a mote a bright cross in a dim halo; a spark a hot core in its colour with a long tail.
	func _draw() -> void:
		var tail: int = 3 if kind == &"pet_spark" else 1
		for i: int in TRAIL:
			var back: Vector2 = (_behind[i] - position).round()
			if back == Vector2.ZERO:
				continue
			var shade: Color = tone.colour if i < tail else tone.dim
			draw_line(Vector2.ZERO, back, shade, 1.0)
		if kind == &"pet_glob":
			draw_rect(Rect2(-3, -2, 6, 5), _black)
			draw_rect(Rect2(-2, -3, 4, 7), _black)
			draw_rect(Rect2(-2, -1, 4, 3), tone.colour)
			draw_rect(Rect2(-1, -2, 2, 5), tone.colour)
			draw_rect(Rect2(-1, -1, 1, 1), tone.hot)
		elif kind == &"pet_mote":
			for corner: Vector2 in HALO:
				draw_rect(Rect2(corner, Vector2.ONE), tone.dim)
			draw_rect(Rect2(-1, -2, 1, 5), tone.colour)
			draw_rect(Rect2(-2, -1, 3, 1), tone.colour)
			draw_rect(Rect2(-1, -1, 1, 1), tone.hot)
		else:
			draw_rect(Rect2(-2, -1, 4, 2), tone.colour)
			draw_rect(Rect2(-1, -2, 2, 4), tone.colour)
			draw_rect(Rect2(-1, -1, 2, 2), tone.hot)
