class_name KnightDrawer
extends ClassDrawer
## The looks of the Knight's abilities: arcs and columns of heat. Each ability's look lives in a
## class of its own beside it ([KnightCleave], [KnightSkyfall], [KnightGuard], [KnightWhirl]),
## which this drawer hands the ability's events and acts to. A later landing of Skyfall's or
## Whirl of Coals' is drawn only if it reached someone, as its [LandingBook] tells it once the
## sync is heard: the Knight strikes without a bolt, so its ordinary strike is told from the
## landing by its wind-up. Nothing of the simulation's state now is asked, so a landing that ends
## the fight is drawn too. Cinder Cleave's later landings are its look's as they are told, and
## Ember Guard has none drawn.
##
## A look hears of its ability's wind-up, use and landing whether or not its user is shown, and
## of a credited blow but not a heal; no look is told of a status.
##
## Shared by the looks: a wave along the floor ([method draw_wave]), and embers drifting up from
## the Knight while a mending lasts (Banked Coals, Bloodheat).

const CLEAVE: StringName = &"cinder_cleave"
const SKYFALL: StringName = &"skyfall"
const GUARD: StringName = &"ember_guard"
const WHIRL: StringName = &"whirl_of_coals"
## The pixels of a wave's running band as it starts, and of the tip at each end that is the
## class colour.
const WAVE_BAND: float = 14.0
const WAVE_TIP: int = 3
## Embers drifting up from the Knight each game second while a mending lasts, and where on its
## body they begin: between these heights over its feet, and this far to either side.
const COALS_EMBERS: float = 4.0
const COALS_UP: Vector2 = Vector2(4.0, 20.0)
const COALS_SIDE: float = 4.0
## A 4x4 ordered dither, for edges that thin out pixel by pixel.
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


## An act of the Knight's that keeps more than a plain act holds: what an ability's augments add
## to it, and the pixels of a shape on the floor, worked out once as it begins.
class Look:
	extends ClassDrawer.Act
	## Skyfall's landing: Shockwave's second wave, in pixels; 0 for none.
	var shock: float = 0.0
	## Ember Guard's wall: its age when its blow landed (-1 for not yet), Bash Back's sheet's
	## reach in pixels (0 for none), and the smaller walls of Shared Wall: each ally's id, the
	## wall's centre and its facing.
	var flared: float = -1.0
	var sheet: float = 0.0
	var allies := PackedInt32Array()
	var ally_at := PackedVector2Array()
	var ally_facing := PackedFloat32Array()
	## Skyfall's crack: the tick its specks stay hot until; -1 for a crack whose specks cool.
	var hot_until: int = -1
	## A shape on the floor: its pixels, the share of its life at which each blinks out, and each
	## one's kind (a speck, or a fleck's turn to flicker).
	var pixels := PackedVector2Array()
	var blinks := PackedFloat32Array()
	var kinds := PackedByteArray()


## The fighters that have thrown a burst of sparks in the tick [member _burst_tick], by
## Vector2i(the Knight's id, the struck one's id): one burst each a tick.
var _bursts: Dictionary[Vector2i, bool] = {}
var _burst_tick: int = -1


func _init() -> void:
	add_look(CLEAVE, KnightCleave.new(self))
	add_look(SKYFALL, KnightSkyfall.new(self))
	add_look(GUARD, KnightGuard.new(self))
	add_look(WHIRL, KnightWhirl.new(self))


func class_id() -> StringName:
	return &"knight"


## 1 if the nearest standing enemy of fighter [param id] is to its right, -1 to its left, and
## [param otherwise] when there is none.
func toward_foes(id: int, otherwise: float) -> float:
	var battle: Battle = _world.simulation.expedition.battle
	var user: Combatant = battle.combatant(id) if battle != null else null
	if user == null:
		return otherwise
	var nearest: float = INF
	var toward: float = otherwise
	for foe: Combatant in battle.aim.enemies_of(user):
		var gap: float = foe.x - user.x
		if foe.is_alive() and gap != 0.0 and absf(gap) < nearest:
			nearest = absf(gap)
			toward = signf(gap)
	return toward


## Begins embers drifting up from the user of [param event] for [param seconds], ending with the
## fight: a mending's.
func begin_coals(event: SimEvent, seconds: float) -> void:
	var coals: Act = begin(&"coals", event, seconds)
	coals.end_tick = event.tick + Combatant.seconds_to_ticks(seconds)


## Begins an act named [param look] for [param event] as [method ClassDrawer.begin] does, as a
## [Look]. Not for a wind-up's event.
func begin_look(look: StringName, event: SimEvent, life: float) -> Look:
	var plain: Act = begin(look, event, life)
	var made := Look.new()
	made.ability_id = plain.ability_id
	made.look = plain.look
	made.source = plain.source
	made.target = plain.target
	made.from = plain.from
	made.at = plain.at
	made.reach = plain.reach
	made.facing = plain.facing
	made.life = plain.life
	made.salt = plain.salt
	made.shown_by = plain.shown_by
	_acts[_acts.size() - 1] = made
	return made


## Where sparks fly from on fighter [param id] (its [param sprite]): part way up its body, as
## [method SpriteBounds.height_on] has it, its canvas measured the first time it is asked for.
func impact_of(sprite: CharacterSprite, id: int) -> Vector2:
	var height: float = _heights.get(id, -1.0)
	if height < 0.0:
		height = SpriteBounds.canvas_height(sprite)
		_heights[id] = height
	var up: float = height * CombatEffects.IMPACT_HEIGHT + SpriteBounds.hover(sprite)
	return sprite.position - Vector2(0.0, roundf(up))


## True the first time in [param event]'s tick that its Knight's blows on its target throw a
## burst of sparks; false after.
func first_burst(event: SimEvent) -> bool:
	if event.tick != _burst_tick:
		_bursts.clear()
		_burst_tick = event.tick
	var key := Vector2i(event.source_id, event.target_id)
	if _bursts.has(key):
		return false
	_bursts[key] = true
	return true


## The first event that told of the [param index]th fighter the landing being handed to a look
## reached.
func reached_event(index: int) -> SimEvent:
	return _book.reached_event(index)


## Draws a wave about [param centre_at] on the floor, [param share] of its life gone: a band
## running along the floor both ways out to [param reach], hot with tips of the class colour. A
## "wave_tall" [param look] is two pixels tall; a "wave_hot" is two tall and white at its tips.
func draw_wave(centre_at: Vector2, reach: float, share: float, look: StringName) -> void:
	share = clampf(share, 0.0, 1.0)
	var out: float = reach * (1.0 - (1.0 - share) * (1.0 - share))
	var band: float = 2.0 + WAVE_BAND * (1.0 - share)
	var tall: bool = look != &"wave"
	var tip: Color = Color.WHITE if look == &"wave_hot" else tone().colour
	var top: int = roundi(centre_at.y) - (2 if tall else 1)
	var height: int = 2 if tall else 1
	var centre: int = roundi(centre_at.x)
	var last: int = floori(out)
	for gap: int in range(maxi(ceili(out - band), 0), last + 1):
		var colour: Color = tip if last - gap < WAVE_TIP else tone().hot
		px_rect(Rect2i(centre + gap, top, 1, height), colour)
		if gap > 0:
			px_rect(Rect2i(centre - gap, top, 1, height), colour)


## A steady share in [0, 1) for pixel ([param x], [param y]) in a 4x4 ordered dither.
static func dither(x: int, y: int) -> float:
	return (BAYER[(x & 3) + ((y & 3) << 2)] + 0.5) / 16.0


func _started(event: SimEvent, ability: AbilityDef) -> void:
	_looks[event.ability_id].started(event, ability)


func _used(event: SimEvent, ability: AbilityDef) -> void:
	_looks[event.ability_id].used(event, ability)


## Cinder Cleave's landing is its look's at once; Skyfall's and Whirl of Coals' are the book's.
func _landed(event: SimEvent, effect: AbilityEffect) -> void:
	if event.ability_id == CLEAVE:
		_looks[CLEAVE].landed(event, effect, _augment_of(effect))
	elif event.ability_id != GUARD:
		_book.open(event, effect)


## Only a blow is its look's, not a heal.
func _struck(event: SimEvent, ability_id: StringName) -> void:
	if event.kind == SimEvent.Kind.HIT:
		super(event, ability_id)


## A mending's embers are shed here, whichever ability began them.
func _tick(act: Act, delta: float) -> void:
	if act.look == &"coals":
		_shed_coals(act, delta)
		return
	super(act, delta)


## A wave is drawn here, whichever ability threw it.
func _draw_act(act: Act) -> void:
	match act.look:
		&"wave", &"wave_tall", &"wave_hot":
			draw_wave(act.at, act.reach, act.age / act.life, act.look)
			return
	super(act)


## A steady share in [0, 1) for pixel ([param x], [param y]) of an act of [param salt]: the order
## its pixels blink out in.
static func _blink(salt: int, x: int, y: int) -> float:
	return float(hash(Vector3i(salt, x, y)) & 0xffff) / 65536.0


## The unit step toward [param degrees] (0 straight up, growing clockwise).
static func _towards(degrees: float) -> Vector2:
	var radians: float = deg_to_rad(degrees)
	return Vector2(sin(radians), -cos(radians))


func _ember() -> Color:
	return tone().hot if _rng.randf() < 0.5 else tone().colour


## Embers drifting up from the Knight's body: [param act] is a mending's.
func _shed_coals(act: Act, delta: float) -> void:
	var user: CharacterSprite = _world.character(act.source)
	if user == null or _rng.randf() >= delta * COALS_EMBERS:
		return
	var rise: float = _rng.randf_range(COALS_UP.x, COALS_UP.y)
	var at: Vector2 = user.position + Vector2(_rng.randf_range(-COALS_SIDE, COALS_SIDE), -rise)
	var drift := Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-28.0, -14.0))
	spark(at, drift, _ember(), _rng.randf_range(0.6, 0.9), -8.0)


## Tells the book every event, and no look of a status.
func _on_sim_event(event: SimEvent) -> void:
	_book.hear(event)
