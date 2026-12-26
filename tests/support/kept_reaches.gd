class_name KeptReaches
extends RefCounted
## What [SpriteBounds] has measured and has still to count, as it stood when this was made, for a
## test that clears it or measures more: [method give_back] in its after_each puts it as it was,
## for the tests after it.

var _reaches: Dictionary[String, float] = SpriteBounds._reaches.duplicate()
var _uncounted: Dictionary[String, bool] = SpriteBounds._uncounted.duplicate()
var _stand_ins: Dictionary[String, String] = SpriteBounds._stand_ins.duplicate()


func give_back() -> void:
	SpriteBounds.drop_unfinished()
	SpriteBounds._reaches.assign(_reaches)
	SpriteBounds._uncounted.assign(_uncounted)
	SpriteBounds._stand_ins.assign(_stand_ins)
