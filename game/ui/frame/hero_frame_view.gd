class_name HeroFrameView
extends Control
## One hero's frame along the bottom of the screen, on the sharp layer, a plain plate: the class
## portrait in its box, the class in bold, up to three status marks, the level ([code]Lv 12[/code])
## and the tag counting what the hero has for the player to do; under them the health as a thin
## line of the class's colour with its number under it ([code]34 / 40[/code], the first number
## bone, the rest faint), and the experience line along the plate's bottom edge. The frame is its
## class's: the name, the line and the portrait's border are the class's colour whatever the
## hero's health, and no colour says a state. Health lost lingers behind the line in the class's
## dim colour ([constant TRAIL_SECONDS]) before it eases away; a rise of a tenth or more glints
## once along the line. Low health blinks the line and the number; a hit flashes the border and
## the face white; a dead hero's frame is grey with a skull for a portrait and [code]Down[/code]
## where the number was, [code]Recovering[/code] during a revival while the line fills again. A
## level gained flashes the border gold ([constant LEVEL_FLASH_SECONDS]), glints the line and
## restarts the experience line. Its border is the class's colour while the hero's window is
## open, and a click opens or closes that window. A level steps the level number up in gold
## ([method step_level]) and a talent point gained pulses the tag three times
## ([method pulse_tag]); [Milestones] starts both.
##
## The frame is drawn again only when what it paints changes: a still one never, a blinking one
## as its blink turns, an easing, trailing or glinting one every frame of that.
##
## The tag counts the hero's unspent talent and paragon points and the microskills learned since
## the hero's Hero tab was last open, as the hero window's tab tags do, and the ranks of a skill
## ([SkillRanks]) reached in work the hero led since then.
##
## A frame is a place in the line: when another hero goes down there, [method show_hero] makes it
## that hero's at once. Its portrait is the class the hero looks like ([method HeroClassDef.look]).

## Clicking the frame opens or closes this hero's window.
signal clicked(hero_id: int)

## The frame's size in UI pixels.
const SIZE: Vector2 = Vector2(214, 48)
## Seconds a bar takes to ease to a new value.
const EASE_SECONDS: float = 0.3
## Seconds health lost stays behind the line before it eases down to the fill.
const TRAIL_SECONDS: float = 0.35
## Seconds a hit flashes the frame.
const FLASH_SECONDS: float = 0.12
## Seconds a level gained flashes the border, in three steps: [code]gold_hot[/code],
## [code]gold[/code], [code]gold_dim[/code].
const LEVEL_FLASH_SECONDS: float = 0.6
const LEVEL_FLASH_COLOURS: Array[StringName] = [&"gold_hot", &"gold", &"gold_dim"]
## The least rise of health in one step, as a share of the most, that glints the line.
const GLINT_RISE: float = 0.1
## Seconds a level's number stays stepped up, and the pixels it starts raised by (it
## comes down a pixel at a time).
const STEP_SECONDS: float = 0.6
const STEP_LIFT: int = 3
## How many times the tag pulses for a talent point gained, the seconds of each pulse,
## and how big the tag gets at its peak.
const TAG_PULSES: int = 3
const TAG_PULSE_SECONDS: float = 0.3
const TAG_POP: float = 1.4
## At or under this share of its health a living hero is low: the line and the number blink.
const LOW_AT: float = 0.25
## How much of the portrait's border is the class's colour, over [code]edge[/code].
const BOX_EDGE_SHARE: float = 0.45
## How much of the portrait's box is white in a hit's flash, over [code]mid[/code].
const FLASH_SHARE: float = 0.45
## The portrait's box, the portrait in it (its 16x16 art at its own size, so that the hero
## window's portrait is twice the frame's), and the health line, from the box's right to six
## pixels short of the plate's right edge.
const ICON_BOX: Rect2 = Rect2(6, 6, 28, 28)
const ICON_SIZE: Vector2 = Vector2(16, 16)
const HEALTH_BAR: Rect2 = Rect2(40, 20, 168, 6)
## The experience line, one pixel along the inside of the plate's bottom edge.
const XP_LINE: Rect2 = Rect2(1, 46, 212, 1)
## The top of the name's row and of the number's under the line, and the pixels between the tag
## and the level left of it.
const TEXT_Y: float = 5.0
const NUMBER_Y: float = 27.0
const MARKER_GAP: float = 12.0
## The status marks' scale: their pixel art drawn at a whole multiple.
const MARK_SCALE: float = 2.0
## What a click on the frame does, the end of its tooltip.
const CLICK_TIP: String = "Click for details"
## No statuses, shown while no fighter bears one.
const NO_STATUSES: Array[ShownStatus] = []
## The experience line's colour on the frame, and the bone of the hero window's experience bar.
const XP_LINE_COLOUR: StringName = UiColours.SOFT
const XP_COLOUR: StringName = UiColours.BONE
## What a hero at the cap says in place of its XP numbers: at the start of its frame's tooltip,
## and in its window ([method HeroReadout.xp_words]).
const LAST_LEVEL_WORDS: String = "Level %d, the last" % Hero.LEVEL_CAP

var hero_id: int
var icon: TextureRect
var name_label: Label
var level_label: Label
## The hero's health now as a number, under the line at its left, in bone; [code]Down[/code] or
## [code]Recovering[/code] in its place for a hero down.
var health_label: Label
## The rest of the number after it, [code] / 40[/code], in faint.
var most_label: Label
## True while the party is being revived after a wipe: set by the HUD before [method refresh].
var recovering: bool = false
## How far the revival has come, from 0 to 1: set by the HUD before [method refresh]. The bar
## fills to it while [member recovering].
var recovery: float = 0.0
## True while this hero's window is open: the frame's border is the class's colour.
var marked: bool = false
## The hero's fighter in the battle under way, or null outside a fight: set by the HUD before
## [method refresh].
var fighter: Combatant
## The party's gold: set by the HUD before [method refresh]. Nothing on the frame reads it.
var gold: int = 0
## The tag saying this hero has something for the player to do.
var marker: UiBadge
## The statuses the hero bears in a fight.
var status_icons: StatusIcons
## Seconds left of the level number's step up, and of the tag's pulses; 0 when still.
var level_step: float = 0.0
var tag_pulse: float = 0.0
## How many times the frame has been drawn. Tests read it.
var draws: int = 0
## What the frame shows now: its bars as eased, its states and the colours it paints.
var shown: HeroFrameShown

var _hud: Hud
## The hero, as last refreshed.
var _hero: Hero
var _class_id: StringName
## The name of the frame's colour: its class's, or bone for a class with no figure and so none.
var _tint: StringName = UiColours.BONE
## The name of the colour health lost trails in: the class's dim ([method HeroReadout.dim_of]).
var _trail_tint: StringName = UiColours.SOFT
var _icon_part: StringName = &""
var _dead: bool = false
var _flash: float = 0.0
## Seconds left of a level's flash of the border.
var _level_flash: float = 0.0
var _health: EasedValue = EasedValue.new(EASE_SECONDS)
## The health the line heads for, as last refreshed: a fall from it starts the trail, a rise of
## [constant GLINT_RISE] a glint.
var _health_goal: float = 0.0
## The end of health lost: held for [member _trail_wait] seconds, then eased down to the fill.
var _trail: EasedValue = EasedValue.new(EASE_SECONDS)
var _trail_wait: float = 0.0
## Seconds since a glint began along the line; below 0 while none crosses.
var _glint_age: float = -1.0
var _xp: EasedValue = EasedValue.new(EASE_SECONDS)
## How many microskills the hero had when their Hero page was last open (or when the frame was
## made), as the hero window counts them.
var _skills_seen: int = 0
## The ranks reached in work the hero led since then.
var _ranks_unseen: int = 0
## What the words were last set from, what the frame was last drawn from, and the tag's pop.
var _worded: ShownValues = ShownValues.new()
var _drawn: ShownValues = ShownValues.new()
var _hover: bool = false
var _pressed: bool = false
var _popped: float = 1.0
## The hero's level when its microskills were last counted, and the count.
var _learned_at: int = -1
var _learned: int = 0


## A frame for [param hero], drawing its portraits from [param hud].
func _init(hero: Hero, hud: Hud) -> void:
	shown = HeroFrameShown.new(self)
	hero_id = hero.id
	_hero = hero
	_hud = hud
	if hud != null and hud.looks != null:
		hud.looks.changed.connect(_on_looks_changed)
	if hud != null and hud.world_view() != null:
		hud.world_view().listeners.hear(_on_sim_event, [SimEvent.Kind.SKILL_RANKED])
	_class_id = hero.def().look()
	_tint = ClassTint.of_look(_class_id)
	_trail_tint = HeroReadout.dim_of(_tint)
	name = "Frame%d" % hero.id
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	icon = TextureRect.new()
	icon.name = "Icon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = ICON_BOX.position + (ICON_BOX.size - ICON_SIZE) / 2.0
	icon.size = ICON_SIZE
	add_child(icon)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	name_label = UiText.label(hero.def().display_name, _tint, true)
	name_label.name = "Name"
	name_label.position = Vector2(HEALTH_BAR.position.x, TEXT_Y)
	add_child(name_label)
	level_label = UiText.label("", UiColours.SOFT)
	level_label.name = "Level"
	add_child(level_label)
	health_label = UiText.label("", UiColours.BONE)
	health_label.name = "Health"
	health_label.position = Vector2(HEALTH_BAR.position.x, NUMBER_Y)
	add_child(health_label)
	most_label = UiText.label("", UiColours.FAINT)
	most_label.name = "Most"
	add_child(most_label)
	status_icons = StatusIcons.new()
	status_icons.scale = Vector2.ONE * MARK_SCALE
	add_child(status_icons)
	marker = UiBadge.new()
	marker.name = "Marker"
	add_child(marker)
	_skills_seen = hero.microskills().size()
	_health_goal = _health_fraction(hero)
	_health.snap(_health_goal)
	_trail.snap(_health_goal)
	_xp.snap(xp_progress(hero))
	refresh(hero, 0.0)


## Makes the frame [param hero]'s, the hero now going down at its place: its name, level, bars
## and tag as they are, with nothing flashing or pulsing.
func show_hero(hero: Hero) -> void:
	hero_id = hero.id
	_hero = hero
	_class_id = hero.def().look()
	_tint = ClassTint.of_look(_class_id)
	_trail_tint = HeroReadout.dim_of(_tint)
	fighter = null
	WindowText.set_text(name_label, hero.def().display_name)
	_skills_seen = hero.microskills().size()
	_ranks_unseen = 0
	_learned_at = -1
	_icon_part = &""
	_worded = ShownValues.new()
	_drawn = ShownValues.new()
	snap()


## The hero's progress from its level toward the next, from 0 to 1; 1 at the cap.
static func xp_progress(hero: Hero) -> float:
	if hero.at_cap():
		return 1.0
	var floor_xp: int = Hero.xp_for_level(hero.level)
	var next_xp: int = Hero.xp_for_level(hero.level + 1)
	return clampf(float(hero.xp - floor_xp) / float(maxi(next_xp - floor_xp, 1)), 0.0, 1.0)


## Brings the frame up to date with [param hero] and advances its animations by [param delta].
## During a fight the health and death are [member fighter]'s, else the hero's own.
func refresh(hero: Hero, delta: float) -> void:
	_hero = hero
	_flash = maxf(_flash - delta, 0.0)
	_level_flash = maxf(_level_flash - delta, 0.0)
	level_step = maxf(level_step - delta, 0.0)
	tag_pulse = maxf(tag_pulse - delta, 0.0)
	var points: Vector2i
	if fighter != null:
		points = Vector2i(fighter.health, fighter.max_health)
		_dead = not fighter.is_alive()
	else:
		points = Vector2i(hero.health, hero.max_health())
		_dead = not hero.is_alive()
	var health: float = clampf(float(points.x) / maxi(points.y, 1), 0.0, 1.0)
	if (
		health != _health_goal
		or _health.value != health
		or _trail.value != health
		or _trail_wait > 0
		or _glint_age >= 0
	):
		_follow_health(health, delta)
	var xp: float = xp_progress(hero)
	if _xp.value != xp:
		_xp.advance(xp, delta)
	var part: StringName = &"skull" if _dead else _class_id
	if part != _icon_part:
		_icon_part = part
		var looks: HeroLooks = _hud.looks if _hud != null and not _dead else null
		icon.material = HeroPortrait.look_of(hero, looks)
		if _dead:
			icon.texture = _hud.icon(part) if _hud != null else null
		else:
			icon.texture = HeroPortrait.of(part, HeroPortrait.worn_by(hero, looks))
	var unspent: int = HeroWindow.unspent(hero)
	_refresh_marker(hero, delta, unspent)
	_refresh_statuses()
	var dim: bool = FramePiece.blink_dim()
	var low: bool = shown.is_low()
	var level_colour: StringName = UiColours.SOFT
	if level_step > 0.0 or unspent > 0:
		level_colour = UiColours.GOLD
	_worded.begin()
	_worded.see(hero.level)
	_worded.see(recovering)
	_worded.see(_dead)
	_worded.see(level_colour)
	_worded.see(points)
	_worded.see(marker.visible)
	_worded.see(marker.size.x)
	_worded.see(step_lift(level_step))
	_worded.see(status_icons.kinds.size())
	if _worded.changed():
		_show_words(hero, points)
		WindowText.set_colour(level_label, level_colour)
		WindowText.set_colour(name_label, UiColours.FAINT if _dead else _tint)
	var shade: float = FramePiece.DIM_SHARE if low and dim else 1.0
	if health_label.self_modulate.a != shade:
		health_label.self_modulate.a = shade
		most_label.self_modulate.a = shade
	_drawn.begin()
	_drawn.see(shown.edge_colour())
	_drawn.see(_flash > 0.0)
	_drawn.see(_dead)
	_drawn.see(_xp.value)
	_drawn.see(recovering)
	_drawn.see(_bar_fraction())
	_drawn.see(shown.trail())
	_drawn.see(glint_place())
	_drawn.see(low and dim)
	if _drawn.changed():
		queue_redraw()


## Moves the line toward [param health] by [param delta] seconds: a fall leaves the length lost
## behind it for [constant TRAIL_SECONDS] and then eases it down; a rise of
## [constant GLINT_RISE] or more sends a glint along it.
func _follow_health(health: float, delta: float) -> void:
	var timers := Vector2(_trail_wait, _glint_age)
	timers = HeroReadout.follow(_health, _trail, timers, _health_goal, health, delta)
	_trail_wait = timers.x
	_glint_age = timers.y
	_health_goal = health


## Words the level and the health, and lays them out.
func _show_words(hero: Hero, points: Vector2i) -> void:
	WindowText.set_text(level_label, "Lv %d" % hero.level)
	# Where the number was, "Down" for a fallen hero, "Recovering" during a revival.
	var now: String = UiFormat.group_thousands(maxi(points.x, 0))
	var most: String = " / %s" % UiFormat.group_thousands(maxi(points.y, 1))
	if recovering:
		now = "Recovering"
		most = ""
	elif _dead:
		now = "Down"
		most = ""
	WindowText.set_text(health_label, now)
	WindowText.set_text(most_label, most)
	_lay_out()


## The line shows the hero's health and experience at once, and a flash, trail or glint ends:
## after a stall, when what happened is long over.
func snap() -> void:
	_flash = 0.0
	_level_flash = 0.0
	level_step = 0.0
	tag_pulse = 0.0
	_glint_age = -1.0
	_trail_wait = 0.0
	var health: float = _health_fraction(_hero)
	if fighter != null:
		health = clampf(float(fighter.health) / float(maxi(fighter.max_health, 1)), 0.0, 1.0)
	_health_goal = health
	_health.snap(health)
	_trail.snap(health)
	_xp.snap(xp_progress(_hero))
	refresh(_hero, 0.0)


func _point(inside: bool) -> void:
	_hover = inside
	_pressed = false
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	_pressed = button.pressed
	queue_redraw()
	if _pressed:
		clicked.emit(hero_id)
		accept_event()


## The frame's tooltip, as [method HeroWindows.frame_tip] builds it: the hero's statuses with the
## seconds each has left, then what a click does. At the cap it starts with
## [constant LAST_LEVEL_WORDS], as the frame shows no XP numbers of its own.
func tip() -> String:
	var tally: TallyWindow = _hud.tally if _hud != null else null
	var line: String = tally.text.status_line(hero_id) if tally != null and not _dead else ""
	var said: String = HeroWindows.frame_tip(_hero, line)
	return "%s. %s" % [LAST_LEVEL_WORDS, said] if _hero.at_cap() else said


## Where a glint is along the health line's fill, from 0 to 1; below 0 while none crosses.
func glint_place() -> float:
	if _glint_age < 0.0:
		return -1.0
	return minf(_glint_age / UiBar.GLINT_SECONDS, 1.0)


## The health as the frame words it, both parts: [code]34 / 40[/code], or [code]Down[/code] or
## [code]Recovering[/code] for a hero down.
func health_text() -> String:
	return health_label.text + most_label.text


## The frame's tooltip title: the hero's class and level.
func tip_title() -> String:
	return "%s, level %d" % [_hero.def().display_name, _hero.level]


## The hero was hit: flash the frame for an instant.
func hit() -> void:
	_flash = FLASH_SECONDS


## The hero levelled up: the border flashes gold, a glint crosses the line and the experience
## line starts again from empty.
func level_up() -> void:
	_level_flash = LEVEL_FLASH_SECONDS
	_glint_age = 0.0
	_xp.snap(0.0)


## The level number steps up, in gold, for [constant STEP_SECONDS].
func step_level() -> void:
	level_step = STEP_SECONDS


## The tag pulses [constant TAG_PULSES] times (it shows which hero has a point).
func pulse_tag() -> void:
	tag_pulse = TAG_PULSES * TAG_PULSE_SECONDS


## How many pixels a number [param left] seconds from the end of its step up is raised: from
## [constant STEP_LIFT] down a pixel at a time to 0.
static func step_lift(left: float) -> float:
	return ceilf(clampf(left / STEP_SECONDS, 0.0, 1.0) * STEP_LIFT)


## Counts a rank reached in work this hero led, however long ago: the tag is no moving thing.
func _on_sim_event(event: SimEvent) -> void:
	if event.source_id == hero_id:
		_ranks_unseen += 1


## Brings [member marker] up to date with [param hero] (marking the microskills and ranks its open
## Hero tab shows as seen, as the window does) and runs its pulse on by [param delta] seconds.
func _refresh_marker(hero: Hero, delta: float, unspent: int) -> void:
	if hero.level != _learned_at:  # the microskills change only with the level
		_learned_at = hero.level
		_learned = hero.microskills().size()
	var learned: int = _learned
	if learned != _skills_seen or _ranks_unseen > 0:
		var windows: HeroWindows = _hud.hero_windows if _hud != null else null
		var open: HeroWindow = windows.window_of(hero_id) if windows != null else null
		if open != null and open.is_open() and open.pages.chosen() == HeroWindow.Page.HERO:
			_skills_seen = learned
			_ranks_unseen = 0
	var count: int = unspent + maxi(learned - _skills_seen, 0) + _ranks_unseen
	if marker.count != count or marker.visible != (count > 0):
		marker.count = count
		marker.visible = count > 0
		queue_redraw()
	if count > 0:
		marker.advance(delta)
	if tag_pulse == 0 and _popped == 1.0:
		return
	# Each pulse swells the tag about its middle and lets it back.
	var beat: float = fmod(tag_pulse, TAG_PULSE_SECONDS) / TAG_PULSE_SECONDS
	var pop: float = 1.0 + (TAG_POP - 1.0) * sin(beat * PI)
	if pop != _popped or marker.pivot_offset != marker.size / 2.0:
		_popped = pop
		marker.pivot_offset = marker.size / 2.0
		marker.scale = Vector2.ONE * pop


## The hero's statuses, as the tally's book has them.
func _refresh_statuses() -> void:
	var tally: TallyWindow = _hud.tally if _hud != null else null
	if tally == null or _dead or tally.tally.credit.statuses.is_empty():
		status_icons.show_statuses(NO_STATUSES)
	else:
		status_icons.show_statuses(tally.tally.credit.statuses.statuses_of(hero_id))


## Status marks follow the name or drop beside health when crowded. The level sits
## left of the tag.
func _lay_out() -> void:
	var right: float = HEALTH_BAR.end.x
	if marker.visible:
		marker.position = Vector2(right - marker.size.x, TEXT_Y - 1.0)
		right = marker.position.x - MARKER_GAP
	var lift: float = step_lift(level_step)
	level_label.position = Vector2(right - FrameInk.of(level_label.text), TEXT_Y - lift)
	var marks_x: float = name_label.position.x + FrameInk.of(name_label.text, true) + 4.0
	var used: float = status_icons.kinds.size() * (StatusIcons.MARK + StatusIcons.GAP) * MARK_SCALE
	if marks_x + used > level_label.position.x:
		status_icons.position = Vector2(HEALTH_BAR.end.x - used, NUMBER_Y + 2)
	else:
		status_icons.position = Vector2(marks_x, TEXT_Y + 1)
	var after: float = FrameInk.of(health_label.text) + UiText.SPACING
	most_label.position = Vector2(health_label.position.x + after, NUMBER_Y)


func _draw() -> void:
	draws += 1
	var rect := Rect2(Vector2.ZERO, size)
	_paint(rect, shown.edge_colour())
	_paint(rect.grow(-1.0), shown.fill_colour())
	_paint(ICON_BOX, shown.box_colour(true))
	_paint(ICON_BOX.grow(-1.0), shown.box_colour())
	_portrait()
	if marker.visible:
		var at := Vector2(marker.position.x - 6, TEXT_Y + 5)
		var ink: Color = UiColours.colour(UiColours.GOLD)
		draw_rect(Rect2(at.x - 2, at.y, 5, 1), ink)
		draw_rect(Rect2(at.x, at.y - 2, 1, 5), ink)
	var bar: Color = shown.health_color()
	var filled: float = _bar_fraction()
	UiBar.draw_bar(self, HEALTH_BAR, filled, bar, bar, bar, glint_place())
	var behind: Rect2 = _trail_rect()
	if behind.has_area():
		_paint(behind, UiColours.colour(_trail_tint))
	var line: Color = UiColours.colour(XP_LINE_COLOUR)
	UiBar.draw_bar(self, XP_LINE, 0.0 if _dead else _xp.value, line, line, line)


## Paints [param rect] in [param colour], noted with the line's strokes while [UiBar] records,
## so a test reads every stroke of the frame.
## The class pennant belongs to the portrait. Move the picture only, leaving its
## clickable card and the numbers still, even when a hit interrupts a level.
func _portrait() -> void:
	var pose: Vector2 = ICON_BOX.position + (ICON_BOX.size - ICON_SIZE) / 2.0
	if _pressed:
		pose.y += 1
	elif _hover:
		pose.y -= 2
	if not _dead:
		if _flash > 0:
			pose += Vector2(-2, 1)
		elif _level_flash > 0:
			pose.y -= step_lift(_level_flash)
		var trim: Color = shown.box_colour(true)
		var light: Color = UiColours.colour(_tint)
		if _hover or _level_flash > 0:
			trim = light
		if _flash <= 0:
			var sky: Color = UiColours.over(_tint, 0.24 if _hover else 0.13, UiColours.MID)
			draw_rect(Rect2(7, 12, 26, 20), sky)
			draw_rect(Rect2(9, 10, 22, 2), sky)
			draw_rect(Rect2(11, 8, 18, 2), sky)
		for i: int in 5:
			draw_rect(Rect2(6 + i * 3, 34 + i * 2, 28 - i * 6, 2), trim)
		draw_rect(Rect2(12, 34, 16, 2), light)
		draw_rect(Rect2(18, 36, 4, 2), light)
		draw_rect(Rect2(9, 10, 2, 2), trim)
		draw_rect(Rect2(30, 15, 1, 1), light)
		draw_rect(Rect2(8, 26, 1, 1), light)
	if icon.position != pose:
		icon.position = pose


func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	if UiBar.recording:
		UiBar.painted.append(rect)
		UiBar.painted_colours.append(colour)


## The health lost as painted behind the fill: from the fill's end to the trail's
## ([method HeroFrameShown.trail]), whole pixels as the line's own; no area when nothing trails.
func _trail_rect() -> Rect2:
	var fill: float = _bar_fraction()
	var filled: float = roundf(HEALTH_BAR.size.x * fill)
	if fill > 0.0:
		filled = maxf(filled, 1.0)
	var behind: float = roundf(HEALTH_BAR.size.x * shown.trail())
	if behind <= filled:
		return Rect2()
	var at := Vector2(HEALTH_BAR.position.x + filled, HEALTH_BAR.position.y)
	return Rect2(at, Vector2(behind - filled, HEALTH_BAR.size.y))


## How much of the health line is filled: the hero's health, the revival's progress while the
## party recovers, nothing for a hero down.
func _bar_fraction() -> float:
	if recovering:
		return clampf(recovery, 0.0, 1.0)
	return 0.0 if _dead else _health.value


static func _health_fraction(hero: Hero) -> float:
	return clampf(float(hero.health) / float(maxi(hero.max_health(), 1)), 0.0, 1.0)


## Has the portrait cut again at the next [method advance] when its hero's class [param changed]
## what it wears.
func _on_looks_changed(changed: StringName) -> void:
	if _hero != null and changed == _hero.class_id:
		_icon_part = &""
