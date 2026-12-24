class_name AwayLine
extends RefCounted
## The journal's one line for a time away, closed or asleep: its words, and taking it out of the
## saved lines when a line with later totals tells it again.


## What the time away comes to, the time and the place in the report's words: [code]Away 3h 12m:
## Mossy Hollow 3 to 17, 1 guardian, 2 levels[/code], each part only when there is something to say.
static func words(report: AwayReport) -> String:
	var parts: PackedStringArray = []
	if report.area_after != report.area_before or report.depth_after != report.depth_before:
		parts.append(AwayStory.where(report))
	if report.guardians_slain > 0:
		parts.append(_counted(report.guardians_slain, "guardian"))
	var levels: int = 0
	for hero_id: int in report.levels_gained:
		levels += report.levels_gained[hero_id]
	if levels > 0:
		parts.append(_counted(levels, "level"))
	var away: String = "Away %s" % AwayStory.duration(report.seconds)
	return away if parts.is_empty() else "%s: %s" % [away, ", ".join(parts)]


## [param saved] ([method Journal.to_save]'s) without its newest line that tells [param report].
static func left_out(saved: Array, report: AwayReport) -> Array:
	var left: Array = saved.duplicate()
	var told: String = words(report)
	for i: int in left.size():
		var line: Dictionary = left[i]
		if line[Journal.WORDS_KEY] == told:
			left.remove_at(i)
			break
	return left


## [code]1 level[/code], [code]2 levels[/code].
static func _counted(many: int, what: String) -> String:
	return "%s %s%s" % [UiFormat.group_thousands(many), what, "" if many == 1 else "s"]
