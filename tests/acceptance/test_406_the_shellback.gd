extends HeroCardsFixture
## Acceptance tests for specs/406-the-shellback/spec.md: what its cards say is so in a fight (R2),
## each move is seen on its beat (R3) and lets go of its figure (R4), the showcase plays all four
## (R6), a figure is lent whole, a frame at a time (R8), and it gives back only what it has (R9).
## The tests over every hero hold R1, R6 and R7, and the tables of `dev.py parties` R5.

const SEED: int = 406
const GIVE: StringName = &"give_it_back"
const SHOWCASE: String = "res://game/dev/showcase.tscn"
## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Shellback deals 10, each hero has 1,000 health, and the enemies stand 1,
## 3 and 6 tiles from it, the last the strongest ([method _make_ready]).
const SEEN: Dictionary[StringName, Array] = {
	&"duck_in":
	[
		[
			"0.0 shellback shielded 300.00",
			"1.0 enemy 1 hits shellback's shield for 100",
			"1.0 shellback shielded 200.00",
			"3.0 shellback hits enemy 1 for 25",
			"3.0 shellback shielded no more",
		],
		[
			"0.0 rogue shielded 200.00",
			"0.0 shellback mending 40.00",
			"0.0 shellback shielded 300.00",
			"0.5 shellback hits enemy 1 for 6",
			"1.0 enemy 1 hits shellback's shield for 100",
			"1.0 shellback heals shellback by 40",
			"1.0 shellback shielded 200.00",
			"1.5 shellback hits enemy 1 for 6",
			"2.0 shellback heals shellback by 40",
			"2.5 shellback hits enemy 1 for 6",
			"3.0 shellback heals shellback by 40",
			"3.0 shellback hits enemy 1 for 25",
			"3.0 enemy 1 is moved +1.5",
			"3.0 rogue shielded no more",
			"3.0 shellback mending no more",
			"3.0 shellback shielded no more",
			"3.2 shellback shielded 200.00",
			"6.2 shellback shielded no more",
		],
	],
	&"rollout":
	[
		[
			"0.4 shellback hits enemy 1 for 15",
			"0.4 shellback hits enemy 2 for 15",
			"0.4 shellback hits enemy 3 for 15",
			"1.1 shellback hits enemy 1 for 15",
			"1.1 shellback hits enemy 2 for 15",
			"1.1 shellback hits enemy 3 for 15",
		],
		[
			"0.4 shellback hits enemy 1 for 21",
			"0.4 shellback hits enemy 2 for 21",
			"0.4 shellback hits enemy 3 for 21",
			"0.4 enemy 1 slowed 1.40",
			"0.4 enemy 1 stunned",
			"0.4 enemy 2 slowed 1.40",
			"0.4 enemy 2 stunned",
			"0.4 enemy 3 slowed 1.40",
			"0.4 enemy 3 stunned",
			"1.1 shellback hits enemy 1 for 21",
			"1.1 shellback hits enemy 2 for 21",
			"1.1 shellback hits enemy 3 for 21",
			"1.1 enemy 1 marked 1.15",
			"1.1 enemy 2 marked 1.15",
			"1.1 enemy 3 marked 1.15",
			"1.4 enemy 1 stunned no more",
			"1.4 enemy 2 stunned no more",
			"1.4 enemy 3 stunned no more",
			"1.8 shellback hits enemy 1 for 23",
			"1.8 shellback hits enemy 2 for 23",
			"1.8 shellback hits enemy 3 for 23",
			"4.4 enemy 1 slowed no more",
			"4.4 enemy 2 slowed no more",
			"4.4 enemy 3 slowed no more",
			"5.1 enemy 1 marked no more",
			"5.1 enemy 2 marked no more",
			"5.1 enemy 3 marked no more",
		],
	],
	&"slick":
	[
		[
			"0.0 enemy 1 slowed 1.40",
			"0.0 enemy 2 slowed 1.40",
			"1.0 shellback hits enemy 1 for 25",
			"1.0 shellback hits enemy 2 for 25",
			"1.0 enemy 1 is moved +1.5",
			"1.0 enemy 2 is moved +1.5",
			"4.0 enemy 1 slowed no more",
			"4.0 enemy 2 slowed no more",
		],
		[
			"0.0 bard mending 15.00",
			"0.0 cleric mending 15.00",
			"0.0 enemy 1 blinded 0.30",
			"0.0 enemy 1 slowed 1.40",
			"0.0 enemy 1 stunned",
			"0.0 enemy 2 blinded 0.30",
			"0.0 enemy 2 slowed 1.40",
			"0.0 rogue mending 15.00",
			"0.0 shellback mending 15.00",
			"1.0 shellback heals shellback by 15",
			"1.0 shellback heals rogue by 15",
			"1.0 shellback heals bard by 15",
			"1.0 shellback heals cleric by 15",
			"1.0 shellback hits enemy 1 for 25",
			"1.0 shellback hits enemy 2 for 25",
			"1.0 enemy 1 is moved +1.5",
			"1.0 enemy 2 is moved +1.5",
			"1.5 shellback hits enemy 1 for 8",
			"1.5 enemy 1 stunned no more",
			"2.0 shellback heals shellback by 15",
			"2.0 shellback heals rogue by 15",
			"2.0 shellback heals bard by 15",
			"2.0 shellback heals cleric by 15",
			"2.3 shellback hits enemy 1 for 8",
			"3.0 shellback heals shellback by 15",
			"3.0 shellback heals rogue by 15",
			"3.0 shellback heals bard by 15",
			"3.0 shellback heals cleric by 15",
			"3.1 shellback hits enemy 1 for 8",
			"4.0 shellback heals shellback by 15",
			"4.0 shellback heals rogue by 15",
			"4.0 shellback heals bard by 15",
			"4.0 shellback heals cleric by 15",
			"4.0 enemy 1 blinded no more",
			"4.0 enemy 2 blinded no more",
			"4.0 enemy 2 slowed no more",
			"4.5 shellback hits enemy 1 for 15",
			"5.0 shellback heals shellback by 15",
			"5.0 shellback heals rogue by 15",
			"5.0 shellback heals bard by 15",
			"5.0 shellback heals cleric by 15",
			"5.0 bard mending no more",
			"5.0 cleric mending no more",
			"5.0 rogue mending no more",
			"5.0 shellback mending no more",
			"8.0 enemy 1 slowed no more",
		],
	],
	&"give_it_back":
	[
		[
			"0.3 shellback hits enemy 1 for 160",
			"0.3 shellback hits enemy 2 for 160",
			"0.3 shellback hits enemy 3 for 160",
		],
		[
			"0.3 shellback hits enemy 1 for 160",
			"0.3 shellback hits enemy 2 for 160",
			"0.3 shellback hits enemy 3 for 160",
			"0.3 shellback heals shellback by 16",
			"0.3 shellback heals rogue by 16",
			"0.3 shellback heals bard by 16",
			"0.3 shellback heals cleric by 16",
			"0.3 enemy 1 blinded 0.50",
			"0.3 enemy 2 blinded 0.50",
			"0.3 enemy 3 blinded 0.50",
			"0.5 shellback hits enemy 3 for 160",
			"0.5 bard shielded 16.00",
			"0.5 cleric shielded 16.00",
			"0.5 rogue shielded 16.00",
			"0.5 shellback shielded 16.00",
			"0.9 shellback hits enemy 1 for 80",
			"0.9 shellback hits enemy 2 for 80",
			"0.9 shellback hits enemy 3 for 80",
			"3.3 enemy 1 blinded no more",
			"3.3 enemy 2 blinded no more",
			"3.3 enemy 3 blinded no more",
			"5.5 bard shielded no more",
			"5.5 cleric shielded no more",
			"5.5 rogue shielded no more",
			"5.5 shellback shielded no more",
		],
	],
}
## Where the enemies stand for Slick, in tiles from the Shellback: two of them within 4.
const TWO_NEAR: Array[float] = [1.9, 3.6, 7.0]
## The pixels of floor ahead of the Shellback that Slick covers: 4 tiles.
const SLIMED: int = 64
## The pixels across and up that the closed shell covers, at its hero's own place.
const SHELL: int = 23
## Of a circle that size, how many pixels at least are the shell's.
const MOST_OF_IT: int = 360
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, and
## twice while it goes on, Rollout's first as a blow lands on those the shell has yet to come to.
const MOMENTS: Dictionary[StringName, Array] = {
	&"duck_in": [-1, 8, 40],
	&"rollout": [-1, 4, 9],
	&"slick": [-1, 5, 11],
	&"give_it_back": [-1, 2, 7],
}
## How far a figure is squeezed here, across and down.
const SQUEEZED := Vector2(0.6, 0.4)
## Monsters that stand on the floor, float over it and guard an area.
const MONSTERS: Array[StringName] = [&"goblin", &"cave_bat", &"slime_king"]


func before_all() -> void:
	super()
	_of_class(&"shellback", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(SEEN)


## Enemies stand within 2 tiles, within 4 and further off, everybody is hurt, the Rogue the most,
## and the Shellback has kept two blows of 100, half of the second in a shield.
func _make_ready(ability: StringName) -> void:
	for i: int in 3:
		_battle.monsters[i].x = _fighter().x + [1.0, 3.0, 6.0][i]
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle.heroes[1].health = 400
	if ability == GIVE:
		_strike(_battle.monsters[0], _fighter(), 100)
		_shielded(_fighter(), 50)
		_strike(_battle.monsters[0], _fighter(), 100)


## A blow comes while it hides.
func _strike_into(ability: StringName, ticks: int) -> void:
	if ability == &"duck_in" and ticks == 9:
		_strike(_battle.monsters[0], _fighter(), 100)


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		await _check_duck_in(all)
		await _check_rollout(all)
		await _check_slick(all)
		await _check_give_it_back(all)


## The spiral on its shell is lit from the rim as far as the share of its health that it has kept:
## dark as a fight begins and once it is over, a little further with every blow. All of it is lit,
## and white, by the time it is given back, and dark as it is.
func test_r3_the_light_in_its_spiral_is_the_count() -> void:
	_fight()
	_calm()
	var light: PixelInk = (_world.character(_user).companion as ShellbackCompanion).light
	var spiral: PackedVector2Array = []
	for row: Dictionary in HeroExtras.ROWS[&"shellback"]:
		if row["part"] == &"arm":
			spiral.append_array(PackedVector2Array(row["points"] as Array))
	for kept: int in [0, 100, 200, 300]:
		if kept > 0:
			_strike(_battle.monsters[0], _fighter(), 100)
		_play_frames(2)
		var lit: PackedVector2Array = light.pixels()
		assert_almost_eq(float(lit.size()) / spiral.size(), kept / 1000.0, 0.03, "%d kept" % kept)
		assert_eq(lit, spiral.slice(0, lit.size()), "%d: from the rim inwards" % kept)
	_cast(GIVE, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 4)
	assert_eq(light.pixels(), spiral, "all of it is lit as it winds up")
	assert_eq(light.colour_at(Vector2i(spiral[-1])), Color.WHITE, "and white")
	_cast(GIVE)
	_play_frames(1)
	assert_eq(light.pixels().size(), 0, "it has given it back")
	_strike(_battle.monsters[0], _fighter(), 100)
	_fell_all()
	_play_to(_sim.tick + 3)
	assert_null(_battle, "(the fight is over)")
	assert_eq(light.pixels().size(), 0, "and with the fight it forgets")


## Its eyes are as far in as is asked, in the frames in which it is, and out again without a word.
func test_r3_its_eyes_go_in_while_asked() -> void:
	var sprite: CharacterSprite = CharacterSprite.for_hero(&"shellback")
	sprite.set_process(false)
	add_child_autofree(sprite)
	var life := sprite.get_node("Mirror/Life") as HeroLife
	life.set_process(false)
	life.advance(1.0)
	var eyes: ShellbackCompanion = sprite.companion
	for share: float in [0.0, 0.5, 1.0, 0.0]:
		var out: Array[float] = [0.0, 0.0]  # the furthest, as an eye may be blinking
		for i: int in 20:
			if share > 0.0:
				eyes.draw_in(share)
			life.advance(RiderBeat.EVERY)
			for eye: int in 2:
				out[eye] = maxf(out[eye], eyes.eye_out(eye) if i > 1 else 0.0)
		var left: float = 1.0 - ShellbackCompanion.DRAWN_IN * share
		for eye: int in 2:
			assert_almost_eq(out[eye], left, 0.01, "eye %d, %.1f in" % [eye, share])


## Its eyes go in, then the rest of it, and the shell stands there, as big as a hero. It rocks at a
## blow, and two eyes look over its rim until the next. With the shock it is out again. With its
## augments the edge of the shell turns white at each cut, a z rises at each heal, an ally has a
## shell of its own, the wave is twice as tall, and it looks round and stays in.
func _check_duck_in(all: bool) -> void:
	_stand_apart(&"duck_in")
	var sprite: CharacterSprite = _world.character(_user)
	var eyes: ShellbackCompanion = sprite.companion
	_cast(&"duck_in", SimEvent.Kind.ABILITY_STARTED)
	_end_tick()
	assert_lt(eyes.eye_out(0), 0.5, "its eyes go in first")
	assert_gt(sprite.loans.squeezed.y, 0.7, "and the rest of it after them")
	_play_to(_sim.tick + 2)
	assert_lt(sprite.loans.squeezed.y, 0.6, "it is squeezed")
	var from: int = _cast(&"duck_in").tick
	var out: int = 62 if all else 30
	var enemy: Array[int] = [_battle.monsters[0].id]
	var over := Rect2i(_shell_box().position - Vector2i(0, 10), Vector2i(SHELL, 8))
	_play_to(from + 8)
	var before: Dictionary[Vector2i, Color] = await _snap()
	assert_false(_is_out(), "it is in")
	assert_gt(_lit(before, _shell_box()), MOST_OF_IT, "a shell stands there")
	assert_gt(_lit(before, over), 5, "two eyes look over it")
	_play_frames(1)
	assert_eq(_coil(await _snap()), _coil(before), "and it is still")
	_strike(_battle.monsters[0], _fighter(), 100)
	_play_to(from + 10)
	var struck: Dictionary[Vector2i, Color] = await _snap()
	assert_ne(_coil(struck), _coil(before), "it rocks at a blow")
	assert_eq(_lit(struck, over, [_tone().colour]), 0, "and its eyes are in")
	if all:
		await _check_while_it_hides(from, enemy)
	_play_to(from + 29)
	assert_false(_is_out(), "it is in until the shock")
	_play_into(from + 30)
	assert_ne(_is_out(), all, "with the shock it is out")
	await _check_seen_at(enemy, "the shock")
	_play_to(from + 31)
	var wave: Dictionary[Vector2i, Color] = await _snap()
	var along: Vector2i = _row_extent(wave, roundi(_feet_of(_user).x), _floor_row() - 1, _any())
	assert_gt(mini(along.x, along.y), 18, "a wave runs both ways along the floor")
	assert_eq(_wave_tall(wave) >= 6, all, "twice as tall with Spring Back")
	if all:
		await _check_it_looks_round(from)
	_play_into(from + out)
	assert_true(_is_out(), "%d: it is out" % out)
	_play_to(from + out + 10)
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## Hard Edge at 0.5, 1.5 and 2.5 seconds, Sleep It Off at each second, and Room for One More.
func _check_while_it_hides(from: int, enemy: Array[int]) -> void:
	var ally: int = _battle.heroes[1].id
	var over := Rect2i(_shell_box().position - Vector2i(0, 24), Vector2i(SHELL, 14))
	assert_gt(_lit(await _snap(), _about(ally, 16)), 20, "the most hurt ally has a shell")
	assert_eq(_lit(await _snap(), _about(_battle.heroes[2].id, 7)), 0, "and no other")
	for after: int in [12, 15, 18, 22, 25, 28]:
		_play_into(from + after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var white: int = _lit(drawn, _shell_box(), [Color.WHITE])
		if after % 10 == 5:
			assert_gt(white, 30, "%d: its rim is white as it cuts" % after)
			await _check_seen_at(enemy, "the cut at %d" % after)
		else:
			assert_lt(white, 10, "%d: and not else" % after)
		if after % 10 == 2:
			assert_gt(_lit(drawn, over), 4, "%d: a z rises" % after)


## Out at the shock are its eyes alone: they look back, then ahead, and it is in again.
func _check_it_looks_round(from: int) -> void:
	var front := Rect2i(_shell_box().position + Vector2i(SHELL / 2 + 6, -13), Vector2i(8, 10))
	for after: int in [32, 35]:
		_play_to(from + after)
		var seen: int = _lit(await _snap(), front, [_tone().hot])
		assert_eq(seen > 0, after == 35, "%d: its eyes look round" % after)
	_play_to(from + 45)
	assert_gt(_lit(await _snap(), _shell_box()), MOST_OF_IT, "and it is in once more")
	assert_eq(_lit(await _snap(), _about(_battle.heroes[1].id, 7)), 0, "its ally's is gone")


## It goes into its shell, which rolls through all of them, among them as its blows land and at the
## end of the fight between the two, and home, where it comes out. Behind it lies a wet line that
## shines, and everybody hops as it goes through. With its augments it is quicker than the eye, they
## lie on their backs from the first blow and are flat from the second, and there is more to come
## ([method _check_off_the_wall], [method _check_what_stays]).
func _check_rollout(all: bool) -> void:
	_stand_apart(&"rollout")
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	var stood: Array[Vector2i] = []
	for id: int in enemies:
		stood.append(_box_over(_world.character(id)).size)
	_cast(&"rollout", SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 3)
	assert_lt(_world.character(_user).loans.squeezed.y, 0.6, "it goes into its shell")
	var from: int = _cast(&"rollout").tick
	var near: float = _feet_of(enemies[0]).x
	var far: float = _feet_of(enemies[2]).x
	var at := PackedFloat32Array()
	for after: int in range(1, 14):
		_play_into(from + after)
		if after == 4 or after == 11:
			await _check_seen_at(enemies, "the roll at %d" % after)
		_play_to(from + after)
		assert_false(_is_out(), "%d: it is in its shell" % after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var shell: Rect2i = _shell_in(drawn)
		at.append(shell.get_center().x)
		if after == 3:
			assert_eq(_lit(drawn, _about(enemies[2], 7)), 0, "nothing is at the last yet")
			var behind := Rect2i(shell.position - Vector2i(26, 0), Vector2i(24, SHELL - 3))
			assert_eq(_lit(drawn, behind) > 24, all, "lines of speed run behind it")
		for i: int in 3:
			var sprite: CharacterSprite = _world.character(enemies[i])
			if after == 8:
				var over := Vector2i(stood[i].y, stood[i].x)
				var lies: Vector2i = _box_over(sprite).size
				assert_almost_eq(lies, over if all else stood[i], Vector2i(2, 2), "lies")
			elif after == 12:
				assert_eq(sprite.loans.squeezed.y < 0.4, all, "enemy %d is flat" % (i + 1))
	assert_lt(at[0], near, "it sets off from its own place")
	assert_between(at[3], near, far, "at the first blow it is among them")
	assert_gt(at[7], far, "between the two it is past them all")
	assert_between(at[10], near, far, "and at the second among them again")
	await _check_the_line(near, far)
	if all:
		await _check_off_the_wall(from, enemies)
		await _check_what_stays(from, enemies)
	else:
		_play_to(from + 16)
		assert_true(_is_out(), "it is home, and out")
		_play_to(from + 28)
		assert_eq((await _snap()).size(), 0, "and the line has dried up")


## The wet line lies from the first of them to past the last, and lights run along it.
func _check_the_line(near: float, far: float) -> void:
	var whole := Rect2i(roundi(near), _floor_row() - 1, roundi(far - near) + 8, 1)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(drawn, whole), whole.size.x, "a wet line lies where it rolled")
	var shine: Dictionary[Vector2i, Color] = _only(drawn, whole, [_tone().hot])
	assert_gt(shine.size(), 8, "it shines")
	_play_tick()
	var on: Dictionary[Vector2i, Color] = _only(await _snap(), whole, [_tone().hot])
	assert_ne(on.keys(), shine.keys(), "and lights run on it")


## Off the Wall: it goes out once more in three bounces, each higher than the last, is among them
## with the third blow, and flies home over all of them.
func _check_off_the_wall(from: int, enemies: Array[int]) -> void:
	var peaks: Array[int] = [0]
	while not _is_out() and _sim.tick < from + 30:
		_play_frames(1)
		if _sim.tick == from + 18 and _tick_frame == 1:
			await _check_seen_at(enemies, "the third roll")
		var shell: Rect2i = _shell_in(await _snap())
		var high: int = _floor_row() - shell.end.y if shell.has_area() else 0
		if high <= 2 and peaks[-1] > 3:
			peaks.append(0)
		peaks[-1] = maxi(peaks[-1], high)
	peaks.pop_back()  # it lies on the floor, home
	assert_eq(peaks.size(), 4, "three bounces, and the way home: %s" % str(peaks))
	for i: int in range(1, peaks.size()):
		assert_gt(peaks[i], peaks[i - 1], "each is higher: %s" % str(peaks))
	assert_gt(peaks[-1], 24, "it flies home over their heads")


## Flattened and Slime Trail: they get up with a spiral on them, which wears off with the mark, and
## as long as they are slowed the line stays and strings hold on to their feet.
func _check_what_stays(from: int, enemies: Array[int]) -> void:
	for after: int in [30, 42, 54]:
		_play_to(from + after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		for id: int in enemies:
			var feet := Rect2i(
				Vector2i(roundi(_feet_of(id).x) - 9, _floor_row() - 7), Vector2i(19, 5)
			)
			assert_eq(_lit(drawn, feet) > 5, after < 44, "%d: strings hold on to its feet" % after)
			assert_eq(_lit(drawn, _about(id, 5)) > 12, after < 51, "%d: a spiral on it" % after)
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## A film of slime runs out along the floor as it winds up and lies under all within 4 tiles as it
## is used, with lights and slow bubbles on it, and they lose their footing. Then it slides in on
## it, its shell first, is at the nearest as it shoves them, and slides home. With its augments the
## film does more ([method _check_on_the_film]).
func _check_slick(all: bool) -> void:
	_stand_apart(&"slick", TWO_NEAR)
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	var near: Array[int] = enemies.slice(0, 2)
	_cast(&"slick", SimEvent.Kind.ABILITY_STARTED)
	var feet: int = roundi(_feet_of(_user).x)
	var out: Array[int] = []
	for i: int in 3:
		_play_tick()
		out.append(_row_extent(await _snap(), feet, _floor_row() - 1, _any()).y)
	assert_true(out[0] < out[1] and out[1] < out[2], "a film runs out: %s" % str(out))
	var from: int = _cast(&"slick").tick
	var whole := Rect2i(feet, _floor_row() - 1, SLIMED, 1)
	assert_eq(_lit(await _snap(), whole), SLIMED, "it lies under all within 4 tiles")
	var tipped: Array[float] = [0.0, 0.0, 0.0]
	var lifted: Array[int] = [0, 0, 0]
	for after: int in range(1, 10):
		_play_to(from + after)
		assert_eq(_fx.ability_effects.particles(&"dust"), 0, "%d: none is thrown yet" % after)
		for i: int in 3:
			var sprite: CharacterSprite = _world.character(enemies[i])
			var over: float = absf((sprite.get_node(^"Mirror") as Node2D).rotation)
			tipped[i] = maxf(tipped[i], over if after < 5 else 0.0)
			lifted[i] = maxi(lifted[i], 1 - _box_over(sprite).end.y)
		if after == 7:
			var feet_of_it := Rect2i(_mid(enemies[0]).x - 9, _floor_row() - 6, 19, 3)
			assert_eq(_lit(await _snap(), feet_of_it) > 6, all, "strings hold its feet")
	assert_eq(tipped[0] > 0.1, not all, "the nearest loses its footing, or sticks")
	assert_gt(tipped[1], 0.1, "one within 4 tiles loses its footing")
	assert_eq(tipped[2], 0.0, "one further off doesn't")
	assert_eq(lifted[0] > 3, all, "the one that sticks tries to lift its feet")
	_check_it_slides_in(await _snap())
	var side: Rect2i = _box_over(_world.character(enemies[0]))
	var before: int = roundi(_feet_of(enemies[0]).x) + side.position.x
	_play_into(from + 10)
	await _check_seen_at(near, "the shove")
	var at: int = _shell_in(await _snap()).end.x
	assert_almost_eq(at, before, 5, "its shell is at the nearest's side as it shoves")
	_play_to(from + 10)
	assert_gt(_fx.ability_effects.particles(&"dust"), 4, "dust flies up at their feet")
	if all:
		await _check_on_the_film(from, enemies)
		return
	_play_to(from + 19)
	assert_true(_is_itself(), "it is home")
	_play_to(from + 38)
	assert_eq(_lit(await _snap(), whole), SLIMED, "the film lies as long as it slows")
	_play_to(from + 48)
	assert_eq((await _snap()).size(), 0, "and is dry after it")


## Just before the shove it is on its way, drawn ahead of its place, leaning in, its shell in front.
func _check_it_slides_in(drawn: Dictionary[Vector2i, Color]) -> void:
	var figure: Node2D = _world.character(_user).get_node(^"Mirror")
	assert_gt(figure.rotation, 0.1, "it leans in")
	var shell: Rect2i = _shell_in(drawn)
	var its_place: float = _feet_of(_user).x
	assert_gt(shell.get_center().x, its_place + figure.position.x + 8.0, "its shell goes first")


## Bubbles rise beside the one still near and burst on it, three times; both who slip slide to and
## fro; the film lies under the party too, and drops rise from it as that mends. As the film dries
## up a second one runs out, bright at its front, and ends in a splash.
func _check_on_the_film(from: int, enemies: Array[int]) -> void:
	var near: Array[int] = [enemies[0]]
	var feet: int = roundi(_feet_of(_user).x)
	var last: int = roundi(_feet_of(_battle.heroes[3].id).x)
	var under := Rect2i(last, _floor_row() - 1, feet - last, 1)
	var over := Rect2i(feet, _floor_row() - 9, SLIMED, 7)
	var leans: Array[Dictionary] = [{}, {}, {}]
	for after: int in range(12, 47):
		_play_into(from + after)
		for i: int in 3:
			var figure: Node2D = _world.character(enemies[i]).get_node(^"Mirror")
			leans[i][signf(snappedf(figure.rotation, 0.04))] = true
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		if after in [15, 23, 31, 45]:
			await _check_seen_at(near, "what bursts at %d" % after)
		if after in [14, 19, 22, 28, 30, 36, 39, 43]:
			var beside: int = _lit(drawn, _over_film(enemies[0], 12))
			assert_eq(beside > 8, after in [14, 22, 30], "%d: bubbles rise about it" % after)
			var bright: int = _lit(drawn, over, [Color.WHITE])
			assert_eq(bright > 8, after == 39, "%d: a second film's front" % after)
			assert_eq(_lit(drawn, under), under.size.x, "%d: it lies under the party" % after)
		if after in [18, 24, 28, 34]:
			for hero: Combatant in _battle.heroes.slice(1):
				var drops: int = _lit(drawn, _over_film(hero.id, 12))
				assert_eq(drops > 1, after in [24, 34], "%d: drops rise as it mends" % after)
	for i: int in 3:
		assert_eq(leans[i].has(1.0) and leans[i].has(-1.0), i < 2, "enemy %d slides" % (i + 1))
	var whole := Rect2i(feet, _floor_row() - 1, SLIMED, 1)
	_play_to(from + 78)
	assert_eq(_lit(await _snap(), whole), SLIMED, "the second lies as long as the first")
	assert_lt(_lit(await _snap(), under), 10, "and the party's is dry")
	_play_to(from + 88)
	assert_eq((await _snap()).size(), 0, "and it is dry after it")


## It leans back as it winds up. With the use a spiral unwinds out of its shell: the end of its arm
## is at the furthest of them as the blow lands, which throws them all up, and it comes apart. With
## its augments there is more to come ([method _check_what_else_it_gives]).
func _check_give_it_back(all: bool) -> void:
	_stand_apart(GIVE)
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	var figure: Node2D = _world.character(_user).get_node(^"Mirror")
	_cast(GIVE, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 4)
	assert_lt(figure.rotation, -0.1, "it leans back")
	var from: int = _cast(GIVE).tick
	var feet: int = roundi(_feet_of(_user).x)
	var ends: Array[int] = []
	for after: int in [1, 2, 3]:
		_play_into(from + after)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		ends.append(_row_extent(drawn, feet, _floor_row() - 20, _any(), 20).y)
		for hero: Combatant in _battle.heroes.slice(1) if all else []:
			var thread: int = _lit(drawn, _about(hero.id, 7), _warm())
			assert_eq(thread > 4, after == 3, "%d: a thread of light is at each ally" % after)
	assert_true(ends[0] < ends[1] and ends[1] < ends[2] - 9, "it unwinds: %s" % str(ends))
	assert_almost_eq(ends[2] + feet, roundi(_feet_of(enemies[2]).x), 9, "and is at the furthest")
	assert_gt(figure.rotation, 0.1, "it leans in behind it")
	await _check_seen_at(enemies, "the burst")
	_play_to(from + 4)
	assert_eq(_thrown(), enemies, "it throws up all of them and nobody else")
	if all:
		await _check_what_else_it_gives(from, enemies)
	else:
		_play_to(from + 8)
	assert_true(_is_itself(), "it stands as it stood")
	assert_eq((await _snap()).size(), 0, "and nothing is left")


## Drops fall on each ally, itself too, and close round it; an arm whips out at the strongest and
## back; a second spiral, turning the other way, throws them all up again; and as long as they are
## blinded, spots are before the eyes of each. The spirals are white, all else is in its colours.
func _check_what_else_it_gives(from: int, enemies: Array[int]) -> void:
	var feet: int = roundi(_feet_of(_user).x) + 14
	var wide: int = roundi(_feet_of(enemies[2]).x) - 14 - feet
	var between := Rect2i(feet, _floor_row() - 90, wide, 86)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for hero: Combatant in _battle.heroes:
		var over := Rect2i(Vector2i(_drawer().head_of(hero.id)) - Vector2i(8, 16), Vector2i(17, 16))
		assert_gt(_lit(drawn, over, _warm()), 2, "drops fall on each ally")
	var burst := _shape_of(_sole(&"burst")) as ShellbackGiveItBack.Burst
	assert_lt(burst.first.way * burst.second.way, 0.0, "the second turns the other way")
	_play_into(from + 5)
	assert_gt(_columns(await _snap(), between), wide * 9 / 10, "an arm is out at the strongest")
	_play_to(from + 6)
	drawn = await _snap()
	for hero: Combatant in _battle.heroes:
		for side: int in [-1, 1]:
			var beside := Rect2i(_mid(hero.id) + Vector2i(side * 9 - 4, -6), Vector2i(9, 13))
			assert_gt(_lit(drawn, beside, _warm()), 4, "they close round it")
	_play_to(from + 7)
	assert_lt(_columns(await _snap(), between), wide / 5, "and it is back")
	var ends: Array[int] = []
	for after: int in [8, 9]:
		_play_into(from + after)
		var white: Array[Color] = [Color.WHITE]
		ends.append(_row_extent(await _snap(), feet, _floor_row() - 20, white, 20).y)
	assert_almost_eq(ends[1], wide + 14, 9, "a second spiral is at the furthest")
	assert_lt(ends[0], ends[1] - 9, "and came to it from the shell")
	_play_to(from + 10)
	assert_eq(_thrown(), enemies, "it throws them all up again")
	for after: int in [14, 23, 32, 34]:
		_play_to(from + after)
		for id: int in enemies:
			var spots: int = _lit(await _snap(), _about(id, 12))
			assert_eq(spots > 4, after < 33, "%d: spots before its eyes" % after)


## How many columns of [param box] have a pixel of [method _warm] in [param drawn].
func _columns(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> int:
	var found: Dictionary[int, bool] = {}
	for place: Vector2i in _only(drawn, box, _warm()):
		found[place.x] = true
	return found.size()


## Where fighter [param id] stands, [param half] pixels each way and over whatever is on the floor.
func _over_film(id: int, half: int) -> Rect2i:
	return Rect2i(roundi(_feet_of(id).x) - half, _floor_row() - 32, half * 2 + 1, 22)


## Where the closed shell is in [param drawn]: the box round all that is black but behind the
## Shellback, where its allies are.
func _shell_in(drawn: Dictionary[Vector2i, Color]) -> Rect2i:
	var box := Rect2i()
	var before := Rect2i(roundi(_feet_of(_user).x) - SHELL, 0, 100_000, 100_000)
	for place: Vector2i in _only(drawn, before, [_drawer().dark]):
		var spot := Rect2i(place, Vector2i.ONE)
		box = box.merge(spot) if box.has_area() else spot
	return box


## Where the closed shell stands.
func _shell_box() -> Rect2i:
	var middle: int = roundi(_feet_of(_user).x)
	return Rect2i(middle - SHELL / 2, _floor_row() - SHELL, SHELL, SHELL)


## Of [param drawn], what is on the shell inside its rim.
func _coil(drawn: Dictionary[Vector2i, Color]) -> Dictionary[Vector2i, Color]:
	return _only(drawn, _shell_box().grow(-4), _any())


## How high over the floor the wave of [param drawn] stands behind the Shellback.
func _wave_tall(drawn: Dictionary[Vector2i, Color]) -> int:
	var tall: int = 0
	var feet: int = roundi(_feet_of(_user).x)
	for column: int in range(feet - 40, feet - 10):
		var up: int = 0
		while drawn.has(Vector2i(column, _floor_row() - 1 - up)):
			up += 1
		tall = maxi(tall, up)
	return tall


# --- R4 ------------------------------------------------------------------------


## Cut short in any way, at any moment of a move, it has all its parts again at once. What the
## fight does with it in the middle of one, a step or a strike of its own, cuts nothing short.
func test_r4_it_lets_go() -> void:
	for ability: StringName in MOMENTS:
		_fight(_five_of_each())
		if ability == GIVE:
			await _check_it_goes_on_without_it()
		else:
			await _check_it_goes_along(ability)
		_check_it_lets_go(ability, MOMENTS[ability], &"slick" if ability == GIVE else GIVE)
		assert_eq(_acts_of(&"shell").size(), 0, "%s: no shell stays behind" % ability)


## Give It Back is a stance, which a step ends. What it has let go of is over them all the same,
## though it has fallen since.
func _check_it_goes_on_without_it() -> void:
	_play_a_move(GIVE, 1)
	assert_false(_is_itself(), "(it leans in)")
	_fighter().x += 0.5
	_play_frames(2)
	assert_true(_is_itself(), "it stands as it takes a step")
	_fell(_user)
	_play_into(_sim.tick + 2)
	await _check_seen_at(_foe_ids().slice(0, 3), "the burst of one that fell")
	_let_it_be()


## In the middle of its move the fight walks it a step and has it strike: the figure stays in, the
## strike comes out of the shell, wherever that is, and it is out where the step has taken it.
func _check_it_goes_along(ability: StringName) -> void:
	_play_a_move(ability, 8)
	var stood: float = _feet_of(_user).x
	_fighter().x += 0.5
	_fighter().ready_tick = _battle.tick
	var thrown: Array[Bolt] = _world.bolts.flying
	for i: int in 12 * _tick_frames:
		if thrown.is_empty():
			_play_frames()
	assert_false(_is_itself(), "%s: a step and a strike leave it in" % ability)
	var from := Vector2i.ZERO if thrown.is_empty() else Vector2i(thrown[0].from)
	var black: int = _lit(await _snap(), Rect2i(from, Vector2i.ONE).grow(5), [_drawer().dark])
	assert_gt(black, 40, "%s: it strikes out of its shell" % ability)
	var shell := Rect2i()
	for i: int in LONGEST:
		if _is_itself():
			break
		var seen: Rect2i = _shell_in(await _snap())
		shell = seen if seen.has_area() else shell
		_play_frames()
	assert_eq(_feet_of(_user).x, stood + World.TILE / 2.0, "(it has walked)")
	var home: float = shell.get_center().x
	assert_almost_eq(home, _feet_of(_user).x, 9.0, "%s: it comes out where it is" % ability)


# --- R6 ------------------------------------------------------------------------


func test_r6_its_moment_in_the_showcase_shows_all_four() -> void:
	var showcase: Showcase = (load(SHOWCASE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(&"shellback_actions")
	while showcase.moment() == &"shellback_actions":
		showcase.advance(STEP)
	assert_has(showcase.evidence, &"shellback_actions", "each of its four was used")


# --- R8 ------------------------------------------------------------------------


func test_r8_a_figure_is_lent_whole() -> void:
	var holder := Node2D.new()
	add_child_autofree(holder)
	var figures: Array[CharacterSprite] = []
	for class_id: StringName in Content.hero_class_ids():
		figures.append(CharacterSprite.for_hero(class_id))
	for monster_id: StringName in MONSTERS:
		figures.append(CharacterSprite.for_monster(monster_id))
	for sprite: CharacterSprite in figures:
		sprite.set_process(false)
		holder.add_child(sprite)
		for facing: int in [1, -1]:
			sprite.set_facing(facing)
			sprite.advance(0.5)
			_check_it_is_not_drawn(sprite)
			_check_it_is_squeezed(sprite)
			_check_it_is_moved(sprite)
		_check_it_is_whole_at_once(sprite)
	_check_its_marks_and_place_stay()
	assert_push_error_count(0)


## In the frames in which somebody asks nothing of [param sprite] is drawn, and in the first in
## which nobody does, all of it is that was.
func _check_it_is_not_drawn(sprite: CharacterSprite) -> void:
	var whole: Array[CanvasItem] = _seen_of(sprite)
	assert_gt(whole.size(), 3, "(%s is drawn)" % sprite.name)
	for i: int in 3:
		sprite.loans.hide_figure()
		assert_eq(_seen_of(sprite), [] as Array[CanvasItem], "%s isn't drawn" % sprite.name)
		sprite.advance(0.0)
		assert_eq(_seen_of(sprite), [] as Array[CanvasItem], "%s: all the frame" % sprite.name)
	assert_true(sprite.visible, "%s is there all the same" % sprite.name)
	sprite.advance(0.0)
	assert_eq(_seen_of(sprite), whole, "%s: nobody asks, and all of it is back" % sprite.name)


## Squeezed it is as much lower and narrower as asked, about its own feet, which one that floats
## has over the floor: the last who asks has it, and in the first frame nobody does it is as it was.
func _check_it_is_squeezed(sprite: CharacterSprite) -> void:
	var whole: Rect2i = _box_over(sprite)
	var feet := Vector2(0.0, -SpriteBounds.hover(sprite))
	var corner: Vector2 = feet + (Vector2(whole.position) - feet) * SQUEEZED
	for i: int in 3:
		sprite.loans.squeeze(Vector2.ONE * 0.1)
		sprite.loans.squeeze(SQUEEZED)
		sprite.advance(0.0)
		var small: Rect2i = _box_over(sprite)
		var size: Vector2 = Vector2(whole.size) * SQUEEZED
		assert_almost_eq(Vector2(small.position), corner, Vector2.ONE * 2.0, sprite.name)
		assert_almost_eq(Vector2(small.size), size, Vector2.ONE * 2.0, sprite.name)
		assert_eq(small.end.y == 1, whole.end.y == 1, "%s: on the floor still" % sprite.name)
	sprite.advance(0.0)
	assert_eq(_box_over(sprite), whole, "%s: nobody asks, and it is whole" % sprite.name)


## Moved, it is drawn that many pixels from its place. Turned a quarter turn it lies on its back,
## its head away from the way it faced, and on the floor, one that floats once it is let down to it.
## In the first frame nobody asks it stands where it stood.
func _check_it_is_moved(sprite: CharacterSprite) -> void:
	var whole: Rect2i = _box_over(sprite)
	var away := Vector2i(3, -5)
	for i: int in 2:
		sprite.loans.move_figure(away)
		sprite.advance(0.0)
		var moved := Rect2i(whole.position + away, whole.size)
		assert_eq(_box_over(sprite), moved, "%s: moved" % sprite.name)
	var down := Vector2(0.0, SpriteBounds.hover(sprite))
	# A drone is at a Tinker's back, and a bat's wings reach further than they do at rest.
	var wide: bool = sprite.look.hero_class == &"tinker" or down.y > 0.0
	for i: int in 2:
		sprite.loans.move_figure(down, PI / 2.0)
		sprite.advance(0.0)
		var lies: Rect2i = _box_over(sprite)
		assert_eq(lies.size, Vector2i(whole.size.y, whole.size.x), "%s: over" % sprite.name)
		assert_almost_eq(lies.end.y, 1, 4 if wide else 1, "%s: on the floor" % sprite.name)
		var back: int = signi(lies.get_center().x)
		assert_eq(back, -sprite.seat.facing, "%s: on its back" % sprite.name)
	sprite.advance(0.0)
	assert_eq(_box_over(sprite), whole, "%s: nobody asks, and it stands" % sprite.name)


## Whatever it was lent for, it is whole at once as it falls, and lies as itself; and as it goes out
## of sight.
func _check_it_is_whole_at_once(sprite: CharacterSprite) -> void:
	var whole: Array[CanvasItem] = _seen_of(sprite)
	sprite.loans.hide_figure()
	sprite.visible = false
	sprite.visible = true
	assert_eq(_seen_of(sprite), whole, "%s: out of sight, and seen again" % sprite.name)
	sprite.held = true
	sprite.loans.squeeze(SQUEEZED)
	sprite.advance(0.0)
	var squeezed: int = _box_over(sprite).size.y
	sprite.advance(0.0)
	assert_gt(_box_over(sprite).size.y, squeezed, "%s: stunned, it is whole too" % sprite.name)
	sprite.held = false

	for i: int in 2:
		sprite.loans.move_figure(Vector2(40, 0), PI / 2.0 * i)
		sprite.play_death()
		assert_lt(absi(_box_over(sprite).get_center().x), 20, "%s falls in place" % sprite.name)
		sprite.revive()
	sprite.loans.hide_figure()
	sprite.loans.squeeze(SQUEEZED)
	sprite.play_death()
	assert_false(_seen_of(sprite).is_empty(), "%s is seen to fall" % sprite.name)
	var falls: Rect2i = _box_over(sprite)
	sprite.loans.hide_figure()
	sprite.loans.squeeze(SQUEEZED)
	sprite.loans.move_figure(Vector2(40, 0))
	assert_false(_seen_of(sprite).is_empty(), "%s: nobody has it as it falls" % sprite.name)
	assert_eq(_box_over(sprite), falls, "%s: nor squeezes it" % sprite.name)


## In a fight, a hero and a champion, both under a shield and stunned: what is drawn over them and
## where they stand is the same while they are not.
func _check_its_marks_and_place_stay() -> void:
	_fight()
	var foe: Combatant = _battle.monsters[0]
	var crowned: ChampionMark = ChampionMark.put_on(_world.character(foe.id), foe, _world)
	for status: AbilityEffect.Status in [
		AbilityEffect.Status.SHIELDED, AbilityEffect.Status.STUNNED
	]:
		var effect := AbilityEffect.new()
		effect.does = AbilityEffect.Does.STATUS
		effect.status = status
		effect.scale = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
		effect.amount = 0.5
		effect.seconds = 60.0
		for fighter: Combatant in [_fighter(), foe]:
			BattleStatuses.apply(_battle, _fighter(), fighter, effect, &"")
	_frame(1)
	_frame(0)
	var marks: StatusMarks = _fx.ability_effects.marks
	for id: int in [_user, foe.id]:
		var sprite: CharacterSprite = _world.character(id)
		var worn: Array[int] = marks.shown(id)
		var stood: Vector2 = sprite.position
		var box: Rect2 = SpriteBounds.body_rect(sprite)
		assert_eq(worn.size(), 2, "(%s wears two marks)" % sprite.name)
		for squeezes: bool in [false, true]:
			for i: int in 4:
				if squeezes:
					sprite.loans.squeeze(SQUEEZED)
				else:
					sprite.loans.hide_figure()
				_frame(0)
				assert_eq(_seen_of(sprite).is_empty(), not squeezes, "%s in a fight" % sprite.name)
			assert_eq(marks.shown(id), worn, "%s: its marks stay" % sprite.name)
			assert_eq(sprite.position, stood, "%s: its place stays" % sprite.name)
			assert_eq(SpriteBounds.body_rect(sprite), box, "%s: and its box" % sprite.name)
			assert_true(crowned.bar_shown(), "a champion's bar stays")
			_frame(0)
			assert_false(_seen_of(sprite).is_empty(), "%s: back in a fight" % sprite.name)


## All that is drawn of [param sprite], itself and a champion's mark left out.
static func _seen_of(sprite: CharacterSprite) -> Array[CanvasItem]:
	var found: Array[CanvasItem] = []
	for node: Node in sprite.find_children("*", "CanvasItem", true, false):
		var item: CanvasItem = node as CanvasItem
		var mark: bool = sprite.champion != null and sprite.champion.is_ancestor_of(item)
		if item.is_visible_in_tree() and item != sprite.champion and not mark:
			found.append(item)
	return found


# --- R9 ------------------------------------------------------------------------


## However long Give It Back has been ready, below its share of kept damage it does something else;
## at it, it is used. What a shield took of a blow is kept too.
func test_r9_it_waits_for_something_to_give() -> void:
	_fight()
	var gives: AbilityDef = Content.ability(GIVE)
	assert_eq(gives.condition, AbilityDef.Condition.KEPT_AT_LEAST, "it waits for what it keeps")
	var enough: int = roundi(gives.condition_share * 1000)
	for kept: int in [0, enough - 1, enough]:
		_calm()
		if kept > 0:
			_shielded(_fighter(), enough / 2)
			_strike(_battle.monsters[0], _fighter(), kept)
		var begun: StringName = _first_begun(GIVE)
		assert_true(_four.has(begun), "with %d of %d kept it begins one" % [kept, enough])
		assert_eq(begun == GIVE, kept == enough, "with %d of %d kept: %s" % [kept, enough, begun])


## The ability the hero begins next with all four ready, [param longest] the longest.
func _first_begun(longest: StringName) -> StringName:
	_fighter().ready_tick = _battle.tick
	_fighter().swung_since_action = true
	for ability: StringName in _four:
		var since: int = 2 if ability == longest else 1
		_fighter().action_ready_tick[ability] = _battle.tick - since
	_heard.clear()
	for i: int in USE_LIMIT:
		_play_tick()
		for event: SimEvent in _heard:
			if event.kind == SimEvent.Kind.ABILITY_STARTED and event.source_id == _user:
				_hush()
				return event.ability_id
	return &""
