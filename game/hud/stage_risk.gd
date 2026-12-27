class_name StageRisk
extends RefCounted
## How a stage looks for the party: one rule for the depth ladder and the area map, so the two
## never drift.


## The risk of [param stage]: safe at or above [param safe_stage], within reach while
## [param level] (what the stage is judged by, [method level_of]) is at most [param lowest] (the
## party's lowest hero level) plus one, dangerous beyond. With [param furthest] given (the map,
## judging another area), a stage counts as safe only once the party has reached it; -1 leaves that
## out (the ladder, where every stage at or above the safe one has been reached). A rough guide,
## not a promise: it changes no rule.
static func judge(
	stage: int, safe_stage: int, level: int, lowest: int, furthest: int = -1
) -> DepthLadder.Risk:
	var reached: bool = furthest < 0 or stage <= furthest
	if stage <= safe_stage and reached:
		return DepthLadder.Risk.SAFE
	if level <= lowest + 1:
		return DepthLadder.Risk.REACHABLE
	return DepthLadder.Risk.DANGEROUS


## The level [param stage] of area [param area_id] is judged by: the one its guardian is balanced
## for ([method StageGoals.guardian_level]) until the party of [param travel] has beaten it, the
## stage's own otherwise. Never under the stage's own: a guardian's stops at the heroes' cap.
static func level_of(travel: AreaTravel, area_id: StringName, stage: int) -> int:
	var area: AreaDef = Content.area(area_id)
	if area == null:
		return stage
	if guardian_ahead(travel, area_id, stage) != null:
		return maxi(StageGoals.guardian_level(area, stage), area.level_at(stage))
	return area.level_at(stage)


## The guardian of [param stage] of area [param area_id], or null where there is none or the party
## has beaten it before: one that has come back since is not judged by again.
static func guardian_ahead(travel: AreaTravel, area_id: StringName, stage: int) -> MonsterDef:
	if travel.beaten_stage(area_id) >= stage:
		return null
	var id: StringName = EncounterRoll.guardian_at(Content.area(area_id), stage)
	return Content.monster(id) if id != &"" else null
