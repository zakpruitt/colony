# 314 — A quest, found

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 106, 107, 108, 164, 304, 309, 311
- **Pull request:** —

## Intent

A quest's prop simply stands in its room: a small dark chest the party stops beside. Spec 309 gave the
party a walk from the door to the quest, and spec 311 made some quests fine or grand. After this that
walk is the quest arriving: light gathers on the prop, the thing itself stirs in its own way, a mark over
it shows the skill it wants and whether anyone has it, and a fine or grand one is dressed so it is
known across the room. View only.

## Requirements

- **R1. Light gathers on it.** On `QUEST_FOUND` a pool of light grows on the prop over about 0.4 s and
  stays while the quest waits or is worked, fading over about 0.6 s once it is done or the party has
  left the room. It is in the quest's own colours (those its done burst uses). Before the find the prop
  is lit only as its room is.
- **R2. Each kind stirs in its own way** during the walk in, once, begun at the find and over before
  the party has gathered (about 1.2 s at most), from parts the prop sheets have or new ones drawn for
  it:

  | Quest | What it does |
  |---|---|
  | Locked Chest | Rattles on its feet twice and a glint runs along its lid |
  | Stuck Door | Thumps from behind twice: it jolts, and dust falls from its top |
  | Rune Stone | Its runes flicker alight one after another, then sink back to dim |
  | Tripwire | A glint runs the length of the wire |
  | Hurt Wanderer | Lifts its head and waves the party over, and says its plea now, not at the start of the work (it is said once a visit) |

- **R3. A mark says what it wants.** From the find until the work starts, a small mark hangs over the
  prop, bobbing a pixel or two: the needed skill's picture on a plate. With a living hero who has the
  skill it is lit in gold; with none it is grey with a bar through it. Over a quest passed for want of
  the skill the grey mark stays for as long as the prop waits and the stage is shown, so the room
  keeps saying what it needs after "Needs <skill>" has faded. The mark is read from the simulation
  each scan (who has the skill now), so giving a hero the skill turns a grey mark gold.
- **R4. Fine and grand are dressed.** A waiting fine quest's prop carries slow pale glints and its
  pool of light is a third wider; a grand one carries gold glints, a slow ring of gold motes round it,
  and a pool two thirds wider, in gold. The dressing is there from the find (the size is read from
  `Chambers.quest_size`) until the quest is done. A plain quest has none of it.
- **R5. A grand one is announced.** On the find of a grand quest somebody can do, `A GRAND QUEST`
  shows as big words do (`BigWords`), keeping clear of the others by its rules. At the start of the
  work each worker's callout reads `GRAND QUEST!` or `FINE QUEST!` in place of `QUEST!`.
- **R6. It keeps the frame's rules.** Everything here is drawn inside the effects pool's quest budgets
  (or one new budget beside them), allocates nothing per frame once shown, starts nothing for an event
  `may_animate` refuses, and is put right by a catch-up: after one, a found quest shows its light, its
  mark and its dressing as if it had been watched, with the stir skipped. Looks vary only from the
  view's own seeds, never the simulation's stream.
- **R7. The showcase shows it.** The showcase's quest moments begin at the find, so the walk in, the
  stir and the mark are seen in each; one moment is a grand chest (`A GRAND QUEST`) and one is a quest
  nobody can do with its grey mark. The count of moments may grow; the tests and the command in
  `CLAUDE.md` that state it follow.
- **R8. Written down.** `docs/architecture.md` ("The quest's stage", "The quest's story"),
  `docs/guides/world.md` if a trap was met, and `docs/wiki/` where a quest's look is described, with
  fresh media if the wiki shows a quest.

## Interfaces

None that other work relies on, but two limits. `QuestProps` and `quest_props.gd` are at their caps
(17 public methods, under 700 lines) and `quest_effects.gd` is near 600: the reveal is a class of its
own (`game/world/quest_reveal.gd`, say), given what it needs by `QuestProps`, and a question about one
prop is a method on `QuestProp`. It hears the simulation through a listener that is already there
(`QuestProps` or `QuestEffects`), not a new one. A later spec draws the payout of a fine or grand quest
at `QUEST_DONE`: leave that event's effects as they are.

## Acceptance

`tests/acceptance/test_314_a_quest_found.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_light_gathers_on_the_prop` | No pool before the find; one growing after it, in the quest's colours; gone after the done quest's fade |
| R2 | `test_r2_each_kind_stirs` | For each of the five: its prop moves or changes part between the find and the start and is still again by the start; the wanderer's plea said at the find and not again at the start |
| R3 | `test_r3_the_mark_says_what_it_wants` | The mark's picture is the needed skill's; gold with a holder, grey with none; gone at the start of the work; still there over a passed quest; turned gold by `set_skill` |
| R4 | `test_r4_fine_and_grand_are_dressed` | Glints on a fine prop, glints and the ring on a grand one, none on a plain one; the pools' widths in order |
| R5 | `test_r5_a_grand_quest_is_announced` | The big words on a grand find and not on a fine or plain one, nor on a grand one nobody can do; the callouts' words |
| R6 | `test_r6_it_keeps_the_frames_rules` | A find heard while catching up: light, mark and dressing shown, no stir; nothing made on a frame after the reveal has settled; `test_076` and `test_198` still pass |
| R7 | `test_r7_the_showcase_shows_it` | The two new moments are in the list and each reaches its event |
| R8 | reviewer | The pages read true |

For Zak's playtest: this is the look he asked for, so all of it. The lane shoots each of the five
finds, a fine and a grand one and a passed one (`docs/guides/looking.md`: crops enlarged, at 1280x720
and one other window size) and puts what it saw, and the pictures' paths, in the pull request.

## Out of scope

- The payout of a fine or grand quest when it is done (coins, words, the party's cheer): the next spec.
- Any change to the simulation: when a quest is found or begins, its size, who can do it.
- New quests; new lines; sounds.
- Gates and caches.
- A mark on the stage list, the map or the goals.

## Paths

- `game/world/quest_reveal.gd` (new, or the lane's name for it), `game/world/quest_props.gd`,
  `quest_prop.gd`, `quest_looks.gd`, `quest_stage.gd`, `quest_story.gd`, `prop_glints.gd`,
  `prop_light.gd`, `game/world/world.gd` (only to hand the reveal what it needs)
- `game/effects/quest_effects.gd`, `big_words.gd`, `fx_pool.gd`, a new effect's file beside them
- `assets/sprites/props/` (new parts on the five quest sheets, and a small sheet for the mark),
  `assets/style/deepglow.txt` with `tools/tests/test_121_deepglow_sheets.py`, `docs/wiki/sprites/`
- `game/dev/showcase.gd`, `showcase_moments.gd`, `CLAUDE.md` (the showcase command's count only)
- `tests/acceptance/test_314_a_quest_found.gd` (new), `tests/support/`
- Any existing test that fails only because a quest is lit, marked or dressed, the plea is said at the
  find, the callout's word depends on the size, or the showcase has more moments may follow it, keeping
  what it proves; the pull request lists each and why (`test_028`, `test_103` to `test_108`, `test_164`,
  `test_196`, `test_304`, the showcase's tests and `test_076`'s lists are where to look)
- `tools/godot/perf_steps.gd` if it copies what changed
- `docs/architecture.md`, `docs/guides/world.md`, `docs/guides/looking.md`, `docs/wiki/`

## Open questions

None.
