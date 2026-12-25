# 316 — A find, paid out

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 107, 304, 311, 314
- **Pull request:** —

## Intent

A grand quest pays ten times a plain one (spec 311) and looks the same when it is done: the same few
coins, the same small number. After this the payout is as big as the pay: a fine quest's burst is
plainly richer, and a grand one stops the room for a moment, with its amount in big words and the party
answering it. View only.

## Requirements

- **R1. The payout grows with the size.** At `QUEST_DONE` each quest's own payoff (coins from the
  chest, the stone's motes, the door's dust, the wire's spark, the wanderer's thanks) is as today for a
  plain quest, about twice as many pieces over a wider throw for a fine one, and about four times as
  many for a grand one, whose pieces come in three waves over about a second. All inside the effects
  pool's budgets (raised by a stated number if they must be).
- **R2. A grand find is named.** A grand quest done shows `GRAND FIND` with what it paid under it
  (`+4,120 gold`, `+900 XP each`) as big words do, in gold, keeping clear of the others by their rules.
  A fine one's reward number over the prop is drawn at twice the plain size with `Fine find` over it.
  A plain one's is as today.
- **R3. The room answers a grand find.** The prop's light flares to twice its width and falls back over
  about 0.8 s, the dressing's ring of motes bursts outward, and every living hero plays a short cheer
  (a move the heroes have, or a hop) once the lead's line is said. Nothing flashes the whole screen.
- **R4. The resource is seen.** The area's resource a fine or grand quest pays rises from the prop as
  its picture with its count, as a monster's drop shows today, once, not once a piece.
- **R5. It keeps the frame's rules.** Nothing is allocated per frame once shown; nothing starts for an
  event `may_animate` refuses, and one heard while catching up is done at once with no words left
  hanging.
- **R6. The showcase shows it.** The grand chest's moment (spec 314) runs on through its payout, and
  the tests that state the showcase's count follow if it grows.
- **R7. Written down.** `docs/architecture.md` ("The quest's story") and `docs/wiki/` where a quest's
  payoff is described.

## Interfaces

None that other work relies on. `quest_effects.gd` is near its cap: the payouts by size are a class of
their own beside it.

## Acceptance

`tests/acceptance/test_316_a_find_paid_out.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_payout_grows_with_the_size` | The pieces thrown by a plain, a fine and a grand chest and rune stone, in order; a grand one's in waves; the budgets never passed |
| R2 | `test_r2_a_grand_find_is_named` | The big words and the amount for a gold and an XP quest; the fine one's words and size; a plain one's as before |
| R3 | `test_r3_the_room_answers` | The light's width at its flare and after; every living hero's move; a fallen hero plays none |
| R4 | `test_r4_the_resource_is_seen` | One picture with the count for a fine and a grand quest |
| R5 | `test_r5_it_keeps_the_frames_rules` | A grand `QUEST_DONE` heard while catching up: no words, the prop done; nothing made on a frame after it settles |
| R6 | `test_r6_the_showcase_shows_it` | The grand moment reaches `QUEST_DONE` and its big words |
| R7 | reviewer | The pages read true |

For Zak's playtest: whether a grand find feels like one. The lane shoots a plain, a fine and a grand
chest paying out and a grand rune stone, enlarged, and says what it saw.

## Out of scope

- Any change to the simulation. Sounds. The find, the mark and the dressing (spec 314).
- Gates and caches.

## Paths

- A new file beside `game/effects/quest_effects.gd`, that file, `big_words.gd`, `fx_pool.gd`,
  `fx_coin.gd`, `fx_mote.gd`, `resource_effects.gd`
- `game/effects/loop_beats.gd`: only so `LEVEL UP` keeps clear of a find's big words
- `game/world/quest_props.gd`, `quest_prop.gd`, `quest_story.gd` and the reveal's file from spec 314,
  only for the flare, the ring and the cheer; `game/entities/character_moves.gd` if the cheer is new
- `game/dev/showcase.gd`, `showcase_moments.gd` (at 993 of 1000 lines: a new moment goes in a new file
  beside it, with the split `docs/guides/caps.md` describes)
- `tools/godot/wiki_scene.gd`, `tools/wiki_media.py`: so the wiki's quest clip begins at the find and
  ends on the payout
- `tests/acceptance/test_316_a_find_paid_out.gd` (new), `tests/support/`
- Any existing test that fails only because a fine or grand quest pays out more to see may follow it,
  keeping what it proves; the pull request lists each and why
- `docs/architecture.md`, `docs/guides/world.md`, `docs/wiki/`

## Open questions

None.
