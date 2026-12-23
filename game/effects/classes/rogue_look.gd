class_name RogueLook
extends AbilityLook
## The look of one of the Rogue's abilities: what [RogueDrawer] hands the ability's events and
## acts to. It begins a few acts a use through [member drawer], works out once as each begins
## whatever of its shape does not change (kept with [method RogueDrawer.keep]), and draws them
## with the drawer's px functions.


## A landing that cuts black, unless the fight is crowded as it lands.
class BlackLanding:
	extends RefCounted
	## Whether the black is left out ([method RogueLook.held_back]), and whether that is settled.
	var held: bool = false
	var settled: bool = false


## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3

var drawer: RogueDrawer


func _init(by: RogueDrawer) -> void:
	drawer = by
	_look_canvas = by


## True if [param landing]'s black is left out for a crowd. Settled the first time it is asked, as
## the landing is first drawn and every contact of its frame is told, and kept: what is shown is
## never cut short, nor what is left out begun late.
func held_back(landing: BlackLanding) -> bool:
	if not landing.settled:
		landing.settled = true
		landing.held = drawer.crowded()
	return landing.held


## A black cut from [param from] to [param to], [param deep] pixels either side of its middle and
## drawn to a point at both ends, bowed [param bow] pixels down (across, for a steep one): along its
## lower (or right) side an edge in [param edge], along the other one in [param back].
func gash(from: Vector2, to: Vector2, deep: float, bow: float, edge: Color, back: Color) -> void:
	var way: Vector2 = to - from
	var level: bool = absf(way.x) >= absf(way.y)
	var steps: int = maxi(roundi(maxf(absf(way.x), absf(way.y))), 1)
	for i: int in steps + 1:
		var share: float = float(i) / steps
		var belly: float = sin(PI * share)
		var at: Vector2 = from.lerp(to, share)
		var lane: int = roundi(at.x if level else at.y)
		var middle: float = (at.y if level else at.x) + bow * belly
		var first: int = roundi(middle - deep * belly)
		var last: int = roundi(middle + deep * belly)
		drawer._run(not level, lane, first, last, drawer.dark)
		drawer._run(not level, lane, first - 1, first - 1, back)
		drawer._run(not level, lane, last + 1, last + 1, edge)


## The first effect [param augment_id] adds, as the augment has it, if [param ability] (as its
## user holds it) holds that very effect; null otherwise, a widened copy too. Unlike
## [method DrawerEffects.added_by], which answers the held copy, a widened one included.
static func added_unchanged(ability: AbilityDef, augment_id: StringName) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	for augment: AugmentDef in plain.augments:
		if augment.id == augment_id and not augment.adds.is_empty():
			return augment.adds[0] if ability.effects.has(augment.adds[0]) else null
	return null
