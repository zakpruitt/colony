class_name FightMemory
extends RefCounted
## What a fighter remembers of the fight it is in, for the effects that ask for it: its own blows,
## those that struck it, the damage it has kept, those that wait while it is stopped, and until when
## it shakes off stuns. Made anew for each fight ([method Combatant.reset_abilities]).

## How many of the blows that took its health a fighter remembers.
const BLOWS_BACK: int = 3

## Its own last blow and its hardest, the first of two as hard, or null: a strike's, an action's or
## a passive's, that is no blow [member Blow.again].
var last: Blow = null
var hardest: Blow = null
## Who dealt the last strike or action's blow that took health or shield from it, or the last one
## taken back ([method take_back]), whichever came later; -1 for none.
var striker_id: int = -1
## The last [constant BLOWS_BACK] strikes' and actions' blows that took its health, oldest first,
## without those taken back.
var hurts: Array[Blow] = []
## The damage it has taken, what a shield stopped as well, that no ability has spent
## ([constant AbilityEffect.Scale.KEPT]): at most its maximum health.
var kept: int = 0
## The blows that came while it was stopped and have not landed, in the order they came.
var waiting: Array[Blow] = []
## True once it has been stood up in this fight.
var stood_up: bool = false
## The first tick after its last stun on which a guardian can be stunned again
## ([constant BattleStatuses.SHAKES_OFF_SECONDS]).
var steady_until: int = 0

## How many blows have waited on it in this fight.
var _held: int = 0


## Notes [param blow], one of its own, as it lands.
func dealt(blow: Blow) -> void:
	if blow.via == Battle.Via.STATUS or blow.again:
		return
	last = blow
	if hardest == null or blow.amount > hardest.amount:
		hardest = blow


## Notes [param blow] as it lands on the fighter, whose maximum health is [param most].
func suffered(blow: Blow, most: int) -> void:
	kept = mini(kept + blow.amount, most)
	if not blow.is_struck():
		return
	striker_id = blow.source_id
	if blow.took > 0:
		hurts.append(blow)
		if hurts.size() > BLOWS_BACK:
			hurts.pop_front()


## Keeps [param blow], which comes while the fighter is stopped, to land later, and numbers it
## ([member Blow.waited]).
func hold(blow: Blow) -> void:
	blow.waited = _held
	_held += 1
	waiting.append(blow)


## The blow of its own that would happen again, its hardest with [param best], or null.
func to_repeat(best: bool) -> Blow:
	return hardest if best else last


## The last blow that took its health, which it forgets, or null: for whoever undoes it. Who dealt
## it counts as the last to have struck the fighter, though another's has come at its shield since.
func take_back() -> Blow:
	var undone: Blow = hurts.pop_back()
	if undone != null:
		striker_id = undone.source_id
	return undone


## All the damage it has kept; it keeps none from here on until it is hurt again.
func spend() -> int:
	var spent: int = kept
	kept = 0
	return spent
