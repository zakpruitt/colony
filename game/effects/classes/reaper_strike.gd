extends HeroStrike
## The Reaper's strike: the mist climbs over it until only its eyes are left, rolls to the one it
## strikes, and lets it out beside them with its scythe raised. It chops from above and goes home
## the same way. What it strikes from close by it strikes from a step further back, where its
## scythe comes down on it, and it slides home from there.

const HEAD: StringName = &"head"
const EYES: Array[Vector2] = [Vector2(14, 11), Vector2(17, 11)]
const ARM: StringName = &"arm"
const SHOULDER := Vector2(18, 17)
## The scythe's arc about the shoulder: how far off it is, inside and outside, and from where to
## where it is swept, in degrees.
const RADII: Vector2 = Vector2(22, 25)
const SWEEP: Vector2 = Vector2(-56, 100)
## How far from the middle of the one it strikes it stands as it chops.
const STANDS_OFF: float = 31.0
## How many rows the mist climbs to have all of its robe, and how much of it the mist has when the
## blade and the ribbon go out too, and only its eyes are left.
const ROWS: float = 48.0
const ONLY_EYES: float = 0.8
## On its way there, as shares of the time from the wind-up to the blow: from when to when the mist
## takes it, and from when to when it lets it out again.
const TAKEN: Vector2 = Vector2(0.0, 0.32)
const LET_OUT: Vector2 = Vector2(0.44, 0.78)
## The same on its way home, as shares of that way.
const TAKEN_BACK: Vector2 = Vector2(0.38, 0.6)
const LET_OUT_HOME: Vector2 = Vector2(0.7, 1.0)
## From this many pixels on it goes home in the mist.
const FAR: float = 16.0
## How thick the mist is that rolls, half way.
const THICK: float = 1.25
## The ticks before the blow in which the arc is swept, and after it in which it goes.
const DOWN: float = 1.0
const FADES: float = 3.0
## The figure's swing begins this many ticks before the arc is down.
const EARLY: float = 0.5

## How much of it the mist has, from 0 to 1.
var _gone: float = 0.0
## Where it stands as it chops, from its place, and how much of that way it is now.
var _stands: Vector2 = Vector2.ZERO
var _there: float = 0.0
## The bank of mist that rolls, drawn as the one it stands in is.
var _mist: Node2D
var _misty: ShaderMaterial


func _init() -> void:
	_know_arc(RADII, SWEEP)
	_least_out = 20.0
	_most_back = 13.0
	_swing = {
		&"arm": Vector2(-1.08, 1.3), &"lean": Vector2(-0.12, 0.16), &"shift": Vector2(-2.5, 4.0)
	}


func class_id() -> StringName:
	return &"reaper"


func setup(stage_of: World) -> void:
	super(stage_of)
	_misty = ShaderMaterial.new()
	_misty.shader = CharacterSprite.FLASH_SHADER
	_mist = Node2D.new()
	_mist.name = "Mist"
	_mist.material = _misty
	_mist.show_behind_parent = true
	_mist.visible = false
	_mist.draw.connect(_draw_mist)
	add_child(_mist)


func _falls_on() -> float:
	return lands - EARLY


func _began() -> void:
	var worn: Color = tone().colour.lerp(ReaperCompanion.FOG, ReaperCompanion.FOG_SHARE)
	_misty.set_shader_parameter(ReaperCompanion.COLOUR, worn)


func _borrow(sprite: CharacterSprite) -> void:
	if standing(target):
		var spot := Vector2(foot.x - way * STANDS_OFF, foot.y - hover_of(target))
		_stands = (spot - from).round()
	var share: float = gone_by(began, lands)
	_gone = _hidden_at(share, TAKEN, LET_OUT)
	_there = 1.0 if share > (TAKEN.y + LET_OUT.x) / 2.0 else 0.0
	if now >= lands:
		share = gone_by(lands, home)
		if _stands.length() < FAR:
			_there = 1.0 - smoothstep(TAKEN_BACK.x, 1.0, share)
		else:
			_gone = _hidden_at(share, TAKEN_BACK, LET_OUT_HOME)
			_there = 1.0 if share < (TAKEN_BACK.y + LET_OUT_HOME.x) / 2.0 else 0.0
	if _there > 0.0:
		sprite.loans.move_figure((_stands * _there).round())
	if _gone >= ONLY_EYES:
		sprite.loans.hide_figure()
	elif _gone > 0.0:
		(sprite.companion as ReaperCompanion).climb(_gone * ROWS)


## How much of it the mist has at [param share] of a way, taking it from [param taken]'s x to its y
## and letting it out from [param let_out]'s x to its y.
func _hidden_at(share: float, taken: Vector2, let_out: Vector2) -> float:
	var taking: float = smoothstep(taken.x, taken.y, share)
	return minf(taking, 1.0 - smoothstep(let_out.x, let_out.y, share))


func _place() -> void:
	var turned: float = deg_to_rad(lerpf(SWEEP.x, SWEEP.y, _head()))
	var out := Vector2(sin(turned) * way, -cos(turned)) * RADII.y
	at = on_figure(ARM, SHOULDER) + out
	_roll()


## Puts the mist that rolls where it is by now: on its way there, or on its way home.
func _roll() -> void:
	var rolled: float = clampf(inverse_lerp(TAKEN.x, LET_OUT.y, gone_by(began, lands)), 0.0, 1.0)
	var along: float = smoothstep(0.0, 1.0, rolled)
	if now >= lands and _stands.length() >= FAR:
		rolled = clampf(inverse_lerp(TAKEN_BACK.x, 1.0, gone_by(lands, home)), 0.0, 1.0)
		along = 1.0 - smoothstep(0.0, 1.0, rolled)
	var thick: float = sin(rolled * PI) * THICK
	_mist.visible = thick > 0.0
	if _mist.visible:
		_mist.position = (from + World.FEET_LIFT + _stands * along).round()
		_misty.set_shader_parameter(ReaperCompanion.THICK, thick)
		_misty.set_shader_parameter(ReaperCompanion.FEET, _mist.global_position)
		var sprite: CharacterSprite = _world.character(hero)
		_misty.set_shader_parameter(ReaperCompanion.CLOCK, sprite.companion.clock)


func _draw_mist() -> void:
	_mist.draw_rect(ReaperCompanion.BANK, ReaperCompanion.MARK)


func _end() -> void:
	super()
	_mist.visible = false


## How much of its sweep the arc's head has done.
func _head() -> float:
	return DrawerMath.ease_out(gone_by(lands - DOWN, lands))


func _draw_strike() -> void:
	var worn: DeepglowTone = tone()
	if _gone >= ONLY_EYES:
		for eye: Vector2 in EYES:
			px(on_figure(HEAD, eye), worn.hot)
	elif now >= lands - DOWN:
		smear(on_figure(ARM, SHOULDER), RADII, SWEEP, gone_by(lands, lands + FADES), _head())
