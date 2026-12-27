class_name CountedBattle
extends Battle
## A [Battle] that counts what each fighter does, by its id, as the battle records it. It plays as
## any other.

## The damage each dealt, what got past shields and armour, a status's to whoever put it on.
var dealt: Dictionary[int, int] = {}
## The damage each took, the same blows.
var taken: Dictionary[int, int] = {}
## The health each gave back, none past the most a hero has; what a revival stands one up with too.
var healed: Dictionary[int, int] = {}
## The damage each one's shields absorbed, whoever wore them.
var absorbed: Dictionary[int, int] = {}


func record(
	kind: SimEvent.Kind, source: int, target: int = -1, amount: int = 0, flag: bool = false
) -> SimEvent:
	match kind:
		SimEvent.Kind.HIT:
			_add(dealt, source, amount)
			_add(taken, target, amount)
		SimEvent.Kind.HEALED, SimEvent.Kind.REVIVED:
			_add(healed, source, amount)
		SimEvent.Kind.MISSED:
			if flag:
				# The event does not say whose shield it was; the shield does, and one used up is
				# taken off only after this is recorded.
				var shield: CombatStatus = combatant(target).status(AbilityEffect.Status.SHIELDED)
				_add(absorbed, shield.source_id, amount)
	return super(kind, source, target, amount, flag)


## What the fighter with this id did, by the names the tables give it.
func did(id: int) -> Dictionary[String, int]:
	return {
		"deals": dealt.get(id, 0),
		"heals": healed.get(id, 0),
		"shields": absorbed.get(id, 0),
		"takes": taken.get(id, 0),
	}


static func _add(counts: Dictionary[int, int], id: int, amount: int) -> void:
	counts[id] = counts.get(id, 0) + amount
