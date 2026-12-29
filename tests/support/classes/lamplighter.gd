extends ClassTable
## The Lamplighter's numbers. No cache holds its artifact yet.

## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Lamplighter deals 10, each hero has 600 of its 1,000 health, and three
## enemies stand a tile apart, the first the nearest, the third the strongest. What it lands while
## it is keen by its own light is critical at times, and twice as much. Of an ordinary strike it is
## told whether it is critical, not for how much.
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
			"0.5 lamplighter hits enemy 1 for 6",
			"1.0 lamplighter heals rogue by 30",
			"1.0 rogue strikes enemy 1, critical",
			"1.5 lamplighter hits enemy 1 for 6",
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
			"6.3 lamplighter hits enemy 1 for 8",
			"10.0 cleric keen no more",
			"10.0 knight keen no more",
			"10.0 lamplighter keen no more",
			"10.0 rogue keen no more",
		],
	],
}
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, and
## twice while it goes on.
const MOMENTS: Dictionary[StringName, Array] = {
	&"lit_ground": [-1, 8, 30],
	&"moths": [-1, 12, 44],
	&"dazzle": [-1, 4, 12],
	&"pass_the_flame": [-1, 3, 58],
}
## Moments at which a fight is won in the middle of each move, in ticks after its use; and at which
## of them some of it is in the air, on its way to an enemy. At the second of Lit Ground its pool
## has drawn together, and at that of Pass the Flame all but the Lamplighter have thrown theirs.
const WON_AT: Dictionary[StringName, Array] = {
	&"lit_ground": [13, 37], &"moths": [12], &"dazzle": [0, 4], &"pass_the_flame": [3, 59]
}
const ALOFT_AT: Dictionary[StringName, int] = {&"lit_ground": 13, &"pass_the_flame": 59}
## Ticks after a won fight till what shone is out, and till the moths are home.
const OUT_IN: int = 3
const HOME_IN: int = 9
## Ticks till the few that had left the lamp are back in it, once they turn round.
const BACK_IN: int = 5
## Ticks after a use by which the last of any move has landed.
const LAST_LANDING: int = 66
## What of each move goes on the longest.
const LASTS: Dictionary[StringName, StringName] = {
	&"lit_ground": &"light",
	&"moths": &"moths",
	&"dazzle": &"dazzle",
	&"pass_the_flame": &"flame",
}
## When somebody strikes while an ability goes on, in ticks after its use, and the ticks a strike
## that is let go takes to land.
const STRIKE_AT: Dictionary[StringName, Array] = {&"lit_ground": [10, 46], &"dazzle": [15, 30]}
const SWING: int = 3
## Further than anybody stands, in tiles; where the enemies stand for what flies to them, and with
## the second within reach of what jumps over from the first.
const WIDE: float = 1000.0
const FURTHER: Array[float] = [4.0, 8.0, 12.0]
const BESIDE: Array[float] = [4.0, 5.9, 12.0]
## How far each hero stands from the wall behind the party, in tiles: two or more from the next, so
## that a pool under one lies under nobody else. The first enemy is in the room with them.
const PLACES: Array[float] = [4.5, 2.5, 7.5, 0.5]
## Critical hits one after the other, each how many ticks after the one before (x), on which enemy
## (y) and how hard (z, below 0 for one that is not critical); and how their numbers are written as
## the last has come.
const HITS: Dictionary[String, Array] = {
	"two at once, the smaller last":
	[[Vector3i(0, 0, 120), Vector3i(0, 1, 30)], ["120! large", "30!"]],
	"two at once, the smaller first":
	[[Vector3i(0, 0, 30), Vector3i(0, 1, 120)], ["30!", "120! large"]],
	"at once on one enemy, the smaller last":
	[[Vector3i(0, 0, 120), Vector3i(0, 0, 30)], ["150! large"]],
	"at once on one enemy, the smaller first":
	[[Vector3i(0, 0, 30), Vector3i(0, 0, 120)], ["150! large"]],
	"later on one enemy, the smaller last":
	[[Vector3i(0, 0, 120), Vector3i(4, 0, 30)], ["120! large", "30!"]],
	"later on one enemy, the smaller first":
	[[Vector3i(0, 0, 30), Vector3i(4, 0, 120)], ["30!", "120! large"]],
	"later on another, the smaller first":
	[[Vector3i(0, 0, 30), Vector3i(4, 1, 120)], ["30!", "120! large"]],
	"as big a one": [[Vector3i(0, 0, 120), Vector3i(4, 1, 120)], ["120! large", "120!"]],
	"beside a big one that is not critical":
	[[Vector3i(0, 0, -500), Vector3i(0, 1, 120)], ["500", "120! large"]],
	"one that grows past it":
	[[Vector3i(0, 0, 120), Vector3i(0, 1, 70), Vector3i(2, 1, 60)], ["120!", "130! large"]],
}
## The ends of a row in which nothing is drawn ([method along_row]).
const NOWHERE := Vector2i(100_000, -100_000)


func fields() -> Dictionary:
	return {
		"display_name": "Lamplighter",
		"role": ROLE.SUPPORT,
		"max_health": 60,
		"health_per_level": 8,
		"damage": 4,
		"damage_per_level": 1,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 5.0,
		"move_speed": 2.5,
		"crit_chance": 0.1,
		"armor": 1,
		"microskills": [&"trapspotter"],
		"microskill_levels": [3],
		"artifact_name": "Lamplighter's Matchbox",
		"artifact_picture": &"lamplighters_matchbox",
		"artifact_chance": 0.0,
		"recruit_gold": 800,
		"recruit_resource": &"old_bones",
		"recruit_resource_count": 30,
		"knack": &"old_crypt",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"lit_ground":
		[AIM.DAMAGE_ALLY, ANYWHERE, 14.0, 0.4, &"cast", [_status_on(L.TARGET, S.KEEN, 4.0, 1.0)]],
		&"moths":
		[
			AIM.STRONGEST_ENEMY,
			ANYWHERE,
			14.0,
			0.4,
			&"cast",
			[_status_on(L.TARGET, S.MARKED, 5.0, 1.3)]
		],
		&"dazzle":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			24.0,
			0.5,
			&"cast",
			[_status_on(L.ENEMIES, S.BLINDED, 2.5, 1.0)]
		],
		&"pass_the_flame":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			16.0,
			0.5,
			&"cast",
			[_status_on(L.ALLIES, S.KEEN, 6.0, 0.25), _by_damage(L.TARGET, S.BURNING, 4.0, 0.8)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"lit_ground":
		[
			[&"room_for_everyone", &"", 0.0, [_status_on(L.ALLIES, S.KEEN, 4.0, 0.5)]],
			[&"come_along", &"", 0.0, [_status_on(L.TARGET, S.KEEN, 6.0, 1.0)]],
			[&"night_light", &"", 0.0, [_of_health(L.TARGET, S.MENDING, 4.0, 0.03)]],
			[
				&"flying_sparks",
				&"come_along",
				0.0,
				[_damage(L.NEAREST_ENEMY, 0.6, 0.0, 0.5, 4, 1.0)]
			],
			[
				&"last_flare",
				&"room_for_everyone",
				0.0,
				[_by_damage(L.ENEMIES, S.BURNING, 4.0, 0.6, 0.0, 4.0)]
			],
		],
		&"moths":
		[
			[&"second_cloud", &"", 0.0, [_status_on(L.ANOTHER, S.MARKED, 5.0, 1.3)]],
			[&"wing_dust", &"", 0.0, [_status_on(L.TARGET, S.BLINDED, 5.0, 0.4)]],
			[&"the_big_moth", &"", 0.0, [_damage(L.TARGET, 1.5, 0.0, 1.0, 3, 1.2)]],
			[&"moth_eaten", &"wing_dust", 0.0, [_status_on(L.TARGET, S.WEAKENED, 5.0, 0.8)]],
			[
				&"to_the_next_light",
				&"second_cloud",
				0.0,
				[_status_on(L.ANOTHER, S.MARKED, 5.0, 1.3, 0.0, 5.0)]
			],
		],
		&"dazzle":
		[
			[&"double_flash", &"", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 2.0, 1.0, 0.0, 2.5)]],
			[&"wrong_one", &"", 0.0, [_damage(L.ENEMIES, 1.5, 0.0, 1.2)]],
			[&"behind_the_light", &"", 0.0, [_of_health(L.ALLIES, S.SHIELDED, 5.0, 0.08)]],
			[&"white_hot", &"wrong_one", 0.0, [_by_damage(L.ENEMIES, S.BURNING, 4.0, 0.5)]],
			[&"long_shadows", &"double_flash", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 1.0)]],
		],
		&"pass_the_flame":
		[
			[&"hotter_and_hotter", &"", 0.0, [_status_on(L.ALLIES, S.KEEN, 6.0, 0.4)]],
			[&"keep_it_going", &"", 0.0, [_status_on(L.ALLIES, S.KEEN, 10.0, 0.25)]],
			[&"warm_hands", &"", 0.0, [_of_health(L.ALLIES, S.MENDING, 6.0, 0.015)]],
			[
				&"jumping_flame",
				&"hotter_and_hotter",
				0.0,
				[_by_damage(L.AROUND_TARGET, S.BURNING, 4.0, 0.6, 2.0)]
			],
			[
				&"last_throw",
				&"keep_it_going",
				0.0,
				[_damage(L.NEAREST_ENEMY, 0.8, 0.0, 6.0, 4, 0.1)]
			],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"mote": [&"rate", 2.0]}


# --- How its drawing is read ---------------------------------------------------


## The leftmost and the rightmost of [param drawn] in row [param row], or [constant NOWHERE].
static func along_row(drawn: Dictionary[Vector2i, Color], row: int) -> Vector2i:
	var ends: Vector2i = NOWHERE
	for place: Vector2i in drawn:
		if place.y == row:
			ends = Vector2i(mini(ends.x, place.x), maxi(ends.y, place.x))
	return ends


## How many of [param drawn] are 18 columns or more from each of [param stands].
static func apart_from(drawn: Dictionary[Vector2i, Color], stands: Array[float]) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		var near: Callable = func(x: float) -> bool: return absf(x - place.x) < 18.0
		found += 0 if stands.any(near) else 1
	return found


## How many rows of light stand on each other in [param drawn] where the flame of [param act] is
## highest on what fighter [param id] holds, the Lamplighter's in its lamp; none without an act.
static func flame(drawn: Dictionary[Vector2i, Color], act: ClassDrawer.Act, id: int) -> int:
	if act == null:
		return 0
	var look := act.shown_by as LamplighterPassTheFlame
	var foot := Vector2i(look.held_by(act, id).round())
	var rows: int = 0
	while (
		drawn.has(foot + Vector2i(-1, -rows))
		or drawn.has(foot + Vector2i(0, -rows))
		or drawn.has(foot + Vector2i(1, -rows))
	):
		rows += 1
	return rows


## The motes in [param drawn] that are [param size] pixels a side, with nothing next to them, above
## what lies on the floor at row [param floor_row].
static func motes(drawn: Dictionary[Vector2i, Color], size: int, floor_row: int) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		var alone: bool = place.y < floor_row - 5
		for x: int in range(-1, size + 1):
			for y: int in range(-1, size + 1):
				var its_own: bool = mini(x, y) >= 0 and maxi(x, y) < size
				alone = alone and drawn.has(place + Vector2i(x, y)) == its_own
		found += 1 if alone else 0
	return found


## The poses of [param class_id]'s figure, that of [param sprite], in which nothing that it holds
## can shine, a flame has no place or no hand is known; bare, it has laid it down.
static func never_lit(class_id: StringName, sprite: CharacterSprite) -> Array[StringName]:
	var found: Array[StringName] = []
	var sheet: PixelSheet = sprite.look.drawn_sheet
	var poses: Dictionary[StringName, PixelSheet] = HeroPoses.of(class_id, sheet)
	if not poses.has(&""):
		found.append(&"the figure itself")
	for pose: StringName in poses:
		var held: LamplighterWeapons = LamplighterWeapons.of(poses[pose])
		var lit: bool = held.lit.size() > 1 and not held.flames.is_empty()
		if held.hand == Vector2.ZERO or not (lit or pose == &"bare"):
			found.append(pose)
	return found


## How many of the lit pixels of what [param hero] holds have one of [param light] on them in
## [param drawn].
static func shine(
	drawn: Dictionary[Vector2i, Color], hero: CharacterSprite, light: Array[Color]
) -> int:
	var held: LamplighterWeapons = LamplighterWeapons.of(hero.look.drawn_sheet)
	var to_world: Transform2D = held.to_world(hero)
	var found: int = 0
	for spot: Vector2 in held.lit:
		var at := Vector2i((to_world * (spot + LamplighterSpots.CENTRE)).floor())
		found += 1 if light.has(drawn.get(at, Color.BLACK)) else 0
	return found


## The share of [param places] on the body of [param monster] that have one of [param light] on them
## in [param drawn], at most [param off] pixels up or down from there.
static func share_lit(
	drawn: Dictionary[Vector2i, Color],
	monster: CharacterSprite,
	places: PackedVector2Array,
	light: Array[Color],
	off: int = 0
) -> float:
	var spots: PackedVector2Array = places.duplicate()
	LamplighterBody.of(monster.look.drawn_sheet).bring_to_world(monster, places, spots)
	var found: int = 0
	for spot: Vector2 in spots:
		var lit: bool = false
		for up: int in range(-off, off + 1):
			lit = lit or light.has(drawn.get(Vector2i(spot) + Vector2i.UP * up, Color.BLACK))
		found += 1 if lit else 0
	return float(found) / spots.size()


## The light on a line, which the glow lightens to the colour itself; and the rim of the lit floor,
## dimmer than the tone goes, and brighter as it opens.
func mixed_colours(tone: DeepglowTone) -> Array[Color]:
	const SHADE: float = LamplighterLitGround.SHADE
	const BRIGHT: float = LamplighterLitGround.BRIGHT
	return [
		tone.dim.lerp(tone.colour, LamplighterLook.UNDER_GLOW),
		tone.dim * Color(SHADE, SHADE, SHADE),
		tone.colour * Color(BRIGHT, BRIGHT, BRIGHT),
	]
