extends DrawnAbilitiesFixture
## ClassDrawer, whatever its class's looks do with it: which way an act faces, and which act has the
## figure of its hero.

const LOOK: StringName = &"a_look"


func before_all() -> void:
	super()
	_of_class(&"bard", 403)


## The hero's use of its first ability on fighter [param target], and a later landing of it at
## [param x] pixels.
func _used_on(target: int) -> SimEvent:
	return _by_hero(SimEvent.Kind.ABILITY_USED, _four[0], target)


func _lands_at(x: float) -> SimEvent:
	return _effect_landed(_sim, _user, _four[0], 0, x / World.TILE)


## An act aimed at its own hero, or begun for a landing about it, faces as that hero does, though
## its figure is drawn a little beside the landing's place. Any other faces where it goes.
func test_an_act_faces_where_it_goes() -> void:
	_fight()
	var hero: CharacterSprite = _world.character(_user)
	var feet: float = hero.position.x
	for facing: int in [1, -1]:
		hero.set_facing(facing)
		var its_own: ClassDrawer.Act = _drawer().begin(LOOK, _used_on(_user), 1.0)
		assert_eq(its_own.facing, float(facing), "at itself, facing %d" % facing)
		for aside: float in [-3.0, 0.0, 3.0]:
			var about: ClassDrawer.Act = _drawer().begin(LOOK, _lands_at(feet + aside), 1.0)
			assert_eq(
				about.facing, float(facing), "about it, %.0f aside, facing %d" % [aside, facing]
			)
		for way: int in [1, -1]:
			var there: ClassDrawer.Act = _drawer().begin(LOOK, _lands_at(feet + way * 10.0), 1.0)
			assert_eq(there.facing, float(way), "elsewhere, facing %d" % facing)
		var at_foe: ClassDrawer.Act = _drawer().begin(LOOK, _used_on(_foe_ids()[0]), 1.0)
		assert_eq(at_foe.facing, _toward_foes(), "at an enemy, facing %d" % facing)


## The last act to take a hero's figure has it, until the hero is stunned, falls or begins another
## ability, or the fight ends or is skipped; nothing that becomes of another hero takes it.
func test_who_has_a_heros_figure() -> void:
	_fight()
	var figures: ClassDrawer.Figures = _drawer().figures
	var another: int = _ally_ids().filter(func(id: int) -> bool: return id != _user)[0]
	var started: Array[SimEvent] = [_by_hero(SimEvent.Kind.ABILITY_STARTED, _four[1])]
	var ways: Dictionary[String, Callable] = {
		"stunned": _drawer().lost.bind(_user),
		"begins another": _hear.bind(started),
		"the fight is over": _hear_the_end,
		"a stretch is skipped": _frame.bind(World.STALL_TICKS + 1),
		"fallen": _fell.bind(_user),
	}
	for way: String in ways:
		var first: ClassDrawer.Act = _drawer().begin(LOOK, _used_on(_user), INF)
		assert_null(figures.of(first), "nothing has it unasked")
		figures.take(first)
		assert_same(figures.of(first), _world.character(_user), "it has its hero's")
		var second: ClassDrawer.Act = _drawer().begin(LOOK, _used_on(_user), INF)
		figures.take(second)
		assert_null(figures.of(first), "until another takes it")
		assert_same(figures.holder(_user), second)
		_drawer().lost(another)
		assert_same(figures.of(second), _world.character(_user), "another's fall is nothing to it")
		ways[way].call()
		assert_null(figures.of(second), "%s: it has it no more" % way)
		assert_null(figures.holder(_user), "%s: nor does any" % way)
