class_name ShellbackCompanion
extends HeroCompanion
## What moves of itself on the Shellback.

var stalks := PixelInk.new()
var foot := PixelInk.new()
var slime := PixelInk.new()


func eye_at(_index: int) -> Vector2:
	return Vector2.ZERO


func eye_out(_index: int) -> float:
	return 0.0
