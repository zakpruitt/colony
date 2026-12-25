class_name QuestReveal
extends RefCounted
## A quest, found: what [QuestProps] shows round a waiting prop from the find on, with [FxQuest]'s
## pieces. A pool of light grows on the prop and stays while the party is in its room; the prop
## stirs once, in its quest's own way, while the party walks in; a mark over it shows the
## microskill it wants, gold with a living hero who has it and grey with none, until the work
## starts, and over a quest passed by for as long as it waits; and a fine or a grand one is dressed
## in glints until it is done.
##
## All of it but the stir and the flare follows the simulation's state (the quest walked to, worked
## or passed by), so a world made part way, or one catching up on a stall, shows it with no event
## heard; the stir answers QUEST_FOUND and a grand quest's flare QUEST_DONE, and only one that may
## animate. [QuestProps] makes it, tells it of a find ([method found]), of a quest done
## ([method paid]) and of a scan ([method scan]), and calls [method advance] once a frame and
## [method catch_up] when the world catches up. Looks that vary come from the chamber's place, never
## the simulation's stream.


## One found quest's prop and what shows round it.
class Shown:
	extends RefCounted
	var key: Vector2i
	var prop: QuestProp
	var skill: StringName
	var grade: QuestDef.Size = QuestDef.Size.PLAIN
	## Whether its light and its mark are out, and each while the pool holds it.
	var lit: bool = false
	var marked: bool = false
	var light: FxQuest.Light
	var mark: FxQuest.Mark
	var dressing: FxQuest.Dressing
	## Seconds into its stir, or -1 when still; and the parts of it already shown.
	var stir: float = -1.0
	var told: int = 0


const BUDGET: StringName = &"quest_reveal"
## Half the width of a plain quest's pool of light, in pixels, and what each size's is of it.
const POOL: float = 25.0
const WIDER: Array[float] = [1.0, 4.0 / 3.0, 5.0 / 3.0]
## Pixels between the prop's top and the tip of its mark.
const MARK_GAP: float = 3.0
## The glints on a fine and on a grand prop.
const GLINTS: Array[int] = [0, 3, 5]
## Seconds a stir lasts at the most; the walk in cut short cuts it short.
const STIR_SECONDS: float = 1.1
## A chest's rattles and a door's thumps: when each begins, the seconds of a step of it, and where
## each step puts the prop.
const RATTLES: Array[float] = [0.08, 0.46]
const RATTLE_STEP: float = 0.06
const RATTLE: Array[Vector2] = [
	Vector2(-1, 0), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 0), Vector2(-1, 0)
]
const THUMPS: Array[float] = [0.15, 0.6]
const THUMP_STEP: float = 0.05
const THUMP: Array[Vector2] = [Vector2(2, 0), Vector2(-1, 0), Vector2(1, 0)]
## The dust a thump shakes from a door's top.
const DUST: int = 14
const DUST_GRAVITY: float = 90.0
## When a chest's glint and a wire's set off, and the seconds each takes.
const LID_GLINT: Vector2 = Vector2(0.72, 0.36)
const WIRE_GLINT: Vector2 = Vector2(0.1, 0.8)
## How many pixels under a chest's top its lid's glint runs, and up from the floor the wire does.
const LID_ROW: int = 2
const WIRE_ROW: int = 7
## A stone's runes: from each moment on, how many are lit.
const RUNES_AT: Array[float] = [
	0.08, 0.14, 0.2, 0.28, 0.34, 0.4, 0.48, 0.54, 0.6, 0.68, 0.86, 0.92, 0.98, 1.04
]
const RUNES_LIT: Array[int] = [1, 0, 1, 2, 1, 2, 3, 2, 3, 4, 3, 2, 1, 0]
## A wanderer's wave: from each moment on, the part it shows.
const WAVE_AT: Array[float] = [0.08, 0.24, 0.38, 0.52, 0.66, 0.8, 0.94]
const WAVE: Array[StringName] = [
	&"look", &"wave_1", &"wave_0", &"wave_1", &"wave_0", &"wave_1", &"look"
]
## Where the wanderer's hand is, from its foot, at the bottom and the top of a wave.
const HAND_LOW: Vector2 = Vector2(7, -12)
const HAND_HIGH: Vector2 = Vector2(6, -17)

var _world: World
var _simulation: Simulation
var _props: QuestProps
var _shown: Dictionary[Vector2i, Shown] = {}
## The places to let go of this frame, kept so a frame makes no list.
var _gone: Array[Vector2i] = []
## True from a catch-up to the end of the frame: what is due then is shown whole at once.
var _held: bool = false
var _rng := RandomNumberGenerator.new()


## Call once, before the first scan.
func setup(world: World, simulation: Simulation, props: QuestProps) -> void:
	_world = world
	_simulation = simulation
	_props = props


## The light on the quest of that chamber, its mark and its dressing, or null with none.
func light_at(key: Vector2i) -> FxQuest.Light:
	return _shown[key].light if _shown.has(key) else null


func mark_at(key: Vector2i) -> FxQuest.Mark:
	return _shown[key].mark if _shown.has(key) else null


func dressing_at(key: Vector2i) -> FxQuest.Dressing:
	return _shown[key].dressing if _shown.has(key) else null


## True while the prop of that chamber stirs.
func is_stirring(key: Vector2i) -> bool:
	return _shown.has(key) and _shown[key].stir >= 0.0


## Pixels from the foot of that chamber's prop to the top of the mark over it, or 0 with none:
## words that rise from the prop start over it.
func mark_top(key: Vector2i) -> float:
	var mark: FxQuest.Mark = mark_at(key)
	if mark == null:
		return 0.0
	return _shown[key].prop.crown() + MARK_GAP + mark.height() + FxQuest.Mark.BOB


## The party has found the quest it is walking to: its prop stirs, if [param event] may animate.
func found(event: SimEvent) -> void:
	var key: Vector2i = _simulation.expedition.work.found()
	if not _shown.has(key):
		_show(key)
	if _shown.has(key) and _world.may_animate(event):
		_shown[key].stir = 0.0
		_shown[key].told = 0
		_shown[key].prop.stirring = true


## The quest of [param prop] is done, as [param event] tells: a grand one's light flares, whatever
## has been let go of already (a scan may have come first), and its ring of motes flies apart.
func paid(prop: QuestProp, event: SimEvent) -> void:
	if event.grade != QuestDef.Size.GRAND or not _world.may_animate(event):
		return
	var key: Vector2i = _props.party_chamber()
	var flare := QuestPayout.Flare.new()
	flare.full = roundf(POOL * WIDER[QuestDef.Size.GRAND])
	flare.colour = Deepglow.colour(&"gold")
	flare.walls = prop.room
	flare.shape = prop.shape()
	flare.position = prop.spot()
	for node: Node2D in _world.fx.nodes(BUDGET):
		var light := node as FxQuest.Light
		if light != null and light.position == flare.position:
			flare.full = light.full
			_world.fx.remove(light)
	_world.fx.add(flare, BUDGET)
	var ring := QuestPayout.RingBurst.new()
	ring.position = prop.spot()
	ring.colour = Deepglow.colour(&"gold")
	ring.hot = Deepglow.colour(&"gold_hot")
	var dressing: FxQuest.Dressing = dressing_at(key)
	if dressing != null:
		ring.turned = TAU * dressing.age / FxQuest.Dressing.RING_SECONDS
	_world.fx.add(ring, BUDGET)


## Brings what is shown up to date with the simulation: the quests of the stage on show the party
## has found and [param waiting] props still stand for, and who has the microskill of each.
func scan(waiting: Dictionary[Vector2i, Sprite2D]) -> void:
	for key: Vector2i in _shown.keys():
		if not _stands(_shown[key]):
			_drop(key)
	var stage: int = _world.shown_stage()
	for key: Vector2i in waiting:
		if key.x == stage and not _shown.has(key) and _is_known(key):
			_show(key)
	for key: Vector2i in _shown:
		var mark: FxQuest.Mark = _shown[key].mark
		if mark != null:
			mark.able = _is_able(_shown[key].skill)


## Moves on what is shown by [param delta] real seconds: lights the prop the party is in the room
## of, takes the mark off a quest being worked, and stirs the one just found.
func advance(delta: float) -> void:
	if not _shown.is_empty():
		var here: Vector2i = _props.party_chamber()
		var working: bool = _simulation.expedition.work.quest() != &""
		for key: Vector2i in _shown:
			var shown: Shown = _shown[key]
			if not _stands(shown):
				_gone.append(key)
				continue
			_light(shown, key == here)
			_mark(shown, not (working and key == here))
			if shown.stir >= 0.0:
				_stir(shown, delta)
		for key: Vector2i in _gone:
			_drop(key)
		_gone.clear()
	_held = false


## The world is catching up on a stall: the stirs stop, the lights are whole at once, those on
## their way out are gone, and so is what a done quest had still to throw.
func catch_up() -> void:
	_held = true
	for key: Vector2i in _shown:
		_still(_shown[key])
		if _shown[key].light != null:
			_shown[key].light.settle()
	for node: Node2D in _world.fx.nodes(BUDGET):
		var light := node as FxQuest.Light
		var passing: bool = node is FxQuest.Run or node is QuestPayout.RingBurst
		if passing or (light != null and light.is_fading()):
			_world.fx.remove(node)
	QuestPayout.drop_waves(_world.fx)


## Takes everything away at once, a done quest's flare and ring with the rest.
func clear() -> void:
	for key: Vector2i in _shown.keys():
		_drop(key, true)
	for node: Node2D in _world.fx.nodes(BUDGET):
		_world.fx.remove(node)
	QuestPayout.drop_waves(_world.fx)


## True while [param shown]'s prop waits on the stage on show.
func _stands(shown: Shown) -> bool:
	if shown.key.x != _world.shown_stage() or not is_instance_valid(shown.prop.sprite):
		return false
	return _props.at(shown.key.x, shown.key.y) == shown.prop


## True for a quest the party is walking to, is working on or has passed by.
func _is_known(key: Vector2i) -> bool:
	var run: Expedition = _simulation.expedition
	if run.work.found() == key or ChamberRules.is_passed_by(run, key.x, key.y):
		return true
	return run.work.quest() != &"" and _props.party_chamber() == key


func _is_able(skill: StringName) -> bool:
	for hero: Hero in _simulation.party.heroes:
		if hero.skill == skill and hero.is_alive() and hero.has_microskill(skill):
			return true
	return false


func _show(key: Vector2i) -> void:
	var prop: QuestProp = _props.at(key.x, key.y)
	if key.x != _world.shown_stage() or not is_instance_valid(prop.sprite):
		return
	var shown := Shown.new()
	shown.key = key
	shown.prop = prop
	shown.grade = _simulation.expedition.chambers.quest_size(key.x, key.y)
	shown.skill = Content.quest(prop.looks.quest).microskill
	_shown[key] = shown
	var worked: bool = _simulation.expedition.work.quest() != &"" and _props.party_chamber() == key
	_mark(shown, not worked)
	if shown.grade != QuestDef.Size.PLAIN:
		shown.dressing = _dress(shown)


## Lets go of what is shown at [param key]: its light fades, or with [param at_once] (or in a
## catch-up, or once its stage is no longer the one on show) goes with the rest.
func _drop(key: Vector2i, at_once: bool = false) -> void:
	var shown: Shown = _shown[key]
	_shown.erase(key)
	_still(shown)
	_world.fx.remove(shown.mark)
	_world.fx.remove(shown.dressing)
	if at_once or _held or key.x != _world.shown_stage():
		_world.fx.remove(shown.light)
	elif shown.light != null:
		shown.light.let_go()


func _light(shown: Shown, inside: bool) -> void:
	if inside == shown.lit:
		return
	shown.lit = inside
	if not inside:
		if _held:
			_world.fx.remove(shown.light)
		elif shown.light != null:
			shown.light.let_go()
		shown.light = null
		return
	var light := FxQuest.Light.new()
	light.colour = _tone(shown).colour
	light.full = roundf(POOL * WIDER[shown.grade])
	light.walls = shown.prop.room
	light.shape = shown.prop.shape()
	light.position = shown.prop.spot()
	if _held:
		light.settle()
	shown.light = light if _world.fx.add(light, BUDGET) else null


func _mark(shown: Shown, out: bool) -> void:
	if out == shown.marked:
		return
	shown.marked = out
	if not out:
		_world.fx.remove(shown.mark)
		shown.mark = null
		return
	var mark := FxQuest.Mark.new(shown.skill, fposmod(shown.key.y * 0.37, 1.0))
	mark.able = _is_able(shown.skill)
	mark.rest = shown.prop.spot() - Vector2(0.0, shown.prop.crown() + MARK_GAP)
	mark.position = mark.rest
	shown.mark = mark if _world.fx.add(mark, BUDGET) else null


## What a fine or a grand prop wears: glints spread over its edge, and a grand one's ring.
func _dress(shown: Shown) -> FxQuest.Dressing:
	var dressing := FxQuest.Dressing.new()
	dressing.position = shown.prop.spot()
	dressing.shape = shown.prop.shape()
	var gold: bool = shown.grade == QuestDef.Size.GRAND
	dressing.ringed = gold
	dressing.colour = Deepglow.colour(&"gold" if gold else &"bone")
	dressing.hot = Deepglow.colour(&"gold_hot" if gold else &"white")
	_rng.seed = hash([&"quest_reveal", shown.key.x, shown.key.y])
	var rows: int = dressing.shape.size()
	var count: int = GLINTS[shown.grade]
	for i: int in count:
		var row: int = mini(floori((i + _rng.randf()) * rows / count), rows - 1)
		var runs: PackedVector2Array = dressing.shape[row]
		if runs.is_empty():
			continue
		var x: float = runs[0].x if i % 2 == 0 else runs[runs.size() - 1].y - 1.0
		dressing.spots.append(Vector2(x, -row - 1.0))
	return dressing if _world.fx.add(dressing, BUDGET) else null


## The colours of [param shown]'s light: a grand quest's is gold, any other's its prop's own.
func _tone(shown: Shown) -> DeepglowTone:
	if shown.grade != QuestDef.Size.GRAND:
		return shown.prop.looks.glint_tone()
	var gold := DeepglowTone.new()
	gold.colour = Deepglow.colour(&"gold")
	gold.hot = Deepglow.colour(&"gold_hot")
	gold.dim = Deepglow.colour(&"gold_dim")
	return gold


# --- The stir ------------------------------------------------------------------


## Moves [param shown]'s stir on by [param delta] seconds; over once its time is, or once the walk
## to it is.
func _stir(shown: Shown, delta: float) -> void:
	shown.stir += delta
	if shown.stir >= STIR_SECONDS or _simulation.expedition.work.found() != shown.key:
		_still(shown)
		return
	var prop: QuestProp = shown.prop
	match prop.looks.quest:
		&"locked_chest":
			prop.shift(_step_of(shown.stir, RATTLES, RATTLE_STEP, RATTLE))
			if shown.told == 0 and shown.stir >= LID_GLINT.x:
				shown.told = 1
				_run_along(shown, prop.shape().size() - 1 - LID_ROW, LID_GLINT.y)
		&"stuck_door":
			prop.shift(_step_of(shown.stir, THUMPS, THUMP_STEP, THUMP))
			if shown.told < THUMPS.size() and shown.stir >= THUMPS[shown.told]:
				shown.told += 1
				_shake_dust(shown)
		&"rune_stone":
			var moment: int = _last_before(shown.stir, RUNES_AT)
			prop.light_runes(RUNES_LIT[moment] if moment >= 0 else 0)
		&"tripwire":
			if shown.told == 0 and shown.stir >= WIRE_GLINT.x:
				shown.told = 1
				_run_along(shown, WIRE_ROW, WIRE_GLINT.y)
		&"hurt_wanderer":
			var moment: int = _last_before(shown.stir, WAVE_AT)
			if moment >= 0:
				prop.show_part(WAVE[moment])
				if shown.told <= moment:
					shown.told = moment + 1
					_streak(shown, WAVE[moment])


## Ends [param shown]'s stir: the prop stands as it waits.
func _still(shown: Shown) -> void:
	if shown.stir < 0.0:
		return
	shown.stir = -1.0
	shown.prop.stirring = false
	if is_instance_valid(shown.prop.sprite):
		shown.prop.shift(Vector2.ZERO)
		shown.prop.light_runes(0)
		shown.prop.show_part(QuestLooks.WAITING[shown.prop.looks.quest])


## Where a prop is put [param time] seconds into its stir, with a jolt of [param steps] lasting
## [param seconds] each begun at each of [param starts].
static func _step_of(
	time: float, starts: Array[float], seconds: float, steps: Array[Vector2]
) -> Vector2:
	for start: float in starts:
		var step: int = floori((time - start) / seconds)
		if step >= 0 and step < steps.size():
			return steps[step]
	return Vector2.ZERO


## The last of [param moments] at or before [param time], or -1.
static func _last_before(time: float, moments: Array[float]) -> int:
	var last: int = -1
	for moment: float in moments:
		if moment > time:
			break
		last += 1
	return last


## A glint runs from one end to the other of the prop's pixels [param row] rows up, in
## [param seconds].
func _run_along(shown: Shown, row: int, seconds: float) -> void:
	var shape: Array[PackedVector2Array] = shown.prop.shape()
	if row < 0 or row >= shape.size() or shape[row].is_empty():
		return
	var run := FxQuest.Run.new()
	run.position = shown.prop.spot()
	run.from = Vector2(shape[row][0].x, -row - 1.0)
	run.to = Vector2(shape[row][shape[row].size() - 1].y - 1.0, -row - 1.0)
	run.life = seconds
	run.colour = shown.prop.looks.glint_tone().hot
	_world.fx.add(run, BUDGET)


## A streak of light follows the wanderer's hand to where [param part] has it.
func _streak(shown: Shown, part: StringName) -> void:
	if part != &"wave_0" and part != &"wave_1":
		return
	var up: bool = part == &"wave_1"
	var side := Vector2(-1 if shown.prop.looks.mirrored else 1, 1)
	var run := FxQuest.Run.new()
	run.position = shown.prop.spot()
	run.from = (HAND_LOW if up else HAND_HIGH) * side
	run.to = (HAND_HIGH if up else HAND_LOW) * side
	run.life = WAVE_AT[2] - WAVE_AT[1]
	run.colour = shown.prop.looks.glint_tone().hot
	_world.fx.add(run, BUDGET)


## Dust falls from the top of a door thumped from behind.
func _shake_dust(shown: Shown) -> void:
	var light: DeepglowTone = shown.prop.looks.glint_tone()
	var feet: Vector2 = shown.prop.spot()
	var shape: Array[PackedVector2Array] = shown.prop.shape()
	var runs: PackedVector2Array = shape[shape.size() - 1]
	for i: int in DUST:
		var mote := FxParticle.new()
		mote.name = "RevealDust"
		mote.kind = &"reveal_dust"
		if not _world.fx.add(mote, &"quest"):
			return
		mote.color = light.hot if i % 3 == 0 else light.colour
		mote.size = 1 + mini(i % 3, 1)
		mote.gravity = DUST_GRAVITY
		mote.velocity = Vector2(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-6.0, 34.0))
		mote.life = _rng.randf_range(0.5, 0.8)
		mote.floor_y = feet.y
		mote.bounce = 0.0
		var x: float = _rng.randf_range(runs[0].x, runs[runs.size() - 1].y)
		mote.start((feet + Vector2(x, -shape.size())).round())
