class_name AwayReport
extends RefCounted
## What the party did while the game was closed or asleep: filled in by an [AwayReplay] and
## shown to the player by an [AwayWindow].

## How long the game was away, in real seconds: each time away at most the simulation's cap
## ([method Simulation.away_cap_seconds]).
var seconds: float
## Gold the party earned.
var gold_gained: int
## Each resource the party gathered, by id: drops and quests, before any was
## spent.
var resources_gained: Dictionary[StringName, int] = {}
## The resources the party gathered for the first time while away, in the order it did: the
## journal, which did not see them, notes no first for them.
var resources_first: Array[StringName] = []
## Levels each hero gained, by hero id.
var levels_gained: Dictionary[int, int] = {}
## The depth the party was at when the save loaded, and when the replay ended.
var depth_before: int
var depth_after: int
## The area those depths are stages of, before and after.
var area_before: StringName
var area_after: StringName
## Monsters slain: monster deaths, not gains of gold.
var kills: int
## Champions slain ([Champions]), counted among [member kills] too.
var champions_slain: int
## Times the whole party fell, and how many of those were fights lost to the time limit.
var wipes: int
var wipes_out_of_time: int
## Camp upgrades auto-buy bought.
var upgrades_bought: int
## Guardians slain, and the monster def id of the deepest one, or &"".
var guardians_slain: int
var deepest_guardian: StringName
## Quests done and walked past for want of a microskill.
var quests_done: int
var quests_missed: int
## How many of those done were fine and how many grand ([enum QuestDef.Size]).
var quests_fine: int
var quests_grand: int
## The best single quest done: (its place in [method Content.quest_ids], its size, the gold or the
## XP each hero was given); the place is -1 when none was.
var best_find: Vector3i = Vector3i(-1, 0, 0)
## Each rank a skill reached, in order: (its place in [method Content.microskill_ids], the rank).
var skill_ranks: Array[Vector2i] = []
## The microskill the missed quests needed most often, or &"" when nothing was missed.
var most_needed_microskill: StringName
## Caches opened on side paths (what they paid is in the gold, the resources and the levels).
var caches_opened: int
## The kind of gate passed most often with nobody able to open it, a [GateDef] id, and how many
## times; &"" and 0 when none was.
var most_sealed_gate: StringName
var gates_sealed: int
## Each microskill learned, in order: (hero id, position in [method Content.microskill_ids]).
var microskills_learned: Array[Vector2i] = []
## The rank each area's mastery reached, by id: only the areas that gained one.
var mastery_ranks: Dictionary[StringName, int] = {}
## Each pet found, in order: (its place in [method Content.pet_ids], the place of the kind of
## monster that dropped it in [method Content.monster_ids]).
var pets_found: Array[Vector2i] = []
## Gathering trips that ended.
var trips_ended: int
## Each find a trip that ended brought, in order: the places in [method Content.hero_class_ids],
## [method Content.find_ids] and [method Content.area_ids] of its hero's class, the find and the
## trip's area.
var finds: Array[Vector3i] = []
## Each workshop that made something, by id: the batches it made, and the material they came to.
var batches_made: Dictionary[StringName, int] = {}
var material_made: Dictionary[StringName, int] = {}
## The workshops that could be built when the replay ended, in [method Content.workshop_ids]
## order.
var buildable_workshops: Array[StringName] = []
## What waited at the camp when the replay ended: each built workshop standing idle that could
## take a batch, in [method Content.workshop_ids] order, and each great work whose next stage
## could be paid, by id, the place of that stage.
var idle_workshops: Array[StringName] = []
var stages_payable: Dictionary[StringName, int] = {}
## Each draught that ran out, in order, by id.
var draughts_spent: Array[StringName] = []
## True when, as the replay ended, none ran and the store paid for one
## ([method DraughtWords.waits]).
var draught_waits: bool = false
## True when the trader was at the camp as the replay ended.
var trader_here: bool = false
## Talent points the party had not spent as the replay ended.
var talent_points: int
## Requests of the notice board done ([constant SimEvent.Kind.REQUEST_DONE]).
var requests_done: int
