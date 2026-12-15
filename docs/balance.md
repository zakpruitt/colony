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

## The baseline

Measured on 2026-12-15 on `dev` before the economy pass changed anything, with the command above
for seeds 1, 2 and 3. Each spec of the pass adds its own numbers below it (spec 222: "After
spec 222").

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


## After spec 222: curves with a knee

Spec 222 makes a kill's XP grow 6% and its gold 8% a level past the monster's base level (quests
and caches follow), gives the levels the curve `20 (n - 1) + 3 (n - 1)² n² / 10` with level 100
the last, and gives every hero going down a kill's XP, fallen or not. Measured on 2026-12-15 with
the same command, for seeds 1, 2 and 3; the baseline beside each.

| Milestone | Target | Seed 1 (baseline) | Seed 2 (baseline) | Seed 3 (baseline) |
|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.10 h (0.10) | 0.11 h (0.11) | 0.11 h (0.11) |
| The Old Crypt open | 2 h | 0.23 h (0.23) | 0.24 h (0.23) | 0.23 h (0.23) |
| Ember Deep open | 6 h | 0.35 h (0.35) | 0.36 h (0.35) | 0.35 h (0.34) |
| The talent tree full | 3 h | 0.74 h (0.29) | 0.84 h (0.28) | 0.78 h (0.28) |
| The Deep Maw beaten | 15 h | 0.47 h (0.46) | 0.49 h (0.46) | 0.47 h (0.45) |
| The Camp's upgrades maxed | 40 h | never (never) | never (never) | never (never) |
| Lowest of the four at level 10 | | 0.13 h (0.11) | 0.14 h (0.12) | 0.14 h (0.13) |
| Lowest of the four at level 24 | | 0.74 h (0.29) | 0.84 h (0.28) | 0.78 h (0.28) |
| Lowest of the four at level 50 | | 8.26 h (0.60) | 8.11 h (0.60) | 8.33 h (0.61) |
| Four heroes at level 100 | 120 h | never in 20 h (2.09) | never in 20 h (2.25) | never in 20 h (2.31) |

What they say:

- **Levels slow down as meant.** Level 24 (the tree full) comes at about 0.8 hours instead of 0.3,
  and level 50 at about 8 hours instead of 0.6. After 20 hours the four are at levels 65 to 66, not
  225 to 273. The lead's trial, with the later specs' changes, put level 50 near 6 hours: alone this
  spec is a little slower there.
- **The four stay together.** Every row of every seed has the four at one level (`65-65`), where
  the baseline drifted 40 levels apart by the end: a hero that falls learns as the others do.
- **Deeper pays more.** Gold an hour rises with the stage instead of staying level: about 160,000
  to 170,000 in the first two hours and 430,000 to 480,000 in the last, against the baseline's
  56,000 to 92,000. XP an hour rises from about 165,000 to 300,000 to 360,000.
- **What is not changed yet.** The areas open and the guardians fall as soon as before, the upgrades
  still stop when their resources are left behind (Fat Purse maxed at about 1.6 hours, the rest
  never), and gold piles up unspent (6.7 to 7.2 million by 20 hours). Guardians, area levels and
  prices are specs 223 and 224's.

### Seed 1

```
real h        area         stage  levels     gold  gold/h    xp/h  wipes
  2.00  ember_deep  11 (safe 11)   33-33   250445  172824  170389     10
  4.00  ember_deep  15 (safe 15)   40-40   784329  266942  216423     10
  6.00  ember_deep  18 (safe 17)   45-45  1378276  296974  251372     22
  8.00  ember_deep  18 (safe 17)   49-49  1951616  286670  235281     15
 10.00  ember_deep  19 (safe 18)   53-53  2621794  335089  269922     18
 12.00  ember_deep  20 (safe 20)   56-56  3387845  383026  287175     23
 14.00  ember_deep  20 (safe 20)   58-58  4166902  389529  310326     20
 16.00  ember_deep  20 (safe 20)   61-61  4995545  414322  322559     17
 18.00  ember_deep  21 (safe 21)   63-63  5884327  444391  363082     29
 20.00  ember_deep  23 (safe 23)   65-65  6740464  428069  327046     26

area_opened mossy_hollow 0.00
area_opened claypits 0.10
area_opened old_crypt 0.23
area_opened ember_deep 0.35
camp_maxed never
guardian_beaten mossy_hollow 0.10
guardian_beaten claypits 0.23
guardian_beaten old_crypt 0.35
guardian_beaten ember_deep 0.47
level 10 0.13
level 24 0.74
level 50 8.26
level 100 never
tree_full 0.74
upgrade_maxed fat_purse 1.54
upgrade_maxed field_medicine never
upgrade_maxed quick_march never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
```

### Seed 2

```
real h        area         stage  levels     gold  gold/h    xp/h  wipes
  2.00  ember_deep  12 (safe 12)   32-32   221643  158637  161096      8
  4.00  ember_deep  15 (safe 15)   40-40   734224  256291  224090     18
  6.00  ember_deep  16 (safe 16)   45-45  1312373  289075  247637     16
  8.00  ember_deep  18 (safe 18)   49-49  1971602  329615  254027     25
 10.00  ember_deep  19 (safe 18)   53-53  2668561  348480  268058     15
 12.00  ember_deep  21 (safe 21)   56-56  3443097  387268  315256     21
 14.00  ember_deep  21 (safe 21)   58-58  4124486  340695  264076     26
 16.00  ember_deep  22 (safe 22)   61-61  4909793  392654  291393     27
 18.00  ember_deep  23 (safe 22)   63-63  5835366  462787  326387     29
 20.00  ember_deep  23 (safe 23)   65-65  6751929  458282  310512     33

area_opened mossy_hollow 0.00
area_opened claypits 0.11
area_opened old_crypt 0.24
area_opened ember_deep 0.36
camp_maxed never
guardian_beaten mossy_hollow 0.11
guardian_beaten claypits 0.24
guardian_beaten old_crypt 0.36
guardian_beaten ember_deep 0.49
level 10 0.14
level 24 0.84
level 50 8.11
level 100 never
tree_full 0.84
upgrade_maxed fat_purse 1.58
upgrade_maxed field_medicine never
upgrade_maxed quick_march never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
```

### Seed 3

```
real h        area         stage  levels     gold  gold/h    xp/h  wipes
  2.00  ember_deep  12 (safe 12)   32-32   247934  171782  165747     10
  4.00  ember_deep  15 (safe 15)   40-40   742181  247124  217873     15
  6.00  ember_deep  18 (safe 18)   45-45  1317095  287457  225586     23
  8.00  ember_deep  19 (safe 18)   49-49  1980013  331459  248510     17
 10.00  ember_deep  19 (safe 19)   53-53  2742170  381079  291423     20
 12.00  ember_deep  19 (safe 19)   56-56  3577251  417541  322996     24
 14.00  ember_deep  20 (safe 19)   59-59  4439259  431004  333330     20
 16.00  ember_deep  21 (safe 21)   62-62  5337221  448981  344037     27
 18.00  ember_deep  24 (safe 23)   64-64  6195497  429138  317800     29
 20.00  ember_deep  24 (safe 23)   66-66  7157513  481008  304460     17

area_opened mossy_hollow 0.00
area_opened claypits 0.11
area_opened old_crypt 0.23
area_opened ember_deep 0.35
camp_maxed never
guardian_beaten mossy_hollow 0.11
guardian_beaten claypits 0.23
guardian_beaten old_crypt 0.35
guardian_beaten ember_deep 0.47
level 10 0.14
level 24 0.78
level 50 8.33
level 100 never
tree_full 0.78
upgrade_maxed fat_purse 1.56
upgrade_maxed field_medicine never
upgrade_maxed quick_march never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
```
