class_name EnforcerFixture
extends HeroCardsFixture
## The calm fight with the Enforcer in it, and what is seen of its four moves there: the puck, the
## rink and how those it strikes are thrown about. For the scripts of
## specs/409-the-enforcer/spec.md.

const SEED: int = 417
const SLAP: StringName = &"slap_shot"
const BOARDS: StringName = &"into_the_boards"
const GLOVES: StringName = &"drop_the_gloves"
const HATS: StringName = &"hat_trick"
## What it deals here: whatever share of it a card says, that is a whole number.
const DEALS: int = 200
## How far a puck may be from whom it goes through as the blow is told, in pixels: a frame of it.
const A_FRAME: float = 14.0
## The most ticks from the use of one of them to its last landing, and to when a light that flies to
## an ally with one is there.
const ALL_LANDED: int = 42
const FLOWN: int = 4


func before_all() -> void:
	super()
	_of_class(&"enforcer", SEED)


## It stays where it stands, with the tank behind it here, and after the use does nothing of itself.
func _make_ready(_ability: StringName) -> void:
	_fighter().damage = DEALS
	_fighter().attack_range = Battle.MELEE_REACH
	_fighter().attack_interval = NEVER


## Plays the calm fight, wide apart, into the wind-up of [param ability]. The tick of its use.
func _play_its_windup(ability: StringName) -> int:
	_stand_apart(ability)
	var began: int = _cast(ability, SimEvent.Kind.ABILITY_STARTED).tick
	return began + Combatant.seconds_to_ticks(Content.ability(ability).windup)


# --- What is seen --------------------------------------------------------------


## What lies over the figures: the glass, the goal and the hats on the ice are behind them.
func _over_figures() -> Dictionary[Vector2i, Color]:
	var behind: Node2D = _drawer().get_node("Behind")
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## What lies behind the figures: the glass, the goal, and what has come to lie on the ice.
func _behind_figures() -> Dictionary[Vector2i, Color]:
	var over: Dictionary[Vector2i, Color] = await _over_figures()
	var behind: Dictionary[Vector2i, Color] = await _snap()
	for at: Vector2i in over:
		behind.erase(at)
	return behind


## The middle of fighter [param id] as it is drawn now: these moves throw them about.
func _mid(id: int) -> Vector2i:
	var sprite: CharacterSprite = _world.character(id)
	var figure := sprite.get_node(^"Mirror") as Node2D
	var middle: Vector2 = _drawer().middle_of(id) - sprite.position
	return Vector2i((sprite.position + figure.transform * middle).round())


func _first_three() -> Array[int]:
	var found: Array[int] = []
	found.assign(_foe_ids().slice(0, 3))
	return found


## The columns that the Enforcer and then each of [param foes] are drawn in.
func _in_line(foes: Array[int]) -> Array[int]:
	var found: Array[int] = [_mid(_user).x]
	for id: int in foes:
		found.append(_mid(id).x)
	return found


## The box past column [param far] in which the glass or the goal stands.
func _past(far: float) -> Rect2i:
	return Rect2i(roundi(far) + 14, _floor_row() - 40, 60, 40)


## The last column of the ice that lies there now.
func _ice_ends() -> float:
	var ends: float = -INF
	var ice: EnforcerIce = (_drawer() as EnforcerDrawer).ice
	if ice.visible:
		for pixel: Vector2 in ice.pixels():
			ends = maxf(ends, pixel.x)
	return ends


func _its_pose() -> StringName:
	return _world.character(_user).look.pose


## The middle of the puck, by its under side, which nothing else has the colour of; far off if it
## isn't seen.
func _puck_at() -> Vector2:
	var seen: Dictionary[Vector2i, Color] = _only(
		await _snap(), EVERYWHERE, [EnforcerPuck.under_side(_tone())]
	)
	var middle := Vector2.ZERO
	for place: Vector2i in seen:
		middle += Vector2(place) / seen.size()
	return middle if not seen.is_empty() else Vector2(-1000.0, -1000.0)


## How high each of [param foes] is thrown at least, from now to the end of the next tick.
func _thrown_up(foes: Array[int]) -> float:
	var high: Dictionary[int, float] = {}
	var until: int = _sim.tick + 1
	while _sim.tick < until or _tick_frame != 0:
		for id: int in foes:
			high[id] = maxf(high.get(id, 0.0) as float, -_off_its_place(id).y)
		_play_frames()
	return high.values().min()


## The longest unbroken run of [param colour] in a row of [param box].
static func _longest_row(drawn: Dictionary[Vector2i, Color], box: Rect2i, colour: Color) -> int:
	var longest: int = 0
	for y: int in range(box.position.y, box.end.y):
		var run: int = 0
		for x: int in range(box.position.x, box.end.x):
			run = run + 1 if drawn.get(Vector2i(x, y), Color.BLACK) == colour else 0
			longest = maxi(longest, run)
	return longest


# --- What every move of it has to show -----------------------------------------


## The puck is in enemy [param id], and has it off its feet, and nobody else.
func _check_a_goal(id: int, what: String) -> void:
	assert_gt(_bright(await _over_figures(), _about(id, 8)), 5, "%s: it goes through it" % what)
	var at: Vector2 = await _puck_at()
	assert_almost_eq(at.x, _feet_of(id).x, 2.0 * A_FRAME, "%s: the puck is there" % what)
	_play_frames(3)
	assert_eq(_thrown(), [id] as Array[int], "%s: and has that one off its feet" % what)
	_play_into(_sim.tick + 2)
	assert_eq(_word_said(), "GOAL", what)


## Nothing of [param ability] is seen any more, and the Enforcer is whole.
func _check_it_is_over(ability: StringName) -> void:
	assert_eq((await _snap()).size(), 0, "%s: all of it is gone" % ability)
	assert_eq(_drawer().acts().size(), 0, "%s: and over" % ability)
	assert_false((_drawer() as EnforcerDrawer).ice.visible, "%s: the ice has melted" % ability)
	_check_it_is_whole("%s: at its end" % ability)


## After [param begins] every landing of the move that is under way is seen at each of those it
## reaches: at an enemy as it lands, at an ally soon.
func _check_all_of_it_is_seen(what: String, begins: Callable) -> void:
	begins.call()
	_shown.clear()
	var expected: Dictionary[String, Vector2i] = {}  # whom something is to be seen at, and by when
	for later: int in ALL_LANDED * _tick_frames:
		var before: int = _shown.size()
		_play_frames()
		for shown: Shown in _shown.slice(before):
			for id: int in shown.reached:
				var lands: String = "%s's effect %d" % [what, shown.landing.target_id]
				var soon: int = 0 if _foe_ids().has(id) else FLOWN
				expected["%s: seen at %s" % [lands, _name_of(id)]] = Vector2i(id, _sim.tick + soon)
		if expected.is_empty():
			continue
		var over: Dictionary[Vector2i, Color] = await _over_figures()
		for at: String in expected.keys():
			var id: int = expected[at].x
			var on_it := Rect2i(_mid(id) - Vector2i(11, 24), Vector2i(23, 36))
			var is_seen: bool = _lit(over, on_it) > 0
			if is_seen or _sim.tick >= expected[at].y:
				assert_true(is_seen, at)
				expected.erase(at)
	assert_gt(_shown.size(), 1, "%s: it lands" % what)
	_let_it_be()
