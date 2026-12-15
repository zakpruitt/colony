# Balance: how the economy is measured, and where it stands

The economy pass measures every claim with the headless simulation. This page says how, what the
pass aims for, and the numbers the game gives today. A spec that moves a number of the economy
runs the baseline again and rewrites the numbers here in the same pull request.

## How to measure

```
python tools/dev.py sim --seed=1 --minutes=1800 --buy-upgrades --spend-talents --winding --travel --series=180 --table
```

- `--minutes=1800` is game minutes. Every hour on this page is a **real hour** at the game's one
  pace (`GamePace.RATE`, 1.5 game seconds a real second), so 90 game minutes are one hour and the
  1800 minutes above are 20 hours.
- `--winding` plays the winding stages the game plays.
- `--buy-upgrades` buys the cheapest upgrade the party can pay for whenever it can, and
  `--spend-talents` spends each talent point on the first node open and each paragon point on Power.
- `--travel` sends the party to an area's stage 1 the moment that area opens. That is all it does:
  the party then goes as deep as it holds, as Auto plays it.
- `--series=180` adds a row every 180 game minutes (two real hours); `--table` prints the rows and
  then the milestones as text instead of the JSON. Without `--table` the JSON's `series` holds
  more in each row: gold gained since the start, the upgrades' ranks, the resources held and the
  fights won in the span.
- Every summary, with or without these options, holds `milestones`: the real hours at which each
  first held, or null (`never` in the table). They are each area opened and its guardian beaten,
  every talent tree of the four going down full, the lowest of the four at levels 10, 24, 50 and
  100, and each upgrade and then every upgrade at its highest rank. The list is one table,
  `MILESTONES` in `tools/godot/sim_series.gd`; a spec that adds a milestone adds a row there.

What the run does **not** play: it never goes back to an area it left (for that area's resources),
never benches or hires a hero, never resets talents, never takes quests by choice, and never stops
to let the party rest on a stage it cannot hold. A player who does any of these will see other
numbers; the measure is of a player who only follows the game forward.

A run of 1800 game minutes takes about 40 seconds. Measuring changes nothing: a run's state hash
(`state_hash` in the summary) is the same with and without `--series`.

## The targets

Approved by Zak on 2026-12-15, in real hours from a new game:

| Milestone | Target |
|---|---|
| The Claypits open | 20 minutes (0.33 h) |
| The Old Crypt open | 2 h |
| Ember Deep open | 6 h |
| The talent tree full | 3 h |
| The Deep Maw (Ember Deep's guardian) beaten | 15 h |
| The Camp's upgrades maxed | 40 h |
| Four heroes at level 100 | 120 h |
| The Colony's upgrades maxed | 250 h |
| All eight heroes at the level cap | 300 h |

The first ten minutes of a new game stay as they are.

## Today's numbers

Measured on 2026-12-15 on `dev`, with the command above for seeds 1, 2 and 3.

| Milestone | Target | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.10 h | 0.11 h | 0.11 h |
| The Old Crypt open | 2 h | 0.23 h | 0.23 h | 0.23 h |
| Ember Deep open | 6 h | 0.35 h | 0.35 h | 0.34 h |
| The talent tree full | 3 h | 0.29 h | 0.28 h | 0.28 h |
| The Deep Maw beaten | 15 h | 0.46 h | 0.46 h | 0.45 h |
| The Camp's upgrades maxed | 40 h | never | never | never |
| Four heroes at level 100 | 120 h | 2.09 h | 2.25 h | 2.31 h |
| The Colony's upgrades maxed | 250 h | (none yet) | (none yet) | (none yet) |
| All eight heroes at the cap | 300 h | (no cap yet) | (no cap yet) | (no cap yet) |

What they say:

- **Everything comes far too soon.** Every area is open and every guardian beaten within half an
  hour: the Claypits 3 times sooner than the target, the Old Crypt 9 times, Ember Deep 17 times
  and the Deep Maw over 30 times. The trees are full in 17 minutes, ten times too soon; level 100 comes at about two hours, some 55 times too soon. After 20 hours the four are at
  levels 225 to 273 and held at Ember Deep's stage 40.
- **The upgrades stop at about 1.3 hours.** Fat Purse is maxed then (its resource, embers, is
  Ember Deep's, where the party is); the others stay at ranks 7 to 12 to the end, because their
  later ranks cost the resources of the areas left behind (clay, old bones, glowcaps) and the run
  never goes back. Gold piles up unspent: over 1.3 million by 20 hours.
- **Gold and XP an hour stay about level** over the twenty hours: 56,000 to 92,000 gold an hour
  over the three seeds, with no steady rise or fall (seed 1 is highest in its first two hours,
  seed 3 in its last). Wipes rise from none in the first two
  hours to 6 to 42 a two-hour span once the party presses against the stage it cannot hold.
- **The milestones still to be built.** The game has no Colony upgrades and no level cap yet, and
  the run levels only the four going down: those rows are for the specs of the pass that make them.

### Seed 1

```
real h        area         stage   levels     gold  gold/h    xp/h  wipes
  2.00  ember_deep  20 (safe 19)    97-97    87704   91454  115528      0
  4.00  ember_deep  29 (safe 28)  128-132   262809   87553   95867      6
  6.00  ember_deep  33 (safe 33)  148-158   425012   81102   86848      9
  8.00  ember_deep  35 (safe 35)  162-177   566525   70757   73013     27
 10.00  ember_deep  37 (safe 36)  177-197   717047   75261   80784     18
 12.00  ember_deep  38 (safe 38)  188-213   847350   65152   71061     15
 14.00  ember_deep  39 (safe 38)  197-226   966746   59698   62973     20
 16.00  ember_deep  38 (safe 38)  206-238  1079681   56468   62902     16
 18.00  ember_deep  39 (safe 39)  216-251  1210730   65525   71768     22
 20.00  ember_deep  40 (safe 40)  226-266  1378919   84095   82191     35

area_opened mossy_hollow 0.00
area_opened claypits 0.10
area_opened old_crypt 0.23
area_opened ember_deep 0.35
camp_maxed never
guardian_beaten mossy_hollow 0.10
guardian_beaten claypits 0.23
guardian_beaten old_crypt 0.35
guardian_beaten ember_deep 0.46
level 10 0.11
level 24 0.29
level 50 0.60
level 100 2.09
tree_full 0.29
upgrade_maxed fat_purse 1.28
upgrade_maxed field_medicine never
upgrade_maxed quick_march never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
```

### Seed 2

```
real h        area         stage   levels     gold  gold/h    xp/h  wipes
  2.00  ember_deep  20 (safe 19)    95-95    75897   85764  110977      0
  4.00  ember_deep  31 (safe 31)  123-127   234739   79421   85673      6
  6.00  ember_deep  32 (safe 32)  142-153   398630   81946   81073     28
  8.00  ember_deep  35 (safe 35)  159-175   563101   82236   81506     21
 10.00  ember_deep  36 (safe 35)  174-196   724454   80677   87066     42
 12.00  ember_deep  37 (safe 37)  188-214   882768   79157   82117     22
 14.00  ember_deep  39 (safe 39)  200-232  1039464   78348   86563     25
 16.00  ember_deep  39 (safe 39)  210-246  1182548   71542   75172     34
 18.00  ember_deep  39 (safe 39)  220-260  1324873   71163   74465     27
 20.00  ember_deep  40 (safe 40)  230-273  1485855   80491   80707     27

area_opened mossy_hollow 0.00
area_opened claypits 0.11
area_opened old_crypt 0.23
area_opened ember_deep 0.35
camp_maxed never
guardian_beaten mossy_hollow 0.11
guardian_beaten claypits 0.23
guardian_beaten old_crypt 0.35
guardian_beaten ember_deep 0.46
level 10 0.12
level 24 0.28
level 50 0.60
level 100 2.25
tree_full 0.28
upgrade_maxed fat_purse 1.32
upgrade_maxed field_medicine never
upgrade_maxed quick_march never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
```

### Seed 3

```
real h        area         stage   levels     gold  gold/h    xp/h  wipes
  2.00  ember_deep  20 (safe 19)    93-93    71497   83564  106234      0
  4.00  ember_deep  30 (safe 29)  124-129   238750   83627   94785      9
  6.00  ember_deep  34 (safe 34)  142-152   383157   72204   74300     14
  8.00  ember_deep  36 (safe 35)  155-171   520427   68635   69243     35
 10.00  ember_deep  35 (safe 35)  170-191   672991   76282   80595     26
 12.00  ember_deep  36 (safe 36)  183-208   820663   73836   73819     20
 14.00  ember_deep  38 (safe 38)  194-224   976703   78020   77473     33
 16.00  ember_deep  40 (safe 39)  203-239  1130998   77148   73610     34
 18.00  ember_deep  39 (safe 39)  214-254  1292580   80791   79662     30
 20.00  ember_deep  40 (safe 39)  225-268  1461588   84504   82192     24

area_opened mossy_hollow 0.00
area_opened claypits 0.11
area_opened old_crypt 0.23
area_opened ember_deep 0.34
camp_maxed never
guardian_beaten mossy_hollow 0.11
guardian_beaten claypits 0.23
guardian_beaten old_crypt 0.34
guardian_beaten ember_deep 0.45
level 10 0.13
level 24 0.28
level 50 0.61
level 100 2.31
tree_full 0.28
upgrade_maxed fat_purse 1.35
upgrade_maxed field_medicine never
upgrade_maxed quick_march never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
```
