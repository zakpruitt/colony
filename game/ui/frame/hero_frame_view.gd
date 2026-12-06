class_name HeroFrameView
extends Control
## One hero's frame along the bottom of the screen, on the sharp layer: the class portrait, the
## class in bold, the level, the health bar with its number on it ([code]34 / 40[/code]), the XP
## line toward the next level, up to three status marks and the tag counting what the hero has for
## the player to do. The frame is its class's: the name, the health bar and the portrait's border
## are the class's colour whatever the hero's health, and no colour says a state. Low health
## blinks the bar and the level; a hit flashes the border and the face white; a dead hero's
## frame is grey with a skull for a portrait and [code]Down[/code] for a level,
## [code]Recovering[/code] during a revival while the bar fills again; a level-up pulses the
## level and restarts the XP line. Its border is the class's colour while the hero's window is
## open, and a click opens or closes that window. A level steps the level number up in gold
## ([method step_level]) and a talent point gained pulses the tag three times
## ([method pulse_tag]); [Milestones] starts both.
##
## The tag counts the hero's unspent talent and paragon points and the microskills learned since
## the hero's Skills tab was last open, as the hero window's tab tags do.
##
## A frame is a place in the line: when another hero goes down there, [method show_hero] makes it
## that hero's at once. Its portrait is the class the hero looks like ([method HeroClassDef.look]).

## Clicking the frame opens or closes this hero's window.
signal clicked(hero_id: int)

## The frame's size in UI pixels.
const SIZE: Vector2 = Vector2(214, 48)
## Seconds a bar takes to ease to a new value.
const EASE_SECONDS: float = 0.3
## Seconds a hit flashes the frame.
const FLASH_SECONDS: float = 0.12
## Seconds the level number pulses after a level-up.
const PULSE_SECONDS: float = 0.8
## Seconds a level's number stays stepped up, and the pixels it starts raised by (it
## comes down a pixel at a time).
const STEP_SECONDS: float = 0.6
const STEP_LIFT: int = 3
## How many times the tag pulses for a talent point gained, the seconds of each pulse,
## and how big the tag gets at its peak.
const TAG_PULSES: int = 3
const TAG_PULSE_SECONDS: float = 0.3
const TAG_POP: float = 1.4
## At or under this share of its health a living hero is low: the bar and the level blink.
const LOW_AT: float = 0.25
## The shares of health the hero window's own bar steps at.
const GREEN_ABOVE: float = 0.5
const RED_BELOW: float = LOW_AT
## How much of the portrait's border is the class's colour, over [code]edge[/code].
const BOX_EDGE_SHARE: float = 0.45
## How much of the portrait's box is white in a hit's flash, over [code]mid[/code].
const FLASH_SHARE: float = 0.45
## The portrait's box, the portrait in it (its 16x16 art at its own size, so that the hero
## window's portrait is twice the frame's), and the bars.
const ICON_BOX: Rect2 = Rect2(5, 14, 20, 20)
const ICON_SIZE: Vector2 = Vector2(16, 16)
const HEALTH_BAR: Rect2 = Rect2(31, 18, 177, UiText.LINE_HEIGHT + 2)
const XP_BAR: Rect2 = Rect2(31, 36, 177, 6)
## The XP line, drawn in the lower rows of [constant XP_BAR].
const XP_LINE: Rect2 = Rect2(31, 38, 177, UiBar.THIN_HEIGHT)
## Where the health number is drawn again in [code]fill[/code] under its label: a one-pixel
## outline, so it reads on a fill of any class's colour and on the bands sliding under it.
const AROUND: Array[Vector2] = [
	Vector2(-1, -1),
	Vector2(0, -1),
	Vector2(1, -1),
	Vector2(-1, 0),
	Vector2(1, 0),
	Vector2(-1, 1),
	Vector2(0, 1),
	Vector2(1, 1),
]
## The top of the name's row, and the pixels between the tag and the level left of it.
const TEXT_Y: float = 3.0
const MARKER_GAP: float = 3.0
## The status marks' scale: their pixel art drawn at a whole multiple.
const MARK_SCALE: float = 2.0
## What a click on the frame does, the end of its tooltip.
const CLICK_TIP: String = "Click for details"
## No statuses, shown while no fighter bears one.
const NO_STATUSES: Array[ShownStatus] = []
## The XP line's colour, and the colour the health number is outlined in.
const XP_COLOUR: StringName = UiColours.BONE
const NUMBER_OUTLINE: StringName = UiColours.FILL
## The level's colour on the bright beats of a level-up's pulse.
const GOLD_HOT: StringName = &"gold_hot"

## The corner marks every panel of the frame carries.
static var _corners: UiTheme.PanelBox

var hero_id: int
var icon: TextureRect
var name_label: Label
var level_label: Label
## The hero's health as a number, on the health bar.
var health_label: Label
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

var _hud: Hud
## The hero, as last refreshed.
var _hero: Hero
var _class_id: StringName
## The name of the frame's colour: its class's, or bone for a class with no figure and so none.
var _tint: StringName = UiColours.BONE
var _icon_part: StringName = &""
var _dead: bool = false
var _flash: float = 0.0
var _pulse: float = 0.0
var _health: EasedValue = EasedValue.new(EASE_SECONDS)
var _xp: EasedValue = EasedValue.new(EASE_SECONDS)
## How many microskills the hero had when their Skills page was last open (or when the frame was
## made), as the hero window counts them.
var _skills_seen: int = 0
## What the words were last set from, what the frame was last drawn from, and the tag's pop.
var _worded: ShownValues = ShownValues.new()
var _drawn: ShownValues = ShownValues.new()
var _popped: float = 1.0
## The hero's level when its microskills were last counted, and the count.
var _learned_at: int = -1
var _learned: int = 0


## A frame for [param hero], drawing its portraits from [param hud].
func _init(hero: Hero, hud: Hud) -> void:
	hero_id = hero.id
	_hero = hero
	_hud = hud
	_class_id = hero.def().look()
	_tint = _tint_of(_class_id)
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
	name_label = UiText.label(hero.def().display_name, _tint, true)
	name_label.name = "Name"
	name_label.position = Vector2(HEALTH_BAR.position.x, TEXT_Y)
	add_child(name_label)
	level_label = UiText.label("", UiColours.SOFT, true)
	level_label.name = "Level"
	add_child(level_label)
	health_label = UiText.label("", UiColours.BONE, true)
	health_label.name = "Health"
	add_child(health_label)
	status_icons = StatusIcons.new()
	status_icons.scale = Vector2.ONE * MARK_SCALE
	add_child(status_icons)
	marker = UiBadge.new()
	marker.name = "Marker"
	add_child(marker)
	_skills_seen = hero.microskills().size()
	_health.snap(_health_fraction(hero))
	_xp.snap(xp_progress(hero))
	refresh(hero, 0.0)


## Makes the frame [param hero]'s, the hero now going down at its place: its name, level, bars
## and tag as they are, with nothing flashing or pulsing.
func show_hero(hero: Hero) -> void:
	hero_id = hero.id
	_hero = hero
	_class_id = hero.def().look()
	_tint = _tint_of(_class_id)
	fighter = null
	WindowText.set_text(name_label, hero.def().display_name)
	_skills_seen = hero.microskills().size()
	_learned_at = -1
	_icon_part = &""
	_worded = ShownValues.new()
	_drawn = ShownValues.new()
	snap()


## The hero's progress from its level toward the next, from 0 to 1.
static func xp_progress(hero: Hero) -> float:
	var floor_xp: int = Hero.xp_for_level(hero.level)
	var next_xp: int = Hero.xp_for_level(hero.level + 1)
	return clampf(float(hero.xp - floor_xp) / float(maxi(next_xp - floor_xp, 1)), 0.0, 1.0)


## Brings the frame up to date with [param hero] and advances its animations by [param delta].
## During a fight the health and death are [member fighter]'s, else the hero's own.
func refresh(hero: Hero, delta: float) -> void:
	_hero = hero
	_flash = maxf(_flash - delta, 0.0)
	_pulse = maxf(_pulse - delta, 0.0)
	level_step = maxf(level_step - delta, 0.0)
	tag_pulse = maxf(tag_pulse - delta, 0.0)
	var health: float = _health_fraction(hero)
	var points: Vector2i = Vector2i(hero.health, hero.max_health())
	_dead = not hero.is_alive()
	if fighter != null:
		health = clampf(float(fighter.health) / float(maxi(fighter.max_health, 1)), 0.0, 1.0)
		points = Vector2i(fighter.health, fighter.max_health)
		_dead = not fighter.is_alive()
	_health.advance(health, delta)
	_xp.advance(xp_progress(hero), delta)
	var part: StringName = &"skull" if _dead else _class_id
	if part != _icon_part:
		_icon_part = part
		if _dead:
			icon.texture = _hud.icon(part) if _hud != null else null
		else:
			icon.texture = HeroPortrait.of(part)
	_refresh_marker(hero, delta)
	_refresh_statuses()
	var dim: bool = FramePiece.blink_dim()
	var low: bool = is_low()
	var level_colour: StringName = UiColours.SOFT
	if _pulse > 0.0 or level_step > 0.0 or HeroWindow.unspent(hero) > 0:
		level_colour = UiColours.GOLD
	if _pulse > 0.0 and level_step <= 0.0 and int(_pulse / 0.1) % 2 == 0:
		level_colour = GOLD_HOT
	if low:
		level_colour = UiColours.FAINT if dim else UiColours.BONE
	if recovering or _dead:
		level_colour = UiColours.BONE
	_worded.begin()
	_worded.see(hero.level)
	_worded.see(recovering)
	_worded.see(_dead)
	_worded.see(points)
	_worded.see(marker.visible)
	_worded.see(marker.size.x)
	_worded.see(maxf(1.0 if _pulse > 0.0 else 0.0, step_lift(level_step)))
	_worded.see(status_icons.kinds.size())
	if _worded.changed():
		_show_words(hero, points)
	# A colour is set only when it changes, and lays nothing out: a blink costs no words.
	WindowText.set_colour(level_label, level_colour)
	WindowText.set_colour(name_label, UiColours.FAINT if _dead else _tint)
	_drawn.begin()
	_drawn.see(_flash > 0.0)
	_drawn.see(marked)
	_drawn.see(_dead)
	_drawn.see(_health.value)
	_drawn.see(_xp.value)
	_drawn.see(points)
	_drawn.see(recovering)
	_drawn.see(_bar_fraction())
	_drawn.see(low and dim)
	# The bands slide a step at a time, and only on a bar that is seen and holds something.
	_drawn.see(UiBar.step() if _bar_fraction() > 0.0 and is_visible_in_tree() else -1)
	if _drawn.changed():
		queue_redraw()


## Words the level and the health, and lays them out.
func _show_words(hero: Hero, points: Vector2i) -> void:
	# Where the level was, "Down" for a fallen hero, "Recovering" during a revival.
	var level_text: String = "Lv %d" % hero.level
	if recovering:
		level_text = "Recovering"
	elif _dead:
		level_text = "Down"
	WindowText.set_text(level_label, level_text)
	var number: String = (
		"%s / %s"
		% [UiFormat.group_thousands(maxi(points.x, 0)), UiFormat.group_thousands(maxi(points.y, 1))]
	)
	WindowText.set_text(health_label, "" if _dead else number)
	_lay_out()


## The bars show the hero's health and XP at once, and a flash or pulse ends: after a stall, when
## what happened is long over.
func snap() -> void:
	_flash = 0.0
	_pulse = 0.0
	level_step = 0.0
	tag_pulse = 0.0
	var health: float = _health_fraction(_hero)
	if fighter != null:
		health = clampf(float(fighter.health) / float(maxi(fighter.max_health, 1)), 0.0, 1.0)
	_health.snap(health)
	_xp.snap(xp_progress(_hero))
	refresh(_hero, 0.0)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(hero_id)
		accept_event()


## The frame's tooltip, as [method HeroWindows.frame_tip] builds it: the hero's statuses with the
## seconds each has left, then what a click does.
func tip() -> String:
	var tally: TallyWindow = _hud.tally if _hud != null else null
	var line: String = tally.status_line(hero_id) if tally != null and not _dead else ""
	return HeroWindows.frame_tip(_hero, line)


## The frame's tooltip title: the hero's class and level.
func tip_title() -> String:
	return "%s, level %d" % [_hero.def().display_name, _hero.level]


## The hero was hit: flash the frame for an instant.
func hit() -> void:
	_flash = FLASH_SECONDS


## The hero levelled up: pulse the level number and restart the XP bar from empty.
func level_up() -> void:
	_pulse = PULSE_SECONDS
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


## The part of the icon sheet shown: the hero's class, or [code]skull[/code] while dead.
func icon_part() -> StringName:
	return _icon_part


## The health bar's fraction as drawn this frame.
func shown_health() -> float:
	return _health.value


## True while a living hero's health is at or under [constant LOW_AT]: the bar and the level
## blink.
func is_low() -> bool:
	return not _dead and _health.value <= LOW_AT


## The health bar's colour now: the class's at any health, dimmed in the dim half of a low
## hero's blink; [code]soft[/code] while the party recovers, [code]faint[/code] for a hero down.
func health_color() -> Color:
	if recovering:
		return UiColours.colour(UiColours.SOFT)
	if _dead:
		return UiColours.colour(UiColours.FAINT)
	if is_low():
		return FramePiece.blinking(_tint, UiColours.MID)
	return UiColours.colour(_tint)


## The XP bar's fraction as drawn this frame.
func shown_xp() -> float:
	return _xp.value


## Seconds of hit flash left; 0 when not flashing.
func flash() -> float:
	return _flash


## True while the hero is dead.
func is_dimmed() -> bool:
	return _dead


## Seconds of level pulse left; 0 when not pulsing.
func level_pulse() -> float:
	return _pulse


## Brings [member marker] up to date with [param hero] (marking the microskills its open Skills
## tab shows as seen, as the window does) and runs its pulse on by [param delta] seconds.
func _refresh_marker(hero: Hero, delta: float) -> void:
	if hero.level != _learned_at:  # the microskills change only with the level
		_learned_at = hero.level
		_learned = hero.microskills().size()
	var learned: int = _learned
	var windows: HeroWindows = _hud.hero_windows if _hud != null else null
	var shown: HeroWindow = windows.window_of(hero_id) if windows != null else null
	if shown != null and shown.is_open() and shown.page() == HeroWindow.Page.SKILLS:
		_skills_seen = learned
	marker.count = HeroWindow.unspent(hero) + maxi(learned - _skills_seen, 0)
	marker.visible = marker.count > 0
	if marker.visible:
		marker.advance(delta)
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


## The name and its status marks at the left of the top row, the tag at its right and the level
## left of the tag; the number in the middle of the health bar.
func _lay_out() -> void:
	var right: float = HEALTH_BAR.end.x
	if marker.visible:
		marker.position = Vector2(right - marker.size.x, TEXT_Y - 1.0)
		right = marker.position.x - MARKER_GAP
	var lift: float = maxf(1.0 if _pulse > 0.0 else 0.0, step_lift(level_step))
	level_label.position = Vector2(right - WindowText.ink(level_label), TEXT_Y - lift)
	var marks_x: float = name_label.position.x + WindowText.ink(name_label) + 4.0
	status_icons.position = Vector2(marks_x, TEXT_Y + 2.0)
	health_label.position = Vector2(
		floorf(HEALTH_BAR.get_center().x - WindowText.ink(health_label) / 2.0),
		HEALTH_BAR.position.y + 1.0
	)


## The colour of the frame's border now: white in a hit's flash, grey for a hero down, the
## class's while the hero's window is open, else a panel's.
func edge_colour() -> Color:
	if _flash > 0.0:
		return UiColours.colour(UiColours.WHITE)
	if _dead:
		return UiColours.colour(UiColours.FAINT)
	if marked:
		return UiColours.colour(_tint)
	return UiColours.colour(UiColours.EDGE)


## The frame's fill: a panel's, whatever happens to the hero.
func fill_colour() -> Color:
	return UiColours.colour(UiColours.FILL)


## The fill of the portrait's box now (a hit flashes it white), or with [param border] its
## border: the class's colour over a panel's border, plain for a hero down.
func box_colour(border: bool = false) -> Color:
	if border:
		if _dead:
			return UiColours.colour(UiColours.EDGE)
		return UiColours.over(_tint, BOX_EDGE_SHARE, UiColours.EDGE)
	if _flash > 0.0:
		return UiColours.over(UiColours.WHITE, FLASH_SHARE, UiColours.MID)
	return UiColours.colour(UiColours.MID)


func _draw() -> void:
	draws += 1
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, edge_colour())
	draw_rect(rect.grow(-1.0), fill_colour())
	if _corners == null:
		_corners = UiTheme.panel()
	for index: int in UiTheme.PanelBox.MARKS:
		draw_rect(_corners.mark(rect, index), _corners.lit if index < 2 else _corners.quiet)
	draw_rect(ICON_BOX, box_colour(true))
	draw_rect(ICON_BOX.grow(-1.0), box_colour())
	var bar: Color = health_color()
	UiBar.draw_bar(self, HEALTH_BAR, _bar_fraction(), bar, bar, bar)
	var line: Color = UiColours.colour(XP_COLOUR)
	UiBar.draw_bar(self, XP_LINE, 0.0 if _dead else _xp.value, line, line, line)
	if health_label.text.is_empty():
		return
	var font: Font = UiText.font(true)
	var at: Vector2 = health_label.position + Vector2(0.0, UiText.ASCENT)
	var outline: Color = UiColours.colour(NUMBER_OUTLINE)
	for offset: Vector2 in AROUND:
		draw_string(
			font,
			at + offset,
			health_label.text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			UiText.SIZE,
			outline
		)


## How much of the health bar is filled: the hero's health, the revival's progress while the
## party recovers, nothing for a hero down.
func _bar_fraction() -> float:
	if recovering:
		return clampf(recovery, 0.0, 1.0)
	return 0.0 if _dead else _health.value


static func _health_fraction(hero: Hero) -> float:
	return clampf(float(hero.health) / float(maxi(hero.max_health(), 1)), 0.0, 1.0)


## The UI colour a hero looking like [param look] has: only a class with a sheet has a colour
## of its own in the Deepglow list.
static func _tint_of(look: StringName) -> StringName:
	if ResourceLoader.exists("%s/%s.png" % [CharacterSprite.HEROES_DIR, look]):
		return look
	return UiColours.BONE
