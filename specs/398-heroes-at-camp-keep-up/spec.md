# 398 — Heroes at camp keep up

- **Status:** draft
- **Milestone:** Four roles, one hero each
- **Depends on:** 390, 394, 395
- **Pull request:** —

**Waits for Zak.** Zak asked for level speed, paragon and how talents are earned to be left alone until answered. This
is about none of the three for the heroes who go down, but it is about levels, so nothing of it is built without a yes.

## Intent

Choosing between two heroes of a role is meant to be taste: after 394 and 395 every party of four roles beats a guardian
within about six levels of every other. But whoever waits at camp falls 10 to 17 levels behind, so a swap costs more than
any choice of hero is worth, and hours to make up. With this spec a hero at camp is as strong as the party it joins.

## What is true today

A recruit joins at the party's lowest level. From then on a hero at camp earns nothing until the colony builds a Drill
Yard, which gives it 9% of the party's XP a rank, up to 45% at rank 5. In three measured games the four and those at
camp stood at these levels:

| Hour | Going down | At camp |
|---|---|---|
| 10 | 42 | 25 to 37 |
| 20 | 52 to 55 | 37 to 44 |
| 50 | 72 | 57 to 59 |
| 100 | 89 to 94 | 72 to 76 |

## Requirements

- **R1. A hero at camp is given all the XP the party is given,** from the hour it is recruited, with no upgrade needed;
  out on a trip too.
- **R2. The Drill Yard goes,** with its picture, its row in the Colony's tab and its effect: what it gave is what
  everyone has now. The gold and resources it took go to the other upgrades' last ranks, so the last upgrade is still
  bought near hour 250.
- **R3. The four who go down level no faster and no slower than today.** Their hours do not move.
- **R4. It is told once.** The Heroes tab shows each hero's level as today; the wiki says that everyone levels together.

## Open questions

- **Zak:** may heroes at camp level along with the party, at the party's own pace? If yes, does the Drill Yard go as R2
  has it, or stay and do something else?
- One thing it changes at the far end: with everyone level together, all heroes reach level 100 as the four do, near
  hour 115 to 135, where those at camp get there at 145 to 185 today and `docs/balance.md` aims for 300.

## Out of scope

How fast the four level, the cap of 100, talents, paragon, what a recruit costs.
