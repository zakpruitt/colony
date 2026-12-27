# 386 — Words that lead where they say

- **Status:** landed, provisional
- **Milestone:** What there is, made clean
- **Depends on:** 385
- **Pull request:** [#387](https://github.com/zakpruitt/colony/pull/387)

## Intent

Five lines on the screen are nearly right. `Buy an upgrade` opens the Camp on whatever tab it was left on, and
leaves the player to look through two shelves for the one upgrade the gold is enough for. The tally tells what
the caches paid down to `+0 gold` and `0 XP`, and the away report can name as its best find an XP that nobody
at the last level was given. On a stage whose guardian the party keeps from, the countdown says `Stable in
1:20, then stage 6` until the stage is stable, and only then that the party stays. And Fat Purse says it raises
the gold from kills, though a cache, a request and a trade pay more for it too. Each now says what is so.

## Requirements

- **R1. `Buy an upgrade` opens the Camp at that upgrade.** The goal and the defeat note's button open the
  window on the tab that sells it, scrolled so its row shows, whatever tab the window was left on. It is the
  upgrade whose price the goal names.
- **R2. What came to nothing is not listed.** The tally's side paths leave out gold and XP of nothing, and the
  whole line while no cache has been opened. The away report's best find is not a quest that pays XP while
  every hero going down is at the last level.
- **R3. The countdown does not promise a stage the party will not go to.** On a stage whose own guardian it
  keeps from (beaten by it, or on the Hold order), with Auto on at its target, the note reads `Stable in m:ss`
  and what comes next `Orders (O) to go in`, and the tooltip adds why to `Time left until this stage is safe.`
- **R4. Fat Purse says what it raises.** Its row and its banner call the stat what a draught calls it, `Gold`, and
  its tooltip names each thing that pays more: `Each rank gives +5% gold from kills, caches, requests and trades.`
- **R5. Everything else is worded as it was.**

## Interfaces

```gdscript
# Goals: the upgrade, not its price; &"" for none.
static func cheapest_upgrade(simulation: Simulation) -> StringName
# ShopWindow
func open_at(id: StringName) -> void
# PartyLevels
static func anyone_learns(party: Party) -> bool
```

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_goal_opens_the_camp_at_the_upgrade` | from another tab, for an upgrade of either shelf, its row in view |
| R1 | `test_r1_the_defeat_note_does_too` | the same from the note's button |
| R2 | `test_r2_the_tally_lists_no_nothing` | the lines with and without gold, XP and a cache; what is painted |
| R2 | `test_r2_the_best_find_is_one_that_was_given` | a party at the last level, one hero short of it |
| R3 | `test_r3_no_stage_promised_while_it_keeps_away` | wary, on the Hold order, and neither |
| R4 | `test_r4_fat_purse_says_what_it_raises`, and the tests of 093 and 323 of what each pays | what it says; the pay itself |
| R5 | the tests of 039, 041, 042, 095, 225, 237, 317, 322, 342, 367 | |

## Out of scope

Which upgrade is offered, and when. The button on an upgrade's row.

## Paths

`game/hud/goals.gd`, `game/hud/defeat_note.gd`, `game/hud/place_words.gd`, `game/hud/side_path_tally.gd`,
`game/hud/party_levels.gd`, `game/hud/journal.gd`, `game/save/away_replay.gd`, `game/ui/windows/shop_window.gd`,
`game/ui/windows/tally_text.gd`, `game/ui/frame/countdown.gd`, `data/upgrades/fat_purse.tres`,
`tests/acceptance/`, `tests/support/hud_fixture.gd`, `docs/wiki/`, `docs/guides/ui.md`,
`specs/386-words-that-lead-where-they-say/`

## Open questions

None.
