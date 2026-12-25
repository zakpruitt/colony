class_name CampTalk
extends Control
## The heroes at the camp's fire talking ([CampScene]): now and then one of them says a line of
## [CampTalkDef] in the game's speech bubble ([SpeechBubble]) over its head, and another may
## answer it.
##
## A line comes [constant GAP] seconds after the last began, drawn from the view's own stream
## ([member rng]), never the simulation's, and so are the speaker and the line. The speaker is
## one of the heroes standing at the fire (a hero out gathering stands nowhere); the line fits
## its class and what is true now ([enum CampTalkDef.When]), is never the line said last, and is
## one of a [code]when[/code] other than [code]ANY[/code] [constant SPECIAL_SHARE] of the time
## whenever one fits. A line with a reply is said only with another hero at the fire, who
## answers [constant REPLY_AFTER] seconds after the line clears. A bubble holds as long as the
## world's do ([method SpeechBubbles.hold_for]).
##
## A tale ([CampTales]) comes first: one starting hushes the talk, and the talk waits until
## [constant AFTER_TALE] seconds after the last tale cleared. Only [method advance] moves it, and
## the scene calls it only while the Camp is open; as the Camp opens ([method opened]) nothing
## is said for [constant OPEN_HUSH] seconds. Like the tales it stands inside the scene, which
## clips it, its bubble placed at its hero's seat as the scene stands it every frame it shows, so
## it moves with the pan; while that seat is out of view the bubble is hidden and its time runs on.
## Between lines a frame only counts down.

## Seconds from one line's start to the next, least and most.
const GAP: Vector2 = Vector2(14.0, 22.0)
## Seconds after the Camp opens that nothing is said.
const OPEN_HUSH: float = 4.0
## Seconds after a tale clears before the talk goes on.
const AFTER_TALE: float = 6.0
## Seconds after a line clears that its reply begins.
const REPLY_AFTER: float = 1.0
## The share of lines with a [code]when[/code] other than [code]ANY[/code], while one fits.
const SPECIAL_SHARE: float = 2.0 / 3.0
## Seconds of play after a wipe that the camp still talks of it.
const WIPE_TALK_SECONDS: float = 60.0
## What the view's stream is seeded from, with the tick the scene was made on.
const SEED: int = 7331

## The one bubble, shown and hidden again.
var bubble: SpeechBubble
## The view's own stream: the gaps, the speakers and the lines.
var rng := RandomNumberGenerator.new()
## The id of the line said last; how many lines and replies were begun; how many times
## [method advance] was called.
var last_said: StringName = &""
var said: int = 0
var advances: int = 0
## Seconds until the next line may begin.
var next_in: float = 0.0

var _simulation: Simulation
var _scene: CampScene
## Every line, made once.
var _lines: Array[CampTalkDef] = []
## The tick of the last wipe heard, or -1 with none.
var _wiped_tick: int = -1
## Seconds since a tale last showed.
var _since_tale: float = INF
## The seat the bubble stands over, or -1 while none shows.
var _seat: int = -1
## UI pixels from the speaker's feet up to its bubble's tip.
var _rise: float = 0.0
## A reply waiting to be said, the seat whose line it answers, and the seconds until it begins
## once that line has cleared.
var _reply: String = ""
var _reply_to: int = -1
var _reply_in: float = 0.0


func _init() -> void:
	name = "Talk"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once: the heroes of [param simulation] talk in [param scene].
func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	rng.seed = hash([SEED, simulation.tick if simulation != null else 0])
	for id: StringName in Content.camp_talk_ids():
		_lines.append(Content.camp_talk(id))
	bubble = SpeechBubble.new()
	bubble.two_lines = true
	bubble.visible = false
	add_child(bubble)
	next_in = _gap()


## The Camp opens: whatever was said is gone, and nothing is said for [constant OPEN_HUSH].
func opened() -> void:
	_hush()
	_reply = ""
	next_in = maxf(next_in, OPEN_HUSH)


## The party was beaten on tick [param tick]: the camp talks of it for
## [constant WIPE_TALK_SECONDS] of play. The Camp window's listener tells it, open or not.
func wiped_at(tick: int) -> void:
	_wiped_tick = tick


## Moves the talk on by [param delta] seconds.
func advance(delta: float) -> void:
	advances += 1
	next_in -= delta
	if _scene.tales.speaking >= 0:
		_since_tale = 0.0
		if _seat >= 0 or _reply != "":
			_hush()
			_reply = ""
		return
	_since_tale += delta
	if _seat >= 0:
		if bubble.advance(delta):
			_place()
			return
		_hush()
		if _reply != "":
			return
	if _reply != "":
		_reply_in -= delta
		if _reply_in <= 0.0:
			_answer()
		return
	if next_in > 0.0 or _since_tale < AFTER_TALE:
		return
	_speak()


## Says [param text] over seat [param seat] now, as the scene's own talk would. For tests.
func say(seat: int, text: String) -> void:
	_reply = ""
	_show(seat, text)


## The line showing and the seat it stands over; "" and -1 with none.
func line_showing() -> String:
	return bubble.text if _seat >= 0 else ""


func speaker() -> int:
	return _seat


## Seconds until the next line, drawn.
func _gap() -> float:
	return rng.randf_range(GAP.x, GAP.y)


## A hero at the fire says a line that fits it, if any does.
func _speak() -> void:
	next_in = _gap()
	var seats: Array[int] = _seats_at_fire()
	if seats.is_empty():
		return
	var seat: int = seats[rng.randi_range(0, seats.size() - 1)]
	var line: CampTalkDef = _choose(_scene.hero_at(seat).class_id, seats.size() > 1)
	if line == null:
		return
	last_said = line.id
	_show(seat, line.words)
	if line.reply != "":
		_reply = line.reply
		_reply_to = seat
		_reply_in = REPLY_AFTER


## Another hero at the fire answers the line said; with none left there, nobody does.
func _answer() -> void:
	var text: String = _reply
	_reply = ""
	var seats: Array[int] = _seats_at_fire()
	seats.erase(_reply_to)
	if seats.is_empty():
		return
	_show(seats[rng.randi_range(0, seats.size() - 1)], text)


## A line a hero of [param hero_class] may say now, never the one said last, with a reply only
## when [param others] stand at the fire to answer; null when none fits.
func _choose(hero_class: StringName, others: bool) -> CampTalkDef:
	var now: Array[bool] = _true_now()
	var special: Array[CampTalkDef] = []
	var plain: Array[CampTalkDef] = []
	for line: CampTalkDef in _lines:
		if line.id == last_said or not line.fits_class(hero_class):
			continue
		if line.reply != "" and not others:
			continue
		if line.when == CampTalkDef.When.ANY:
			plain.append(line)
		elif now[line.when]:
			special.append(line)
	var pool: Array[CampTalkDef] = plain
	if not special.is_empty() and (plain.is_empty() or rng.randf() < SPECIAL_SHARE):
		pool = special
	if pool.is_empty():
		return null
	return pool[rng.randi_range(0, pool.size() - 1)]


## For each [enum CampTalkDef.When], in its order, whether it is true now.
func _true_now() -> Array[bool]:
	var now: Array[bool] = []
	now.resize(CampTalkDef.When.size())
	now.fill(false)
	now[CampTalkDef.When.ANY] = true
	if _simulation == null:
		return now
	var run: Expedition = _simulation.expedition
	var fought: Vector2i = run.chambers.fought
	now[CampTalkDef.When.GUARDIAN] = (
		run.state == Expedition.State.FIGHTING
		and fought.y >= 0
		and ChamberRules.is_guardians(run.labyrinth, Content.area(run.area), fought.x, fought.y)
	)
	now[CampTalkDef.When.WIPED] = (
		_wiped_tick >= 0
		and _simulation.tick - _wiped_tick <= Combatant.seconds_to_ticks(WIPE_TALK_SECONDS)
	)
	now[CampTalkDef.When.RESTING] = run.state == Expedition.State.RESTING
	now[CampTalkDef.When.DEEPEST] = (
		run.state != Expedition.State.JOURNEYING and run.depth >= run.deepest_depth
	)
	for hero: Hero in _simulation.party.bench:
		if _simulation.gathering.state_of(hero.id) == Gathering.State.OUT:
			now[CampTalkDef.When.SOMEONE_OUT] = true
	for id: StringName in Content.workshop_ids():
		if _simulation.works.held(id) > 0:
			now[CampTalkDef.When.WORKING] = true
	for id: StringName in _simulation.pets.found():
		if id != _simulation.pets.fielded:
			now[CampTalkDef.When.PET_AT_CAMP] = true
	return now


## The seats whose heroes stand at the fire.
func _seats_at_fire() -> Array[int]:
	var seats: Array[int] = []
	for seat: int in mini(_scene.seated.size(), _scene.figures.size()):
		if _scene.figures[seat] != null:
			seats.append(seat)
	return seats


## Shows [param text] over seat [param seat] for a bubble's usual hold.
func _show(seat: int, text: String) -> void:
	var figure: CharacterSprite = _scene.figures[seat] if seat < _scene.figures.size() else null
	if figure != null:
		var head: float = SpriteBounds.body_rect(figure, Vector2.ZERO).position.y
		_rise = head * CampScene.SCALE - CampTales.HEAD_GAP
	else:
		_rise = -CampScene.FIGURE_BOX.y * CampScene.SCALE
	_seat = seat
	said += 1
	bubble.start(seat, text, SpeechBubbles.hold_for(text, 0.0))
	_place()


## Stands the bubble over its speaker at the pan now, inside the scene; hides it while the
## speaker is out of view. [method SpeechBubble.advance] shows it again each frame.
func _place() -> void:
	if _seat < 0 or _seat >= _scene.figures.size() or _scene.figures[_seat] == null:
		_hush()
		return
	var feet: Vector2 = _scene.place_of(CampScene.SEAT_SPOTS[_seat])
	bubble.place(feet + Vector2(0.0, _rise), _scene.size)
	if not CampTales.in_view(_scene, feet):
		bubble.visible = false


func _hush() -> void:
	_seat = -1
	if bubble != null:
		bubble.visible = false
