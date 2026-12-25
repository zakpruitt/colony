class_name FxGuardianWave
extends RefCounted
## One wave of a guardian's burst: where, how many pieces and in which colours. [CombatEffects]
## calls [method burst] when it is due.

var count: int = 0
var index: int = 0
var middle: Vector2 = Vector2.ZERO
var feet_y: float = 0.0
var reach: Vector2 = Vector2.ONE
var colors: PackedColorArray = []
## A Deepglow guardian's area: a share of its pieces in the area's light, its puff in the area's
## dim and a ring of its light to [member width]; null for a guardian that is not.
var area: HitColours.Kit
var width: float = 0.0


## One wave: the first bursts out from the middle in every direction, the second from points
## across the body, the last rises from it in slow embers. Each opens with a flash and a puff,
## and a Deepglow guardian's with a ring of the area's light.
func burst(fx: CombatEffects, rng: RandomNumberGenerator, spark: Texture2D) -> void:
	var from: Vector2 = middle
	if index == 1:
		from += Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.3)) * reach
	from = from.round()
	var flash_size: int = 36 - 10 * mini(index, 2)
	var flash: FxParticle = fx.new_particle(&"flash", CombatEffects.GUARDIAN_ALLOWANCE)
	if flash != null:
		flash.shape = FxParticle.Shape.PUFF
		flash.color = UiColours.colour(UiColours.WHITE)
		if index > 0:
			flash.color = area.colour if area != null else UiColours.colour(UiColours.GOLD)
		flash.size = flash_size
		flash.life = 0.18
		flash.start(from)
	var ring: FxParticle = fx.new_particle(&"flash", CombatEffects.GUARDIAN_ALLOWANCE)
	if ring != null:
		ring.shape = FxParticle.Shape.PUFF
		ring.color = area.dim if area != null else colors[0]
		ring.size = flash_size + 12
		ring.life = 0.26
		ring.start(from)
	if area != null:
		fx.open_ring(middle, area.colour, width)
	for i: int in count:
		var bit: FxParticle = fx.new_particle(&"guardian", CombatEffects.GUARDIAN_ALLOWANCE)
		if bit == null:
			break
		bit.color = colors[rng.randi_range(0, colors.size() - 1)]
		if area != null and i % CombatEffects.AREA_EVERY == 0:
			bit.color = area.hot if i % (2 * CombatEffects.AREA_EVERY) == 0 else area.colour
		bit.floor_y = feet_y
		var at: Vector2 = from
		match index:
			0:
				var angle: float = TAU * (i + rng.randf_range(0.0, 0.8)) / count
				var speed: float = rng.randf_range(120.0, 280.0)
				bit.velocity = Vector2(cos(angle), sin(angle) * 0.8 - 0.35) * speed
				bit.gravity = CombatEffects.GUARDIAN_GRAVITY
				bit.drag = 1.2
				bit.size = rng.randi_range(3, 5)
				bit.bounce = 0.4
				bit.life = rng.randf_range(0.8, 1.15)
			1:
				var spot := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
				at = middle + spot * reach
				var angle: float = rng.randf_range(PI * 1.05, PI * 1.95)
				bit.velocity = Vector2(cos(angle), sin(angle)) * rng.randf_range(80.0, 200.0)
				bit.gravity = CombatEffects.GUARDIAN_GRAVITY
				bit.size = rng.randi_range(2, 4)
				bit.bounce = 0.35
				bit.life = rng.randf_range(0.7, 1.0)
			_:
				at = middle + Vector2(rng.randf_range(-1.0, 1.0) * reach.x, 0.0)
				bit.velocity = Vector2(rng.randf_range(-20.0, 20.0), rng.randf_range(-90.0, -40.0))
				bit.gravity = -30.0
				bit.size = rng.randi_range(2, 3)
				bit.texture = spark if i % 3 == 0 else null
				bit.life = rng.randf_range(0.8, 1.2)
		bit.start(at.round())
