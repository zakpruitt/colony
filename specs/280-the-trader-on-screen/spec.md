# 280 — The trader on screen

- **Status:** landed, provisional
- **Milestone:** Camp, second round
- **Depends on:** 273, 276, 277, 278, 279
- **Pull request:** [#281](https://github.com/zakpruitt/colony/pull/281)

## Intent

The trader comes and goes in the simulation and nobody can see him. He is given a figure by the Beacon, a tab with
his three offers, and a line where the player looks when the Camp is shut. View only.

## Requirements

- **R1. A Trader tab, the seventh.** Before a great work's first stage it says only how he is brought. While he is
  here its heading has a bar of his stay and `Leaves in 2:10`, and under it three cards; while he is gone, a bar of
  his way back and `Back in 5:30`, and one line in place of the cards.
- **R2. A card is a trade.** What he wants with its icon and what the colony holds of it; what he gives with its icon
  and what the colony holds of that; and `Trade`, gold while it can be taken. Short of the price the button is off and
  the card says how many more it takes. Taken, it has a tick and no button. An empty place says so.
- **R3. A click trades.** The card changes on the event, not the click, and bursts.
- **R4. He stands in the camp.** Between the Beacon and the trophies while he is here, walking in when he comes while
  the Camp is open, with a bar of his stay at his feet. His tip says how long he stays; a click shows the tab.
- **R5. Told outside the Camp.** The journal and the ticker say that he came, that he left and what was traded; the
  away report says in gold that he is at the Camp; the watch on the main screen has a tile for him while he is here.
  The Trader tab's button and the Camp button carry a mark from the time he comes until the tab is seen.
- **R6. Still and in room.** A frame in which nothing changed words and draws nothing, and everything stands inside
  the window in both rooms.

## Interfaces

`TraderTab`, `TradeCard`, `TradeWords` (`game/ui/windows/trader/`), `CampTrader` (`CampScene.trader`), the spot
`trader` of `CampSpots`, `CampReadings.TRADER`. `ShopWindow.Page.TRADER`. The purchases the player asked for move from
`ShopWindow` to `ShopAsks`, to make the room.

## Acceptance

`tests/acceptance/test_280_the_trader_on_screen.gd`, one test a requirement.

## Out of scope

`sim/`, `data/`, the save; a tile in the Camp's own strip, which has no room for a seventh.

## Paths

- `game/ui/windows/trader/`, `game/ui/windows/shop_window.gd`, `game/ui/windows/shop_asks.gd`,
  `game/ui/windows/camp/`, `game/ui/frame/camp_watch.gd`
- `game/hud/journal.gd`, `game/hud/away_story.gd`, `game/save/away_report.gd`, `game/save/away_replay.gd`
- `assets/sprites/keepers/trader.*`, `docs/wiki/`, `docs/architecture.md`, `specs/`
- `tests/acceptance/test_280_the_trader_on_screen.gd`, and tests that count the Camp's tabs
