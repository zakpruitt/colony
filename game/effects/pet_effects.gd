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
	&"gloop": [&"pet_glob", 0.32, 16.0, 6],
	&"wick": [&"pet_mote", 0.36, 6.0, 4],
	&"singe": [&"pet_spark", 0.16, 2.0, 5],
}
## How long a burst's bits live, and how fast they fly out.
const BURST_LIFE: float = 0.18
const BURST_SPEED: float = 60.0
## How far up a fighter's canvas a shot lands: its middle.
const LANDS_AT: float = 0.5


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
	## How far over its fighter's feet it lands.
	var lands_up: float
	var age: float = 0.0
	## Where it was a frame ago, drawn as its tail.
	var _behind: Vector2

	func _ready() -> void:
		_behind = position

	func advance(delta: float) -> bool:
		age += delta
		var target: CharacterSprite = world.character(target_id)
		if target != null:
			to = target.position + world.cast.position - Vector2(0.0, lands_up)
		if age < flight:
			var share: float = age / flight
			var at: Vector2 = from.lerp(to, share) - Vector2(0.0, sin(share * PI) * bow)
			_behind = position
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
			bit.size = 2 if i == 0 else 1
			var turn: float = TAU * float(i) / float(bits) + 0.4
			bit.velocity = Vector2(cos(turn), sin(turn) - 0.4) * BURST_SPEED
			bit.drag = 6.0
			bit.life = BURST_LIFE
			if not world.fx.add(bit, BUDGET):
				return
			bit.start(to)

	func _draw() -> void:
		var tail: Vector2 = (_behind - position).limit_length(4.0).round()
		if tail != Vector2.ZERO:
			draw_line(Vector2.ZERO, tail, tone.dim, 1.0)
		draw_rect(Rect2(-1, -1, 2, 2), tone.colour)
		draw_rect(Rect2(0, -1, 1, 1), tone.hot)
