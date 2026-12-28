class_name ClockmakerPoses
extends RefCounted
## How each fighter stood in its last blow: drawn back, in the frame the blow is told, and struck
## out, a moment later. Kept for the fight from its events, an ordinary strike's (a shot's as it is
## let go) and an ability's alike, for the ghosts that do that blow again. It reads the sprites and
## changes nothing.

## Real seconds from a blow to the pose struck out, held by then
## ([constant CharacterSprite.STRIKE_TIME]).
const OUT_AFTER: float = 0.08


## One fighter's.
class LastBlow:
	extends RefCounted
	var back := ClockmakerPose.new()
	var out := ClockmakerPose.new()
	## Which way it faced, whom it struck, and whether it struck from afar.
	var facing: float = 1.0
	var struck: int = -1
	var far: bool = false
	## Real seconds until it stands struck out; below 0 once it has.
	var wait: float = -1.0
	## How many blows it has struck in this fight.
	var count: int = 0


## One fighter's figure: its parts, and the sprite they are of, by its instance. A sprite made
## again under the same id is another one.
class Figure:
	extends RefCounted
	var sprite: int = 0
	var parts: Array[Sprite2D] = []


var _world: World
var _blows: Dictionary[int, LastBlow] = {}
## Each fighter's, looked through once a fight.
var _figures: Dictionary[int, Figure] = {}


func _init(stage: World) -> void:
	_world = stage


## The last blow of fighter [param id] in this fight, or null.
func of(id: int) -> LastBlow:
	return _blows.get(id, null)


## Notes the blow [param event] tells of, if it is one a fighter struck itself, there and then.
func hear(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.ENCOUNTER_STARTED:
			clear()
		SimEvent.Kind.PROJECTILE_LAUNCHED:
			_note(event, true)
		SimEvent.Kind.HIT, SimEvent.Kind.BLOW_WAITS:
			var own: bool = event.status < 0 and not event.later and not event.has_waited()
			if own and not (event.is_ordinary() and _shoots(event.source_id)):
				_note(event, false)


## Moves on by [param delta] real seconds: who struck a moment ago stands struck out.
func advance(delta: float) -> void:
	for id: int in _blows:
		var blow: LastBlow = _blows[id]
		if blow.wait < 0.0:
			continue
		blow.wait -= delta
		if blow.wait < 0.0:
			_take(blow.out, id)


func clear() -> void:
	_blows.clear()
	_figures.clear()


func _note(event: SimEvent, far: bool) -> void:
	var id: int = event.source_id
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null or sprite.is_dead():
		return
	var blow: LastBlow = _blows.get(id, null)
	if blow == null:
		blow = LastBlow.new()
		_blows[id] = blow
	blow.facing = sprite.seat.facing
	blow.struck = event.target_id
	blow.far = far
	blow.wait = OUT_AFTER
	blow.count += 1
	_take(blow.back, id)
	_take(blow.out, id)


func _take(pose: ClockmakerPose, id: int) -> void:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return
	var figure: Figure = _figures.get(id, null)
	if figure == null or figure.sprite != sprite.get_instance_id():
		figure = Figure.new()
		figure.sprite = sprite.get_instance_id()
		figure.parts = SpriteBounds.parts_of(sprite)
		_figures[id] = figure
	pose.take(figure.parts, sprite.global_position)


## True for a fighter whose ordinary strike is a shot.
func _shoots(id: int) -> bool:
	var battle: Battle = _world.simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	return fighter != null and fighter.attack_range > Battle.MELEE_REACH
