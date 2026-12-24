class_name GraveChillLook
extends GuardianLook
## Grave Chill: a pale shaft falls on each hero struck and stands behind it a moment, frost
## breaking along the floor where it lands, and frost hangs on the hero for as long as it is
## weakened.


class Shaft:
	extends FxMove

	const LIFE: float = 0.7
	const FALLS: float = 0.09
	const STANDS: float = 0.38
	const TALL: float = 76.0
	const WIDE: float = 9.0
	const SHARDS: int = 7
	## Flecks sinking down it, and how many times a second each does.
	const FLECKS: int = 8
	const FLECK_RATE: float = 1.8

	var hero_id: int = -1
	var _world: World
	var _light: DeepglowTone

	func fall(world: World, hero: int, light: DeepglowTone) -> void:
		_world = world
		hero_id = hero
		_light = light
		lie_low()
		position = world.character(hero).position

	func advance(delta: float) -> bool:
		age += delta
		var sprite: CharacterSprite = _world.character(hero_id)
		if sprite != null:
			position = sprite.position
		queue_redraw()
		return age < LIFE

	func _draw() -> void:
		_begin_draw()
		var foot: float = TALL * (1.0 - clampf(age / FALLS, 0.0, 1.0))
		var thin: float = 1.0 - clampf((age - STANDS) / (LIFE - STANDS), 0.0, 1.0)
		var wide: float = roundf(WIDE * thin / 2.0) * 2.0 + 1.0
		var tall: float = TALL - foot
		if wide > 1.0:
			_column(wide, tall, _light.colour)
			_column(wide - 2.0, tall, _light.dim)
		_column(1.0, tall, _light.hot)
		for i: int in FLECKS:
			var run: float = fposmod(age * FLECK_RATE + i * 0.381966, 1.0)
			var x: float = (fposmod(i * 0.618034, 1.0) - 0.5) * (WIDE + 8.0)
			if run * TALL < tall:
				_block(Vector2(x, -TALL * (1.0 - run)), Vector2(1, 2), _light.hot)
		if foot > 0.0:
			return
		var spread: float = DrawerMath.ease_out((age - FALLS) / 0.2)
		_ring(Vector2.ZERO, 15.0 * spread, 3.0 * spread, 1.0, Color(_light.colour, maxf(thin, 0.2)))
		for i: int in SHARDS:
			var side: float = (i - (SHARDS - 1) / 2.0) * 4.0
			var high: float = (9.0 - absf(side) * 0.3) * spread * thin
			_block(Vector2(side - 1.0, -high * 0.5), Vector2(3.0, high * 0.5 + 1.0), _light.colour)
			_block(Vector2(side, -high), Vector2(1.0, high + 1.0), _light.hot)

	func _column(wide: float, tall: float, colour: Color) -> void:
		_block(Vector2(-floorf(wide / 2.0), -TALL), Vector2(wide, tall), colour)


func _strike(hero_id: int) -> void:
	if _world.character(hero_id) == null:
		return
	var shaft := Shaft.new()
	shaft.fall(_world, hero_id, _light)
	_show_landing(shaft, "ChillShaft")


func _leave(event: SimEvent) -> void:
	_hang(event, FxCling.Kind.FROST, PackedColorArray([_light.colour, Color.WHITE]))
