extends HeroCardsFixture
## Acceptance tests for specs/410-the-lamplighter/spec.md: what its cards say is so in a fight (R2),
## each move is seen on its beat (R3) and lets go of its figure (R4).
## The tests over every hero hold R1, R6 and R7, and the tables of `dev.py parties` R5.

const SEED: int = 400
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/lamplighter.gd")
const SHOWCASE: String = "res://game/dev/showcase.tscn"
## Ticks after a won fight till what shone is out, and till the moths are home.
const OUT_IN: int = 3
const HOME_IN: int = 9
const LIT: StringName = &"lit_ground"
const MOTHS: StringName = &"moths"
const DAZZLE: StringName = &"dazzle"
const FLAME: StringName = &"pass_the_flame"
## When somebody strikes while an ability goes on, in ticks after its use, and the ticks a strike
## that is let go takes to land ([method _strike_into]).
const STRIKES: Dictionary[StringName, Array] = {&"lit_ground": [10, 46], &"dazzle": [15, 30]}
const SWING: int = 3
## Further than anybody stands, in tiles; where the enemies stand for what flies to them, and with
## the second within reach of what jumps over from the first.
const WIDE: float = 1000.0
const FURTHER: Array[float] = [4.0, 8.0, 12.0]
const BESIDE: Array[float] = [4.0, 5.9, 12.0]
## How far the Lamplighter stands from the wall behind it, in tiles: the last of its party is half a
## tile from that, and the first enemy as far from the other.
const IN_ROOM: float = 7.5
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, and
## twice while it goes on.
const MOMENTS: Dictionary[StringName, Array] = {
	&"lit_ground": [-1, 8, 30],
	&"moths": [-1, 12, 44],
	&"dazzle": [-1, 4, 12],
	&"pass_the_flame": [-1, 3, 58],
}
## What of each move goes on the longest.
const LASTS: Dictionary[StringName, StringName] = {
	&"lit_ground": &"light",
	&"moths": &"moths",
	&"dazzle": &"dazzle",
	&"pass_the_flame": &"flame",
}
## Ticks after a use by which the last of any move has landed.
const LAST_LANDING: int = 66
## The ends of what lies on the floor when nothing does.
const NOWHERE := Vector2i(100_000, -100_000)

## The way the enemies stand from the Lamplighter: 1 to the right, -1 to the left.
var _way: int = 1


func before_all() -> void:
	super()
	_of_class(&"lamplighter", SEED)


func before_each() -> void:
	super()
	_way = 1


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


## Everybody is hurt, so that what mends is seen to, and nobody is walked back from where the test
## stands it: the chamber is narrower than the ground they are spread over ([method _stand_apart]).
func _make_ready(_ability: StringName) -> void:
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle._left = -WIDE
	_battle._right = WIDE


## The Rogue strikes in the light and after it, and an enemy while it is blinded and after.
func _strike_into(ability: StringName, ticks: int) -> void:
	var at: Array = STRIKES.get(ability, [])
	var striker: Combatant = _battle.heroes[1]
	if ability == &"dazzle":
		striker = _battle.monsters[0]
	if at.has(ticks + SWING):
		striker.ready_tick = _battle.tick
		striker.windup_ticks = SWING - 1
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


## The calm fight goes the way of [member _way], with the party and the first enemy in the room.
func _stand_apart(ability: StringName, apart: Array[float] = APART) -> void:
	super(ability, apart)
	if _way < 0:
		_turn_about()
	var walls: Vector2i = _walls()
	var behind: float = walls.x if _way > 0 else walls.y + 1
	var by: float = behind / World.TILE + IN_ROOM * _way - _fighter().x
	for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
		fighter.x += by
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
		var poses: Dictionary[StringName, PixelSheet] = HeroPoses.of(
			class_id, sprite.look.drawn_sheet
		)
		assert_true(poses.has(&""), "(the figure is among its poses)")
		for pose: StringName in poses:
			var held: LamplighterWeapons = LamplighterWeapons.of(poses[pose])
			if pose != &"bare":
				var what: String = "%s %s" % [class_id, pose]
				assert_gt(held.lit.size(), 1, "%s: something shines" % what)
				assert_gt(held.flames.size(), 0, "%s: a flame stands on it" % what)
			assert_ne(held.hand, Vector2.ZERO, "%s %s: a hand holds it" % [class_id, pose])


## A guardian is too heavy to be sent at its neighbour or turned round with its blow: it shudders
## where it stands.
func test_r3_a_guardian_stays_in_its_place() -> void:
	_fight(_five_of_each())
	_calm()
	var guardian: Combatant = _battle.monsters[0]
	guardian.def_id = &"slime_king"
	_world.cast.remove(guardian.id)
	_world.guardians.note(_sim)
	_stand_apart(DAZZLE, FURTHER)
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
		off = maxf(off, absf(_leans(id)))
		as_it_is = as_it_is and figure.rotation == 0.0 and sprite.loans.squeezed == Vector2.ONE
	assert_eq(off, 1.0, "%s: it shudders" % what)
	assert_true(as_it_is, "%s: and stands as it did" % what)


## The light falls out of the lamp and is at the ally's feet as it lands. A pool of it opens there,
## goes along while the ally runs in, and lies where it first stands. What the ally holds shines
## for as long as it is keen, and its critical hits throw sparks.
##
## With its augments the pool lies under the whole party and what each of them holds shines; a beam
## goes along with the ally, for longer; a spark is at the nearest enemy as each blow lands
## ([method _check_flying_sparks]); and the pool draws together and flares at the feet of them all.
func _check_lit_ground(all: bool) -> void:
	_stand_apart(LIT, FURTHER)
	var ally: int = _battle.heroes[1].id
	_cast(LIT, SimEvent.Kind.ABILITY_STARTED)
	_run_in(3)
	assert_eq(_along_floor(await _in_front()), NOWHERE, "nothing is on the floor yet")
	assert_gt((await _in_front()).size(), 5, "the light is in the lamp")
	var from: int = _cast(LIT).tick
	var ends: Vector2i = _along_floor(await _in_front())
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
		ends = _along_floor(await _in_front())
		var middle: float = (ends.x + ends.y) / 2.0
		assert_almost_eq(middle, stood, 1.0, "the pool lies where the ally stood first")
	_play_into(from + 40)
	var drawn: Dictionary[Vector2i, Color] = await _in_front()
	for hero: Combatant in _battle.heroes:
		var shines: bool = all and hero.id == ally
		assert_eq(_shine(drawn, hero.id) > 0, shines, "4 s: %s" % _name_of(hero.id))
	_check_sparks_of(ally, all)
	if all:
		_play_to(from + 56)
		assert_gt(_shine(await _in_front(), ally), 3, "what it holds shines for 6 s")
	_play_to(from + (66 if all else 46))
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## They are on their way in the wind-up, one after another, while the lantern has none of its own;
## the first is on the strongest enemy as it is marked, and soon all of them are there, opening and
## closing their wings. At a hit on it they flutter up and sit again; at the end they fly home.
##
## With its augments a second lot is on the enemy beside it as that is marked; the big one is in its
## middle as each of its blows lands ([method _check_the_big_moth]); there is one more hole in it
## each second ([method _check_holes]); and at the end they are on the next enemy as that is marked,
## for as long as they were on the first.
func _check_moths(all: bool) -> void:
	_stand_apart(MOTHS, FURTHER)
	var strongest: int = _battle.monsters[2].id
	var beside: int = _battle.monsters[1].id
	var marked: Array[int] = [strongest]
	if all:
		marked.append(beside)
	_cast(MOTHS, SimEvent.Kind.ABILITY_STARTED)
	var out: Array[int] = []
	for i: int in 3:
		_play_tick()
		out.append(_flying(await _snap()))
	assert_true(out[0] < out[1] and out[1] < out[2], "more and more are on their way: %s" % [out])
	assert_true(_world.character(_user).companion.taken, "and the lantern has none")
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
	else:
		await _check_they_flutter(from + 20, strongest)
		_play_to(from + 53)
		assert_gt(_flying(await _snap()), 5, "they are on their way home")
	if all:
		_play_into(from + 50)
		drawn = await _snap()
		assert_gt(_sitting(drawn, beside), 0.0, "the first is on the next as it is marked")
		for later: int in [60, 98]:
			_play_to(from + later)
			await _check_seen_at([beside], "they are there, %d" % later)
	_play_to(from + (111 if all else 61))
	assert_eq((await _snap()).size(), 0, "nothing is left")
	assert_false(_world.character(_user).companion.taken, "the lantern has its own again")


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


## The share of the seats on fighter [param id] that have a moth on them in [param drawn]. They sit
## where it was as the drawer read it: by the time it is drawn any part of it may have breathed a
## pixel up or down.
func _sitting(drawn: Dictionary[Vector2i, Color], id: int) -> float:
	var sprite: CharacterSprite = _world.character(id)
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	var seats: PackedVector2Array = body.seats.duplicate()
	body.bring_to_world(sprite, body.seats, seats)
	var found: int = 0
	for seat: Vector2 in seats:
		var near := Rect2i(Vector2i(seat) + Vector2i.UP, Vector2i(1, 3))
		found += 1 if _lit(drawn, near, _any()) > 0 else 0
	return float(found) / seats.size()


## The big one dives and is in the middle of fighter [param id] as each of its three blows lands,
## and out beside it a quarter of the way to the next.
func _check_the_big_moth(from: int, id: int) -> void:
	for blow: int in 3:
		_play_to(from + 9 + 12 * blow)
		var dives: int = _big_moth_at(await _snap(), id)
		_play_into(from + 10 + 12 * blow)
		var struck: int = _big_moth_at(await _snap(), id)
		_play_to(from + 14 + 12 * blow)
		var out: int = _big_moth_at(await _snap(), id)
		assert_gt(dives, out + 15, "it dives: %d" % blow)
		assert_gt(struck, out + 15, "it strikes: %d" % blow)


## Of [param drawn], the lit pixels where the big one is as it strikes fighter [param id].
func _big_moth_at(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	return _lit(drawn, Rect2i(_mid(id) - Vector2i(7, 4), Vector2i(15, 9)), _any())


## One more hole is in fighter [param id] each second from the use on.
func _check_holes(from: int, id: int) -> void:
	_play_to(from + 44)
	var sprite: CharacterSprite = _world.character(id)
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	var holes: PackedVector2Array = body.holes.duplicate()
	assert_eq(holes.size(), 5, "one for each second")
	body.bring_to_world(sprite, body.holes, holes)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for hole: Vector2 in holes:
		assert_true(drawn.has(Vector2i(hole)), "a hole at %s" % hole)


## The lit pixels of [param drawn] in the air between the Lamplighter and the strongest enemy, and
## near nobody.
func _flying(drawn: Dictionary[Vector2i, Color]) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		var near: bool = false
		for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
			near = near or absf(_feet_of(fighter.id).x - place.x) < 18.0
		found += 0 if near else 1
	return found


## Light is drawn into the lamp and nothing is anywhere else. As it is used the lamp flashes far and
## wide, the floor is lit but for a shadow behind each who stands in the light, and every enemy sees
## stars. The flash is gone within half a second; the stars turn while they are blinded, and one
## that strikes by then strikes the other way ([method _check_it_turns_round]).
##
## With its augments the shadow of each stands over it while it is stunned; each goes for the one
## beside it, and is cut as that blow lands; the lamp flashes once more as they are blinded anew; a
## rim stands before each ally while it is shielded; and what is lit of their edges burns away.
func _check_dazzle(all: bool) -> void:
	_stand_apart(DAZZLE, FURTHER)
	var foes: Array[int] = _foe_ids().slice(0, 3)
	_cast(DAZZLE, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 3)
	assert_gt((await _in_front()).size(), 8, "light is drawn into the lamp")
	assert_eq(_along_floor(await _snap()), NOWHERE, "and none is on the floor")
	await _check_seen_at([], "before the flash")
	var from: int = _cast(DAZZLE).tick
	await _check_seen_at(foes, "they are blinded")
	await _check_the_flash(foes[0], "the flash")
	_play_to(from + 5)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(drawn, _round_the_lamp()), 0, "the flash is over")
	var before_them: Dictionary[Vector2i, Color] = await _in_front()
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
	await _check_seen_at([], "they see again")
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
	for id: int in [first, _battle.heroes[1].id] as Array[int]:
		var feet := Vector2i(roundi(_feet_of(id).x), _floor_row() - 1)
		var away := Vector2i(1 if feet.x > _feet_of(_user).x else -1, 0)
		var before: Color = drawn.get(feet - away * 4, Color.BLACK)
		var shadow: Color = drawn.get(feet + away * 4, Color.WHITE)
		assert_true(_any().has(before), "%s: light before %s" % [what, _name_of(id)])
		# One that stands up from there may lay the edge of its own over it.
		var dark: Array[Color] = [_drawer().dark, _tone().dim]
		assert_has(dark, shadow, "%s: a shadow behind %s" % [what, _name_of(id)])


## The air and the floor about the Lamplighter's lamp, but not where its own rim stands.
func _round_the_lamp() -> Rect2i:
	var x: float = _feet_of(_user).x + 20.0 * _way
	return _over_floor(x, x + 20.0 * _way, 70)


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
		ways.append(signf(_leans(id)) * _way)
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
		assert_eq(_leans(id), 0.0, "%s is back at its place" % _name_of(id))


## How far the figure of fighter [param id] is drawn from its place, in pixels.
func _leans(id: int) -> float:
	var mirror := _world.character(id).get_node(^"Mirror") as Node2D
	return mirror.position.x - (0.0 if mirror.scale.x > 0.0 else 1.0)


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


## The share of the edges of [param foes] that glows.
func _edges_lit(foes: Array[int]) -> float:
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var found: float = 0.0
	for id: int in foes:
		found += _edge_lit(drawn, id) / foes.size()
	return found


## The share of the edge of fighter [param id] toward the lamp that is lit in [param drawn].
func _edge_lit(drawn: Dictionary[Vector2i, Color], id: int) -> float:
	var sprite: CharacterSprite = _world.character(id)
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	var edge: PackedVector2Array = body.edge_of(sprite, _way < 0).duplicate()
	body.bring_to_world(sprite, body.edge_of(sprite, _way < 0), edge)
	var found: int = 0
	for spot: Vector2 in edge:
		found += 1 if _any().has(drawn.get(Vector2i(spot), _drawer().dark)) else 0
	return float(found) / edge.size()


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
	var sprite: CharacterSprite = _world.character(id)
	var top: Vector2 = LamplighterBody.of(sprite.look.drawn_sheet).top_of(sprite)
	return _lit(drawn, Rect2i(roundi(sprite.position.x) - 14, roundi(top.y) - 12, 32, 9))


## An enemy that is alone swings its blow all the way round itself, over its head, and is cut.
func _check_one_alone() -> void:
	_stand_apart(DAZZLE, FURTHER)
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
## are keen, and each blow of theirs throws sparks.
##
## With its augments the flames are twice as tall; the one on the enemy hops over to the one beside
## it; motes go up from every hand while they mend; as they die down each ally throws its flame, to
## be at the nearest enemy as a blow lands ([method _check_last_throw]), and it goes round again.
func _check_pass_the_flame(all: bool) -> void:
	_stand_apart(FLAME, BESIDE)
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
	await _check_it_jumps(all, foes)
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
	await _check_seen_at([], "it burns no more")
	if all:
		await _check_last_throw(from, foes[0], party)
	_play_to(from + (102 if all else 62))
	assert_eq((await _snap()).size(), 0, "nothing is left")
	assert_eq(_sparks_by(_user, false), 0, "and no blow throws sparks")


## It hops over from the first ally to the second, and with [param all] from the first of
## [param foes] to the second, which has an ember until then.
func _check_it_jumps(all: bool, foes: Array[int]) -> void:
	var over: Rect2i = _air_between(_feet_of(foes[0]).x, _feet_of(foes[1]).x)
	var heroes: Array[Combatant] = _battle.heroes
	var along: Rect2i = _air_between(_feet_of(heroes[0].id).x, _feet_of(heroes[1].id).x)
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
	for hero: Combatant in _battle.heroes:
		if hero.id != _user:
			var tall: int = _flame_on(drawn, hero.id)
			found.append(2 if tall > 3 else mini(tall, 1))
	return found


## How many rows of light stand on each other in [param drawn] where the flame is highest on what
## fighter [param id] holds: for the Lamplighter in its lamp.
func _flame_on(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	var act: ClassDrawer.Act = _drawer().find(&"flame", _user)
	if act == null:
		return 0
	var look := act.shown_by as LamplighterPassTheFlame
	var foot := Vector2i(look.held_by(act, id).round())
	var rows: int = 0
	while _lit(drawn, Rect2i(foot - Vector2i(1, rows), Vector2i(3, 1))) > 0:
		rows += 1
	return rows


## The pixels just over the hand that holds what fighter [param id] has.
func _over_hand(id: int) -> Rect2i:
	var sprite: CharacterSprite = _world.character(id)
	var hand: Vector2 = LamplighterWeapons.of(sprite.look.drawn_sheet).hand_of(sprite)
	return Rect2i(Vector2i(hand) - Vector2i(5, 9), Vector2i(11, 9))


## The last of the party stands by the wall: the pool that runs out under it ends there.
func _check_the_pool_ends_at_a_wall() -> void:
	_play_a_move(LIT, 4)
	var drawn: Dictionary[Vector2i, Color] = await _in_front()
	var column := Rect2i(_walls()[0 if _way > 0 else 1], _floor_row() - 5, 1, 5)
	assert_gt(_lit(drawn, column), 0, "the pool goes as far as the wall")
	column.position.x -= _way
	assert_eq(_lit(drawn, column), 0, "and no further")


## The pool lies under the ally, or with [param all] under everyone, and so does what each of them
## holds shine: all of it, on nobody else.
func _check_lies_under(all: bool, ally: int) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _in_front()
	var ends: Vector2i = _along_floor(drawn)
	for hero: Combatant in _battle.heroes:
		var under: bool = all or hero.id == ally
		var feet: int = roundi(_feet_of(hero.id).x)
		var who: String = _name_of(hero.id)
		assert_eq(feet > ends.x and feet < ends.y, under, "the pool is under %s" % who)
		assert_eq(_shine(drawn, hero.id) > 3, under, "what %s holds shines" % who)
		var light: Rect2i = _over_floor(feet, feet, 16, 6).grow_side(SIDE_BOTTOM, -4)
		assert_eq(await _behind_in(light) > 9, under, "light stands behind %s" % who)
	assert_gt(_motes(drawn, 2 if all else 1), 2, "motes go up")
	assert_eq(_motes(drawn, 2) > 0, all, "which are bigger at night")
	var above: float = _feet_of(ally).x
	var over_head: Rect2i = _over_floor(above, above, 54, 3).grow_side(SIDE_BOTTOM, -44)
	assert_eq(_bright(drawn, over_head) > 4, all, "a small light is over its head")
	var middle: float = (ends.x + ends.y) / 2.0
	if not all:
		assert_almost_eq(middle, _feet_of(ally).x, 2.0, "its middle is the ally's place")
		assert_between(ends.y - ends.x, 50, 62, "and it is as wide as it opens")


## The motes in [param drawn] that are [param size] pixels a side, with nothing next to them.
func _motes(drawn: Dictionary[Vector2i, Color], size: int) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		var alone: bool = place.y < _floor_row() - 5
		for x: int in range(-1, size + 1):
			for y: int in range(-1, size + 1):
				var its_own: bool = mini(x, y) >= 0 and maxi(x, y) < size
				alone = alone and drawn.has(place + Vector2i(x, y)) == its_own
		found += 1 if alone else 0
	return found


## Each spark is on its way out of the pool, and at the nearest enemy alone as its blow lands.
func _check_flying_sparks(from: int) -> void:
	var near: Array[int] = [_battle.monsters[0].id]
	var way: Rect2i = _air_to(near[0])
	for lands: int in [15, 25]:
		_play_to(from + lands - 4)
		assert_eq(_lit(await _in_front(), way), 0, "%d: nothing flies yet" % lands)
		_play_to(from + lands - 2)
		assert_gt(_lit(await _in_front(), way), 8, "%d: it is on its way" % lands)
		_play_into(from + lands)
		await _check_seen_at(near, "a spark at %d" % lands)
		assert_gt(_bright(await _in_front(), _about(near[0])), 4, "%d: a star there" % lands)
		_play_to(from + lands + 4)


## The pool draws together under the ally, and as it lands there is a flare at each enemy's feet.
func _check_last_flare(from: int, ally: int) -> void:
	_play_into(from + 38)
	_no_sparks()
	var ends: Vector2i = _along_floor(await _in_front())
	assert_lt(ends.y - ends.x, 60, "the pool has drawn together")
	assert_between(roundi(_feet_of(ally).x), ends.x, ends.y, "under the ally")
	await _check_seen_at([], "before the flare")
	_play_into(from + 39)
	var runs: Rect2i = _over_floor(_feet_of(ally).x, _feet_of(_foe_ids()[2]).x, 8)
	assert_gt(_bright(await _in_front(), runs.grow_side(SIDE_BOTTOM, -3)), 4, "it runs out")
	_play_into(from + 40)
	await _check_seen_at(_foe_ids().slice(0, 3), "the flare")


## A critical hit of fighter [param id]'s throws sparks if what it holds [param shines], and no
## other hit does.
func _check_sparks_of(id: int, shines: bool) -> void:
	for critical: bool in [false, true]:
		var thrown: int = _sparks_by(id, critical)
		assert_eq(thrown > 0, critical and shines, "critical: %s" % critical)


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


## How many pixels lie in [param box] behind the figures alone, in this frame.
func _behind_in(box: Rect2i) -> int:
	var all: int = _lit(await _snap(), box)
	return all - _lit(await _in_front(), box)


## What the drawer has over the figures in this frame.
func _in_front() -> Dictionary[Vector2i, Color]:
	var behind: Node2D = _drawer().get_node(^"Behind")
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## The leftmost and the rightmost of [param drawn] in the lowest row over the floor, or
## [constant NOWHERE].
func _along_floor(drawn: Dictionary[Vector2i, Color]) -> Vector2i:
	var ends: Vector2i = NOWHERE
	for place: Vector2i in drawn:
		if place.y == _floor_row() - 1:
			ends = Vector2i(mini(ends.x, place.x), maxi(ends.y, place.x))
	return ends


## How many of the lit pixels of what fighter [param id] holds have light on them in [param drawn].
func _shine(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	var sprite: CharacterSprite = _world.character(id)
	var held: LamplighterWeapons = LamplighterWeapons.of(sprite.look.drawn_sheet)
	var to_world: Transform2D = held.to_world(sprite)
	var found: int = 0
	for spot: Vector2 in held.lit:
		var at := Vector2i((to_world * (spot + LamplighterSpots.CENTRE)).floor())
		found += 1 if _any().has(drawn.get(at, _drawer().dark)) else 0
	return found


# --- R4 ------------------------------------------------------------------------


## Cut short in any way, at any moment of a move, it has all its parts again at once, and what it
## has sent out still lands where it is seen.
func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in MOMENTS:
		_fight(_five_of_each())
		_check_it_goes_along(ability)
		_check_it_lets_go(ability, MOMENTS[ability], &"moths" if ability == LIT else LIT)
		_fight(_five_of_each())
		_check_nothing_is_left(ability)
		_fight(_five_of_each())
		await _check_it_needs_a_figure(ability)
		_fight(_five_of_each())
		await _check_what_is_out_still_lands(ability)


## The moths that are out are no part of its figure: the lantern has them when none is.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	var companion: HeroCompanion = _world.character(_user).companion
	var act: ClassDrawer.Act = _drawer().find(MOTHS, _user)
	var out: LamplighterMoths.Out = _drawer().shape_of(act) if act != null else null
	var some: bool = out != null and not (out.clouds.is_empty() and out.big == null)
	assert_eq(companion.taken, some, "%s: its moths" % what)
	companion.taken = false
	super(what, slack)


## In the middle of [param ability] the Lamplighter walks a step and strikes: that ends nothing of
## what it has begun, and its figure is its own.
func _check_it_goes_along(ability: StringName) -> void:
	_play_a_move(ability, 1)
	var stood: float = _feet_of(_user).x
	_fighter().move_speed = 2.5
	for later: int in 8:
		_play_tick()
		if later == 2:
			assert_gt(absf(_feet_of(_user).x - stood), 2.0, "(it steps)")
			_fighter().move_speed = 0.0
			var foe: int = _foe_ids()[0]
			var at: int = _fighter().windup_ticks
			_hear([SimEvent.new(SimEvent.Kind.ATTACK_STARTED, _sim.tick, _user, foe, at)])
			assert_true(_world.character(_user).is_attacking(), "(it strikes)")
		var what: String = "%s, a step and a strike, %d" % [ability, later]
		assert_not_null(_drawer().find(LASTS[ability], _user), "%s: it goes on" % what)
		_check_it_is_whole(what)
	_let_it_be()


## Once a fight is won in the middle of [param ability] what shone is out, and the moths are home
## soon after.
func _check_nothing_is_left(ability: StringName) -> void:
	var middle: int = MOMENTS[ability][1]
	_play_a_move(ability, middle)
	_fell_all()
	for later: int in HOME_IN:
		_play_tick()
		for act: ClassDrawer.Act in _drawer().acts():
			assert_true(later < OUT_IN or act.look == MOTHS, "%s: %s is out" % [ability, act.look])
	assert_eq(_drawer().acts().size(), 0, "%s: nothing is left" % ability)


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
		"its target falls": _fell_target.bind(LASTS[ability]),
	}
	for way: String in ways:
		_play_a_move(ability, 0)
		ways[way].call()
		_end_tick()
		_shown.clear()
		for later: int in LAST_LANDING:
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
