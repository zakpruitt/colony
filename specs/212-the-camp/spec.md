# 212 — The Camp: upgrades as a list, heroes as quiet cards

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 204
- **Pull request:** [#209](https://github.com/zakpruitt/colony/pull/209)

## Intent

The Camp is where gold is spent, so it should make plain what can be bought now and stay quiet
about the rest. Today every upgrade has a boxed icon, a row of twenty pips, two lines of text
and a boxed price whether or not it can be bought, and every hero's card is framed in its
class's colour at full strength. After this spec an upgrade is one calm row whose price is gold
only when the party can pay, and a hero's card is a plain plate with the class's colour on the
name alone. The direction is `specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names. The window's width stays as it is.

- **R1. An upgrade's row.** 44 tall, a hairline (`edge`) between rows and no box around a row.
  Left: the icon in a 28x28 box (`mid`, `edge` border), its rank as a small number at the box's
  lower right in `soft`. Then, first line: the number key in `faint`, the name bold `bone`, and
  `rank / most` at the right of the text column in `soft`; second line: what it gives now in
  plain `bone`, `>` in `faint`, what the next rank gives in `gold` when it can be bought now
  and `soft` otherwise. Pips are a 2-pixel line: `soft` for ranks held on `mid` for the rest,
  with a 1-pixel `fill` notch every fifth rank, under the first line, the text column's width.
- **R2. The price says whether it can be paid.** At the right, a button 96 wide: the price in
  gold and what else it needs. It `offers` when the party can pay; otherwise it is off (dashed
  `edge`, `faint`) and the row's second line is replaced by `Needs N more <thing>` in `soft`
  with the place it comes from. A mastered upgrade shows `Mastered` in `soft` and no button.
- **R3. Buying is felt.** On a buy the row's pips line glints (`UiBar.glint`'s band) and the
  rank number rolls; the price button sinks as any button does. No other row moves.
- **R4. Auto-buy.** The switch stays at the top right as a quiet button, `Auto-buy on` chosen
  (`lit`) or `Auto-buy off`, its key bare in `faint`; the line explaining it at the window's
  foot stays, in `soft`.
- **R5. A hero's card is a plain plate.** In the Heroes tab a card is `fill` with an `edge`
  border (the class's colour never frames it); the portrait in a 28x28 box as elsewhere; the
  name bold in the class's colour; `Level N` and where it is in `soft`; `Swap` a quiet button
  at the card's right. A card chosen for a swap is `lit` (a 2-pixel `bone` line under it). The
  headings `Going down`, `At Camp`, `Waiting at Camp` are bold `soft` with a hairline after.
- **R6. A hero waiting to be recruited.** Its row: portrait, name in the class's colour, its
  trade in `soft`, what it asks in plain `bone` with the missing part in `soft`; `Recruit`
  `offers` when the party can pay and is off otherwise.
- **R7. Both rooms, nothing cut.** At 1280x720 the Upgrades tab shows every upgrade with no
  scroll bar; the Heroes tab scrolls only when its cards pass the window. At 960x540 either may
  scroll, and no row is cut through its text at the window's foot without a scroll bar showing.
- **R8. Costs nothing at rest.** With the Camp open and gold arriving, only the rows whose
  "can pay" changes are redrawn; 60 frames with no change draw nothing.

## Acceptance

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_212_the_camp.gd::test_r1_an_upgrades_row` | row height 44; no box drawn round a row; the colours named for a buyable and an unaffordable row; the pips line 2 tall with notches at fifths |
| R2 | `…::test_r2_the_price_says_whether_it_can_be_paid` | with gold: `offers`; without: off and the `Needs` line; mastered: no button |
| R3 | `…::test_r3_buying_is_felt` | after a buy the row glints once and the rank passes a middle value; other rows record no draw |
| R4 | `…::test_r4_auto_buy_is_a_quiet_switch` | quiet; `lit` when on |
| R5 | `…::test_r5_a_card_is_a_plain_plate` | border `edge` for every class; name in the class's colour; `Swap` quiet; a chosen card `lit` |
| R6 | `…::test_r6_a_recruit_offers_when_paid_for` | `offers` with the price in hand, off without |
| R7 | `…::test_r7_nothing_is_cut` | both rooms, both tabs, on the save with seven heroes: every row is whole or a scroll bar shows |
| R8 | `…::test_r8_a_still_camp_draws_nothing` | 60 quiet frames add no draws; a gold change that flips one row redraws that row only |

Existing asserts that pin the old look (`test_026`, `test_114`, `test_177`, `test_179`,
`test_203` where it reads Buy and Recruit, and whatever else `test --only=` shows) are changed
to the new look, each only where it pins it; none is deleted.

## Out of scope

- Prices, upgrades, the roster's rules, what auto-buy buys.
- Where the window opens (spec 210).

## Paths

- `game/ui/windows/shop_window.gd`, `shop_row.gd`, `shop_pips.gd`, `roster_tab.gd`,
  `roster_card.gd`, `card_tint.gd`
- `tests/acceptance/test_212_the_camp.gd`; other tests only where an assert pins the old look,
  and only that assert
- `docs/style-bible.md` ("The UI in Deepglow"), `docs/wiki/camp.html`

## Open questions

None.
