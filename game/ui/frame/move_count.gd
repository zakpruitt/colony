class_name MoveCount
extends RefCounted
## A guardian's move being wound up, for the [BossBarView]: its name, and how much of the wind-up
## has gone by. It reads the fight each frame ([method follow]). When the wind-up ends the count
## either flashes, full, as the move lands, or empties from where it had got to if the move was
## lost, and is over.

## Seconds of the flash as the move lands, and the count takes to empty when it is lost.
const FLASH_SECONDS: float = 0.14
const EMPTY_SECONDS: float = 0.2

var _guardian: Combatant
var _ability: AbilityDef
## How often the guardian had landed the move before this wind-up.
var _uses: int = 0
var _share: float = 0.0
## Seconds since it landed or was lost, below 0 while the wind-up runs; which it was; and the
## share it was lost at.
var _ending: float = -1.0
var _landed: bool = false
var _held: float = 0.0


## Reads [param guardian] (null when no guardian fights) in [param battle], [param delta] seconds
## after the last time.
func follow(battle: Battle, guardian: Combatant, delta: float) -> void:
	if guardian != null and _winds_up(guardian):
		if _ability == null or _ending >= 0.0 or guardian != _guardian:
			_guardian = guardian
			_ability = guardian.pending_action
			_uses = guardian.uses.get(_ability.id, 0)
			_ending = -1.0
			_share = 0.0
		_run(battle, delta)
		return
	if _ability == null:
		return
	if _ending >= 0.0:
		_ending += delta
	else:
		_ending = 0.0
		_landed = _guardian.uses.get(_ability.id, 0) > _uses
		_held = _share
	if _ending >= (FLASH_SECONDS if _landed else EMPTY_SECONDS):
		forget()
		return
	_share = 1.0 if _landed else _held * (1.0 - _ending / EMPTY_SECONDS)


## Nothing is counted any more.
func forget() -> void:
	_ability = null
	_guardian = null
	_ending = -1.0
	_share = 0.0


## True while there is a move to show: wound up, landing or being lost.
func is_showing() -> bool:
	return _ability != null


## True in the flash as the move lands.
func is_flashing() -> bool:
	return _ability != null and _ending >= 0.0 and _landed


## True while the wind-up runs.
func is_running() -> bool:
	return _ability != null and _ending < 0.0


## The move's name, "" with none.
func move_name() -> String:
	return _ability.display_name if _ability != null else ""


## How full the count is, 0 to 1.
func share() -> float:
	return _share


static func _winds_up(guardian: Combatant) -> bool:
	return guardian.state == Combatant.State.WINDUP and guardian.pending_action != null


## The share is the ticks gone by, moving on between two ticks with the time.
func _run(battle: Battle, delta: float) -> void:
	var ticks: float = maxf(Combatant.seconds_to_ticks(_ability.windup), 1.0)
	var gone: float = 1.0 - (_guardian.strike_tick - battle.tick) / ticks
	var on: float = _share + delta / GamePace.real_of_ticks(1) / ticks
	_share = clampf(clampf(on, gone, gone + 1.0 / ticks), 0.0, 1.0)
