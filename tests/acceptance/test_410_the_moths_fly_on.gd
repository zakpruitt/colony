extends HeroCardsFixture
## Acceptance tests for specs/410-the-lamplighter/spec.md, R2, R3, R7 and R8: what the walk through
## its four moves (test_410_the_lamplighter) goes past. The moths fly on as theirs falls, motes are
## big while they mend, figures are read before anything shows, a number with no room stays small.

const SEED: int = 400
const TABLE := preload("res://tests/support/classes/lamplighter.gd")
const LIT: StringName = &"lit_ground"
const MOTHS: StringName = &"moths"
## Ticks from a use of Moths to the one in which the next enemy is marked.
const NEXT: int = 50


func before_all() -> void:
	super()
	_of_class(&"lamplighter", SEED)


## The share of the seats on fighter [param id] that have a moth on them.
func _sit_on(id: int) -> float:
	var monster: CharacterSprite = _world.character(id)
	var seats: PackedVector2Array = LamplighterBody.of(monster.look.drawn_sheet).seats
	return TABLE.share_lit(await _snap(), monster, seats, _any(), 1)


## Whoever they sit on falls long before the next is to be marked: they are off to that one at once,
## where they only fly round, and sit down as it is marked. That one falls while they come down: the
## first of them is on the third as that is marked instead.
func test_r3_the_moths_fly_on_as_theirs_falls() -> void:
	_fight([&"to_the_next_light", &"second_cloud"])
	_play_a_move(MOTHS, 20)
	var used: int = _sim.tick - 20
	var foes: Array[int] = _foe_ids().slice(0, 3)
	assert_gt(await _sit_on(foes[2]), 0.8, "(they sit on the strongest)")
	_fell(foes[2])
	var fallen: Rect2i = _about(foes[2], 14)
	_play_to(used + 36)
	assert_eq(_lit(await _snap(), fallen), 0, "nobody is where that one stood")
	var out: LamplighterMoths.Out = _drawer().shape_of(_drawer().find(MOTHS, _user))
	var many: int = _lit(await _snap(), _about(foes[1], 24))
	out.clouds[0].count = 0
	assert_lt(_lit(await _snap(), _about(foes[1], 24)), many - 5, "they fly round the next one")
	out.clouds[0].count = LamplighterMoths.MANY
	_play_to(used + NEXT - 3)
	_fell(foes[1])
	_play_into(used + NEXT)
	assert_gt(await _sit_on(foes[0]), 0.0, "the first is on the third as that is marked")
	_play_to(used + NEXT + 12)
	assert_gt(await _sit_on(foes[0]), 0.8, "and soon all of them")


## With nobody else left they stay where they are till their time is up.
func test_r3_the_moths_stay_on_the_last_enemy() -> void:
	_fight([&"to_the_next_light", &"second_cloud"])
	_play_a_move(MOTHS, 20)
	var used: int = _sim.tick - 20
	var foes: Array[int] = _foe_ids().slice(0, 3)
	for id: int in foes.slice(0, 2):
		_fell(id)
	_play_to(used + NEXT - 2)
	assert_gt(await _sit_on(foes[2]), 0.8, "just before the end")
	_play_to(used + NEXT + 12)
	assert_eq((await _snap()).size(), 0, "they are home")


## The motes that stand for its mending are big for as long as it mends, and the light goes on.
func test_r2_the_motes_are_big_while_it_mends() -> void:
	_fight([&"night_light", &"come_along"])
	_play_a_move(LIT, 34)
	var used: int = _sim.tick - 34
	var ally: int = _drawer().find(&"light", _user).target
	var over: Rect2i = _over_floor(_feet_of(ally).x - 30.0, _feet_of(ally).x + 30.0, 24)
	var seen: Array[int] = []
	for tick: int in [34, 36, 38, 42, 44, 46]:
		_play_to(used + tick)
		seen.append(_lit(await _snap(), over.grow_side(SIDE_BOTTOM, -4)))
	assert_gt(seen.slice(0, 3).min() as int, seen.slice(3).max() as int, "%s lit" % [seen])


## As a fight begins the drawer has read every figure in it.
func test_r7_the_figures_are_read_as_a_fight_begins() -> void:
	_fight()
	LamplighterBody._known.clear()
	LamplighterWeapons._known.clear()
	_hear([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])
	for monster: Combatant in _battle.monsters:
		var sheet: PixelSheet = _world.character(monster.id).look.drawn_sheet
		assert_true(LamplighterBody._known.has(sheet), "a %s" % monster.def_id)
	for hero: Combatant in _battle.heroes:
		var sheet: PixelSheet = _world.character(hero.id).look.drawn_sheet
		assert_true(LamplighterWeapons._known.has(sheet), "the %s" % hero.def_id)


## A critical hit's number that one more blow would make the biggest, but that has no room to grow,
## keeps what it says and its size.
func test_r8_one_with_no_room_stays_small() -> void:
	_fight()
	_calm()
	while not _texts(&"damage").is_empty():
		_play_frames(1)
	_end_tick()
	for hit: Vector2i in [Vector2i(0, 120), Vector2i(1, 50)]:
		_battle.record(SimEvent.Kind.HIT, _user, _foe_ids()[hit.x], hit.y).flag = true
	_play_frames(1)
	var showing: Array[FxText] = _texts(&"damage")
	assert_eq(showing.size(), 2, "(two show)")
	var small: FxText = showing[1]
	var large: FxText = showing[0]
	large.set_anchor(small.position - large.moved_at(large.age))
	assert_false(_fx.numbers._joined_clear(small, 100, showing), "(no room)")
	assert_eq(small.text, "50!", "what it says")
	assert_eq(small.scale_factor, CombatEffects.NUMBER_SCALE, "and its size")
