class_name RankWords
extends RefCounted
## A skill's rank ([SkillRanks]) in words: its name, what it gives, and how far the party's
## practice has come from it to the next. Every number is worked out from [SkillRanks]' own.

## The names of ranks 1 to [constant SkillRanks.TOP].
const NAMES: Array[String] = ["Novice", "Apprentice", "Adept", "Expert", "Master"]


## The name of rank [param rank], from 1.
static func name_of(rank: int) -> String:
	return NAMES[clampi(rank, 1, NAMES.size()) - 1]


## What rank [param rank] gives over the first: [code]30% quicker, pays 30% more[/code].
static func gives(rank: int) -> String:
	var past: int = rank - 1
	return (
		"%d%% quicker, pays %d%% more"
		% [roundi(SkillRanks.RANK_PACE * past * 100.0), roundi(SkillRanks.RANK_PAY * past * 100.0)]
	)


## The practice at [param skill_id] since its rank was reached (x), and all there is from that
## rank to the next (y): 0 at [constant SkillRanks.TOP].
static func progress(skills: SkillRanks, skill_id: StringName) -> Vector2i:
	var next: int = skills.next_at(skill_id)
	if next < 0:
		return Vector2i.ZERO
	var rank: int = skills.rank(skill_id)
	var from: int = SkillRanks.RANK_AT[rank - 2] if rank > 1 else 0
	return Vector2i(skills.practice(skill_id) - from, next - from)
