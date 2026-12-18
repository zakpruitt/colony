class_name BardDrawer
extends ClassDrawer
## The looks of the Bard's abilities: waves and bars, arcs of sound, notes and a staff of wavy
## lines. Each ability's look is a [BardLook] of its own ([BardBallad], [BardCrescendo],
## [BardEarworm], [BardBassline]), which this hands the ability's events and acts to; here is
## what the four share: where a fighter's head and middle are, the notes ([BardNotes], a pool
## kept from the drawer's making) and the drawer's randomness.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached (and where each stood, so a look can draw over one the
## landing killed) and the Bard's own shots due, and hands each on as the sync settles
## ([method advance]) or the fight ends ([method fight_over]), whichever is first. A fight's end
## ends what waits on it, but what is under way plays out (a wave, a burst, a halo, notes).

## Where the Bard's instrument is from its feet, toward its facing and up.
const INSTRUMENT: Vector2 = Vector2(6, -13)

## The notes flying.
var _notes := BardNotes.new()
## How many later landings that reached someone have been handed to the looks.
var _handed: int = 0


func _init() -> void:
	_book_asks_middles = true
	add_look(BardBallad.ID, BardBallad.new(self))
	add_look(BardCrescendo.ID, BardCrescendo.new(self))
	add_look(BardEarworm.ID, BardEarworm.new(self))
	add_look(BardBassline.ID, BardBassline.new(self))


func _draw_act(act: Act) -> void:
	super(act)
	BardLook.Pulse.show(self, act)


func class_id() -> StringName:
	return &"bard"


## Ages the notes too.
func advance(delta: float, catching_up: bool) -> void:
	super(delta, catching_up)
	if not catching_up and _notes.count() > 0:
		_notes.advance(delta * GamePace.RATE)
		_redraw()  # once more as the last goes, to clear


## Ends the notes too.
func clear() -> void:
	if _notes.count() > 0:
		_notes.clear()
		_redraw()
	super()


# --- For the looks ------------------------------------------------------------


## The notes flying, a pool kept from the drawer's making.
func notes() -> BardNotes:
	return _notes


## How many later landings that reached someone have been drawn since the drawer was made.
func landings_drawn() -> int:
	return _handed


## Where the instrument of a Bard standing at [param feet], facing [param facing], is.
static func instrument(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(INSTRUMENT.x * facing, INSTRUMENT.y)


# --- Inside -------------------------------------------------------------------


func _draw() -> void:
	super()
	_notes.draw(self)


## Counts the landing handed to its look.
func _hand_on(landing: SimEvent, effect: AbilityEffect) -> void:
	super(landing, effect)
	_handed += 1
