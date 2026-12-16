class_name ChampionEffects
extends RefCounted
## A champion told on screen. As it is met ([constant SimEvent.Kind.CHAMPION_MET]),
## [constant CALLOUT] pops over it in its area's hot light, outlined, at [constant SCALE]x,
## over its mark ([method ChampionMark.room_over]) and clear of every word over it
## ([method LoopBeats.clear_of_words]), and follows it, stepping up clear of names that come
## after it. As it is slain, [CombatEffects] draws the
## gains of its kill [constant GAINS_SCALE] times their size. Each is only for an event
## [method World.may_animate] allows; the journal's line is the [Journal]'s, stale or not.
## [AbilityEffects] hands it the meetings.

const CALLOUT: String = "Champion!"
## The pool's budget the callouts are counted under.
const BUDGET: StringName = &"champion_callout"
const SCALE: int = 2
## Its pop, as a quest's callout pops ([QuestEffects]): from [constant FROM] of its size to
## [constant PEAK] and back over [constant RISE] and [constant SETTLE] seconds, then it holds
## [constant HOLD] seconds, drifting up [constant DRIFT] pixels, and blinks out.
const FROM: float = 0.6
const PEAK: float = 1.25
const RISE: float = 0.1
const SETTLE: float = 0.05
const HOLD: float = 1.1
const DRIFT: float = 4.0
## Pixels between the top of the head and the callout's baseline, before the mark's room.
const RAISE: float = AbilityEffects.NAME_RAISE
## Pixels between the callout's foot and the top of the champion's mark.
const GAP: float = 1.0
## How many times their size the coins and motes of a champion's kill are drawn.
const GAINS_SCALE: float = 2.0

var _world: World


## Call once: the callouts go in [param world]'s effects.
func setup(world: World) -> void:
	_world = world


## [constant CALLOUT] over the champion [param event] names, unless it is not shown or one shows
## over it already. The caller has asked whether the event may animate.
func call_out(event: SimEvent) -> void:
	var sprite: CharacterSprite = _world.character(event.source_id)
	if sprite == null or sprite.is_dead():
		return
	for node: Node2D in _world.fx.nodes(BUDGET):
		if (node as FxText).follow_id == event.source_id:
			return
	var text := FxText.new()
	text.name = "ChampionCallout"
	text.kind = &"callout"
	text.text = CALLOUT
	var light: Color = UiColours.colour(UiColours.GOLD)
	if sprite.champion != null:
		light = sprite.champion.ring_colour()
	text.color = light
	text.scale_factor = SCALE
	text.outline = true
	text.pops = false
	text.grow_from = FROM
	text.grow_peak = PEAK
	text.grow_rise = RISE
	text.grow_settle = SETTLE
	text.life = RISE + SETTLE + HOLD + FxText.BLINK_TIME
	text.velocity = Vector2(0, -DRIFT / HOLD)
	text.z_index = 2
	text.follow_id = event.source_id
	var head: float = SpriteBounds.body_rect(sprite, Vector2.ZERO).position.y
	text.screen_offset = Vector2(0, head - ChampionMark.room_over(sprite) - RAISE)
	text.follow = _keep_over
	text.start(_world.feet_position(event.source_id) + text.screen_offset)
	# Its foot, at its largest and outlined, stands GAP over the mark's top.
	var top: float = SpriteBounds.body_rect(sprite).position.y
	if sprite.champion != null:
		top = minf(top, sprite.champion.crown_box().position.y)
	var largest: Rect2 = text.rect_at(RISE).grow(SCALE)
	if largest.end.y > top - GAP:
		text.screen_offset.y += top - GAP - largest.end.y
		text.set_anchor(_world.feet_position(event.source_id) + text.screen_offset)
	LoopBeats.clear_of_words(text, _world, _world.fx.nodes(&"ability_name"))
	_world.fx.add(text, BUDGET)


## After each advance, a callout stays over its champion while it is there, and steps up clear of
## an ability's name that has come to share a pixel with it since it popped (names keep their
## slots over heads and step round nothing).
func _keep_over(text: FxText) -> bool:
	if _world.character(text.follow_id) == null:
		return true
	text.set_anchor(_world.feet_position(text.follow_id) + text.screen_offset)
	var names: Array[Node2D] = _world.fx.nodes(&"ability_name")
	for node: Node2D in names:
		var named := node as FxText
		if named != null and named.visible and named.rect().intersects(text.rect()):
			LoopBeats.clear_of_words(text, _world, names)
			break
	return true
