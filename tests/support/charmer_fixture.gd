class_name CharmerFixture
extends HeroCardsFixture
## The fights that the Charmer's own tests watch, and what is seen in them of its snake, of the skin
## it leaves standing and of those the snake has swallowed.

const SEED: int = 407
const SHED: StringName = &"shed_skin"
const SOFTY: StringName = &"big_softy"
const DANCE: StringName = &"snake_dance"
const MEAL: StringName = &"swallowed_whole"
## How far the Charmer steps back out of its skin, in pixels, and how high that stands.
const STEPS_BACK: float = 8.0
const SKIN_TALL: int = 27
## Where the enemies stand as the snake eats the furthest of them, the strongest: the one before
## that beside it, the first out of reach of the blow.
const AT_TABLE: Array[float] = [1.9, 4.4, 6.0]
## The two eyes that look out of a lump are so far apart.
const EYES_APART: int = 4


func before_all() -> void:
	super()
	_of_class(&"charmer", SEED)


## Everybody is hurt, the Rogue the most of the others.
func _make_ready(_ability: StringName) -> void:
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle.heroes[1].health = 400


## Whole again, it has the head of its snake too, and nobody is left in that.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	super(what, slack)
	assert_false(_snake().headless, "%s: with the head of its snake" % what)
	if _battle != null:
		assert_eq(_out_of_sight(), [] as Array[int], "%s: and nobody in it" % what)


## [param who], the Charmer when null, is stunned for [param seconds].
func _stunned(who: Combatant = null, seconds: float = 0.2) -> void:
	_under(AbilityEffect.Status.STUNNED, who if who != null else _fighter(), seconds)
	_play_tick()


## [param who] is under status [param kind] for [param seconds], from one of the Charmer's own side:
## out of its skin no enemy can reach it.
func _under(kind: AbilityEffect.Status, who: Combatant, seconds: float) -> void:
	var effect := AbilityEffect.new()
	effect.does = AbilityEffect.Does.STATUS
	effect.status = kind
	effect.seconds = seconds
	BattleStatuses.apply(_battle, _battle.heroes[1], who, effect, &"")


func _snake() -> CharmerCompanion:
	return _world.character(_user).companion as CharmerCompanion


## The enemies whose figures are not drawn.
func _out_of_sight() -> Array[int]:
	var found: Array[int] = []
	for enemy: Combatant in _battle.monsters.slice(0, 3):
		var sprite: CharacterSprite = _world.character(enemy.id)
		if enemy.is_alive() and not (sprite.get_node(^"Mirror") as Node2D).visible:
			found.append(enemy.id)
	return found


## The place of each pair of eyes that looks out of the snake as [param drawn] has it: two columns
## of white, black between them.
func _lumps(drawn: Dictionary[Vector2i, Color]) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for at: Vector2i in drawn:
		var looks: bool = true
		for x: int in EYES_APART + 1:
			for y: int in 2:
				var eye: bool = x == 0 or x == EYES_APART
				var colour: Color = drawn.get(at + Vector2i(x, y), Color.TRANSPARENT)
				looks = looks and (colour == Color.WHITE) == eye and colour.a > 0.0
		if looks:
			found.append(at + Vector2i(EYES_APART / 2, 0))
	return found


## What lies behind the figures is none of what is seen on them.
func _over_figures() -> Dictionary[Vector2i, Color]:
	var behind := _drawer().get_node(^"Behind") as CanvasItem
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## What is seen behind the figures alone, where nothing before them covers it.
func _behind_figures() -> Dictionary[Vector2i, Color]:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for at: Vector2i in await _over_figures():
		drawn.erase(at)
	return drawn


## The box of what stands where the Charmer does in the fight, from [param low] to [param high]
## pixels over the floor.
func _over_it(low: int, high: int) -> Rect2i:
	var feet := Vector2i(_feet_of(_user))
	return Rect2i(feet.x - 9, feet.y - high, 19, high - low)


## How many pixels of [param drawn] over the Charmer's place are those of an outline.
func _tall(drawn: Dictionary[Vector2i, Color]) -> int:
	var top: int = 0
	for at: Vector2i in _only(drawn, _over_it(0, 50), [_tone().colour, _tone().hot]):
		top = maxi(top, int(_feet_of(_user).y) - at.y)
	return top
