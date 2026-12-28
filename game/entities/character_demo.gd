class_name CharacterDemo
extends Node2D
## Shows the whole cast (the heroes, every monster and the guardians) cycling together
## through idle, walk, melee attack, ranged attack, hit and death, then reappearing: heroes
## facing right, monsters facing left, at 2x with their names, and once more below at their real
## size. The guardians stand at the end of the monster rows at
## their real size, which is already as big as a large monster at 2x.
## The heroes are the classes that have a figure of their own ([method heroes]); of more than a row
## of them, each cycle shows the next.
## Each hero trails its ribbon ([HeroCloth]), drawn at its figure's size, so they all show
## side by side as they stand, walk, strike and fall, and each wears its class's moving material
## ([HeroMaterial]) in its own pixels, the zoomed ones' twice the size. Each blinks, and the
## Tinker's drone hovers beside it with its blades spinning and its pack lamp blinking
## ([HeroLife]). Each shows its class's idle extras ([HeroSparks]): the Knight's glint and sparks,
## the Mage's stars, the Bard's notes and the rest, at its figure's size.
## At the top left, one more knight plays every move of [constant AbilityDef.MOVES] in
## turn, its name under it, in a loop of its own.
## Run: python tools/dev.py shot --scene=res://game/entities/character_demo.tscn --name=cast
##      --seconds=0.7 --count=10
## The cycle is timed so those ten shots catch a wind-up, its strike, and the white flash of a hit;
## ten more show the next row of heroes.

## Every monster, by the depth it first appears at: the loam band's on the first row, the deeper
## bands' on the second.
const MONSTERS: Array[StringName] = [
	&"slime",
	&"cave_bat",
	&"skeleton",
	&"spider",
	&"goblin",
	&"ogre",
	&"mud_golem",
	&"fire_imp",
	&"clay_hound",
	&"ghoul",
	&"crystal_beetle",
	&"wraith",
	&"deep_horror",
]
## The guardians, by the depth they guard. Shown at real size only.
const GUARDIANS: Array[StringName] = [&"slime_king", &"clay_colossus", &"bone_lord", &"deep_maw"]
## How many zoomed heroes stand in the row at once, and monsters on each of theirs.
const HEROES_PER_ROW: int = 8
const MONSTERS_PER_ROW: int = 9
## Seconds for one whole cycle of the animations.
const CYCLE_SECONDS: float = 7.0
## Seconds into the cycle at which each animation starts.
const TIMELINE: Array[Array] = [
	[0.0, &"idle"],
	[1.0, &"walk"],
	[2.45, &"melee attack"],
	[3.85, &"ranged attack"],
	[5.57, &"hit"],
	[6.1, &"death"],
	[6.7, &"reappear"],
]
## Seconds an attack winds up for.
const WINDUP_SECONDS: float = 0.9
## How much bigger than real size the named rows are drawn.
const ZOOM: float = 2.0
## Where each row's floor is, and how far apart its characters stand, in screen pixels.
const HERO_FLOOR: float = 84.0
const MONSTER_FLOORS: Array[float] = [174.0, 264.0]
const REAL_SIZE_FLOOR: float = 344.0
## The first zoomed hero's place across, clear of the knight playing every move at the left.
const HERO_LEFT: float = 132.0
const HERO_SPACING: float = 66.0
const MONSTER_SPACING: float = 70.0
const REAL_SIZE_SPACING: float = 30.0
const FONT_SIZE: int = 8
const SCREEN: Vector2 = Vector2(640, 360)

## The moves the mover plays, in turn; seconds each has (its blow falls MOVE_LEAD into
## it); the mover's class, where it stands and its size.
const MOVES: Array[StringName] = AbilityDef.MOVES
const MOVE_SECONDS: float = 1.3
const MOVE_LEAD: float = 0.5
const MOVER: StringName = &"knight"
const MOVER_SPOT: Vector2 = Vector2(60, 84)

var _clock: float = 0.0
## The heroes standing now, which row of all of them they are, and the names under the cast.
var _heroes: Array[StringName] = []
var _hero_row: int = -1
var _names: Array[Label] = []
var _cast: Array[CharacterSprite] = []
var _real_size: Array[CharacterSprite] = []
var _stage: Node2D
var _phase_label: Label
## The knight playing every move, its label, and its own clock.
var _mover: CharacterSprite
var _move_label: Label
var _move_clock: float = -1.0


## Every class drawn as itself: those a new game starts with, then the others.
static func heroes() -> Array[StringName]:
	var own: Array[StringName] = Content.hero_class_ids().filter(
		func(id: StringName) -> bool: return Content.hero_class(id).look() == id
	)
	var starts: Callable = func(id: StringName) -> bool: return Party.STARTING_CLASSES.has(id)
	var others: Callable = func(id: StringName) -> bool: return not Party.STARTING_CLASSES.has(id)
	return own.filter(starts) + own.filter(others)


## Seconds the whole loop of moves takes: one slot for each move of the set.
static func moves_cycle() -> float:
	return MOVE_SECONDS * MOVES.size()


func _ready() -> void:
	var background := ColorRect.new()
	background.color = UiColours.colour(UiColours.FILL)
	background.size = SCREEN
	add_child(background)
	for floor_y: float in [HERO_FLOOR] + MONSTER_FLOORS + [REAL_SIZE_FLOOR]:
		var ground := ColorRect.new()
		ground.color = UiColours.colour(UiColours.EDGE)
		ground.position = Vector2(0, floor_y)
		ground.size = Vector2(SCREEN.x, 2 if floor_y == REAL_SIZE_FLOOR else 3)
		add_child(ground)
	_phase_label = _label("", Vector2(8, 6))
	_phase_label.add_theme_color_override("font_color", UiColours.colour(UiColours.GOLD))
	_stage = Node2D.new()
	_stage.name = "Stage"
	add_child(_stage)
	_label("real size", Vector2(8, REAL_SIZE_FLOOR - 52))
	_mover = CharacterSprite.for_hero(MOVER)
	_mover.name = "Mover"
	_mover.position = MOVER_SPOT
	_mover.scale = Vector2(ZOOM, ZOOM)
	HeroMaterial.scale_to(_mover, ZOOM)
	_zoom_sparks(_mover)
	add_child(_mover)
	_move_label = _label("", MOVER_SPOT + Vector2(-40, 5))
	_move_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_move_label.size = Vector2(80, 10)
	_move_label.add_theme_color_override("font_color", UiColours.colour(UiColours.GOLD))
	_run_event(&"reappear")
	_run_event(&"idle")


func _process(delta: float) -> void:
	advance(delta)


## Moves the demo's cycle on by [param delta] seconds, starting each animation when its time
## comes. The characters animate themselves each frame.
func advance(delta: float) -> void:
	_advance_moves(delta)
	var from: float = _clock
	_clock += delta
	if _clock < CYCLE_SECONDS:
		_run_events_between(from, _clock)
		return
	_run_events_between(from, CYCLE_SECONDS)
	_clock = fposmod(_clock, CYCLE_SECONDS)
	_run_events_between(-1.0, _clock)


## The knight that plays every move.
func mover() -> CharacterSprite:
	return _mover


## The label naming the move it plays.
func move_label() -> Label:
	return _move_label


## Starts the next move of the mover's loop when its time comes. The mover animates itself.
func _advance_moves(delta: float) -> void:
	var before: int = floori(_move_clock / MOVE_SECONDS) if _move_clock >= 0.0 else -1
	_move_clock = fposmod(maxf(_move_clock, 0.0) + delta, moves_cycle())
	var now: int = floori(_move_clock / MOVE_SECONDS)
	if now == before:
		return
	var move: StringName = MOVES[now % MOVES.size()]
	_mover.play_move(move, MOVE_LEAD)
	_move_label.text = "move: %s" % String(move).replace("_", " ")


## The characters in the named rows: the heroes, then every monster.
func characters() -> Array[CharacterSprite]:
	return _cast


func _run_events_between(after: float, up_to: float) -> void:
	for event: Array in TIMELINE:
		var at: float = event[0]
		if at > after and at <= up_to:
			var name_of_event: StringName = event[1]
			_run_event(name_of_event)


func _run_event(event: StringName) -> void:
	_phase_label.text = "cast: %s" % event
	if event == &"reappear":
		_rebuild()
		return
	for character: CharacterSprite in _cast + _real_size:
		match event:
			&"idle":
				character.play_idle()
			&"walk":
				character.play_walk()
			&"melee attack":
				character.play_idle()
				character.play_attack(WINDUP_SECONDS, false)
			&"ranged attack":
				character.play_attack(WINDUP_SECONDS, true)
			&"hit":
				character.play_hit()
			&"death":
				character.play_death()


## The cast stands afresh, with the next row of heroes.
func _rebuild() -> void:
	for character: CharacterSprite in _cast + _real_size:
		character.queue_free()
	_cast.clear()
	_real_size.clear()
	var all: Array[StringName] = heroes()
	_hero_row = (_hero_row + 1) % ceili(float(all.size()) / HEROES_PER_ROW)
	_heroes = all.slice(_hero_row * HEROES_PER_ROW, (_hero_row + 1) * HEROES_PER_ROW)
	_name_cast()
	var ids: Array[StringName] = _cast_ids()
	for index: int in ids.size():
		var id: StringName = ids[index]
		var hero: bool = index < _heroes.size()
		var zoomed: CharacterSprite = _make(id, hero)
		zoomed.position = _zoomed_spot(index)
		_cast.append(zoomed)
		if GUARDIANS.has(id):
			continue
		zoomed.scale = Vector2(ZOOM, ZOOM)
		HeroMaterial.scale_to(zoomed, ZOOM)
		_zoom_sparks(zoomed)
		var real: CharacterSprite = _make(id, hero)
		real.position = Vector2(_real_size_left() + index * REAL_SIZE_SPACING, REAL_SIZE_FLOOR)
		_real_size.append(real)


## Draws the material of [param sprite]'s extras at the zoomed size, as its figure's is.
static func _zoom_sparks(sprite: CharacterSprite) -> void:
	for child: Node in sprite.get_children():
		if child is HeroSparks:
			var look: ShaderMaterial = (child as HeroSparks).material as ShaderMaterial
			look.set_shader_parameter(HeroMaterial.PIXEL, ZOOM)


func _make(id: StringName, hero: bool) -> CharacterSprite:
	var character: CharacterSprite = (
		CharacterSprite.for_hero(id) if hero else CharacterSprite.for_monster(id)
	)
	character.set_facing(1 if hero else -1)
	_stage.add_child(character)
	return character


func _name_cast() -> void:
	for label: Label in _names:
		label.queue_free()
	_names.clear()
	var ids: Array[StringName] = _cast_ids()
	for index: int in ids.size():
		var spacing: float = HERO_SPACING if index < _heroes.size() else MONSTER_SPACING
		var label: Label = _label(String(ids[index]).replace("_", " "), Vector2.ZERO)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size = Vector2(spacing, 10)
		label.position = _zoomed_spot(index) + Vector2(-spacing / 2.0, 5)
		_names.append(label)


## The heroes standing now, then the monsters, then the guardians.
func _cast_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.append_array(_heroes)
	ids.append_array(MONSTERS)
	ids.append_array(GUARDIANS)
	return ids


## Where the zoomed character [param index] stands: heroes on the top floor, monsters on the
## floors below, MONSTERS_PER_ROW to a row.
func _zoomed_spot(index: int) -> Vector2:
	if index < _heroes.size():
		return Vector2(roundf(HERO_LEFT + index * HERO_SPACING), HERO_FLOOR)
	var monster: int = index - _heroes.size()
	var row: int = monster / MONSTERS_PER_ROW
	var column: int = monster % MONSTERS_PER_ROW
	var in_row: int = mini(
		MONSTERS_PER_ROW, MONSTERS.size() + GUARDIANS.size() - row * MONSTERS_PER_ROW
	)
	var monsters_left: float = (SCREEN.x - (in_row - 1) * MONSTER_SPACING) / 2.0
	return Vector2(roundf(monsters_left + column * MONSTER_SPACING), MONSTER_FLOORS[row])


func _real_size_left() -> float:
	return roundf((SCREEN.x - (_heroes.size() + MONSTERS.size() - 1) * REAL_SIZE_SPACING) / 2.0)


func _label(text: String, at: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", UiColours.colour(UiColours.BONE))
	add_child(label)
	return label
