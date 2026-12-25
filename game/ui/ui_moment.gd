class_name UiMoment
extends Control
## The moment a gain is marked: one, on the UI layer above the windows and
## under the note after a defeat and the tooltips ([member UiRoot.moment], made by
## [method UiRoot.setup]). Which gains are marked is the callers' to decide.
##
## [method burst] marks a gain on a control with light: for [constant BURST_SECONDS] a 1-pixel
## outline on its rectangle, [code]gold_hot[/code], then [code]gold[/code], then
## [code]gold_dim[/code] ([method spark_colour]), and [constant SPARKS] sparks that leave its top
## edge and rise [constant SPARK_RISE], easing out, in the outline's colour. The control swells to
## [constant POP] at [constant POP_PEAK_SECONDS] and is back at its size by
## [constant POP_SETTLED_SECONDS]. The swell is drawn by the control's canvas transform
## ([method swell]): its [member Control.scale] and its place in the layout never change, so
## nothing is laid out or drawn again but this moment (the engine puts the transform back when the
## control moves, as a container sorting does, so it is set again then). The moment is drawn only
## on a frame where the outline's colour, a spark's whole-pixel place or the swell changes. A
## [code]sparks_only[/code] burst (a level on a hero's frame, which flashes its own border) has
## the sparks alone: no outline and no swell. A burst given a [code]within[/code] control (a list
## that clips what it holds) keeps only the sparks whose whole rise stays inside that control and
## clear of every word at rest in it, as they stood when the burst began; the others are left out,
## and with none left the outline and the swell mark the gain alone. The choice stands for the
## whole burst: a list scrolled during it may carry a kept spark past its edge.
##
## [method announce] queues a banner at the top middle of the room, under the boss bar's place: a
## plate of the frame ([constant UiTheme.FRAME]) with a [code]gold[/code] line down its left edge,
## the picture at three times its size in a box, a headline in bold and a line under it. It arrives
## as a window opens ([UiWindow]): drawn [constant UiWindow.RISE] above its place and clear, it
## comes down to its place whole over [constant UiWindow.OPEN_SECONDS]; it stays
## [constant BANNER_SECONDS] and fades over [constant UiWindow.CLOSE_SECONDS]
## before the next arrives. It moves by its canvas transform alone ([member banner_raised_by]), so
## its layout never changes; with [member UiWindow.eases] off it shows and goes at once. It is
## never wider than the room between the
## middle and the nearest of [member keep_clear] (the goals and the stage list in a game): its line
## wraps to at most two lines, the last shortened with "..." when it would run longer, and nothing
## is cut.
## [method announce_picture] takes the picture itself in place of an id: it is shown at
## the largest whole multiple of its own size that fits [constant BANNER_PICTURE], at its own size
## when it is larger (a guardian's sprite), and the banner grows to hold it.
## Banners wait their turn, at most [constant MAX_WAITING]; a newer one replaces the oldest
## waiting. One announced shows from the next [method advance], so of many announced at once only
## the newest that can wait are ever shown. A banner fading is no longer the one shown
## ([method shown_headline] is empty).
##
## Only for what just happened: with [member world] set, neither starts while the world is
## catching up, nor for an [param event] that is not recent ([method World.is_recent]); and when a
## catch-up starts, what waits and what is running are dropped. The burst plays the small gain's
## sound and the banner the grand one, through [member sound]; a [code]quiet[/code] one plays
## none (for an event that has a sound of its own).

## How long a burst lasts, and its outline with it; when the swell is at its biggest, and when it
## is over.
const BURST_SECONDS: float = 0.4
const FLASH_SECONDS: float = BURST_SECONDS
const POP_PEAK_SECONDS: float = 0.08
const POP_SETTLED_SECONDS: float = 0.2
## How big the control swells, as a multiple of its size.
const POP: float = 1.08
## The sparks of a burst, how far they rise in UI pixels, and their size.
const SPARKS: int = 6
const SPARK_RISE: float = 10.0
const SPARK_SIZE: float = 2.0
## Seconds a banner stays, from the start of its arrival.
const BANNER_SECONDS: float = 2.5
## The width of the gold line down a banner's left edge, inside its border.
const BANNER_MARK: float = 2.0
## The most banners waiting their turn.
const MAX_WAITING: int = 3
## A banner's picture: the 16x16 picture at three times its size.
const BANNER_PICTURE: Vector2 = Vector2(48, 48)
## Space inside the banner's edge, between its picture and its words, and the widest its line runs
## before it wraps.
const BANNER_PAD: float = 8.0
const BANNER_GAP: float = 10.0
const BANNER_LINE_WIDTH: float = 460.0
## The most lines the banner's line wraps to.
const BANNER_LINES: int = 2
## What ends a line shortened to fit.
const SHORTENED: String = "..."
## The banner's top, in UI pixels: just under the top band of the frame of the screen, where the
## place panel, the boss bar and the purse stand.
const BANNER_TOP: float = HudFrame.FRAME_TOP + PlacePanel.HEIGHT + HudFrame.FRAME_GAP
## The sounds of a small gain and a grand one.
const SMALL_SOUND: StringName = &"gain_small"
const GRAND_SOUND: StringName = &"gain_grand"

## The world whose events the moments mark: null (a specimen, a test) starts everything.
var world: World
## Plays the sounds; null for silence.
var sound: SoundPlayer
## Controls on the UI layer the banner never overlaps (sideways: it narrows to stay between them).
var keep_clear: Array[Control] = []
## The banner, its picture, its headline and its line.
var banner: Panel
var banner_picture: TextureRect
var banner_picture_frame: Panel
var banner_headline: Label
var banner_line: Label
## How many pixels above its place the transform last set draws the banner. Tests read it.
var banner_raised_by: float = 0.0
## How many times a swell has been handed to a control's canvas item. Tests read it.
var swells_set: int = 0

var _bursts: Array[Burst] = []
var _waiting: Array[Banner] = []
var _shown: Banner
var _shown_time: float = 0.0
## Seconds the banner shown has been fading; below 0 while it is not.
var _leaving: float = -1.0
var _bursts_seen: int = 0
## The banner's whole size, and the widest it was let be when laid out.
var _banner_full: Vector2 = Vector2.ZERO
var _banner_room: float = -1.0


func _init() -> void:
	name = "Moment"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner = Panel.new()
	banner.name = "Banner"
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE  # a click lands on what is under it
	banner.visible = false
	banner.theme_type_variation = UiTheme.FRAME
	banner.draw.connect(_draw_banner_mark)
	add_child(banner)
	banner_picture_frame = Panel.new()  # the picture's own box
	banner_picture_frame.name = "PictureFrame"
	banner_picture_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_picture_frame.add_theme_stylebox_override(
		&"panel", UiTheme.box(UiColours.MID, UiColours.EDGE)
	)
	banner_picture_frame.position = Vector2.ONE * (BANNER_PAD - 2.0)
	banner_picture_frame.size = BANNER_PICTURE + Vector2(4, 4)
	banner.add_child(banner_picture_frame)
	banner_picture = TextureRect.new()
	banner_picture.name = "Picture"
	banner_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner_picture.stretch_mode = TextureRect.STRETCH_SCALE
	banner_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	banner_picture.position = Vector2.ONE * BANNER_PAD
	banner_picture.size = BANNER_PICTURE
	banner.add_child(banner_picture)
	banner_headline = WindowText.label("Headline", "", UiColours.BONE, true)
	banner.add_child(banner_headline)
	banner_line = WindowText.label("Line", "", UiColours.SOFT)
	banner.add_child(banner_line)


## Gives the moment the whole room, [param room] UI pixels.
func fit_room(room: Vector2i) -> void:
	position = Vector2.ZERO
	size = Vector2(room)
	_place_banner()


## Marks a gain on [param control]: an outline, sparks and a swell (see the class description);
## [param sparks_only], the sparks alone. Nothing starts for an [param event] that is not recent,
## or while the world is catching up. A second burst on a control that is bursting starts it
## again. A [param quiet] burst plays no sound. With [param within], only the sparks that rise
## inside it and clear of its words are drawn.
func burst(
	control: Control,
	event: SimEvent = null,
	quiet: bool = false,
	sparks_only: bool = false,
	within: Control = null
) -> void:
	if control == null or not _may_start(event):
		return
	var running: Burst = _burst_of(control)
	if running == null:
		running = Burst.new()
		running.control = control
		running.container = control.get_parent() as Container
		if running.container != null and not _bursts_in(running.container):
			running.container.sort_children.connect(_on_sorted.bind(running.container))
		_bursts.append(running)
	running.time = 0.0
	running.sparks_only = sparks_only
	running.kept = _sparks_kept(control, within)
	_see(running)
	if running.swell != running.drawn or not sparks_only:
		_draw_swollen(running)
	_bursts_seen += 1
	if sound != null and not quiet:
		sound.play(SMALL_SOUND)
	queue_redraw()


## Queues a banner: [param picture_id]'s picture, [param headline] in bold and [param line] under
## it. Nothing is queued for an [param event] that is not recent, or while the world is catching
## up. It shows from the next [method advance] once the banners before it have gone.
func announce(
	picture_id: StringName, headline: String, line: String, event: SimEvent = null
) -> void:
	announce_picture(UiIcon.picture(picture_id), headline, line, event)


## Queues a banner as [method announce] does, its picture [param picture] itself (a guardian's
## sprite, an area's resource), shown at a whole multiple of its size ([method
## picture_size]). A [param quiet] banner plays no sound when it shows.
func announce_picture(
	picture: Texture2D, headline: String, line: String, event: SimEvent = null, quiet: bool = false
) -> void:
	if not _may_start(event):
		return
	var made := Banner.new()
	made.picture = picture
	made.quiet = quiet
	made.headline = headline
	made.line = line
	_waiting.append(made)
	while _waiting.size() > MAX_WAITING:
		_waiting.remove_at(0)


## How many banners wait their turn (the one showing not counted).
func waiting() -> int:
	return _waiting.size()


## The headline of the banner showing, or "" when none is or it is fading.
func shown_headline() -> String:
	return _shown.headline if _shown != null and _leaving < 0.0 else ""


## True when a banner headed [param headline] is showing (not fading) or waits its turn.
func holds(headline: String) -> bool:
	if shown_headline() == headline:
		return true
	for queued: Banner in _waiting:
		if queued.headline == headline:
			return true
	return false


## Runs the bursts and the banners on by [param delta] seconds. Its maker calls it every frame
## ([method UiRoot.advance]); tests call it.
func advance(delta: float) -> void:
	if world != null and world.catching_up():
		_drop_all()
		return
	var changed: bool = false
	for i: int in range(_bursts.size() - 1, -1, -1):
		var running: Burst = _bursts[i]
		running.time += delta
		if not is_instance_valid(running.control) or running.time >= BURST_SECONDS:
			_end(running)
			changed = true
			continue
		changed = _see(running) or changed
		if running.swell != running.drawn or running.swell != 1.0:
			_draw_swollen(running)
	if changed:
		queue_redraw()
	if _shown != null:
		_shown_time += delta
		if _leaving >= 0.0:
			_leaving += delta
			if _leaving >= UiWindow.CLOSE_SECONDS:
				_hide_banner()
		elif _shown_time >= BANNER_SECONDS:
			_leave()
	if _shown == null and not _waiting.is_empty():
		var next: Banner = _waiting.pop_front()
		_show_banner(next)
	if _shown != null:
		_place_banner()
		_show_ease()


## True while [param control] is bursting.
func is_bursting(control: Control) -> bool:
	return _burst_of(control) != null


## True while [param control]'s outline shows: a burst running on it that is not sparks only.
func is_flashing(control: Control) -> bool:
	var running: Burst = _burst_of(control)
	return running != null and not running.sparks_only and running.time < FLASH_SECONDS


## How large [param control] is drawn now, as a multiple of its size: the scale last handed to
## its canvas item, 1 with no burst swelling it.
func swell(control: Control) -> float:
	var running: Burst = _burst_of(control)
	return running.drawn if running != null else 1.0


## How many sparks are in the air now.
func spark_count() -> int:
	var count: int = 0
	for running: Burst in _bursts:
		for i: int in SPARKS:
			count += 1 if running.kept & (1 << i) else 0
	return count


## How far the highest spark has risen from its control's top edge now, in UI pixels; 0 with none.
func spark_reach() -> float:
	var reach: float = 0.0
	for running: Burst in _bursts:
		reach = maxf(reach, _rise(running.time))
	return reach


## Sends the banner showing away before its time: it fades, or goes at once with
## [member UiWindow.eases] off. Nothing the player does calls it (a banner takes no click and
## leaves on its time); a caller that has to move on to the next does.
func banner_clicked() -> void:
	if _shown != null and _leaving < 0.0:
		_leave()


## How many bursts have started since the moment was made.
func bursts_seen() -> int:
	return _bursts_seen


func _draw() -> void:
	var room: Vector2 = size - Vector2.ONE * SPARK_SIZE
	for running: Burst in _bursts:
		if not is_instance_valid(running.control):
			continue
		var colour: Color = UiColours.colour(running.colour)
		var middle: Vector2 = _middle(running.control)
		var half: Vector2 = _half(running.control)
		if not running.sparks_only:
			var swollen: Vector2 = half * running.swell
			var from: Vector2 = (middle - swollen).round()
			var to: Vector2 = (middle + swollen).round()
			var wide: Vector2 = to - from
			_paint(self, Rect2(from.x, from.y, wide.x, 1.0), colour)
			_paint(self, Rect2(from.x, to.y - 1.0, wide.x, 1.0), colour)
			_paint(self, Rect2(from.x, from.y + 1.0, 1.0, wide.y - 2.0), colour)
			_paint(self, Rect2(to.x - 1.0, from.y + 1.0, 1.0, wide.y - 2.0), colour)
		var y: float = roundf(middle.y - half.y) - running.rise - SPARK_SIZE / 2.0
		for i: int in SPARKS:
			if not running.kept & (1 << i):
				continue
			var at: Vector2 = Vector2(_spark_x(middle, half, i), y).clamp(Vector2.ZERO, room)
			_paint(self, Rect2(at, Vector2.ONE * SPARK_SIZE), colour)


## Where spark [param i] of a control whose middle is [param middle] and half size [param half]
## stands across, its left edge in this moment's pixels.
static func _spark_x(middle: Vector2, half: Vector2, i: int) -> float:
	var left: float = middle.x - half.x
	return roundf(left + half.x * 2.0 * (i + 0.5) / SPARKS) - SPARK_SIZE / 2.0


## A bit for each spark of a burst on [param control] that is drawn: every one with no
## [param within]; else those whose whole rise, from the control's top edge to [constant
## SPARK_RISE] above it, stays inside [param within] and crosses no word at rest in it (a label
## showing text, the control's own aside: they swell with it), as all stand now.
func _sparks_kept(control: Control, within: Control) -> int:
	var all: int = (1 << SPARKS) - 1
	if within == null or not is_instance_valid(within):
		return all
	var to_here: Transform2D = get_global_transform().affine_inverse()
	var clip: Rect2 = to_here * within.get_global_rect()
	var words: Array[Rect2] = []
	for found: Node in within.find_children("*", "Label", true, false):
		var label: Label = found as Label
		if control.is_ancestor_of(label) or not label.is_visible_in_tree():
			continue
		if not label.text.strip_edges().is_empty():
			words.append(to_here * label.get_global_rect())
	var middle: Vector2 = _middle(control)
	var half: Vector2 = _half(control)
	var low: float = roundf(middle.y - half.y) - SPARK_SIZE / 2.0
	var kept: int = 0
	for i: int in SPARKS:
		var flight := Rect2(
			_spark_x(middle, half, i), low - SPARK_RISE, SPARK_SIZE, SPARK_RISE + SPARK_SIZE
		)
		var clear: bool = clip.encloses(flight)
		for word: Rect2 in words:
			clear = clear and not flight.intersects(word)
		if clear:
			kept |= 1 << i
	return kept


## The colour of a burst's outline and sparks [param time] seconds in: [code]gold_hot[/code] for
## its first third, [code]gold[/code] for its second, [code]gold_dim[/code] for its last.
static func spark_colour(time: float) -> StringName:
	if time >= BURST_SECONDS * 2.0 / 3.0:
		return &"gold_dim"
	if time >= BURST_SECONDS / 3.0:
		return UiColours.GOLD
	return &"gold_hot"


## Paints [param rect] in [param colour] on [param canvas], noted with the bars' strokes while
## [UiBar] records.
static func _paint(canvas: CanvasItem, rect: Rect2, colour: Color) -> void:
	canvas.draw_rect(rect, colour)
	if UiBar.recording:
		UiBar.painted.append(rect)
		UiBar.painted_colours.append(colour)


## True when a moment may start for [param event] now: it is recent and the world is not catching
## up. Callers ask it before starting a moment of their own, such as a path closing.
func may_start(event: SimEvent) -> bool:
	return _may_start(event)


## True when a moment may start for [param event] (null: for no event in particular) now.
func _may_start(event: SimEvent) -> bool:
	return world == null or event == null or world.may_animate(event)


## The swell at [param time] into a burst: up to [constant POP] at [constant POP_PEAK_SECONDS],
## then easing back to 1 by [constant POP_SETTLED_SECONDS].
static func _pop(time: float) -> float:
	if time <= POP_PEAK_SECONDS:
		return 1.0 + (POP - 1.0) * sin(time / POP_PEAK_SECONDS * PI / 2.0)
	if time >= POP_SETTLED_SECONDS:
		return 1.0
	var settle: float = (time - POP_PEAK_SECONDS) / (POP_SETTLED_SECONDS - POP_PEAK_SECONDS)
	return 1.0 + (POP - 1.0) * (1.0 - settle) * (1.0 - settle)


## How far the sparks have risen [param time] into a burst: to [constant SPARK_RISE], easing out.
static func _rise(time: float) -> float:
	var share: float = clampf(time / BURST_SECONDS, 0.0, 1.0)
	return SPARK_RISE * (1.0 - (1.0 - share) * (1.0 - share))


## Notes what [param running] shows now: its colour, its sparks' whole-pixel rise and its swell.
## True when any of them changed, so the moment is drawn again.
func _see(running: Burst) -> bool:
	var colour: StringName = spark_colour(running.time)
	var rise: float = roundf(_rise(running.time))
	var swelling: float = 1.0 if running.sparks_only else _pop(running.time)
	var changed: bool = (
		colour != running.colour or rise != running.rise or swelling != running.swell
	)
	running.colour = colour
	running.rise = rise
	running.swell = swelling
	return changed


## [param control]'s middle, in this moment's pixels (the pop turns about it, so it never moves).
func _middle(control: Control) -> Vector2:
	var to_here: Transform2D = get_global_transform().affine_inverse()
	return to_here * (control.get_global_transform() * (control.size / 2.0))


## Half [param control]'s unpopped size, in this moment's pixels.
func _half(control: Control) -> Vector2:
	var parent: CanvasItem = control.get_parent() as CanvasItem
	var outer: Vector2 = (
		parent.get_global_transform().get_scale() if parent != null else Vector2.ONE
	)
	var mine: Vector2 = get_global_transform().get_scale()
	return control.size / 2.0 * outer / mine


func _burst_of(control: Control) -> Burst:
	for running: Burst in _bursts:
		if running.control == control:
			return running
	return null


## Ends [param running]: its control drawn at its own size.
func _end(running: Burst) -> void:
	running.swell = 1.0
	if running.drawn != 1.0:
		_draw_swollen(running)
	_bursts.erase(running)
	if is_instance_valid(running.container) and not _bursts_in(running.container):
		running.container.sort_children.disconnect(_on_sorted.bind(running.container))


## True while a control of [param container] is bursting. One connection hears a container for
## all of them: the engine takes a method bound twice for the same connection.
func _bursts_in(container: Container) -> bool:
	for running: Burst in _bursts:
		if running.container == container:
			return true
	return false


## Draws [param running]'s control at its swell about its middle, by its canvas transform alone
## (its scale, place and size in the layout unchanged).
func _draw_swollen(running: Burst) -> void:
	var control: Control = running.control
	if not is_instance_valid(control) or not control.is_inside_tree():
		return
	var middle: Vector2 = control.size / 2.0
	var about: Transform2D = Transform2D(0.0, Vector2.ONE * running.swell, 0.0, middle)
	var drawn: Transform2D = control.get_transform() * about.translated_local(-middle)
	RenderingServer.canvas_item_set_transform(control.get_canvas_item(), drawn)
	running.drawn = running.swell
	swells_set += 1


## Sets the swells in [param container] again after it sorted its children, which puts their
## transforms back.
func _on_sorted(container: Container) -> void:
	for running: Burst in _bursts:
		if running.container == container and running.swell != 1.0:
			_draw_swollen(running)


## Drops every banner waiting and showing and ends every burst: the world is catching up.
func _drop_all() -> void:
	_waiting.clear()
	if _shown != null:
		_hide_banner()
	for running: Burst in _bursts.duplicate():
		_end(running)
	queue_redraw()


func _show_banner(shown: Banner) -> void:
	_shown = shown
	_shown_time = 0.0
	_leaving = -1.0
	banner_picture.texture = shown.picture
	_lay_out_banner()
	banner.visible = true
	_place_banner()
	_show_ease()
	if sound != null and not shown.quiet:
		sound.play(GRAND_SOUND)


## Lays the banner showing out to the room it has now ([method room_for_banner]): the headline and
## the line wrapped to fit, the line to at most [constant BANNER_LINES] lines.
func _lay_out_banner() -> void:
	_banner_room = room_for_banner()
	var picture: Vector2 = picture_size(_shown.picture)
	banner_picture.size = picture
	banner_picture_frame.size = picture + Vector2(4, 4)
	var words_x: float = BANNER_PAD + picture.x + BANNER_GAP
	var width: float = minf(BANNER_LINE_WIDTH, _banner_room - words_x - BANNER_PAD)
	WindowText.set_text(banner_headline, _shortened(_shown.headline, width, true))
	var lines: Array[String] = WindowText.wrap(_shown.line, width)
	if lines.size() > BANNER_LINES:
		var rest: String = " ".join(PackedStringArray(lines.slice(BANNER_LINES - 1)))
		lines.resize(BANNER_LINES - 1)
		lines.append(_shortened(rest, width, false, true))
	WindowText.set_text(banner_line, "\n".join(PackedStringArray(lines)))
	var words: Vector2 = Vector2(
		maxf(banner_headline.size.x, banner_line.size.x),
		banner_headline.size.y + banner_line.size.y
	)
	var inner_height: float = maxf(picture.y, words.y)
	var words_y: float = BANNER_PAD + floorf((inner_height - words.y) / 2.0)
	banner_headline.position = Vector2(words_x, words_y)
	banner_line.position = Vector2(words_x, words_y + banner_headline.size.y)
	_banner_full = Vector2(words_x + words.x + BANNER_PAD, inner_height + 2.0 * BANNER_PAD).ceil()


## The size [param picture] is shown at on a banner: the largest whole multiple of its own size
## that fits [constant BANNER_PICTURE] (a 16x16 picture at three times), its own size when that is
## larger; [constant BANNER_PICTURE] for none.
static func picture_size(picture: Texture2D) -> Vector2:
	if picture == null or picture.get_width() <= 0 or picture.get_height() <= 0:
		return BANNER_PICTURE
	var own: Vector2 = picture.get_size()
	var times: float = floorf(minf(BANNER_PICTURE.x / own.x, BANNER_PICTURE.y / own.y))
	return own * maxf(times, 1.0)


## The widest the banner may be, centred in the room, in UI pixels: as far as the nearest of
## [member keep_clear] on each side (a frame gap short of it) or the room's edge, twice the nearer.
func room_for_banner() -> float:
	var middle: float = size.x / 2.0
	var half: float = middle - HudFrame.FRAME_EDGE
	var to_here: Transform2D = get_global_transform().affine_inverse()
	for control: Control in keep_clear:
		if not is_instance_valid(control) or not control.is_visible_in_tree():
			continue
		var box: Rect2 = to_here * control.get_global_rect()
		if box.end.x <= middle:
			half = minf(half, middle - box.end.x - HudFrame.FRAME_GAP)
		elif box.position.x >= middle:
			half = minf(half, box.position.x - middle - HudFrame.FRAME_GAP)
	return floorf(half) * 2.0 - 2.0


## [param text] as it fits in [param width] UI pixels: whole, or cut at a word and ended with
## [constant SHORTENED] ([param always_marked]: ended so even when it fits, for a line cut short).
func _shortened(text: String, width: float, bold: bool, always_marked: bool = false) -> String:
	if not always_marked and UiText.width(text, bold) <= width:
		return text
	var words: PackedStringArray = text.split(" ", false)
	while words.size() > 1:
		var tried: String = " ".join(words) + SHORTENED
		if UiText.width(tried, bold) <= width:
			return tried
		words.resize(words.size() - 1)
	var short: String = words[0] if not words.is_empty() else ""
	while short.length() > 1 and UiText.width(short + SHORTENED, bold) > width:
		short = short.left(short.length() - 1)
	return short + SHORTENED


func _hide_banner() -> void:
	_shown = null
	_leaving = -1.0
	banner.visible = false
	banner.modulate.a = 1.0
	_draw_raised(0.0)


## Starts the banner shown fading; with [member UiWindow.eases] off it goes at once.
func _leave() -> void:
	if not UiWindow.eases:
		_hide_banner()
		return
	_leaving = 0.0


## Puts the banner at the top middle, at its whole size.
func _place_banner() -> void:
	if _shown == null:
		return
	if room_for_banner() != _banner_room:
		_lay_out_banner()
	var place: Vector2 = Vector2(floorf((size.x - _banner_full.x) / 2.0), BANNER_TOP)
	if banner.position != place:
		banner.position = place
	if banner.size != _banner_full:
		banner.size = _banner_full


## Shows the banner as far into its arrival, or its fading, as it is: how clear it is and how far
## above its place, eased out as a window opens and closes ([UiWindow]).
func _show_ease() -> void:
	var alpha: float = 1.0
	var above: float = 0.0
	if UiWindow.eases:
		var share: float = clampf(_shown_time / UiWindow.OPEN_SECONDS, 0.0, 1.0)
		var eased: float = 1.0 - (1.0 - share) * (1.0 - share)
		alpha = eased
		above = UiWindow.RISE * (1.0 - eased)
		if _leaving >= 0.0:
			var gone: float = clampf(_leaving / UiWindow.CLOSE_SECONDS, 0.0, 1.0)
			alpha = minf(alpha, (1.0 - gone) * (1.0 - gone))
	if banner.modulate.a != alpha:
		banner.modulate.a = alpha
	var raised: float = roundf(above)
	if raised != banner_raised_by or raised > 0.0:
		_draw_raised(raised)


## Draws the banner [param raised] pixels over its place, its place unmoved (the engine puts the
## transform back whenever the banner moves; the ease sets it again), and notes it in
## [member banner_raised_by].
func _draw_raised(raised: float) -> void:
	if banner.is_inside_tree():
		var drawn: Transform2D = banner.get_transform().translated(Vector2(0.0, -raised))
		RenderingServer.canvas_item_set_transform(banner.get_canvas_item(), drawn)
		banner_raised_by = raised


## The gold line down the banner's left edge, inside its border.
func _draw_banner_mark() -> void:
	var line := Rect2(1.0, 1.0, BANNER_MARK, banner.size.y - 2.0)
	_paint(banner, line, UiColours.colour(UiColours.GOLD))


## A burst running on a control, and what it last showed: its colour, its sparks' rise in whole
## pixels and the control's swell.
class Burst:
	extends RefCounted
	var control: Control
	var time: float = 0.0
	var sparks_only: bool = false
	## A bit for each spark drawn ([method _sparks_kept]).
	var kept: int = (1 << SPARKS) - 1
	var colour: StringName = &""
	var rise: float = -1.0
	var swell: float = 1.0
	## The swell last handed to the control's canvas item.
	var drawn: float = 1.0
	## The container the control is in, whose sorting puts the swell back; null for none.
	var container: Container


## A banner waiting or showing.
class Banner:
	extends RefCounted
	var picture: Texture2D
	var quiet: bool = false
	var headline: String
	var line: String
