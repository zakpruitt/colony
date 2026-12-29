extends HeroStrike
## The Reaper's strike: the mist climbs over it until only its eyes are left, rolls to the one it
## strikes, and lets it out beside them with its scythe raised. It chops from above and goes home
## the same way. What it strikes from close by it strikes from a step further back, where its
## scythe comes down on it, and it slides home from there. When that one falls first it goes home
## from beside them, and one that is not there yet is only let out of the mist again.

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
## How much of it the mist has when the blade and the ribbon go out too, and only its eyes are left;
## and how far apart it is by then ([method ReaperCompanion.come_apart]).
const ONLY_EYES: float = 0.8
const APART: float = 0.91
## On its way there, as shares of the time from the wind-up to the blow: from when to when the mist
## takes it, and from when to when it lets it out again.
const TAKEN: Vector2 = Vector2(0.0, 0.32)
const LET_OUT: Vector2 = Vector2(0.44, 0.78)
## The same on its way home, as shares of that way.
const TAKEN_BACK: Vector2 = Vector2(0.38, 0.6)
const LET_OUT_HOME: Vector2 = Vector2(0.7, 1.0)
## From this many pixels on it goes home in the mist; and the ticks in which the mist lets go of one
## it has not taken anywhere yet.
const FAR: float = 16.0
const LETS_GO: float = 3.0
## How thick the mist is that rolls, half way. It sets out as thick as the bank at its hero's feet,
## which is not seen meanwhile, and ends as thick as that.
const THICK: float = 1.25
## The ticks before the blow in which the arc is swept, and after it in which it goes.
const DOWN: float = 1.0
const FADES: float = 3.0
## The figure's swing begins this many ticks before the arc is down.
const EARLY: float = 0.5

## How much of it the mist has, from 0 to 1, and how far from its place it is drawn.
var _gone: float = 0.0
var _aside: Vector2 = Vector2.ZERO
## Where in the world it stands as it chops, INF for one that is not to go there any more, and
## whether that is so near that it slides home.
var _beside: Vector2 = Vector2.INF
var _slides: bool = false
## Where in the world it stood as the strike began, INF for its place.
var _was: Vector2 = Vector2.INF
## How much of its sweep the arc's head has done.
var _swept: float = 0.0
## The bank of mist that rolls, drawn as the one it stands in is, and how thick it is.
var _mist: Node2D
var _misty: ShaderMaterial
var _thick: float = 0.0
## As the strike began or lost its point: how much of its hero the mist had, and how thick the bank
## was and where.
var _had: float = 0.0
var _had_thick: float = 0.0
var _had_bank: Vector2 = Vector2.ZERO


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
	_misty.set_shader_parameter(ReaperCompanion.COLOUR, ReaperCompanion.mist_of(tone()))
	if not late.is_finite():
		_be_home()
	_was = from + _aside if _aside != Vector2.ZERO else Vector2.INF
	_take_up()
	_stand_beside()


func _lost() -> void:
	_take_up()
	_beside = from + _aside if _aside != Vector2.ZERO else Vector2.INF
	_slides = _aside.length() < FAR


func _is_out() -> bool:
	return true


func _way_home() -> float:
	return _most_back if _aside != Vector2.ZERO else LETS_GO


## The mist goes on from how it is now.
func _take_up() -> void:
	_had = _gone
	_had_thick = _thick
	_had_bank = _mist.position


## How much is left of the mist it went on from, from 1 to 0: gone as the mist takes its hero again,
## or as its hero is home with it.
func _left() -> float:
	if now < lands:
		return clampf(1.0 - gone_by(began, lands) / TAKEN.y, 0.0, 1.0)
	if not turned:
		return 0.0
	return clampf(1.0 - gone_by(lands, home) / (TAKEN_BACK.x if _is_there() else 1.0), 0.0, 1.0)


## Whether it was beside the one it strikes as its way home began.
func _is_there() -> bool:
	return _beside.is_finite()


## Finds where it has the one it strikes under its scythe.
func _stand_beside() -> void:
	var spot := Vector2(foot.x - way * STANDS_OFF, foot.y - hover_of(target))
	_beside = from + (spot - from).round()
	_slides = _beside.distance_to(from) < FAR


func _borrow(sprite: CharacterSprite) -> void:
	if now < lands:
		_go_there()
	else:
		_go_home()
	if _aside != Vector2.ZERO:
		sprite.loans.move_figure(_aside)
	if _gone >= ONLY_EYES:
		sprite.loans.hide_figure()
	elif _gone > 0.0:
		(sprite.companion as ReaperCompanion).come_apart(_gone / ONLY_EYES * APART)


## The mist takes it where it stands and lets it out beside the one it strikes.
func _go_there() -> void:
	if standing(target):
		_stand_beside()
	var share: float = gone_by(began, lands)
	_gone = _hidden_at(share, TAKEN, LET_OUT)
	if share < TAKEN.y:
		_gone = maxf(_gone, _had)
	var stands: Vector2 = _was if _was.is_finite() else from
	if share > (TAKEN.y + LET_OUT.x) / 2.0:
		stands = _beside
	_aside = (stands - from).round()


## From beside the other one it slides home, or fades there; in its place the mist lets it go.
func _go_home() -> void:
	var share: float = gone_by(lands, home)
	var stands: Vector2 = from
	_gone = _had * _left()
	if _is_there() and _slides:
		stands = _beside.lerp(from, smoothstep(TAKEN_BACK.x, 1.0, share))
	elif _is_there():
		_gone = maxf(_gone, _hidden_at(share, TAKEN_BACK, LET_OUT_HOME))
		if share < (TAKEN_BACK.y + LET_OUT_HOME.x) / 2.0:
			stands = _beside
	_aside = (stands - from).round()


## How much of it the mist has at [param share] of a way, taking it from [param taken]'s x to its y
## and letting it out from [param let_out]'s x to its y.
func _hidden_at(share: float, taken: Vector2, let_out: Vector2) -> float:
	var taking: float = smoothstep(taken.x, taken.y, share)
	return minf(taking, 1.0 - smoothstep(let_out.x, let_out.y, share))


func _place() -> void:
	if not turned:
		_swept = DrawerMath.ease_out(gone_by(lands - DOWN, lands))
	var angle: float = deg_to_rad(lerpf(SWEEP.x, SWEEP.y, _swept))
	at = on_figure(ARM, SHOULDER) + Vector2(sin(angle) * way, -cos(angle)) * RADII.y
	_roll()


## Puts the mist that rolls where it is by now: on its way there, or on its way home.
func _roll() -> void:
	var starts: Vector2 = _was if _was.is_finite() else from
	var ends: Vector2 = _beside
	var rolled: float = inverse_lerp(TAKEN.x, LET_OUT.y, gone_by(began, lands))
	if now >= lands:
		starts = _beside if _is_there() else from
		ends = from
		var fades: bool = _is_there() and not _slides
		rolled = inverse_lerp(TAKEN_BACK.x, 1.0, gone_by(lands, home)) if fades else 1.0
	rolled = clampf(rolled, 0.0, 1.0)
	var spot: Vector2 = starts.lerp(ends, smoothstep(0.0, 1.0, rolled)) + World.FEET_LIFT
	var bank: float = lerpf(_bank_at(starts), _bank_at(ends), rolled)
	_thick = lerpf(bank, THICK, sin(rolled * PI)) if rolled > 0.0 and rolled < 1.0 else 0.0
	if _had_thick > 0.0 and _left() > 0.0:
		_thick = maxf(_thick, lerpf(bank, _had_thick, _left()))
		spot = spot.lerp(_had_bank, _left())
	_mist.visible = _thick > 0.0
	if _mist.visible:
		_mist.position = spot.round()
		_misty.set_shader_parameter(ReaperCompanion.THICK, _thick)
		_misty.set_shader_parameter(ReaperCompanion.FEET, _mist.global_position)
		var sprite: CharacterSprite = _world.character(hero)
		_misty.set_shader_parameter(ReaperCompanion.CLOCK, sprite.companion.clock)


## How thick a bank its hero has at its feet at [param stands]: none where it is off the floor.
func _bank_at(stands: Vector2) -> float:
	return 1.0 if stands.y == from.y else 0.0


func _draw_mist() -> void:
	_mist.draw_rect(ReaperCompanion.BANK, ReaperCompanion.MARK)


func _end() -> void:
	super()
	_be_home()


## It is in its place, and out of the mist.
func _be_home() -> void:
	_mist.visible = false
	_gone = 0.0
	_thick = 0.0
	_aside = Vector2.ZERO


func _draw_strike() -> void:
	var worn: DeepglowTone = tone()
	if _gone >= ONLY_EYES:
		for eye: Vector2 in EYES:
			px(on_figure(HEAD, eye), worn.hot)
	elif _swept > 0.0:
		var tail: float = _swept * gone_by(lands, lands + FADES)
		_smear(on_figure(ARM, SHOULDER), RADII, SWEEP, tail, _swept)
