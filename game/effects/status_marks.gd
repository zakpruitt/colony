class_name StatusMarks
extends Node2D
## The statuses on screen: on whoever has one, for as long as it lasts, gone the frame
## it ends. What is on whom comes from a [StatusBook] kept from the events in order, never
## from the live state ahead of them; nothing is drawn on a fighter that has fallen or gone.
##
## - stunned: three stars circling the head, bone with a white centre, and the sprite held
##   still ([member CharacterSprite.held]);
## - stopped: held as still, its mark, a clock, over the head in place of the stars;
## - marked, mighty, weakened, hasted, slowed, keen, blinded: their marks in a row over the head (a
##   target, a bright or a broken sword, an arrow up or down, an open or a shut eye);
## - shielded: a thin dome over the body in the wearer's own light ([WardArc]), drawn where the
##   rig draws the body ([method SpriteSeat.rig_shift]: it lunges, is knocked back and hops
##   with its wearer), whole with a
##   glint running along it, then dashed, then dotted as the shield is used, by what the
##   flagged MISSED events say it absorbed; a shield used up breaks into motes, one that times out
##   simply goes;
## - burning, bleeding: the sprite washed ember or the Rogue's red
##   ([constant AbilityEffects.STATUS_COLORS], Deepglow names), with small motes of those
##   colours; a Deepglow figure's dark pixels keep their brightness under the wash;
## - mending: motes rising in the light of whoever put it on (a hero's class's), with white;
## - nimble, untouchable: the sprite half faded.
##
## A child of the [World] just before [member World.effects_layer], at its height: over the
## darkness, under the numbers. [AbilityEffects]
## advances it; [method advance] works out what shows, [method _draw] draws it.

## The sheet of status marks, one 7x7 part per status, named as [enum AbilityEffect.Status].
const SHEET_PATH: String = "res://assets/sprites/ui/status_icons.png"
## A mark's size, in pixels, and the gap between the head and the row of marks over it.
const MARK: int = 7
const MARK_GAP: float = 2.0
## The statuses shown as marks over the head, in the row's order.
const ROW: Array[AbilityEffect.Status] = [
	AbilityEffect.Status.STOPPED,
	AbilityEffect.Status.MARKED,
	AbilityEffect.Status.MIGHTY,
	AbilityEffect.Status.WEAKENED,
	AbilityEffect.Status.HASTED,
	AbilityEffect.Status.SLOWED,
	AbilityEffect.Status.KEEN,
	AbilityEffect.Status.BLINDED,
]
## How many stars circle a stunned head, and how many times a second they go round.
const STARS: int = 3
const STAR_TURNS: float = 0.8
## A star's bone pixels as runs within its [constant MARK] box (x, y, width), and its centre.
const STAR_RUNS: Array[Vector3i] = [
	Vector3i(3, 1, 1),
	Vector3i(2, 2, 3),
	Vector3i(1, 3, 5),
	Vector3i(2, 4, 3),
	Vector3i(2, 5, 1),
	Vector3i(4, 5, 1),
]
const STAR_CENTRE: Vector2 = Vector2(3, 3)
## How far a burning or bleeding sprite is washed toward its colour.
const TINT_SHARE: float = 0.4
## The share of its opacity a nimble or untouchable sprite is drawn at, and those statuses, which
## show in that alone: nothing is drawn for them here.
const FADE: float = 0.5
const FADED: Array[AbilityEffect.Status] = [
	AbilityEffect.Status.NIMBLE, AbilityEffect.Status.UNTOUCHABLE
]
## Motes: how many each status shows, the seconds one takes to cross the body, and their colours
## (Deepglow names, one a mote). Mending's are its source's light and white instead
## ([method _mend_colours]).
const MOTES: int = 3
const MOTE_SECONDS: float = 0.9
const MOTE_COLORS: Dictionary[int, Array] = {
	AbilityEffect.Status.BURNING: [&"ember", &"ember_hot", &"white"],
	AbilityEffect.Status.BLEEDING: [&"rogue", &"rogue_dim", &"rogue"],
	AbilityEffect.Status.MENDING: [&"bone", &"white", &"bone"],
}
## What the last draw notes of a ward, by [enum WardArc.Step].
const WARD_WORDS: Array[String] = ["ward:whole", "ward:worn", "ward:thin"]
## Seconds the glint of a whole ward takes to run along it once.
const GLINT_SECONDS: float = 2.0
## Where a ward is drawn from: the corner this far left of and over its body's.
const WARD_CORNER: Vector2 = Vector2(WardArc.SIDE, WardArc.OVER)
## A broken ward's motes: how many, their kind and the budget they are made under, the seconds
## they live, how fast they fly out (pixels a second) and how much of it each second keeps
## (e^-drag).
const BREAK_MOTES: int = 6
const BREAK_KIND: StringName = &"ward_break"
const BREAK_BUDGET: StringName = &"ability"
const BREAK_LIFE: float = 0.3
const BREAK_SPEED: float = 40.0
const BREAK_DRAG: float = 4.0


## What one fighter's ward needs to be drawn, fetched once while it is shielded.
class Ward:
	extends RefCounted
	var arc: WardArc
	var size: Vector2i
	## The wearer's light (a hero's class, a monster's area: [HitColours]).
	var light: Color


var book: StatusBook
## Whose colours a ward takes: [CombatEffects]' own, handed on by [AbilityEffects]; made over the
## world's simulation only when none is handed in (marks used alone).
var hit_colours: HitColours
## With it on, each draw notes every pixel it paints, by place: for tests.
var recording: bool = false
var recorded: Dictionary[Vector2i, Color] = {}
## How many times a ward's colours have been fetched (the tests count it).
var colour_asks: int = 0

var _world: World
var _sheet: PixelSheet
var _time: float = 0.0
## The statuses drawn on each fighter this frame, in [enum AbilityEffect.Status] order.
var _shown: Dictionary[int, Array] = {}
## The fighters whose sprite was given a status's look last frame.
var _looked: Dictionary[int, bool] = {}
## Whether there was anything to draw last frame: once it has gone, one more draw clears it.
var _marked: bool = false
## What the last draw drew on each fighter, as words ("star", "mark:hasted",
## "ward:whole", "mote:burning"): the tests read what is truly drawn.
var _drawn: Dictionary[int, Array] = {}
## Per shielded fighter drawn: its ward's shape and colours.
var _wards: Dictionary[int, Ward] = {}
## The event heard last: a shield's end straight after a blow its shield took, on that fighter
## and in that tick, is the battle using it up ([method Battle.land_blow] records them so).
var _last_heard: SimEvent
var _white: Color = Deepglow.colour(&"white")
var _bone: Color = Deepglow.colour(&"bone")
## Who put the mending on each mending fighter drawn this frame, and each such source's motes'
## colours, made once a fight.
var _menders: Dictionary[int, int] = {}
var _mends: Dictionary[int, PackedColorArray] = {}
## [constant MOTE_COLORS] and [constant AbilityEffects.STATUS_COLORS], looked up once.
var _mote_colours: Dictionary[int, PackedColorArray] = _colours_of(MOTE_COLORS)
var _washes: Dictionary[int, Color] = _wash_colours()
## Per fighter drawn: its sprite's instance id and its body relative to its feet, so a frame does
## not search the sprite's parts again (a sprite's sheet and hover do not change).
var _sprite_ids: Dictionary[int, int] = {}
var _bodies: Dictionary[int, Rect2] = {}


## Call once, before the first advance.
func setup(world: World, statuses: StatusBook) -> void:
	_world = world
	book = statuses
	_sheet = PixelSheet.load_sheet(SHEET_PATH)
	if hit_colours == null:
		hit_colours = HitColours.new(world.simulation)
	# After the book's own listener, so a blow it heard has already worn the shield.
	_world.listeners.hear(_on_sim_event)
	_world.looks.changed.connect(_on_looks_changed)


## The mark of status [param kind], from the sheet of status marks (the HUD uses it too).
static func icon(kind: int) -> Texture2D:
	var sheet: PixelSheet = PixelSheet.load_sheet(SHEET_PATH)
	if sheet == null:
		return null
	return sheet.part(StringName(str(AbilityEffect.Status.keys()[kind]).to_lower()))


## Works out what shows this frame and gives each fighter's sprite its look. [param delta] runs
## the stars and motes on. It redraws while there is a status to draw, and once after.
func advance(delta: float) -> void:
	if _world == null or book == null:
		return
	_time += delta
	_shown.clear()
	_menders.clear()
	var looked: Dictionary[int, bool] = {}
	var marked: bool = false
	for id: int in book.fighters():
		var sprite: CharacterSprite = _world.character(id)
		if not _drawable(sprite):
			continue
		var kinds: Array[int] = []
		for status: ShownStatus in book.statuses_of(id):
			kinds.append(status.kind)
			marked = marked or not status.kind in FADED
			if status.kind == AbilityEffect.Status.MENDING:
				_menders[id] = status.source_id
		_shown[id] = kinds
		_look(sprite, kinds)
		looked[id] = true
	for id: int in _looked:
		var sprite: CharacterSprite = _world.character(id)
		if not looked.has(id) and sprite != null:
			sprite.look.set_status(Color.WHITE, 0.0, 1.0)
			sprite.held = false
	_looked = looked
	if marked or _marked:
		queue_redraw()
	_marked = marked


## The statuses drawn on fighter [param id] this frame; empty for one that has fallen or gone.
func shown(id: int) -> Array[int]:
	var kinds: Array[int] = []
	var showing: Array = _shown.get(id, [])
	kinds.assign(showing)
	return kinds


## What the last draw drew on fighter [param id] (see [member _drawn]).
func drawn(id: int) -> Array[String]:
	var words: Array[String] = []
	var said: Array = _drawn.get(id, [])
	words.assign(said)
	return words


## The share of fighter [param id]'s shield still to absorb, from 0 to 1, as the events tell it.
func shield_left(id: int) -> float:
	return book.shield_left(id)


## How fighter [param id]'s ward is drawn now ([enum WardArc.Step]).
func _shield_step(id: int) -> int:
	var left: float = shield_left(id)
	return 0 if left > 2.0 / 3.0 else (1 if left > 1.0 / 3.0 else 2)


func _drawable(sprite: CharacterSprite) -> bool:
	if sprite == null or not sprite.visible or sprite.is_dead() or sprite.loans.is_away():
		return false
	return sprite.modulate.a > 0.01


## Gives [param sprite] the look of [param kinds]: held while stunned or stopped, washed while
## burning or bleeding, half faded while nimble or untouchable.
func _look(sprite: CharacterSprite, kinds: Array[int]) -> void:
	var tint := Color.WHITE
	var share: float = 0.0
	for kind: int in _washes:
		if kind in kinds:
			tint = _washes[kind]
			share = TINT_SHARE
			break
	var faded: bool = (
		AbilityEffect.Status.NIMBLE in kinds or AbilityEffect.Status.UNTOUCHABLE in kinds
	)
	sprite.look.set_status(tint, share, FADE if faded else 1.0)
	sprite.held = AbilityEffect.Status.STUNNED in kinds or AbilityEffect.Status.STOPPED in kinds


func _draw() -> void:
	_drawn.clear()
	if recording:
		recorded.clear()
	for id: int in _shown:
		var sprite: CharacterSprite = _world.character(id)
		if sprite == null:
			continue
		var kinds: Array = _shown[id]
		var body: Rect2 = _body_of(id, sprite)
		if AbilityEffect.Status.SHIELDED in kinds:
			_draw_ward(id, body, sprite.seat.rig_shift())
		for kind: int in MOTE_COLORS:
			if kind in kinds:
				_draw_motes(id, kind, body)
				_note(id, "mote:%s" % ShownStatus.status_name(kind).to_lower())
		var starred: bool = (
			AbilityEffect.Status.STUNNED in kinds and not AbilityEffect.Status.STOPPED in kinds
		)
		var row: Array[int] = []
		for kind: int in ROW:
			if kind in kinds:
				row.append(kind)
		var row_y: float = body.position.y - MARK_GAP - MARK - (3.0 if starred else 0.0)
		var row_width: float = row.size() * (MARK + 1) - 1
		var x: float = roundf(sprite.position.x - row_width / 2.0)
		for kind: int in row:
			if _draw_mark(kind, Vector2(x, row_y)):
				_note(id, "mark:%s" % ShownStatus.status_name(kind).to_lower())
			x += MARK + 1
		if starred:
			_draw_stars(id, sprite.position.x, body)


func _note(id: int, what: String) -> void:
	var words: Array = _drawn.get(id, [])
	words.append(what)
	_drawn[id] = words


## Fighter [param id]'s ward over [param body] at rest, moved by [param shift] (whole pixels) to
## where its rig draws the body: its kept rectangles for the shield's step, and a whole one's
## glint, placed by the frame's time.
func _draw_ward(id: int, body: Rect2, shift: Vector2) -> void:
	var ward: Ward = _ward_of(id, body.size)
	var step: int = _shield_step(id)
	var corner: Vector2 = (body.position + shift).round() - WARD_CORNER
	draw_texture(ward.arc.texture(step), corner, ward.light)
	var glint := Rect2()
	if step == WardArc.Step.WHOLE:
		var share: float = fposmod(_time / GLINT_SECONDS + id * 0.37, 1.0)
		glint = Rect2(corner + ward.arc.at_share(share), Vector2.ONE)
		draw_rect(glint, _white)
	if recording:
		for run: Rect2 in ward.arc.runs(step):
			_record(Rect2(corner + run.position, run.size), ward.light)
		if glint.has_area():
			_record(glint, _white)
	_note(id, WARD_WORDS[step])


## Fighter [param id]'s ward over a body [param size] big: its colours fetched the first time, its
## shape asked for again only when the size changes.
func _ward_of(id: int, size: Vector2) -> Ward:
	var box := Vector2i(size.round())
	var ward: Ward = _wards.get(id, null)
	if ward == null:
		ward = Ward.new()
		var kit: HitColours.Kit = hit_colours.of(id)
		colour_asks += 1
		ward.light = kit.colour
		_wards[id] = ward
	if ward.arc == null or ward.size != box:
		ward.size = box
		ward.arc = WardArc.of(box)
	return ward


func _on_sim_event(event: SimEvent) -> void:
	var before: SimEvent = _last_heard
	_last_heard = event
	match event.kind:
		SimEvent.Kind.STATUS_ENDED:
			if event.status != AbilityEffect.Status.SHIELDED:
				return
			if _used_up(before, event):
				_break(event)
			_wards.erase(event.target_id)
		SimEvent.Kind.ENCOUNTER_ENDED, SimEvent.Kind.PARTY_WIPED, SimEvent.Kind.AREA_CHANGED:
			_forget()
		SimEvent.Kind.DEPTH_CHANGED:
			_forget()


## True when shield end [param ended] comes straight after [param blow], a blow its shield took
## on the same fighter in the same tick: the shield was used up, not timed out.
static func _used_up(blow: SimEvent, ended: SimEvent) -> bool:
	return (
		blow != null
		and blow.kind == SimEvent.Kind.MISSED
		and blow.flag
		and blow.target_id == ended.target_id
		and blow.tick == ended.tick
	)


func _forget() -> void:
	_wards.clear()
	_mends.clear()
	_sprite_ids.clear()
	_bodies.clear()


## Drops the kept body of every hero of class [param class_id]: a hat put on or taken off
## changes it.
func _on_looks_changed(class_id: StringName) -> void:
	for hero: Hero in _world.simulation.party.heroes:
		if hero.class_id == class_id:
			_sprite_ids.erase(hero.id)
			_bodies.erase(hero.id)


## Fighter [param id]'s body where [param sprite] stands now, as [method SpriteBounds.body_rect]
## has it, its shape worked out once for the sprite.
func _body_of(id: int, sprite: CharacterSprite) -> Rect2:
	var sprite_id: int = sprite.get_instance_id()
	var kept_for: int = _sprite_ids.get(id, 0)
	if kept_for != sprite_id:
		var shape: Rect2 = SpriteBounds.body_rect(sprite, Vector2.ZERO)
		if shape.size == Vector2.ZERO:
			return SpriteBounds.body_rect(sprite)  # no sheet yet: nothing to keep
		_sprite_ids[id] = sprite_id
		_bodies[id] = shape
	var body: Rect2 = _bodies[id]
	return Rect2(body.position + sprite.position, body.size)


## The ward of the fighter whose shield [param event] ended, used up, flying apart: motes of its
## light thrown outward from along the arc.
func _break(event: SimEvent) -> void:
	var sprite: CharacterSprite = _world.character(event.target_id)
	if not _world.may_animate(event) or _world.fx == null or not _drawable(sprite):
		return
	var body: Rect2 = _body_of(event.target_id, sprite)
	var ward: Ward = _ward_of(event.target_id, body.size)
	var corner: Vector2 = body.position.round() - WARD_CORNER
	var centre: Vector2 = corner + Vector2(ward.arc.at_share(1.0).x / 2.0, WardArc.OVER)
	centre.y += floorf(body.size.y / 2.0)
	var last: int = ward.arc.points.size() - 1
	for i: int in BREAK_MOTES:
		var at: Vector2 = corner + ward.arc.points[roundi(float(last * i) / (BREAK_MOTES - 1))]
		var away: Vector2 = (at - centre).normalized()
		var mote := FxParticle.new()
		mote.name = "WardMote"
		mote.kind = BREAK_KIND
		mote.color = ward.light
		mote.size = 2
		mote.life = BREAK_LIFE
		mote.drag = BREAK_DRAG
		mote.velocity = (away if away != Vector2.ZERO else Vector2.UP) * BREAK_SPEED
		if _world.fx.add(mote, BREAK_BUDGET):
			mote.start(at)


## Fills [param rect] with [param colour], noting its pixels while [member recording].
func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	if recording:
		_record(rect, colour)


func _record(rect: Rect2, colour: Color) -> void:
	for y: int in range(roundi(rect.position.y), roundi(rect.end.y)):
		for x: int in range(roundi(rect.position.x), roundi(rect.end.x)):
			recorded[Vector2i(x, y)] = colour


func _draw_mark(kind: int, at: Vector2) -> bool:
	var texture: Texture2D = (
		_sheet.part(StringName(str(AbilityEffect.Status.keys()[kind]).to_lower()))
		if _sheet != null
		else null
	)
	if texture == null:
		return false
	draw_texture(texture, at.round())
	return true


## Stars going round the head of fighter [param id], whose feet are at [param middle] across.
func _draw_stars(id: int, middle: float, body: Rect2) -> void:
	var across: float = maxf(body.size.x / 2.0, 6.0)
	var y: float = body.position.y + 1.0
	for i: int in STARS:
		var angle: float = TAU * (_time * STAR_TURNS + float(i) / STARS + id * 0.17)
		var at := Vector2(middle + cos(angle) * across, y + sin(angle) * 2.0)
		var half: float = floorf(MARK / 2.0)
		var corner: Vector2 = (at - Vector2(half, half)).round()
		for run: Vector3i in STAR_RUNS:
			_paint(Rect2(corner + Vector2(run.x, run.y), Vector2(run.z, 1)), _bone)
		_paint(Rect2(corner + STAR_CENTRE, Vector2.ONE), _white)
		_note(id, "star")


## Small motes of status [param kind] over [param body]: drips falling for bleeding, rising for
## the rest.
func _draw_motes(id: int, kind: int, body: Rect2) -> void:
	var colours: PackedColorArray = _mote_colours[kind]
	if kind == AbilityEffect.Status.MENDING and _menders.has(id):
		colours = _mend_colours(_menders[id])
	var falling: bool = kind == AbilityEffect.Status.BLEEDING
	for i: int in MOTES:
		var start: float = float(i) / MOTES + id * 0.13 + kind * 0.29
		var phase: float = fposmod(_time / MOTE_SECONDS + start, 1.0)
		var across: float = body.position.x + body.size.x * (0.2 + 0.3 * i)
		across += roundf(sin((phase + i) * TAU) * 1.5)
		var height: float = body.size.y * (0.25 + 0.65 * phase if falling else 0.9 - 0.85 * phase)
		var at := Vector2(across, body.position.y + height).round()
		var size: float = 2.0 if i == 0 else 1.0
		_paint(Rect2(at, Vector2(size, size)), colours[i % colours.size()])


## The colours of the mending fighter [param source] put on: its light ([HitColours]: a hero's
## class's, else the area's), white, its light.
func _mend_colours(source: int) -> PackedColorArray:
	if not _mends.has(source):
		var light: Color = hit_colours.of(source).colour
		_mends[source] = PackedColorArray([light, _white, light])
	return _mends[source]


## The Deepglow colours of [param names] (status to names), by status.
static func _colours_of(names: Dictionary[int, Array]) -> Dictionary[int, PackedColorArray]:
	var found: Dictionary[int, PackedColorArray] = {}
	for kind: int in names:
		var colours: PackedColorArray = []
		for colour_name: StringName in names[kind]:
			colours.append(Deepglow.colour(colour_name))
		found[kind] = colours
	return found


## The Deepglow colour each washing status washes a sprite toward, by status.
static func _wash_colours() -> Dictionary[int, Color]:
	var found: Dictionary[int, Color] = {}
	for kind: int in AbilityEffects.STATUS_COLORS:
		found[kind] = Deepglow.colour(AbilityEffects.STATUS_COLORS[kind])
	return found
