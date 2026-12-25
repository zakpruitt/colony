class_name QuakeLook
extends GuardianLook
## Quake: a crack runs along the floor from the Colossus through every hero, light in it, dust
## rising along it. The camera shakes for as long as the stun it leaves lasts, or once when it
## stuns nobody. As the fight ends it shakes no more and the crack closes.

const SHAKE: float = 4.0
## Pixels the crack runs past the furthest hero, and the least it runs.
const PAST: float = 26.0
const LEAST: float = 70.0


class Crack:
	extends FxMove

	const RUN: float = 0.22
	const CLOSES: float = 0.3
	## The least it stays open.
	const OPEN: float = 0.7
	## Pixels a stretch of it runs before it turns, and how far it strays up and down the floor.
	const STRETCH: int = 7
	const STRAY: float = 2.0
	## The light running along inside it: pixels a second, how often a run comes and how long it is.
	const GLOW_RUNS: float = 60.0
	const GLOW_EVERY: int = 12
	const GLOW_LONG: int = 7
	const DUSTS: int = 20
	const DUST_SECONDS: float = 0.7
	const DUST_RISE: float = 24.0
	## The shake kept up while it lasts.
	const TREMOR: float = 2.4

	## Seconds the camera goes on shaking.
	var tremor: float = 0.0
	## How far it runs to the left and to the right, in pixels.
	var arms: Vector2 = Vector2.ZERO

	## The age it was made to close at, if that comes before its own time to.
	var _closed_at: float = INF
	var _light: DeepglowTone
	var _dusts: PackedColorArray = []
	var _camera: WorldCamera
	var _rng := RandomNumberGenerator.new()
	## The row each stretch turns at, and how long the branch there is (0 for none, below 0 up).
	var _rows: PackedFloat32Array = []
	var _branches: PackedFloat32Array = []

	func open(at: Vector2, light: DeepglowTone, ramp: PackedColorArray) -> void:
		position = at
		_light = light
		_dusts = [ramp[6], ramp[5], ramp[7]]
		lie_low()
		_rng.seed = 307

	## It runs on to [param x], in world pixels, if it did not reach so far.
	func reach_to(x: float) -> void:
		var away: float = absf(x - position.x)
		if x < position.x:
			arms.x = maxf(arms.x, away)
		else:
			arms.y = maxf(arms.y, away)
		while _rows.size() < ceili(away / STRETCH) + 1:
			var i: int = _rows.size()
			_rows.append(1.0 + roundf(_rng.randf_range(-STRAY, STRAY)))
			var branch: float = _rng.randf_range(3.0, 7.0)
			_branches.append(branch * (1.0 if i % 4 == 1 else -1.0) if i % 2 == 1 else 0.0)

	## The camera shakes through [param camera] for [param seconds].
	func shake_for(camera: WorldCamera, seconds: float) -> void:
		_camera = camera
		tremor = maxf(tremor, seconds)

	## It shakes no more and closes from now on.
	func close() -> void:
		_closed_at = minf(_closed_at, age)

	## Its age as it begins to close.
	func _open_until() -> float:
		return minf(maxf(tremor, OPEN), _closed_at)

	func advance(delta: float) -> bool:
		age += delta
		if age < minf(tremor, _closed_at) and _camera != null:
			_camera.shake(TREMOR)
		queue_redraw()
		return age < _open_until() + CLOSES

	func _draw() -> void:
		_begin_draw()
		_draw_arm(-1.0, arms.x)
		_draw_arm(1.0, arms.y)

	## The crack and its dust, [param length] pixels toward [param way].
	func _draw_arm(way: float, length: float) -> void:
		if length <= 0.0:
			return
		var far: float = length * DrawerMath.ease_out(age / RUN)
		var left: float = _open_until() + CLOSES - age
		var open_by: float = clampf(left / CLOSES, 0.0, 1.0)
		for i: int in _rows.size() - 1:
			var from: float = i * STRETCH
			if from >= far:
				break
			var wide: float = lerpf(4.0, 2.0, from / length) * open_by
			_stretch(way, i, from, minf(STRETCH, far - from), wide)
		for i: int in DUSTS:
			var place: float = fposmod(i * 0.618034, 1.0) * length
			if place > far:
				continue
			var run: float = fposmod(age / DUST_SECONDS + i * 0.381966, 1.0)
			if run > age / DUST_SECONDS or age - run * DUST_SECONDS > _open_until():
				continue  # not risen yet, or it would have risen after the shaking
			var size: float = roundf(lerpf(5.0, 1.0, run))
			var at := Vector2(
				way * place + sin(i * 2.3) * 4.0 * run,
				-DUST_RISE * run * (0.5 + 0.5 * fposmod(i * 0.7, 1.0))
			)
			var colour: Color = _dusts[i % _dusts.size()]
			_block(at - Vector2(size, size) / 2.0, Vector2(size, maxf(size - 1.0, 1.0)), colour)

	## The [param i]th stretch toward [param way], [param long] pixels of it drawn,
	## [param wide] pixels open: light at its lips and running along the black inside it, and its
	## branch.
	func _stretch(way: float, i: int, from: float, long: float, wide: float) -> void:
		for x: int in int(long):
			var row: float = roundf(lerpf(_rows[i], _rows[i + 1], float(x) / STRETCH))
			var at := Vector2(way * (from + x), row - floorf(wide / 2.0))
			_block(at + Vector2(0, -1), Vector2(1.0, roundf(wide) + 2.0), _light.dim)
			if wide >= 1.0:
				_block(at, Vector2(1.0, roundf(wide)), Color.BLACK)
			if wide >= 2.0 and int(from + x + age * GLOW_RUNS) % GLOW_EVERY < GLOW_LONG:
				_block(at + Vector2(0, roundf(wide) - 1.0), Vector2.ONE, _light.colour)
		var branch: float = _branches[i]
		if branch != 0.0 and long >= STRETCH and wide >= 1.0:
			var down: float = signf(branch)
			for j: int in int(absf(branch)):
				var at := Vector2(way * (from + j * 1.5), _rows[i] + down * (1.0 + floorf(j * 0.5)))
				_block(at, Vector2(2, 1), _light.colour if j < 3 else _light.dim)


var _crack: Crack


func fight_over() -> void:
	super()
	if _holds(_crack):
		_crack.close()


func _land(sprite: CharacterSprite) -> void:
	var ramp: PackedColorArray = Deepglow.ramp(_world.simulation.expedition.place)
	_crack = Crack.new()
	_crack.open(sprite.position, _light, ramp)
	_show_landing(_crack, "QuakeCrack")
	_world.camera.shake(SHAKE)


func _strike(hero_id: int) -> void:
	var hero: CharacterSprite = _world.character(hero_id)
	if hero == null or not _holds(_crack):
		return
	var from: float = _crack.position.x
	var way: float = -1.0 if hero.position.x < from else 1.0
	_crack.reach_to(from + way * maxf(absf(hero.position.x - from) + PAST, LEAST))


func _leave(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.STUNNED and _holds(_crack):
		_crack.shake_for(_world.camera, GamePace.real_of_ticks(event.amount))
