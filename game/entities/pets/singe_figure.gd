class_name SingeFigure
extends PetFigure
## Singe, a spark with legs: it scurries as it goes, turns about at rest and spits a spark, sits
## by the fire, and darts forward as it sends its spark.

## Seconds each leg stays down as it scurries.
const STEP_SECONDS: float = 0.07
## How far it darts forward as it helps, in pixels.
const DART: float = 6.0
## Its habit: turned about until TURN_UNTIL seconds in, then spitting until SPIT_UNTIL.
const HABIT_SECONDS: float = 1.3
const TURN_UNTIL: float = 0.7
const SPIT_UNTIL: float = 1.0
## Where the spark leaves its mouth, from its feet, and how it flies.
const MOUTH: Vector2 = Vector2(5.0, -6.0)
const SPARK_SPEED: Vector2 = Vector2(45.0, -35.0)
const SPARK_FALL: float = 140.0
const SPARK_LIFE: float = 0.45

## True once the habit playing has spat its spark.
var _spat: bool = false


func _habit_length() -> float:
	return HABIT_SECONDS


func _habit_begun() -> void:
	_spat = false


func _pose() -> void:
	var helping: float = _helping()
	var habit: float = _resting_in()
	if helping >= 0.0:
		_show(&"step", Vector2(sin(helping * PI) * DART, 0.0))
	elif sitting:
		_show(&"sit", Vector2.ZERO)
	elif _going():
		var leg: int = floori(_time() / STEP_SECONDS) % 2
		_show(&"step" if leg == 1 else &"stand", Vector2(0.0, -float(leg)))
	elif habit >= 0.0 and habit < TURN_UNTIL:
		_drawn_facing = -_drawn_facing
		_show(&"stand", Vector2.ZERO)
	elif habit >= TURN_UNTIL and habit < SPIT_UNTIL:
		_show(&"spit", Vector2.ZERO)
		_spit()
	else:
		_show(&"stand", Vector2.ZERO)


## Spits one spark from its mouth, once a habit.
func _spit() -> void:
	if _spat:
		return
	_spat = true
	if fx == null:
		return
	var spark := FxParticle.new()
	spark.kind = &"pet_habit"
	spark.color = Deepglow.of_pet(pet_id).hot
	spark.velocity = Vector2(SPARK_SPEED.x * _drawn_facing, SPARK_SPEED.y)
	spark.gravity = SPARK_FALL
	spark.life = SPARK_LIFE
	if fx.add(spark, PetEffects.BUDGET):
		spark.start(_at(MOUTH))
