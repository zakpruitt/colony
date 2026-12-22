# 279 — The trader, in the simulation

- **Status:** landed, provisional
- **Milestone:** Camp, second round
- **Depends on:** 255, 258, 266, 271, 274
- **Pull request:** [#279](https://github.com/zakpruitt/colony/pull/279)

## Intent

Late on the colony holds hundreds of what it no longer needs and is short of what it does, and nothing at the
camp comes and goes by itself. The Beacon's light draws a trader: here for about four real hours with three
offers, gone for six. A reason to look in, and a use for what is left over. On screen in spec 280.

## Requirements

- **R1. Who comes, and when.** Once any great work's first stage is built a trader first comes 20 game minutes later. He
  stays `STAY_MINUTES` (360 game minutes, 4 real hours), is gone `AWAY_MINUTES` (540, 6 real hours), and comes again,
  whatever the party does and while the game is closed. `TRADER_CAME` and `TRADER_LEFT` say so.
- **R2. Three offers.** Each visit he has `PLACES` (3) offers, drawn from the seed and the tick, by weight, from
  `data/trades` (`TradeDef`: what he wants and how much, what he gives and how much). None asks for the same thing as
  another of the visit. Only what makes sense is drawn: a resource whose area is open, a material a built workshop
  makes, and no firebrick once every great work that takes it is finished. Gold is counted in average kills of the
  stage the party is on, grown by the gold upgrades. With fewer than three that fit, the rest of the places are empty.
- **R3. A trade.** `Trader.trade(place)` asks; the next step takes what he wants and gives what he gives, with
  `TRADE_DONE`, if he is here, the offer is not taken and the colony holds its price. Each offer is taken once a visit.
- **R4. Saved.** `trader` in the save holds whether he is here, the ticks left, the offers and which are taken; a
  save without it loads, and starts the wait if a great work is begun in it. A wrong field is named by
  `save_problems`. A game with no great work begun hashes and saves as it does today.
- **R5. Worth a look, not an income.** The run's player takes what is worth taking (`TraderPlayer`: a material out of
  what the works do not need next, anything else only out of more than 1,000). Over seeds 1, 2 and 3 for 300 hours with `--works`, against the same with
  `--no-trader`: what he gives is at most 15 % of all firebrick and all tonics made, the gold he pays at most 2 % of
  all earned, and spec 274's R3 bands still hold on the mean.

## Interfaces

`Trader` (`sim/party/trader.gd`), a field of `Simulation`: `trade(place)`, `is_known()`, `is_here()`,
`ticks_left()` (until he leaves, or comes), `offer_at(place)`, `is_taken(place)`, `can_trade(place)`,
`any_to_trade()`, `wants_of(id)`, `gives_of(id)` (counts, gold worked out), `restore(...)`, `apply(tick)`,
`hash_parts()`. `TraderSave`. `Content.trade(id)`, `Content.trade_ids()`.

## Acceptance

`tests/acceptance/test_279_the_trader.gd`, one test a requirement for R1 to R4; R5 by the measured runs, written into
`docs/balance.md`.

## Out of scope

Anything on screen (280), cosmetics for sale, haggling, a second trader.

## Paths

- `sim/party/trader.gd`, `sim/trader_save.gd`, `sim/defs/trade_def.gd`, `sim/defs/content.gd`, `sim/sim_event.gd`,
  `sim/simulation.gd`, `data/trades/`, `tools/godot/round_player.gd`, `tools/godot/run_sim.gd`, `tools/godot/trader_player.gd`, `tools/dev.py`,
  `tools/tests/godot/test_274_the_round_in_a_run.py`
- `tests/acceptance/test_279_the_trader.gd`, `docs/architecture.md`, `docs/balance.md`, `docs/wiki/camp.html`
