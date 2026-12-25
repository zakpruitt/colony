class_name BoardTab
extends VBoxContainer
## The board's part of the Camp window's Requests tab: the camp's notice board
## ([Requests]). While the board is shut it
## shows what it will do ([member coming]) over [constant SHUT_LINE], in [code]soft[/code]; open,
## it shows [constant Requests.PLACES] notes side by side ([BoardNote]), one a place, in order.
##
## A note's [code]Hand in[/code] asks [method Requests.hand_in]; its [code]Skip[/code],
## armed, asks [method Requests.dismiss]. A note changes on the event ([method hear]), not on the
## click. A hand-in heard fresh bursts its note through [member moment] and floats the gold paid
## up from it.
##
## The notes are worded only on something that can move them: one of the board's four events
## heard, the tab shown ([method shown]), or a bar's number or an empty place's minute changed.
## Those numbers are read at most every [constant READ_EVERY] seconds while the tab shows
## ([method refresh], called by the Camp then), and never while it does not.

## The sentence of a shut board.
const SHUT_LINE: String = "Beat an area's guardian and the Camp will have work for the party."
## What the shut board will do.
const SAYS: String = (
	"Three requests at a time from the colony," + " paid in gold and in what the works make."
)
## UI pixels between two notes.
const NOTE_GAP: int = 12
## The fewest seconds between two reads of the notes' numbers.
const READ_EVERY: float = 0.1

## The notes, by place.
var notes: Array[BoardNote] = []
## The shut board's sentence.
var shut_label: Label
## What the board will do, while it is shut.
var coming: ComingCard
## Marks a hand-in. Given by the Camp; null for none.
var moment: UiMoment
## How many times a note was worded, and the notes' numbers read: still frames add none.
var worded: int = 0
var reads: int = 0

var _simulation: Simulation
var _world: World
var _row: HBoxContainer
## True when every note is worded again on the next refresh: an event heard, the tab shown.
var _stale: bool = true
## Seconds since the numbers were read, while the tab shows.
var _since_read: float = 0.0
## Whether the board showed open when last refreshed (-1 before the first).
var _open_shown: int = -1
## What each note's numbers were when it was last worded.
var _seen: Array[ShownValues] = []


func _init() -> void:
	name = "BoardTab"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 6)


## Call once: the tab shows [param simulation]'s board; an event is fresh by [param world]'s clock
## (null: every one is).
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	_world = world
	var looks: Array[Texture2D] = ComingCard.looks_of(
		CampBoard.SHEET, [&"board", &"paper_0", &"paper_1"]
	)
	coming = ComingCard.new(looks, "The notice board", SAYS)
	add_child(coming)
	shut_label = WindowText.label("ShutLine", SHUT_LINE, UiColours.SOFT)
	add_child(shut_label)
	_row = HBoxContainer.new()
	_row.name = "Notes"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override(&"separation", NOTE_GAP)
	add_child(_row)
	var each: float = floorf((ShopWindow.WIDE - NOTE_GAP * (Requests.PLACES - 1)) / Requests.PLACES)
	for place: int in Requests.PLACES:
		# A plain holder, not a container, between the row and each note: a burst connects to its
		# control's container, and two notes bursting in one row would connect it twice.
		var holder := Control.new()
		holder.name = "Place%d" % place
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row.add_child(holder)
		var note := BoardNote.new()
		holder.add_child(note)
		note.setup(place, each)
		note.minimum_size_changed.connect(_hold.bind(note))
		holder.resized.connect(_fill.bind(note))
		_hold(note)
		note.clicked.connect(_on_clicked.bind(place))
		notes.append(note)
		_seen.append(ShownValues.new())
	fit_width(ShopWindow.WIDE)


## Gives each note's button its tip: the take-down's, while it is one.
func add_tips(tips: UiTip) -> void:
	for note: BoardNote in notes:
		tips.attach(note.button, _button_tip.bind(note))


## Lays the tab out across [param width] UI pixels.
func fit_width(width: float) -> void:
	if custom_minimum_size.x != width:
		custom_minimum_size.x = width


## The tab is shown: every note is worded on the next refresh, and an armed button forgotten.
func shown() -> void:
	_stale = true
	for note: BoardNote in notes:
		note.stop()


## Brings the notes up to date with the board. Called every frame the tab shows; it words only
## what may have changed.
func refresh() -> void:
	if _simulation == null:
		return
	var requests: Requests = _simulation.requests
	var open: int = 1 if requests.is_open() else 0
	if open != _open_shown:
		_open_shown = open
		shut_label.visible = open == 0
		coming.visible = open == 0
		_row.visible = open == 1
		_stale = true
	if open == 0:
		return
	if _stale:
		_stale = false
		_since_read = 0.0
		reads += 1
		for place: int in notes.size():
			_numbers_changed(place)
			_word(place)
		return
	if _since_read < READ_EVERY:
		return
	_since_read = 0.0
	reads += 1
	for place: int in notes.size():
		if _numbers_changed(place):
			_word(place)


## Runs the notes' arms and rises, and the clock of the reads, on by [param delta] seconds while
## the tab shows; nothing while it does not.
func advance(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_since_read += delta
	for note: BoardNote in notes:
		note.advance(delta)


## Hears one of the board's events, as the Camp passes it on: the notes are worded again, and a
## hand-in heard fresh while the tab shows bursts its note and floats the gold up.
func hear(event: SimEvent) -> void:
	_stale = true
	if event.kind != SimEvent.Kind.REQUEST_PAID:
		return
	if event.source_id < 0 or event.source_id >= notes.size():
		return
	if not is_visible_in_tree() or (_world != null and not _world.may_animate(event)):
		return
	var note: BoardNote = notes[event.source_id]
	note.start_rise(event.amount)
	if moment != null:
		moment.burst(note, event)


## True for one of the board's four events.
static func hears(kind: SimEvent.Kind) -> bool:
	return (
		kind == SimEvent.Kind.REQUEST_POSTED
		or kind == SimEvent.Kind.REQUEST_DONE
		or kind == SimEvent.Kind.REQUEST_PAID
		or kind == SimEvent.Kind.REQUEST_DISMISSED
	)


## True for an event after which what a request pays may read otherwise: an upgrade bought, a
## draught poured or run out.
static func moves_pay(kind: SimEvent.Kind) -> bool:
	return (
		kind == SimEvent.Kind.UPGRADE_BOUGHT
		or kind == SimEvent.Kind.DRAUGHT_POURED
		or kind == SimEvent.Kind.DRAUGHT_SPENT
	)


## What a request pays may have moved: every note is worded again on the next refresh.
func pay_moved() -> void:
	_stale = true


## How many requests are done and wait to be handed in.
func waiting() -> int:
	return _simulation.requests.waiting() if _simulation != null else 0


## True when what place [param place] shows has moved since it was worded: its request, how far
## it is, what its gold follows (the open areas' safe stages, its area's mastery), or the minute
## an empty place waits to.
func _numbers_changed(place: int) -> bool:
	var requests: Requests = _simulation.requests
	var run: Expedition = _simulation.expedition
	var seen: ShownValues = _seen[place]
	seen.begin()
	seen.see(requests.request_at(place))
	seen.see(requests.progress_at(place))
	# What its gold is worked out from, not the gold, which is asked only as the note is worded.
	for area: StringName in Content.area_ids():
		if run.travel.is_open(area):
			seen.see(run.travel.progress_of(area).x)
	seen.see(run.mastery.rank(requests.area_at(place)))
	seen.see(UiFormat.minutes_up(GamePace.real_of_ticks(requests.wait_at(place))))
	return seen.changed()


## Words the note of [param place] as the board has it now.
func _word(place: int) -> void:
	worded += 1
	var requests: Requests = _simulation.requests
	var note: BoardNote = notes[place]
	var id: StringName = requests.request_at(place)
	if id == &"":
		note.show_empty(GamePace.real_of_ticks(requests.wait_at(place)))
		return
	note.show_request(
		Content.request(id),
		requests.area_at(place),
		requests.progress_at(place),
		requests.done_at(place),
		requests.gold_at(place)
	)


## Keeps [param note]'s holder as large as the note needs.
func _hold(note: BoardNote) -> void:
	var holder: Control = note.get_parent() as Control
	var least: Vector2 = note.get_combined_minimum_size()
	if holder.custom_minimum_size != least:
		holder.custom_minimum_size = least


## Gives [param note] the whole of its holder, which the row makes as tall as the tallest note.
func _fill(note: BoardNote) -> void:
	var holder: Control = note.get_parent() as Control
	if note.size != holder.size:
		note.position = Vector2.ZERO
		note.size = holder.size


func _on_clicked(place: int) -> void:
	var note: BoardNote = notes[place]
	if note.empty or _simulation == null:
		return
	if note.done:
		_simulation.requests.hand_in(place)
	elif note.is_armed():
		note.disarm()
		_simulation.requests.dismiss(place)
	else:
		note.arm()


func _button_tip(note: BoardNote) -> String:
	return "" if note.done or note.empty else RequestWords.take_down_tip()
