# 376 — The defeat note leaves holding to Orders

- **Status:** landed, approved (2026-12-25)
- **Milestone:** Read back and made plain
- **Depends on:** 041, 046, 224, 365
- **Pull request:** [#375](https://github.com/zakpruitt/colony/pull/375)

## Intent

After a guardian beats the party the defeat note offers `Hold here`, often as its only button.
Since spec 224 a beaten party keeps away from that guardian by itself and goes back after ten
minutes of play or a level, so the button adds one thing only: the Hold order, which keeps the
party from every guardian until the player lifts it in Orders. On the note it reads like the way
to win. A first-hour game that pressed it stood on Mossy Hollow 5 at level 11 after an hour; the
same game without it was on the second area's stage 5 at level 15.

Zak agreed on 2026-12-25 to take the button off the note. The order stays where orders are given.

## Requirements

- **R1. The note offers three things.** After a defeat the note's buttons are those that apply
  of `Spend talent points`, `Train <hero>` and `Buy an upgrade`, in that order, each applying
  and doing as today. All three show when all three apply: `Buy an upgrade` no longer gives way.
  No button reads `Hold here` or `Holding`, whatever beat the party and whatever the order.
- **R2. With nothing to offer, the lines alone.** A party beaten by a guardian with no talent
  point, no paragon point and no gold for an upgrade is shown the note's lines and no button, as
  it is today when the order is already Hold.
- **R3. The note changes no order and reads none.** No click on the note changes the guardian
  order. A guardian order given while the note shows changes nothing on it, and the note works
  out and lays out nothing for it.
- **R4. Holding is as it was everywhere else.** Orders sets Hold and Challenge as today. The
  place panel's `Holding`, its tooltips, the goal's `next try in` and how long a beaten party
  keeps away do not change.
- **R5. What served only the button goes.** `DefeatNote.Help.HOLD`, its sentence in
  `DefeatNote.TIPS`, `DefeatNote.holding_tip()` and what the note remembered of a press. The
  class's own description says what the note now offers.
- **R6. The wiki agrees** where it lists the note's buttons (`docs/wiki/index.html`), and
  `docs/style-bible.md` and `docs/architecture.md` where they say what the note offers.
- **R7. Nothing else moves.** The headline, the reason, the count of defeats, how long the note
  stays, its fade, its place and its first button's gold are today's. Older tests change only
  where they pin the button, and the pull request lists each.

## Interfaces

`DefeatNote.Help` is `{ TALENTS, TRAIN, UPGRADE }`. `DefeatNote.holding_tip()` is removed;
`HudFrame.holding_tip()` and `Goals.holding_hint()` are not this spec's. `DefeatNote.MOST` stays 3:
`DefeatNoteView` builds that many buttons.

## Acceptance

`tests/acceptance/test_376_the_defeat_note_leaves_holding_to_orders.gd`, each seen to fail first:

| Requirement | Test | Shows |
|---|---|---|
| R1 | `test_r1_three_things_and_no_hold` | Beaten by a guardian with talent points, a paragon point and gold: `Spend talent points`, `Train <hero>`, `Buy an upgrade`, in that order (today the third is `Hold here`). With gold alone: `Buy an upgrade` alone |
| R2 | `test_r2_nothing_to_offer_shows_the_lines` | Beaten by a guardian with none of the three, the order Challenge: both lines, no button shown (today `Hold here`) |
| R3 | `test_r3_an_order_is_nothing_to_the_note` | With the note at rest, Hold then Challenge given through the simulation's command: `DefeatNote.suggested` and `DefeatNoteView.laid_out` unchanged (today each order works the note out again). After every button is pressed the order is still Challenge |

R4 is shown by `test_206`, `test_342`, `test_365` and `test_373` passing unedited. R5 is the
reviewer's to read: a test that names what is gone does not compile.

These older tests pin the button and follow it, changed no further than that:
`test_041_after_a_defeat.gd` (`test_r3_offers_help`, and the case with the order already Hold),
`test_046_notes_that_stay_true.gd` (`test_r2_holding_is_true` goes; the cases that expect `Hold
here` beside or instead of other buttons), `test_055_the_tree_on_the_sheet.gd` (four things that
would help are now three, and all show), `test_303_a_defeat_says_why.gd`
(`test_r3_the_suggestions_follow`), `test_321_the_session_holds.gd` (the press that reads
`Holding`: another press or change that lays the note out once), and
`test_074_one_list_of_windows_and_keys.gd` (its seven sentences are six).

A screenshot of the note after a guardian's defeat with gold and points to spend, at 960x540,
goes in the worktree's `.shots/` and the pull request names it.

## Out of scope

A line on the note saying when the party goes back. How long the party keeps away. The Hold
order itself and the Orders panel's words (spec 374's). The note's reason line (spec 375's). The
words `Safe` and `Stable`.

## Paths

`game/hud/defeat_note.gd`, `game/ui/frame/defeat_note_view.gd` (its description only), `tests/`,
`docs/`, `specs/376-the-defeat-note-leaves-holding-to-orders/`

## Open questions

None.
