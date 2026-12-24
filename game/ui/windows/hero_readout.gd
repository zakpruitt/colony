class_name HeroReadout
extends RefCounted
## What a [HeroWindow] says and the colours it says it in: its lines as shown, its bars'
## fractions, the colours of its header, its health line and its portrait's box, and what the hero
## is doing in words. It keeps the health line's trail and glint as [HeroFrameView] does: health
## lost lingers behind the line for [constant HeroFrameView.TRAIL_SECONDS] before it eases away,
## and a rise of [constant HeroFrameView.GLINT_RISE] or more glints once along it. It reads the
## simulation and its window and builds no node; it places the header's words and the tabs'
## badges ([method lay_out_header], [method pin]).

var _window: HeroWindow
## The end of the health lost: held for [member _trail_wait] seconds, then eased down to the line.
var _trail: EasedValue = EasedValue.new(HeroFrameView.EASE_SECONDS)
var _trail_wait: float = 0.0
## Seconds since a glint began along the health line; below 0 while none crosses.
var _glint_age: float = -1.0


## The readout of [param window].
func _init(window: HeroWindow) -> void:
	_window = window


## The text of a line of the window, for tests, whichever tab is open: &"class", &"role", &"level",
## &"health" (both its parts), &"xp", &"activity"; a stat's line (&"stat_damage" and the rest, see
## [method HeroStatsTab.line]); the Talents tab's &"talent_points" and &"paragon_points", and a
## paragon stat's &"training_power" ([code]Power 2 +6%[/code]); and &"microskills", the Hero tab's
## line of the skill held.
func line(key: StringName) -> String:
	_bring_up(key)
	if key == &"health":
		return _window._values[&"health"].text + _window._values[&"most"].text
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


## The label that shows header line [param key] (&"role", &"activity", &"level", &"health" for
## its number now, &"most" for the rest of it, &"xp"), or null.
func label(key: StringName) -> Label:
	return _window._values.get(key, null)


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


## The border of the portrait's box: the class's colour over a panel's edge, as on the hero's
## frame; the edge alone for a hero down.
func portrait_edge() -> Color:
	if _window._down:
		return UiColours.colour(UiColours.EDGE)
	return UiColours.over(_window._tint, HeroFrameView.BOX_EDGE_SHARE, UiColours.EDGE)


## Moves the health line from [param was] toward [param now] (shares of the most) by
## [param delta] seconds: a fall leaves the length lost behind it, a rise of a tenth or more
## sends a glint along it. A [param was] below 0 is a line not yet shown: it starts nothing.
func follow_health(was: float, now: float, delta: float) -> void:
	var timers := Vector2(_trail_wait, _glint_age)
	timers = follow(_window._health, _trail, timers, was, now, delta)
	_trail_wait = timers.x
	_glint_age = timers.y


## A health line's step, the window's and the frame's alike: [param health] eases from
## [param was] toward [param now] by [param delta] seconds; on a fall [param lost] holds the
## length lost for [constant HeroFrameView.TRAIL_SECONDS] and then eases down, and a rise of
## [constant HeroFrameView.GLINT_RISE] or more starts a glint. [param timers] holds the trail's
## wait and the glint's age (below 0 for none); the step returns them moved on. A [param was]
## below 0 is a line not yet shown: it starts nothing.
static func follow(
	health: EasedValue, lost: EasedValue, timers: Vector2, was: float, now: float, delta: float
) -> Vector2:
	var wait: float = timers.x
	var age: float = timers.y
	if was >= 0.0 and now < was:
		lost.snap(maxf(lost.value, health.value))
		wait = HeroFrameView.TRAIL_SECONDS
	elif was >= 0.0 and now - was >= HeroFrameView.GLINT_RISE - 0.0001:
		age = 0.0
	health.advance(now, delta)
	var left: float = delta
	if wait > 0.0:
		wait -= left
		left = maxf(-wait, 0.0)
		wait = maxf(wait, 0.0)
	if wait <= 0.0:
		lost.advance(now, left)
	if lost.value < health.value:
		lost.snap(health.value)
	if age >= 0.0:
		age += delta
		if age > UiBar.GLINT_SECONDS + 0.0001:
			age = -1.0
	return Vector2(wait, age)


## The health line at [param share] at once, nothing trailing or glinting.
func snap_health(share: float) -> void:
	_window._health.snap(share)
	_trail.snap(share)
	_trail_wait = 0.0
	_glint_age = -1.0


## Where the health lost ends along the line, from 0 to 1: at the line when nothing trails.
func trail() -> float:
	if _window._down:
		return 0.0
	return maxf(_trail.value, _window._health.value)


## Where a glint is along the health line's fill, from 0 to 1; below 0 while none crosses.
func glint_place() -> float:
	if _glint_age < 0.0:
		return -1.0
	return minf(_glint_age / UiBar.GLINT_SECONDS, 1.0)


## The name of the colour health lost trails in for the colour [param tint]: the class's dim,
## [code]soft[/code] for a class with none. Asked once as the tint is set, not as it is drawn.
static func dim_of(tint: StringName) -> StringName:
	if tint == UiColours.BONE:
		return UiColours.SOFT
	return StringName("%s_dim" % tint)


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


## The hero's experience in words, after its [code]XP[/code] caption, grouped in thousands as
## its health is: how far into its level and how much the level takes, then the level it leads to
## ("1,204 / 33,198 to level 25"), each number once; at the cap,
## [constant HeroFrameView.LAST_LEVEL_WORDS].
static func xp_words(hero: Hero) -> String:
	if hero.at_cap():
		return HeroFrameView.LAST_LEVEL_WORDS
	var floor_xp: int = Hero.xp_for_level(hero.level)
	var next_xp: int = Hero.xp_for_level(hero.level + 1)
	return (
		"%s / %s to level %d"
		% [
			UiFormat.group_thousands(hero.xp - floor_xp),
			UiFormat.group_thousands(next_xp - floor_xp),
			hero.level + 1
		]
	)


## Where the XP half of the header's numbers line starts in a window [param width] wide.
static func xp_x(width: float) -> float:
	return floorf(HeroWindow.TEXT_X + (width - HeroWindow.TEXT_X) / 2.0 + HeroWindow.GAP / 2.0)


## Lays the header's lines [param values] out in a window [param width] wide: the level and each
## number right-aligned, the XP caption at the half, what the hero does after its role.
static func lay_out_header(values: Dictionary[StringName, Label], width: float) -> void:
	var gap: float = HeroWindow.GAP
	var level: Label = values[&"level"]
	level.position.x = width - level.size.x
	var role: Label = values[&"role"]
	values[&"activity"].position.x = (
		HeroWindow.TEXT_X + role.size.x + (gap if role.size.x > 0 else 0.0)
	)
	var most: Label = values[&"most"]
	most.position.x = xp_x(width) - gap - most.size.x
	var health: Label = values[&"health"]
	health.position.x = most.position.x - health.size.x
	var xp: Label = values[&"xp"]
	xp.position.x = width - xp.size.x
	if values.has(&"xp_caption"):
		values[&"xp_caption"].position.x = xp_x(width)


## Shows [param count] on [param tag] while above 0, on the top right corner of [param tab], its
## pulse run on by [param delta] seconds.
static func pin(tag: UiBadge, count: int, tab: UiButton, delta: float) -> void:
	tag.count = count
	var shown: bool = count > 0
	if tag.visible != shown:
		tag.visible = shown
	var at: Vector2 = Vector2(tab.position.x + tab.size.x - 6.0, tab.position.y - 6.0)
	if tag.position != at:
		tag.position = at
	if shown:
		tag.advance(delta)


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


## Paints [param window]'s header: the portrait's box as on the hero's frame, the line under the
## tabs, the health line in the class's colour with the health lost trailing behind it, and the
## experience line beside it, whose part still to earn is [code]edge[/code] so an empty line
## still reads as a line. The window's body draws it.
static func paint_header(window: HeroWindow) -> void:
	window.body_draws += 1
	var readout: HeroReadout = window.readout
	var width: float = window.content_width
	_paint(window, HeroWindow.PORTRAIT_BOX, readout.portrait_edge())
	_paint(window, HeroWindow.PORTRAIT_BOX.grow(-1.0), UiColours.colour(UiColours.MID))
	_paint(window, Rect2(0, HeroWindow.TAB_LINE_Y, width, 1), UiColours.colour(UiColours.EDGE))
	var health: Color = readout.health_colour()
	var filled: float = 0.0 if window._down else window._health.value
	var half: float = xp_x(width)
	var top: float = HeroWindow.BARS_Y
	var tube := Rect2(
		HeroWindow.TEXT_X,
		top,
		half - HeroWindow.GAP - HeroWindow.TEXT_X,
		HeroWindow.HEALTH_BAR_HEIGHT
	)
	UiBar.draw_bar(window._body, tube, filled, health, health, health, readout.glint_place())
	var lost: float = roundf(tube.size.x * readout.trail())
	var kept: float = roundf(tube.size.x * filled)
	if filled > 0.0:
		kept = maxf(kept, 1.0)
	if lost > kept:
		var behind := Rect2(tube.position.x + kept, top, lost - kept, tube.size.y)
		_paint(window, behind, UiColours.colour(window._trail_tint))
	var soft: Color = UiColours.colour(UiColours.SOFT)
	var thin := Rect2(half, top, width - half, HeroWindow.XP_BAR_HEIGHT)
	UiBar.draw_bar(window._body, thin, window._xp.value, soft, soft, soft)
	var earned: float = roundf(thin.size.x * clampf(window._xp.value, 0.0, 1.0))
	if window._xp.value > 0.0:
		earned = maxf(earned, 1.0)
	if earned < thin.size.x:
		var to_earn := Rect2(thin.position.x + earned, top, thin.size.x - earned, thin.size.y)
		_paint(window, to_earn, UiColours.colour(UiColours.EDGE))
	window.bars_drawn.assign([tube, thin])
	window.bar_colours = PackedColorArray([health, soft])


## Paints [param rect] in [param colour] on [param window]'s header, noted while [UiBar] records,
## so a test reads every stroke of it.
static func _paint(window: HeroWindow, rect: Rect2, colour: Color) -> void:
	window._body.draw_rect(rect, colour)
	if UiBar.recording:
		UiBar.painted.append(rect)
		UiBar.painted_colours.append(colour)
