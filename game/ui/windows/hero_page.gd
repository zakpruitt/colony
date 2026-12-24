class_name HeroPage
extends Control
## A hero window's Hero page: what the hero can do and the small skills it has, side by side.
## Two columns under a heading each in plain [code]soft[/code]
## ([code]Stats[/code], [code]Skills[/code]), [constant HEADING_GAP] pixels over what they head,
## so both start on one top: the left two fifths of the width hold the stats ([HeroStatsTab]) and
## under them the hero standing in its scene ([HeroFigure]), which does the move of the ability
## the mouse is over, the right three fifths the skills
## ([HeroSkillsTab]) and under them the four abilities, with a one-pixel [code]edge[/code]
## hairline between, from the page's top to its foot. Each column keeps [constant GAP] pixels
## clear of the hairline. In a window with more room than the columns need ([method fill]) both
## run down to its foot: the scene grows, and the abilities take what the skills leave.
##
## What changes while the page shows is said: a skill learned flashes its card's name, a stat's
## value that a level or an upgrade changed flashes its value, each
## [code]gold_hot[/code] then [code]gold[/code], back to [code]bone[/code] after
## [constant FLASH_SECONDS]. [HeroWindows] starts them for the events that may animate; whatever
## changed while the page was hidden shows at rest, and a page hidden mid-flash comes back at rest.

const Landscape = preload("res://game/ui/windows/hero_landscape.gd")
const Actions = preload("res://game/ui/windows/hero_actions.gd")
## The share of the width left of the hairline.
const LEFT_SHARE: float = 0.4
## UI pixels between a column and the hairline, under a heading, and between the stats and the
## scene or the skills and the abilities.
const GAP: float = 12.0
const HEADING_GAP: float = 6.0
const SECTION_GAP: float = 14.0
## The least height of the scene under the stats: room for the hero at twice its size.
const SCENE_LEAST: float = 92.0
## UI pixels between a heading's words and the rule after them.
const RULE_GAP: float = 8.0
## Where the columns start under their headings.
const COLUMNS_Y: float = UiText.LINE_HEIGHT + HEADING_GAP
## Seconds a change flashes, and the colours it steps through, each for an equal share of them.
const FLASH_SECONDS: float = 0.4
const FLASH_COLOURS: Array[StringName] = [&"gold_hot", &"gold"]

## The two columns: the stats left, the skills right.
var landscape: Landscape
var actions: Actions
var stats: HeroStatsTab
var skills: HeroSkillsTab
## The columns' headings.
var stats_heading: Label
var skills_heading: Label
## The height the columns need, whatever room the window gives them.
var needed: float = 0.0
## What the last draw painted, each stroke as [code][rect, colour][/code]. Tests read it.
var painted: Array[Array] = []

## The hairline between the columns, as last laid out.
var _hero: Hero
var _rule: Rect2 = Rect2()
## The room the window has for the page ([method fill]); 0 for no more than it needs.
var _room: float = 0.0
## Seconds left of each label's flash, and the colour it rests at.
var _flashes: Dictionary[Label, float] = {}
var _rests: Dictionary[Label, StringName] = {}
## The flashes that ended this frame, kept between frames so a frame builds no array.
var _ended: Array[Label] = []


## The Hero page of hero [param hero_id], [param width] UI pixels wide; [param tips] gives the
## skills and the ability shortcuts their tooltips (none with null).
func _init(simulation: Simulation, hero_id: int, width: float, tips: UiTip = null) -> void:
	name = "HeroPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var split: float = floorf(width * LEFT_SHARE)
	var right: float = split + 1.0 + GAP
	_hero = simulation.party.hero(hero_id)
	landscape = Landscape.new(ClassTint.of(_hero))
	add_child(landscape)
	actions = Actions.new(_hero, width - right, tips)
	add_child(actions)
	actions.pointed.connect(landscape.figure.point)
	stats = HeroStatsTab.new(simulation, hero_id, split - GAP)
	stats.position = Vector2(0, COLUMNS_Y)
	landscape.position = Vector2(0, COLUMNS_Y + stats.size.y + SECTION_GAP)
	landscape.size = Vector2(split - GAP, SCENE_LEAST)
	add_child(stats)
	skills = HeroSkillsTab.new(simulation, hero_id, width - right, tips)
	skills.position = Vector2(right, COLUMNS_Y)
	add_child(skills)
	stats_heading = WindowText.label("StatsHeading", "Stats", UiColours.SOFT)
	add_child(stats_heading)
	skills_heading = WindowText.label("SkillsHeading", "Skills", UiColours.SOFT)
	skills_heading.position = Vector2(right, 0)
	add_child(skills_heading)
	_rule = Rect2(split, 0, 1, 0)
	size = Vector2(width, COLUMNS_Y)
	_fit()


## Brings both columns up to date with the hero and runs the flashes on by [param delta] seconds.
## The window calls it on every advance while the page is open, so only then does the figure move.
func refresh(delta: float) -> void:
	stats.refresh()
	skills.refresh(delta)
	actions.refresh(_hero)
	_fit()
	landscape.figure.advance(delta)
	if not _flashes.is_empty():
		_run_flashes(delta)


## Gives the page [param room] UI pixels of height to fill; with less than it needs, it keeps
## its own ([member needed]) and the window scrolls.
func fill(room: float) -> void:
	if room == _room:
		return
	_room = room
	_fit()


## The hairline between the columns, in the page's pixels.
func rule() -> Rect2:
	return _rule


## Brings the stats up to date and flashes each value that changed: a level or an upgrade just
## came, and may be shown as it comes.
func flash_stats() -> void:
	stats.refresh()
	for key: StringName in stats.changed:
		_flash(stats.value_labels[key], UiColours.BONE)
	_fit()


## Flashes the name of the card of [param skill], just learned.
func flash_skill(skill: MicroskillDef) -> void:
	skills.refresh()
	for card: HeroSkillsTab.Card in skills.cards:
		if card.skill == skill and card.learned:
			_flash(card.name_label, UiColours.BONE)
	_fit()


## Ends every flash at once, each label at its resting colour.
func settle() -> void:
	for label: Label in _flashes:
		WindowText.set_colour(label, _rests[label])
	_flashes.clear()
	_rests.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		settle()


func _draw() -> void:
	painted.clear()
	var edge: Color = UiColours.colour(UiColours.EDGE)
	draw_rect(_rule, edge)
	var stats_start: float = WindowText.ink(stats_heading) + RULE_GAP
	draw_rect(Rect2(stats_start, 6, _rule.position.x - GAP - stats_start, 1), edge)
	var skills_start: float = WindowText.ink(skills_heading) + RULE_GAP
	draw_rect(Rect2(skills.position.x + skills_start, 6, skills.size.x - skills_start, 1), edge)
	painted.append([_rule, edge])


func _flash(label: Label, rest: StringName) -> void:
	_flashes[label] = FLASH_SECONDS
	_rests[label] = rest
	WindowText.set_colour(label, FLASH_COLOURS[0])


func _run_flashes(delta: float) -> void:
	for label: Label in _flashes:
		var left: float = _flashes[label] - delta
		_flashes[label] = left
		if left <= 0.0001:
			WindowText.set_colour(label, _rests[label])
			_ended.append(label)
			continue
		var step: int = mini(
			floori((1.0 - left / FLASH_SECONDS) * FLASH_COLOURS.size()), FLASH_COLOURS.size() - 1
		)
		WindowText.set_colour(label, FLASH_COLOURS[step])
	for label: Label in _ended:  # erased after the loop, which may not change what it walks
		_flashes.erase(label)
		_rests.erase(label)
	_ended.clear()


## Runs the hairline down the taller column and sizes the page to it, redrawing only on a
## change: the scene starts under the stats and the abilities under the skills, and each runs to
## the foot.
func _fit() -> void:
	var start: float = COLUMNS_Y + skills.size.y + SECTION_GAP
	var scene: float = COLUMNS_Y + stats.size.y + SECTION_GAP
	var columns: float = maxf(scene + SCENE_LEAST, start + actions.least())
	needed = columns
	columns = maxf(columns, _room)
	var tall: float = columns
	var placed: bool = landscape.position.y == scene and actions.position.y == start
	if tall == size.y and _rule.size.y == columns and placed:
		return
	actions.position = Vector2(skills.position.x, start)
	actions.stretch(columns - start)
	landscape.position.y = scene
	landscape.size.y = columns - scene
	landscape.fit()
	# The least first: a page may not be made smaller than the least it had.
	custom_minimum_size = Vector2(size.x, tall)
	size = custom_minimum_size
	_rule.size.y = columns
	queue_redraw()
