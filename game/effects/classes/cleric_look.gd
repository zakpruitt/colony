class_name ClericLook
extends RefCounted
## The look of one of the Cleric's abilities: what [ClericDrawer] hands the ability's events and
## acts to. It begins a few acts a use through [member drawer], works out once as each begins
## whatever of its shape does not change (kept with [method ClericDrawer.keep]), and draws them
## with the drawer's runs. Shared by the looks: a gold ring passing down over a fighter
## ([method ring_down]) and a small ring rising over one ([method ring_up]).

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3
## A ring passing down: its seconds, its half-width and half-height, and how far over the head
## it starts.
const DOWN_LIFE: float = 0.35
const DOWN_RING: Vector2 = Vector2(11, 3)
const DOWN_ABOVE: float = 6.0
## A ring rising over a fighter: its seconds, its size and how far it rises from the head.
const UP_LIFE: float = 0.6
const UP_RING: Vector2 = Vector2(5, 1.5)
const UP_RISE: float = 10.0
## Fighters a look keeps a piece for, at most: its lists are this long from the act's start.
const MOST: int = 16
## A halo's half-width and half-height: a small ellipse's outline.
const HALO: Vector2 = Vector2(4, 2)

var drawer: ClericDrawer


func _init(by: ClericDrawer) -> void:
	drawer = by


## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its effects that come later has landed and reached [param count] fighters, their ids
## [method ClericDrawer.reached] from [param first] on: [param augment] is the id of the augment
## that adds [param effect], or the ability's own id for one of its own.
func landed(
	_event: SimEvent, _effect: AbilityEffect, _augment: StringName, _first: int, _count: int
) -> void:
	pass


## A blow or heal ([param event]) was credited to the ability.
func struck(_event: SimEvent) -> void:
	pass


## A status of the ability's ([param event], a STATUS_BEGAN from its user) began, outside a later
## landing.
func status(_event: SimEvent) -> void:
	pass


## A later effect of the ability was laid ([param event], an EFFECT_LAID from its user, its
## [code]x[/code] where it will land).
func laid(_event: SimEvent) -> void:
	pass


## A status of the ability's ended ([param event], a STATUS_ENDED).
func status_ended(_event: SimEvent) -> void:
	pass


## [param act] has aged by [param delta] game seconds.
func tick(_act: ClassDrawer.Act, _delta: float) -> void:
	pass


## The fight is over. An act that waits on it is let end with it (its end tick set to 0 or above);
## one under way is let play out (its end tick -1, its life to when it is done).
func ending(_act: ClassDrawer.Act) -> void:
	pass


## Draws [param act] as it is at its age.
func draw(_act: ClassDrawer.Act) -> void:
	pass


## The colours of the class.
func tone() -> DeepglowTone:
	return drawer.tone()


## Lets [param act] play out to its age [param done] rather than wait on the fight; with nothing
## left to play, it ends with the fight.
static func play_out(act: ClassDrawer.Act, done: float) -> void:
	if act.age < done:
		act.end_tick = -1
		act.life = done
	else:
		act.end_tick = 0


## The tick of the last landing of [param effect], laid at tick [param from].
static func last_landing(effect: AbilityEffect, from: int) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay)
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return from + wait + (maxi(effect.repeats, 1) - 1) * every


## The effect [param augment_id] adds as [param ability] (as its user holds it) has it, or null
## when it is not held.
static func added_by(ability: AbilityDef, augment_id: StringName) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	var index: int = plain.effects.size()
	for augment: AugmentDef in plain.augments:
		var held: bool = not augment.adds.is_empty() and index < ability.effects.size()
		held = held and _same(augment.adds[0], ability.effects[index])
		if augment.id == augment_id:
			return ability.effects[index] if held else null
		if held:
			index += augment.adds.size()
	return null


## The ability's own effect that comes later and does [param does], as held, or null.
static func own_later(ability: AbilityDef, does: AbilityEffect.Does) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	for i: int in mini(plain.effects.size(), ability.effects.size()):
		var effect: AbilityEffect = ability.effects[i]
		if effect.does == does and effect.comes_later():
			return effect
	return null


## Eases [param share] (0 to 1) out.
static func ease_out(share: float) -> float:
	var left: float = 1.0 - clampf(share, 0.0, 1.0)
	return 1.0 - left * left


## Where a ring passing down over fighter [param id] is, [param since] seconds into its pass:
## from over its head to its feet; NAN across before or after it.
func ring_down_at(id: int, since: float) -> Vector2:
	if since < 0.0 or since >= DOWN_LIFE or not drawer.standing(id):
		return Vector2(NAN, NAN)
	var feet: Vector2 = drawer.world().character(id).position
	var top: float = drawer.head_of(id).y - DOWN_ABOVE
	return Vector2(feet.x, roundf(lerpf(top, feet.y - 1.0, since / DOWN_LIFE)))


## A gold ring passing down over fighter [param id], [param since] seconds into its pass, its
## size [param size] of the full one, [param hot] in the class's hot colour.
func ring_down(id: int, since: float, size: float = 1.0, hot: bool = false) -> void:
	var at: Vector2 = ring_down_at(id, since)
	if is_nan(at.x):
		return
	var colour: Color = tone().hot if hot else tone().colour
	var radius := Vector2(roundf(DOWN_RING.x * size), maxf(roundf(DOWN_RING.y * size), 1.0))
	drawer.ring(at, radius, colour)


## A small ring rising over fighter [param id]'s head, [param since] seconds into its rise.
func ring_up(id: int, since: float) -> void:
	if since < 0.0 or since >= UP_LIFE or not drawer.standing(id):
		return
	var share: float = since / UP_LIFE
	var at: Vector2 = drawer.head_of(id) - Vector2(0.0, 2.0 + roundf(UP_RISE * ease_out(share)))
	var colour: Color = tone().hot if share < 0.3 else tone().colour
	drawer.ring(at, UP_RING if share < 0.7 else UP_RING * 0.6, colour)


## An upright column of light from [param bottom] (its middle's floor pixel) up to row
## [param top], [param half] pixels each side of its middle: a white core one pixel wide, a hot
## pixel each side of it once [param half] is 4 or more, the class colour at most 2 pixels out,
## and dim to its edges; each band one run, laid over the one outside it. The bright bands stay
## narrow however wide the column: the glow pass shows a wide pale shape about three times as
## bright, a white bar rather than a column of light.
func column(bottom: Vector2, top: float, half: int) -> void:
	var x: int = roundi(bottom.x)
	var y0: int = roundi(top)
	var tall: int = roundi(bottom.y) - y0
	if tall <= 0 or half < 0:
		return
	if half >= 1:
		drawer.px_rect(Rect2i(x - half, y0, half * 2 + 1, tall), tone().dim)
	var lit: int = mini(2, half - 1)
	if lit >= 1:
		drawer.px_rect(Rect2i(x - lit, y0, lit * 2 + 1, tall), tone().colour)
	if half >= 4:
		drawer.px_rect(Rect2i(x - 1, y0, 3, tall), tone().hot)
	drawer.px_rect(Rect2i(x, y0, 1, tall), Color.WHITE)


## The effects an augmented ability holds may be copies (a widened radius): the same effect is
## one with the same delay, repeats, does and status.
static func _same(a: AbilityEffect, b: AbilityEffect) -> bool:
	if a == b:
		return true
	return (
		a.delay == b.delay
		and a.repeats == b.repeats
		and a.does == b.does
		and a.status == b.status
		and a.lands == b.lands
	)
