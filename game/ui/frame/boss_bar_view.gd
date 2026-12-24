class_name BossBarView
extends FramePiece
## The guardian's health for the whole of a guardian fight, on the sharp layer at the top centre,
## a plain plate: the guardian's name in bold in its area's light at the left of the top row, its
## health as a number at the right ([code]1,234[/code] in bone, [code] / 2,000[/code] in faint),
## and under the row a thin bar of the light on [code]mid[/code]. Under that a line shows the
## time the fight has left, and a notch across the bar where the guardian's health has to be by
## now for it to fall in time ([FightPace]): [code]faint[/code] while the party is ahead,
## [code]gold[/code] while it is behind, the shortfall then in the light's dim. While the guardian
## winds a move up, the move's name in white stands where its own did and a thin strip under the
## time line fills until the blow, then flashes; it empties if the move is lost ([MoveCount]).
##
## It reads the fight from [member Expedition.battle]: it shows while the battle has a guardian
## in it and stops showing as soon as there is none (won, wiped, or anything else). The bar eases
## toward the guardian's health ([constant EASE_SECONDS]); the health lost stays behind it in the
## light's dim and closes over [constant TRAIL_SECONDS]; a recent hit flashes it white, and a heal
## of [constant HeroFrameView.GLINT_RISE] or more glints once along it, as a hero's line does.
## The plate fades in as the fight begins, dropping [constant DROP] pixels to its place, and fades
## out as it ends, once the bar has come to the guardian's last health (empty, on a kill; as last
## seen in the fight, on a loss) and the time line has flashed if it ran out; the
## drop is drawn, never in [member Control.position]. After a stall it shows the present at once.
## It moves only in [method advance], so a test can step it exactly, and is drawn again only when
## a pixel of what it paints changes; the [Hud] places it.

## The widest the panel grows, in UI pixels, and as a share of the room's width (so that, beside
## the place panel and the countdown, it can still sit near the centre at 960x540).
const MAX_WIDTH: float = 360.0
const ROOM_SHARE: float = 0.28
## The plate's height, whatever the [Hud] asks; the space inside its edge; the top of the row of
## words; the bar's height and top.
const HEIGHT: float = 34.0
const PAD: float = 6.0
const ROW_Y: float = 3.0
const BAR_HEIGHT: float = 6.0
const BAR_Y: float = TIME_Y - TIME_GAP - BAR_HEIGHT
## The time line's height and top, and the gap between the bar and it.
const TIME_HEIGHT: float = 2.0
const TIME_GAP: float = 2.0
const TIME_Y: float = HEIGHT - PAD - TIME_HEIGHT
## The strip's height and top, under the time line.
const COUNT_HEIGHT: float = 2.0
const COUNT_Y: float = TIME_Y + TIME_HEIGHT + 2.0
## How far the notch reaches past the bar, above and below.
const NOTCH_OUT: float = 1.0
## Seconds the bar takes to ease to a new health, and the health lost behind it to close.
const EASE_SECONDS: float = 0.3
const TRAIL_SECONDS: float = 0.35
## Seconds the bar flashes white after a hit, and the time line once the time has run out.
const FLASH_SECONDS: float = 0.08
## Seconds the plate takes to fade in as a fight begins, and out as it ends; the pixels above its
## place it is drawn at as it begins to fade in.
const SHOW_SECONDS: float = 0.12
const HIDE_SECONDS: float = 0.2
const DROP: float = 4.0
## Its tooltip, under the guardian's name.
const TIP: String = "A guardian holds the way on: beat it to go further."

## How far the pen moves after a comma in the plain weight, read once; below 0 until then.
static var _comma_advance: int = -1

var name_label: Label
## The name of the move being wound up, in the guardian's name's place while it is.
var move_label: Label
## The guardian's health now, in bone, and the rest of the number after it, in faint.
var health_label: Label
var most_label: Label
## How many times the bar has been drawn. Tests read it.
var draws: int = 0
## How many drawing calls its draws have made, a bar's tube as one. Tests read it beside the
## strokes [UiBar] records: nothing else is painted.
var draw_calls: int = 0
## How many pixels above its place the transform last set draws the plate. Tests read it.
var raised_by: float = 0.0

var _simulation: Simulation
var _pace: FightPace = FightPace.new()
var _count: MoveCount = MoveCount.new()
var _world: World
## The guardian in the fight shown, or -1 from the fight's end.
var _guardian_id: int = -1
## The guardian last shown, null once the plate has gone: its health is read as the bar comes to
## rest after the fight.
var _last: Combatant
var _shown := EasedValue.new(EASE_SECONDS)
var _trail := EasedValue.new(TRAIL_SECONDS)
## The health the bar heads for, as last read: a rise of a tenth from it glints.
var _goal: float = 0.0
var _flash: float = 0.0
## Seconds left of the time line's flash.
var _time_flash: float = 0.0
## Seconds since a glint began along the bar; below 0 while none crosses.
var _glint_age: float = -1.0
## Seconds into the plate's arrival, and into its leaving (below 0 until it leaves).
var _arrival: float = SHOW_SECONDS
var _leaving: float = -1.0
var _above: float = 0.0
## The light of the area the guardian holds, that area and the light's name.
var _light: DeepglowTone
var _light_of: StringName = &""
var _light_name: StringName = UiColours.BONE
## What the words were last set from, and the pixels the bar was last drawn from.
var _worded: ShownValues = ShownValues.new()
var _drawn: ShownValues = ShownValues.new()


func _init() -> void:
	name = "BossBar"
	theme_type_variation = UiTheme.FRAME
	mouse_filter = Control.MOUSE_FILTER_STOP  # a click here goes no further (to the world)
	visible = false
	size = Vector2(MAX_WIDTH, HEIGHT)
	name_label = UiText.label("", UiColours.BONE, true)
	name_label.name = "Name"
	name_label.position = Vector2(PAD, ROW_Y)
	add_child(name_label)
	move_label = UiText.label("", UiColours.WHITE, true)
	move_label.name = "Move"
	move_label.position = name_label.position
	move_label.visible = false
	add_child(move_label)
	health_label = UiText.label("", UiColours.BONE)
	health_label.name = "Health"
	add_child(health_label)
	most_label = UiText.label("", UiColours.FAINT)
	most_label.name = "Most"
	add_child(most_label)


## Call once, before the first advance.
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	_world = world
	if world != null:
		world.listeners.hear(_on_sim_event, [SimEvent.Kind.HIT])


## Follows the fight and moves the bar and the plate's coming and going on by [param delta]
## seconds.
func advance(delta: float) -> void:
	var guardian: Combatant = _fighting()
	_time_flash = maxf(_time_flash - delta, 0.0)
	if guardian != null:
		_pace.follow(_simulation.expedition.battle, guardian)
	if guardian != null and guardian.id != _guardian_id:
		_arrive(guardian)
	elif _guardian_id >= 0 and guardian == null:
		_guardian_id = -1
		_pace.stop()
		_time_flash = FLASH_SECONDS if _pace.timed_out() else 0.0
	elif _guardian_id >= 0:
		_arrival = minf(_arrival + delta, SHOW_SECONDS)
	if _last == null:
		return
	_follow(_pace.health_share(), delta)
	_count.follow(_simulation.expedition.battle, guardian, delta)
	_name_move()
	_flash = maxf(_flash - delta, 0.0)
	_show_words()
	if _guardian_id < 0:
		_leave_by(delta)
		if _last == null:
			return
	_show_ease()
	var inner: float = bar_rect().size.x
	_drawn.begin()
	_drawn.see(_pixels(_shown.value, inner))
	_drawn.see(_pixels(_trail.value, inner))
	_drawn.see(_flash > 0.0)
	_drawn.see(roundi(glint_place() * inner) if _glint_age >= 0.0 else -1)
	_drawn.see(_pixels(_pace.left_share(), inner))
	_drawn.see(_time_colour())
	_drawn.see(_pace.has_pace())
	_drawn.see(size)
	_drawn.see(_light_name)
	_drawn.see(_pixels(_count.share(), inner) if _count.is_showing() else -1)
	_drawn.see(_count.is_flashing())
	if _drawn.changed():
		queue_redraw()


## The bar and its trail show the guardian's health at once, a flash or glint ends and the plate
## is at its place, or gone if its fight is over (after a stall).
func catch_up() -> void:
	if _last == null:
		return
	if _guardian_id < 0:
		_gone()
		return
	_goal = _pace.health_share()
	_shown.snap(_goal)
	_trail.snap(_goal)
	_flash = 0.0
	_glint_age = -1.0
	if not _count.is_running():
		_count.forget()
	_name_move()
	_arrival = SHOW_SECONDS
	_show_ease()
	queue_redraw()


## Puts the panel at [param at], [param width] wide and [constant HEIGHT] tall (the
## [param _height] asked for is the place plate's, which the bar stands beside).
func place(at: Vector2, width: float, _height: float) -> void:
	position = at
	size = Vector2(width, HEIGHT)
	_lay_out()
	_draw_raised()


## The bar's tooltip, under the guardian's name: what a guardian is, then how the fight stands.
func add_tips(tips: UiTip) -> void:
	tips.attach(self, _tip, shown_name)


## Where the bar is drawn, in the panel: the plate's inner width, under the row of words.
func bar_rect() -> Rect2:
	return Rect2(PAD, BAR_Y, size.x - PAD * 2.0, BAR_HEIGHT)


## The light of the area [param area_id]: the colour of its guardian's bar.
static func light(area_id: StringName) -> Color:
	return UiColours.of_area(area_id).colour


## Where the time line is drawn, in the panel: under the bar and as wide.
func time_rect() -> Rect2:
	return Rect2(PAD, TIME_Y, size.x - PAD * 2.0, TIME_HEIGHT)


## Where the strip that counts a move in is drawn, in the panel: under the time line and as wide.
func count_rect() -> Rect2:
	return Rect2(PAD, COUNT_Y, size.x - PAD * 2.0, COUNT_HEIGHT)


## The share of the fight's time left, 1 at its start and 0 at the limit; 0 with no fight.
func time_left_share() -> float:
	return _pace.left_share() if _pace.is_fighting() else 0.0


## The share of its health the guardian would have now on an even pace; 1 with no fight.
func pace_share() -> float:
	return _pace.left_share() if _pace.is_fighting() else 1.0


## The bar's fill now: white in a hit's flash, else the light of the area the party is in.
func bar_colour() -> Color:
	if _flash > 0.0:
		return UiColours.colour(UiColours.WHITE)
	return _area_light().colour


## True from a guardian fight's first tick until its end, whatever the plate's ease is doing.
func is_showing() -> bool:
	return _guardian_id >= 0


## The eased health fraction on screen, 0 to 1.
func shown_fraction() -> float:
	return _shown.value


## The guardian's name as shown.
func shown_name() -> String:
	return name_label.text


## True while the bar flashes from a hit.
func is_flashing() -> bool:
	return _flash > 0.0


## Where a glint is along the bar's fill, from 0 to 1; below 0 while none crosses.
func glint_place() -> float:
	if _glint_age < 0.0:
		return -1.0
	return minf(_glint_age / UiBar.GLINT_SECONDS, 1.0)


## How far above its place the plate is drawn now, in UI pixels: 0 at rest.
func drawn_above() -> float:
	return _above


## How much of the plate shows: 0 hidden, 1 at rest.
func shown_alpha() -> float:
	return modulate.a if visible else 0.0


## A new guardian's fight: the bar full of its health at once, its name, and the plate starting
## to come in unless the world is catching up.
func _arrive(guardian: Combatant) -> void:
	_guardian_id = guardian.id
	_last = guardian
	_goal = _pace.health_share()
	_shown.snap(_goal)
	_trail.snap(_goal)
	_flash = 0.0
	_time_flash = 0.0
	_glint_age = -1.0
	_arrival = 0.0
	if _leaving >= 0.0:
		# Still fading out: it comes in again from the alpha showing.
		_arrival = (1.0 - sqrt(1.0 - clampf(modulate.a, 0.0, 1.0))) * SHOW_SECONDS
	_leaving = -1.0
	var def: MonsterDef = Content.monster(guardian.def_id)
	WindowText.set_text(name_label, def.display_name.to_upper() if def != null else "")
	_area_light()
	visible = true


## Moves the bar toward [param fraction] by [param delta] seconds: the trail closes after it on a
## fall, a rise of [constant HeroFrameView.GLINT_RISE] or more starts a glint.
func _follow(fraction: float, delta: float) -> void:
	if fraction - _goal >= HeroFrameView.GLINT_RISE - 0.0001:
		_glint_age = 0.0
	elif _glint_age >= 0.0:
		_glint_age += delta
		if _glint_age > UiBar.GLINT_SECONDS + 0.0001:
			_glint_age = -1.0
	_goal = fraction
	_shown.advance(fraction, delta)
	_trail.advance(fraction, delta)
	if _trail.value < _shown.value:
		_trail.snap(_shown.value)


## Once the bar has come to the guardian's last health and the time line's flash is over, fades
## the plate out over [constant HIDE_SECONDS], then hides it.
func _leave_by(delta: float) -> void:
	if _leaving < 0.0:
		if is_equal_approx(_shown.value, _goal) and _time_flash <= 0.0:
			_leaving = 0.0
		return
	_leaving += delta
	if _leaving >= HIDE_SECONDS:
		_gone()


## The plate hidden, its fight over.
func _gone() -> void:
	_last = null
	_pace.forget()
	_count.forget()
	_name_move()
	_time_flash = 0.0
	_leaving = -1.0
	_above = 0.0
	_draw_raised()
	modulate.a = 1.0
	visible = false


## Shows the plate as far into its arrival, or its leaving, as it is: how clear it is and how far
## above its place.
func _show_ease() -> void:
	var share: float = _arrival / SHOW_SECONDS
	var eased: float = 1.0 - (1.0 - share) * (1.0 - share)
	var alpha: float = eased
	if _leaving >= 0.0:
		alpha = minf(alpha, 1.0 - _leaving / HIDE_SECONDS)
	var above: float = DROP * (1.0 - eased)
	if modulate.a != alpha:
		modulate.a = alpha
	if above != _above or above > 0.0:
		_above = above
		_draw_raised()


## Draws the plate [member _above] pixels over its place, in whole UI pixels, its place unmoved
## (the engine puts the transform back whenever the plate moves; the ease sets it again).
func _draw_raised() -> void:
	if is_inside_tree():
		raised_by = roundf(_above)
		var drawn: Transform2D = get_transform().translated(Vector2(0.0, -raised_by))
		RenderingServer.canvas_item_set_transform(get_canvas_item(), drawn)


## The move being wound up is named in the guardian's name's place, and only then.
func _name_move() -> void:
	var counting: bool = _count.is_showing()
	if counting:
		WindowText.set_text(move_label, _count.move_name())
	if move_label.visible != counting:
		move_label.visible = counting
		name_label.visible = not counting


## Words the guardian's health when it changes, and lays the row out.
func _show_words() -> void:
	_worded.begin()
	_worded.see(_pace.health())
	_worded.see(_last.max_health)
	_worded.see(size.x)
	if not _worded.changed():
		return
	health_label.text = UiFormat.group_thousands(_pace.health())
	most_label.text = " / %s" % UiFormat.group_thousands(_last.max_health)
	_lay_out()


## The name at the left of the row and the number at its right, ending at the inner edge.
func _lay_out() -> void:
	var right: float = size.x - PAD - FrameInk.of(most_label.text)
	most_label.position = Vector2(right, ROW_Y)
	var now: float = _number_ink(_pace.health())
	health_label.position = Vector2(right - now - UiText.SPACING, ROW_Y)


## How wide [param value] inks as [method UiFormat.group_thousands] words it, in the plain
## weight: from the font's one width a digit and a comma's, never by measuring the new number.
static func _number_ink(value: int) -> float:
	if _comma_advance < 0:
		_comma_advance = UiText.advance(",")
	var digits: int = 1
	var rest: int = value
	while rest >= 10:
		digits += 1
		rest = floori(rest / 10.0)
	var commas: int = floori((digits - 1) / 3.0)
	return float(digits * UiText.DIGIT_ADVANCE + commas * _comma_advance - UiText.SPACING)


## The guardian in the fight, or null when there is no guardian fight.
func _fighting() -> Combatant:
	return CombatEffects.battle_guardian(_simulation)


## How many whole pixels of a bar [param inner] wide [param fraction] fills, as the bar paints it.
static func _pixels(fraction: float, inner: float) -> int:
	var filled: float = roundf(inner * clampf(fraction, 0.0, 1.0))
	if fraction > 0.0:
		filled = maxf(filled, 1.0)
	return int(filled)


## The light of the area the party is in, read again only when the area changes; the name takes
## its colour.
func _area_light() -> DeepglowTone:
	var here: StringName = _simulation.expedition.place if _simulation != null else &""
	if _light == null or here != _light_of:
		_light_of = here
		_light = UiColours.of_area(here)
		_light_name = StringName("%s_light" % here) if here != &"" else UiColours.BONE
		WindowText.set_colour(name_label, _light_name)
	return _light


func _tip() -> String:
	var stands: String = _pace.words()
	return TIP if stands.is_empty() else "%s\n%s" % [TIP, stands]


## The time line's colour now: white in its flash, faint while there is time, then gold, blinking
## at the very end for as long as the fight goes on.
func _time_colour() -> Color:
	if _time_flash > 0.0:
		return UiColours.colour(UiColours.WHITE)
	if not _pace.is_short():
		return UiColours.colour(UiColours.FAINT)
	if _pace.is_nearly_out() and _pace.is_fighting():
		return FramePiece.blinking(UiColours.GOLD, UiColours.MID)
	return UiColours.colour(UiColours.GOLD)


func _draw() -> void:
	draws += 1
	var bar: Rect2 = bar_rect()
	var fill: Color = bar_colour()
	UiBar.draw_bar(self, bar, _shown.value, fill, fill, fill, glint_place())
	draw_calls += 1
	# Lost health, closing after the fill: the light's dim, from the fill's end to the trail's.
	var from: int = _pixels(_shown.value, bar.size.x)
	var to: int = _pixels(_trail.value, bar.size.x)
	if to > from:
		var lost := Rect2(bar.position.x + from, bar.position.y, to - from, bar.size.y)
		_paint(lost, _area_light().dim)
	if _pace.has_pace():
		_draw_pace(bar, from)
	var time: Rect2 = time_rect()
	var ink: Color = _time_colour()
	UiBar.draw_bar(self, time, 1.0 if _time_flash > 0.0 else _pace.left_share(), ink, ink, ink)
	draw_calls += 1
	if _count.is_showing():
		_draw_count()


## The strip that counts a move in: the light's hot over its track, white as the move lands.
func _draw_count() -> void:
	var strip: Rect2 = count_rect()
	_paint(strip, UiColours.colour(UiColours.MID))
	var filled: int = _pixels(_count.share(), strip.size.x)
	if filled > 0:
		var ink: Color = _area_light().hot
		if _count.is_flashing():
			ink = UiColours.colour(UiColours.WHITE)
		_paint(Rect2(strip.position, Vector2(filled, strip.size.y)), ink)


## The notch across [param bar] at an even pace and, while the fill, [param filled] pixels long,
## reaches past it, the shortfall between the two, short of the fill's leading edge. A hit's flash
## stays whole, and a glint shows over the shortfall as over the fill.
func _draw_pace(bar: Rect2, filled: int) -> void:
	var pace: int = _pixels(_pace.left_share(), bar.size.x)
	var notch: int = mini(pace, int(bar.size.x) - 1)
	var behind: bool = filled > pace
	var end: int = filled if filled >= int(bar.size.x) else filled - 1
	if behind and _flash <= 0.0 and end > notch + 1:
		var x: float = bar.position.x + notch + 1
		var short := Rect2(x, bar.position.y, end - notch - 1, bar.size.y)
		_paint(short, _area_light().dim)
		if _glint_age >= 0.0:
			var wide: float = minf(UiBar.GLINT_WIDE, filled)
			var at: float = bar.position.x + roundf(glint_place() * (filled - wide))
			var band := Rect2(at, bar.position.y, wide, bar.size.y).intersection(short)
			if band.has_area():
				var white: Color = UiColours.colour(UiColours.WHITE)
				_paint(band, _area_light().dim.lerp(white, UiBar.GLINT_SHARE))
	var line := Rect2(bar.position.x + notch, bar.position.y, 1.0, bar.size.y)
	_paint(
		line.grow_individual(0.0, NOTCH_OUT, 0.0, NOTCH_OUT),
		UiColours.colour(UiColours.GOLD if behind else UiColours.FAINT)
	)


## Paints [param rect], recorded for tests as the bars' own strokes are.
func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	draw_calls += 1
	if UiBar.recording:
		UiBar.painted.append(rect)
		UiBar.painted_colours.append(colour)


func _on_sim_event(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HIT or event.target_id != _guardian_id or _guardian_id < 0:
		return
	if _world != null and not _world.may_animate(event):
		return
	_flash = FLASH_SECONDS
