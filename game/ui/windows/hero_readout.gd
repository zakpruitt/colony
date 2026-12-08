class_name HeroReadout
extends RefCounted
## What a [HeroWindow] says and the colours it says it in: its lines as shown, its bars'
## fractions, the colours of its header, its health bar and its portrait's box, and what the hero
## is doing in words. It reads the simulation and its window, which lays out what it answers,
## and builds no node.

var _window: HeroWindow


## The readout of [param window].
func _init(window: HeroWindow) -> void:
	_window = window


## The text of a line of the window, for tests, whichever tab is open: &"class", &"role",
## &"level", &"health", &"xp", &"activity"; a stat's line (&"stat_damage" and the rest, see
## [method HeroStatsTab.line]); the Talents tab's &"talent_points" and &"paragon_points", and a
## paragon stat's &"training_power" ([code]Power 2 +6%[/code]); and &"microskills", the Skills
## tab's lines, one per line.
func line(key: StringName) -> String:
	_bring_up(key)
	var shown: Label = _line_label(key)
	if shown != null:
		return shown.text
	if key == &"microskills":
		return "\n".join(PackedStringArray(_window.skills.lines()))
	for cell: ParagonCell in _window.points.paragon_cells:
		if key == StringName("training_" + String(cell.id)):
			return cell.text()
	return _window.stats.line(key) if HeroStatsTab.STAT_NAMES.has(key) else ""


## The fraction a bar shows this frame: &"health" or &"xp".
func bar_fraction(key: StringName) -> float:
	match key:
		&"health":
			return _window._health.value
		&"xp":
			return _window._xp.value
	return 0.0


## The colour a header line is drawn in (&"activity", &"level" and so on).
func line_colour(key: StringName) -> Color:
	var value: Label = _window._values.get(key, null)
	return value.get_theme_color(&"font_color") if value != null else Color.BLACK


## True while a living hero's health is at or under [constant HeroFrameView.LOW_AT]: its bar
## blinks, as its frame's does.
func is_low() -> bool:
	return not _window._down and _window._health.value <= HeroFrameView.LOW_AT


## The health bar's colour now: the class's at any health, dimmed in the dim half of a low
## hero's blink.
func health_colour() -> Color:
	if is_low():
		return FramePiece.blinking(_window._tint, UiColours.MID)
	return UiColours.colour(_window._tint)


## The border of the portrait's box: the class's colour, a panel's edge for a hero down.
func portrait_edge() -> Color:
	return UiColours.colour(UiColours.EDGE if _window._down else _window._tint)


## What the hero is doing, in words; [param fighter] is its fighter in the battle under way, or
## null outside a fight.
func activity(fighter: Combatant) -> String:
	var hero: Hero = _window._hero()
	if hero != null and _window._is_benched(hero):
		return HeroWindow.BENCH_WORDS
	var expedition: Expedition = _window._simulation.expedition
	if expedition.state == Expedition.State.REVIVING:
		return HeroWindow.DOING_WORDS[Expedition.State.REVIVING]
	if _window._down:
		return HeroWindow.DOWN_WORDS
	if expedition.state == Expedition.State.FIGHTING:
		return _fighting(fighter)
	if HeroWindow.DOING_WORDS.has(expedition.state):
		return HeroWindow.DOING_WORDS[expedition.state]
	return HudFrame.STATE_WORDS.get(expedition.state, "")


## The hero's experience in words: "120 / 570 XP, 450 to level 13".
static func xp_words(hero: Hero) -> String:
	var floor_xp: int = Hero.xp_for_level(hero.level)
	var next_xp: int = Hero.xp_for_level(hero.level + 1)
	return (
		"%d / %d XP, %d to level %d"
		% [hero.xp - floor_xp, next_xp - floor_xp, next_xp - hero.xp, hero.level + 1]
	)


func _fighting(fighter: Combatant) -> String:
	if fighter == null or fighter.target_id < 0:
		return "Fighting"
	var simulation: Simulation = _window._simulation
	var target: Combatant = simulation.expedition.battle.combatant(fighter.target_id)
	if target == null:
		return "Fighting"
	if target.team == Combatant.Team.HEROES:
		var ally: Hero = simulation.party.hero(target.id)
		return "Healing %s" % ally.def().display_name if ally != null else "Healing"
	var monster: MonsterDef = Content.monster(target.def_id)
	return "Fighting %s" % monster.display_name if monster != null else "Fighting"


## Brings the tab that shows line [param key] up to date, open or not: a hidden tab is left alone
## each frame, so it is read as it would show.
func _bring_up(key: StringName) -> void:
	if HeroStatsTab.STAT_NAMES.has(key):
		_window.stats.refresh()
	elif key == &"microskills":
		_window.skills.refresh()
	elif key in [&"talent_points", &"paragon_points"] or String(key).begins_with("training_"):
		_window.abilities.refresh(0.0)


## The label that shows line [param key] whole, or null for a line made of several.
func _line_label(key: StringName) -> Label:
	match key:
		&"class":
			return _window.class_label
		&"talent_points":
			return _window.points.points_label
		&"paragon_points":
			return _window.points.paragon_label
	return _window._values.get(key, null)
