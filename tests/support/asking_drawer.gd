class_name AskingDrawer
extends ClassDrawer
## A drawer in the Knight's place that does as a test says in every frame, where a look asks for
## what it borrows.

## Called in each frame, when it is set.
var asks: Callable = Callable()


func class_id() -> StringName:
	return &"knight"


func advance(delta: float, catching_up: bool) -> void:
	super(delta, catching_up)
	if asks.is_valid():
		asks.call()
