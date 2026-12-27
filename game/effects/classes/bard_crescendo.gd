class_name BardCrescendo
extends BardLook
## Crescendo ("waves"). At the use three waves leave the Bard's instrument toward the target,
## each an arc spanning the way to it, thicker and faster than the one before (1, 2 and 3 pixels
## deep), each started so that it reaches the target as its landing is due; with each start
## notes rise off the Bard (one, two, three). A wave reaching the target holds there for
## [constant HOLD], blinking out. The loudest wave's landing, when it reaches the target, bursts:
## a wave along the floor under the target and [constant BURST_NOTES] notes thrown up. A wave
## whose landing reached no one blinks out where it is and does not burst.
##
## With the last of its own waves the party grows mighty: a pipe rises at each shoulder of every
## ally it reaches and a note over it.
##
## Fortissimo adds a fourth wave, 4 pixels deep, and the burst is at its landing. Resonance
## widens the burst's floor wave to its radius and throws sparks off each fighter beside the
## target it struck. Echo rolls a wider wave out along the floor at its landing from where the
## target stood, across its radius. Standing Ovation raises three pipes at each shoulder of the
## party and a note over each. Deafen closes two arcs on the target.
##
## A wave already begun, a burst and the notes play out at the fight's end; one not yet begun
## does not begin.


## What one Crescendo shows as it goes.
class Waves:
	extends Pulse.Host
	## Where the waves leave from, and the target's middle, followed while it stands.
	var from: Vector2 = Vector2.ZERO
	var aim: Vector2 = Vector2.ZERO
	## The waves, the first [member count] of [constant MOST_WAVES]: each one's start and landing
	## (the act's age), speed in pixels a second and depth in pixels.
	var count: int = 0
	var starts := PackedFloat32Array()
	var dues := PackedFloat32Array()
	var speeds := PackedFloat32Array()
	var thick := PackedInt32Array()
	## How many waves' starts have thrown their notes.
	var noted: int = 0
	## The burst's start (the act's age), its place and half-width (worked out at the use); -INF
	## before it.
	var burst_since: float = -INF
	var burst_x: float = 0.0
	var burst_half: float = 0.0
	## Echo's wave: its start, place and half-width.
	var echo_since: float = -INF
	var echo_x: float = 0.0
	var echo_half: float = 0.0
	## The act's age the fight ended at, or INF.
	var cut: float = INF


const ID: StringName = &"crescendo"
const MOST_WAVES: int = 4
## The waves' least speeds, the share faster each is than the one before at least, their
## half-spans in degrees, and their height each side of the instrument at most.
const SPEEDS: Array[float] = [62.0, 92.0, 125.0, 150.0]
const FASTER: float = 1.15
const HALF_SPANS: Array[float] = [34.0, 44.0, 54.0, 60.0]
const TALL: float = 20.0
## Seconds a wave holds at the target, blinking out.
const HOLD: float = 0.12
## The burst: its floor wave's seconds and half-width without Resonance, and its notes.
const BURST_LIFE: float = 0.4
const BURST_HALF: float = 18.0
const BURST_NOTES: int = 4
## Echo's floor wave's seconds.
const ECHO_LIFE: float = 0.5
## Sparks off each fighter beside the target Resonance struck.
const SPARKS: int = 5


func used(event: SimEvent, ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var waves := Waves.new()
	var source: CharacterSprite = drawer.world().character(event.source_id)
	var facing: float = signf(
		drawer.world().character(event.target_id).position.x - source.position.x
	)
	waves.from = BardDrawer.instrument(source.position, facing if facing != 0.0 else 1.0)
	waves.aim = drawer.middle_of(event.target_id)
	var resonance: AbilityEffect = DrawerEffects.added_by(ability, &"resonance")
	waves.burst_half = BURST_HALF
	if resonance != null:
		waves.burst_half = maxf(BURST_HALF, resonance.radius * World.TILE)
	waves.starts.resize(MOST_WAVES)
	waves.dues.resize(MOST_WAVES)
	waves.speeds.resize(MOST_WAVES)
	waves.thick.resize(MOST_WAVES)
	var plain: AbilityDef = Content.ability(ID)
	var delays: Array[float] = []
	for i: int in plain.effects.size():
		if ability.effects[i].does == AbilityEffect.Does.DAMAGE:
			delays.append(ability.effects[i].delay)
	var fourth: AbilityEffect = DrawerEffects.added_by(ability, &"fortissimo")
	if fourth != null:
		delays.append(fourth.delay)
	var distance: float = maxf(absf(waves.aim.x - waves.from.x), 1.0)
	var last_speed: float = 0.0
	var life: float = 0.0
	for k: int in mini(delays.size(), MOST_WAVES):
		var due: float = delays[k]
		var speed: float = maxf(SPEEDS[k], distance / maxf(due, 0.05))
		speed = maxf(speed, last_speed * FASTER)
		last_speed = speed
		waves.starts[k] = maxf(due - distance / speed, 0.0)
		waves.dues[k] = due
		waves.speeds[k] = speed
		waves.thick[k] = k + 1
		waves.count += 1
		life = maxf(life, due)
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later():
			life = maxf(life, BardLook.last_after(effect))
	var act: ClassDrawer.Act = drawer.begin(&"waves", event, life + ECHO_LIFE + 0.3)
	drawer.keep(act, waves)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if augment == &"deafen" or augment == &"resonance":
		Pulse.add(drawer, event, &"waves", augment, _sound)
	if effect.lands == AbilityEffect.Lands.ALLIES:
		Pulse.add(drawer, event, &"waves", augment, _chord)
		for i: int in drawer.reached_count():
			note_over(drawer.reached(i), event.tick)
		return
	var act: ClassDrawer.Act = drawer.find(&"waves", event.source_id)
	if augment == &"resonance":
		_resonate(act.target if act != null else -1, drawer.reached_count())
		return
	var waves: Waves = drawer.shape_of(act) as Waves if act != null else null
	if waves == null:
		return
	match augment:
		&"echo":
			waves.echo_since = act.age
			waves.echo_x = event.x * World.TILE
			waves.echo_half = event.radius * World.TILE
		&"fortissimo", ID:
			var wave: int = (
				3 if augment == &"fortissimo" else Content.ability(ID).effects.find(effect)
			)
			if wave == waves.count - 1:
				_burst(act, waves, drawer.reached_count())


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var waves: Waves = drawer.shape_of(act) as Waves
	if waves == null:
		return
	if drawer.standing(act.target):
		waves.aim = drawer.middle_of(act.target)
	var rng: RandomNumberGenerator = drawer.rng()
	while waves.noted < waves.count and act.age >= waves.starts[waves.noted]:
		if waves.starts[waves.noted] < waves.cut:
			for i: int in waves.noted + 1:
				var at := Vector2(
					act.from.x + act.facing * rng.randf_range(2.0, 12.0), act.from.y - 24.0
				)
				var way := Vector2(
					act.facing * rng.randf_range(6.0, 18.0), -rng.randf_range(18.0, 28.0)
				)
				drawer.notes().throw(at, way, 1.0, rng.randf() * 6.0, tone())
		waves.noted += 1


## Waves under way, the burst and Echo's wave play out; the waves not begun never begin.
func ending(act: ClassDrawer.Act) -> void:
	var waves: Waves = drawer.shape_of(act) as Waves
	if waves == null:
		return
	waves.cut = act.age
	var done: float = maxf(waves.burst_since + BURST_LIFE, waves.echo_since + ECHO_LIFE)
	for k: int in waves.count:
		if waves.starts[k] <= act.age:
			done = maxf(done, waves.dues[k] + HOLD)
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"upbeat":
		_upbeat(act)
		return
	var waves: Waves = drawer.shape_of(act) as Waves
	if waves == null:
		return
	var distance: float = absf(waves.aim.x - waves.from.x)
	for k: int in waves.count:
		var since: float = act.age - waves.starts[k]
		if since < 0.0 or waves.starts[k] > waves.cut or act.age >= waves.dues[k] + HOLD:
			continue
		var radius: float = minf(4.0 + waves.speeds[k] * since, distance)
		var blink: bool = act.age > waves.dues[k]
		var edge: Color = tone().hot if waves.thick[k] > 1 else tone().colour
		if radius > 9.0:
			for j: int in k:
				var tip := waves.from + Vector2((radius - 6.0 - j * 4.0) * act.facing, 0)
				var h: float = 2.0 + absf(sin(since * 22.0 + j)) * (k + 1)
				drawer.px_line(tip - Vector2.UP * h, tip + Vector2.UP * h, tone().dim)
		arc(
			waves.from,
			radius,
			waves.thick[k],
			HALF_SPANS[k],
			act.facing,
			tone().colour,
			edge,
			TALL,
			blink,
			k
		)
	DrawerEffects.floor_wave(
		drawer, waves.burst_x, act.age - waves.burst_since, BURST_LIFE, waves.burst_half, tone()
	)
	DrawerEffects.floor_wave(
		drawer, waves.echo_x, act.age - waves.echo_since, ECHO_LIFE, waves.echo_half, tone()
	)
	var echo: float = (act.age - waves.echo_since) / ECHO_LIFE
	if echo < 1.0:
		for side: int in [-1, 1]:
			var x: float = waves.echo_x + side * waves.echo_half * DrawerMath.ease_out(echo)
			var p := Vector2(x, drawer.floor_row() - 5)
			arc(p, 7.0 - 5.0 * echo, 1, 65.0, -side, tone().dim, tone().colour, 4)


## The loudest wave reached the target: a floor wave under it and notes thrown up.
func _burst(act: ClassDrawer.Act, waves: Waves, count: int) -> void:
	var feet: Vector2 = Vector2(waves.aim.x, drawer.floor_row())
	for i: int in count:
		if drawer.reached(i) == act.target:
			feet = drawer.reached_at(i)
	waves.burst_since = act.age
	waves.burst_x = feet.x
	throw_notes(Vector2(feet.x, drawer.floor_row() - 12.0), BURST_NOTES, 25.0, 20.0)


## Resonance: sparks off each fighter beside [param target] (-1: none) it struck.
func _resonate(target: int, count: int) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		if drawer.reached(i) == target:
			continue
		var middle: Vector2 = drawer.reached_at(i, true)
		for s: int in SPARKS:
			var way := Vector2(rng.randf_range(-40.0, 40.0), -rng.randf_range(20.0, 60.0))
			drawer.spark(middle, way, tone().hot if s % 2 == 0 else tone().colour, 0.45, 120.0, 0.3)
