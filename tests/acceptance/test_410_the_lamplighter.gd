extends HeroCardsFixture
## Acceptance tests for specs/410-the-lamplighter/spec.md: what its cards say is so in a fight (R2),
## each move is seen on its beat (R3) and lets go of its figure (R4); and the size of the numbers of
## all the critical hits it brings (R8).
## The tests over every hero hold R1, R6 and R7, and the tables of `dev.py parties` R5.

const SEED: int = 400
## What its cards promise, second by second, and when to cut each move short is with its numbers.
const TABLE := preload("res://tests/support/classes/lamplighter.gd")
const SHOWCASE: String = "res://game/dev/showcase.tscn"
const LIT: StringName = &"lit_ground"
const MOTHS: StringName = &"moths"
const DAZZLE: StringName = &"dazzle"
const FLAME: StringName = &"pass_the_flame"

## The way the enemies stand from the Lamplighter: 1 to the right, -1 to the left.
var _way: int = 1


func before_all() -> void:
	super()
	_of_class(&"lamplighter", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


## Everybody is hurt, so that what mends is seen to, and nobody is walked back from where the test
## stands it: the chamber is narrower than the ground they are spread over ([method _stand_apart]).
func _make_ready(_ability: StringName) -> void:
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle._left = -TABLE.WIDE
	_battle._right = TABLE.WIDE


## The Rogue strikes in the light and after it, and an enemy while it is blinded and after.
func _strike_into(ability: StringName, ticks: int) -> void:
	var at: Array = TABLE.STRIKE_AT.get(ability, [])
	var striker: Combatant = _battle.monsters[0] if ability == DAZZLE else _battle.heroes[1]
	if at.has(ticks + TABLE.SWING):
		striker.ready_tick = _battle.tick
		striker.windup_ticks = TABLE.SWING - 1
	elif at.has(ticks):
		_hold_still()


## An ordinary strike rolls for how much it hurts: told is only that it lands, and whether it is
## critical.
func _worded(event: SimEvent) -> String:
	if event.kind == SimEvent.Kind.HIT and event.is_ordinary():
		var who: Array = [_name_of(event.source_id), _name_of(event.target_id)]
		return "%s strikes %s" % who + (", critical" if event.flag else "")
	return super(event)


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare in a fight that goes to the right, and with its five
## augments in one that goes to the left.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		_way = -1 if all else 1
		await _check_lit_ground(all)
		await _check_moths(all)
		await _check_pass_the_flame(all)
		await _check_dazzle(all)
		if all:
			await _check_the_pool_ends_at_a_wall()
	_way = 1


## The calm fight goes the way of [member _way], its heroes at their places in [constant TABLE].
func _stand_apart(ability: StringName, apart: Array[float] = _apart) -> void:
	super(ability, apart)
	var wall: float = (_walls().x if _way > 0 else _walls().y + 1) / World.TILE
	for i: int in _battle.heroes.size():
		_battle.heroes[i].x = wall + TABLE.PLACES[i] * _way
	for i: int in apart.size():
		_battle.monsters[i].x = _fighter().x + apart[i] * _way
	for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
		_world.character(fighter.id).position.x = fighter.x * World.TILE
	_frame(0)


## The first and the last column of pixels of the room that the fight is in.
func _walls() -> Vector2i:
	var room: Rect2i = ClericDrawer.room_of(_world)[0]
	return Vector2i(Vector2(room.position.x, room.end.x) * World.TILE) - Vector2i(0, 1)


## Whatever a hero holds has pixels that can shine and places for a flame, in every pose but those
## in which it has laid it down.
func test_r3_whatever_a_hero_holds_can_be_lit() -> void:
	for class_id: StringName in Content.hero_class_ids():
		var sprite: CharacterSprite = CharacterSprite.for_hero(class_id)
		add_child_autofree(sprite)
		assert_eq(TABLE.never_lit(class_id, sprite), [], "%s: lit in every pose" % class_id)


## A guardian is too heavy to be sent at its neighbour or turned round with its blow: it shudders
## where it stands.
func test_r3_a_guardian_stays_in_its_place() -> void:
	_fight(_five_of_each())
	_calm()
	var guardian: Combatant = _battle.monsters[0]
	guardian.def_id = &"slime_king"
	_world.cast.remove(guardian.id)
	_world.guardians.note(_sim)
	_stand_apart(DAZZLE, TABLE.FURTHER)
	_check_it_shudders(guardian.id, _cast(DAZZLE).tick + 17, "it goes for nobody")
	_miss(guardian.id)
	_check_it_shudders(guardian.id, _sim.tick + 5, "it does not turn round")


## Till tick [param till] fighter [param id] is a pixel from its place at times and never further,
## and neither turned nor squeezed.
func _check_it_shudders(id: int, till: int, what: String) -> void:
	var sprite: CharacterSprite = _world.character(id)
	var figure := sprite.get_node(^"Mirror") as Node2D
	var off: float = 0.0
	var as_it_is: bool = true
	while _sim.tick < till:
		_play_frames(1)
		off = maxf(off, absf(_off_its_place(id).x))
		as_it_is = as_it_is and figure.rotation == 0.0 and sprite.loans.squeezed == Vector2.ONE
	assert_eq(off, 1.0, "%s: it shudders" % what)
	assert_true(as_it_is, "%s: and stands as it did" % what)


## The light falls out of the lamp and is at the ally's feet as it lands. A pool of it opens there,
## goes along while the ally runs in, and lies where it first stands. What the ally holds shines
## for as long as it is keen, and its critical hits throw sparks. With its augments the pool lies
## under the whole party, and what each of them holds shines; and a beam goes along with the ally.
func _check_lit_ground(all: bool) -> void:
	_stand_apart(LIT, TABLE.FURTHER)
	var ally: int = _battle.heroes[1].id
	_cast(LIT, SimEvent.Kind.ABILITY_STARTED)
	_run_in(3)
	assert_eq(_along_floor(await _over_figures()), TABLE.NOWHERE, "nothing is on the floor yet")
	assert_gt((await _over_figures()).size(), 5, "the light is in the lamp")
	var from: int = _cast(LIT).tick
	var ends: Vector2i = _along_floor(await _over_figures())
	assert_between(roundi(_feet_of(ally).x), ends.x, ends.y, "the pool opens as it lands")
	_run_in(5)
	await _check_lies_under(all, ally)
	_play_to(from + 10)
	await _check_lies_under(all, ally)
	if all:
		await _check_flying_sparks(from)
	var stood: float = _feet_of(ally).x
	_play_to(from + 29)
	_run_in(3)
	_check_sparks_of(ally, true)
	if all:
		await _check_last_flare(from, ally)
	else:
		ends = _along_floor(await _over_figures())
		assert_almost_eq((ends.x + ends.y) / 2.0, stood, 1.0, "it lies where the ally stood first")
	_play_into(from + 40)
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	for hero: Combatant in _battle.heroes:
		var shines: bool = all and hero.id == ally
		var lit: int = TABLE.shine(drawn, _world.character(hero.id), _any())
		assert_eq(lit > 0, shines, "4 s: %s" % _name_of(hero.id))
	_check_sparks_of(ally, all)
	if all:
		_play_to(from + 56)
		var lit: int = TABLE.shine(await _over_figures(), _world.character(ally), _any())
		assert_gt(lit, 3, "what it holds shines for 6 s")
	_play_to(from + (66 if all else 46))
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## They are on their way in the wind-up, one after another, while the lantern has none of its own;
## the first is on the strongest enemy as it is marked, and soon all of them are there, opening and
## closing their wings. At a hit on it they flutter up and sit again; at the end they fly home. With
## its augments a second lot is on the enemy beside it as that is marked, and at the end they are on
## the next enemy as that is marked, for as long as they were on the first.
func _check_moths(all: bool) -> void:
	_stand_apart(MOTHS, TABLE.FURTHER)
	var strongest: int = _battle.monsters[2].id
	var beside: int = _battle.monsters[1].id
	var marked: Array[int] = [strongest, beside]
	marked.resize(2 if all else 1)
	_cast(MOTHS, SimEvent.Kind.ABILITY_STARTED)
	var out: Array[int] = []
	for i: int in 3:
		_play_tick()
		out.append(_flying(await _snap()))
	assert_true(out[0] < out[1] and out[1] < out[2], "more and more are on their way: %s" % [out])
	assert_false(_has_moths(), "and the lantern has none")
	var from: int = _cast(MOTHS).tick
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_sitting(drawn, strongest), 0.0, "the first is there as it is marked")
	assert_eq(_sitting(drawn, beside) > 0.0, all, "of a second lot too")
	_play_to(from + 9)
	await _check_seen_at(marked, "they are all there")
	if all:
		await _check_the_big_moth(from, strongest)
		await _check_holes(from, strongest)
		_play_to(from + 49)
		var out_there: float = _feet_of(strongest).x - 22.0 * _way
		var between: Rect2i = _over_floor(out_there, _feet_of(beside).x + 22.0 * _way, 70)
		assert_gt(_lit(await _snap(), between), 5, "they are on their way to the next")
		_play_into(from + 50)
		drawn = await _snap()
		assert_gt(_sitting(drawn, beside), 0.0, "the first is on the next as it is marked")
		for later: int in [60, 98]:
			_play_to(from + later)
			await _check_seen_at([beside], "they are there, %d" % later)
	else:
		await _check_they_flutter(from + 20, strongest)
		_play_to(from + 53)
		assert_gt(_flying(await _snap()), 5, "they are on their way home")
	_play_to(from + (111 if all else 61))
	assert_eq((await _snap()).size(), 0, "nothing is left")
	assert_true(_has_moths(), "the lantern has its own again")


## The moths on fighter [param id] open and close their wings; at a hit on it at tick [param at]
## they rise, and sit again.
func _check_they_flutter(at: int, id: int) -> void:
	var before: Dictionary[Vector2i, Color] = await _snap()
	_play_to(at)
	var sat: Dictionary[Vector2i, Color] = await _snap()
	assert_ne(sat, before, "their wings open and close")
	assert_gt(_sitting(sat, id), 0.8, "they sit")
	_battle.deal(_battle.heroes[1], _battle.combatant(id), 60, false, Battle.Via.STRIKE)
	_play_to(at + 1)
	assert_lt(_sitting(await _snap(), id), 0.5, "they flutter up")
	_play_to(at + 8)
	assert_gt(_sitting(await _snap(), id), 0.8, "and sit again")


## Nothing the drawer has over the figures in this frame is at an enemy, [param when].
func _check_on_nobody(when: String) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	for id: int in _foe_ids().slice(0, 3):
		assert_eq(_lit(drawn, _about(id, 7)), 0, "%s: nothing at %s" % [when, _name_of(id)])


## The share of the seats on fighter [param id] that have a moth on them in [param drawn]. They sit
## where it was as the drawer read it: by the time it is drawn any part of it may have breathed a
## pixel up or down.
func _sitting(drawn: Dictionary[Vector2i, Color], id: int) -> float:
	return TABLE.share_lit(drawn, _world.character(id), _body(id).seats, _any(), 1)


func _body(id: int) -> LamplighterBody:
	return LamplighterBody.of(_world.character(id).look.drawn_sheet)


## The big one dives and is in the middle of fighter [param id] as each of its three blows lands,
## and out beside it a quarter of the way to the next.
func _check_the_big_moth(from: int, id: int) -> void:
	var middle := Rect2i(_mid(id) - Vector2i(7, 4), Vector2i(15, 9))
	for blow: int in 3:
		_play_to(from + 9 + 12 * blow)
		var dives: int = _lit(await _snap(), middle, _any())
		_play_into(from + 10 + 12 * blow)
		var struck: int = _lit(await _snap(), middle, _any())
		_play_to(from + 14 + 12 * blow)
		var out: int = _lit(await _snap(), middle, _any())
		assert_gt(dives, out + 15, "it dives: %d" % blow)
		assert_gt(struck, out + 15, "it strikes: %d" % blow)


## One more hole is in fighter [param id] each second from the use on.
func _check_holes(from: int, id: int) -> void:
	_play_to(from + 44)
	var holes: PackedVector2Array = _body(id).holes
	assert_eq(holes.size(), 5, "one for each second")
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var eaten: float = TABLE.share_lit(drawn, _world.character(id), holes, [_drawer().dark])
	assert_eq(eaten, 1.0, "a hole at each place")


## The lit pixels of [param drawn] in the air between the Lamplighter and the strongest enemy, and
## near nobody.
func _flying(drawn: Dictionary[Vector2i, Color]) -> int:
	var stands: Array[float] = []
	for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
		stands.append(_feet_of(fighter.id).x)
	return TABLE.apart_from(drawn, stands)


## Light is drawn into the lamp and nothing is anywhere else. As it is used the lamp flashes, and
## every enemy sees stars. The flash is gone within half a second; the stars turn while they are
## blinded, and one that strikes by then strikes the other way. With its augments the shadow of each
## stands over it while it is stunned, and a rim before each ally while it is shielded.
func _check_dazzle(all: bool) -> void:
	_stand_apart(DAZZLE, TABLE.FURTHER)
	var foes: Array[int] = _foe_ids().slice(0, 3)
	_cast(DAZZLE, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 3)
	assert_gt((await _over_figures()).size(), 8, "light is drawn into the lamp")
	assert_eq(_along_floor(await _snap()), TABLE.NOWHERE, "and none is on the floor")
	await _check_on_nobody("before the flash")
	var from: int = _cast(DAZZLE).tick
	await _check_seen_at(foes, "they are blinded")
	await _check_the_flash(foes[0], "the flash")
	_play_to(from + 5)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var ahead: float = _feet_of(_user).x + 20.0 * _way  # past its own rim
	assert_eq(_lit(drawn, _over_floor(ahead, ahead + 20.0 * _way, 70)), 0, "the flash is over")
	var before_them: Dictionary[Vector2i, Color] = await _over_figures()
	for id: int in foes:
		assert_eq(_over_head(drawn, id) > 5, all, "a shadow over %s" % _name_of(id))
		var arms: int = _lit(before_them, _about(id, 7), [_drawer().dark])
		assert_eq(arms > 3, all, "its arms round %s" % _name_of(id))
	await _check_the_rims(all, "half a second")
	if all:
		await _check_they_go_wrong(from, foes)
		await _check_edges_burn(from, foes)
	else:
		await _check_it_turns_round(from, foes[0])
	_play_to(from + (42 if all else 22))
	_no_sparks()
	drawn = await _snap()
	await _check_seen_at(foes, "still blinded")
	_play_frames(2)
	assert_ne(await _snap(), drawn, "their stars turn")
	_play_to(from + (46 if all else 26))
	await _check_on_nobody("they see again")
	if all:
		await _check_the_rims(true, "4.6 s")
		_strike(_battle.monsters[0], _battle.heroes[1], 100)
		_play_frames(1)
		drawn = await _snap()
		assert_eq(_lit(drawn, _rim_place(_battle.heroes[1].id)), 0, "the shield is used up")
		assert_gt(_lit(drawn, _rim_place(_user)), 12, "not the others'")
		await _check_one_alone()
		return
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## Rays are in the air as far as enemy [param first] and the floor is lit there, but for a shadow
## behind it.
func _check_the_flash(first: int, what: String) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(drawn, _air_to(first)), 20, "%s: rays in the air" % what)
	var faces: float = _drawer().find(&"flash", _user).facing
	assert_eq(faces, float(_way), "%s: the longest toward them" % what)
	var light: Array[Color] = [Color.WHITE, _tone().hot, _tone().colour]
	for side: int in 2:
		var past: int = 6 if side == 1 else -6
		var rock: Rect2i = _over_floor(_walls()[side] + past, _walls()[side] + past * 5, 70)
		assert_eq(_lit(drawn, rock, light), 0, "%s: none of it in the rock" % what)
	_check_shadows([first, _battle.heroes[1].id], drawn, what)


## Each of [param ids] has the light of the flash before its feet in [param drawn] and its shadow
## behind them.
func _check_shadows(ids: Array[int], drawn: Dictionary[Vector2i, Color], what: String) -> void:
	for id: int in ids:
		var feet := Vector2i(roundi(_feet_of(id).x), _floor_row() - 1)
		var away := Vector2i(1 if feet.x > _feet_of(_user).x else -1, 0)
		var before: Color = drawn.get(feet - away * 4, Color.BLACK)
		var shadow: Color = drawn.get(feet + away * 4, Color.WHITE)
		assert_true(_any().has(before), "%s: light before fighter %d" % [what, id])
		# One that stands up from there may lay the edge of its own over it.
		var dark: Array[Color] = [_drawer().dark, _tone().dim]
		assert_has(dark, shadow, "%s: a shadow behind fighter %d" % [what, id])


## Enemy [param id], blinded, strikes and misses: it turns round, a cut comes down behind it, and
## it stands as it stood.
func _check_it_turns_round(from: int, id: int) -> void:
	var sprite: CharacterSprite = _world.character(id)
	var edge: float = _feet_of(id).x + SpriteBounds.half_width(sprite) * _way
	var behind: Rect2i = _over_floor(edge + 2.0 * _way, edge + 16.0 * _way, 20)
	_play_to(from + 12)
	assert_eq(_lit(await _snap(), behind), 0, "nothing is behind it")
	var missed: int = _miss(id)
	_play_to(missed + 2)
	assert_lt(sprite.loans.squeezed.x, 0.0, "it has turned round")
	assert_gt(_lit(await _snap(), behind), 5, "its blow comes down behind it")
	_play_to(missed + 5)
	assert_eq(sprite.loans.squeezed, Vector2.ONE, "it faces them again")
	assert_eq(_lit(await _snap(), behind), 0, "and the blow is over")


## Enemy [param id], blinded and seeing nothing at all, strikes at a hero. The tick it misses in.
func _miss(id: int) -> int:
	_end_tick()
	var from: int = _heard.size()
	_battle.combatant(id).status(AbilityEffect.Status.BLINDED).amount = 1.0
	_battle.call(&"_apply", _battle.combatant(id), _battle.heroes[0], false)
	_play_frames(1)
	for told: SimEvent in _heard.slice(from):
		if told.kind == SimEvent.Kind.MISSED and told.source_id == id:
			return told.tick
	fail_test("%s misses" % _name_of(id))
	return _sim.tick


## The shadows are gone once nobody is stunned. Each of [param foes] is on its way to the one beside
## it just before the blow, and is cut as it lands.
func _check_they_go_wrong(from: int, foes: Array[int]) -> void:
	_play_into(from + 11)
	_play_frames(2)
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var ways: Array[float] = []
	var before: Array[int] = []
	for id: int in foes:
		assert_lt(_over_head(drawn, id), 6, "no shadow over %s" % _name_of(id))
		ways.append(signf(_off_its_place(id).x) * _way)
		before.append(_lit(drawn, _about(id, 9), [Color.WHITE]))
	assert_eq(ways, [1.0, -1.0, -1.0], "each goes for the one beside it")
	_play_into(from + 12)
	_play_frames(1)
	_no_sparks()
	drawn = await _snap()
	for i: int in foes.size():
		var cut: int = _lit(drawn, _about(foes[i], 9), [Color.WHITE])
		assert_gt(cut, before[i] + 6, "%s is cut" % _name_of(foes[i]))
	_play_to(from + 16)
	for id: int in foes:
		assert_eq(_off_its_place(id).x, 0.0, "%s is back at its place" % _name_of(id))


## The edges of [param foes] that the light fell on glow, less of them the longer they burn, and no
## more once they do not. Between them the lamp flashes a second time.
func _check_edges_burn(from: int, foes: Array[int]) -> void:
	_play_to(from + 18)
	assert_gt(await _edges_lit(foes), 0.5, "most of their edges glows")
	_play_into(from + 25)
	await _check_the_flash(foes[0], "the second flash")
	_play_to(from + 30)
	assert_between(await _edges_lit(foes), 0.1, 0.5, "a part of them still")
	_play_to(from + 41)
	assert_lt(await _edges_lit(foes), 0.1, "and then none")


## The share of the edges of [param foes] toward the lamp that glows.
func _edges_lit(foes: Array[int]) -> float:
	var found: float = 0.0
	for id: int in foes:
		var edge: PackedVector2Array = _body(id).edge_of(_world.character(id), _way < 0)
		found += TABLE.share_lit(await _snap(), _world.character(id), edge, _any())
	return found / foes.size()


## A rim stands before each hero, or with [param there] false before none.
func _check_the_rims(there: bool, when: String) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for hero: Combatant in _battle.heroes:
		var lit: int = _lit(drawn, _rim_place(hero.id))
		assert_eq(lit > 12, there, "%s: a rim before %s" % [when, _name_of(hero.id)])


## The pixels before hero [param id], as high as it is, off the floor.
func _rim_place(id: int) -> Rect2i:
	var x: float = _feet_of(id).x + 11.0 * _way
	return _over_floor(x, x + 6.0 * _way, 30).grow_side(SIDE_BOTTOM, -3)


## The lit pixels of [param drawn] over the head of fighter [param id].
func _over_head(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	var top: Vector2 = _body(id).top_of(_world.character(id))
	return _lit(drawn, Rect2i(roundi(_feet_of(id).x) - 14, roundi(top.y) - 12, 32, 9))


## An enemy that is alone swings its blow all the way round itself, over its head, and is cut.
func _check_one_alone() -> void:
	_stand_apart(DAZZLE, TABLE.FURTHER)
	var from: int = _cast(DAZZLE).tick
	_fell(_battle.monsters[1].id)
	_fell(_battle.monsters[2].id)
	var alone: int = _battle.monsters[0].id
	_play_into(from + 10)
	assert_gt(_over_head(await _snap(), alone), 8, "its blow goes round over its head")
	var mirror := _world.character(alone).get_node(^"Mirror") as Node2D
	assert_ne(mirror.rotation, 0.0, "it leans into it")
	var before: int = _lit(await _snap(), _about(alone, 9), [Color.WHITE])
	_play_into(from + 12)
	_play_frames(1)
	assert_gt(_lit(await _snap(), _about(alone, 9), [Color.WHITE]), before, "and catches it")
	_let_it_be()


## The flame in the lamp grows, and two leave it: as the ability is used one is over at the enemy,
## which burns, and one on what the nearest ally holds. On what each of the others holds is an ember
## then, and a flame as soon as it has hopped over from the one before. They burn for as long as all
## are keen, and each blow of theirs throws sparks. With its augments the flames are twice as tall,
## and motes go up from every hand while they mend.
func _check_pass_the_flame(all: bool) -> void:
	_stand_apart(FLAME, TABLE.BESIDE)
	var foes: Array[int] = _foe_ids().slice(0, 2)
	var burn: Array[int] = foes.slice(0, 2 if all else 1)
	var party: Array[int] = [_battle.heroes[0].id, _battle.heroes[1].id, _battle.heroes[3].id]
	var began: int = _cast(FLAME, SimEvent.Kind.ABILITY_STARTED).tick
	_play_to(began + 1)
	var small: int = _flame_on(await _snap(), _user)
	_play_to(began + 3)
	assert_gt(_flame_on(await _snap(), _user), small, "the flame in the lamp grows")
	_play_into(began + 4)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(drawn, _air_to(foes[0])), 5, "one is on its way to the enemy")
	var behind: Rect2i = _air_between(_feet_of(_user).x, _feet_of(party[0]).x)
	assert_gt(_lit(drawn, behind), 5, "and one to the nearest ally")
	assert_eq(_on_their_weapons(drawn), [0, 0, 0], "nobody has it yet")
	var from: int = _cast(FLAME).tick
	await _check_seen_at(burn, "it burns as it lands")
	assert_eq(_on_their_weapons(await _snap()), [2, 1, 1], "a flame, and embers")
	await _check_it_jumps(all, foes, party)
	_play_to(from + 2)
	assert_eq(_on_their_weapons(await _snap()), [2, 2, 1], "and the next")
	_play_to(from + 4)
	assert_eq(_on_their_weapons(await _snap()), [2, 2, 2], "and the last")
	_play_to(from + 20)
	drawn = await _snap()
	assert_eq(_lit(drawn, _over_hand(_user)) > 0, all, "motes from its hand")
	for hero: Combatant in _battle.heroes:
		var tall: int = _flame_on(drawn, hero.id)
		assert_between(tall, 6 if all else 2, 11 if all else 5, "how tall: %s" % _name_of(hero.id))
	for hero: Combatant in _battle.heroes:
		assert_gt(_sparks_by(hero.id, false), 0, "sparks at a blow: %s" % _name_of(hero.id))
	_no_sparks()
	await _check_seen_at(burn, "it burns on")
	_play_to(from + 42)
	_no_sparks()
	await _check_on_nobody("it burns no more")
	if all:
		await _check_last_throw(from, foes[0], party)
	_play_to(from + (102 if all else 62))
	assert_eq((await _snap()).size(), 0, "nothing is left")
	assert_eq(_sparks_by(_user, false), 0, "and no blow throws sparks")


## It hops over from the first of [param party] to the second, and with [param all] from the first
## of [param foes] to the second, which has an ember until then.
func _check_it_jumps(all: bool, foes: Array[int], party: Array[int]) -> void:
	var over: Rect2i = _air_between(_feet_of(foes[0]).x, _feet_of(foes[1]).x)
	var along: Rect2i = _air_between(_feet_of(party[0]).x, _feet_of(party[1]).x)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var ember: int = _lit(drawn, _about(foes[1], 12))
	var hops := Vector2i.ZERO
	var ring: int = 0
	var look := _drawer().find(&"flame", _user).shown_by as LamplighterLook
	for frame: int in 8:
		_play_frames()
		drawn = await _snap()
		hops.x = maxi(hops.x, _lit(drawn, over.grow_side(SIDE_BOTTOM, -14)))
		hops.y = maxi(hops.y, _lit(drawn, along))
		ring = maxi(ring, _lit(drawn, _about(foes[0], 14), [look.lines.colour]))
	assert_gt(ring, 20, "a ring where it arrives")
	assert_eq(hops.x > 3, all, "it hops over")
	assert_gt(hops.y, 3, "and along the party")
	assert_eq(_lit(drawn, _about(foes[1], 12)) > ember + 6, all, "and burns there")


## Each of [param party] has thrown its flame, one after another, by the time the first blow lands,
## and each is at enemy [param foe] as its own does. Until then motes go up from their hands, and
## no longer. Then the flame goes round once more, as tall as at first, to the end.
func _check_last_throw(from: int, foe: int, party: Array[int]) -> void:
	_play_to(from + 58)
	assert_gt(_lit(await _snap(), _air_to(foe)), 5, "the first is on its way")
	_play_to(from + 59)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_does_not_have(_on_their_weapons(drawn), 2, "each has thrown its own")
	for id: int in party:
		assert_gt(_lit(drawn, _over_hand(id)), 0, "motes from the hand of %s" % _name_of(id))
	for blow: int in 4:
		_play_into(from + 60 + blow)
		_no_sparks()
		await _check_seen_at([foe], "throw %d" % blow)
		if blow == 1:
			drawn = await _snap()
			for id: int in party:
				var over: int = _lit(drawn, _over_hand(id))
				assert_eq(over, 0, "%s mends no more" % _name_of(id))
	_play_to(from + 68)
	assert_eq(_on_their_weapons(await _snap()), [2, 2, 2], "each has it again")
	_play_to(from + 80)
	drawn = await _snap()
	for id: int in party + [_user] as Array[int]:
		assert_gt(_flame_on(drawn, id), 5, "as tall as at first: %s" % _name_of(id))


## Of the three beside the Lamplighter, the nearest first: 0 for one on whose weapon nothing burns
## in [param drawn], 1 for an ember, 2 for a flame.
func _on_their_weapons(drawn: Dictionary[Vector2i, Color]) -> Array[int]:
	var found: Array[int] = []
	for hero: Hero in _sim.party.heroes:
		var tall: int = _flame_on(drawn, hero.id)
		found.append(2 if tall > 3 else mini(tall, 1))
	found.remove_at(2)  # the Lamplighter's own
	return found


## How tall the flame is in [param drawn] on what fighter [param id] holds.
func _flame_on(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	return TABLE.flame(drawn, _drawer().find(&"flame", _user), id)


## The pixels just over the hand that holds what fighter [param id] has.
func _over_hand(id: int) -> Rect2i:
	var sprite: CharacterSprite = _world.character(id)
	var hand: Vector2 = LamplighterWeapons.of(sprite.look.drawn_sheet).hand_of(sprite)
	return Rect2i(Vector2i(hand) - Vector2i(5, 9), Vector2i(11, 9))


## The last of the party stands by the wall: the pool that runs out under it ends there.
func _check_the_pool_ends_at_a_wall() -> void:
	_play_a_move(LIT, 4)
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	var column := Rect2i(_walls()[0 if _way > 0 else 1], _floor_row() - 5, 1, 5)
	assert_gt(_lit(drawn, column), 0, "the pool goes as far as the wall")
	column.position.x -= _way
	assert_eq(_lit(drawn, column), 0, "and no further")


## The pool lies under the ally, or with [param all] under everyone, and so does what each of them
## holds shine: all of it, on nobody else.
func _check_lies_under(all: bool, ally: int) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	var ends: Vector2i = _along_floor(drawn)
	for hero: Combatant in _battle.heroes:
		var under: bool = all or hero.id == ally
		var feet: int = roundi(_feet_of(hero.id).x)
		var who: String = _name_of(hero.id)
		assert_eq(feet > ends.x and feet < ends.y, under, "the pool is under %s" % who)
		var lit: int = TABLE.shine(drawn, _world.character(hero.id), _any())
		assert_eq(lit > 3, under, "what %s holds shines" % who)
		var light: Rect2i = _over_floor(feet, feet, 16, 6).grow_side(SIDE_BOTTOM, -4)
		var behind: int = _lit(await _snap(), light) - _lit(drawn, light)
		assert_eq(behind > 9, under, "light stands behind %s" % who)
	var big: int = TABLE.motes(drawn, 2, _floor_row())
	var motes: int = big if all else TABLE.motes(drawn, 1, _floor_row())
	assert_gt(motes, 2, "motes go up")
	assert_eq(big > 0, all, "which are bigger at night")
	var above: float = _feet_of(ally).x
	var over_head: Rect2i = _over_floor(above, above, 54, 3).grow_side(SIDE_BOTTOM, -44)
	assert_eq(_bright(drawn, over_head) > 4, all, "a small light is over its head")
	if not all:
		assert_almost_eq((ends.x + ends.y) / 2.0, above, 2.0, "its middle is the ally's place")
		assert_between(ends.y - ends.x, 50, 62, "and it is as wide as it opens")


## Each spark is on its way out of the pool, and at the nearest enemy alone as its blow lands.
func _check_flying_sparks(from: int) -> void:
	var near: Array[int] = [_battle.monsters[0].id]
	var way: Rect2i = _air_to(near[0])
	for lands: int in [15, 25]:
		_play_to(from + lands - 4)
		assert_eq(_lit(await _over_figures(), way), 0, "%d: nothing flies yet" % lands)
		_play_to(from + lands - 2)
		assert_gt(_lit(await _over_figures(), way), 8, "%d: it is on its way" % lands)
		_play_into(from + lands)
		await _check_seen_at(near, "a spark at %d" % lands)
		assert_gt(_bright(await _over_figures(), _about(near[0])), 4, "%d: a star there" % lands)
		_play_to(from + lands + 4)


## The pool draws together under the ally, and as it lands there is a flare at each enemy's feet.
func _check_last_flare(from: int, ally: int) -> void:
	_play_into(from + 38)
	_no_sparks()
	var ends: Vector2i = _along_floor(await _over_figures())
	assert_lt(ends.y - ends.x, 60, "the pool has drawn together")
	assert_between(roundi(_feet_of(ally).x), ends.x, ends.y, "under the ally")
	await _check_on_nobody("before the flare")
	_play_into(from + 39)
	var runs: Rect2i = _over_floor(_feet_of(ally).x, _feet_of(_foe_ids()[2]).x, 8)
	assert_gt(_bright(await _over_figures(), runs.grow_side(SIDE_BOTTOM, -3)), 4, "it runs out")
	_play_into(from + 40)
	await _check_seen_at(_foe_ids().slice(0, 3), "the flare")


## A critical hit of fighter [param id]'s throws sparks if what it holds [param shines], and no
## other hit does.
func _check_sparks_of(id: int, shines: bool) -> void:
	for critical: bool in [false, true]:
		assert_eq(_sparks_by(id, critical) > 0, critical and shines, "critical: %s" % critical)


## The sparks thrown as fighter [param id] strikes an enemy now.
func _sparks_by(id: int, critical: bool) -> int:
	_end_tick()
	_no_sparks()
	var on: Combatant = _battle.monsters[1]
	_battle.deal(_battle.combatant(id), on, 60, critical, Battle.Via.STRIKE)
	_play_frames(1)
	return _drawer().sparks()


## The air between the Lamplighter's lamp and fighter [param id], over what lies on the floor.
func _air_to(id: int) -> Rect2i:
	return _air_between(_feet_of(_user).x + 10.0 * _way, _feet_of(id).x)


## The air from 10 pixels past [param from] to 10 before [param to], over what lies on the floor.
func _air_between(from: float, to: float) -> Rect2i:
	var way: float = 10.0 * signf(to - from)
	return _over_floor(from + way, to - way, 70).grow_side(SIDE_BOTTOM, -8)


## The others of the party run in for [param ticks] ticks, two tiles apart as they stand.
func _run_in(ticks: int) -> void:
	for i: int in ticks:
		for hero: Combatant in _battle.heroes:
			if hero.id != _user:
				hero.x += 0.2 * _way
		_play_tick()


## But for what [LamplighterBehind] paints.
func _over_figures() -> Dictionary[Vector2i, Color]:
	var behind: Node2D = _drawer().get_node(^"Behind")
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## The ends of what lies on the floor in [param drawn].
func _along_floor(drawn: Dictionary[Vector2i, Color]) -> Vector2i:
	return TABLE.along_row(drawn, _floor_row() - 1)


# --- R4 ------------------------------------------------------------------------


## Cut short in any way, at any moment of a move, it has all its parts again at once, and what it
## has sent out still lands where it is seen.
func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in _four:
		_fight(_five_of_each())
		_check_a_step_ends_nothing(ability)
		_check_it_lets_go(ability, TABLE.MOMENTS[ability], &"moths" if ability == LIT else LIT)
		for middle: int in TABLE.WON_AT[ability]:
			_fight(_five_of_each())
			await _check_nothing_is_left(ability, middle)
		_fight(_five_of_each())
		await _check_it_needs_a_figure(ability)
		_fight(_five_of_each())
		await _check_what_is_out_still_lands(ability)


## The lantern has its moths while it stands and none is out.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	var act: ClassDrawer.Act = _drawer().find(MOTHS, _user)
	var out: LamplighterMoths.Out = _drawer().shape_of(act) if act != null else null
	var home: bool = out == null or (out.clouds.is_empty() and out.big == null)
	var stands: bool = not _world.character(_user).is_dead()
	assert_eq(_has_moths(), home and stands, "%s: its moths" % what)
	super(what, slack)


func _has_moths() -> bool:
	return (_world.character(_user).companion as LamplighterCompanion).has_moths()


## In the middle of [param ability] the Lamplighter walks a step and strikes: that ends nothing of
## what it has begun, and its figure is its own.
func _check_a_step_ends_nothing(ability: StringName) -> void:
	_play_a_move(ability, 1)
	var stood: float = _feet_of(_user).x
	_fighter().move_speed = 2.5
	for later: int in 8:
		_play_tick()
		if later == 2:
			assert_gt(absf(_feet_of(_user).x - stood), 2.0, "(it steps)")
			_fighter().move_speed = 0.0
			_fighter().state = Combatant.State.IDLE
			_fighter().attack_range = Battle.MELEE_REACH  # with it, from where it stands
			_fighter().ready_tick = _battle.tick
		elif later == 3:
			assert_ne(_world.bolts.strike_of(_class).stage, HeroStrike.Stage.REST, "its own strike")
		var what: String = "%s, a step and a strike, %d" % [ability, later]
		assert_not_null(_drawer().find(TABLE.LASTS[ability], _user), "%s: it goes on" % what)
		_check_it_is_whole(what)
	_let_it_be()


## Once a fight is won [param middle] ticks after a use of [param ability], what is in the air
## goes out there, what burns dies down, and a flame that was thrown is not lit again. A pool closes
## from the width it has, and who stood in the flash has a shadow in it. What shone is out, and the
## moths are home, soon after.
func _check_nothing_is_left(ability: StringName, middle: int) -> void:
	var aloft: bool = TABLE.ALOFT_AT.get(ability, -1) == middle
	_play_a_move(ability, middle)
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	var burns: int = _flame_on(drawn, _user)
	var dark: bool = _on_their_weapons(drawn) == [0, 0, 0]
	var lies: Vector2i = _along_floor(drawn)
	var ally: int = _battle.heroes[1].id
	_fell_all()
	for later: int in TABLE.HOME_IN:
		_play_tick()
		var what: String = "%s, %d, won %d ago" % [ability, middle, later]
		drawn = await _over_figures()
		assert_true(not dark or _on_their_weapons(drawn) == [0, 0, 0], "%s: it stays dark" % what)
		if later == 0:
			assert_eq(_drawer().sparks() > 0, aloft, "%s: what is in the air goes out" % what)
			assert_true(burns == 0 or _flame_on(drawn, _user) < burns, "%s: it dies down" % what)
			var ends: Vector2i = _along_floor(drawn)
			assert_eq(ends != TABLE.NOWHERE, ability == LIT and aloft, "%s: it closes" % what)
			assert_true(ends.x >= lies.x and ends.y <= lies.y, "%s: as wide at most" % what)
			if ability == DAZZLE and middle == 0:
				_check_shadows([ally], await _snap(), what)
		for act: ClassDrawer.Act in _drawer().acts():
			var is_out: bool = later < TABLE.OUT_IN or act.look == MOTHS
			assert_true(is_out, "%s: %s is out" % [what, act.look])
	assert_eq(_drawer().acts().size(), 0, "%s: nothing is left" % ability)


## A wind-up that comes to nothing ends there: what is in the air goes out, and the moths that are
## out fly home. With its target fallen it begins anew on that very tick, and they are of that one.
func test_r4_a_wind_up_in_vain() -> void:
	_tick_frames = 1
	var ways: Dictionary[String, Callable] = {
		"stunned": _stunned, "the fight is won": _win_now, "its target falls": _lose_its_target
	}
	for ability: StringName in _four:
		_fight(_five_of_each())
		for way: String in ways:
			var what: String = "%s, %s: " % [ability, way]
			_play_a_move(ability, -3 if ability == MOTHS else -2)
			await _snap()
			assert_eq(_drawer().acts().size(), 1, what + "(it winds up)")
			var begun: ClassDrawer.Act = _drawer().acts()[0]
			ways[way].call()
			assert_eq(_drawer().sparks() > 0, ability in [LIT, FLAME], what + "what flies goes out")
			var anew: bool = way == "its target falls"
			var home: bool = ability == MOTHS and not anew
			assert_eq(_drawer().acts().has(begun), home, what + "it is over")
			assert_eq(_drawer().acts().size(), 1 if anew or home else 0, what + "one, begun anew")
			if ability == MOTHS:
				var out: LamplighterMoths.Out = _drawer().shape_of(_drawer().acts()[0])
				assert_eq(out.clouds.size(), 4 if anew else 2, what + "two lots fly home")
				assert_eq(out.big != null, anew, what + "but not the big one")
				_play_to(_sim.tick + TABLE.BACK_IN)
				assert_eq(out.clouds.size(), 2 if anew else 0, what + "they are home")
			_let_it_be()


## The fight is won in its wind-up, of which nothing more comes.
func _win_now() -> void:
	_fighter().pending_action = null
	_fighter().state = Combatant.State.IDLE
	_hear_the_end()


## Whoever it winds up at is struck down, and it begins the next at once.
func _lose_its_target() -> void:
	var begun: ClassDrawer.Act = _drawer().acts()[0]
	_battle.combatant(begun.target).health = 1
	_let(begun.ability_id)
	_strike(_battle.heroes[0], _battle.combatant(begun.target), 1)
	_play_tick()


## All figures are taken out of the world as [param ability] goes on, before any time passes: what
## it had put on them is drawn on nobody.
func _check_it_needs_a_figure(ability: StringName) -> void:
	_play_a_move(ability, 1)
	assert_gt(_drawer().acts().size(), 0, "%s: (it goes on)" % ability)
	var stood: Array[Vector2i] = []
	for fighter: Combatant in _battle.heroes + _battle.monsters:
		if fighter.is_alive() and fighter.id != _user:
			stood.append(_mid(fighter.id))
	for id: int in _world.cast.sprites.keys():
		_world.cast.remove(id)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for middle: Vector2i in stood:
		var there := Rect2i(middle - Vector2i(3, 6), Vector2i(7, 12))
		assert_eq(_lit(drawn, there, [Color.WHITE]), 0, "%s: nothing on nobody" % ability)


## Whether the Lamplighter is stunned or falls as soon as it has used [param ability], the game
## skips a stretch then, or whoever it was used on falls, every landing of it that comes later is
## seen on whoever it reaches.
func _check_what_is_out_still_lands(ability: StringName) -> void:
	var ways: Dictionary[String, Callable] = {
		"stunned": _stunned,
		"fallen": _fell.bind(_user),
		"a stretch is skipped": _frame.bind(World.STALL_TICKS + 1),
		"its target falls": _fell_target.bind(TABLE.LASTS[ability]),
	}
	for way: String in ways:
		_play_a_move(ability, 0)
		ways[way].call()
		_end_tick()
		_shown.clear()
		for later: int in TABLE.LAST_LANDING:
			var before: int = _shown.size()
			_play_into(_sim.tick + 1)
			for shown: Shown in _shown.slice(before):
				var drawn: Dictionary[Vector2i, Color] = await _snap()
				for id: int in shown.reached:
					var what: Array = [ability, way, _name_of(id)]
					assert_gt(_lit(drawn, _about(id, 7)), 0, "%s, %s: seen at %s" % what)
			_end_tick()
		var least: int = 0 if way == "its target falls" else 1
		assert_gt(_shown.size(), least, "%s, %s: it lands" % [ability, way])
		_let_it_be()


## Whoever the ability with the act [param look] was used on falls.
func _fell_target(look: StringName) -> void:
	var on: int = _drawer().find(look, _user).target
	_fell(on)
	_play_frames()
	for act: ClassDrawer.Act in _drawer().acts():
		var out: LamplighterMoths.Out = _drawer().shape_of(act) as LamplighterMoths.Out
		if out != null:
			assert_lt(out.big.home, INF, "the big moth turns home")
			assert_true(out.clouds[1].on != on, "the second lot sits on another")


# --- R6 ------------------------------------------------------------------------


func test_r6_its_moment_in_the_showcase_shows_all_four() -> void:
	var showcase: Showcase = (load(SHOWCASE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(&"lamplighter_actions")
	while showcase.moment() == &"lamplighter_actions":
		showcase.advance(STEP)
	assert_has(showcase.evidence, &"lamplighter_actions", "each of its four was used")


# --- R8 ------------------------------------------------------------------------


## Two critical hits or three, the smaller first and last, over one enemy and over two: the biggest
## is large, and no other. So it is while the large one shows and as it has gone.
func test_r8_one_large_number_at_a_time() -> void:
	_fight()
	_calm()
	_stand_apart(LIT, TABLE.FURTHER)
	for what: String in TABLE.HITS:
		var hits: Array = TABLE.HITS[what][0]
		var written: Array = TABLE.HITS[what][1]
		_check_hits(hits, written, what)
		while not _texts(&"damage").is_empty():
			_play_frames(1)
	_check_hits([Vector3i(0, 0, 120)], ["120! large"], "one alone")
	while _texts(&"damage")[0].age < 0.7:  # it shows for one tick more
		_play_frames(1)
	_check_hits([Vector3i(0, 1, 50)], ["120! large", "50!"], "a smaller one while it shows")
	_check_hits([Vector3i(3, 0, 40)], ["50!", "40!"], "one smaller than what shows as it has gone")
	_check_hits([Vector3i(3, 0, 60)], ["50!", "40!", "60! large"], "and one bigger")


## [param hits] of [constant TABLE.HITS] are [param written] in the frame the last is seen in, the
## critical ones gold, the large one on top; and none hops there as it grows or gives the size up.
func _check_hits(hits: Array, written: Array, what: String) -> void:
	for hit: Vector3i in hits:
		_end_tick()
		_play_frames(hit.x * _tick_frames)
		_battle.record(SimEvent.Kind.HIT, _user, _foe_ids()[hit.y], absi(hit.z)).flag = hit.z > 0
	var middles: Dictionary[FxText, Vector2] = {}
	for number: FxText in _texts(&"damage"):
		middles[number] = number.rect().get_center() - number.moved_at(number.age)
	_play_frames(1)
	var found: Array[String] = []
	for number: FxText in _texts(&"damage"):
		var told: String = "%s, %s: " % [what, number.text]
		var large: bool = number.scale_factor > CombatEffects.NUMBER_SCALE
		found.append(number.text + (" large" if large else ""))
		var gold: bool = number.color == UiColours.colour(UiColours.GOLD)
		assert_eq(gold, number.text.ends_with("!"), told + "gold if it is critical")
		assert_eq(number.z_index, 1 if large else 0, told + "over the others")
		var at: Vector2 = number.rect().get_center() - number.moved_at(number.age)
		var was: Vector2 = middles.get(number, at)
		assert_lt(at.distance_to(was), 2.0, told + "it goes on as it went")
	assert_eq(found, written, what)
