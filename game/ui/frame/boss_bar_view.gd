class_name BossBarView
extends FramePiece
## The guardian's health for the whole of a guardian fight, on the sharp
## layer at the top centre: its name in bold capitals over a wide bar with its health as a number
## on it ([code]1,234 / 2,000[/code]).
##
## It reads the fight from [member Expedition.battle]: it shows while the battle has a guardian
## in it and hides as soon as there is none (won, wiped, or anything else). The bar is a tube in
## the light of the guardian's area; it eases toward the guardian's health, a trail of lost
## health drains after it in the light's dim, and it flashes white for a moment on each recent
## hit. It moves only in [method advance], so a test can step it exactly, and is drawn again only
## when what it shows changes or its bands slide; the [Hud] places it, and it centres its own
## texts as they change.

## The widest the panel grows, in UI pixels, and as a share of the room's width (so that, beside
## the place panel and the countdown, it can still sit near the centre at 960x540).
const MAX_WIDTH: float = 360.0
const ROOM_SHARE: float = 0.28
## UI pixels inside the panel's edge; the name's top; the bar's top and height (a line of text
## and its edge).
const PAD: float = 6.0
const NAME_Y: float = 3.0
const BAR_Y: float = 18.0
const BAR_HEIGHT: float = UiText.LINE_HEIGHT + 4.0
## Seconds the bar takes to ease to a new health, and the trail of lost health behind it.
const EASE_SECONDS: float = 0.25
const TRAIL_SECONDS: float = 0.7
## Seconds the bar flashes white after a hit.
const FLASH_SECONDS: float = 0.08
## Its tooltip, under the guardian's name.
const TIP: String = "A guardian holds the way on: beat it to go further."

var name_label: Label
## The guardian's health as a number, on the bar.
var health_label: Label
## How many times the bar has been drawn. Tests read it.
var draws: int = 0

var _simulation: Simulation
var _world: World
var _guardian_id: int = -1
var _shown := EasedValue.new(EASE_SECONDS)
var _trail := EasedValue.new(TRAIL_SECONDS)
var _flash: float = 0.0
## The light of the area the guardian holds, and that area.
var _light: DeepglowTone
var _light_of: StringName = &""
## What the bar was last drawn from.
var _drawn: ShownValues = ShownValues.new()


func _init() -> void:
	name = "BossBar"
	theme_type_variation = UiTheme.FRAME
	mouse_filter = Control.MOUSE_FILTER_STOP  # a click here goes no further (to the world)
	visible = false
	size = Vector2(MAX_WIDTH, 40)
	name_label = UiText.label("", UiColours.BONE, true)
	name_label.name = "Name"
	add_child(name_label)
	health_label = UiText.label("", UiColours.BONE, true)
	health_label.name = "Health"
	add_child(health_label)


## Call once, before the first advance.
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	_world = world
	if world != null and not world.sim_event.is_connected(_on_sim_event):
		world.sim_event.connect(_on_sim_event)


## Follows the fight and moves the bar on by [param delta] seconds.
func advance(delta: float) -> void:
	var guardian: Combatant = _guardian()
	if guardian == null:
		_guardian_id = -1
		visible = false
		return
	var fraction: float = clampf(float(guardian.health) / maxf(guardian.max_health, 1.0), 0.0, 1.0)
	if guardian.id != _guardian_id:
		_guardian_id = guardian.id
		_shown.snap(fraction)
		_trail.snap(fraction)
		_flash = 0.0
		var def: MonsterDef = Content.monster(guardian.def_id)
		name_label.text = def.display_name.to_upper() if def != null else ""
		name_label.reset_size()
		_centre_texts()
	_shown.advance(fraction, delta)
	_trail.advance(fraction, delta)
	_flash = maxf(_flash - delta, 0.0)
	var number: String = (
		"%s / %s"
		% [
			UiFormat.group_thousands(maxi(guardian.health, 0)),
			UiFormat.group_thousands(guardian.max_health)
		]
	)
	if health_label.text != number:
		health_label.text = number
		health_label.reset_size()
		_centre_texts()
	visible = true
	_drawn.begin()
	_drawn.see(_shown.value)
	_drawn.see(_trail.value)
	_drawn.see(_flash > 0.0)
	_drawn.see(number)
	_drawn.see(size)
	_drawn.see(_simulation.expedition.place)
	# The bands slide a step at a time, and only on a bar that is seen and holds something.
	_drawn.see(UiBar.step() if _shown.value > 0.0 and is_visible_in_tree() else -1)
	if _drawn.changed():
		queue_redraw()


## The bar and its trail show the guardian's health at once, and a flash ends (after a stall).
func catch_up() -> void:
	var guardian: Combatant = _guardian()
	if guardian == null:
		return
	var fraction: float = clampf(float(guardian.health) / maxf(guardian.max_health, 1.0), 0.0, 1.0)
	_shown.snap(fraction)
	_trail.snap(fraction)
	_flash = 0.0
	queue_redraw()


## Puts the panel at [param at], [param width] wide and [param height] tall, its name and number
## centred.
func place(at: Vector2, width: float, height: float) -> void:
	position = at
	size = Vector2(width, height)
	_centre_texts()


## The bar's tooltip, under the guardian's name.
func add_tips(tips: UiTip) -> void:
	tips.attach(self, TIP, shown_name)


## Where the bar is drawn, in the panel.
func bar_rect() -> Rect2:
	return Rect2(PAD, BAR_Y, size.x - PAD * 2.0, BAR_HEIGHT)


## The light of the area [param area_id]: the colour of its guardian's bar.
static func light(area_id: StringName) -> Color:
	return UiColours.of_area(area_id).colour


## The bar's fill now: white in a hit's flash, else the light of the area the party is in.
func bar_colour() -> Color:
	if _flash > 0.0:
		return UiColours.colour(UiColours.WHITE)
	return _area_light().colour


## True while the bar is on screen.
func is_showing() -> bool:
	return visible


## The eased health fraction on screen, 0 to 1.
func shown_fraction() -> float:
	return _shown.value


## The guardian's name as shown.
func shown_name() -> String:
	return name_label.text


## True while the bar flashes from a hit.
func is_flashing() -> bool:
	return _flash > 0.0


## Centres the name across the panel and the number on the bar.
func _centre_texts() -> void:
	name_label.position = Vector2(floorf((size.x - WindowText.ink(name_label)) / 2.0), NAME_Y)
	var bar: Rect2 = bar_rect()
	health_label.position = Vector2(
		floorf(bar.get_center().x - WindowText.ink(health_label) / 2.0), bar.position.y + 2.0
	)


## The guardian in the fight, or null when there is no guardian fight.
func _guardian() -> Combatant:
	return CombatEffects.battle_guardian(_simulation)


## The light of the area the party is in, read again only when the area changes.
func _area_light() -> DeepglowTone:
	var here: StringName = _simulation.expedition.place if _simulation != null else &""
	if _light == null or here != _light_of:
		_light_of = here
		_light = UiColours.of_area(here)
	return _light


func _draw() -> void:
	draws += 1
	var bar: Rect2 = bar_rect()
	var fill: Color = bar_colour()
	UiBar.draw_bar(self, bar, _shown.value, fill, fill, fill)
	# Lost health, draining after the bar: the light's dim, from the fill's end to the trail's.
	var inner: Rect2 = bar.grow(-1.0)
	var from: float = roundf(inner.size.x * clampf(_shown.value, 0.0, 1.0))
	if _shown.value > 0.0:
		from = maxf(from, 1.0)
	var to: float = roundf(inner.size.x * clampf(_trail.value, 0.0, 1.0))
	if to > from:
		var lost := Rect2(inner.position.x + from, inner.position.y, to - from, inner.size.y)
		draw_rect(lost, _area_light().dim)
	if health_label.text.is_empty():
		return
	var font: Font = UiText.font(true)
	var at: Vector2 = health_label.position + Vector2(0.0, UiText.ASCENT)
	var outline: Color = UiColours.colour(HeroFrameView.NUMBER_OUTLINE)
	for offset: Vector2 in HeroFrameView.AROUND:
		draw_string(
			font,
			at + offset,
			health_label.text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			UiText.SIZE,
			outline
		)


func _on_sim_event(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HIT or event.target_id != _guardian_id or _guardian_id < 0:
		return
	if _world != null and not _world.may_animate(event):
		return
	_flash = FLASH_SECONDS
