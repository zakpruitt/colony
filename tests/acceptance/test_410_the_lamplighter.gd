extends HeroCardsFixture
## Acceptance tests for specs/410-the-lamplighter/spec.md: what its cards say is so in a fight (R2),
## each move is seen on its beat (R3) and lets go of its figure (R4).
## The tests over every hero hold R1, R6 and R7, and the tables of `dev.py parties` R5.

const SEED: int = 410
const LIT: StringName = &"lit_ground"
const MOTHS: StringName = &"moths"
const DAZZLE: StringName = &"dazzle"
## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Lamplighter deals 10, each hero has 600 of its 1,000 health, and three
## enemies stand a tile apart, the first the nearest, the third the strongest. What it lands while
## it is keen by its own light is critical at times, and twice as much. Of an ordinary strike it is
## told whether it is critical, not for how much ([method _worded]).
const SEEN: Dictionary[StringName, Array] = {
	&"lit_ground":
	[
		[
			"0.0 rogue keen 1.00",
			"1.0 rogue strikes enemy 1, critical",
			"4.0 rogue keen no more",
			"4.6 rogue strikes enemy 1",
		],
		[
			"0.0 cleric keen 0.50",
			"0.0 knight keen 0.50",
			"0.0 lamplighter keen 0.50",
			"0.0 rogue keen 1.00",
			"0.0 rogue mending 30.00",
			"0.5 lamplighter hits enemy 1 for 12",
			"1.0 lamplighter heals rogue by 30",
			"1.0 rogue strikes enemy 1, critical",
			"1.5 lamplighter hits enemy 1 for 12",
			"2.0 lamplighter heals rogue by 30",
			"2.5 lamplighter hits enemy 1 for 12",
			"3.0 lamplighter heals rogue by 30",
			"3.5 lamplighter hits enemy 1 for 12",
			"4.0 lamplighter heals rogue by 30",
			"4.0 cleric keen no more",
			"4.0 enemy 1 burning 6.00",
			"4.0 enemy 2 burning 6.00",
			"4.0 enemy 3 burning 6.00",
			"4.0 knight keen no more",
			"4.0 lamplighter keen no more",
			"4.0 rogue mending no more",
			"4.6 rogue strikes enemy 1, critical",
			"5.0 lamplighter hits enemy 1 for 6",
			"5.0 lamplighter hits enemy 2 for 6",
			"5.0 lamplighter hits enemy 3 for 6",
			"6.0 lamplighter hits enemy 1 for 6",
			"6.0 lamplighter hits enemy 2 for 6",
			"6.0 lamplighter hits enemy 3 for 6",
			"6.0 rogue keen no more",
			"7.0 lamplighter hits enemy 1 for 6",
			"7.0 lamplighter hits enemy 2 for 6",
			"7.0 lamplighter hits enemy 3 for 6",
			"8.0 lamplighter hits enemy 1 for 6",
			"8.0 lamplighter hits enemy 2 for 6",
			"8.0 lamplighter hits enemy 3 for 6",
			"8.0 enemy 1 burning no more",
			"8.0 enemy 2 burning no more",
			"8.0 enemy 3 burning no more",
		],
	],
	&"moths":
	[
		[
			"0.0 enemy 3 marked 1.30",
			"5.0 enemy 3 marked no more",
		],
		[
			"0.0 enemy 2 marked 1.30",
			"0.0 enemy 3 blinded 0.40",
			"0.0 enemy 3 marked 1.30",
			"0.0 enemy 3 weakened 0.80",
			"1.0 lamplighter hits enemy 3 for 20",
			"2.2 lamplighter hits enemy 3 for 20",
			"3.4 lamplighter hits enemy 3 for 20",
			"5.0 enemy 3 blinded no more",
			"5.0 enemy 3 marked no more",
			"5.0 enemy 3 weakened no more",
			"10.0 enemy 2 marked no more",
		],
	],
	&"dazzle":
	[
		[
			"0.0 enemy 1 blinded 1.00",
			"0.0 enemy 2 blinded 1.00",
			"0.0 enemy 3 blinded 1.00",
			"1.5 enemy 1 misses knight",
			"2.5 enemy 1 blinded no more",
			"2.5 enemy 2 blinded no more",
			"2.5 enemy 3 blinded no more",
			"3.0 enemy 1 strikes knight",
		],
		[
			"0.0 cleric shielded 80.00",
			"0.0 enemy 1 blinded 1.00",
			"0.0 enemy 1 burning 5.00",
			"0.0 enemy 1 stunned",
			"0.0 enemy 2 blinded 1.00",
			"0.0 enemy 2 burning 5.00",
			"0.0 enemy 2 stunned",
			"0.0 enemy 3 blinded 1.00",
			"0.0 enemy 3 burning 5.00",
			"0.0 enemy 3 stunned",
			"0.0 knight shielded 80.00",
			"0.0 lamplighter shielded 80.00",
			"0.0 rogue shielded 80.00",
			"1.0 lamplighter hits enemy 1 for 5",
			"1.0 lamplighter hits enemy 2 for 5",
			"1.0 lamplighter hits enemy 3 for 5",
			"1.0 enemy 1 stunned no more",
			"1.0 enemy 2 stunned no more",
			"1.0 enemy 3 stunned no more",
			"1.2 lamplighter hits enemy 1 for 15",
			"1.2 lamplighter hits enemy 2 for 15",
			"1.2 lamplighter hits enemy 3 for 15",
			"1.5 enemy 1 misses knight",
			"2.0 lamplighter hits enemy 1 for 5",
			"2.0 lamplighter hits enemy 2 for 5",
			"2.0 lamplighter hits enemy 3 for 5",
			"3.0 lamplighter hits enemy 1 for 5",
			"3.0 lamplighter hits enemy 2 for 5",
			"3.0 lamplighter hits enemy 3 for 5",
			"3.0 enemy 1 misses knight",
			"4.0 lamplighter hits enemy 1 for 5",
			"4.0 lamplighter hits enemy 2 for 5",
			"4.0 lamplighter hits enemy 3 for 5",
			"4.0 enemy 1 burning no more",
			"4.0 enemy 2 burning no more",
			"4.0 enemy 3 burning no more",
			"4.5 enemy 1 blinded no more",
			"4.5 enemy 2 blinded no more",
			"4.5 enemy 3 blinded no more",
			"5.0 cleric shielded no more",
			"5.0 knight shielded no more",
			"5.0 lamplighter shielded no more",
			"5.0 rogue shielded no more",
		],
	],
	&"pass_the_flame":
	[
		[
			"0.0 cleric keen 0.25",
			"0.0 enemy 1 burning 8.00",
			"0.0 knight keen 0.25",
			"0.0 lamplighter keen 0.25",
			"0.0 rogue keen 0.25",
			"1.0 lamplighter hits enemy 1 for 8",
			"2.0 lamplighter hits enemy 1 for 8",
			"3.0 lamplighter hits enemy 1 for 8",
			"4.0 lamplighter hits enemy 1 for 8",
			"4.0 enemy 1 burning no more",
			"6.0 cleric keen no more",
			"6.0 knight keen no more",
			"6.0 lamplighter keen no more",
			"6.0 rogue keen no more",
		],
		[
			"0.0 cleric keen 0.40",
			"0.0 cleric mending 15.00",
			"0.0 enemy 1 burning 8.00",
			"0.0 enemy 2 burning 6.00",
			"0.0 enemy 3 burning 6.00",
			"0.0 knight keen 0.40",
			"0.0 knight mending 15.00",
			"0.0 lamplighter keen 0.40",
			"0.0 lamplighter mending 15.00",
			"0.0 rogue keen 0.40",
			"0.0 rogue mending 15.00",
			"1.0 lamplighter heals knight by 15",
			"1.0 lamplighter heals rogue by 15",
			"1.0 lamplighter heals lamplighter by 15",
			"1.0 lamplighter heals cleric by 15",
			"1.0 lamplighter hits enemy 1 for 14",
			"1.0 lamplighter hits enemy 2 for 6",
			"1.0 lamplighter hits enemy 3 for 6",
			"2.0 lamplighter heals knight by 15",
			"2.0 lamplighter heals rogue by 15",
			"2.0 lamplighter heals lamplighter by 15",
			"2.0 lamplighter heals cleric by 15",
			"2.0 lamplighter hits enemy 1 for 14",
			"2.0 lamplighter hits enemy 2 for 6",
			"2.0 lamplighter hits enemy 3 for 6",
			"3.0 lamplighter heals knight by 15",
			"3.0 lamplighter heals rogue by 15",
			"3.0 lamplighter heals lamplighter by 15",
			"3.0 lamplighter heals cleric by 15",
			"3.0 lamplighter hits enemy 1 for 14",
			"3.0 lamplighter hits enemy 2 for 6",
			"3.0 lamplighter hits enemy 3 for 6",
			"4.0 lamplighter heals knight by 15",
			"4.0 lamplighter heals rogue by 15",
			"4.0 lamplighter heals lamplighter by 15",
			"4.0 lamplighter heals cleric by 15",
			"4.0 lamplighter hits enemy 1 for 14",
			"4.0 lamplighter hits enemy 2 for 6",
			"4.0 lamplighter hits enemy 3 for 6",
			"4.0 enemy 1 burning no more",
			"4.0 enemy 2 burning no more",
			"4.0 enemy 3 burning no more",
			"5.0 lamplighter heals knight by 15",
			"5.0 lamplighter heals rogue by 15",
			"5.0 lamplighter heals lamplighter by 15",
			"5.0 lamplighter heals cleric by 15",
			"6.0 lamplighter heals knight by 15",
			"6.0 lamplighter heals rogue by 15",
			"6.0 lamplighter heals lamplighter by 15",
			"6.0 lamplighter heals cleric by 15",
			"6.0 lamplighter hits enemy 1 for 16",
			"6.0 cleric mending no more",
			"6.0 knight mending no more",
			"6.0 lamplighter mending no more",
			"6.0 rogue mending no more",
			"6.1 lamplighter hits enemy 1 for 8",
			"6.2 lamplighter hits enemy 1 for 8",
			"6.3 lamplighter hits enemy 1 for 16",
			"10.0 cleric keen no more",
			"10.0 knight keen no more",
			"10.0 lamplighter keen no more",
			"10.0 rogue keen no more",
		],
	],
}
## When somebody strikes while an ability goes on, in ticks after its use, and the ticks a strike
## that is let go takes to land ([method _strike_into]).
const STRIKES: Dictionary[StringName, Array] = {&"lit_ground": [10, 46], &"dazzle": [15, 30]}
const SWING: int = 3
## Further than anybody stands, in tiles, and where the enemies stand for what flies to them.
const WIDE: float = 1000.0
const FURTHER: Array[float] = [4.0, 8.0, 12.0]
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, and
## twice while it goes on.
const MOMENTS: Dictionary[StringName, Array] = {
	&"lit_ground": [-1, 8, 30],
	&"moths": [-1, 12, 44],
	&"dazzle": [-1, 4, 12],
}
## Ticks after a use by which the last of any move has landed.
const LAST_LANDING: int = 66
## The ends of what lies on the floor when nothing does.
const NOWHERE := Vector2i(100_000, -100_000)


func before_all() -> void:
	super()
	_of_class(&"lamplighter", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(SEEN)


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


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		await _check_lit_ground(all)
		await _check_moths(all)
		await _check_dazzle(all)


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
	assert_gt(_lit(drawn, _about(strongest, 9)), 0, "the first is there as it is marked")
	assert_eq(_lit(drawn, _about(beside, 9)) > 0, all, "of a second lot too")
	_play_to(from + 9)
	await _check_seen_at(marked, "they are all there")
	if all:
		await _check_the_big_moth(from, strongest)
		await _check_holes(from, strongest)
		_play_to(from + 48)
	else:
		await _check_they_flutter(from + 20, strongest)
		_play_to(from + 53)
	assert_gt(_flying(await _snap()), 5, "they are on their way again")
	if all:
		_play_into(from + 50)
		drawn = await _snap()
		assert_gt(_lit(drawn, _about(beside, 9)), 0, "the first is on the next as it is marked")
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


## The share of the seats on fighter [param id] that have a moth on them in [param drawn].
func _sitting(drawn: Dictionary[Vector2i, Color], id: int) -> float:
	var sprite: CharacterSprite = _world.character(id)
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	var seats: PackedVector2Array = body.seats.duplicate()
	body.bring_to_world(sprite, body.seats, seats)
	var found: int = 0
	for seat: Vector2 in seats:
		found += 1 if _any().has(drawn.get(Vector2i(seat), _drawer().dark)) else 0
	return float(found) / seats.size()


## The big one is in the middle of fighter [param id] as each of its three blows lands, and out
## beside it a quarter of the way to the next.
func _check_the_big_moth(from: int, id: int) -> void:
	for blow: int in 3:
		_play_into(from + 10 + 12 * blow)
		var struck: int = _big_moth_at(await _snap(), id)
		_play_to(from + 14 + 12 * blow)
		assert_gt(struck, _big_moth_at(await _snap(), id) + 15, "it strikes: %d" % blow)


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
	for id: int in foes:
		assert_eq(_over_head(drawn, id) > 5, all, "a shadow over %s" % _name_of(id))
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
	for id: int in [first, _battle.heroes[1].id] as Array[int]:
		var feet := Vector2i(roundi(_feet_of(id).x), _floor_row() - 1)
		var away := Vector2i(1 if feet.x > _feet_of(_user).x else -1, 0)
		var light: Color = drawn.get(feet - away * 4, Color.BLACK)
		var shadow: Color = drawn.get(feet + away * 4, Color.BLACK)
		assert_true(_any().has(light), "%s: light before %s" % [what, _name_of(id)])
		assert_eq(shadow, _drawer().dark, "%s: a shadow behind %s" % [what, _name_of(id)])


## The air and the floor about the Lamplighter's lamp, but not where its own rim stands.
func _round_the_lamp() -> Rect2i:
	var x: float = _feet_of(_user).x + 20.0
	return _over_floor(x, x + 20.0, 70)


## Enemy [param id], blinded, strikes and misses: it turns round, a cut comes down behind it, and
## it stands as it stood.
func _check_it_turns_round(from: int, id: int) -> void:
	var sprite: CharacterSprite = _world.character(id)
	var edge: float = _feet_of(id).x + SpriteBounds.half_width(sprite)
	var behind: Rect2i = _over_floor(edge + 2.0, edge + 16.0, 20)
	_play_to(from + 12)
	assert_eq(_lit(await _snap(), behind), 0, "nothing is behind it")
	_battle.call(&"_apply", _battle.combatant(id), _battle.heroes[0], false)
	_play_frames(1)
	assert_eq([_heard[-1].kind, _heard[-1].source_id], [SimEvent.Kind.MISSED, id], "it misses")
	var missed: int = _heard[-1].tick
	_play_to(missed + 2)
	assert_lt(sprite.loans.squeezed.x, 0.0, "it has turned round")
	assert_gt(_lit(await _snap(), behind), 5, "its blow comes down behind it")
	_play_to(missed + 5)
	assert_eq(sprite.loans.squeezed, Vector2.ONE, "it faces them again")
	assert_eq(_lit(await _snap(), behind), 0, "and the blow is over")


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
		assert_eq(_over_head(drawn, id), 0, "no shadow over %s" % _name_of(id))
		ways.append(signf(_leans(id)))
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
	assert_gt(await _edges_lit(foes), 0.6, "most of their edges glows")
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
	var edge: PackedVector2Array = body.edge_of(sprite, false).duplicate()
	body.bring_to_world(sprite, body.edge_of(sprite, false), edge)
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
	var x: float = _feet_of(id).x + 11.0
	return _over_floor(x, x + 6.0, 30).grow_side(SIDE_BOTTOM, -3)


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
	var middle: float = (ends.x + ends.y) / 2.0
	if not all:
		assert_almost_eq(middle, _feet_of(ally).x, 2.0, "its middle is the ally's place")
		assert_between(ends.y - ends.x, 50, 62, "and it is as wide as it opens")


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
		_play_to(from + lands + 4)


## The pool draws together under the ally, and as it lands there is a flare at each enemy's feet.
func _check_last_flare(from: int, ally: int) -> void:
	_play_into(from + 38)
	_no_sparks()
	var ends: Vector2i = _along_floor(await _in_front())
	assert_lt(ends.y - ends.x, 60, "the pool has drawn together")
	assert_between(roundi(_feet_of(ally).x), ends.x, ends.y, "under the ally")
	await _check_seen_at([], "before the flare")
	_play_into(from + 40)
	await _check_seen_at(_foe_ids().slice(0, 3), "the flare")


## A critical hit of fighter [param id]'s throws sparks if what it holds [param shines], and no
## other hit does.
func _check_sparks_of(id: int, shines: bool) -> void:
	for critical: bool in [false, true]:
		_end_tick()
		_no_sparks()
		var on: Combatant = _battle.monsters[1]
		_battle.deal(_battle.combatant(id), on, 60, critical, Battle.Via.STRIKE)
		_play_frames(1)
		assert_eq(_drawer().sparks() > 0, critical and shines, "critical: %s" % critical)


## The air between the Lamplighter's lamp and fighter [param id], over what lies on the floor.
func _air_to(id: int) -> Rect2i:
	var air: Rect2i = _over_floor(_feet_of(_user).x + 20.0, _feet_of(id).x - 10.0, 70)
	return air.grow_side(SIDE_BOTTOM, -8)


## The others of the party run in for [param ticks] ticks, two tiles apart as they stand.
func _run_in(ticks: int) -> void:
	for i: int in ticks:
		for hero: Combatant in _battle.heroes:
			if hero.id != _user:
				hero.x += 0.2
		_play_tick()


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
	for ability: StringName in MOMENTS:
		_fight(_five_of_each())
		_check_it_lets_go(ability, MOMENTS[ability], &"moths" if ability == LIT else LIT)
		_fight(_five_of_each())
		await _check_what_is_out_still_lands(ability)


## The moths that are out are no part of its figure: the lantern has them when none is.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	var companion: HeroCompanion = _world.character(_user).companion
	assert_eq(companion.taken, _drawer().find(MOTHS, _user) != null, "%s: its moths" % what)
	companion.taken = false
	super(what, slack)


## Whether the Lamplighter is stunned or falls as soon as it has used [param ability], or the game
## skips a stretch then, every landing of it that comes later is seen on whoever it reaches.
func _check_what_is_out_still_lands(ability: StringName) -> void:
	var ways: Dictionary[String, Callable] = {
		"stunned": _stunned,
		"fallen": _fell.bind(_user),
		"a stretch is skipped": _frame.bind(World.STALL_TICKS + 1),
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
		assert_gt(_shown.size(), 1, "%s, %s: it lands" % [ability, way])
		_let_it_be()
