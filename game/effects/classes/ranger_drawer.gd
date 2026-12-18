class_name RangerDrawer
extends ClassDrawer
## The looks of the Ranger's abilities: streaks and growing things. Each ability's look is a
## [RangerLook] of its own ([RangerLongshot], [RangerVolley], [RangerPounce], [RangerSnare]),
## which this hands the ability's events and acts to; here is what the four share: where a
## fighter's bow, heel and middle are, each act's shape, leaves and bursts of sparks.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached and the Ranger's own arrows due (so an arrow landing just
## after a landing is not taken for its reach), and hands each on as the sync settles ([method
## advance]) or the fight ends ([method fight_over]), whichever is first. A landing with a radius
## reaches only fighters whose picture stands within it and [constant REACH_SLACK]. A fight's end
## ends what waits on it, but what is under way plays out (an arrow coming down).

## Where the bow is held, from the feet, toward the Ranger's facing.
const BOW: Vector2 = Vector2(9, -16)
## Pixels behind the Ranger's feet that its beast sits.
const HEEL: float = 9.0
## Sparks of a burst: their speeds in pixels a second, lives in game seconds, and what a bounce
## keeps.
const BURST_SLOW: float = 50.0
const BURST_FAST: float = 170.0
const BURST_SHORT: float = 0.3
const BURST_LONG: float = 0.8
const BURST_BOUNCE: float = 0.45
## Tiles a fighter reached by a landing may stand past its reach: it moved while the sync's ticks
## ran, and stands where it is now.
const REACH_SLACK: float = 1.0

## The colours of a burst's sparks, made once a tone, by the tone; let go as the looks change, so
## only the tones in use are kept.
var _bursts: Dictionary[DeepglowTone, PackedColorArray] = {}


func _init() -> void:
	_slack = REACH_SLACK
	_keeps_bare = false
	add_look(RangerLongshot.ID, RangerLongshot.new(self))
	add_look(RangerVolley.ID, RangerVolley.new(self))
	add_look(RangerPounce.ID, RangerPounce.new(self))
	add_look(RangerSnare.ID, RangerSnare.new(self))


func class_id() -> StringName:
	return &"ranger"


## A wind-up is its look's whether or not its user is shown.
func _started(event: SimEvent, ability: AbilityDef) -> void:
	_looks[event.ability_id].started(event, ability)


## Only an act that waits on the fight is told of its end.
func _fight_ending() -> void:
	for act: Act in _acts:
		if act.end_tick >= 0:
			act.shown_by.ending(act)


# --- For the looks ------------------------------------------------------------


## Ends [param act] now.
func end(act: Act) -> void:
	_acts.erase(act)
	_shapes.erase(act)
	_redraw()


## The bow of [param act]'s user, held toward its facing.
static func bow(act: Act) -> Vector2:
	return act.from + Vector2(BOW.x * act.facing, BOW.y)


## The heel of [param act]'s user, where its beast sits, on the floor.
func heel(act: Act) -> Vector2:
	return Vector2(act.from.x - HEEL * act.facing, _floor())


## 1 if hero [param id]'s enemies stand toward the right of it, -1 if toward the left.
func toward_foes(id: int) -> float:
	var battle: Battle = _world.simulation.expedition.battle
	var user: Combatant = battle.combatant(id) if battle != null else null
	if user == null:
		return 1.0
	for foe: Combatant in battle.aim.enemies_of(user):
		if foe.is_alive() and foe.x != user.x:
			return signf(foe.x - user.x)
	return 1.0


## Sends [param count] sparks flying up and out from [param at], leaning [param away], in
## [param worn]'s colours (a look's own), else the class's, and white.
func burst(at: Vector2, count: int, away: float, worn: DeepglowTone = null) -> void:
	var colours: DeepglowTone = worn if worn != null else tone()
	if not _bursts.has(colours):
		_bursts[colours] = PackedColorArray(
			[Color.WHITE, colours.hot, colours.colour, colours.colour]
		)
	var burst_colours: PackedColorArray = _bursts[colours]
	for i: int in count:
		var angle: float = -PI * _rng.randf_range(0.08, 0.92)
		var speed: float = _rng.randf_range(BURST_SLOW, BURST_FAST)
		var velocity := Vector2(cos(angle) * speed + away * 30.0, sin(angle) * speed)
		var colour: Color = burst_colours[i % burst_colours.size()]
		var life: float = _rng.randf_range(BURST_SHORT, BURST_LONG)
		spark(at, velocity, colour, life, CombatEffects.SPARK_GRAVITY, BURST_BOUNCE)


func _on_looks_changed(changed: StringName) -> void:
	super(changed)
	if changed == class_id():
		_bursts.clear()


## A leaf of two pixels at [param at] in [param colour], its tip turned right with [param right],
## in [param worn]'s dim (a look's own), else the class's.
func leaf(at: Vector2, right: bool, colour: Color, worn: DeepglowTone = null) -> void:
	px(at, colour)
	px(at + Vector2(1.0 if right else -1.0, -1.0), (worn if worn != null else tone()).dim)


## Only hostile statuses can belong to the arrow, the beast or the trap. Ally
## buffs follow a later landing, so the book alone gathers those recipients.
func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.STATUS_BEGAN and event.target_id < Expedition.FIRST_MONSTER_ID:
		_book.hear(event)
	else:
		super(event)
