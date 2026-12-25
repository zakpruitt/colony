# 325 — Saves that bend, and less in the simulation

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 014, 264, 268, 271, 279, 323
- **Pull request:** [#337](https://github.com/zakpruitt/colony/pull/337)

## Intent

A read of the simulation found that retuning or removing one small content file (a trip's tale, a request,
a draught's length) makes a whole saved game be refused, so the player meets a new game; and that the same
small rules are written three and four times over, beside code only tests call. This spec makes a save
bend where bending loses nothing, and takes out what is not needed. But for R1, nothing the game does
changes: every state hash stays what it is.

## Requirements

- **R1. A save outlives a retune.** A saved game loads when: a trip's tale or find, a posted request or a
  trader's offer names an id the content no longer has (that one thing is dropped: the trip comes home
  without the tale or the find, the board's place is empty and filled as an empty place is, the offer is
  gone); a draught has more ticks left than its length now (held to its length); a workshop holds more
  batches than its level holds now (held to what it holds); a request's progress is past its count now
  (held to its count, so it reads as done). Each is reported once in the log, naming the field. And an
  area is open after loading when the save has beaten the guardian that opens it, though the save does
  not list it open: an area added to the game later opens for the player who is already past its door. A save
  that is malformed (a wrong type, a missing part, a hero or a class that does not exist) is refused as
  today. `docs/architecture.md`'s rule ("Refused, not guessed at") says where it bends and why.
- **R2. Nothing only a test calls.** `Works.spend` with `Asked.SPEND`, `BattleAbilities.ready_action`,
  `SimRng.load_state` and `Trader.any_to_trade` go, each with the tests that exist only to call it;
  `TalentRules.paragon_at` loses the class it takes and ignores (`points_at` keeps its shape here: the
  hero window calls it, and that file is another lane's). A test that used one of
  them to set a scene up uses what the game uses.
- **R3. One way to give and take a material.** `Works` has one method that adds to a material's store
  (a negative count takes), and a take of more than is held is a `push_error` and takes nothing.
  `restore_material` is called by the save alone.
- **R4. One of each small rule.** A weighted draw is one function on `SimRng`, used by the requests, the
  trader, the finds and the encounters, drawing the same numbers in the same order as each does today.
  "Which built workshop makes this material" is one method on `Works`, used by the requests and the
  trader. (The trips ask another question, which workshop is the first one built, on a path a card reads
  every frame: they keep their own single pass.) Game minutes to ticks is one function, used wherever `sim/` multiplies them out.
- **R5. A fight counts only what can happen.** `Expedition`'s fight no longer carries the set of heroes
  standing through its events for a battle that ends lost with a hero up: the time limit is what ends such
  a fight, and that case reads from it.

## Interfaces

```gdscript
# Works
func add_material(material_id: StringName, count: int) -> void
func maker_of(material_id: StringName) -> StringName  # &"" when no built workshop makes it
# SimRng
func weighted(weights: PackedInt32Array) -> int  # the index drawn; -1 when every weight is 0
```

The names are the lane's to better where the code already has a word for the thing; the shapes are these.
`Works` stands at its cap of public methods and `Works.idle` stays (the Camp's count calls it): if
`maker_of` does not fit as a method, it is a static that takes the works.

## Acceptance

`tests/acceptance/test_325_saves_that_bend.gd`: one test for each case of R1, and one that a malformed save
is still refused. R2 to R5 change nothing the game does: the unedited suite passes but for the tests R2
names, the rows of 255, 264, 268, 271 and 279 that pinned a refusal R1 now bends, and the one call in
`ColonyTest` to a private method that lost its argument, and the hashes `docs/guides/simulation.md` records are unmoved; the pull request says how that was
shown. For R4, a test pins each of the four draws on three seeds before the change and passes after it.

## Out of scope

The state hash's own shape. Saving chambers or wariness. Quests and gates applying a skill's rank by two
formulas (it moves numbers). Copies of these rules under `game/`. `data/`.

## Paths

`sim/`, `tools/godot/`, `tests/`, `docs/`, `specs/325-saves-that-bend-and-less-in-the-simulation/`

## Open questions

None.
