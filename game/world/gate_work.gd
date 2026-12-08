class_name GateWork
extends RefCounted
## The gate the party is working at, as [SideProps] shows it ([member SideProps.worked]): where
## it stands, the side its opener works from, how tall it is and the microskill that opens it.
## [QuestProps] asks it to stand the opener by the gate and to show the bar over it.

var _simulation: Simulation
var _sides: SideProps


func _init(simulation: Simulation, sides: SideProps) -> void:
	_simulation = simulation
	_sides = sides


## Where the gate the party is working at stands, or [constant Vector2.INF] while it works at
## none.
func spot() -> Vector2:
	var run: Expedition = _simulation.expedition
	if run.side_path < 0 or run.work.worker_id() < 0:
		return Vector2.INF
	return SideProps.gate_spot_in(_simulation.labyrinth, run.depth, run.side_path)


## The way from the worker to the gate it works at, 1 right or -1 left: it stands on the side
## the party came from, where the heroes behind it still are.
func side() -> int:
	var run: Expedition = _simulation.expedition
	var heroes: Array[Hero] = _simulation.party.heroes
	if run.side_path < 0 or heroes.is_empty():
		return PartyPlaces.world_facing(run)
	var path: SidePath = _simulation.labyrinth.level(run.depth).side_paths[run.side_path]
	var gate_x: float = path.course.point_at(path.gate_at).x
	var behind: float = run.hero_position(heroes[heroes.size() - 1].id).x
	if is_equal_approx(behind, gate_x):
		return PartyPlaces.world_facing(run)
	return 1 if behind < gate_x else -1


## How tall the gate the party is working at is, in pixels; 0 with none.
func height() -> float:
	var run: Expedition = _simulation.expedition
	return SideProps.height_of(_sides.gate_at(run.depth, run.side_path).sprite)


## The name of the microskill that opens the gate the party is working at; "" with none.
func name() -> String:
	var run: Expedition = _simulation.expedition
	if run.side_path < 0:
		return ""
	var path: SidePath = _simulation.labyrinth.level(run.depth).side_paths[run.side_path]
	var def: GateDef = Content.gate(path.gate)
	var skill: MicroskillDef = Content.microskill(def.microskill) if def != null else null
	return skill.display_name if skill != null else ""
