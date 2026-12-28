class_name SimEvent
extends RefCounted
## One thing that happened in the simulation, for the view to show.

enum Kind {
	ATTACK_STARTED,
	PROJECTILE_LAUNCHED,
	HIT,
	HEALED,
	DIED,
	# From here to ENCOUNTER_STARTED: kinds that not every expedition run produces (a command's
	# result, or a rarer moment).
	UPGRADE_BOUGHT,
	GUARDIAN_SLAIN,
	MICROSKILL_LEARNED,
	QUEST_STARTED,
	QUEST_DONE,
	QUEST_MISSED,
	TALENT_POINT_GAINED,
	TALENT_TAKEN,
	PARAGON_SPENT,
	TALENTS_RESET,
	ORDER_CHANGED,
	ABILITY_STARTED,
	ABILITY_USED,
	STATUS_BEGAN,
	STATUS_ENDED,
	MISSED,
	REVIVED,
	AREA_CHANGED,
	AREA_OPENED,
	RESOURCE_GAINED,
	GATE_STARTED,
	GATE_OPENED,
	GATE_SEALED,
	CACHE_OPENED,
	EFFECT_LAID,
	EFFECT_LANDED,
	ARTIFACT_FOUND,
	HERO_RECRUITED,
	HERO_FIELDED,
	ENCOUNTER_STARTED,
	ENCOUNTER_ENDED,
	XP_GAINED,
	GOLD_GAINED,
	LEVEL_UP,
	REST_STARTED,
	REST_ENDED,
	DEPTH_CHANGED,
	PARTY_WIPED,
	PARTY_REVIVED,
	STABLE_DEPTH_REACHED,
	TARGET_DEPTH_CHANGED,
	# The wardrobe's: a command's result, which no expedition run produces.
	COSMETIC_BOUGHT,
	COSMETIC_WORN,
	COSMETIC_TAKEN_OFF,
	WARY_BEGAN,
	WARY_ENDED,
	MASTERY_GAINED,
	PET_FOUND,
	PET_FIELDED,
	PET_ACTED,
	CHAMPION_MET,
	CHAMPION_SLAIN,
	TRIP_STARTED,
	TRIP_ENDED,
	TRIP_COLLECTED,
	WORKSHOP_BUILT,
	BATCH_QUEUED,
	BATCH_FIRED,
	GREAT_WORK_RAISED,
	TRIP_FIND,
	DRAUGHT_POURED,
	DRAUGHT_SPENT,
	REQUEST_POSTED,
	REQUEST_DONE,
	REQUEST_PAID,
	REQUEST_DISMISSED,
	TRADER_CAME,
	TRADER_LEFT,
	TRADE_DONE,
	SKILL_CHOSEN,
	QUEST_FOUND,
	SKILL_RANKED,
	FURY_ROSE,
	BLOW_WAITS,
}

var kind: Kind
var tick: int
var source_id: int = -1
var target_id: int = -1
## Damage or healing done; flight time in ticks for PROJECTILE_LAUNCHED;
## wind-up in ticks for ATTACK_STARTED. For the expedition's events: the chamber
## index (ENCOUNTER_STARTED, ENCOUNTER_ENDED), XP or gold gained, the new level
## (LEVEL_UP), or the depth (DEPTH_CHANGED, PARTY_REVIVED, STABLE_DEPTH_REACHED,
## TARGET_DEPTH_CHANGED). For PARTY_WIPED: what the monsters had left as the last hero fell, in
## thousandths of all they came with ([method LastWipe.left_of]); 0 for a wipe outside a fight.
## For UPGRADE_BOUGHT: the new rank, with [member source_id]
## the upgrade's position in [method Content.upgrade_ids]. For GUARDIAN_SLAIN: the depth,
## with [member source_id] the guardian's combatant id.
## For MICROSKILL_LEARNED: the hero's level, with [member source_id] the hero and
## [member target_id] the microskill's position in [method Content.microskill_ids].
## For SKILL_CHOSEN: 0, with [member source_id] the hero and [member target_id] the skill's
## position in [method Content.microskill_ids].
## For SKILL_RANKED: the new rank, with [member source_id] the hero who led the work and
## [member target_id] the skill's position in [method Content.microskill_ids].
## For QUEST_STARTED and QUEST_DONE: the work in ticks, or the gold or XP given,
## with [member source_id] the worker and [member target_id] the quest's position in
## [method Content.quest_ids]. For QUEST_MISSED: the needed microskill's position,
## with [member target_id] the quest's position. For QUEST_FOUND, as the party enters a quest's
## room: the needed microskill's position in [method Content.microskill_ids], with
## [member target_id] the quest's position. For the talent kinds, with [member source_id] the
## hero: TALENT_POINT_GAINED: the level that earned it; TALENT_TAKEN: the talent points left, with
## [member ability_id] the node; PARAGON_SPENT: the points now in the stat, with
## [member target_id] the stat's position in [method Content.training_ids]; TALENTS_RESET: the
## gold paid.
## For ORDER_CHANGED: the order's new value
## ([enum Expedition.Pace] or [enum Expedition.GuardianOrder]), with [member target_id] which order:
## [constant PartyOrders.PACE] (0) or [constant PartyOrders.GUARDIANS] (1).
## For the ability kinds, with [member source_id] the fighter and [member target_id] whom it is on:
## ABILITY_STARTED: the wind-up in ticks; ABILITY_USED: 0; STATUS_BEGAN: how many ticks it lasts;
## STATUS_ENDED: 0; MISSED: the damage absorbed by a shield (0 for a miss); BLOW_WAITS, a blow on
## one that is stopped: the damage waiting, before the status's amount makes it more;
## REVIVED: the health it stands up with.
## For AREA_CHANGED and AREA_OPENED: the area's position in [method Content.area_ids].
## For RESOURCE_GAINED: how many, with [member target_id] the resource's position in
## [method Content.resource_ids] and [member source_id] the monster that dropped it, or the hero
## who finished a quest or opened a cache's gate.
## For the side path kinds: GATE_STARTED: the work in ticks, with [member source_id] the worker and
## [member target_id] the gate's position in [method Content.gate_ids]; GATE_OPENED: the side
## path's place in [member LabyrinthLevel.side_paths], with the same source and target;
## GATE_SEALED: the needed microskill's position, with [member target_id] the gate's position;
## CACHE_OPENED: the side path's place, with [member source_id] the hero who opened its gate.
## For an effect that comes later ([method AbilityEffect.comes_later]), with [member source_id] the
## fighter who used the ability, [member ability_id] the ability, [member target_id] the effect's
## index in its effects and [member x] its place: EFFECT_LAID: how many ticks from now its last
## landing is; EFFECT_LANDED: 0, sent as each landing begins, before what it does.
## For the roster kinds, with [member target_id] a class's place in [method Content.hero_class_ids]
## unless said: ARTIFACT_FOUND: 0, with [member source_id] the hero who opened the cache's gate;
## HERO_RECRUITED: the gold paid, with [member source_id] the new hero; HERO_FIELDED: 0, with
## [member source_id] the hero who came in and [member target_id] the hero who left.
## For the wardrobe's kinds, with [member target_id] the cosmetic's place in
## [method Content.cosmetic_ids]: COSMETIC_BOUGHT: the gold paid; COSMETIC_WORN and
## COSMETIC_TAKEN_OFF: 0, with [member source_id] the class's place in
## [method Content.hero_class_ids].
## For WARY_BEGAN and WARY_ENDED ([GuardianWariness]): the stage of the guardian the party is
## wary of, or was.
## For MASTERY_GAINED ([AreaMastery]): the rank reached, with [member target_id] the area's
## position in [method Content.area_ids].
## For the pets' kinds ([Pets], [BattlePet]): PET_FOUND: the dead monster's kind's place in
## [method Content.monster_ids], with [member source_id] the monster and [member target_id] the
## pet's place in [method Content.pet_ids]; PET_FIELDED: 0, with [member target_id] the pet's
## place, or -1 when it went back to camp and none goes down; PET_ACTED: 0, with
## [member source_id] [constant PetDef.COMBATANT_ID], [member target_id] whom its use lands on and
## [member ability_id] the pet's id.
## For the champions' kinds ([Champions]), with [member source_id] the champion: CHAMPION_MET, as
## an encounter begins, and CHAMPION_SLAIN: its kind's place in [method Content.monster_ids].
## For the trips' kinds ([Gathering]), with [member source_id] the hero: TRIP_STARTED: the haul,
## with [member target_id] the area's place in [method Content.area_ids]; TRIP_ENDED: the haul
## waiting, with [member flag] set when the hero was called home; TRIP_COLLECTED: the haul given,
## with [member target_id] the resource's place in [method Content.resource_ids]; TRIP_FIND, after
## TRIP_COLLECTED: what the find gave (the gold, the extra haul or the material's count), with
## [member target_id] the find's place in [method Content.find_ids].
## For the workshops' kinds ([Works]), with [member source_id] the workshop's place in
## [method Content.workshop_ids]: WORKSHOP_BUILT: the level reached; BATCH_QUEUED: the batches it
## holds after it; BATCH_FIRED: the material made, with [member flag] set when it is idle after.
## For GREAT_WORK_RAISED ([Works]): the stage reached, with [member source_id] the great work's
## place in [method Content.great_work_ids].
## For the draughts' kinds ([Draughts]), with [member source_id] the draught's place in
## [method Content.draught_ids]: DRAUGHT_POURED: the ticks it runs; DRAUGHT_SPENT: 0.
## For the notice board's kinds ([Requests]), with [member source_id] the place on the board and
## [member target_id] the request's place in [method Content.request_ids]: REQUEST_POSTED,
## REQUEST_DONE and REQUEST_DISMISSED: 0; REQUEST_PAID: the gold paid.
## For the trader's kinds ([Trader]): TRADER_CAME: the ticks he stays; TRADER_LEFT: the trades done
## on the visit; TRADE_DONE: how much he gave, with [member source_id] the offer's place and
## [member target_id] the trade's place in [method Content.trade_ids].
## For FURY_ROSE: how many times the fury of [member source_id], a guardian, has risen in the fight.
var amount: int = 0
## Crit for HIT and BLOW_WAITS; "is a heal" for PROJECTILE_LAUNCHED; "the heroes won" for
## ENCOUNTER_ENDED; "a hazard sprang" for QUEST_MISSED; "a living hero has the microskill" for
## QUEST_FOUND; "a shield absorbed it" for MISSED.
var flag: bool = false
## The [AbilityDef] id for ABILITY_STARTED, ABILITY_USED and STATUS_BEGAN (the ability that put
## the status there), for STATUS_ENDED, for EFFECT_LAID and EFFECT_LANDED; the node for
## TALENT_TAKEN; empty otherwise, but for HIT, BLOW_WAITS, HEALED and MISSED, where it is what
## dealt it (a pet's ability goes by the pet's id):
## [br]- the ability that did it, at once, later or as a passive, the life steal of its blow too;
## [br]- for a status that worked, the ability by which that fighter put it there last;
## [br]- for a strike that passives multiplied, and for what that strike healed, the last of them;
## [br]- for an ordinary strike or heal, landed, dodged or missed, empty ([method is_ordinary]).
var ability_id: StringName = &""
## The [enum AbilityEffect.Status] for STATUS_BEGAN and STATUS_ENDED, and for a HIT, BLOW_WAITS,
## HEALED or MISSED that a status dealt as it worked; -1 otherwise.
var status: int = -1
## For HIT, BLOW_WAITS, HEALED and MISSED: true when a later landing (EFFECT_LANDED) of the ability
## dealt it, the first of one with no delay too, though that lands in the tick of the use.
var later: bool = false
## For a blow (a HIT, a BLOW_WAITS or a MISSED that a shield absorbed): of the chance it had to be
## critical, the share that a keen status gave ([member Blow.keen]); 0 for one that is not critical.
var keen: float = 0.0
## For a blow: true for one that happened again or struck back for one undone ([member Blow.again]),
## which no status of its source's has made stronger.
var again: bool = false
## For a blow: its number among those that have waited on [member target_id] in the fight
## ([member Blow.waited]), told as it begins to wait and as it lands; -1 for one that has not.
var waited: int = -1
## For STATUS_BEGAN, how strong the status is as the battle measures it (points, a multiplier or a
## chance: [enum AbilityEffect.Status]). It is what this one effect gives, whatever is on already; 0
## otherwise.
var strength: float = 0.0
## A place on the battle's floor, in tiles: where the effect is centred for EFFECT_LAID and
## EFFECT_LANDED; 0 otherwise.
var x: float = 0.0
## The effect's size in tiles for EFFECT_LAID and EFFECT_LANDED: its radius as the fighter's own
## ability has it, augments applied, which an ability looked up by id need not have; 0 for one
## that lands on a single fighter, and for every other kind.
var radius: float = 0.0
## The quest's size ([enum QuestDef.Size]) for the quest kinds: 0 plain, 1 fine, 2 grand; 0 for
## every other kind.
var grade: int = 0


## Every argument is optional, so [code]SimEvent.new()[/code] still works.
func _init(
	kind_in: Kind = Kind.ATTACK_STARTED,
	tick_in: int = 0,
	source: int = -1,
	target: int = -1,
	amount_in: int = 0,
	flag_in: bool = false
) -> void:
	kind = kind_in
	tick = tick_in
	source_id = source
	target_id = target
	amount = amount_in
	flag = flag_in


## True if no ability and no status dealt this HIT, HEALED or MISSED: it is an ordinary strike's or
## heal's, or a hazard's, which has no source.
func is_ordinary() -> bool:
	return ability_id == &"" and status < 0


## True for a HIT or MISSED that waited while its target was stopped (BLOW_WAITS), told as it lands.
func has_waited() -> bool:
	return waited >= 0 and kind != Kind.BLOW_WAITS
