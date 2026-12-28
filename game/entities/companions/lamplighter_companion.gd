class_name LamplighterCompanion
extends HeroCompanion
## The Lamplighter's moths, and its lamp's light.

const MOTHS: int = 3

var light := PixelInk.new()
var flame := PixelInk.new()


func moth_at(_index: int) -> Vector2:
	return Vector2.ZERO


func wings_up(_index: int) -> bool:
	return false
