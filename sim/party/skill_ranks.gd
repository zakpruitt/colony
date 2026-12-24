class_name SkillRanks
extends RefCounted
## How practised the party is at each microskill, and the rank that gives. Practice belongs to the
## skill and not to a hero, so a skill given to another hero keeps its rank.

## The highest rank.
const TOP: int = 5
## The practice ranks 2, 3, 4 and 5 are reached at; `docs/balance.md` has the hours they give.
const RANK_AT: Array[int] = [10, 40, 110, 250]
## The practice a quest done gives, by its [enum QuestDef.Size].
const SIZE_PRACTICE: Array[int] = [1, 2, 4]
## The practice a gate opened gives.
const GATE_PRACTICE: int = 1
## What each rank past the first adds to the pace of the work.
const RANK_PACE: float = 0.15
## What each rank past the first adds to a quest's gold or XP, as a share of its plain pay.
const RANK_PAY: float = 0.15

## By microskill id; one never used has no entry.
var _practice: Dictionary[StringName, int] = {}


## The practice the party has at [param skill_id].
func practice(skill_id: StringName) -> int:
	return _practice.get(skill_id, 0)


## The rank of [param skill_id], 1 to [constant TOP].
func rank(skill_id: StringName) -> int:
	return _rank_of(practice(skill_id))


## The practice the next rank is reached at, or -1 at [constant TOP].
func next_at(skill_id: StringName) -> int:
	var now: int = rank(skill_id)
	return RANK_AT[now - 1] if now < TOP else -1


## What a quest of that skill pays, as a multiple of its plain pay: 1 at rank 1.
func pay(skill_id: StringName) -> float:
	return 1.0 + RANK_PAY * (rank(skill_id) - 1)


## What the rank adds to the pace of work in that skill, as a share of one worker's: 0 at rank 1.
func pace(skill_id: StringName) -> float:
	return RANK_PACE * (rank(skill_id) - 1)


## Adds [param amount] to the practice at [param skill_id]. Returns the ranks it reached, in order.
func train(skill_id: StringName, amount: int) -> Array[int]:
	var before: int = rank(skill_id)
	_practice[skill_id] = practice(skill_id) + amount
	var reached: Array[int] = []
	for rank_now: int in range(before + 1, rank(skill_id) + 1):
		reached.append(rank_now)
	return reached


## True once any skill has been practised.
func any() -> bool:
	return not _practice.is_empty()


## Each skill's practice, in [method Content.microskill_ids] order, for the simulation's state hash.
func hash_parts() -> Array:
	var parts: Array = ["skills"]
	for id: StringName in Content.microskill_ids():
		parts.append(practice(id))
	return parts


static func _rank_of(amount: int) -> int:
	var reached: int = 1
	for at: int in RANK_AT:
		if amount >= at:
			reached += 1
	return reached
