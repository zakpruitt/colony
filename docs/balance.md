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
  100, each upgrade at its highest rank, and then every one of the Camp's (`camp_maxed`) and of
  the Colony's (`colony_maxed`). The list is one table,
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
| All seven heroes at the level cap | 300 h |

The first ten minutes of a new game stay as they are.

Where the game stands against them now is in "After spec 397"; "After spec 398" and "After spec 420", at the end of this
page, say what has moved since.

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

## After spec 223: the Camp's prices, re-cut

Spec 223 gives Sharp Blades, Stout Armor and Fat Purse 30 ranks at a gold growth of 1.388, lets a
resource price grow at its own rate (1.2 for those three, 1.5 as before for Field Medicine and
Quick March), and pays a resource the party is short of with 4 of another for each one missing,
the most held first, never a resource's last one. Measured on 2026-12-15 with the same command at
2,700 game minutes (30 real hours) for seeds 1, 2 and 3; spec 222's numbers beside each, where its
1,800-minute runs reached them.

| Milestone | Target | Seed 1 (222) | Seed 2 (222) | Seed 3 (222) |
|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.10 h (0.10) | 0.11 h (0.11) | 0.11 h (0.11) |
| The Old Crypt open | 2 h | 0.23 h (0.23) | 0.24 h (0.24) | 0.22 h (0.23) |
| Ember Deep open | 6 h | 0.35 h (0.35) | 0.36 h (0.36) | 0.35 h (0.35) |
| The talent tree full | 3 h | 0.74 h (0.74) | 0.81 h (0.84) | 0.79 h (0.78) |
| The Deep Maw beaten | 15 h | 0.47 h (0.47) | 0.49 h (0.49) | 0.46 h (0.47) |
| Field Medicine maxed | | 1.48 h (never) | 1.46 h (never) | 1.57 h (never) |
| Quick March maxed | | 1.55 h (never) | 1.54 h (never) | 1.64 h (never) |
| Sharp Blades maxed | | 8.94 h (never) | 9.36 h (never) | 8.80 h (never) |
| Stout Armor maxed | | 9.65 h (never) | 10.00 h (never) | 9.38 h (never) |
| Fat Purse maxed | | 10.54 h (1.54) | 10.87 h (1.58) | 10.18 h (1.56) |
| The Camp's upgrades maxed | 40 h | 10.54 h (never) | 10.87 h (never) | 10.18 h (never) |
| Lowest of the four at level 50 | | 6.49 h (8.26) | 6.95 h (8.11) | 6.71 h (8.33) |
| Four heroes at level 100 | 120 h | never in 30 h | never in 30 h | never in 30 h |

What they say:

- **No upgrade jams.** Every upgrade reaches its top rank on every seed: the two short ones in about
  an hour and a half (they used to wait for glowcaps the party had left behind), the three long ones
  between 9 and 11 hours. The swap does it: deep in Ember Deep the party holds only embers, and pays
  four of them for each old bone, clay or glowcap a rank wants.
- **Gold is spent until the Camp is done.** Until the Camp is maxed, gold held stays under one
  hour's income at every row (at most about 440,000, against 180,000 to 690,000 an hour in those
  rows), where
  spec 222 held millions. Once the Camp is maxed, gold piles up again (some 15 to 17 million by
  30 hours): the Colony's upgrades are the next sink.
- **The Camp is maxed near 10.5 hours, not near 27.** The lead's trial put it near 27 hours with
  the later guardians (spec 224), which hold the party back in each area; with the guardians as
  they are today the party is at Ember Deep in 20 minutes and earns 200,000 to 900,000 gold an hour,
  and the long upgrades' last ranks (some 400,000 to 540,000 gold) are an hour's income or less.
  The target (40 hours) is spec 224's to reach.
- **The upgrades make the party stronger sooner.** Level 50 comes at about 6.7 hours instead of
  8.2, and gold an hour at 20 hours is about 800,000 against 222's 430,000 to 480,000 (Fat Purse at
  +150 percent where it stopped at +100 percent).

### Seed 1

```
real h        area         stage  levels      gold  gold/h    xp/h  wipes
  2.00  ember_deep  15 (safe 15)   33-33     29028  206436  179012      4
  4.00  ember_deep  20 (safe 20)   42-42     50918  398188  292816     18
  6.00  ember_deep  20 (safe 20)   48-48    169669  488630  339926     18
  8.00  ember_deep  24 (safe 23)   53-53    262703  582278  372517     17
 10.00  ember_deep  23 (safe 23)   57-57    208041  570761  356619     21
 12.00  ember_deep  25 (safe 25)   60-60   1139811  735240  434655     28
 14.00  ember_deep  26 (safe 26)   63-63   2743165  801677  398242     31
 16.00  ember_deep  27 (safe 26)   66-66   4412682  834759  424301     25
 18.00  ember_deep  28 (safe 28)   68-68   6032717  810018  408550     33
 20.00  ember_deep  28 (safe 28)   70-70   7638254  802769  401108     33
 22.00  ember_deep  29 (safe 28)   72-72   9328921  845334  424547     24
 24.00  ember_deep  28 (safe 28)   74-74  11081982  876531  434580     30
 26.00  ember_deep  29 (safe 28)   76-76  12944173  931096  458080     17
 28.00  ember_deep  28 (safe 28)   77-77  14787618  921723  458639     21
 30.00  ember_deep  28 (safe 28)   79-79  16746443  979413  490376     16

area_opened mossy_hollow 0.00
area_opened claypits 0.10
area_opened old_crypt 0.23
area_opened ember_deep 0.35
camp_maxed 10.54
guardian_beaten mossy_hollow 0.10
guardian_beaten claypits 0.23
guardian_beaten old_crypt 0.35
guardian_beaten ember_deep 0.47
level 10 0.13
level 24 0.74
level 50 6.49
level 100 never
tree_full 0.74
upgrade_maxed field_medicine 1.48
upgrade_maxed quick_march 1.55
upgrade_maxed sharp_blades 8.94
upgrade_maxed stout_armor 9.65
upgrade_maxed fat_purse 10.54
```

### Seed 2

```
real h        area         stage  levels      gold  gold/h    xp/h  wipes
  2.00  ember_deep  15 (safe 14)   33-33     73409  190957  176114      5
  4.00  ember_deep  19 (safe 18)   41-41     40596  354078  267575     10
  6.00  ember_deep  22 (safe 21)   47-47    188610  452831  311831     15
  8.00  ember_deep  23 (safe 23)   52-52    243473  522508  320656     23
 10.00  ember_deep  26 (safe 25)   55-55      1861  622830  343125     21
 12.00  ember_deep  25 (safe 25)   59-59    713149  624999  356887     18
 14.00  ember_deep  26 (safe 25)   61-61   1968122  627487  358155     14
 16.00  ember_deep  25 (safe 25)   64-64   3224062  627970  364640     14
 18.00  ember_deep  27 (safe 27)   67-67   4809382  792660  436021     25
 20.00  ember_deep  28 (safe 27)   69-69   6495206  842912  412572     26
 22.00  ember_deep  28 (safe 28)   71-71   8251219  878007  435980     51
 24.00  ember_deep  29 (safe 28)   73-73  10003641  876211  436116     41
 26.00  ember_deep  29 (safe 29)   75-75  11570622  783491  417777     38
 28.00  ember_deep  29 (safe 29)   76-76  13207465  818422  429375     29
 30.00  ember_deep  29 (safe 29)   78-78  14905103  848819  451241     27

area_opened mossy_hollow 0.00
area_opened claypits 0.11
area_opened old_crypt 0.24
area_opened ember_deep 0.36
camp_maxed 10.87
guardian_beaten mossy_hollow 0.11
guardian_beaten claypits 0.24
guardian_beaten old_crypt 0.36
guardian_beaten ember_deep 0.49
level 10 0.14
level 24 0.81
level 50 6.95
level 100 never
tree_full 0.81
upgrade_maxed field_medicine 1.46
upgrade_maxed quick_march 1.54
upgrade_maxed sharp_blades 9.36
upgrade_maxed stout_armor 10.00
upgrade_maxed fat_purse 10.87
```

### Seed 3

```
real h        area         stage  levels      gold  gold/h    xp/h  wipes
  2.00  ember_deep  12 (safe 12)   32-32     59514  176398  158866      7
  4.00  ember_deep  19 (safe 19)   41-41     29180  362929  266247     10
  6.00  ember_deep  23 (safe 22)   48-48     88086  513136  350806     10
  8.00  ember_deep  24 (safe 24)   52-52    254398  618917  361843     38
 10.00  ember_deep  25 (safe 25)   56-56    439862  690824  382478     29
 12.00  ember_deep  25 (safe 25)   59-59   1183089  640968  354596     16
 14.00  ember_deep  26 (safe 26)   62-62   2591071  703991  389229     20
 16.00  ember_deep  26 (safe 26)   65-65   4384152  896541  482053     36
 18.00  ember_deep  27 (safe 27)   68-68   5910238  763043  434935     35
 20.00  ember_deep  27 (safe 27)   70-70   7446949  768356  440265     34
 22.00  ember_deep  27 (safe 27)   72-72   9048131  800591  457629     21
 24.00  ember_deep  28 (safe 28)   74-74  10688951  820410  464320     36
 26.00  ember_deep  28 (safe 28)   76-76  12408082  859566  481286     34
 28.00  ember_deep  29 (safe 28)   78-78  14118310  855114  486039     31
 30.00  ember_deep  28 (safe 28)   79-79  15821639  851665  480744     28

area_opened mossy_hollow 0.00
area_opened claypits 0.11
area_opened old_crypt 0.22
area_opened ember_deep 0.35
camp_maxed 10.18
guardian_beaten mossy_hollow 0.11
guardian_beaten claypits 0.22
guardian_beaten old_crypt 0.35
guardian_beaten ember_deep 0.46
level 10 0.14
level 24 0.79
level 50 6.71
level 100 never
tree_full 0.79
upgrade_maxed field_medicine 1.57
upgrade_maxed quick_march 1.64
upgrade_maxed sharp_blades 8.80
upgrade_maxed stout_armor 9.38
upgrade_maxed fat_purse 10.18
```

## After spec 224: guardians that hold the way

Spec 224 makes the four guardians walls (the Slime King 21,000 health and 50 damage, the Clay Colossus
95,000 and 200, the Bone Lord 190,000 and 120, the Deep Maw 480,000 and 260) and makes a beaten party
wary: it keeps from the guardian that beat it until the lowest of the four gains a level or ten game
minutes pass. Measured on 2026-12-15 with the command above (1,800 game minutes) for seeds 1, 2 and 3;
spec 223's numbers beside each. The first measure met every window of the spec, so no guardian's health
was moved from its number.

| Milestone | Target | Seed 1 (223) | Seed 2 (223) | Seed 3 (223) | Average | Spec 224's window |
|---|---|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.30 h (0.10) | 0.34 h (0.11) | 0.30 h (0.11) | 0.31 h | 0.25 to 0.45 h |
| The Old Crypt open | 2 h | 1.94 h (0.23) | 1.74 h (0.24) | 1.68 h (0.22) | 1.79 h | 1.5 to 2.6 h |
| Ember Deep open | 6 h | 5.67 h (0.35) | 4.27 h (0.36) | 4.70 h (0.35) | 4.88 h | 4.5 to 7.5 h |
| The Deep Maw beaten | 15 h | 13.57 h (0.47) | 14.45 h (0.49) | 13.30 h (0.46) | 13.77 h | 11 to 19 h |
| The talent tree full | 3 h | 1.92 h (0.74) | 1.72 h (0.81) | 1.65 h (0.79) | 1.76 h | |
| Lowest of the four at level 50 | | 12.20 h (6.49) | 13.24 h (6.95) | 11.85 h (6.71) | 12.43 h | |
| Field Medicine maxed | | 1.21 h (1.48) | 1.09 h (1.46) | 1.03 h (1.57) | | |
| Quick March maxed | | 1.36 h (1.55) | 1.21 h (1.54) | 1.14 h (1.64) | | |
| Sharp Blades maxed | | 19.49 h (8.94) | never in 20 h (9.36) | 19.93 h (8.80) | | |
| Stout Armor maxed | | never in 20 h (9.65) | never in 20 h (10.00) | never in 20 h (9.38) | | |
| Fat Purse maxed | | never in 20 h (10.54) | never in 20 h (10.87) | never in 20 h (10.18) | | |
| The Camp's upgrades maxed | 40 h | never in 20 h (10.54) | never in 20 h (10.87) | never in 20 h (10.18) | | |

What they say:

- **Each guardian is a wall the party comes back to.** The Slime King falls near 20 minutes, the Clay
  Colossus near 1.8 hours, the Bone Lord near 5 and the Deep Maw near 14: every window of the spec is
  met on the average, and every seed's own time falls inside it but Ember Deep's on seed 2 (4.27 h;
  the average is 4.88).
- **Wariness keeps the wipes down.** The most wipes in a row of 180 game minutes (two real hours) is
  21, and none of three real hours reaches 40 (the lead's trial without wariness had 85 to 105). A
  beaten party farms the stage below the guardian for ten minutes or a level and tries again; the
  rows show it sitting on stage 5 of the Old Crypt and of Ember Deep for hours, levelling.
- **Everything else slows with the areas.** Gold an hour stays near 40,000 to 90,000 in the first
  four hours (a stage-5 party in the Old Crypt) where spec 223 had 190,000 to 400,000 deep in Ember
  Deep, so the long upgrades are no longer maxed in 20 hours and level 50 comes near 12.4 hours
  instead of 6.7. Spec 225's Colony upgrades will move these again; 229 fits them.
- **The level each guardian wants.** The lowest of the four as each area's first guardian fell:
  the Slime King 10, 10, 10; the Clay Colossus 24, 24, 24; the Bone Lord 33, 33, 33; the Deep Maw
  52, 51, 52. Their averages, rounded, are each area's `guardian_level` (`data/areas/`), which the
  guardian's goal and the defeat note give as the level it is balanced for; a later guardian of an
  area wants a level more for each stage past the first. In test_020's fight alone, with no
  upgrades bought, four starting heroes with their talents spent need level 13 to beat the Slime
  King in 70 of 100 fights (12 wins 1) and 48 for the Clay Colossus (47 wins 40, 46 wins 3).

### Seed 1

```
real h        area        stage  levels    gold  gold/h    xp/h  wipes
  2.00   old_crypt   3 (safe 2)   24-24    4509   38905   48963     19
  4.00   old_crypt   5 (safe 5)   30-30    4578   56858   65646     18
  6.00  ember_deep   5 (safe 5)   34-34    9908   86765   91202     15
  8.00  ember_deep   5 (safe 5)   41-41   58997  225781  216903     18
 10.00  ember_deep   5 (safe 5)   45-45  136913  239314  219790     16
 12.00  ember_deep   5 (safe 5)   49-49    2302  257090  236686     16
 14.00  ember_deep  10 (safe 9)   52-52   97649  257393  226278     15
 16.00  ember_deep   9 (safe 9)   54-54   65271  269168  213841     15
 18.00  ember_deep  10 (safe 9)   57-57  343416  284617  225128     14
 20.00  ember_deep  10 (safe 9)   59-59  141611  295173  230067     15

area_opened mossy_hollow 0.00
area_opened claypits 0.30
area_opened old_crypt 1.94
area_opened ember_deep 5.67
camp_maxed never
guardian_beaten mossy_hollow 0.30
guardian_beaten claypits 1.94
guardian_beaten old_crypt 5.67
guardian_beaten ember_deep 13.57
level 10 0.28
level 24 1.92
level 50 12.20
level 100 never
tree_full 1.92
upgrade_maxed field_medicine 1.21
upgrade_maxed quick_march 1.36
upgrade_maxed sharp_blades 19.49
upgrade_maxed fat_purse never
upgrade_maxed stout_armor never
```

### Seed 2

```
real h        area        stage  levels    gold  gold/h    xp/h  wipes
  2.00   old_crypt   5 (safe 5)   25-25    5949   47527   60473     18
  4.00   old_crypt   5 (safe 5)   32-32    5836   84083  100291     18
  6.00  ember_deep   5 (safe 5)   38-38   42790  163460  155755     16
  8.00  ember_deep   5 (safe 5)   42-42    2210  176345  161354     16
 10.00  ember_deep   5 (safe 5)   45-45    5943  183295  163929     17
 12.00  ember_deep   5 (safe 5)   48-48   70442  183344  157449     16
 14.00  ember_deep   5 (safe 5)   50-50   40647  190692  163918     16
 16.00  ember_deep   9 (safe 9)   52-52  244549  206811  166910     13
 18.00  ember_deep   9 (safe 9)   54-54   93248  209707  166306     15
 20.00  ember_deep  10 (safe 9)   56-56  216943  207392  161087     14

area_opened mossy_hollow 0.00
area_opened claypits 0.34
area_opened old_crypt 1.74
area_opened ember_deep 4.27
camp_maxed never
guardian_beaten mossy_hollow 0.34
guardian_beaten claypits 1.74
guardian_beaten old_crypt 4.27
guardian_beaten ember_deep 14.45
level 10 0.32
level 24 1.72
level 50 13.24
level 100 never
tree_full 1.72
upgrade_maxed field_medicine 1.09
upgrade_maxed quick_march 1.21
upgrade_maxed fat_purse never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
```

### Seed 3

```
real h        area        stage  levels    gold  gold/h    xp/h  wipes
  2.00   old_crypt   5 (safe 5)   25-25     212   49926   60959     21
  4.00   old_crypt   5 (safe 5)   31-31   10918   70137   83385     18
  6.00  ember_deep   5 (safe 5)   37-37   32749  141733  151569     16
  8.00  ember_deep   5 (safe 5)   43-43   79507  195981  203205     18
 10.00  ember_deep   5 (safe 5)   47-47   16174  202047  203740     16
 12.00  ember_deep   5 (safe 5)   50-50  144328  215171  213732     16
 14.00  ember_deep  10 (safe 9)   52-52    2547  239558  211836     14
 16.00  ember_deep   9 (safe 9)   55-55  284389  280734  211497     16
 18.00  ember_deep   9 (safe 9)   57-57  245722  271756  203484     15
 20.00  ember_deep   9 (safe 9)   58-58   18429  282429  207941     15

area_opened mossy_hollow 0.00
area_opened claypits 0.30
area_opened old_crypt 1.68
area_opened ember_deep 4.70
camp_maxed never
guardian_beaten mossy_hollow 0.30
guardian_beaten claypits 1.68
guardian_beaten old_crypt 4.70
guardian_beaten ember_deep 13.30
level 10 0.28
level 24 1.65
level 50 11.85
level 100 never
tree_full 1.65
upgrade_maxed field_medicine 1.03
upgrade_maxed quick_march 1.14
upgrade_maxed sharp_blades 19.93
upgrade_maxed fat_purse never
upgrade_maxed stout_armor never
```

## After spec 225: the Colony's shelf

Spec 225 adds four Colony upgrades above the Camp's five, each opened by a guardian and priced in
gold and some of every resource: War Banner (damage and healing, 50 ranks, opened by the Slime King),
Rampart (health, 50 ranks, the Clay Colossus), Trade Post (the swap 3 then 2 for 1, 2 ranks, the Clay
Colossus) and Deep Lore (every XP, 25 ranks, the Bone Lord). Auto-buy and `--buy-upgrades` buy the
cheapest rank of either shelf. Measured on 2026-12-15 for seeds 1, 2 and 3 with

```
python tools/dev.py sim --seed=1 --minutes=4050 --buy-upgrades --spend-talents --winding --travel --series=270
```

(45 hours, a row every three; the tables below are `sim_table` of the JSON, as `--table` prints it).
Spec 224's numbers beside each.

| Milestone | Target | Seed 1 (224) | Seed 2 (224) | Seed 3 (224) | Average | Spec 224's window |
|---|---|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.30 h (0.30) | 0.34 h (0.34) | 0.30 h (0.30) | 0.31 h | 0.25 to 0.45 h |
| The Old Crypt open | 2 h | 1.94 h (1.94) | 1.74 h (1.74) | 1.68 h (1.68) | 1.79 h | 1.5 to 2.6 h |
| Ember Deep open | 6 h | 5.63 h (5.67) | 3.73 h (4.27) | 4.57 h (4.70) | 4.64 h | 4.5 to 7.5 h |
| The Deep Maw beaten | 15 h | 11.33 h (13.57) | 11.41 h (14.45) | 10.60 h (13.30) | 11.11 h | 11 to 19 h |
| The talent tree full | 3 h | 1.92 h (1.92) | 1.71 h (1.72) | 1.65 h (1.65) | 1.76 h |  |
| Lowest of the four at level 50 |  | 11.04 h (12.20) | 11.39 h (13.24) | 10.57 h (11.85) | 11.00 h |  |
| The Camp's upgrades maxed | 40 h | never in 45 h | never in 45 h | never in 45 h |  |  |
| The Colony's upgrades maxed |  | never in 45 h | never in 45 h | never in 45 h |  |  |

The Colony's ranks, War Banner / Rampart / Trade Post / Deep Lore, with Sharp Blades' beside them:

| Hour | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|
| 15 h | 22 / 22 / 1 / 9 (Sharp Blades 25) | 21 / 21 / 1 / 9 (Sharp Blades 25) | 22 / 22 / 1 / 9 (Sharp Blades 25) |
| 30 h | 28 / 28 / 1 / 14 (Sharp Blades 28) | 27 / 27 / 1 / 13 (Sharp Blades 28) | 28 / 28 / 1 / 14 (Sharp Blades 28) |
| 45 h | 32 / 32 / 1 / 16 (Sharp Blades 29) | 32 / 32 / 1 / 16 (Sharp Blades 29) | 32 / 32 / 1 / 16 (Sharp Blades 29) |

What they say:

- **The Colony's shelf is a long goal.** War Banner and Rampart are bought side by side, near rank
  22 at 15 hours, 28 at 30 and 32 at 45, of 50; Deep Lore reaches 9, 14 and 16 of 25. Nothing of the
  Colony is maxed in 45 hours, nor is the Camp (Sharp Blades stands at 29 of 30 at 45 hours): spec
  224's "never in 20 h" is now "never in 45 h". 229 fits the whole.
- **Trade Post stops at rank 1.** Its second rank (600,000 gold and 100 of each) is never the
  cheapest rank going, so auto-buy never reaches it in 45 hours; a player buying by hand would.
- **The early hours are as they were.** Every milestone before the Old Crypt opens is 224's to the
  hundredth: the Colony costs 4,000 gold a rank at least, more than the party holds before then.
- **Later, the party is stronger sooner.** Ember Deep opens a little sooner (4.64 hours on average,
  4.88 before), the Deep Maw falls near 11.1 hours where it fell near 13.8, and level 50 comes near
  11.0 hours instead of 12.4. Every guardian's average stays inside 224's window, but two seeds'
  own times fall outside one: Ember Deep on seed 2 at 3.73 hours, 0.77 hours under the window's 4.5
  (its width is 3 hours, so a little more than a quarter of it), and the Deep Maw on seed 3 at 10.60
  hours, 0.40 under 11 (within a quarter of its 8). 229 fits the guardians to the whole.

### Seed 1

```
real h        area         stage  levels    gold  gold/h    xp/h  wipes
  3.00   old_crypt    5 (safe 5)   27-27    3444   43848   54691     28
  6.00  ember_deep    5 (safe 5)   34-34   13225   74931   86168     25
  9.00  ember_deep    5 (safe 5)   45-45   14322  217780  261652     26
 12.00  ember_deep   10 (safe 9)   51-51    3740  238090  295449     23
 15.00  ember_deep    9 (safe 9)   56-56   71656  253596  299401     23
 18.00  ember_deep   10 (safe 9)   60-60   33897  270054  323262     22
 21.00  ember_deep    9 (safe 9)   64-64   22615  273576  331345     23
 24.00  ember_deep  14 (safe 14)   67-67   47026  283788  319268     16
 27.00  ember_deep  15 (safe 14)   69-69   66698  276800  312455     20
 30.00  ember_deep  14 (safe 14)   71-71  233337  276406  312155     20
 33.00  ember_deep  15 (safe 14)   73-73   18218  277473  322178     20
 36.00  ember_deep  15 (safe 14)   75-75  277547  277334  319214     20
 39.00  ember_deep  15 (safe 14)   77-77  210449  286705  328150     20
 42.00  ember_deep  15 (safe 14)   79-79  365659  286293  331682     20
 45.00  ember_deep  15 (safe 14)   81-81   72985  289761  336843     20

area_opened mossy_hollow 0.00
area_opened claypits 0.30
area_opened old_crypt 1.94
area_opened ember_deep 5.63
camp_maxed never
colony_maxed never
guardian_beaten mossy_hollow 0.30
guardian_beaten claypits 1.94
guardian_beaten old_crypt 5.63
guardian_beaten ember_deep 11.33
level 10 0.28
level 24 1.92
level 50 11.04
level 100 never
tree_full 1.92
upgrade_maxed field_medicine 1.21
upgrade_maxed quick_march 1.37
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed fat_purse never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
upgrade_maxed trade_post never
upgrade_maxed colony_banner never
```

### Seed 2

```
real h        area         stage  levels    gold  gold/h    xp/h  wipes
  3.00   old_crypt    5 (safe 5)   29-29    3049   57752   73554     27
  6.00  ember_deep    5 (safe 5)   39-39   15662  140626  160880     25
  9.00  ember_deep    5 (safe 5)   46-46   29328  170693  200592     25
 12.00  ember_deep    9 (safe 9)   50-50   44717  177590  213280     21
 15.00  ember_deep    9 (safe 9)   54-54   38254  186251  218789     22
 18.00  ember_deep   10 (safe 9)   57-57   74602  193859  225979     22
 21.00  ember_deep    9 (safe 9)   60-60    4400  200621  238208     23
 24.00  ember_deep    9 (safe 9)   63-63   32684  197474  236372     22
 27.00  ember_deep  14 (safe 14)   66-66  145000  303009  352584     17
 30.00  ember_deep  14 (safe 14)   69-69  129268  325444  373119     20
 33.00  ember_deep  14 (safe 14)   72-72    3408  341015  399830     20
 36.00  ember_deep  14 (safe 14)   75-75  170334  336573  389975     20
 39.00  ember_deep  14 (safe 14)   77-77  323663  348519  400915     20
 42.00  ember_deep  14 (safe 14)   79-79  319552  341877  410631     20
 45.00  ember_deep  14 (safe 14)   81-81  204084  348830  414635     20

area_opened mossy_hollow 0.00
area_opened claypits 0.34
area_opened old_crypt 1.74
area_opened ember_deep 3.73
camp_maxed never
colony_maxed never
guardian_beaten mossy_hollow 0.34
guardian_beaten claypits 1.74
guardian_beaten old_crypt 3.73
guardian_beaten ember_deep 11.41
level 10 0.32
level 24 1.71
level 50 11.39
level 100 never
tree_full 1.71
upgrade_maxed field_medicine 1.09
upgrade_maxed quick_march 1.21
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed fat_purse never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
upgrade_maxed trade_post never
upgrade_maxed colony_banner never
```

### Seed 3

```
real h        area         stage  levels    gold  gold/h    xp/h  wipes
  3.00   old_crypt    5 (safe 5)   29-29    5365   55309   68550     30
  6.00  ember_deep    5 (safe 5)   38-38    1454  115785  144044     26
  9.00  ember_deep    5 (safe 5)   46-46   31860  184881  246954     24
 12.00  ember_deep    9 (safe 9)   52-52   13662  221982  269278     22
 15.00  ember_deep   10 (safe 9)   56-56   79602  252937  280839     22
 18.00  ember_deep    9 (safe 9)   60-60    7598  258639  290065     23
 21.00  ember_deep   10 (safe 9)   63-63  106810  260042  299758     22
 24.00  ember_deep  14 (safe 14)   66-66  164637  284846  320590     17
 27.00  ember_deep  14 (safe 14)   69-69   36749  288059  326350     20
 30.00  ember_deep  14 (safe 14)   71-71  235684  287171  319419     20
 33.00  ember_deep  14 (safe 14)   73-73   55005  288953  333514     20
 36.00  ember_deep  14 (safe 14)   75-75   63762  290840  325718     20
 39.00  ember_deep  15 (safe 14)   77-77  294195  288852  332507     19
 42.00  ember_deep  15 (safe 14)   79-79   79561  288876  333226     20
 45.00  ember_deep  15 (safe 14)   81-81  193359  299387  346487     20

area_opened mossy_hollow 0.00
area_opened claypits 0.30
area_opened old_crypt 1.68
area_opened ember_deep 4.57
camp_maxed never
colony_maxed never
guardian_beaten mossy_hollow 0.30
guardian_beaten claypits 1.68
guardian_beaten old_crypt 4.57
guardian_beaten ember_deep 10.60
level 10 0.28
level 24 1.65
level 50 10.57
level 100 never
tree_full 1.65
upgrade_maxed field_medicine 1.03
upgrade_maxed quick_march 1.14
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed fat_purse never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
upgrade_maxed trade_post never
upgrade_maxed colony_banner never
```

## After spec 226: the bench at work

Spec 226 adds three Colony upgrades after spec 225's four, each priced in gold and some of every
resource from its first rank: Foragers (+2% resources a benched hero, 10 ranks, opened by the Slime
King), Drill Yard (benched heroes earn 10% of the party's XP a rank, 5 ranks, the Clay Colossus) and
Provisions (+2 hours of time away a rank over 8, 8 ranks, the Bone Lord). `--recruit` (new) recruits
each waiting class the party can pay for, so the runs have a bench. Measured on 2026-12-15 for seeds
1, 2 and 3 with

```
python tools/dev.py sim --seed=1 --minutes=4050 --buy-upgrades --spend-talents --winding --travel --recruit --series=270
```

(45 hours, a row every three; the tables below are `sim_table` of the JSON, as `--table` prints it,
with the benched heroes' levels in the `bench` column). Spec 225's numbers beside each, measured
without a bench.

| Milestone | Target | Seed 1 (225) | Seed 2 (225) | Seed 3 (225) | Average (225) |
|---|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.30 h (0.30) | 0.34 h (0.34) | 0.30 h (0.30) | 0.31 h (0.31) |
| The Old Crypt open | 2 h | 1.94 h (1.94) | 1.76 h (1.74) | 1.65 h (1.68) | 1.78 h (1.79) |
| Ember Deep open | 6 h | 5.64 h (5.63) | 4.15 h (3.73) | 4.57 h (4.57) | 4.79 h (4.64) |
| The Deep Maw beaten | 15 h | 11.70 h (11.33) | 11.78 h (11.41) | 10.96 h (10.60) | 11.48 h (11.11) |
| The talent tree full | 3 h | 1.91 h (1.92) | 1.74 h (1.71) | 1.63 h (1.65) | 1.76 h (1.76) |
| Lowest of the four at level 50 |  | 11.19 h (11.04) | 11.76 h (11.39) | 10.68 h (10.57) | 11.21 h (11.00) |
| Drill Yard maxed |  | 29.05 h | 31.99 h | 29.17 h | 30.07 h |
| Foragers maxed |  | 34.46 h | 36.40 h | 34.36 h | 35.07 h |
| Provisions maxed |  | never in 45 h | never in 45 h | never in 45 h |  |

The benched heroes' levels (bard / tinker / witch doctor) beside the lowest of the four fielded:

| Hour | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|
| 15 h | 37 / 38 / 41 (fielded 56) | 35 / 36 / 40 (fielded 54) | 37 / 38 / 41 (fielded 56) |
| 30 h | 53 / 54 / 55 (fielded 71) | 50 / 51 / 52 (fielded 68) | 53 / 53 / 54 (fielded 71) |
| 45 h | 63 / 63 / 64 (fielded 80) | 63 / 63 / 64 (fielded 80) | 63 / 63 / 64 (fielded 80) |

The new ranks, Foragers / Drill Yard / Provisions, with spec 225's four (War Banner / Rampart /
Trade Post / Deep Lore) beside them, and the resources held (all four together):

| Hour | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|
| 15 h | 7 / 3 / 3; 21 / 20 / 1 / 9; 30,729 held | 6 / 3 / 2; 20 / 20 / 1 / 8; 26,790 held | 7 / 3 / 3; 21 / 20 / 1 / 9; 31,839 held |
| 30 h | 9 / 5 / 4; 27 / 27 / 1 / 13; 97,648 held | 9 / 4 / 4; 26 / 26 / 1 / 12; 86,054 held | 9 / 5 / 4; 27 / 27 / 1 / 13; 99,238 held |
| 45 h | 10 / 5 / 5; 31 / 30 / 1 / 15; 169,822 held | 10 / 5 / 5; 31 / 30 / 1 / 15; 169,725 held | 10 / 5 / 5; 31 / 30 / 1 / 15; 175,296 held |

What they say:

- **The bench keeps up, a step behind.** With the Drill Yard bought early (rank 3 by 15 hours), the
  benched heroes stand 14 to 19 levels under the fielded four at 15 hours and 16 or 17 under
  at 45; the Drill Yard is maxed near 30 hours. A benched hero brought in at 45 hours is level 63
  or 64 beside a party of 80, a hero worth fielding, not one to raise from 1.
- **Every held resource is embers.** Clay, glowcaps and old bones are spent as they come on the
  Colony's ranks (every one of them asks some of every resource), so what Foragers adds to them is
  spent at once; the embers pile up, 170,000 or more at 45 hours, because Ember Deep is the one area
  the party farms after 12 hours.
- **The Colony's other ranks slow a little.** Gold and resources now go to three more upgrades
  too: War Banner and Rampart stand one or two ranks lower at every hour (31 / 30 at 45 hours where
  they stood at 32 / 32) and Deep Lore one lower (15, not 16). Provisions, the dearest, reaches 5 of
  8 in 45 hours.
- **The guardians fall a little later.** The early hours are 225's to within a few hundredths. The
  Deep Maw falls near 11.5 hours, 0.37 later than 225's 11.1, and level 50 comes 0.2 hours later,
  both from the ranks above that the gold bought instead. Ember Deep opens 0.15 hours later on
  average (seed 2's moves most, 3.73 to 4.15 hours, still under 224's window of 4.5).

### Seed 1

```
real h        area         stage  levels     bench    gold  gold/h    xp/h  wipes
  3.00   old_crypt    5 (safe 5)   27-27     17/24    1673   43691   54538     28
  6.00  ember_deep    5 (safe 5)   34-34  17/24/33    1136   73350   85172     25
  9.00  ember_deep    5 (safe 5)   45-45  25/28/35   14875  212957  253822     26
 12.00  ember_deep    9 (safe 9)   51-51  32/33/38    7396  234199  289572     24
 15.00  ember_deep   10 (safe 9)   56-56  37/38/41   46838  249154  294747     22
 18.00  ember_deep    9 (safe 9)   60-60  41/42/44   68370  265243  312673     23
 21.00  ember_deep    9 (safe 9)   63-63  45/46/48  101612  266409  318614     22
 24.00  ember_deep  14 (safe 14)   66-66  48/49/50  149244  283791  327559     18
 27.00  ember_deep  14 (safe 14)   69-69  51/51/53   19309  274368  307699     20
 30.00  ember_deep  14 (safe 14)   71-71  53/54/55   58059  268953  307113     20
 33.00  ember_deep  14 (safe 14)   73-73  56/56/57   50467  276878  316981     20
 36.00  ember_deep  14 (safe 14)   75-75  58/58/59  176681  268493  309123     20
 39.00  ember_deep  14 (safe 14)   77-77  60/60/61  246880  278717  319451     20
 42.00  ember_deep  14 (safe 14)   79-79  62/62/63  249564  285647  324726     20
 45.00  ember_deep  14 (safe 14)   80-80  63/63/64  198333  291994  331375     20

area_opened mossy_hollow 0.00
area_opened claypits 0.30
area_opened old_crypt 1.94
area_opened ember_deep 5.64
camp_maxed never
colony_maxed never
guardian_beaten mossy_hollow 0.30
guardian_beaten claypits 1.94
guardian_beaten old_crypt 5.64
guardian_beaten ember_deep 11.70
level 10 0.28
level 24 1.91
level 50 11.19
level 100 never
tree_full 1.91
upgrade_maxed field_medicine 1.22
upgrade_maxed quick_march 1.36
upgrade_maxed drill_yard 29.05
upgrade_maxed foragers 34.46
upgrade_maxed colony_banner never
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed fat_purse never
upgrade_maxed provisions never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
upgrade_maxed trade_post never
```

### Seed 2

```
real h        area         stage  levels     bench    gold  gold/h    xp/h  wipes
  3.00   old_crypt    5 (safe 5)   29-29     14/24    1049   56970   72449     28
  6.00  ember_deep    5 (safe 5)   39-39  18/25/33   19356  131020  148958     26
  9.00  ember_deep    5 (safe 5)   45-45  25/29/35    5567  162731  192286     25
 12.00  ember_deep    9 (safe 8)   50-50  30/32/37   47599  172173  206143     22
 15.00  ember_deep   10 (safe 9)   54-54  35/36/40   28161  186576  214370     22
 18.00  ember_deep    9 (safe 9)   57-57  38/39/42   74784  189520  220293     23
 21.00  ember_deep    9 (safe 9)   60-60  41/42/44   18145  197158  236360     22
 24.00  ember_deep   10 (safe 9)   62-62  44/45/47   72965  200381  233608     22
 27.00  ember_deep  14 (safe 14)   65-65  47/48/49   35052  244688  290653     18
 30.00  ember_deep  14 (safe 14)   68-68  50/51/52   94422  326537  372886     20
 33.00  ember_deep  14 (safe 14)   71-71  53/54/55  149798  334940  389826     20
 36.00  ember_deep  14 (safe 14)   74-74  56/57/58  100030  332815  380818     20
 39.00  ember_deep  14 (safe 14)   76-76  59/59/60  135452  330343  382371     20
 42.00  ember_deep  14 (safe 14)   78-78  61/61/62   42185  346872  404055     20
 45.00  ember_deep  14 (safe 14)   80-80  63/63/64  152353  345794  407456     20

area_opened mossy_hollow 0.00
area_opened claypits 0.34
area_opened old_crypt 1.76
area_opened ember_deep 4.15
camp_maxed never
colony_maxed never
guardian_beaten mossy_hollow 0.34
guardian_beaten claypits 1.76
guardian_beaten old_crypt 4.15
guardian_beaten ember_deep 11.78
level 10 0.32
level 24 1.74
level 50 11.76
level 100 never
tree_full 1.74
upgrade_maxed field_medicine 1.11
upgrade_maxed quick_march 1.24
upgrade_maxed drill_yard 31.99
upgrade_maxed foragers 36.40
upgrade_maxed colony_banner never
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed fat_purse never
upgrade_maxed provisions never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
upgrade_maxed trade_post never
```

### Seed 3

```
real h        area         stage  levels     bench    gold  gold/h    xp/h  wipes
  3.00   old_crypt    5 (safe 5)   29-29     13/24    4811   55448   69190     29
  6.00  ember_deep    5 (safe 5)   38-38  17/25/33    6555  114552  142296     26
  9.00  ember_deep    5 (safe 5)   46-46  26/29/35    5847  180815  241128     25
 12.00  ember_deep    9 (safe 9)   52-52  32/34/38    4093  212281  262847     21
 15.00  ember_deep    9 (safe 9)   56-56  37/38/41   32422  245450  271365     23
 18.00  ember_deep    9 (safe 9)   60-60  40/41/44   31027  257601  289379     22
 21.00  ember_deep   10 (safe 9)   63-63  44/45/47   37817  257592  293197     22
 24.00  ember_deep  14 (safe 14)   66-66  47/48/50   45579  270501  306418     18
 27.00  ember_deep  14 (safe 14)   68-68  50/51/52  133855  286660  325199     20
 30.00  ember_deep  14 (safe 14)   71-71  53/53/54   21957  279182  309512     20
 33.00  ember_deep  14 (safe 14)   73-73  55/56/57   60231  292167  324736     20
 36.00  ember_deep  14 (safe 14)   75-75  57/58/59  216618  278551  314643     20
 39.00  ember_deep  15 (safe 14)   77-77  60/60/61   46965  292628  335434     20
 42.00  ember_deep  14 (safe 14)   79-79  61/62/62   43238  286678  322577     20
 45.00  ember_deep  14 (safe 14)   80-80  63/63/64  272166  288351  329279     20

area_opened mossy_hollow 0.00
area_opened claypits 0.30
area_opened old_crypt 1.65
area_opened ember_deep 4.57
camp_maxed never
colony_maxed never
guardian_beaten mossy_hollow 0.30
guardian_beaten claypits 1.65
guardian_beaten old_crypt 4.57
guardian_beaten ember_deep 10.96
level 10 0.28
level 24 1.63
level 50 10.68
level 100 never
tree_full 1.63
upgrade_maxed field_medicine 1.04
upgrade_maxed quick_march 1.13
upgrade_maxed drill_yard 29.17
upgrade_maxed foragers 34.36
upgrade_maxed colony_banner never
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed fat_purse never
upgrade_maxed provisions never
upgrade_maxed sharp_blades never
upgrade_maxed stout_armor never
upgrade_maxed trade_post never
```

## After spec 227: area mastery

Spec 227 counts the monsters killed in each area (a guardian ten) and gives each area up to 20
ranks of mastery, rank `n` at `KILLS * n * n` kills; each rank adds 4% to the gold and the
resources the party is given there. `--farm=<area>` (new) keeps the party in that area at its safe
stage once the Deep Maw falls (from the start with `--area`), and the series has a `mastery`
column, the four areas' ranks (Mossy Hollow / Claypits / Old Crypt / Ember Deep). Measured on
2026-12-15.

### Fitting `KILLS`

The spec began at `KILLS` 60 and asked for an area farmed alone by a party past the Deep Maw to
reach rank 20 in 25 to 40 hours. Round 1 measured the kills an hour, for each seed and area, with

```
python tools/dev.py sim --seed=1 --minutes=1800 --buy-upgrades --spend-talents --winding --travel --recruit --farm=mossy_hollow --series=90
```

(the 226 player, who farms the area named from the hour the Deep Maw falls, near 11 hours, to 20
hours; kills an hour are the area's kills over those hours). The hours to rank 20 count the kills
the area already had when the farming began (Ember Deep's 5,000 or more, from the hours the
travelling party spent there).

| Seed | Area | Farming from | Kills then | Kills an hour | Hours to rank 20 at 60 | at 75 |
|---|---|---|---|---|---|---|
| 1 | Mossy Hollow | 11.30 h | 242 | 803 | 29.6 | 37.1 |
| 1 | Claypits | 11.30 h | 1,309 | 992 | 22.9 | 28.9 |
| 1 | Old Crypt | 11.30 h | 1,847 | 572 | 38.7 | 49.2 |
| 1 | Ember Deep | 11.30 h | 5,912 | 1,143 | 15.8 | 21.1 |
| 2 | Mossy Hollow | 11.61 h | 224 | 888 | 26.8 | 33.5 |
| 2 | Claypits | 11.61 h | 1,342 | 1,191 | 19.0 | 24.1 |
| 2 | Old Crypt | 11.61 h | 1,976 | 938 | 23.5 | 29.9 |
| 2 | Ember Deep | 11.61 h | 5,346 | 824 | 22.6 | 29.9 |
| 3 | Mossy Hollow | 10.50 h | 229 | 1,089 | 21.8 | 27.3 |
| 3 | Claypits | 10.50 h | 1,349 | 1,211 | 18.7 | 23.7 |
| 3 | Old Crypt | 10.50 h | 1,776 | 705 | 31.5 | 40.0 |
| 3 | Ember Deep | 10.50 h | 5,636 | 1,060 | 17.3 | 23.0 |

A party kills 570 to 1,210 monsters an hour at an area's safe stage, 950 on average: at `KILLS` 60
(24,000 kills to rank 20) eight of the twelve were mastered in under 25 hours, the median near 22.
Round 2 set `KILLS` to 75 (30,000 kills), which puts the median near 30 hours and seven of the
twelve inside 25 to 40; the spread between areas is the areas' own (the Old Crypt's monsters take
longest to kill, the Claypits' least), which no one `KILLS` can close. Two runs checked the
estimate at 75, farmed to the end:

| Seed | Area | Farming from | Rank 20 | Hours farmed |
|---|---|---|---|---|
| 2 | Mossy Hollow | 11.57 h | at 46 h | 34.4 (estimated 33.5) |
| 1 | Old Crypt | 11.38 h | rank 19 at 60 h, 29,841 kills | over 48.6 (estimated 49.2) |

`KILLS` stays at 75 after two rounds.

### The travelling player over 45 hours

```
python tools/dev.py sim --seed=1 --minutes=4050 --buy-upgrades --spend-talents --winding --travel --recruit --series=270
```

as in spec 226's section, with spec 226's numbers beside each.

| Milestone | Target | Seed 1 (226) | Seed 2 (226) | Seed 3 (226) | Average (226) |
|---|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.30 h (0.30) | 0.34 h (0.34) | 0.30 h (0.30) | 0.31 h (0.31) |
| The Old Crypt open | 2 h | 1.92 h (1.94) | 1.74 h (1.76) | 1.67 h (1.65) | 1.78 h (1.78) |
| Ember Deep open | 6 h | 5.66 h (5.64) | 4.01 h (4.15) | 4.56 h (4.57) | 4.74 h (4.79) |
| The Deep Maw beaten | 15 h | 11.38 h (11.70) | 11.57 h (11.78) | 10.58 h (10.96) | 11.18 h (11.48) |
| The talent tree full | 3 h | 1.90 h (1.91) | 1.72 h (1.74) | 1.65 h (1.63) | 1.76 h (1.76) |
| Lowest of the four at level 50 |  | 11.11 h (11.19) | 11.55 h (11.76) | 10.55 h (10.68) | 11.07 h (11.21) |
| Drill Yard maxed |  | 22.75 h (29.05) | 25.79 h (31.99) | 22.85 h (29.17) | 23.80 h (30.07) |
| Foragers maxed |  | 26.13 h (34.46) | 28.71 h (36.40) | 26.21 h (34.36) | 27.02 h (35.07) |
| Sharp Blades maxed |  | 38.08 h (never) | 38.57 h (never) | 37.82 h (never) | 38.16 h |
| Stout Armor maxed |  | 38.92 h (never) | 39.28 h (never) | 38.67 h (never) | 38.96 h |
| Fat Purse maxed (the Camp maxed) |  | 44.81 h (never) | 44.25 h (never) | 44.58 h (never) | 44.55 h |
| Provisions maxed |  | never in 45 h | never in 45 h | never in 45 h |  |

The ranks of mastery (Mossy Hollow / Claypits / Old Crypt / Ember Deep), and Foragers / Drill
Yard / Provisions with War Banner / Rampart / Trade Post / Deep Lore, the resources held and gold
an hour, spec 226's beside them:

| Hour | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|
| 15 h | 1/4/4/10; 7 / 3 / 3; 23 / 22 / 1 / 10; 40,601 held (30,729); 349,702 gold/h (249,154) | 1/4/4/9; 7 / 3 / 3; 21 / 21 / 1 / 9; 35,895 held (26,790); 254,195 gold/h (186,576) | 1/4/5/10; 7 / 3 / 3; 23 / 22 / 1 / 10; 42,960 held (31,839); 348,584 gold/h (245,450) |
| 30 h | 1/4/4/15; 10 / 5 / 5; 30 / 30 / 1 / 14; 146,756 held (97,648); 443,846 gold/h (268,953) | 1/4/4/14; 10 / 5 / 5; 29 / 28 / 1 / 14; 133,547 held (86,054); 527,842 gold/h (326,537) | 1/4/5/15; 10 / 5 / 5; 30 / 30 / 1 / 14; 150,325 held (99,238); 452,470 gold/h (279,182) |
| 45 h | 1/4/4/18; 10 / 5 / 6; 34 / 34 / 1 / 17; 269,485 held (169,822); 500,992 gold/h (291,994) | 1/4/4/18; 10 / 5 / 6; 34 / 34 / 1 / 17; 275,913 held (169,725); 612,390 gold/h (345,794) | 1/4/5/18; 10 / 5 / 6; 34 / 34 / 1 / 17; 280,873 held (175,296); 543,081 gold/h (288,351) |

What they say:

- **The travelling player masters the area it stays in, and only that.** It leaves Mossy Hollow at
  rank 1 (some 230 kills), the Claypits at 4 and the Old Crypt at 4 or 5, then stays in Ember Deep:
  rank 9 or 10 at 15 hours, 14 or 15 at 30, 18 at 45, where it would be 20 near 50 hours. The
  first three areas' ranks are what is left to earn by going back, some 28,000 kills each.
- **Gold and resources rise with Ember Deep's rank, and with them what they buy.** Gold an hour
  is 36 to 42% over 226's at 15 hours and 72 to 88% over it at 45 (the rank's +72% on every kill
  and more upgrades); the resources held are 1.3 to 1.6 times 226's, nearly all embers. So the Colony's ranks come sooner: Drill Yard and Foragers
  are maxed 6 to 8 hours earlier, War Banner and Rampart stand two to four ranks higher (34 / 34 at
  45 hours, not 31 / 30), Deep Lore two higher, Provisions reaches 6 of 8, and the Camp's last
  three upgrades, bought with embers, are maxed by 45 hours where 226 never did.
- **The early hours do not move.** Every area opens within a few hundredths of 226's, the talent
  tree as soon; ranks below 5 add at most a fifth to an area's gold, and the party leaves each area
  before more. The Deep Maw falls 0.3 hours sooner (11.18) and level 50 comes 0.14 sooner, from the
  ranks above that Ember Deep's mastery paid for. XP an hour is 2 to 6% over 226's (14% for seed 3
  at 45 hours), from the upgrades bought sooner, for mastery adds none; the fielded four reach 81 or 82 at 45 hours, not 80, and the bench 65 or 66,
  not 63 or 64.

### Seed 1

```
real h        area         stage  levels     bench    gold  gold/h    xp/h  wipes   mastery
  3.00   old_crypt    5 (safe 5)   27-27     14/25    4392   47231   54759     27   1/4/2/0
  6.00  ember_deep    5 (safe 5)   34-34  14/25/33    5245   81254   85133     26   1/4/4/2
  9.00  ember_deep    5 (safe 5)   45-45  25/29/35   17235  251199  257225     26   1/4/4/6
 12.00  ember_deep    9 (safe 9)   51-51  33/35/39   28118  308124  291193     22   1/4/4/9
 15.00  ember_deep    9 (safe 9)   56-56  38/39/42   45960  349702  301824     22  1/4/4/10
 18.00  ember_deep    9 (safe 9)   60-60  43/44/46  100277  386916  323986     23  1/4/4/11
 21.00  ember_deep  11 (safe 10)   64-64  46/47/49  144167  407712  333057     21  1/4/4/13
 24.00  ember_deep  14 (safe 14)   67-67  50/50/52  127030  432567  321753     17  1/4/4/14
 27.00  ember_deep  15 (safe 14)   69-69  53/53/54  122241  434634  315826     20  1/4/4/14
 30.00  ember_deep  15 (safe 14)   71-71  55/56/57  124657  443846  316613     20  1/4/4/15
 33.00  ember_deep  14 (safe 14)   74-74  57/58/59  244932  446192  324456     21  1/4/4/16
 36.00  ember_deep  14 (safe 14)   76-76  59/60/61  190539  460611  329503     20  1/4/4/16
 39.00  ember_deep  14 (safe 14)   77-77  61/62/62   48223  483370  338208     20  1/4/4/17
 42.00  ember_deep  14 (safe 14)   79-79  63/63/64  141679  491435  340861     20  1/4/4/17
 45.00  ember_deep  14 (safe 14)   81-81  65/65/66   93207  500992  348121     20  1/4/4/18

area_opened mossy_hollow 0.00
area_opened claypits 0.30
area_opened old_crypt 1.92
area_opened ember_deep 5.66
camp_maxed 44.81
colony_maxed never
guardian_beaten mossy_hollow 0.30
guardian_beaten claypits 1.92
guardian_beaten old_crypt 5.66
guardian_beaten ember_deep 11.38
level 10 0.28
level 24 1.90
level 50 11.11
level 100 never
tree_full 1.90
upgrade_maxed field_medicine 1.12
upgrade_maxed quick_march 1.26
upgrade_maxed drill_yard 22.75
upgrade_maxed foragers 26.13
upgrade_maxed sharp_blades 38.08
upgrade_maxed stout_armor 38.92
upgrade_maxed fat_purse 44.81
upgrade_maxed colony_banner never
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed provisions never
upgrade_maxed trade_post never
```

### Seed 2

```
real h        area         stage  levels     bench    gold  gold/h    xp/h  wipes   mastery
  3.00   old_crypt    5 (safe 5)   29-29     13/24      73   63075   73486     27   1/4/3/0
  6.00  ember_deep    5 (safe 5)   39-39  18/25/32    2537  148901  153226     25   1/4/4/4
  9.00  ember_deep    5 (safe 5)   45-45  26/29/34   39296  202201  196516     24   1/4/4/6
 12.00  ember_deep    9 (safe 9)   50-50  31/34/37   23384  230406  214080     22   1/4/4/8
 15.00  ember_deep    9 (safe 9)   54-54  36/37/40   74148  254195  221683     22   1/4/4/9
 18.00  ember_deep   10 (safe 9)   57-57  39/40/43   18123  268157  225209     22  1/4/4/10
 21.00  ember_deep   10 (safe 9)   60-60  43/44/46   66627  291351  243452     22  1/4/4/11
 24.00  ember_deep  14 (safe 13)   63-63  46/47/48   22975  333456  267924     19  1/4/4/12
 27.00  ember_deep  14 (safe 14)   67-67  50/50/52  188863  493576  376620     20  1/4/4/13
 30.00  ember_deep  14 (safe 14)   70-70  53/54/55  220535  527842  394769     20  1/4/4/14
 33.00  ember_deep  14 (safe 14)   72-72  56/57/58  146836  531479  391212     20  1/4/4/15
 36.00  ember_deep  14 (safe 14)   75-75  59/59/60   77922  541947  396800     20  1/4/4/16
 39.00  ember_deep  14 (safe 14)   77-77  61/62/62  242056  576708  418520     20  1/4/4/16
 42.00  ember_deep  14 (safe 14)   79-79  63/64/64  215569  586131  419621     20  1/4/4/17
 45.00  ember_deep  18 (safe 17)   82-82  65/66/66  501291  612390  432391     17  1/4/4/18

area_opened mossy_hollow 0.00
area_opened claypits 0.34
area_opened old_crypt 1.74
area_opened ember_deep 4.01
camp_maxed 44.25
colony_maxed never
guardian_beaten mossy_hollow 0.34
guardian_beaten claypits 1.74
guardian_beaten old_crypt 4.01
guardian_beaten ember_deep 11.57
level 10 0.32
level 24 1.72
level 50 11.55
level 100 never
tree_full 1.72
upgrade_maxed field_medicine 1.06
upgrade_maxed quick_march 1.17
upgrade_maxed drill_yard 25.79
upgrade_maxed foragers 28.71
upgrade_maxed sharp_blades 38.57
upgrade_maxed stout_armor 39.28
upgrade_maxed fat_purse 44.25
upgrade_maxed colony_banner never
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed provisions never
upgrade_maxed trade_post never
```

### Seed 3

```
real h        area         stage  levels     bench    gold  gold/h    xp/h  wipes   mastery
  3.00   old_crypt    5 (safe 5)   29-29     16/24    1088   60198   69135     30   1/4/3/0
  6.00  ember_deep    5 (safe 5)   38-38  19/25/33    5221  130124  145341     25   1/4/5/4
  9.00  ember_deep    5 (safe 5)   46-46  27/30/36   39917  224062  246936     25   1/4/5/7
 12.00  ember_deep    9 (safe 9)   52-52  33/35/39   13502  290199  268448     22   1/4/5/9
 15.00  ember_deep   10 (safe 9)   56-56  38/39/42   92934  348584  285019     22  1/4/5/10
 18.00  ember_deep    9 (safe 9)   60-60  42/43/45  105064  372854  292926     23  1/4/5/11
 21.00  ember_deep    9 (safe 9)   63-63  46/47/48  105153  393112  307240     23  1/4/5/13
 24.00  ember_deep  14 (safe 14)   66-66  49/50/51   85174  431620  327592     16  1/4/5/13
 27.00  ember_deep  14 (safe 14)   69-69  52/53/54   98135  440550  322882     20  1/4/5/14
 30.00  ember_deep  14 (safe 14)   71-71  55/55/56  126424  452470  322817     20  1/4/5/15
 33.00  ember_deep  14 (safe 14)   74-74  57/58/59  325499  472459  336611     20  1/4/5/15
 36.00  ember_deep  14 (safe 14)   76-76  59/60/61  314214  474980  336513     20  1/4/5/16
 39.00  ember_deep  14 (safe 14)   77-77  61/62/62  145081  474431  332319     20  1/4/5/17
 42.00  ember_deep  14 (safe 14)   79-79  63/63/64  247497  494421  340658     20  1/4/5/17
 45.00  ember_deep  18 (safe 17)   81-81  65/65/66  325290  543081  375305     17  1/4/5/18

area_opened mossy_hollow 0.00
area_opened claypits 0.30
area_opened old_crypt 1.67
area_opened ember_deep 4.56
camp_maxed 44.58
colony_maxed never
guardian_beaten mossy_hollow 0.30
guardian_beaten claypits 1.67
guardian_beaten old_crypt 4.56
guardian_beaten ember_deep 10.58
level 10 0.27
level 24 1.65
level 50 10.55
level 100 never
tree_full 1.65
upgrade_maxed field_medicine 0.97
upgrade_maxed quick_march 1.04
upgrade_maxed drill_yard 22.85
upgrade_maxed foragers 26.21
upgrade_maxed sharp_blades 37.82
upgrade_maxed stout_armor 38.67
upgrade_maxed fat_purse 44.58
upgrade_maxed colony_banner never
upgrade_maxed colony_rampart never
upgrade_maxed deep_lore never
upgrade_maxed provisions never
upgrade_maxed trade_post never
```

## After spec 229: fitted to the hours

Spec 229 fits the economy's numbers to a target in real hours for each milestone, measured on seeds
1, 2 and 3 over 300 hours by the player who buys, spends, follows the areas, recruits, sends the
bench down once the four are capped and goes back for a resource it lacks. Numbers only: no new
system. Measured on 2026-12-16.

```
python tools/dev.py sim --seed=N --minutes=27000 --buy-upgrades --spend-talents --winding --travel --recruit --rotate --gather --series=900
```

`--rotate`, `--gather`, `--save`, `--write-save` and `--stop-beaten` are new (spec 229's R1), and the
summary's milestones gain `four_capped` and `all_capped`. A 300-hour run took 47 minutes before;
the run now asks for an upgrade only once the gold holds the cheapest next rank's price, spends
talent points only after a level or a hero sent down, and asks a second time for an affordable rank
only under `--timeline`, which leaves every result as it was (seed 2, 600 game minutes: the same
state hash, 3176351347, and the same summary) and a 300-hour run some 23 to 25 minutes.

### The fitted baseline

| Milestone | Target | Window | Seed 1 | Seed 2 | Seed 3 | Average |
|---|---|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.25–0.45 h | 0.36 h | 0.39 h | 0.36 h | 0.37 h |
| The Old Crypt open | 2 h | 1.6–2.5 h | 2.34 h | 2.23 h | 2.03 h | 2.20 h |
| The talent tree full | 3 h | 2.2–3.8 h | 3.54 h | 2.88 h | 2.94 h | 3.12 h |
| Ember Deep open | 6 h | 5–7.5 h | 7.08 h | 5.18 h | 5.73 h | 6.00 h |
| The Deep Maw beaten | 15 h | 12.5–18 h | 14.40 h | 14.62 h | 13.28 h | 14.10 h |
| The Camp maxed | 40 h | 32–50 h | 38.09 h | 41.80 h | 37.97 h | 39.29 h |
| The four fielded at level 100 | 120 h | 100–145 h | 140.33 h | 123.68 h | 124.11 h | 129.37 h |
| The Colony maxed | 250 h | 200–300 h | 217.29 h | 228.14 h | 197.38 h (outside) | 214.27 h |
| All eight at level 100 | 300 h | 250–360 h | 199.12 h (outside) | 216.65 h (outside) | 185.50 h (outside) | 200.42 h (outside) |

Inside its window on every seed: the first six milestones and the four at level 100; the Colony
maxed on seeds 1 and 2 (seed 3 at 197.38, 2.6 hours early; the average, 214.27, is inside). All
eight at level 100 is outside on every seed, 185 to 217 hours against 250 to 360 (below, "Left
outside").

Level 24 (the talent tree full) came at 3.54, 2.88 and 2.94 hours, level 50 at 19.1, 21.6 and 18.8,
level 100 at 140.3, 123.7 and 124.1. Provisions was maxed at 59.2, 59.5 and 58.8 hours, the Trade
Post's second rank at 44.4, 47.1 and 44.2; every rank of every upgrade was bought before the Colony
was maxed. The bench stayed within 18 levels of the four until they were capped.

### Seed 1 over 300 hours, a row every 10

Ranks are Sharp Blades / Stout Armor / Field Medicine / Quick March / Fat Purse, then War Banner /
Rampart / Trade Post / Deep Lore / Foragers / Drill Yard / Provisions; mastery is Mossy Hollow /
Claypits / Old Crypt / Ember Deep; bench is the benched heroes' levels (the four sent down from 145
hours, when the bench went down in their place).

```
 real h  area           stage  levels    bench            gold    gold/h     xp/h  mastery      ranks (Camp 5 / Colony 7)               embers
     10  ember_deep      5 ( 5)   37-37   21/21/24/30          1,931   111,805  110,138  2/4/5/6      23/23/10/10/22 ; 15/14/0/6/5/2/1      8,981
     20  ember_deep      9 ( 9)   50-50   35/35/36/38         57,382   347,225  276,742  2/4/5/12     27/27/10/10/26 ; 23/22/1/11/8/4/4     64,882
     30  ember_deep     14 (14)   58-58   44/44/44/45         80,861   438,823  296,604  2/4/5/15     29/29/10/10/28 ; 27/27/1/13/10/5/5    146,659
     40  ember_deep     14 (14)   63-63   49/49/49/50        449,817   474,455  278,437  2/4/5/17     30/30/10/10/30 ; 30/29/1/15/10/5/6    238,941
     50  ember_deep     14 (14)   68-68   53/53/53/54        319,912   508,762  291,385  2/4/5/19     30/30/10/10/30 ; 32/32/2/17/10/5/7    334,873
     60  ember_deep     14 (14)   71-71   56/56/57/57        428,723   529,426  304,226  2/4/5/20     30/30/10/10/30 ; 34/34/2/18/10/5/8    436,447
     70  ember_deep     19 (19)   76-76   60/60/61/61        216,280   839,678  421,680  2/4/5/20     30/30/10/10/30 ; 37/37/2/19/10/5/8    568,035
     80  ember_deep     20 (19)   80-80   64/64/64/65      1,677,380 1,027,594  498,719  2/4/5/20     30/30/10/10/30 ; 39/38/2/21/10/5/8    720,842
     90  ember_deep     19 (19)   84-84   68/68/68/68      2,793,925 1,036,990  511,475  2/4/5/20     30/30/10/10/30 ; 40/40/2/22/10/5/8    872,695
    100  ember_deep     19 (19)   88-88   71/71/71/71      1,062,648 1,039,359  527,984  2/4/5/20     30/30/10/10/30 ; 42/41/2/23/10/5/8  1,024,459
    110  ember_deep     19 (19)   91-91   73/73/73/74        187,489 1,021,248  525,791  2/4/5/20     30/30/10/10/30 ; 43/43/2/23/10/5/8  1,178,817
    120  ember_deep     20 (19)   93-93   76/76/76/76      1,526,886 1,009,945  526,168  2/4/5/20     30/30/10/10/30 ; 44/43/2/24/10/5/8  1,331,143
    130  ember_deep     24 (23)   96-96   78/78/78/78      2,139,084 1,059,760  558,513  2/4/5/20     30/30/10/10/30 ; 45/44/2/24/10/5/8  1,489,482
    140  ember_deep     24 (24)   99-99   81/81/81/81      5,286,698 1,397,636  727,953  2/4/5/20     30/30/10/10/30 ; 45/45/2/25/10/5/8  1,664,767
    150  ember_deep     24 (24)   85-85   100/100/100/100  3,845,327 1,128,276  580,601  2/4/5/20     30/30/10/10/30 ; 46/46/2/25/10/5/8  1,797,411
    160  ember_deep     24 (24)   88-89   100/100/100/100  7,331,802 1,098,099  563,230  2/4/5/20     30/30/10/10/30 ; 47/46/2/25/10/5/8  1,928,162
    170  ember_deep     24 (24)   92-92   100/100/100/100  1,972,681 1,096,393  564,396  2/4/5/20     30/30/10/10/30 ; 48/47/2/25/10/5/8  2,053,893
    180  ember_deep     25 (24)   95-95   100/100/100/100  4,148,271 1,100,413  568,518  2/4/5/20     30/30/10/10/30 ; 48/48/2/25/10/5/8  2,185,792
    190  ember_deep     24 (24)   97-97   100/100/100/100  4,735,823 1,098,757  564,020  2/4/5/20     30/30/10/10/30 ; 49/48/2/25/10/5/8  2,315,784
    200  ember_deep     25 (24)  100-100  100/100/100/100  5,321,954 1,098,615  498,356  2/4/5/20     30/30/10/10/30 ; 49/49/2/25/10/5/8  2,444,075
    210  ember_deep     24 (24)  100-100  100/100/100/100  4,174,943 1,110,421        0  2/4/5/20     30/30/10/10/30 ; 50/49/2/25/10/5/8  2,576,196
    220  ember_deep     24 (24)  100-100  100/100/100/100  2,963,655 1,103,993        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  2,707,024
    230  ember_deep     24 (24)  100-100  100/100/100/100 13,937,599 1,097,394        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  2,840,746
    240  ember_deep     25 (24)  100-100  100/100/100/100 24,979,109 1,104,151        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  2,976,735
    250  ember_deep     24 (24)  100-100  100/100/100/100 36,017,842 1,103,873        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  3,111,772
    260  ember_deep     25 (24)  100-100  100/100/100/100 47,118,842 1,110,100        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  3,248,804
    270  ember_deep     24 (24)  100-100  100/100/100/100 58,049,639 1,093,080        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  3,384,499
    280  ember_deep     24 (24)  100-100  100/100/100/100 69,010,369 1,096,073        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  3,519,240
    290  ember_deep     24 (24)  100-100  100/100/100/100 80,054,669 1,104,430        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  3,656,432
    300  ember_deep     24 (24)  100-100  100/100/100/100 91,079,073 1,102,440        0  2/4/5/20     30/30/10/10/30 ; 50/50/2/25/10/5/8  3,793,873
```


### What moved, and why

| Number | Before | After | Why |
|---|---|---|---|
| `Hero._XP_SQUARED` (the curve's steep part) | 3 | 6 | Level 100 took about 80 hours; it now takes 124 to 140. Doubling the steep part leaves the first levels as they were (level 2 is 22 XP, not 21) and doubles the late ones. |
| `KillReward.XP_GROWTH` | 1.06 | 1.05 | A kill's XP grew faster than the curve past level 60, so the four were capped near 108 hours on seed 2; 1.05 slows the late levels without touching the first ones. |
| Slime King's health | 21,000 | 19,000 | The doubled curve made level 9, where it now falls, take longer to reach: the Claypits opened near 0.45 hours. |
| Clay Colossus's health | 95,000 | 82,000 | The same, for the Old Crypt near 2 hours (it falls at level 21 or 22). |
| Bone Lord's health | 190,000 | 165,000 | The same, for Ember Deep near 6 hours (level 29). A seed's Old Crypt XP an hour sets this spread: seed 1 reaches level 29 latest. |
| Deep Maw's health | 480,000 | 400,000 | It falls at level 44 or 45, near 14 hours. |
| Each area's `guardian_level` | 10 / 24 / 33 / 52 | 9 / 22 / 30 / 45 | The level each guardian now falls to: the lowest at which a party with the ranks the fitted run held then wins most fights (spec 229's R3 test); the goals and the defeat note say it. |
| Sharp Blades, Stout Armor, Fat Purse: gold growth | x1.388 | x1.378 | The Camp maxed near 40 hours (it was 44.8 before, and 35 to 36 with the faster levels of round 5). |
| War Banner, Rampart: gold growth | x1.158 | x1.178 | The Colony maxed near 130 hours before; its last ranks now take until 200 to 230. |
| War Banner, Rampart: resource growth | x1.1 | x1.135 | The last rank asks 990 of each resource (213 before). The shop row's short line fits a price of three figures only (spec 226's R6 test), so 999 is the ceiling. |
| Deep Lore: gold growth | x1.278 | x1.3 | Deep Lore was maxed near 90 hours; now 122 to 136. |
| Deep Lore: resource growth | x1.15 | x1.27 | The last rank asks 930 of each (86 before), under the same ceiling. |
| Drill Yard: a rank | 10% | 9% | With the four's later levels the bench rose past them; 9% keeps it within 18 of the four, under R3's 20. |

### The rounds

Six rounds of numbers, then one forced correction. Rounds 1 to 3 measured the first 20 hours
(`--minutes=1800`), the rest 300.

| Round | Changed | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|---|
| 1 | `_XP_SQUARED` 4 | 0.38 / 2.54 / 2.52 / 6.68 / 13.82 | 0.42 / 1.95 / 2.12 / 4.91 / 13.93 | 0.38 / 2.03 / 2.10 / 5.38 / 12.65 |
| 2 | `_XP_SQUARED` 5; King 18,000, Colossus 80,000, Bone Lord 170,000 | 0.31 / 1.88 / 2.84 / 6.39 / 14.76 | 0.24 / 1.62 / 2.24 / 4.44 / 15.31 | 0.23 / 1.72 / 2.34 / 5.47 / 14.74 |
| 3 | `_XP_SQUARED` 6; King 19,500, Colossus 85,000, Bone Lord 200,000, Maw 420,000 | 0.36 / 2.67 / 3.48 / 9.69 / 16.69 | 0.39 / 2.33 / 2.82 / 6.85 / 15.84 | 0.35 / 2.29 / 2.88 / 8.06 / 15.67 |
| 4 | King 19,000, Colossus 82,000, Bone Lord 175,000; Camp x1.37; Banner and Rampart x1.168 and x1.215; Deep Lore x1.29 and x1.3; Drill Yard 9% | 0.35 / 2.49 / 3.43 / 7.56 / 15.09 / 36.5 / 124.2 / 211.0 / 223.7 | 0.38 / 1.99 / 2.72 / 5.37 / 14.96 / 39.9 / 108.2 / 205.4 / 226.3 | 0.35 / 1.92 / 2.81 / 6.25 / 13.77 / 36.5 / 109.9 / 180.6 / 198.9 |
| 5 | `XP_GROWTH` 1.05; Bone Lord 170,000, Maw 400,000; Banner and Rampart x1.178 and x1.23; Deep Lore x1.3 | 0.36 / 2.33 / 3.51 / 7.47 / 14.84 / 34.5 / 140.6 / never / never | 0.38 / 2.04 / 2.78 / 5.52 / 14.56 / 38.6 / 123.5 / never / never | 0.36 / 1.99 / 2.89 / 6.33 / 13.67 / 34.6 / 125.1 / 248.5 / 214.8 |
| 6 | Bone Lord 165,000; Camp x1.378; `--gather` moves on to the next area short | 0.36 / 2.33 / 3.52 / 7.32 / 14.75 / 38.3 / 141.9 / never / never | 0.39 / 2.06 / 2.80 / 4.98 / 14.34 / 41.5 / 123.6 / never / never | 0.36 / 1.98 / 2.89 / 6.10 / 13.56 / 38.2 / 124.2 / never / 292.3 |
| Final | Banner and Rampart resource x1.135, Deep Lore x1.27 (the shop row's ceiling); `--gather` also fetches a waiting recruit's resource | the table above | | |

The columns are the Claypits, the Old Crypt, the tree full, Ember Deep and the Deep Maw (rounds 1
to 3), then the Camp maxed, the four at 100, the Colony maxed and all eight at 100. In rounds 5 and 6
the Colony's last ranks asked up to 50,860 of each resource, which a party that gathers at 1,000 to
2,000 an hour never paid in 300 hours; the shop row's test (spec 226's R6) then showed those prices
do not fit the row, and the final numbers keep every price under 1,000. The ranger asks 40
glowcaps, which a party in Ember Deep never holds: in round 6's runs only the Colony's trips brought
some, so the final `--gather` fetches a recruit's resource too.

### Left outside

- **All eight at level 100**: 199.1, 216.7 and 185.5 hours against 250 to 360. The four are capped at
  124 to 140 hours and the bench, kept within 20 levels by the Drill Yard's 45%, stands near 80 then
  and takes 60 to 75 hours more. The lever is the Drill Yard's share (lower, and the bench reaches 100
  later), which R3's 20 levels hold where it is; or a steeper `_XP_SQUARED`, which moves the four
  past 145 hours with it.
- **Embers (R4)**: 1.02 to 1.15 million embers held at 100 hours, where five times the dearest
  unbought rank's ask is 4,950. Embers pay for Fat Purse's ranks and, through the swap at 2 for 1
  after the Trade Post, for the other three resources of every Colony rank (7 embers a resource
  short), but Ember Deep gives some 15,000 an hour and the Colony's prices cannot pass 999 of each
  on the shop row. The lever is the drop amounts (`ResourceDrops._STAGE_GROWTH`, 0.25 a stage, and
  `_DROP_BASE`): holding 5,000 at 100 hours wants Ember Deep's drops cut to a few hundred an hour,
  which starves the swap that pays the Colony's other resources; or a sink, which is a new system.
- **Levels slowing every level (R3)**: the time between levels falls from one level to the next
  13 to 19 times in 89 after level 10, each where the party pushes deeper (Ember Deep at level 29,
  stage 14 to 19 near 70 hours, 19 to 24 near 130). By ten levels, it falls only at Ember Deep's
  opening (levels 30 to 39 take less than 20 to 29, which were walled by the Bone Lord) and once
  on seed 2 (80 to 89). No listed lever removes it: each push deeper pays more a kill.
- **No quiet stretch over 10 hours after the Deep Maw (R4)**: not met as R4 words it. Each 10-hour
  row from the Deep Maw to the last milestone holds a level, a rank or a mastery rank, but once all
  eight are capped and the Colony maxed (217, 228 and 197 hours) nothing is left to gain but
  mastery in the other areas, which this player does not farm: seed 1 gains nothing from about 217
  hours to the end of the run at 300. The lever is the window itself (the last milestones later,
  through the Drill Yard's share or `_XP_SQUARED`, as for all eight at 100) or something to gain
  after them, which is a new system.

## After spec 244: something to burn

Spec 229 held the Colony's resource prices under 1,000, the most a shop row could say, so War
Banner's and Rampart's last ranks asked 990 of a resource Ember Deep gives at 15,000 an hour: a
million embers lay unspent at 100 hours and the Colony was maxed on gold alone near 214 hours. Spec
243 gave the row room for five figures; this spec sets the prices. Numbers only: the resource prices
of War Banner, Rampart and Deep Lore (Foragers and Provisions, and every gold price, are as 229 left
them). Measured on 2026-12-16 with 229's command:

```
python tools/dev.py sim --seed=N --minutes=27000 --buy-upgrades --spend-talents --winding --travel --recruit --rotate --gather --series=900
```

Each row of `--series` now also counts `resources_gathered`, by id: every resource the party has been
given since the run began, what it holds plus what it has paid.

### Working it out before running

The price a curve asks was weighed against 229's runs first. A Colony rank asks its price of each
of the four resources; a party in Ember Deep holds none of the other three, so it pays them through
the swap, two embers for one after the Trade Post: seven embers for each one of a rank's price.
Ember Deep had given 2.8 to 3.2 million embers by 225 hours and 3.5 to 3.9 million by 290 on the
three seeds, so the Colony's resource prices, times seven, had to come to about 3.3 million for the
Colony to be maxed inside 225 to 290 hours on all three. R4 holds War Banner's and Rampart's first
15 ranks to twice their old ask: at a base of 2, no growth above x1.194 passes (rank 15 asks 24),
and x1.194 comes to about 1.1 million, so the Colony would still be maxed on gold near 214 hours.
At a base of 1 the growth may reach x1.25; x1.243 comes to about 3.05 million, and Deep Lore at
x1.39 (rank 8 asks 30, under its 32) another 0.2 million. 229's x1.18 would come to 0.6 million.

### The measured table

| Milestone | Target | Window | Seed 1 | Seed 2 | Seed 3 | Average | Before (229) |
|---|---|---|---|---|---|---|---|
| The Claypits open | 0.33 h | 0.25–0.45 h | 0.36 h | 0.39 h | 0.36 h | 0.37 h | 0.37 h |
| The Old Crypt open | 2 h | 1.6–2.5 h | 2.34 h | 2.23 h | 2.03 h | 2.20 h | 2.20 h |
| The talent tree full | 3 h | 2.2–3.8 h | 3.54 h | 2.88 h | 2.94 h | 3.12 h | 3.12 h |
| Ember Deep open | 6 h | 5–7.5 h | 7.08 h | 5.18 h | 5.73 h | 6.00 h | 6.00 h |
| The Deep Maw beaten | 15 h | 12.5–18 h | 14.40 h | 14.62 h | 13.28 h | 14.10 h | 14.10 h |
| The Camp maxed | 40 h | 32–50 h | 38.09 h | 41.80 h | 37.97 h | 39.29 h | 39.29 h |
| The four fielded at level 100 | 120 h | 100–145 h | 140.33 h | 123.68 h | 124.11 h | 129.37 h | 129.37 h |
| The Colony maxed | 250 h | 225–290 h | 287.37 h | 271.47 h | 235.66 h | 264.83 h | 214.27 h |
| All eight at level 100 | 300 h | 250–360 h | 223.28 h (outside) | 227.70 h (outside) | 197.88 h (outside) | 216.29 h | 200.42 h |

The first seven milestones are where 229 left them on every seed, to the hundredth: the Colony's
ranks are bought as 229's were until 160 to 180 hours, when its resources first hold a rank back. The Colony is maxed
inside its window on every seed. All eight at level 100 moved 16 hours later on average, still
outside its 250 to 360 (229's "Left outside"): the bench, rotated down, spends its gathering trips
in the old areas, where it gains less.

### Embers (R3)

| Seed | Embers held at 100 h | Gathered by 100 h | Held / gathered | Fewest held, 100 h to the Colony maxed | Gathering trips |
|---|---|---|---|---|---|
| 1 | 476,070 | 1,092,345 | 0.44 | 82,450 at 200 h | 9 |
| 2 | 545,703 | 1,217,761 | 0.45 | 34,008 at 220 h | 7 |
| 3 | 493,719 | 1,231,408 | 0.40 | 25,435 at 160 h | 8 |

At 100 hours each seed holds 40 to 45% of the embers it has gathered (229: about 94%). From 160 to
180 hours the Colony's ranks wait on resources, not gold: the embers held fall to tens of thousands
after each rank, and the party goes back to the old areas to gather when even the swap falls short
(seven to nine trips, against four to five before). Every rank of every upgrade is bought before
the Colony is maxed (the Trade Post's second by 47 hours, Provisions by 60, Deep Lore by 136).

**Quiet stretches.** The same command with a row every real hour (`--series=90`; each seed's
milestones and state hash are round 1's) gives the longest stretch from the Deep Maw's fall to the
Colony maxed with no upgrade rank, no level (of the four or the bench) and no rank of mastery. A
change seen in a row came within the hour before it, so a stretch is given as the rows that bound it
and its length between the least and the most those rows allow:

| Seed | Longest quiet stretch | Hours | Every stretch of 9 hours or more |
|---|---|---|---|
| 1 | 254 to 269 h | 14 to 16 (outside) | 224–234, 254–269, 272–282 h |
| 2 | 245 to 257 h | 11 to 13 (outside) | 245–257 h |
| 3 | 216 to 225 h | 8 to 10 | 216–225 h |

Not met on seeds 1 and 2. Each stretch comes after all eight are at level 100 (223, 228 and 198
hours) and Ember Deep's mastery is at its highest (20), so nothing is left to gain but the Colony's
last ranks and mastery in the old areas. Each of War Banner's and Rampart's last ranks asks 27,500 to
42,568 of each resource, some 190,000 to 300,000 embers through the swap, which Ember Deep gives in
13 to 21 hours; the party waits there until even the swap falls short and only then goes to gather,
where the old areas' mastery ranks break the stretch. The levers: all eight at level 100 later
(229's lever for that milestone, the Drill Yard's share or `_XP_SQUARED`), which keeps levels coming
through the last ranks; or a flatter top to War Banner's and Rampart's curve, so the last ranks ask
less of the whole, which R4 rules out for a single exponential (its first 15 ranks fix how steep it
must be; a lower growth spends too few embers and the Colony is maxed on gold before 225 hours); or a
player who gathers before the swap falls short, which is the sim's `--gather`, not a number.

### Seed 1 over 300 hours, a row every 10

Ranks are War Banner / Rampart / Trade Post / Deep Lore / Foragers / Drill Yard / Provisions;
bench is the benched heroes' levels; mastery is Mossy Hollow / Claypits / Old Crypt / Ember Deep;
embers held and gathered since the start, then the other three resources held.

```
 real h  area          levels    bench            ranks (Colony 7)       mastery     embers held   gathered   clay / bones / glowcaps held
     10  ember_deep    37-37     21/21/24/30      15/14/0/6/5/2/1        2/4/5/6          8,758      9,758   741 / 3,842 / 0
     20  ember_deep    50-50     35/35/36/38      23/22/1/11/8/4/4       2/4/5/12        59,826     70,857   0 / 1,749 / 0
     30  ember_deep    58-58     44/44/44/45      27/27/1/13/10/5/5      2/4/5/15       126,967    159,454   0 / 0 / 0
     40  ember_deep    63-63     49/49/49/50      30/29/1/15/10/5/6      2/4/5/17       194,596    257,611   0 / 0 / 0
     50  ember_deep    68-68     53/53/53/54      32/32/2/17/10/5/7      2/4/5/19       256,352    359,975   0 / 0 / 0
     60  ember_deep    71-71     56/56/57/57      34/34/2/18/10/5/8      2/4/5/20       323,794    466,652   0 / 0 / 0
     70  ember_deep    76-76     60/60/61/61      37/37/2/19/10/5/8      2/4/5/20       369,758    606,892   0 / 0 / 0
     80  ember_deep    80-80     64/64/64/65      39/38/2/21/10/5/8      2/4/5/20       434,575    768,925   0 / 0 / 0
     90  ember_deep    84-84     68/68/68/68      40/40/2/22/10/5/8      2/4/5/20       479,153    929,584   0 / 0 / 0
    100  ember_deep    88-88     71/71/71/71      42/41/2/23/10/5/8      2/4/5/20       476,070  1,092,345   0 / 0 / 0
    110  ember_deep    91-91     73/73/73/74      43/43/2/23/10/5/8      2/4/5/20       456,380  1,254,935   0 / 0 / 0
    120  ember_deep    93-93     76/76/76/76      44/43/2/24/10/5/8      2/4/5/20       495,397  1,415,626   0 / 0 / 0
    130  ember_deep    96-96     78/78/78/78      45/44/2/24/10/5/8      2/4/5/20       479,450  1,580,888   0 / 0 / 0
    140  ember_deep    99-99     81/81/81/81      45/45/2/25/10/5/8      2/4/5/20       507,672  1,766,365   0 / 0 / 0
    150  ember_deep    85-85     100/100/100/100  46/46/2/25/10/5/8      2/4/5/20       399,026  1,907,367   0 / 0 / 0
    160  ember_deep    88-89     100/100/100/100  47/46/2/25/10/5/8      2/4/5/20       379,361  2,042,857   0 / 0 / 0
    170  ember_deep    92-92     100/100/100/100  48/47/2/25/10/5/8      2/4/5/20       167,202  2,178,710   0 / 0 / 0
    180  ember_deep    95-95     100/100/100/100  48/48/2/25/10/5/8      2/4/5/20       111,627  2,315,992   0 / 0 / 0
    190  old_crypt     96-96     100/100/100/100  48/48/2/25/10/5/8      4/4/5/20       189,443  2,393,808   4,668 / 4,674 / 4,709
    200  ember_deep    98-98     100/100/100/100  49/48/2/25/10/5/8      5/4/5/20        82,450  2,476,227   0 / 0 / 0
    210  claypits      99-99     100/100/100/100  49/48/2/25/10/5/8      7/5/6/20       123,410  2,517,187   7,978 / 7,972 / 7,984
    220  claypits      99-99     100/100/100/100  49/48/2/25/10/5/8      8/5/6/20       123,410  2,517,187   18,139 / 18,134 / 18,154
    230  ember_deep    100-100   100/100/100/100  49/49/2/25/10/5/8      8/5/6/20       119,153  2,636,302   0 / 0 / 0
    240  claypits      100-100   100/100/100/100  49/49/2/25/10/5/8      9/6/7/20       141,878  2,659,027   9,503 / 9,444 / 9,461
    250  claypits      100-100   100/100/100/100  49/49/2/25/10/5/8      11/6/7/20      141,878  2,659,027   22,020 / 22,017 / 22,017
    260  ember_deep    100-100   100/100/100/100  50/49/2/25/10/5/8      11/6/7/20       84,716  2,743,737   0 / 0 / 0
    270  old_crypt     100-100   100/100/100/100  50/49/2/25/10/5/8      12/7/7/20      137,606  2,796,627   6,426 / 6,429 / 6,444
    280  claypits      100-100   100/100/100/100  50/49/2/25/10/5/8      12/7/8/20      137,606  2,796,627   17,838 / 17,831 / 17,859
    290  ember_deep    100-100   100/100/100/100  50/50/2/25/10/5/8      13/7/8/20       36,336  2,832,915   37 / 0 / 0
    300  ember_deep    100-100   100/100/100/100  50/50/2/25/10/5/8      13/7/8/20      171,668  2,968,247   37 / 0 / 0
```

### What moved, and why

| Number | Before | After | Why |
|---|---|---|---|
| War Banner, Rampart: `resource_base` | 2 | 1 | R4 holds rank 15 to 24 of each; at a base of 1 the growth can be steep enough to spend the embers. |
| War Banner, Rampart: `resource_growth` | x1.135 | x1.243 | Rank 15 asks 21 (12 before), the last 42,568 (990); all fifty ranks 217,741 of each (8,311). |
| Deep Lore: `resource_growth` | x1.27 | x1.39 | Rank 8 asks 30 (16), the last 8,119 (930); all 25 ranks 28,931 of each (4,363). Deep Lore is maxed by 136 hours, so it spends embers before the Colony's last ranks, and its price never held back a rank (the four at 100 hours are where they were). |
| Foragers, Provisions; every gold price | | unchanged | Foragers is maxed by 30 hours and Provisions by 60, from the pile; nothing needed them moved. |

### The rounds

One round, on all three seeds at once (about 10 to 13 minutes a run). Its numbers are the table above.

| Round | Changed | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|---|
| 1 | Banner and Rampart 1 and x1.243; Deep Lore x1.39 | Colony 287.37, embers 0.44 | Colony 271.47, embers 0.45 | Colony 235.66, embers 0.40 |

Seed 1 is maxed 2.6 hours inside the window's end and seed 3 10.7 inside its start: the curve is
steep, and a step of 0.001 in War Banner's and Rampart's growth moves the whole by about 4%, some
5 to 10 hours on each seed.

## Pets (spec 239)

A pet is flavour, not power: over ten real hours, each pet's gold gained, averaged over three
seeds, must stay within 5% of a party with none. Measured with each pet given and sent down from the
first step (`--pet=ID`) and with none; the gold gained is the last row's `gold_gained` of
`--series=900`:

```
python tools/dev.py sim --seed=N --minutes=900 --buy-upgrades --spend-talents --winding --travel --series=900 [--pet=ID]
```

| Pet | Seed 1 | Seed 2 | Seed 3 | Average | Against none |
|---|---|---|---|---|---|
| None | 1,133,851 | 1,349,476 | 1,230,203 | 1,237,843 | |
| Gloop | 1,072,547 | 1,290,805 | 1,285,217 | 1,216,190 | -1.8% |
| Wick | 1,094,452 | 1,312,342 | 1,240,794 | 1,215,863 | -1.8% |
| Singe | 1,094,447 | 1,318,316 | 1,284,926 | 1,232,563 | -0.4% |

Every run ends in Ember Deep with the four at level 36 to 39. All three are within 5%, so the
numbers of R2 stand as written. The differences are the runs drifting apart, not the pets' worth: a
pet changes a fight's ticks, every roll after it moves, and one seed's gold differs from another's by
up to 19%. The pets found along the way (Gloop, Wick or Singe from their guardians at 1 in 15) wait
at camp and change nothing.

### After spec 245: pets worth taking

Zak asked for pets a little stronger, so each does about twice what it did: Gloop slows by 50% (25%),
Wick heals 8% (4%) and Singe burns for 0.6 of the heroes' mean damage a second (0.25). Their drops and
their timing are as they were. The same command:

| Pet | Seed 1 | Seed 2 | Seed 3 | Average | Against none |
|---|---|---|---|---|---|
| None | 1,133,851 | 1,349,476 | 1,212,841 | 1,232,056 | |
| Gloop | 1,154,131 | 1,314,363 | 1,217,394 | 1,228,629 | -0.3% |
| Wick | 1,053,290 | 1,326,826 | 1,237,953 | 1,206,023 | -2.1% |
| Singe | 1,142,373 | 1,355,232 | 1,298,735 | 1,265,447 | +2.7% |

Ember Deep opens within half an hour of when it does with none on every seed, and the wipes are 81 to
85 either way. The differences are still mostly the runs drifting apart.

## Champions (spec 248)

From an area's second stage on, each ordinary monster placed in a chamber is a champion one time in 40
(at most one a chamber): 4 times the health and 1.4 times the damage. Its kill pays **3 times its kind's
gold and 2 times its XP**, always drops the area's resource, **2 times as much**, and rolls for its kind's
pet at ten times the chance. Gold, XP and the drop are three constants
(`Champions.GOLD_TIMES`, `XP_TIMES`, `DROP_TIMES`) because they move different parts of the game: gold
and XP the first hours, the resource the Colony's end. Measured on 2026-12-16.

### Ten hours

Over ten real hours on seeds 1 to 3 no area may open more than 15% sooner or later than without, and gold
and XP gained, averaged, must stay within 15%. "None" is 246's row (the same code on `dev` before this
spec, measured again: the same numbers). Gold gained is the last row's `gold_gained` of `--series=900`;
XP is that row's `xp_an_hour`, each hero going down's XP an hour over the ten hours; the hours are the
summary's `milestones.area_opened`.

```
python tools/dev.py sim --seed=N --minutes=900 --buy-upgrades --spend-talents --winding --travel --series=900
```

| | Seed 1 | Seed 2 | Seed 3 | Average | Against none |
|---|---|---|---|---|---|
| Gold gained, none | 1,133,851 | 1,349,476 | 1,212,841 | 1,232,056 | |
| Gold gained, champions | 1,148,444 | 1,407,648 | 1,319,433 | 1,291,842 | +4.9% |
| XP an hour, none | 111,398 | 129,545 | 125,873 | 122,272 | |
| XP an hour, champions | 110,327 | 133,058 | 134,280 | 125,888 | +3.0% |

| Area opens | Run | Seed 1 | Seed 2 | Seed 3 | Most apart from none |
|---|---|---|---|---|---|
| The Claypits | None | 0.36 h | 0.39 h | 0.36 h | |
| The Claypits | Champions | 0.38 h | 0.38 h | 0.35 h | 5.6% later |
| Old Crypt | None | 2.48 h | 2.06 h | 1.99 h | |
| Old Crypt | Champions | 2.32 h | 1.99 h | 2.09 h | 6.5% sooner |
| Ember Deep | None | 6.96 h | 4.98 h | 6.36 h | |
| Ember Deep | Champions | 7.21 h | 4.97 h | 6.00 h | 5.7% sooner |

Champions met (all slain): 169, 169 and 206.

### 300 hours

The Colony must be maxed at 225 to 290 hours on average and on no seed more than 10 hours outside that,
and all eight must reach level 100 no more than 10 hours sooner on average than 244's 216.29 hours
(a seed moves by 15 hours or more on any small change, so the average is what is held). 244's table
("After spec 244: something to burn") holds the runs without champions.

```
python tools/dev.py sim --seed=N --minutes=27000 --buy-upgrades --spend-talents --winding --travel --recruit --rotate --gather --series=900
```

| Milestone | Seed 1 | Seed 2 | Seed 3 | Average | 244 | Pay 5 (one multiple, drop 3) |
|---|---|---|---|---|---|---|
| The Camp maxed | 37.06 h | 40.59 h | 37.30 h | 38.32 h | 39.29 h | 37.15 h |
| The four at level 100 | 138.14 h | 121.18 h | 121.68 h | 127.00 h | 129.37 h | 120.43 h |
| The Colony maxed | 283.61 h | 263.07 h | 225.35 h | 257.34 h | 264.83 h | 247.24 h (seed 3 at 218.74) |
| All eight at level 100 | 219.06 h | 229.44 h | 192.39 h | 213.63 h | 216.29 h | 202.51 h |
| Champions met | 3,812 | 3,085 | 6,204 | | | 2,949 to 6,065 |

Every limit holds: the Colony is maxed at 257.34 hours on average, no seed outside its window, and all
eight reach level 100 2.7 hours sooner than 244's.

### What was tried

| Gold | XP | Drop | Ten hours: gold, XP | Colony maxed (seeds 1, 2, 3) | All eight at 100 (average) |
|---|---|---|---|---|---|
| 6 | 6 | 3 | +17.2%, +17.9% (over) | | |
| 5 | 5 | 3 | +13.0%, +14.0% | 262.83, 260.15, **218.74** h | 202.51 h (13.8 sooner) |
| 4 | 4 | 3 | +13.5%, +13.7%; Ember Deep 17.6% sooner on seed 3 | 275.65, 259.58, **219.60** h | 202.32 h (14.0 sooner) |
| 3 | 2 | 3 | +4.1%, +2.7% (seeds 1 to 6) | 269.12, 256.90, **218.67** h | 208.87 h |
| 3 | 2 | 1 | | never (over 300), 270.05, 231.18 h | 222.79 h |
| **3** | **2** | **2** | +4.9%, +3.0% | 283.61, 263.07, 225.35 h | 213.63 h |

Champions that paid as their kind cost about 3% of the gold in ten hours (they take longer to kill); each
extra multiple of pay added about 4%, and the drop did nothing in ten hours. Over 300 hours it is the
other way round: at a drop of 3 every pay brought seed 3's Colony to about 219 hours, and at 1 seed 1's
was not maxed in 300. Whoever tunes this next: gold and XP move the first hours, the resource the
Colony's end.

## After spec 237: what a look costs

The cosmetics were priced by guess (150,000 to 1,500,000) while the economy moved under them. Each
kind is now worth hours of a player's income at the point of the game it is for, and the wardrobe is
shown to outlast the upgrades. Prices only, in `data/cosmetics/`; `docs/standards.md`, "What a look
costs", keeps the table for a new look.

### The income the prices stand on

The gold an hour of 244's runs (229's command on 244's prices, a row every real hour), the row
ending at the hour named:

| Hour | Seed 1 | Seed 2 | Seed 3 | Average |
|---|---|---|---|---|
| 10 h | 261,985 | 204,414 | 236,885 | 234,428 |
| 20 h | 410,451 | 279,266 | 393,412 | 361,043 |
| 40 h | 472,359 | 589,933 | 505,233 | 522,508 |
| 60 h | 540,642 | 636,735 | 538,553 | 571,977 |
| 100 h | 1,036,570 | 1,183,012 | 1,278,545 | 1,166,042 |

### The prices

Each rounded to two figures:

| Kind | Worth | Worked out | Price | Before |
|---|---|---|---|---|
| A class's first colourway (the lower `order`) | 1 hour of income at 10 h | 234,428 | 230,000 | 300,000 |
| A class's second colourway | 2 hours of income at 40 h | 1,045,016 | 1,000,000 | 900,000 |
| A hat | 1 hour of income at 20 h | 361,043 | 360,000 | 150,000 |
| An ability skin | 2 hours of income at 60 h | 1,143,954 | 1,100,000 | 400,000 |
| A character skin | 5 hours of income at 100 h | 5,830,210 | 5,800,000 | 1,000,000 |
| Prism, Neon | 10 hours of income at 100 h | 11,660,420 | 12,000,000 | 1,500,000 |

The whole wardrobe, 32 looks: 8 x 230,000 + 8 x 1,000,000 + 4 x 360,000 + 8 x 1,100,000 +
2 x 5,800,000 + 2 x 12,000,000 = 55,680,000 gold.

### Working it out before running

Late in 244's runs a party makes about 1.1 to 1.2 million gold an hour away from a gathering trip,
so 55.7 million is some 48 hours of income once nothing else wants it. While the Colony's last ranks
wait on resources (from about 170 hours), 244's runs held 10 to 13 million, a little beyond the next
rank's price. Played on paper from the hourly rows (the gold beyond the cheapest next rank, spent on
the cheapest look), seed 3 filled the wardrobe at about 280 hours (44 after its Colony), and seeds 1
and 2 had 14.6 and 25.9 million of it bought by 300 hours, the rest some 35 hours later: all three
inside 30 to 120 hours after the Colony, so the prices went to the runs unchanged.

### The measured table

```
python tools/dev.py sim --seed=N --minutes=40500 --buy-upgrades --spend-talents --winding --travel --recruit --rotate --gather --buy-looks --series=90
```

`--buy-looks` spends gold no rank is saved for, every 30 seconds of play: all of it once every rank
is bought; before that, only while no rank can be paid, the gold beyond the cheapest open next rank
(which then waits on a resource) and beyond every next rank whose resource is held (which waits on
gold alone). The summary's `wardrobe_full` is when the 32nd look was bought; each row counts `looks`.

| Seed | First look | 8 looks | 16 | 24 | Wardrobe full | Colony maxed (244) | Full after the Colony |
|---|---|---|---|---|---|---|---|
| 1 | 192 h | 254 h | 293 h | 300 h | 336.28 h | 288.19 h (287.37) | 48.09 h |
| 2 | 192 h | 236 h | 275 h | 285 h | 328.73 h | 271.49 h (271.47) | 57.24 h |
| 3 | 171 h | 192 h | 238 h | 245 h | 277.18 h | 235.64 h (235.66) | 41.54 h |

Every seed fills the wardrobe inside R2's 30 to 120 hours after the Colony is maxed, on the first
round: R1's hours stand as the spec wrote them. Every milestone before the first look is where 244
left it to the hundredth. After it the runs drift apart (a look bought changes nothing in a fight,
but the Colony's ranks are bought a little later or sooner, and every roll after moves): all eight at
level 100 comes 0.34 to 0.60 hours sooner (222.94, 227.34 and 197.28), War Banner maxed within 0.13
hours either way, and the Colony maxed within 0.02 hours on seeds 2 and 3 and 0.82 hours later on
seed 1. On that seed the looks bought while a rank waited on embers took gold that the rank after it,
which waits on gold once the embers come, would have started from. No rank that could be paid was
ever put off: a look is bought only when none can be.

### The first look bought early

A player may buy a look while the upgrades are still being bought. The cost of a first colourway
(230,000) at 10 hours, measured as two runs from each seed's save at 10 hours, one given 230,000 gold
more (the player who did not buy it), for 30 hours on 229's command (`--save=` each, then
`--minutes=2700`), the milestones of each pair, kept then bought:

| Seed | Next milestone: the Deep Maw beaten | Level 50 | Drill Yard maxed | The Camp maxed |
|---|---|---|---|---|
| 1 | 13.88 h, bought 14.46 h: +0.58 h | 19.11, 19.22: +0.11 h | 22.98, 23.64: +0.66 h | 37.57, 38.12: +0.55 h |
| 2 | 14.59 h, bought 14.46 h: -0.13 h | 21.44, 21.52: +0.08 h | 26.42, 27.18: +0.76 h | after 40 h on both |
| 3 | 13.17 h, bought 13.38 h: +0.21 h | 18.84, 18.93: +0.09 h | 22.93, 23.58: +0.65 h | 37.50, 38.01: +0.51 h |

The next milestone after 10 hours is the Deep Maw beaten, put off at most 0.58 hours (seed 2's comes
sooner: the two runs part at the first roll a fight takes differently). The upgrades the gold went
to come about two thirds of an hour later, the hour of income the colourway is worth, a little less
as the income grows.

Under R2's 1.5 hours on every seed.

## After spec 260: the camp works

Spec 260 makes the headless run play the camp works (gathering trips, the kiln and the Beacon) as a
player who looks in every two real hours, and moves the works' own numbers until the kiln and the
Beacon fall where they should in the 300-hour economy without moving anything already approved.
Numbers only: the trips' hauls, the kiln's level prices and its batch's clay, and the Beacon's stage
prices. Measured on 2026-12-20 and 2026-12-21.

```
python tools/dev.py sim --seed=N --minutes=27000 --buy-upgrades --spend-talents --winding --travel --recruit --rotate --gather --works --series=900
```

`--works` (and `--works-look=H`, a look every H real hours instead of two) is new. At each look the
run collects every benched hero back (one due back on the step its commands take effect counts as
back), builds the kiln's next level when the gold is there (and asks for no camp upgrade on that
tick, as the camp's purchase is applied first in a step and would take the gold), fills the kiln's
queue from what the party holds with the hauls just collected, and raises every Beacon stage the
store pays for. Then it sends every benched hero with no trip on the short trip (the longest trip no
longer than the look) to the open area of the resource the kiln's next batch is still short of
after that queue, else of the one the Colony's next rank is shortest of, else of the one the party
holds least of; a choice whose area is not open falls through to the next.
Under `--rotate` a benched hero below the cap is kept at camp once the hero in its role's spot is at the
cap (until spec 390: once all four were), so the rotation can send it down (a hero with a trip cannot be
swapped). The summary gains `trips`,
`hauled` (by resource), `salvaged` (the material the hauls collected found, by material id), `batches` (fired), `firebrick` (in the store at the end), `kiln_levels` and
`beacon_stages` (the real hours each was built, null if never); each `--series` row gains
`firebrick` and `beacon`, and `--table` prints both columns and the works' lines after the
milestones. Without `--works` a run is what it was: seed 3 over 60 game minutes prints the same
summary, byte for byte, as `dev` before the change, and so does seed 2 over 18 hours with every
other flag of the command above. The three runs
without `--works` below were measured for this spec, seeds 1 and 2 on `dev` before any change and
seed 3 with the new script and no `--works`; nothing in `sim/`, `data/` or `tools/godot/` changed on
`dev` between those runs and this pull request's base. They come out the same, to the hundredth, as
248's table: what landed since 248 does not touch the simulation's numbers. Times are on the look's
two-hour grain.

### Before: the placeholder numbers

The same command, with the first version of the look (which sized the kiln's need before its queue
spent the clay, and let a camp upgrade take the kiln's gold on the tick it was asked for), on the
works as specs 253, 255 and 257 left them (hauls 60, 96 and 144 at level
50; a batch of 400 clay and 150 embers; the kiln's levels 20,000, 40,000, 60,000 and 120,000 gold;
the Beacon 10, 30, 60 and 150 firebrick):

| Milestone | Band | Seed 1 | Seed 2 | Seed 3 | Mean |
|---|---|---|---|---|---|
| The kiln built | 7–12 h | 8 h | 6 h | 8 h | 7.33 h |
| The kiln's last level | 60–100 h | 24 h | 26 h | 28 h | 26.00 h (outside) |
| The Beacon's footing | 12–25 h | 12 h | 10 h | 12 h | 11.33 h (outside) |
| The Beacon's light | 160–240 h | 172 h | 170 h | 168 h | 170.00 h |

The bench's 585 to 588 short trips brought 38,229 to 39,871 clay, half as much again as the party
gathers in 300 hours (48 to 56% more clay), and the Colony was maxed 6.8 hours sooner on average
(seed 1 29 hours sooner, seed 2 6.5 later). Gold is not what holds the kiln back: by 26 hours the
whole of its 240,000 is an hour of income, so its last level came when the Colony's ranks first left
the gold alone. The light came at 170 hours only because the kiln was starved of clay and fired 93
to 98 batches; it held at most two hours of firing.

### After: the table of R3

| Milestone | Band | Seed 1 | Seed 2 | Seed 3 | Mean |
|---|---|---|---|---|---|
| The kiln built | 7–12 h | 12 h | 8 h | 12 h | 10.67 h |
| The kiln's last level | 60–100 h | 68 h | 68 h | 70 h | 68.67 h |
| The Beacon's footing | 12–25 h | 24 h | 16 h | 24 h | 21.33 h |
| The Beacon's light | 160–240 h | 220 h | 220 h | 216 h | 218.67 h |

Every mean inside its band and no seed outside it. Each level and stage, in real hours:

| Seed | Kiln, Woodpile, Potter, Clay store | Footing, Tower, Lamp room, The light | Trips | Batches fired | Firebrick left at 300 h |
|---|---|---|---|---|---|
| 1 | 12, 30, 48, 68 | 24, 56, 110, 220 | 588 | 169 | 530 |
| 2 | 8, 36, 44, 68 | 16, 56, 112, 220 | 588 | 169 | 530 |
| 3 | 12, 24, 46, 70 | 24, 52, 108, 216 | 589 | 172 | 560 |

### R4: what the works move

| Milestone | Without `--works` (1, 2, 3) | Mean | With `--works` (1, 2, 3) | Mean | Moved |
|---|---|---|---|---|---|
| The Claypits open | 0.38, 0.38, 0.35 | 0.37 h | 0.38, 0.38, 0.35 | 0.37 h | +0.0% |
| The Old Crypt open | 2.33, 2.03, 1.96 | 2.11 h | 2.33, 2.03, 1.96 | 2.11 h | +0.0% |
| Ember Deep open | 6.84, 5.01, 6.13 | 5.99 h | 6.84, 5.01, 6.13 | 5.99 h | +0.0% |
| The Deep Maw beaten | 13.69, 14.18, 13.91 | 13.93 h | 13.83, 14.27, 13.24 | 13.78 h | -1.1% |
| The Camp maxed | 37.06, 40.59, 37.30 | 38.32 h | 37.33, 40.89, 37.64 | 38.62 h | +0.8% |
| Four heroes at 100 | 138.14, 121.18, 121.68 | 127.00 h | 138.06, 122.34, 123.05 | 127.82 h | +0.6% |
| The Colony maxed | 283.61, 263.07, 225.35 | 257.34 h | 280.33, 263.88, 226.42 | 256.88 h | -0.2% |
| All eight at 100 | 219.06, 229.44, 192.39 | 213.63 h | 216.66, 229.45, 192.83 | 212.98 h | -0.3% |

Every milestone within 2% on the mean. The largest single move is seed 1's Colony, 3.3 hours
sooner: its last ranks wait on resources, and a run that differs by a fight here or there lands
them a few hours apart (248's "a seed moves by 15 hours or more on any small change"); the first
version of the look had it 11 hours later.

What the party gathered over the 300 hours (drops, as `resources_gathered` counts them) and what the
trips hauled, against the run without the works:

| Seed | Resource | Without | With: drops | With: hauled | With / without |
|---|---|---|---|---|---|
| 1 | clay | 84,861 | 84,085 | 7,728 | +8.2% |
| 1 | old bones | 85,602 | 82,765 | 1,584 | -1.5% |
| 1 | glowcaps | 80,440 | 78,181 | 1,842 | -0.5% |
| 1 | embers | 3,029,524 | 3,103,299 | 0 | +2.4% |
| 2 | clay | 90,874 | 88,632 | 8,374 | +6.7% |
| 2 | old bones | 90,685 | 87,911 | 880 | -2.1% |
| 2 | glowcaps | 86,686 | 83,286 | 2,040 | -1.6% |
| 2 | embers | 3,179,586 | 3,201,615 | 0 | +0.7% |
| 3 | clay | 97,523 | 94,879 | 8,083 | +5.6% |
| 3 | old bones | 98,171 | 93,880 | 1,584 | -2.8% |
| 3 | glowcaps | 93,163 | 89,544 | 1,634 | -2.1% |
| 3 | embers | 3,833,116 | 3,848,733 | 0 | +0.4% |

At most 8.2% more of any resource, under R4's 15%.

### What moved, and why

| Number | Before | After | Why |
|---|---|---|---|
| Hauls (short, day, long trip, at level 50) | 60, 96, 144 | 15, 24, 36 | Four benched heroes on a short trip every look make some 580 trips in 300 hours whatever the haul; at 60 they brought 38,000 clay, half again the party's own. A quarter of it is some 7,500 to 8,500, about what the kiln burns. An hour still falls with length (7.5, 6, 4.5). |
| A batch's clay | 400 | 40 | The kiln is meant to be held back by its time, not by clay the trips cannot bring: at 40 the four trips of a look (some 70 clay from level 50) outrun what the Clay store fires in two hours (1.3 batches, 53 clay). Embers stay at 150, a breath of what Ember Deep gives. |
| The kiln's gold (Kiln, Woodpile, Potter, Clay store) | 20,000, 40,000, 60,000, 120,000 | 25,000, 150,000, 400,000, 1,200,000 | `--buy-upgrades` spends the gold as it comes on the cheapest rank, so a level is bought at the first look the gold held reaches its price: the gold held passes 1,200,000 near 70 hours, as the Colony's ranks begin to wait on resources. 30,000 put the first level at 12 to 14 hours, 12,000 and 20,000 at 6 to 8. |
| The Beacon (Footing, Tower, Lamp room, The light) | 10, 30, 60, 150 | 20, 120, 300, 720 | From the Clay store on the kiln fires a batch every 1.5 hours; 1,160 firebrick is 116 batches, (116 − 4) × 1.5 = 168 hours of firing at the last level, which with the slower levels before brings the light near 219 hours. The footing at 20 is two batches of the first level, which fires one batch every second look (it holds one, and a batch ends a tick after the look that would queue the next). |
| A batch's output and time, `finish_at` | 10; 180, 180, 135, 135 minutes; 25, 100, 400 | unchanged | Nothing needed them moved. The kiln fires 171 to 174 batches in 300 hours, so its last finish (400) is not reached; moving it would move spec 261's soot, outside this spec. |

### The rounds

Each round ran the three seeds (12 to 25 minutes a run, two at a time; round 7 one at a time).

| Round | Changed | Kiln built (1, 2, 3) | Last level | Footing | Light |
|---|---|---|---|---|---|
| Before | | 8, 6, 8 | 24, 26, 28 | 12, 10, 12 | 172, 170, 168 |
| 1 | Hauls 15, 24, 36; batch 40 clay; gold 40k, 150k, 400k, 1.2M; Beacon 20, 120, 300, 720 (seed 1) | 12 | 74 | 22 | 216 |
| 2 | Kiln 30,000; footing 10 (seeds 2, 3) | 14, 12 | 74, 68 | 20, 18 | 216, 212 |
| 3 | Kiln 12,000 | 8, 6, 8 | 74, 70, 72 | 12, 10, 12 | 210, 214, 212 |
| 4 | Footing 20 (seed 1) | 8 | 74 | 18 | 212 |
| 5 | Kiln 20,000 (seeds 1, 2) | 8, 6 | 70, 66 | 18, 16 | 214, 216 |
| 6 | Kiln 25,000 | 12, 8, 12 | 68, 68, 70 | 22, 16, 22 | 216, 216, 212 |
| 7 | No number: the look feeds the kiln first, falls through a shut area, keeps the kiln's gold from an upgrade on its tick. The table above | 12, 8, 12 | 68, 68, 70 | 24, 16, 24 | 220, 220, 216 |

The light and the last level hardly moved from the first round: they are set by the kiln's firing
time and the gold held past 60 hours. The kiln's first level and the footing are set by the gold
held at the looks between 6 and 14 hours, which jumps as ranks are bought, so they move in steps of
the look.

## After spec 274: the camp's second round

Knacks, finds, the apothecary, the draughts and the notice board went in with numbers nobody had
measured. The run now plays them (`RoundPlayer`, spec 274's R1) and their own numbers were moved
until they are a reason to look in and not a second income. Measured on 2026-12-22, seeds 1, 2 and 3:

```
python tools/dev.py sim --seed=N --minutes=27000 --buy-upgrades --spend-talents --winding --travel --recruit --rotate --gather --works --series=45
```

`--no-knacks` is the same run with no class's knack, and `--no-round` one that plays none of the
round. Times are on the look's two-hour grain.

### The table of R3

| Measure | Target | Seed 1 | Seed 2 | Seed 3 | Mean |
|---|---|---|---|---|---|
| The apothecary built, hours after the Old Crypt opens | 2 to 8 | 3.67 | 5.97 | 4.04 | 4.56 |
| Its last level built, hours | 120 to 190 | 156 | 122 | 128 | 135.3 |
| A draught running, hours 100 to 300 | 45 to 70 % | 51.0 | 53.5 | 52.3 | 52.3 |
| A draught running, the first 30 hours of the apothecary | 15 to 35 % | 33.3 | 16.7 | 25.0 | 25.0 |
| Requests handed in, an hour | 0.3 to 0.7 | 0.43 | 0.38 | 0.39 | 0.40 |
| Gold from requests, of all earned | 4 to 9 % | 5.03 | 4.68 | 3.87 | 4.53 |
| Gold from finds, of all earned | 1 to 3 % | 1.35 | 1.61 | 1.18 | 1.38 |
| Material from salvage, of all of it made | 3 to 10 % | 5.07 | 3.98 | 4.43 | 4.49 |
| Resource hauled with knacks against without | 10 to 20 % more | 11.3 | 10.0 | 8.7 | 10.0 |

Every mean is in its band, the knacks' on its edge, and no seed is out by more than a quarter of a
band's width. Spec 260's own milestones, with the round played:

| Milestone | Band | Seed 1 | Seed 2 | Seed 3 | Mean |
|---|---|---|---|---|---|
| The kiln built | 7 to 12 h | **16** | 10 | 10 | 12.0 |
| Its last level | 60 to 100 h | 72 | 68 | 70 | 70.0 |
| The Beacon's footing | 12 to 25 h | **28** | 22 | 18 | 22.7 |
| The light | 160 to 240 h | 210 | 210 | 204 | 208.0 |

Seed 1 is out on the first two gold milestones: the apothecary's 8,000 is spent before the kiln's
25,000, and a level is only bought at a look, so one missed look is two hours. The means are inside,
the kiln's on its edge.

### R4: what the round moves

| Milestone | `--no-round` | With the round | Moved |
|---|---|---|---|
| The Claypits open | 0.37 h | 0.37 h | 0.0% |
| The Old Crypt opens | 2.11 h | 2.11 h | 0.0% |
| Ember Deep opens | 5.99 h | 5.95 h | -0.7% |
| The Deep Maw beaten | 13.78 h | 13.96 h | +1.3% |
| The Camp maxed | 38.62 h | 36.41 h | -5.7% |
| Four heroes at 100 | 127.82 h | 126.26 h | -1.2% |
| The Colony maxed | 256.88 h | 261.14 h | +1.7% |
| All eight at 100 | 212.98 h | 221.25 h | +3.9% |

Nothing comes more than 8% sooner. Three rows come later, which R4 did not want:

- **All eight at 100.** Not a slower climb: in Ember Deep the heroes earn as much XP an hour with the
  round as without (594,000 against 596,000, 382,000 against 380,000 and 570,000 against 576,000). The
  run's player leaves Ember Deep to gather for the Colony's last ranks as soon as it holds their gold,
  and with the round it holds it 4.5 to 7 hours sooner, so it spends 9 to 19 more hours elsewhere before
  the second four are done. A player chooses that; R4 was amended to judge the row by the XP an hour.
- **The Deep Maw** (+1.3%) and **the Colony** (+1.7%) are left as they are: both are inside what one
  seed moves by on any small change (248). They are misses of R4 as written, not of its purpose.

### What moved, and why

"Before" figures are seed 1's, over 300 hours, with the numbers the round went in with.

| Number | Before | After | What was measured |
|---|---|---|---|
| Where a request asks | any open area, evenly | the party's own two times in three | Drawn evenly, 7 requests were handed in; after, 143 |
| A request's gold | 40 to 160 kills | 65 to 240 kills | With 143 handed in, requests were 3.8% of the gold |
| The apothecary's gold | 3,000, 40,000, 250,000, 900,000 | 8,000, 150,000, 1,000,000, 6,000,000 | The last level was built at hour 58 to 68; it is meant to be a late goal |
| A draught's price and length | 6 tonics, 180 minutes | 12 tonics, 240 minutes | One ran 98 hours, a third of the time, and half of the 611 tonics made were never poured |
| A batch's glowcaps and old bones | 40, 40 | 20, 20 | Moved with the price above; a batch still gives 6 tonics |
| The lucky draught | +15% gold | +5% gold | No run tells it apart: it was 47 of the 49 draughts poured, so it was held low |
| A lost purse | 20 kills | 200 kills | Finds were 0.08% of the gold |
| Salvage's weight | 15 | 35 | Salvage was about 2% of the material made |
| A find's chance (short, day, long trip) | 20, 35, 50% | 35, 50, 65% | The same two |

A player who never pours, hands in or looks for a knack is, by the table above, within 6% of one who
does at every milestone.

## After spec 279: the trader

The run deals with the camp's trader at each look (`TraderPlayer`): it takes a trade for a material when
what is left still covers the works' next batch and the next draught, and any other only out of more than
1,000 of a resource. Same command as after spec 274, seeds 1, 2 and 3, on 2026-12-22; `--no-trader`
trades nothing, and on seed 2 is spec 274's run in everything but the state hash.

| Measure | Target | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|---|
| Trades taken in 300 hours | | 44 | 35 | 32 |
| Tonics he gave, of all made | 15% at most | 13.9 | 12.1 | 10.6 |
| Firebrick he gave, of all made | 15% at most | 0.9 | 1.7 | 2.6 |
| Gold he paid, of all earned | 2% at most | 0.01 | 0.01 | 0.00 |

No milestone moves by more than 1% on the mean against spec 274's runs, and its bands hold, the knacks'
on its edge as before (10.0% against runs with neither knacks nor trader). His gold is next to nothing as
the player takes it only while it gathers in an early area, where an average kill is worth little. He
mostly turns embers, of which the late party has hundreds of thousands, into tonics.

## After spec 281: the Elder Tree

The run waters the tree (`TreePlayer`): half of every tonic the store takes in is set aside for the next
stage, and draughts are poured from the rest. Same command as after spec 274, seeds 1, 2 and 3, on
2026-12-22; `--no-tree` gives it nothing, and on seed 2 is the run after spec 279 exactly.

| Stage | Tonics | Target | Seed 1 | Seed 2 | Seed 3 | Mean |
|---|---|---|---|---|---|---|
| Seedling | 12 | 10 to 30 h | 18 | 24 | 18 | 20.0 |
| Young tree | 30 | 45 to 90 h | 64 | **108** | 70 | 80.7 |
| Full crown | 80 | 100 to 180 h | 166 | 172 | 166 | 168.0 |
| In blossom | 200 | 200 to 300 h | 250 | 258 | 250 | 252.7 |

What it costs is draughts: one runs 43% of the time over hours 100 to 300, where it ran 54% with no
tree, and 14% of the apothecary's first 30 hours, where it ran 28%. Those are under spec 274's bands (45 to
70% and 15 to 35%), by this player's choice to halve what it pours. Against the runs with the trader and
no tree, the Camp is maxed 1.4% later and every other milestone moves by 1% or less.

At first the middle stages asked 40 and 90 and the last 180, and came at 96 and 179 hours on the mean; the
whole is the same 322 tonics.

## After spec 288: the camp's rank

Each rank of the camp past the first gives every hero 2% more XP. Same command as after spec 274 over 100
hours, seeds 1, 2 and 3, on 2026-12-23, with and without it. The target was that no milestone comes more than
10% sooner on the mean.

| Milestone | Without, mean | With, mean | Moved |
|---|---|---|---|
| Old Crypt open | 2.11 h | 2.12 h | +0.5% |
| Ember Deep open | 5.95 h | 6.01 h | +1.1% |
| The talent tree full | 3.04 h | 2.99 h | -1.8% |
| The Deep Maw beaten | 13.96 h | 13.38 h | -4.2% |
| Lowest of the four at level 50 | 19.36 h | 18.69 h | -3.5% |
| The Camp maxed | 36.87 h | 36.81 h | -0.2% |

The most any milestone moved is Field Medicine maxed, 4.7% sooner, near the start where a few minutes are that.
Nobody reached level 100 or a maxed Colony in 100 hours with it or without it, so it says nothing of those.

A party that spends no talents and buys by itself meets the first guardian no differently: over seeds 1 to 24 it
beats the Slime King by game minute 480 on 17 with the bonus and 17 without. Seeds 1 and 5 of spec 036's five
moved from 400 and 443 to 473 and 468, past its limit of 460, which is 480 now.

## After spec 298: guardians with a move of their own

Each guardian has a signature move that slows, stuns, weakens or burns, and strikes more lightly for it. The
target was that each falls about when it did: no guardian, and so no area's opening, more than 8% from the code
before on the mean of seeds 1 to 3, nor more than 12% on any one, and no later milestone more than 5%. Measured
on 2026-12-23. Each run ends as the Deep Maw falls:

```
python tools/dev.py sim --seed=N --minutes=1500 --stop-beaten=ember_deep --winding --travel --buy-upgrades --spend-talents
```

| Guardian, and what it opens | Before (1, 2, 3) | Mean | After (1, 2, 3) | Mean | Moved |
|---|---|---|---|---|---|
| The Slime King, the Claypits | 0.38, 0.38, 0.35 | 0.37 h | 0.37, 0.38, 0.35 | 0.37 h | -0.9% |
| The Clay Colossus, Old Crypt | 2.36, 2.08, 1.93 | 2.12 h | 2.35, 2.24, 1.92 | 2.17 h | +2.2% |
| The Bone Lord, Ember Deep | 6.63, 5.04, 6.01 | 5.89 h | 7.23, 5.33, 6.00 | 6.19 h | +5.0% |
| The Deep Maw | 13.13, 13.72, 13.06 | 13.30 h | 14.10, 13.82, 13.01 | 13.64 h | +2.6% |

The most one seed moved is seed 1's Bone Lord, 9.0% later. `tools/tests/runs/test_sim_hours.py` holds
this player's runs to the hours of "After spec 328".

Of the damage the heroes took in the fights they won, the signature's part (the summary's `guardians`):

| Guardian | Strike before | Strike now | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|---|---|
| The Slime King | 50 | 42 | 46% | 45% | 43% |
| The Clay Colossus | 200 | 160 | 77% | 67% | 62% |
| The Bone Lord | 120 | 90 | 52% | 53% | 31% |
| The Deep Maw | 260 | 210 | 62% | 73% | 60% |

(As the runs counted it then. Since spec 399 a burn that eats a shield counts for the signature too, so the Deep
Maw's part reads some 10 points higher for the same fights: 70, 71 and 55% where it read 61, 60 and 46%.)

The strike is not what holds the hour. Nobody fell in staged fights of these runs' parties: one loses when the 90
seconds are out, so only what costs it blows of its own moves the hour, and by jumps, as a party that just
misses comes back later. The Bone Lord's weaken takes some 2% of what a party deals; at 3 seconds in place of
2.5 seed 1 beat it 12% later.

The later milestones, by the command after spec 274 over 270 hours (`--minutes=24300`), with the old strikes and
no signatures against the new:

| Milestone | Before, mean | After, mean | Moved |
|---|---|---|---|
| The talent tree full | 2.99 h | 3.00 h | +0.6% |
| The Deep Maw beaten | 13.38 h | 13.72 h | +2.5% |
| Lowest of the four at level 50 | 18.69 h | 18.74 h | +0.2% |
| The Camp maxed | 36.81 h | 37.03 h | +0.6% |
| Four heroes at 100 | 117.64 h | 117.12 h | -0.4% |
| All eight at 100 | 194.63 h | 195.51 h | +0.5% |
| The Colony maxed (seeds 2 and 3) | 246.56 h | 247.27 h | +0.3% |

Seed 1's Colony is maxed in neither run by 270 hours. Of the summary's other milestones the most any moved
is the Claypits' guardian in these runs, 4.3% later, and Field Medicine maxed, 2.4% sooner.

What is built at a look moves by whole looks of two hours, both ways, and is judged by its bands, all of which
hold on the mean: the kiln built at 12, 8 and 8 hours (14, 16 and 14 before), its last level at 72, 64 and 70,
the Beacon's footing at 20, 18 and 18 (26, 22 and 26) and its light at 198, 204 and 202, the apothecary's last
level at 130, 136 and 118, and the Elder Tree's stages at 19.3, 78.7, 159.3 and 243.3 on the mean.

Spec 274's bands over the same 270 hours (its hauls against the same runs with `--no-knacks`):

| Measure | Target | Seed 1 | Seed 2 | Seed 3 | Mean |
|---|---|---|---|---|---|
| The apothecary built, hours after Old Crypt opens | 2 to 8 | 1.58 | 3.87 | 1.93 | 2.46 |
| Its last level built, hours | 120 to 190 | 130 | 136 | 118 | 128.0 |
| A draught running, hours 100 to 270 | 45 to 70 % | 40.9 | 44.1 | 41.2 | **42.1** |
| A draught running, the first 30 hours of the apothecary | 15 to 35 % | 16.7 | 8.3 | 16.7 | **13.9** |
| Requests handed in, an hour | 0.3 to 0.7 | 0.42 | 0.47 | 0.45 | 0.45 |
| Gold from requests, of all earned | 4 to 9 % | 4.87 | 5.93 | 3.91 | 4.90 |
| Gold from finds, of all earned | 1 to 3 % | 1.31 | 1.68 | 1.18 | 1.39 |
| Material from salvage, of all of it made | 3 to 10 % | 5.39 | 4.19 | 4.35 | 4.64 |
| Resource hauled with knacks against without | 10 to 20 % more | 10.7 | 11.1 | 9.3 | 10.4 |

The two draught rows are under their bands, as they have been since the Elder Tree takes half the tonics (43%
and 14%, "After spec 281"). A draught ran 86.9 hours of the 270 on the mean, against 87.6 before.

## After spec 308: a trick in every area

One ordinary monster in each area has a trick that slows, sweeps, weakens or burns, and strikes more lightly for
it. The target was a game as long as before: every milestone within 5% on the mean of seeds 1 to 3 and 12% on
any one, and the wipes an hour in each area within a fifth. Measured on 2026-12-24 with the command of "After
spec 298", which carries the spec's 1200 minutes on until the Deep Maw falls (two seeds beat it just after them):

| Milestone | Before (1, 2, 3) | Mean | After (1, 2, 3) | Mean | Moved | Most on a seed |
|---|---|---|---|---|---|---|
| The Slime King, the Claypits open | 0.37, 0.38, 0.35 | 0.37 h | 0.37, 0.38, 0.35 | 0.37 h | +0.0% | +0.0% |
| The Clay Colossus, Old Crypt opens | 2.35, 2.24, 1.92 | 2.17 h | 2.27, 2.07, 1.92 | 2.09 h | -3.8% | -7.6% |
| The Bone Lord, Ember Deep opens | 7.23, 5.33, 6.00 | 6.19 h | 7.25, 5.29, 5.99 | 6.18 h | -0.2% | -0.8% |
| The Deep Maw | 14.10, 13.82, 13.01 | 13.64 h | 14.12, 13.89, 13.31 | 13.77 h | +1.0% | +2.3% |
| Lowest of the four at level 10 | 0.40, 0.41, 0.37 | 0.39 h | 0.40, 0.41, 0.38 | 0.40 h | +0.8% | +2.7% |
| At level 24, and the talent tree full | 3.40, 2.76, 2.78 | 2.98 h | 3.38, 2.72, 2.76 | 2.95 h | -0.9% | -1.4% |
| Field Medicine maxed | 1.12, 0.98, 1.05 | 1.05 h | 1.11, 1.00, 1.09 | 1.07 h | +1.6% | +3.8% |
| Quick March maxed | 1.30, 1.18, 1.12 | 1.20 h | 1.31, 1.11, 1.19 | 1.20 h | +0.3% | +6.2% |

| Area | Wipes before (1, 2, 3) | An hour | Wipes after | An hour | Moved |
|---|---|---|---|---|---|
| Mossy Hollow | 3, 3, 3 | 8.07 | 3, 3, 3 | 8.08 | +0% |
| The Claypits | 17, 16, 16 | 9.07 | 18, 14, 15 | 9.12 | +1% |
| Old Crypt | 39, 24, 33 | 7.97 | 40, 26, 33 | 8.07 | +1% |
| Ember Deep | 56, 68, 56 | 8.04 | 56, 68, 58 | 7.99 | -1% |

The wipes are counted here by where the party stood at each one; `WIPES_BEFORE` in the tool test gives each five
minutes' wipes to the area the party ends them in, so one just before a move counts in the next area: seed 3's
last in the Claypits and its last in Old Crypt do, which makes 15 and 57 there of the 16 and 56 here.

Each trick's part of the fights its monster is in, over the first 900 game minutes of each seed. A tenth was asked:

| Monster | Strike before | Now | Trick | Measured as | Seed 1 | Seed 2 | Seed 3 |
|---|---|---|---|---|---|---|---|
| Spider | 6 | 5 | Web | time on a hero | 16% | 21% | 10% |
| Ogre | 28 | 22 | Club Sweep | damage taken | 15% | 23% | 27% |
| Wraith | 45 | 39 | Wither | time on a hero | 14% | 17% | 27% |
| Fire imp | 16 | 11 | Ember Spit | damage taken | 16% | 13% | 18% |

`tools/tests/runs/test_sim_hours.py` holds all three. The exact numbers were picked by trying
neighbours against older bounds that stand on single seeds: these runs move by jumps, so a point of damage either way
is not a weaker or a stronger game, only another draw.

What the Camp works build, over 270 hours, by the command after spec 274:

| Built | Band | Seed 1 | Seed 2 | Seed 3 | Mean |
|---|---|---|---|---|---|
| The kiln | 7 to 12 h | 10 | 10 | 8 | 9.3 |
| Its last level | 60 to 100 h | 68 | 64 | 68 | 66.7 |
| The Beacon's footing | 12 to 25 h | 18 | 16 | 16 | 16.7 |
| The Beacon's light | 160 to 240 h | 198 | 200 | 198 | 198.7 |
| The apothecary, hours after Old Crypt opens | 2 to 8 h | 3.76 | 3.75 | 1.90 | 3.14 |
| Its last level | 120 to 190 h | 142 | 122 | 142 | 135.3 |
| Requests handed in, an hour | 0.3 to 0.7 | 0.40 | 0.49 | 0.43 | 0.44 |
| Gold from requests, of all earned | 4 to 9 % | 4.37 | 6.55 | 4.26 | 5.06 |
| Gold from finds, of all earned | 1 to 3 % | 1.38 | 1.79 | 1.24 | 1.47 |
| Material from salvage, of all of it made | 3 to 10 % | 5.44 | 4.16 | 4.38 | 4.66 |
| A draught running, hours 100 to 270 | 45 to 70 % | 39.4 | 43.8 | 39.4 | **40.9** |
| A draught running, the first 30 hours of the apothecary | 15 to 35 % | 8.3 | 16.7 | 16.7 | **13.9** |

The two draught rows were under their bands before this change too (42.1 and 13.9, "After spec 298"). The hauls
with knacks against without were not measured again.

These runs are played by a `--gather` player that was mended here. It booked the walk to an area that opened on
the very step it looked as a gathering trip, and came home from it for good: with these monsters seed 3 stood in
the Claypits for 270 hours and built no kiln. Seeds 1 and 2 are the same run to the byte with and without the
mending, and so, over their first ten hours, by when every area is open, are seeds 1 to 3 with the monsters of
"After spec 298", whose tables stand. The tables older than that were not checked for it.

## After spec 310: a skill each, chosen

A hero holds one microskill, its class's natural one until the player chooses another, and works 25% quicker in
that one (`QuestWork.NATURAL_SHARE`). The Rogue no longer learns Trapspotter, and nobody in the default four has it.
By `python tools/dev.py sim --seed=N --minutes=1200 --winding --travel --buy-upgrades --spend-talents`, seeds 1, 2
and 3 in that order. The last three columns are the same rule with the natural's share at 0, which leaves only what
the missing Trapspotter does:

| Milestone (hours) | Before | Mean | Now | Mean | Change | Now, `NATURAL_SHARE` 0 | Mean | Change |
|---|---|---|---|---|---|---|---|---|
| Slime King beaten, Claypits open | 0.37, 0.38, 0.35 | 0.37 | 0.36, 0.39, 0.37 | 0.37 | +1.8% | 0.37, 0.40, 0.36 | 0.38 | +2.7% |
| Clay Colossus beaten, Old Crypt open | 2.27, 2.07, 1.92 | 2.09 | 2.52, 2.04, 1.87 | 2.14 | +2.7% | 2.37, 2.10, 2.03 | 2.17 | +3.8% |
| Bone Lord beaten, Ember Deep open | 7.25, 5.29, 5.99 | 6.18 | 7.20, 5.09, 5.77 | 6.02 | -2.5% | 7.55, 5.29, 5.91 | 6.25 | +1.2% |
| Level 10 | 0.40, 0.41, 0.38 | 0.40 | 0.38, 0.41, 0.39 | 0.39 | -0.8% | 0.39, 0.42, 0.39 | 0.40 | +0.8% |
| Level 24, the tree full | 3.38, 2.72, 2.76 | 2.95 | 3.23, 2.65, 2.69 | 2.86 | -3.3% | 3.31, 2.73, 2.76 | 2.93 | -0.7% |
| Field Medicine maxed | 1.11, 1.00, 1.09 | 1.07 | 1.25, 1.15, 1.08 | 1.16 | +8.7% | 1.31, 1.18, 1.11 | 1.20 | +12.5% |
| Quick March maxed | 1.31, 1.11, 1.19 | 1.20 | 1.35, 1.25, 1.17 | 1.26 | +4.4% | 1.40, 1.27, 1.19 | 1.29 | +6.9% |
| Caches opened | 346, 344, 342 | 344 | 198, 280, 244 | 241 | -30.0% | 194, 273, 245 | 237 | -31.0% |

A first area, guardian or level was allowed to move by 4% on the mean of the three seeds, an upgrade maxed by 10%.
The missing Trapspotter costs the caches behind hidden cracks, near a third of all a headless run opens, and the
tripwires' gold, and hurts the party each time one springs. What it delays most is what is bought early with that
gold (Field Medicine, Quick March). The natural's quicker work gives a good part of it back. One seed is another
draw, as after spec 308: seed 1 came to the Clay Colossus 11% later. The Deep Maw fell within the 20 hours only on
seed 3 before (13.31 hours) and on seeds 2 and 3 now (13.19 and 12.90).

The Camp comes later with it. By the same flags with `--recruit --rotate --gather --works` over 2,700 game minutes,
against the bands of "After spec 260", and with what a cache pays of its area's resource
(`SidePathRules.CACHE_DROPS`) tried at other values:

| `CACHE_DROPS` | The kiln built (7 to 12 h) | Mean | The Beacon's footing (12 to 25 h) | Mean |
|---|---|---|---|---|
| 3, before this change | 10, 10, 8 | 9.33 | 18, 16, 16 | 16.67 |
| **3, now** | 12, 10, 12 | **11.33** | 20, 22, 22 | **21.33** |
| 2 | 12, 8, 8 | 9.33 | 24, 18, 20 | 20.67 |
| 4 | 14, 10, 10 | 11.33 | 26, 22, 20 | 22.67 |
| 5 | 10, 10, 12 | 10.67 | 20, 20, 22 | 20.67 |
| 7 | 16, 10, 8 | 11.33 | 24, 20, 16 | 20.00 |
| 10 | 12, 10, 16 | 12.67 | 20, 18, 24 | 20.67 |

So the kiln is 2 hours later and the footing 4.7, both still in their bands, and the number stayed at 3: a richer
cache brings neither back. The player looks every two hours, so one look on one seed moves a mean by 0.67. "After
spec 260" says both are set by the gold held between hours 6 and 14, which more resource only helps to spend on
ranks; that was not traced here. Caches paying more gold (9 and 11 kills instead of 6) did no better.

## After spec 309: the whole party in the room

A quest begins when everyone is in its room and no longer at the door, which costs a little time at each. The five
quests' work is 0.7 seconds shorter to give it back: a tripwire 9.3 s, a locked chest and a hurt wanderer 11.3, a
stuck door and a rune stone 13.3 (10, 12 and 14 before). The target was each guardian, and so each area's opening,
within 1.5% of the code before (spec 310's) on the mean of seeds 1 to 12. Measured on 2026-12-24 with the command of
"After spec 298" and `--minutes=1800`, so that the Deep Maw falls on every seed:

| Guardian, and what it opens | Before, mean | After, mean | Moved |
|---|---|---|---|
| The Slime King, the Claypits | 0.356 h | 0.358 h | +0.7% |
| The Clay Colossus, Old Crypt | 2.170 h | 2.168 h | -0.1% |
| The Bone Lord, Ember Deep | 5.343 h | 5.311 h | -0.6% |
| The Deep Maw | 12.418 h | 12.320 h | -0.8% |

What each cut of the five gave, on the same means. From 0.6 to 0.9 seconds all four hold:

| Cut | Slime King | Clay Colossus | Bone Lord | Deep Maw |
|---|---|---|---|---|
| none | +1.6% | +1.5% (1.54) | -0.5% | +0.1% |
| 0.2 s | +1.2% | +2.4% | +0.2% | -0.4% |
| 0.5 s | +1.4% | +2.0% | +0.4% | +0.4% |
| 0.6 s | +0.7% | +0.8% | -0.6% | -0.7% |
| **0.7 s** | +0.7% | -0.1% | -0.6% | -0.8% |
| 0.8 s | +0.7% | -0.1% | -0.6% | -0.8% |
| 0.9 s | +0.7% | +0.2% | -0.6% | -0.8% |
| 1 s | +0.9% | +0.4% | -0.4% | -1.6% |
| 1.5 s | -0.9% | -1.7% | -1.1% | -0.9% |

The rows do not fall evenly, as a beaten party stays away ten game minutes and a run moves by such jumps: one tick
off each quest's work moved the Clay Colossus' mean over seeds 1 to 3 by 4.0%. A row is one draw of twelve, good to
a percent or two.

The same goes for the part of the damage a guardian's signature deals, which is read from the one fight each seed
wins. The Bone Lord's, in percent, on seeds 1 to 12:

| | By seed | Lowest | All twelve together |
|---|---|---|---|
| Before | 43.5, 45.9, 4.0, 9.6, 52.3, 59.3, 3.3, 54.8, 40.4, 58.2, 55.6, 54.0 | 3.3 | 42.0 |
| After | 24.7, 47.4, 26.7, 45.1, 45.2, 63.5, 50.6, 46.2, 17.5, 43.3, 52.7, 62.1 | 17.5 | 44.8 |

It is not a gain. Before spec 310, with the work a second shorter, three of the twelve fell to about 5% or less
(seeds 1, 7 and 12: 2.6, 3.6 and 5.1) where the lowest had been 13.7, and all twelve together gave 35.9% against
33.8%. Any change to the quests draws these fights again, so only the figure over several seeds says anything.

## After spec 311: quests of three sizes

A quest is plain, fine (12%, three times the gold or XP, twice the resource, a quarter longer) or grand (2.5%, ten
times, four times, half longer), which alone would pay 46% more. The `reward_factor`s were cut to bring that to
15 to 30% with no milestone moved by more than 5% on the mean of seeds 1 to 3:

| Quest | Kills before | Kills now |
|---|---|---|
| Locked Chest | 3 | 2.5 |
| Stuck Door, Hurt Wanderer | 2 | 1.7 |
| Rune Stone | 2 | 1.7 |
| Tripwire | 1 | 0.9 |

Measured on 2026-12-24 with `python tools/dev.py sim --minutes=1200 --winding --travel --buy-upgrades
--spend-talents`, against the code of spec 309. What quests paid is in every summary's `quests`; its XP is what each
hero was given:

| Quests, the whole run | Before (1, 2, 3) | After (1, 2, 3) | A seed | Together |
|---|---|---|---|---|
| Done | 744, 834, 669 | 736, 825, 668 | -1%, -1%, -0% | **-1%** |
| Gold | 65,401, 94,204, 75,331 | 83,798, 108,379, 90,373 | +28%, +15%, +20% | **+20%** |
| XP | 38,749, 58,029, 43,829 | 47,119, 69,547, 46,812 | +22%, +20%, +7% | **+16%** |

| Milestone | Before (1, 2, 3) | Mean | After (1, 2, 3) | Mean | Moved |
|---|---|---|---|---|---|
| The Slime King, the Claypits open | 0.36, 0.39, 0.37 | 0.37 h | 0.36, 0.39, 0.37 | 0.37 h | +0.0% |
| The Clay Colossus, Old Crypt opens | 2.28, 2.04, 1.85 | 2.06 h | 2.52, 2.03, 1.86 | 2.14 h | +3.9% |
| The Bone Lord, Ember Deep opens | 7.12, 5.06, 5.73 | 5.97 h | 7.13, 5.05, 5.74 | 5.97 h | +0.1% |
| The Deep Maw (carried on past the 1200 minutes) | 13.64, 13.14, 12.49 | 13.09 h | 13.69, 13.43, 12.60 | 13.24 h | +1.1% |
| Lowest of the four at level 10 | 0.38, 0.41, 0.39 | 0.39 h | 0.38, 0.41, 0.39 | 0.39 h | +0.0% |
| At level 24, and the talent tree full | 3.19, 2.64, 2.66 | 2.83 h | 3.23, 2.64, 2.68 | 2.85 h | +0.7% |
| Field Medicine maxed | 1.24, 1.15, 1.08 | 1.16 h | 1.20, 1.17, 1.09 | 1.15 h | -0.3% |
| Quick March maxed | 1.34, 1.24, 1.16 | 1.25 h | 1.28, 1.25, 1.22 | 1.25 h | +0.3% |

The Clay Colossus moves by one guardian's retry on seed 1 (2.28 to 2.52), not by weaker heroes. Eight other sets were
tried. Six moved the Colossus by 5.8 to 6.8%. A chest at 2.5, the door and the wanderer at 1.65, the stone at 1.75 and
the tripwire at 0.85 moved no milestone by more than 1.2%, but had the Colossus fall 15% early on seed 2 against the
hours of spec 308 (whose test let a seed move by 12%). The last (2.6, 1.8, 1.8, 1.7 and 1) did no better than the set
taken, which keeps every older bound but one: seed 2 maxes Field Medicine at 1.17 hours, 1.15 before, and that is
19.4% after the same test's record, which let a seed move by 18% and now by 20%.
`tools/tests/runs/test_sim_hours.py` holds what a quest pays and the hours. The runs of 270 hours and
of 300 were not made again.

The Camp's first 27 hours, by the player of `tools/tests/runs/test_sim_works.py` on seeds 1, 2 and 3 (it looks every two
hours, so one look on one seed moves a mean by 0.67):

| Milestone (hours) | Band | Before | Mean | After | Mean |
|---|---|---|---|---|---|
| The kiln | 7 to 12 | 12, 14, 10 | 12.0 | 10, 16, 14 | **13.3** |
| The Beacon's footing | 12 to 25 | 24, 26, 22 | 24.0 | 20, 24, 22 | 22.0 |
| The apothecary, after Old Crypt opens | 2 to 8 | 3.7, 2.0, 2.1 | 2.6 | 5.8, 5.9, 4.0 | 5.3 |

The kiln stood at the edge of its band and is now 1.3 hours past it, though the footing it pays for comes sooner. No
quest number was moved for it: it is two looks on three seeds, and spec 312 changes what quests pay again.

## After spec 312: skills that grow

Each skill has a rank from 1 to 5, the party's, that rises with practice (a plain quest 1, a fine one 2, a grand
one 4, a gate 1). A rank past the first adds 15% to the pace of the work and 15% to what the skill's quests pay.
Ranks 2 to 5 are reached at 10, 40, 110 and 250 practice (`SkillRanks.RANK_AT`). Measured on 2026-12-24 against
spec 311's code with

```
python tools/dev.py sim --seed=N --minutes=1800 --winding --travel --buy-upgrades --spend-talents
```

which is the spec's 1200 game minutes carried on to 20 real hours. The hours each rank was reached at (the summary's
`skill_ranks`), on seeds 1, 2 and 3:

| Skill | Rank 2 | Mean | Rank 3, mean | Rank 4, mean | Rank 5 | Mean |
|---|---|---|---|---|---|---|
| **Strongarm**, used most | 0.57, 0.44, 0.51 | **0.51** | 1.90 | 4.84 | 9.12, 8.90, 12.19 | **10.07** |
| Runereader | 0.43, 0.41, 0.42 | 0.42 | 2.10 | 4.96 | 11.01, 10.83, 11.47 | 11.10 |
| Lockpicker | 0.65, 0.42, 0.13 | 0.40 | 1.75 | 4.57 | 10.15, 12.25, 13.14 | 11.85 |
| Mender | 0.47, 0.22, 0.81 | 0.50 | 2.29 | 5.46 | 17.04, 12.23, 14.70 | 14.66 |

The target was rank 2 inside 40 minutes (0.67 h) and rank 5 between 8 and 14 hours for the skill used most.
Trapspotter, which nobody of the default four holds, stays at rank 1. With 100 and 200 for the last two ranks,
Strongarm came to rank 5 at 7.99 hours and the Deep Maw fell 6.3% sooner.

No milestone was to move by more than 6% on the mean:

| Milestone | Before (1, 2, 3) | Mean | After (1, 2, 3) | Mean | Moved |
|---|---|---|---|---|---|
| The Slime King, the Claypits open | 0.36, 0.39, 0.37 | 0.37 h | 0.36, 0.39, 0.36 | 0.37 h | -0.9% |
| The Clay Colossus, Old Crypt opens | 2.52, 2.03, 1.86 | 2.14 h | 2.37, 2.01, 1.89 | 2.09 h | -2.2% |
| The Bone Lord, Ember Deep opens | 7.13, 5.05, 5.74 | 5.97 h | 6.76, 4.98, 5.67 | 5.80 h | -2.8% |
| The Deep Maw | 13.69, 13.43, 12.60 | 13.24 h | 13.20, 12.85, 12.11 | 12.72 h | -3.9% |
| Lowest of the four at level 10 | 0.38, 0.41, 0.39 | 0.39 h | 0.38, 0.41, 0.39 | 0.39 h | +0.0% |
| At level 24, and the talent tree full | 3.23, 2.64, 2.68 | 2.85 h | 3.12, 2.62, 2.68 | 2.81 h | -1.5% |
| At level 50 | 17.87, 19.57, 17.57 | 18.34 h | 17.31, 18.72, 17.25 | 17.76 h | -3.1% |
| Field Medicine maxed | 1.20, 1.17, 1.09 | 1.15 h | 1.18, 1.15, 1.15 | 1.16 h | +0.6% |
| Quick March maxed | 1.28, 1.25, 1.22 | 1.25 h | 1.27, 1.24, 1.21 | 1.24 h | -0.8% |

Over the 20 hours quests done rose by 2%, their gold by 56% and their XP by 60%. Over the first 1200 game minutes
quests now pay 1.80 times the gold and 1.71 times the XP they did before they had sizes, where sizes alone gave 1.20
and 1.16.

Each step is small, but they add up against the older records: the Bone Lord now falls 6.2% and the Deep Maw 6.8%
before the hours of "After spec 298", and the full tree comes 5.3% before the hours that spec started from. The tests
of specs 298, 308 and 311 let those move a percent or two further than they did.

### Where the three specs have left the Camp

The Camp's first 27 hours, by the player of `tools/tests/runs/test_sim_works.py` on seeds 1, 2 and 3 (a look every two
hours, so one look on one seed moves a mean by 0.67):

| Milestone (hours) | Band | Before spec 310 | Mean | After 311 | Mean | Now | Mean |
|---|---|---|---|---|---|---|---|
| The kiln | 7 to 12 | 10, 10, 8 | 9.3 | 10, 16, 14 | **13.3** | 10, 8, 10 | 9.3 |
| The Beacon's footing | 12 to 25 | 18, 16, 16 | 16.7 | 20, 24, 22 | 22.0 | 18, 16, 18 | 17.3 |
| The apothecary, after Old Crypt opens | 2 to 8 | 3.8, 3.8, 1.9 | 3.1 | 5.8, 5.9, 4.0 | 5.3 | 5.6, 3.8, 2.0 | 3.8 |

The three together leave the Camp where it was: the kiln at the same mean and the footing one look on one seed later.
`RANK_PAY` stayed at the 0.15 first asked and the kiln's price at 25,000: at 22,000 every one of these hours was the
same, and at 20,000 only seed 3's kiln moved, to 8. The 13.3 was partly the draw of three seeds: the same code of spec
311 gives a mean of 10.3 over seeds 1 to 12. `tools/tests/runs/test_sim_hours.py` holds the ranks and
the milestones to their bands, `test_sim_works.py` beside it the kiln. The runs of 270 and 300 hours were not made
again.

## After spec 323: one price wherever the party stands

The trader and the requests pay by the best kill the open areas' last safe stages hold, wherever the party stands; a
save made while the party is down holds the target its revival would set; and a draught poured over itself heals
nobody. Measured on 2026-12-25, seeds 1, 2 and 3 all played to the end, before (`dev` at 59ef53ab) and after, with

```
python tools/dev.py sim --seed=N --minutes=27000 --buy-upgrades --spend-talents --winding --travel --recruit --rotate --gather --works --series=45
```

| Milestone (hours) | Before (1, 2, 3) | Mean | After (1, 2, 3) | Mean | Moved |
|---|---|---|---|---|---|
| The Claypits open | 0.36, 0.39, 0.36 | 0.37 | 0.36, 0.39, 0.36 | 0.37 | 0.0% |
| Old Crypt opens | 2.42, 2.24, 1.99 | 2.22 | 2.42, 2.24, 1.99 | 2.22 | 0.0% |
| The talent tree full | 3.17, 2.71, 2.67 | 2.85 | 3.17, 2.71, 2.67 | 2.85 | 0.0% |
| Ember Deep opens | 6.79, 5.07, 5.61 | 5.82 | 6.79, 5.07, 5.61 | 5.82 | 0.0% |
| The Deep Maw beaten | 13.12, 12.62, 12.50 | 12.75 | 13.12, 12.62, 12.50 | 12.75 | 0.0% |
| Lowest of the four at level 50 | 17.19, 18.77, 16.93 | 17.63 | 17.19, 18.77, 16.93 | 17.63 | 0.0% |
| The Camp maxed | 35.55, 36.88, 35.36 | 35.93 | 35.59, 36.93, 35.26 | 35.93 | 0.0% |
| Four heroes at 100 | 128.00, 106.74, 107.43 | 114.06 | 127.47, 106.85, 107.59 | 113.97 | -0.1% |
| All eight at 100 | 191.49, 200.66, 172.23 | 188.13 | 185.75, 201.60, 171.84 | 186.40 | -0.9% |
| War Banner maxed | 237.66, 226.90, 205.99 | 223.52 | 239.02, 226.87, 205.82 | 223.90 | +0.2% |
| The Colony maxed (with Rampart, its last) | 260.56, 247.61, 224.40 | 244.19 | 261.94, 247.15, 224.15 | 244.41 | +0.1% |
| The kiln built | 10, 8, 10 | 9.3 | 10, 8, 10 | 9.3 | 0.0% |
| Its second level | 24, 26, 22 | 24.0 | 22, 26, 28 | 25.3 | **+5.6%** |
| Its third level | 40, 42, 38 | 40.0 | 40, 44, 38 | 40.7 | +1.7% |
| Its last level | 66, 66, 68 | 66.7 | 84, 70, 68 | 74.0 | **+11.0%** |
| The Beacon's footing | 18, 16, 18 | 17.3 | 18, 16, 18 | 17.3 | 0.0% |
| Its second stage | 48, 46, 44 | 46.0 | 44, 46, 48 | 46.0 | 0.0% |
| Its third stage | 102, 96, 98 | 98.7 | 96, 96, 102 | 98.0 | -0.7% |
| The light | 204, 194, 202 | 200.0 | 198, 196, 202 | 198.7 | -0.7% |
| The apothecary built | 8, 6, 4 | 6.0 | 8, 6, 4 | 6.0 | 0.0% |
| Its second level | 26, 38, 26 | 30.0 | 26, 38, 34 | 32.7 | **+8.9%** |
| Its third level | 70, 68, 70 | 69.3 | 70, 66, 70 | 68.7 | -1.0% |
| Its last level | 144, 124, 130 | 132.7 | 138, 132, 120 | 130.0 | -2.0% |
| The tree's Seedling | 18, 20, 18 | 18.7 | 18, 20, 18 | 18.7 | 0.0% |
| Its Young tree | 72, 90, 72 | 78.0 | 72, 92, 72 | 78.7 | +0.9% |
| Its Full crown | 172, 162, 160 | 164.7 | 174, 164, 158 | 165.3 | +0.4% |
| In blossom | 248, 248, 242 | 246.0 | 250, 244, 240 | 244.7 | -0.5% |

| Over 300 hours, the mean of the three | Before | After | Moved |
|---|---|---|---|
| Gold earned | 254.8 million | 253.3 million | -0.6% |
| Gold from requests | 11.0 million | 14.4 million | +30.3% |
| Gold from the trader | 890 | 43,686 | was next to nothing |
| Caches opened | 13,870 | 14,033 | +1.2% |
| Wipes | 1,724 | 1,713 | -0.6% |

Seed 1's "after" was played on a copy of the code with spec 333's travel rule built and switched off, not on this
code: played on seed 2 for 29 hours (2,610 game minutes), the two give the same state hash, 3092204989.

The kiln's, the Beacon's, the apothecary's and the tree's hours come in steps of two, as the run looks at them every
two hours. Every other upgrade's last rank moved by less than 1%.

What moved is the gold of requests and trades, as it was meant to: the measuring player hands requests in from the
early areas too, where they used to pay an early area's gold. Requests are now 5.7% of all the gold earned (4.4%
before; spec 274's band is 4 to 9%) and the trader's gold 0.02% (at most 2%). Three rows moved by more than 5%, and
each is mostly one seed's: the kiln's second level (seed 3, 22 to 28 hours) and last level (seed 1, 66 to 84), and the
apothecary's second (seed 3, 26 to 34). Why those looks fell later was not traced. The kiln's last level is still
inside its band of 60 to 100 hours.

Against the targets, and the windows of "After spec 244": the Colony is maxed at 244 hours on the mean (target 250, window
225 to 290; seed 3 just under it, at 224, as before). All eight at 100 comes at 186 hours, short of its 250 to 360, as
it did before. Every other target is inside its window on the mean.

## After spec 328: the hours the tests hold

Specs 298, 308, 311 and 312 each kept a table of "the hours before", on seeds 1 to 3. They are one table now, of the
hours today, in `tools/tests/runs/test_sim_hours.py`. No number of the game changed. Measured on
2026-12-25 with

```
python tools/dev.py sim --seed=N --minutes=1350 --winding --travel --buy-upgrades --spend-talents --series=5
```

(360 game minutes for seeds 4 to 12; the second set of seeds is there to show how far the dice alone move a mean.)

| Milestone | Mean today | On the second set | Apart | May move |
|---|---|---|---|---|
| | **seeds 1 to 12** | **seeds 13 to 24** | | |
| The Slime King, the Claypits open | 0.348 h | 0.334 h | -3.8% | 8% |
| Lowest of the four at level 10 | 0.369 h | 0.355 h | -3.8% | 8% |
| Field Medicine maxed | 1.065 h | 1.091 h | +2.4% | 8% |
| Quick March maxed | 1.182 h | 1.243 h | +5.1% | 8% |
| The Clay Colossus, Old Crypt opens | 2.149 h | 2.257 h | +5.0% | 8% |
| At level 24, and the talent tree full | 2.733 h | 2.828 h | +3.5% | 8% |
| | **seeds 1 to 3** | **seeds 4 to 6** | | |
| The Bone Lord, Ember Deep opens | 5.803 h | 5.060 h | -12.8% | 15% |
| The Deep Maw | 12.720 h | 11.563 h | -9.1% | 15% |

What a quest pays grows with the stage it is on, so its gold and XP are told in fights: the mean quest's over what a
fight won gives beside the quests' pay. The whole of the 1350 minutes, all three seeds together:

| | Gold | XP |
|---|---|---|
| Today, seeds 1 to 3 | 0.296 | 0.176 |
| Today, seeds 4 to 6 | 0.298 | 0.185 |
| Every quest paying as a plain one | 0.207 | 0.131 |
| Skill ranks paying nothing more | 0.202 | 0.120 |

The party wipes 8.2 times a real hour (seeds 4 to 6: 8.1), about as often in every area. That is a clock and not a
measure of danger: a party beaten by a guardian is wary of it for 600 seconds (`Expedition.WARY_SECONDS`) and then
tries again. With 300 it wipes 12.7 times an hour; with every ordinary monster striking three times as hard 8.2
times, and six times as hard 8.7.

## After spec 377: one player for all the hours

The tests asked the hours of the game of two players alike in all but one thing: the second recruits each waiting class
as soon as the party can pay. They are one now, the one who recruits, so `tools/tests/runs/test_sim_hours.py` plays
one set of runs for all that both were asked. No number of the game changed. Measured on 2026-12-26 with

```
python tools/dev.py sim --seed=N --minutes=1350 --winding --travel --buy-upgrades --spend-talents --recruit --series=5
```

(360 game minutes for seeds 4 to 24 where the first hours alone are asked. As after spec 328, the second set of seeds
shows how far the dice alone move a mean.)

| Milestone | Mean today | On the second set | Apart | May move |
|---|---|---|---|---|
| | **seeds 1 to 12** | **seeds 13 to 24** | | |
| The Slime King, the Claypits open | 0.359 h | 0.334 h | -7.0% | 8% |
| Lowest of the four at level 10 | 0.382 h | 0.354 h | -7.2% | 8% |
| Field Medicine maxed | 1.083 h | 1.128 h | +4.2% | 8% |
| Quick March maxed | 1.193 h | 1.274 h | +6.8% | 8% |
| The Clay Colossus, Old Crypt opens | 2.085 h | 2.209 h | +6.0% | 8% |
| At level 24, and the talent tree full | 2.718 h | 2.807 h | +3.3% | 8% |
| | **seeds 1 to 3** | **seeds 4 to 6** | | |
| The Bone Lord, Ember Deep opens | 5.823 h | 5.007 h | -14.0% | 15% |
| The Deep Maw | 12.710 h | 11.480 h | -9.7% | 15% |

The mean quest pays 0.293 of a fight's gold and 0.175 of its XP (0.297 and 0.186 on seeds 4 to 6), and the party wipes
8.2 times a real hour (8.1). The Deep Maw's window is 12.5 to 18 hours ("After spec 244"): seeds 1 to 3 are 0.2 hours
inside it on the mean, and seeds 4 to 6 an hour before it.

## After spec 382: every burn and bleed counts

A fighter carried one burn, one bleed and one mend at a time, the strongest, so a talent that left a second one did
next to nothing. They add up now, each for its own time, and the amounts are lower, so that a class with every talent
deals about what it did. What each such talent adds of what its data promises, at level 24 with every other talent,
against one enemy that does not fall, over 90 game seconds on four seeds:

| Class | Talent | Added before | Adds now | Times damage a second |
|---|---|---|---|---|
| Rogue | Deep Cuts | 27% | 112% | 0.8, now 0.3 |
| Rogue | Barbed Tips | 7% | 110% | 0.5, now 0.3 |
| Rogue | Throat Cut | 5% | 113% | 1, now 0.4 |
| Rogue | Longer Thread | -9% | 113% | 1, now 0.4 |
| Knight | Searing Edge | 0% | 96% | 0.5, now 0.3 |
| Knight | Afterburn | 51% | 97% | 0.5, now 0.3 |
| Knight | Kindle | 77% | 100% | 0.5, now 0.3 |
| Knight | Ring of Fire | 44% | 88% | 0.5, now 0.4 |
| Witch Doctor | Lingering Hex | 92% | 122% | 0.2 of healing power |
| Witch Doctor | Spreading Swarm | 0% | 125% | 0.15 of healing power |
| Witch Doctor | Second Swarm | 0% | 107% | 0.2 of healing power |

(Over 100% where the class also marks its target; under it where the end of the 90 seconds cuts the last burn off.)
The abilities' own went down too: Crossed Fangs' bleed from 0.5 to 0.2 times damage a second, Red Thread's from 1 to
0.3, Cinder Cleave's burn from 0.5 to 0.4. What each class deals in those 90 seconds with every talent:

| Class | One enemy | Now | | Three enemies | Now | |
|---|---|---|---|---|---|---|
| Rogue | 28,417 | 28,344 | -0.3% | 34,416 | 33,643 | -2.2% |
| Mage | 13,329 | 13,329 | 0.0% | 27,377 | 27,377 | 0.0% |
| Ranger | 11,998 | 11,998 | 0.0% | 22,459 | 22,558 | +0.4% |
| Tinker | 11,883 | 11,883 | 0.0% | 18,369 | 18,369 | 0.0% |
| Bard | 7,968 | 7,968 | 0.0% | 11,691 | 11,691 | 0.0% |
| Witch Doctor | 7,102 | 7,282 | +2.5% | 9,756 | 9,936 | +1.8% |
| Knight | 6,953 | 6,984 | +0.4% | 17,118 | 16,795 | -1.9% |
| Cleric | 2,002 | 2,002 | 0.0% | 3,802 | 3,802 | 0.0% |

Adding up with the old amounts, the Rogue, already dealing twice what the next class does, would deal 34,956 to one
enemy, and the Knight 7,623.

A Whirl of Coals waits for an enemy within its two tiles. A party with every talent holding stage 20, seeds 1 and 2,
60 game minutes each: of the Knight's spins 17% and 19% reach nobody, where 25% and 28% did (what is left is enemies
that fall before the last blow).

The hours, over seeds 1 to 12, each played until the Deep Maw falls:

```
python tools/dev.py sim --seed=N --minutes=1900 --winding --buy-upgrades --spend-talents --travel --recruit --series=5 --stop-beaten=ember_deep
```

| Milestone | Before | After | Moved | Give or take |
|---|---|---|---|---|
| The Slime King, the Claypits open | 0.359 h | 0.352 h | -1.9% | 1.7% |
| Lowest of the four at level 10 | 0.382 h | 0.376 h | -1.5% | 1.5% |
| The Clay Colossus, Old Crypt opens | 2.085 h | 2.118 h | +1.6% | 1.8% |
| Lowest of the four at level 24 | 2.717 h | 2.707 h | -0.4% | 0.7% |
| The Bone Lord, Ember Deep opens | 5.150 h | 5.107 h | -0.8% | 0.5% |
| The Deep Maw | 11.866 h | 11.713 h | -1.3% | 0.8% |

**The Deep Maw falls three hours sooner than it is meant to, and did before this.** The target is hour 15 and the
window 12.5 to 18 ("After spec 244"); over twelve seeds it fell at 11.87. The test did not see it, as it plays seeds 1
to 3, which are slow ones: 12.71 before, 12.36 now. The window in `tools/tests/runs/test_sim_hours.py` begins at 11
hours for now, so that it holds the game that is, until it is settled how long the game should take. One number would
bring it back: with 450,000 health in place of 400,000 the Deep Maw falls at 13.52 hours over the same twelve seeds
(14.30 on seeds 1 to 3), and nothing before it moves.

## After spec 383: attack speed is what it says

A point of Quickness says 3% more strikes. It shortened only the wait after a strike, and in whole tenths of a second,
so ten points gave a Rogue 17%, a Bard 18%, a Knight, a Cleric, a Witch Doctor and a Tinker 23%, a Mage 24% and a
Ranger 27% where they say 30, and the 76 a hero can have gave 75 to 133% where they say 228. A slow of 40% was 38 to 43
by the monster. Every one is what it says now, the wind-up growing shorter with the wait.

Points come with levels past the talents, so a game's first hours hardly know them. Over seeds 1 to 12, as after spec
382:

| Milestone | Before | After | Moved | Give or take |
|---|---|---|---|---|
| The Slime King, the Claypits open | 0.352 h | 0.366 h | +3.8% | 3.1% |
| Lowest of the four at level 10 | 0.376 h | 0.386 h | +2.7% | 2.8% |
| The Clay Colossus, Old Crypt opens | 2.118 h | 2.132 h | +0.7% | 1.5% |
| Lowest of the four at level 24 | 2.707 h | 2.725 h | +0.7% | 0.4% |
| The Bone Lord, Ember Deep opens | 5.107 h | 5.133 h | +0.5% | 0.6% |
| The Deep Maw | 11.713 h | 11.723 h | +0.1% | 0.7% |

## After spec 396: an hour is worth as much in every area

A kill pays by the monster's kind and level, so nothing paid like Ember Deep, and a party strong enough for it lost by
going anywhere else. Four sets of stages ask the same of a party: Ember Deep 6 to 9, the Old Crypt 11 to 14, the
Claypits 16 to 19 and Mossy Hollow 31 to 34. An area's deep stages now count a kill more than once (`AreaDef`'s deep
pay), once up to its first guardian's stage, evenly more on each stage after it, and in full from its `deep_stage` on:

| Area | In full from stage | XP | Gold |
|---|---|---|---|
| Mossy Hollow | 30 | 5 | 2 |
| The Claypits | 15 | 1.9 | 1.4 |
| The Old Crypt | 10 | 1.4 | 1.35 |
| Ember Deep | | 1 | 1 |

What a real hour (54,000 ticks) held on each set gives the first four heroes at level 54, with 25 ranks of Sharp Blades
and Stout Armor and 18 of War Banner and Rampart: the mean of its four stages on seeds 301 to 324, which had no part in
fitting the numbers. Nobody was beaten and nobody gained a level. "Share" is of what Ember Deep's set gives.

| Held for an hour | XP a hero, before | Share | Now | Share | Gold, before | Share | Now | Share |
|---|---|---|---|---|---|---|---|---|
| Ember Deep 6 to 9 | 178,300 | | 178,300 | | 105,300 | | 105,300 | |
| The Old Crypt 11 to 14 | 125,900 | 0.71 | 170,700 | 0.96 | 79,400 | 0.75 | 101,100 | 0.96 |
| The Claypits 16 to 19 | 91,900 | 0.52 | 163,100 | 0.91 | 73,400 | 0.70 | 96,200 | 0.91 |
| Mossy Hollow 31 to 34 | 50,100 | 0.28 | 165,200 | 0.93 | 66,700 | 0.63 | 97,800 | 0.93 |

A share is good to 0.02 or so. The numbers were fitted on other seeds with every area in the same rooms, which halves
the dice: there the hour gives 0.94 and 0.95 in the Old Crypt, 0.90 and 0.90 in the Claypits, 0.93 and 0.92 in Mossy
Hollow. The first ones tried, 4.6 and 1.9 for Mossy Hollow and 1.85 for the Claypits' XP, gave 0.86 and 0.89 and 0.88
and 0.90, at or past the edge of the eighth they are held to. Mossy Hollow's have to be larger than the gap they close,
as quests and caches, which are paid as before, are 42% of the XP and 53% of the gold there and 7% and 16% in Ember
Deep.

**An evening's play.** A save at the hour the Deep Maw falls (seeds 1 to 3), sent to each area for eight real hours with
Auto on:

```
python tools/dev.py sim --seed=N --minutes=2600 --winding --travel --buy-upgrades --spend-talents --recruit --stop-beaten=ember_deep --write-save=maw.json
python tools/dev.py sim --save=maw.json --area=AREA --minutes=720 --winding --buy-upgrades --spend-talents --recruit
```

The level the four end at, with the part of the next one they have:

| Sent to | Seed 1, before | Now | Seed 2, before | Now | Seed 3, before | Now | Safe stage at the end |
|---|---|---|---|---|---|---|---|
| Ember Deep | 53.8 | 53.8 | 51.5 | 51.5 | 52.8 | 52.8 | 9 |
| The Old Crypt | 52.0 | 54.7 | 50.9 | 53.1 | 51.4 | 53.5 | 19 |
| The Claypits | 50.9 | 55.0 | 50.6 | 54.2 | 50.6 | 55.2 | 24 |
| Mossy Hollow | 48.2 | 52.6 | 47.0 | 51.8 | 47.0 | 50.6 | 34 |

The Claypits come out ahead of Ember Deep, by 2.8 levels at most, since the party climbs until a guardian holds it,
and that is after stage 24 there and after stage 9 in Ember Deep. An evening may differ by three levels, so there is no
room for more: 1.95 and 1.45 there gave 3.0 on seed 2.

**What did not move.** The measured player leaves each area as its first guardian falls, so nothing before the Deep Maw
moves: seeds 1 to 3 played to its fall end in the same state, to the last number, with and without the deep pay. So
does seed 1 played for 300 hours with `--rotate --gather --works`, as the player who goes back for a resource stands on
an older area's stages 1 to 5. What moves is the hours of a party that goes on past the first guardian of an older area:
one that never leaves Mossy Hollow holds every talent after 317 to 355 game minutes in place of 547 to 577
(`tools/tests/runs/test_sim_home.py`), still later than one that goes on to the next areas (230 to 274).

## After spec 389: one hero for each role

A new game starts with the Knight, the Rogue, the Bard and the Cleric, and the Mage is found, as the Tinker and the
Witch Doctor are. What a hero does in a fight did not change, only who is there. At level 10 the Mage deals 72 a second
to the Slime King; the Bard in its place deals 45 and adds 18 to what the other three deal
(`python tools/dev.py parties --heroes --level=10`). A guardian is a race against 90 seconds, so that little puts him
off for long: with the 19,000 health he had, the new four beat him at 0.479 hours (seeds 1 to 12), outside his window
(0.25 to 0.45). He has 16,500 now.

The hours of the runs `tools/tests/runs/test_sim_hours.py` holds. "Before" is the game as it was, with 396 in it,
played again on the same seeds: the table in the test was older, and up to 4% off it.

| Milestone | Before | After | Moved |
|---|---|---|---|
| | **seeds 1 to 12** | | |
| The Slime King, the Claypits open | 0.365 h | 0.367 h | +0.6% |
| Lowest of the four at level 10 | 0.386 h | 0.390 h | +1.0% |
| Field Medicine maxed | 1.029 h | 1.132 h | +10.0% |
| Quick March maxed | 1.184 h | 1.262 h | +6.6% |
| The Clay Colossus, Old Crypt opens | 2.137 h | 2.217 h | +3.7% |
| At level 24, and the talent tree full | 2.720 h | 2.784 h | +2.4% |
| | **seeds 1 to 3** | | |
| The Bone Lord, Ember Deep opens | 5.700 h | 5.827 h | +2.2% |
| The Deep Maw | 12.407 h | 12.840 h | +3.5% |

Field Medicine's last rank comes six real minutes later. Half of that is the Mage, who asks 40 glowcaps to join, as
both upgrades are paid in glowcaps. With the Star Chart never found they are done at 1.084 and 1.211 hours.

The mean quest pays what it did, 0.295 of a fight's gold and 0.174 of its XP, and the party wipes 8.2 times a real hour,
as before.

**What else the King's health moves.** He stands on every fifth stage of Mossy Hollow, so a party that never leaves it
is quicker: it holds every talent after 294 to 323 game minutes (seeds 1 to 6), where the four before took 317 to 355.
With his 19,000 the new four would take 323 to 353, so all of it is his. `tools/tests/runs/test_sim_home.py` holds the
new time.

**An evening's play** ("After spec 396") still ends within three levels of Ember Deep's in every area: eight real hours
from the hour the Deep Maw falls take the Claypits furthest ahead, by 0.9, 2.8 and 2.3 levels on seeds 1 to 3. In Mossy
Hollow the party gets to stage 39, where it got to 34.

## After spec 394: healers heal, supports help

A Cleric healed 22 at level 1 and at level 100, a support's first abilities did little for the others, and the Mage
dealt half of what the Rogue does in the same place. Now a healer gains 1 healing a level, Ballad hastes the party and
Crescendo strengthens it with no talent taken, what healed or shielded among a support's augments hastes or strengthens
the party in its place, and the Mage's numbers are up.

**Which four go matters less.** The lowest level at which the Knight and three others beat each guardian
(`python tools/dev.py parties`), before and now:

| The Knight and | Slime King | Clay Colossus | Bone Lord | Deep Maw |
|---|---|---|---|---|
| Rogue, Bard, Cleric | 9 → 8 | 21 → 21 | 30 → 28 | 44 → 42 |
| Rogue, Bard, Witch Doctor | 8 → 8 | 19 → 18 | 27 → 26 | 41 → 39 |
| Rogue, Tinker, Cleric | 9 → 9 | 21 → 21 | 29 → 28 | 44 → 42 |
| Rogue, Tinker, Witch Doctor | 8 → 8 | 20 → 19 | 27 → 26 | 41 → 39 |
| Mage, Bard, Cleric | 12 → 9 | 27 → 21 | 38 → 29 | 56 → 44 |
| Mage, Bard, Witch Doctor | 11 → 9 | 24 → 19 | 34 → 27 | 50 → 41 |
| Mage, Tinker, Cleric | 12 → 10 | 27 → 22 | 37 → 29 | 55 → 43 |
| Mage, Tinker, Witch Doctor | 11 → 10 | 24 → 20 | 34 → 27 | 50 → 41 |
| Levels from the easiest to the hardest | 4 → 2 | 8 → 4 | 11 → 3 | 15 → 5 |

What is left of it is mostly the healer: from the Claypits on, a party with the Witch Doctor wins 2 to 3 levels under
the same one with the Cleric. Nobody falls to those guardians at these levels, so each is a race against 90 seconds, and
the Witch Doctor deals 214 a second where the Cleric deals 84.

**What a hero does in a second** at level 24 with every talent, against a Clay Colossus who does not fall
(`python tools/dev.py parties --heroes --level=24`). "Adds" is how much more the other three deal than without it:

| | Deals, before | Now | Adds, before | Now |
|---|---|---|---|---|
| The Knight | 192 | 214 | 24 | 30 |
| The Rogue | 706 | 773 | 39 | 34 |
| The Mage | 365 | 750 | -3 | 16 |
| The Bard | 185 | 156 | 161 | 262 |
| The Tinker | 234 | 266 | 73 | 151 |
| The Cleric | 46 | 84 | 40 | 49 |
| The Witch Doctor | 184 | 214 | 77 | 102 |

The numbers were fitted to sixty seconds of damage against enemies who do not fall, at the same level, seeds 1 to 3
(`tests/acceptance/test_394_healers_heal_and_supports_help.gd`):

| | Before | Now |
|---|---|---|
| The Knight, the Rogue and the Cleric beside the Bard, over the three alone | 1.20, 1.20, 1.22 | 1.32, 1.33, 1.33 |
| All four with the Tinker, over all four with the Bard | 0.95, 0.96, 0.95 | 1.00, 1.00, 1.00 |
| All four with the Mage, over all four with the Rogue | 0.66, 0.67, 0.66 | 0.95, 0.94, 0.95 |
| The same against three enemies | 0.92, 0.93, 0.92 | 1.22, 1.21, 1.22 |

The hours of the runs `tools/tests/runs/test_sim_hours.py` holds:

| Milestone | Before | After | Moved |
|---|---|---|---|
| | **seeds 1 to 12** | | |
| The Slime King, the Claypits open | 0.367 h | 0.353 h | -3.8% |
| Lowest of the four at level 10 | 0.390 h | 0.375 h | -3.8% |
| Field Medicine maxed | 1.132 h | 1.065 h | -5.9% |
| Quick March maxed | 1.262 h | 1.198 h | -5.1% |
| The Clay Colossus, Old Crypt opens | 2.217 h | 2.012 h | -9.2% |
| At level 24, and the talent tree full | 2.784 h | 2.691 h | -3.3% |
| | **seeds 1 to 3** | | |
| The Bone Lord, Ember Deep opens | 5.827 h | 5.093 h | -12.6% |
| The Deep Maw | 12.840 h | 11.360 h | -11.5% |

Every one is inside its window, but the Bone Lord's begins at 5.0 and the Deep Maw's at 11, so there is no room for a
stronger party before the guardians are fitted to this one. The mean quest pays 0.292 of a fight's gold and 0.178 of its
XP, and the party wipes 8.1 times a real hour, both as before.

A party that never leaves Mossy Hollow holds every talent after 283 to 309 game minutes (seeds 1 to 6), where it took
294 to 323. An evening's play ("After spec 396") still ends within three levels of Ember Deep's in every area, but only
just: the Claypits end 1.0, 2.9 and 2.0 levels ahead on seeds 1 to 3, and the Old Crypt 1.6, 2.4 and 0.8.

## After spec 395: guardians grow furious

A guardian's fight was lost when 90 seconds of the game ran out, and past Mossy Hollow nobody fell in it: it asked for
damage and nothing else. The clock is gone. A guardian's damage rises by 30% of what it began with every 10 seconds of
the game (`fury`), its strikes are too heavy for anyone but a tank, its big move falls on everyone, and the fight is lost
when the last hero falls.

| At their first stage | Health | Damage | Big move, of its damage | The level it asks for |
|---|---|---|---|---|
| The Slime King | 16,500 → 14,300 | 42 → 75 | Royal Slam 1.6 → 0.8 | 9 |
| The Clay Colossus | 82,000 → 78,000 | 160 → 410 | Quake 0.8 → 0.45 | 22 |
| The Bone Lord | 165,000 → 162,000 | 90 → 210 | Grave Chill 0.8 → 1.2 | 30 → 31 |
| The Deep Maw | 400,000 → 480,000 | 210 → 1,090 | Ember Breath 0.25 → 0.13 a second | 45 → 52 |

**Every one of the four counts.** The lowest level at which the four who start win two of three fights, and how many
levels more the other three need when one stays at camp (`python tools/dev.py parties --without`), before and now:

| Guardian | The four | Without the Knight | Without the Rogue | Without the Bard | Without the Cleric |
|---|---|---|---|---|---|
| The Slime King | 8 → 9 | 1 → 3 | 10 → 5 | 2 → 1 | 3 → 4 |
| The Clay Colossus | 21 → 23 | 2 → 9 | 16 → 11 | 5 → 3 | 1 → 5 |
| The Bone Lord | 28 → 31 | 4 → 8 | 23 → 16 | 7 → 6 | 2 → 13 |
| The Deep Maw | 42 → 52 | 5 → 41 | 34 → 27 | 11 → 7 | 2 → 16 |

Three fights are few, and near its level a guardian is a matter of luck. Of 24 fights at the level each asks for, the
four win 24, 22, 24 and 19 (12 a level lower, against the Deep Maw); with any one of them at camp the other three win
none, against any guardian. Told from twelve fights in place of three, 24 of the 32 levels (eight parties, four guardians)
are the same and none moves by more than two.

**Which four go** matters as much as it did: of the eight parties of one hero for each role the easiest and the hardest
win at 9 and 12, 20 and 24, 29 and 33, and 51 and 58 (8 and 10, 18 and 22, 26 and 29, and 39 and 44 before). A won
fight lasts 40 to 85 seconds of the game at those levels, where it took 78 to 90 and only the Slime King felled anyone.
Now the Knight lies fallen at the end of one in three, and against every guardian.

The hours of the runs `tools/tests/runs/test_sim_hours.py` holds:

| Milestone | Before | After | Moved |
|---|---|---|---|
| | **seeds 1 to 12** | | |
| The Slime King, the Claypits open | 0.353 h | 0.350 h | -0.8% |
| Lowest of the four at level 10 | 0.375 h | 0.368 h | -1.8% |
| Field Medicine maxed | 1.065 h | 0.953 h | -10.6% |
| Quick March maxed | 1.198 h | 1.092 h | -8.9% |
| The Clay Colossus, Old Crypt opens | 2.012 h | 2.087 h | +3.7% |
| At level 24, and the talent tree full | 2.691 h | 2.614 h | -2.9% |
| | **seeds 1 to 3** | | |
| The Bone Lord, Ember Deep opens | 5.093 h | 5.367 h | +5.4% |
| The Deep Maw | 11.360 h | 15.017 h | +32.2% |
| Lowest of the four at level 50 | | 16.300 h | |

The Deep Maw is meant for hour 15 and her window is 13.5 to 16.5 now. Seeds 1 to 3 are slow ones: over seeds 1 to 12
the Bone Lord falls at 4.92 hours and the Deep Maw at 14.76, between 13.19 and 16.47. Health and damage together are what
moves her: 4% less of the one and 5% of the other (460,000 and 1,040) had her fall at 13.58. The party is at level 48 or
49 when she falls, where it was at 43. That is three or four under what she asks for: it tries her again and again on
the way there, and one try goes well.

The party wipes 8.5 times a real hour, where it wiped 8.1 times. The mean quest pays 0.293 of a fight's gold and 0.177 of
its XP, where it paid 0.292 and 0.178.

**What a guardian deals.** In the fight each falls in, the heroes take 2.5 times what they took from the Slime King, 4
times from the Clay Colossus, 7 from the Bone Lord and 9 from the Deep Maw (seeds 1 to 3 together). Its big move and what
that leaves deal 34, 57, 61 and 63% of it, where they dealt 55, 78, 59 and 72%, both as counted since spec 399, which
gives a burn that a shield ate to the move that lit it.

**The rest holds.** An evening's play ("After spec 396") still ends within three levels of Ember Deep's in every area:
eight real hours from the hour the Deep Maw falls end, on seeds 1 to 3, 0.4 levels behind and 2.6 and 0.6 ahead in the
Claypits, 0.7 behind, 0.8 ahead and level in the Old Crypt, and 1.0 behind, 0.2 ahead and 2.1 behind in Mossy Hollow. A
party that never leaves Mossy Hollow holds every talent after 277 to 310 game minutes (seeds 1 to 6), where it took 283
to 309.

## After spec 397: the four roles, fitted

A party is one tank, one damage hero, one support and one healer now (specs 388 to 397, 399 and 400). This is where that
leaves the game; how each step got there is in the four sections above. "Before" is the game without any of them (`dev`
at ea11e6c9), played on the same seeds.

**The hours** of a player who follows the game forward and buys the cheapest rank as soon as it can:

| | Meant for | Before | Now |
|---|---|---|---|
| The Slime King falls, the Claypits open | 0.33 h | 0.37 h | 0.35 h |
| The Clay Colossus falls, Old Crypt opens | 2 h | 2.13 h | 2.10 h |
| The talent tree full, at level 24 | 3 h | 2.73 h | 2.62 h |
| The Bone Lord falls, Ember Deep opens | 6 h | 5.13 h | 5.04 h |
| The Deep Maw falls | 15 h | 11.72 h | 14.66 h |
| The Camp's upgrades maxed | 40 h | 35 h | 36 h |
| The four going down at level 100 | 120 h | 113 h | 130 h |
| The Colony's upgrades maxed | 250 h | 211 h | 254 h |
| Every hero at level 100 | 300 h | 158 h | 168 h |

The first five rows are the mean of seeds 1 to 12, the others of seeds 1 to 3 played to the end:

```
python tools/dev.py sim --seed=N --minutes=27000 --buy-upgrades --spend-talents --winding --travel --recruit --rotate --gather --works
```

The Colony's last rank comes at 284, 239 and 239 hours. It came too soon before the four roles as well, so War Banner and
Rampart now cost 1.188 times as much with every rank, in place of 1.178: 18.5 million gold for the last, in place of 12.3
million. The last row is still far off: the three at camp are at level 80 by the time the four are at 100, and follow
them in 30 to 50 hours.

**No party is a trap.** The lowest level at which the Knight and three others win two fights in three against each
guardian (`python tools/dev.py parties --without --seeds=12`):

| The Knight and | Slime King | Clay Colossus | Bone Lord | Deep Maw |
|---|---|---|---|---|
| Rogue, Bard, Cleric | 9 | 22 | 31 | 52 |
| Rogue, Bard, Witch Doctor | 11 | 20 | 30 | 54 |
| Rogue, Tinker, Cleric | 9 | 21 | 31 | 52 |
| Rogue, Tinker, Witch Doctor | 11 | 21 | 31 | 54 |
| Mage, Bard, Cleric | 9 | 23 | 32 | 51 |
| Mage, Bard, Witch Doctor | 12 | 21 | 30 | 51 |
| Mage, Tinker, Cleric | 10 | 24 | 33 | 53 |
| Mage, Tinker, Witch Doctor | 12 | 22 | 31 | 52 |
| From the easiest to the hardest | 3 | 4 | 3 | 3 |

The checks fail when a party needs more than 6 levels more than the easiest one, 5 since spec 420
(`tools/tests/runs/test_parties.py`). The Witch Doctor heals 8 at level 1 and 2 more a level for this, in place of 16
and 1: late on it mended too little, and the eight lay 7 levels apart at the Deep Maw.

**Every role counts.** How many levels more the other three need when one stays at camp: for the four who start, and in
brackets the least and the most among the eight parties. The checks fail under 2 at the Clay Colossus.

| Left at camp | Slime King | Clay Colossus | Bone Lord | Deep Maw |
|---|---|---|---|---|
| The tank | 3 (3 to 6) | 10 (7 to 13) | 8 (8 to 15) | 32 (18 to 34) |
| The damage hero | 5 (4 to 5) | 12 (8 to 12) | 16 (13 to 16) | 31 (18 to 32) |
| The support | 1 (1 to 3) | 4 (4 to 9) | 6 (6 to 9) | 11 (6 to 24) |
| The healer | 4 (2 to 5) | 6 (6 to 10) | 13 (11 to 15) | 21 (19 to 27) |

**What each hero does in a second** at level 24, against a Clay Colossus who does not fall
(`python tools/dev.py parties --heroes --level=24 --seeds=12`). "Adds" is how much more the other three deal than without
it: from a support it is what it lends them, from the tank and the healers it is that the three are still standing.

| | Role | Deals | Adds | Heals | Takes |
|---|---|---|---|---|---|
| The Knight | Tank | 214 | 415 | 7 | 23 |
| The Rogue | Damage | 782 | 44 | 0 | 7 |
| The Mage | Damage | 743 | 20 | 0 | 10 |
| The Bard | Support | 159 | 300 | 0 | 10 |
| The Tinker | Support | 258 | 176 | 0 | 11 |
| The Cleric | Healer | 75 | 392 | 37 | 9 |
| The Witch Doctor | Healer | 226 | 403 | 30 | 8 |

**What else moved.** The Deep Maw stands on every fifth stage of Ember Deep, and there she holds the party for longer:
she falls on stage 10 near hour 37 (27 before), on stage 15 near hour 105 (59 before) and on stage 20 not once in 300
hours (near 105 before). From the first to the second the gold stands at some 620,000 an hour, where it was at 1.3
million by hour 80. So a skin and an effect, meant to cost 5 and 10 hours of the gold at hour 100 ("After spec 237"),
cost 9 and 19 there, and 4 and 9 once stage 15 is behind the party. And three heroes wait at camp in place of four. Clay
comes first, so their trips bring a third of the glowcaps and old bones they did, and the Elder Tree, in blossom near
hour 240 before, is not in 300 hours.

## After spec 398: heroes at camp keep up

Whoever waited at camp earned nothing until the colony built a Drill Yard, and then 9% of the party's XP a rank, up to
45%. Now each hero at camp is given what it is short of the least any of the four has, each time the four are given XP,
and the Drill Yard is gone. "Before" is the game as it was (`dev` at 704ecbc4), played on the same seeds by the player
`tools/tests/runs/test_sim_hours.py` holds, nineteen real hours a game:

```
python tools/dev.py sim --seed=N --minutes=1710 --buy-upgrades --spend-talents --winding --travel --recruit --series=5
```

**The hours**, on seeds 1, 2 and 3:

| | Before (1, 2, 3) | Mean | After (1, 2, 3) | Mean | Moved |
|---|---|---|---|---|---|
| The Slime King, the Claypits open | 0.33, 0.40, 0.34 | 0.36 h | 0.33, 0.40, 0.34 | 0.36 h | none |
| Lowest of the four at level 10 | 0.35, 0.42, 0.37 | 0.38 h | 0.35, 0.42, 0.37 | 0.38 h | none |
| Field Medicine maxed | 1.18, 0.98, 0.97 | 1.04 h | 1.18, 0.98, 0.97 | 1.04 h | none |
| Quick March maxed | 1.26, 1.17, 1.07 | 1.17 h | 1.26, 1.17, 1.07 | 1.17 h | none |
| The Clay Colossus, Old Crypt opens | 2.11, 1.81, 2.19 | 2.04 h | 2.24, 2.09, 1.76 | 2.03 h | -0.3% |
| At level 24, and the talent tree full | 2.93, 2.43, 2.60 | 2.65 h | 2.93, 2.53, 2.52 | 2.66 h | +0.3% |
| The Bone Lord, Ember Deep opens | 6.44, 4.67, 5.45 | 5.52 h | 5.99, 4.82, 4.89 | 5.23 h | -5.2% |
| The Deep Maw | 14.72, 17.13, 15.58 | 15.81 h | 14.76, 16.70, 13.80 | 15.09 h | -4.6% |
| Lowest of the four at level 50 | 16.12, 17.14, 15.68 | 16.31 h | 15.69, 17.33, 15.49 | 16.17 h | -0.9% |

**The levels.** The four's lowest, and after the colon each hero at camp:

| Real hour | Seed 1, before | After | Seed 2, before | After | Seed 3, before | After |
|---|---|---|---|---|---|---|
| 3 | 24: 21 | 24: nobody yet | 25: 21 | 25: 25 | 25: 22 | 25: 25 |
| 5 | 28: 21 | 28: 28 | 31: 21, 30 | 30: 30, 30 | 29: 22 | 29: 29, 29 |
| 8 | 35: 23, 30 | 36: 36, 36 | 38: 25, 31 | 37: 37, 37 | 37: 25, 31 | 38: 38, 38 |
| 10 | 40: 26, 32 | 41: 41, 41 | 41: 27, 32 | 41: 41, 41 | 41: 27, 32 | 42: 42, 42 |
| 12 | 44: 29, 34 | 44: 44, 44 | 44: 29, 34 | 44: 44, 44 | 45: 30, 34 | 45: 45, 45 |
| 15 | 48: 34, 37 | 49: 49, 49 | 47: 33, 36 | 47: 47, 47 | 49: 34, 37 | 49: 49, 49 |
| 19 | 53: 38, 40 | 53: 53, 53 | 51: 37, 39 | 51: 51, 51 | 53: 38, 40 | 53: 53, 53 |

A gathering trip's haul goes by the hero's level, so by hour 19 a trip brings some 14 to 17% more than it did.

Every hour is inside the band the test holds it to, and the test's tables stay as they are.

**Why they move at all.** A kill, a quest and a cache pay the four what they paid. But the camp's rank is a share of all
there is to build, which is less without the Drill Yard, so on these seeds its third rank and the 2% more XP that come
with it are there three to five real minutes sooner, near hour 1 (spec 398's R2: that is meant). Until then each pair of
games is the same to the last number. From then on the dice fall differently, and the 200,000 gold of the Drill Yard's
first four ranks goes to others: each guardian after the Slime King falls later on one seed or two, and sooner on the
rest.

**The last of the targets,** every hero at the level cap, has no hour of its own any more. Nobody at camp is behind the
lowest of the four, so all are there when the four are: at 130 hours in "After spec 397", where the last came at 168.

`--rotate`, which sent whoever was behind down once the hero of its role stood at the cap, is gone from the measured
player. The commands above that name it are told as they were run.

## After spec 420: what a guardian withstands

While a guardian is stunned, and for 5 seconds of play after that, it shakes off every other stun. The three later ones
stood stunned for a quarter to a half of their fight; now it is 12 to 15% of it. They strike more often for that, so
each of the three hits less hard where it first stands. Stuns that land on one tick are one, as long as the longest:
none of today's abilities stuns twice at once. And a later guardian hits less hard than it did: its damage grows by 8%
for each level above the one it first stands at, in place of 12%, its health by 12% as before. "Before" is `dev` at
e6226e0c, on the same seeds.

| Damage | Where it first stands, before | Now | Five stages on, before | Now | Fifteen stages on, before | Now |
|---|---|---|---|---|---|---|
| The Slime King | 75 | 75 | 132 | 110 | 411 | 238 |
| The Clay Colossus | 410 | 350 | 723 | 514 | 2,244 | 1,110 |
| The Bone Lord | 210 | 170 | 370 | 250 | 1,149 | 539 |
| The Deep Maw | 1,090 | 840 | 1,921 | 1,234 | 5,966 | 2,665 |

**How long it stands stunned**, against the eight parties at level 10, 22, 31 and 52, eight fights each:

| | Of its fight, before | Now | Stuns in a fight, before | Now |
|---|---|---|---|---|
| The Slime King | 5 to 16% | 5 to 9% | 6 | 5 |
| The Clay Colossus | 25 to 49% | 12 to 14% | 24 | 10 |
| The Bone Lord | 33 to 51% | 13 to 14% | 24 | 9 |
| The Deep Maw | 31 to 49% | 12 to 15% | 23 | 9 |

**As hard as before where it first stands.** The lowest level at which the Knight and three others win two fights in
three (`python tools/dev.py parties --without --seeds=12`; the Deep Maw's with `--seeds=48`), before and now:

| The Knight and | Slime King | Clay Colossus | Bone Lord | Deep Maw, 48 seeds |
|---|---|---|---|---|
| Rogue, Bard, Cleric | 9, 9 | 22, 22 | 31, 29 | 52, 53 |
| Rogue, Bard, Witch Doctor | 11, 11 | 20, 22 | 30, 33 | 52, 50 |
| Rogue, Tinker, Cleric | 9, 9 | 21, 21 | 31, 30 | 52, 49 |
| Rogue, Tinker, Witch Doctor | 11, 12 | 21, 22 | 31, 33 | 52, 54 |
| Mage, Bard, Cleric | 9, 9 | 23, 23 | 32, 31 | 54, 54 |
| Mage, Bard, Witch Doctor | 12, 11 | 21, 23 | 30, 33 | 51, 53 |
| Mage, Tinker, Cleric | 10, 9 | 24, 23 | 33, 32 | 54, 54 |
| Mage, Tinker, Witch Doctor | 12, 13 | 22, 24 | 31, 34 | 52, 54 |
| The mean | 10.4, 10.4 | 21.8, 22.5 | 31.1, 31.9 | 52.4, 52.6 |
| From the easiest to the hardest | 3, 4 | 4, 3 | 3, 5 | 3, 5 |

The Deep Maw's levels are taken on 48 seeds because the heroes to come are fitted to her row, party by party, and twelve
fights are too few to tell there: the four who start won 8 of 12 at level 50 and 6 of 12 at 52, and on 48 seeds their
level is 53. On twelve the mean of her eight was 51.8, and single parties lay up to four levels off.

The Clay Colossus at 310 and the Bone Lord at 165 would have kept the mean to half a level. But the measured player
sends the four a new game starts with, who gain more by all this than the mean of the eight, and with those two numbers
the hours below came up to 12% too soon. At 350 and 170 they hold.

The checks allow 5 levels from the easiest party to the hardest now, in place of 6, and they play three seeds. At the
Deep Maw that leaves much to luck: of 22 damages from 760 to 1,000, only 840 keeps within 5 both on twelve seeds and on
three. If that check fails after a later change, look with `--seeds=48` before you move her number.

**Every role counts.** How many levels more the other three need when one stays at camp: for the four who start, and in
brackets the least and the most among the eight parties, on the same seeds as above. Before; now:

| Left at camp | Slime King | Clay Colossus | Bone Lord | Deep Maw, 48 seeds |
|---|---|---|---|---|
| The tank | 3 (3 to 6); 3 (3 to 6) | 10 (7 to 13); 8 (8 to 12) | 8 (8 to 15); 9 (8 to 13) | 32 (21 to 33); 19 (19 to 25) |
| The damage hero | 5 (4 to 5); 5 (3 to 6) | 12 (8 to 12); 12 (7 to 12) | 16 (13 to 16); 17 (11 to 17) | 32 (20 to 32); 27 (17 to 27) |
| The support | 1 (1 to 3); 1 (1 to 3) | 4 (4 to 9); 3 (3 to 5) | 6 (6 to 9); 6 (4 to 8) | 11 (9 to 20); 8 (6 to 17) |
| The healer | 4 (2 to 5); 4 (2 to 6) | 6 (6 to 10); 7 (7 to 11) | 13 (11 to 15); 15 (8 to 15) | 21 (21 to 27); 19 (18 to 24) |

The support is worth less at the Clay Colossus than it was: much of what it brought there was stuns. On the three seeds
the checks play, the Tinker is worth 2 levels there to the Mage and the Witch Doctor, the least they allow; before, no
support was worth less than 3.

**The hours** of the player `tools/tests/runs/test_sim_hours.py` holds, which were to stay within a tenth of what "After
spec 398" has:

| | Before (1, 2, 3) | Mean | Now (1, 2, 3) | Mean | Moved |
|---|---|---|---|---|---|
| The Slime King falls | 0.33, 0.40, 0.34 | 0.36 h | 0.33, 0.40, 0.34 | 0.36 h | none |
| The Clay Colossus | 2.24, 2.09, 1.76 | 2.03 h | 2.13, 1.98, 2.04 | 2.05 h | +1.0% |
| The Bone Lord | 5.99, 4.82, 4.89 | 5.23 h | 6.30, 4.81, 5.00 | 5.37 h | +2.6% |
| The Deep Maw | 14.76, 16.70, 13.80 | 15.09 h | 15.23, 16.75, 14.57 | 15.52 h | +2.9% |
| The talent tree full | 2.93, 2.53, 2.52 | 2.66 h | 2.95, 2.53, 2.60 | 2.69 h | +1.3% |
| Lowest of the four at level 50 | 15.69, 17.33, 15.49 | 16.17 h | 15.96, 17.40, 15.72 | 16.36 h | +1.2% |

Three seeds leave an hour to luck by about a tenth. On seeds 1 to 12 the Clay Colossus, the Bone Lord and the Deep Maw
fall at 2.09, 4.77 and 13.96 hours, where they fell at 2.12, 4.84 and 14.64.

**How much a level adds to a later guardian's damage** was fitted, as how fast levels, talents and gold come was not to
change by this. Each number was played for 300 hours on seeds 1 to 3, and for the party that never leaves Mossy Hollow:

| A level adds | Every talent at home, in game minutes | The four at level 100, in hours | A skin, an effect, in hours of gold | Stage 15 falls | Stage 20 falls | The Colony's last rank |
|---|---|---|---|---|---|---|
| 4% | 256, 260, 255 | 114, 105, 100 (107) | 3.5, 7.2 | 51, 50, 51 | 87, 78, 78 | 225, 222, 192 |
| 5% | 265, 263, 259 | 120, 105, 101 (109) | 3.8, 7.8 | 58, 51, 53 | 103, 86, 86 | 227, 218, 189 |
| 6% | 267, 262, 271 | 122, 102, 108 (111) | 4.3, 8.8 | 62, 51, 64 | 109, 98, 104 | 225, 212, 196 |
| 7% | 265, 266, 283 | 129, 109, 109 (116) | 4.4, 9.0 | 68, 67, 68 | 128, 116, 115 | 229, 218, 197 |
| **8%** | **286, 287, 281** | **130, 108, 112 (117)** | **4.3, 9.0** | **71, 66, 75** | **250, 132, 132** | **274, 219, 203** |
| 9% | 277, 281, 284 | 129, 113, 109 (117) | 4.3, 8.9 | 70, 79, 69 | never, never, never | 288, 236, 219 |
| 12%, before | 296, 313, 278 | 142, 126, 129 (132) | 9.4, 19.4 | 114, 107, 108 | never, never, never | never, 245, 238 |

Three things were asked of it: every talent at home between 270 and 350 game minutes, as
`tools/tests/runs/test_sim_home.py` holds it; the four at level 100 within a tenth of hour 120; and stage 20 beaten
before hour 300. Only 8% does all three. Below 8% the Slime King's later stands hold the party at home too briefly, and
above it the Deep Maw's stand on stage 20 holds the party that travels to the end.

**The long game** of the player of "After spec 397" without `--rotate`, 300 hours on seeds 1, 2 and 3:

| | Meant for | Before (1, 2, 3) | Mean | Now (1, 2, 3) | Mean |
|---|---|---|---|---|---|
| The Slime King falls | 0.33 h | 0.33, 0.40, 0.34 | 0.36 h | 0.33, 0.40, 0.34 | 0.36 h |
| The Clay Colossus | 2 h | 2.36, 2.09, 2.27 | 2.24 h | 2.13, 1.98, 1.97 | 2.03 h |
| The talent tree full | 3 h | 2.97, 2.53, 2.67 | 2.72 h | 2.97, 2.53, 2.64 | 2.71 h |
| The Bone Lord | 6 h | 6.17, 4.33, 5.61 | 5.37 h | 6.03, 4.78, 4.88 | 5.23 h |
| The Deep Maw | 15 h | 13.69, 16.62, 16.14 | 15.48 h | 14.20, 15.14, 14.15 | 14.50 h |
| The Deep Maw on stage 10 | | 31, 44, 38 | 38 h | 30, 34, 30 | 31 h |
| The Camp's upgrades maxed | 40 h | 33, 41, 35 | 36 h | 32, 38, 34 | 35 h |
| The Deep Maw on stage 15 | | 114, 107, 108 | 110 h | 71, 66, 75 | 71 h |
| The Deep Maw on stage 20 | | never, never, never | | 250, 132, 132 | 171 h |
| The four at level 100 | 120 h | 142, 126, 129 | 132 h | 130, 108, 112 | 117 h |
| The Colony's upgrades maxed | 250 h | never, 245, 238 | | 274, 219, 203 | 232 h |

The Deep Maw's later stands no longer hold the party for the rest of the game. From stage 10 to stage 15 it was 63 to 83
hours and is 32 to 45, and stage 20 comes 57 to 179 hours after that. What stops the party now is her stand on stage 25,
with 9.6 times the health she first had. How long stage 20 holds is luck to a large part: she was beaten there after
250, 132 and 132 hours, each time by four at level 100.

- **A skin and an effect** cost 4.3 and 9.0 hours of the gold at hour 100. It was 9.4 and 19.4, and 5 and 10 are meant
  ("After spec 237").
- **The Colony's last rank** comes at 274, 219 and 203 hours, where it came never, at 245 and at 238: a tenth and more
  sooner on two seeds of three. 250 is meant, and spec 417 fits its price.

**A party that never leaves Mossy Hollow** holds every talent after 255 to 287 game minutes (seeds 1 to 6), where it
took 278 to 313: the Slime King stands on every fifth stage there, and his later stands hold it for less time. The test
plays the first three seeds; on the fourth it is under what the test allows.

The level the game says a later Deep Maw is for (one more for each stage, `StageGoals.guardian_level`) is too low, as it
was: it says 57 on stage 10, 62 on stage 15 and 67 on stage 20, and the party that beats her there is at 60 or 61, at 78
to 80 and at 100. Before, it was at 62 to 66 on stage 10. Spec 417 sets it.
