class_name RoyalSlamLook
extends GuardianLook
## Royal Slam: the King comes down and a hard ring bursts out along the floor, past everyone it
## strikes; stones jump from it, each hero struck is thrown up and lands, and the camera shakes
## once.

const SHAKE: float = 5.0
## How far the ring runs past the furthest hero it strikes, and the least it runs.
const PAST: float = 18.0
const LEAST: float = 52.0


## The ring, the flash under the King and the stones.
class Burst:
	extends FxMove

	const LIFE: float = 0.55
	const RUN: float = 0.34
	const FLAT: float = 0.2
	const FROM: float = 14.0
	const STONES: int = 18
	const STONE_FALL: float = 420.0
	const FLASH: float = 0.1

	var reach: float = LEAST
	var _light: DeepglowTone
	var _earth: Color

	func burst(at: Vector2, light: DeepglowTone, earth: Color) -> void:
		position = at
		_light = light
		_earth = earth
		lie_low()

	func advance(delta: float) -> bool:
		age += delta
		queue_redraw()
		return age < LIFE

	func _draw() -> void:
		_begin_draw()
		if age < FLASH:
			_pool(Vector2.ZERO, FROM * 2.4, FROM * 0.5, Color.WHITE)
		var run: float = DrawerMath.ease_out(age / RUN)
		var across: float = lerpf(FROM, reach, run)
		var going: bool = age > RUN
		if not (going and DrawerMath.blinked(age)):
			var thick: float = lerpf(7.0, 2.0, run)
			_ring(Vector2.ZERO, across, across * FLAT, thick, _light.colour)
			_ring(Vector2.ZERO, across, across * FLAT, thick * 0.5, _light.hot)
			if across > FROM * 2.0:
				_ring(Vector2.ZERO, across * 0.7, across * 0.7 * FLAT, 1.0, _light.dim)
		for i: int in STONES:
			var way: float = -1.0 if i % 2 == 0 else 1.0
			var share: float = fposmod(i * 0.618034, 1.0)
			var start: float = lerpf(FROM * 0.6, reach * 0.8, share)
			var since: float = age - RUN * share * 0.6
			if since < 0.0:
				continue
			var up: float = lerpf(130.0, 60.0, share) * since - STONE_FALL * since * since / 2.0
			if up < 0.0:
				continue
			var at := Vector2(way * (start + 50.0 * since), -up)
			var size: float = 3.0 if i % 3 == 0 else 2.0
			_block(at, Vector2(size, size), _light.colour if i % 4 == 0 else _earth)


var _burst: Burst


func _land(sprite: CharacterSprite) -> void:
	_burst = Burst.new()
	_burst.burst(sprite.position, _light, Deepglow.ramp(_world.simulation.expedition.place)[6])
	_show_landing(_burst, "SlamBurst")
	_world.camera.shake(SHAKE)


func _strike(hero_id: int) -> void:
	var hero: CharacterSprite = _world.character(hero_id)
	if hero != null:
		if _world.fx.has(_burst):
			var away: float = absf(hero.position.x - _burst.position.x)
			_burst.reach = maxf(_burst.reach, away + PAST)
		hero.play_move(CharacterMoves.KNOCK, 0.0, 0.0, GamePace.RATE)
