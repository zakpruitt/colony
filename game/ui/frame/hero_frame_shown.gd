class_name HeroFrameShown
extends RefCounted
## What a [HeroFrameView] shows now: its lines as eased, the health lost trailing behind, a
## glint, whether its hero is low, hit, down or levelling, and the colours its draw paints in.
## The view owns what eases, trails, flashes and glints and moves it on in
## [method HeroFrameView.refresh]; this reads it there, keeps no copy of it and builds no node.

var _view: HeroFrameView


## What [param view] shows.
func _init(view: HeroFrameView) -> void:
	_view = view


## The part of the icon sheet shown: the hero's class, or [code]skull[/code] while dead.
func icon_part() -> StringName:
	return _view._icon_part


## The health line's fraction as drawn this frame.
func shown_health() -> float:
	return _view._health.value


## Where the health lost ends along the line, from 0 to 1: at the fill when nothing trails.
func trail() -> float:
	if _view._dead or _view.recovering:
		return _view._bar_fraction()
	return maxf(_view._trail.value, _view._health.value)


## The health lost as painted behind the fill, in the frame's pixels: from the fill's end to the
## trail's, whole pixels as the line's own; no area when nothing trails.
func trail_rect() -> Rect2:
	var line: Rect2 = HeroFrameView.HEALTH_BAR
	var fill: float = _view._bar_fraction()
	var filled: float = roundf(line.size.x * fill)
	if fill > 0.0:
		filled = maxf(filled, 1.0)
	var behind: float = roundf(line.size.x * trail())
	if behind <= filled:
		return Rect2()
	return Rect2(line.position.x + filled, line.position.y, behind - filled, line.size.y)


## The colour of the health lost: the class's dim, or [code]faint[/code] for a class with no
## colour of its own.
func trail_colour() -> Color:
	if _view._tint == UiColours.BONE:
		return UiColours.colour(UiColours.FAINT)
	return UiColours.colour(StringName("%s_dim" % _view._tint))


## Where a glint is along the line's fill, from 0 to 1; below 0 while none crosses.
func glint() -> float:
	if _view._glint_age < 0.0:
		return -1.0
	return minf(_view._glint_age / UiBar.GLINT_SECONDS, 1.0)


## True while a living hero's health is at or under [constant HeroFrameView.LOW_AT]: the line
## and the number blink.
func is_low() -> bool:
	return not _view._dead and _view._health.value <= HeroFrameView.LOW_AT


## The health line's colour now: the class's at any health, dimmed in the dim half of a low
## hero's blink; [code]soft[/code] while the party recovers, [code]faint[/code] for a hero down.
func health_color() -> Color:
	if _view.recovering:
		return UiColours.colour(UiColours.SOFT)
	if _view._dead:
		return UiColours.colour(UiColours.FAINT)
	if is_low():
		return FramePiece.blinking(_view._tint, UiColours.MID)
	return UiColours.colour(_view._tint)


## The experience line's fraction as drawn this frame.
func shown_xp() -> float:
	return _view._xp.value


## Seconds of hit flash left; 0 when not flashing.
func flash() -> float:
	return _view._flash


## True while the hero is dead.
func is_dimmed() -> bool:
	return _view._dead


## Seconds left of a level's flash of the border; 0 when not flashing.
func level_pulse() -> float:
	return _view._level_flash


## Which third of a level's flash the border is in, 0 to 2 (one of
## [constant HeroFrameView.LEVEL_FLASH_COLOURS]); -1 when not flashing.
func level_flash_step() -> int:
	if _view._level_flash <= 0.0:
		return -1
	var gone: float = HeroFrameView.LEVEL_FLASH_SECONDS - _view._level_flash
	var third: float = HeroFrameView.LEVEL_FLASH_SECONDS / 3.0
	return clampi(int(gone / third), 0, 2)


## The colour of the frame's border now: white in a hit's flash, gold stepping down in a level's,
## grey for a hero down, the class's while the hero's window is open, else a panel's.
func edge_colour() -> Color:
	if _view._flash > 0.0:
		return UiColours.colour(UiColours.WHITE)
	var level: int = level_flash_step()
	if level >= 0:
		return UiColours.colour(HeroFrameView.LEVEL_FLASH_COLOURS[level])
	if _view._dead:
		return UiColours.colour(UiColours.FAINT)
	if _view.marked:
		return UiColours.colour(_view._tint)
	return UiColours.colour(UiColours.EDGE)


## The frame's fill: a panel's, whatever happens to the hero.
func fill_colour() -> Color:
	return UiColours.colour(UiColours.FILL)


## The fill of the portrait's box now (a hit flashes it white), or with [param border] its
## border: the class's colour over a panel's border, plain for a hero down.
func box_colour(border: bool = false) -> Color:
	if border:
		if _view._dead:
			return UiColours.colour(UiColours.EDGE)
		return UiColours.over(_view._tint, HeroFrameView.BOX_EDGE_SHARE, UiColours.EDGE)
	if _view._flash > 0.0:
		return UiColours.over(UiColours.WHITE, HeroFrameView.FLASH_SHARE, UiColours.MID)
	return UiColours.colour(UiColours.MID)
