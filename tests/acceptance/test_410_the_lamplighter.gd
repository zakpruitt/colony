extends HeroCardsFixture
## Acceptance tests for specs/410-the-lamplighter/spec.md: what its cards say is so in a fight (R2).
## The tests over every hero hold R1, R6 and R7, and the tables of `dev.py parties` R5.

const SEED: int = 410
## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Lamplighter deals 10, each hero has 600 of its 1,000 health, and three
## enemies stand a tile apart, the first the nearest, the third the strongest. Of an ordinary
## strike it is told whether it is critical, not for how much ([method _worded]).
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
			"2.5 lamplighter hits enemy 1 for 6",
			"3.0 lamplighter heals rogue by 30",
			"3.5 lamplighter hits enemy 1 for 6",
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


func before_all() -> void:
	super()
	_of_class(&"lamplighter", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(SEEN)


## Everybody is hurt, so that what mends is seen to.
func _make_ready(_ability: StringName) -> void:
	for hero: Combatant in _battle.heroes:
		hero.health = 600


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
