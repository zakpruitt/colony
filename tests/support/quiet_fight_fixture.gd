class_name QuietFightFixture
extends AbilityKitFixture
## A test of what one move or one blow does: a fight in which nobody does anything of itself
## ([method _quiet]), and what happens in it done by hand, as a fight does it. A hero deals 10 and
## has 100 health.

const USER: int = 1
const FRIEND: int = 2
const OTHER: int = 3
const FOE: int = 11
const FOE_2: int = 12
const FOE_3: int = 13
const SUPPORT := HeroClassDef.Role.SUPPORT
const STRIKE := Battle.Via.STRIKE
const ACTION := Battle.Via.ACTION
## Seconds longer than any fight here.
const LONG: float = 1_000.0
const IDLE: Dictionary = {"windup": NEVER, "move_speed": 0.0}


## A fight on its first tick: heroes 1 and 2, or as many as [param heroes], and [param foes]
## monsters of 1,000 health from 11 on, none of whom does anything. The heroes stand at tiles 3, 2
## and 1, the monsters at 9, 10 and 11.
func _quiet(heroes: int = 2, foes: int = 1) -> Battle:
	var ours: Array = []
	for i: int in heroes:
		ours.append(_hero(USER + i, IDLE, SUPPORT))
	var theirs: Array = []
	for i: int in foes:
		theirs.append(_dummy(FOE + i))
	var battle: Battle = _battle(ours, theirs)
	battle.step()
	for i: int in heroes:
		battle.heroes[i].x = 3.0 - i
	for i: int in foes:
		battle.monsters[i].x = 9.0 + i
	battle.drain_events()
	return battle


## Puts [param effect], a status, on fighter [param bearer] now, from fighter [param giver].
func _give_status(battle: Battle, giver: int, bearer: int, effect: AbilityEffect) -> void:
	BattleStatuses.apply(
		battle, battle.combatant(giver), battle.combatant(bearer), effect, &"given"
	)


## Fighter [param source] deals [param target] a blow of [param amount] now: a strike, or an
## action's ("slam").
func _blow(
	battle: Battle, source: int, target: int, amount: int, crit: bool = false, via := STRIKE
) -> void:
	var by: StringName = &"" if via == STRIKE else &"slam"
	battle.deal(battle.combatant(source), battle.combatant(target), amount, crit, via, 0, by)


## What is told as fighter [param user] uses [param ability] on fighter [param target] now.
func _told_by(battle: Battle, user: int, ability: AbilityDef, target: int) -> Array[String]:
	battle.drain_events()
	BattleAbilities.use(battle, battle.combatant(user), ability, battle.combatant(target))
	return event_lines(battle.drain_events())
