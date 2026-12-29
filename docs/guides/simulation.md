# The simulation and its content

Read this before changing `sim/` or `data/`, or naming anything new.

- **The guardians are walls** (spec 224): a young party loses to them, and a beaten party is wary,
  keeping from the guardian for ten game minutes or a level. A test whose subject is not a
  guardian's strength but needs one beaten (a run past the first guardian, a guardian's kill)
  calls `WeakGuardians.lower(gut)` (`tests/support/`), which sets the four weak and calm until that
  test ends (a `before_all` that lowers calls `WeakGuardians.restore()` itself); a test that sends a
  beaten party back at a guardian gives a guardian order first.
- **A test that only plays on near a guardian hangs on who wins**, and breaks as a guardian's numbers move
  though it never names one: a chamber seen to refill, a nap after which a portrait is read (a hero who is
  down shows a skull), where the sprites stand in its fight. Give the party the `HOLD` order
  (`sim.set_guardian_order`), or keep the heroes whole on every step of a fight that is only watched.

- **A new `class_name` can be an inner class's name already**, which hides the global one in its
  file: the file fails to compile and only the `compile` step says so. Grep `class <Name>:` across
  `sim/`, `game/` and `tools/` before naming a class; a spec that renames one lists the file in its
  Paths.
- **Hours away through the whole simulation cost about 50 microseconds a tick.** Eight real hours
  are 432,000 ticks: an `AwayReplay` of them is some 21 seconds of a test, and the same hours stepped
  a second time for a tick-at-a-time twin double it (spec 255's first draft of `test_r8_saved` took 42).
  Replay the hours once, through `AwayReplay` (the only way "at once" means anything), and step the
  twin by the part's own `apply(tick)`, which is the part alone and costs next to nothing.
- **A class the expedition holds that holds it back keeps it in a `WeakRef`**, as `QuestWork` and
  `BenchWork` do: otherwise `dev.py sim` ends with "N resources still in use at exit" while the
  GUT tests stay silent.
- A helper in `tests/support/` is not named like a loop variable its callers use (`row`): shadowing is an
  error.
- **Fit a price from the last baseline before running.** A long `sim` round is 10 to 25 minutes a
  seed; a price curve's whole ask can be weighed first against the last baseline's series (its
  `resources_gathered` and ranks every 10 hours). A Colony rank's resource price is asked of each of
  four resources, and a party in one area pays the other three through the swap: seven of its own
  for each one of the price once the Trade Post is built. Spec 244 fitted War Banner's and Rampart's
  curve this way and its first full round landed inside every window. An exponential price spends
  almost all of its total in its last few ranks, so a step of 0.001 in a growth near 1.24 moves the
  Colony maxed by 5 to 10 hours.
- **An hour on three seeds is luck to a tenth.** With and without `--gather --works` the same game had the Clay Colossus
  fall at 2.24 and 2.03 hours on seeds 1 to 3, and at 2.13 both ways on seeds 1 to 12. `--stop-beaten=<area>` ends a run
  as that area's guardian falls, so with five processes twelve seeds take a minute to the second one and four to the
  last. Fit on twelve, then look at the three a spec or a test names.
- **"Before" and "after" differ by your change alone.** Three games of 300 hours take half an hour: rebase first, then
  play both. The hours of a tree that lacks a spec `dev` already has can be compared with nothing.
- **A long run that you stop plays on.** On Windows, stopping `dev.py sim` from outside ends the Python and leaves the
  Godot it started, which holds a thread until its hours are played. Find it by the `--path` and the options in its
  command line and stop it by its process id, never by name.
- **How the game plays is on record.** `RecordedGames` (`tests/support/recorded_games.gd`) plays thirteen
  games: flat and winding stages, every class, each guardian, an old save, and a busy colony whose player
  uses everything there is. `tests/recorded/test_380_recorded_games.json` holds the state hash of each every
  1,500 ticks and a digest of what was told, so the first hash that differs says when a game began to play
  otherwise. A change that alters nothing leaves
  the file as it is, which is how a refactor is shown to be one. A change that means to alter the game runs
  `python tools/dev.py record` once its numbers are settled, reads which games moved (a game that
  should not have is a mistake found), and commits the file with the change. After a merge that conflicts
  there, take either side and run it again.
  A new system belongs in the busy colony's player, and a new kind of event must be met by some game, or
  `test_r4_between_them_they_meet_everything` says so. A kind that nothing in `data/` can cause goes in that
  test's `NOT_MET` with the test that plays it, so a spec that adds one lists the file in its Paths; the first
  hero or monster that causes it takes the row out. No test keeps a hash of its own (`harness`).
- **A quest has a size.** One in seven is fine or grand (`Chambers.quest_size`) and
  pays 3 or 10 times as much, so a test that finds a quest by its seed and asserts its pay or its ticks
  asks for the size too (`QuestDef.Size.PLAIN`), or multiplies by the tables on `QuestDef`. A rule that tells
  of a quest puts its size on the event's `grade` (`QuestWork.tell`). To fit what quests pay, read the
  summary's `quests` (done, missed, gold, xp) on seeds 1 to 3 together: a handful of grand ones moves a
  seed's XP by 10% either way.
- **A change to what a monster is moves every recorded game that meets it, and more.** Champions
  (spec 248, one ordinary monster in 40 from stage 2) are met by most of them.
  Show first that the games play as recorded with the change out of reach (`Champions.ONE_IN` set huge),
  then record them again. Such a change also moves asserts that pin what a played stretch gives: a drop
  "as much as its size and stage give" (`test_052_resources`) and the ranks a run reaches in 30
  minutes (`test_052_resources_kept` R10). Grep the tests for the numbers you multiply.
- **A change to where the party walks breaks what assumed the old walk.** Such code is often in a file
  far from yours, so run the scripts that cut or place a party (`test_092`, `103`, `314`, `321`) before you
  record the games again. `Expedition.x` and `PartyPlaces.course(run)` are the side path's own while the party is on
  one, so a cut "near the exit" must ask `side_path < 0` too. A test that places the party first plays on
  until no fight is in hand. A recorded stretch that asserts a quest was done may end just short of it.
- **An event names content by its place in the sorted ids** (`source_id` of `WORKSHOP_BUILT`,
  `BATCH_FIRED`, `GREAT_WORK_RAISED`: `Content.workshop_ids().find(id)`). A new def whose id sorts
  first (the apothecary before the kiln) moves every other one's place: a test that wrote the place
  as a number (`[BATCH_QUEUED, tick, 0, ...]`) fails. Write it as `Content.…_ids().find(id)`, and
  a test that counts a folder's defs as "has", not "equals".
- **A reward under a factor is checked where rounding cannot hide it.** A first kill in Mossy
  Hollow pays 3 gold and 3 XP, and 1.15 times 3 rounds to 3; a first hit can be 1. A test that
  shows a multiplier against a twin (spec 268's draughts) raises the party and journeys it to Ember
  Deep first (kills of 13 to 50 gold), and reads a blow as the fighter's `damage` at the first
  fight rather than a `HIT`'s amount.
- **A new piece of content is counted by tests that never name it.** The Elder Tree broke four scripts that
  list every great work, every button of the Works tab, everything that waits at camp or every listener in
  order (`test_198`'s `ORDER`), and cost two rounds of CI. Before pushing a new `.tres`, run each script that
  names a sibling of it or what it is paid in (`grep -rliE "great_work|tonic|beacon" tests`), not only the
  spec's own. In a failed CI job read the whole "Run Summary": it lists every failure, one script after another.
- **An upgrade, a recruit or a pet more or less moves the four's XP,** with no rule of XP touched. The camp's rank
  (`CampRank`) asks a share of all there is to build, and each rank gives every hero 2% more. Without the Drill Yard (68
  things to 65) the third rank came three to five real minutes sooner, and seeds 1 to 3 played on differently from hour
  1. To know why two measured games part, find the first row of `--series` that differs and what differs in it.
- **A guardian's fight is a race against its fury** (`Combatant.enrage`): its blows grow until the heroes fall, so
  both what the party deals and what the guardian deals move a milestone. They move it by jumps: a party that
  just misses comes back ten game minutes or a level later, so 2% less damage dealt moved the Bone Lord by 10%
  of its hour on one seed and 0% on another. Read a change on the mean of seeds 1 to 3, end
  the run with `--stop-beaten=ember_deep`, and leave the summary's `guardians` to say how much of what the
  heroes took was the signature's.
- **A signature's `reach` is a plain strike's (1.5), not `anywhere`.** Its effects reach the whole room either
  way. In 60 staged fights of a level-29 party, Grave Chill with `anywhere` cost the party 1% more of its damage
  than the same move with a reach; why was not found, so measure before setting it.
- **An ordinary monster's trick has two or three seconds to happen in** (spec 308). An ordinary fight lasts 3
  to 5 seconds and a Spider, a Wraith or a Fire imp stands in it for about 2, so a trick with a cooldown of 2.5
  seconds is hardly seen (Web was on a hero 4% of the time) and one of 1 to 1.5 is there 15%. Lengthening the
  status does little: the fight is over first. A shorter wind-up does more: more of them land before the
  monster falls.
- **A melee sweep's radius is wider than the strike's reach.** A second Ogre stands behind the first and strikes
  over its shoulder: with the strike's 1.5 tiles half its sweeps landed on nobody, which tells a wind-up and
  then no event at all. At 2.5 tiles nine in ten land, most on two heroes.
- **A small change to an area's monsters moves the guardian after it by up to 12% on a seed, both ways**, by the
  same jumps as above: two points of an Ogre's damage moved seed 1's Clay Colossus from 2.40 to 2.54 hours. Try
  numbers on short runs before a long one, against `test_036` and `test_020` (Mossy Hollow's monsters) and the
  table of hours below (230 game minutes for the Claypits, on seeds 1 to 12).
- **The hours of the game are one table, in `tools/tests/runs/test_sim_hours.py`.** A spec that moves a milestone
  on purpose records its row again there (`python -m tests.runs.test_sim_hours`, from `tools/`, prints the tables);
  it does not add a table, a band or a run of its own. A new question about that player (`--winding --travel
  --buy-upgrades --spend-talents --recruit`) reads the runs that module has: the row of its hour (`at`), on seeds 1
  to 3 for 1710 game minutes. The modules beside it each play a player of their own once (at home, working the camp,
  from a save): a new question goes to the one that plays it.
- **A band is tried on a second set of seeds and on a broken game before it is trusted** (spec 328). Copy the tree
  into `.shots/`, take the guarded rule out there and run the module: a band that still passes guards nothing.
  Three seeds' dice alone move a mean by up to 13%, twelve seeds' by 5%. A number that grows with the stage
  (what a quest pays) moves with how deep the dice took the party: the pay of a quest differed by 16% between
  two sets of seeds, the same pay told in fights won by 1%.
- **Two areas' pay is compared in the same rooms.** A seed's rooms (how many, their quests and caches, who waits
  in them) move what one held stage pays by some 20%, over three minutes or a whole hour alike, so more seeds steady
  a measure and more ticks do not. `SharedRooms` in `test_396_equal_pay.gd` gives every area one seed's rooms, and
  one area's share of another's pay then strays half as far. Count kills apart from the rest and one set of runs on
  the unchanged game fits any factor on a kill. A short hold flatters an area that lives on quests and caches, all
  of them fresh: Mossy Hollow's gold was 1.01 of Ember Deep's over three minutes and 0.92 over the hour. A test
  keeps a few seeds that stand near the mean of many: a change to the fights moves what they say by some thousandths
  (spec 392 did), where three seeds taken blind stray by 0.02 to 0.05.
- **A played run is asked only for what it has with hours to spare.** A change to the fights moves the hour of
  everything gold buys. The first draught of a `--works` colony comes at hour 14 on one seed and past 36 on another,
  so "by hour 20, on some of three seeds" is false for a third of all picks of three seeds, and it failed a change that
  broke nothing. Read the hour on some fifteen seeds before a test asks for it. What comes late is asked of a colony
  that starts with what it waits for: a new game's save, its gold, resources and areas changed (`rich_colony` in
  `test_sim_works.py`, the starts of `test_sim_saves.py`).
- **Wipes an hour say how soon a beaten party tries its guardian again, not danger.** Every ordinary monster
  striking three times as hard left them where they were; a party wary for half as long after a loss wiped 54%
  oftener. To see that ordinary fights got harder, read the early milestones.
- **The kiln's hour comes in steps of two**, as the works player looks every two hours: a purse some hundreds of
  gold short at one look builds it at the next. Its band (7 to 12 hours on the mean) needs a run with
  `--recruit --gather --works` of 1,085 minutes on each seed. Change an area's monsters from the last
  area back: a Fire imp's numbers move the kiln and none of the guardians before Ember Deep.
- **A quest begins well after its room is entered** (spec 309): `QUEST_FOUND` comes at the door, the start or
  the miss when the party stands at the quest's place with everyone in, up to some 50 ticks later. A test that
  puts the party a step outside a quest's room steps until `QUEST_STARTED` or `QUEST_MISSED`, not once, or asks
  `QuestBrink.stand` (`tests/support/`), which leaves one step to go; one
  that moves the party by hand on the way (`x`, `depth`) ends the walk, and the quest is found anew.
- **How close a lost fight was is on `PARTY_WIPED`** (`amount`: the monsters' health left, in thousandths), and
  `Expedition.last_wipe` keeps it; a view never works it out: by then the survivors are healed and the battle is
  gone. A test of a lost fight puts the heroes at 0 health itself (`HudFixture._lose_next_fight`), and one of a
  fight nobody can win puts `battle.tick` just short of `Battle.MAX_TICKS`: the fury a guardian has by then comes
  from the tick, so `rises` is right after such a jump.
- **`Chambers.monsters_in` answers nothing for the chamber being fought in**, `ENCOUNTER_STARTED` included: who
  is in the fight is `Expedition.battle.monsters`, the dead among them.
- **A hero holds one microskill, and it need not be its class's** (spec 310). Ask `hero.has_microskill(id)` for what
  it can do now, `hero.skill` and `def().skill_level()` for what it will learn; `HeroClassDef.microskills` is only
  what a new hero of the class holds. Nobody in the default four has Trapspotter: a test or a showcase moment that
  wants a Tripwire disarmed or a Hidden Crack opened gives it to one first
  (`sim.set_skill(id, &"trapspotter")`). How fast a job goes is `QuestWork.pace`, and a test asks
  it for the ticks: a class in its natural skill does not take the job's own `work_seconds`.
- **A quest's ticks and pay grow with its skill's rank** (spec 312), which grows with use, so a test that has a
  party do many quests in one simulation meets rank 2 at the tenth. Pass `sim.party.skills.pace(skill)` to
  `QuestWork.pace` as its third argument, multiply the pay by `sim.party.skills.pay(skill)`, and set a rank with
  `sim.party.skills.train(skill, SkillRanks.RANK_AT[rank - 2])`. A gate multiplies its opener's pace by
  `1 + pace(skill)` instead. Every quest done is in the state hash as practice, so any change to who does which quest
  moves every recorded game that meets one.
- **A change to what a journey or an area does is measured over 300 hours**, with `--gather --works`: after hour 160
  that run changes area many times an hour to gather for the last Colony ranks, and the tools' tests all stop within
  24 hours, before it begins. To learn which of two rules moved a milestone, copy the tree into `.shots/`, take one rule
  out there and play the same seed; a staged scene can show the opposite of the real run.
- **Do not let an action that lands on nobody keep its cooldown** (spec 348 built it and took it out). A Whirl of
  Coals lost because its enemy stands past its two tiles looks like a cooldown wasted, but `BattleAbilities.choose`
  takes the action ready the longest, so one that is not spent is chosen again first: with an enemy 2 to 3.3 tiles
  off the Knight alternates a lost Whirl and a plain strike and uses nothing else. Over 400 game minutes that rule
  alone took the Whirls lost from 39 to 75 on seed 1 (the most in a row from 3 to 8) and from 18 to 24 on seed 2,
  for 3 more landed on each. The cure is where an action is begun from: a Whirl waits for an enemy within its two
  tiles (`condition` `ENEMY_WITHIN`), and is not chosen before. Count what is wound up against what lands
  (`pending_action` on its `strike_tick`, then `Combatant.uses`) with and without the rule, all else the same.
- **An ability that reaches anywhere and is ready at the start opens every fight, on tick 1**, when nobody has met
  anybody: whatever of it lands near its hero finds no one, and what is measured by the damage kept gives nothing.
  Unlike a Whirl it still counts as used. Watch whom each effect finds as it is due (`BattleAbilities._receivers`
  before the tick) over some hundred real fights: a move that lands around its hero waits for an enemy within its
  smallest reach, one that gives back what it kept for a share of its health (`KEPT_AT_LEAST`). Take the smallest share
  at which the weakest tenth of its uses is still as hard as the hero's other moves.
- **An ability's effects land in the data's order, but a push after every other** due on the same tick
  (`BattleAbilities.use`): thrown first, everyone is out of the others' reach. An augment that adds a push can
  stand anywhere in the tree. Of several pushed the farthest goes first, and at a wall each takes the first free place
  from it (`Battle.push`): put them all on the wall itself and five look like one, for as long as a stun holds them. An effect that can do nothing (a widening with no radius, a burn under a second,
  healing power on a class with none) is refused by the class's `validate()` (`DefChecks.idle_problems`), not the
  ability's, as only the class knows its healing power.
- **A `.tres` names an enum's value by its number** (`status = 7`, `role = 1`), and so does an event
  (`SimEvent.status`). Taking a value out of `AbilityEffect.Status`, or putting one in anywhere but last, gives every
  later one another meaning in each file that names it, and the files still load. Renumber the data in the same
  commit. The class tables (`tests/support/classes/`) hold the heroes' by name and `test_392` everyone's, monsters'
  and pets' too. Every recorded game's `told` moves with the numbers though no fight did: `states` says which games
  play otherwise.
- **A blow may come later than it was dealt.** On a stopped fighter `Battle.land_blow` keeps it and gives back 0,
  as it does on the untouchable, and it lands from the same `Blow` when the status ends. What is done with a blow
  is done where it lands (`land_blow`, `BattleAbilities.after_damage`), not after the call that dealt it. A view
  that reads a `HIT` by what is around it (the statuses on now, a landing just told, a shot falling due) has to
  leave out those that waited (`SimEvent.has_waited`), and settle whose they are as they come (`BLOW_WAITS`).
- **Monsters go for the party's tank**, so a test in which a monster has to strike somebody else puts no
  `Role.TANK` in the party, or one that has fallen. A hero made to stand by and be healed or shielded is no tank.

## Measuring the parties

`python tools/dev.py parties` fights every party of one hero for each role against each area's guardian. Run it before
and after a change to what a class, an ability, a guardian or the Camp's damage and health do, and for a new class, which
needs no change to the tool. With four processes, four parties against every guardian take 20 seconds, 40 with
`--without`, and `--heroes` takes 10; twice the parties take twice as long. While you fit a number,
`--guardian=claypits` is enough.

**`--pairs`** plays a few of those parties that stand for all, as `tools/tests/runs/test_parties.py` does. What goes wrong
between heroes mostly goes wrong between two of them, so in the few every two heroes of different roles meet at least once
(`PartyStand.few_for_all`). They follow from the classes in play, the four a new game starts with are among them, and the
tables say how many of how many they are: 5 of 8 with seven heroes, 12 of 108 with thirteen. Use it while you fit a
number. **Ask for all, without it, before a hero comes into play and after the last number of a fit**: what three heroes
do only together shows nowhere else, and neither the easiest party of all nor the hardest need be among the few.

It takes the classes in play. **`--hero=<id>`** measures one hero alone, in play or not: two parties, the four a new game
starts with and the same four with this hero in its role's place (for a starter, only the four), or with `--heroes` it
and the starter of its role. So a hero is fitted before a cache may hold it, against the one it is weighed by.

- **`level`** is the lowest at which the party wins two of three fights, all four at that level, their points spent,
  under the Camp the measured player has when that guardian first falls. The level under it was fought too, and lost.
  `won` is how many of the fights at `level` it won, and of those `fight` is the mean length, `left` the share of
  its health the party had left and `fallen` who lay fallen, and in how many.
- **A level is good to one, now and then to two.** The three fights are in three rooms on three sets of dice, the same
  for every party. On twelve seeds two parties in three kept their level, and two in 32 moved by two. The fury makes a
  close fight go either way: past Mossy Hollow a party wins up to seven of twelve at the level under its own. Before you
  act on a single level: `--seeds=12`, and a test that asks who wins at one plays twelve fights too.
- **At the Deep Maw take 48 seeds** (`--guardian=ember_deep --seeds=48`), for her row in `docs/balance.md` and for
  whatever you hold against it. Twelve are luck there: the four who start win 8 of 12 at level 50 and 6 of 12 at 52, and
  on 48 seeds their level is 53. The mean of the eight parties came out within a level both ways, but two of the eight
  three and four levels too low, and a new hero is fitted to single rows of it. `test_229` plays 48 as well.
- **Three seeds say little of how far the parties lie apart.** Of eight levels, each good to one or two, the distance
  is from the luckiest to the unluckiest: at 22 damages of the Deep Maw from 760 to 1,000 it was 4 to 7 on twelve seeds
  and 5 to 9 on three, and one alone kept to 5 on both. `tools/tests/runs/test_parties.py` plays three, so it can fail
  on a change that is right: look with `--seeds=12` before you move a number for it.
- **What holds a guardian's numbers** is in many places. Run them all before you open the pull request: the whole
  `runs` step (`test_parties`; `test_sim_hours`, when each first falls; `test_sim_home`, how long a whole tree takes in
  Mossy Hollow, where the Slime King stands on every fifth stage), and the GUT scripts `test_020`, `test_024`,
  `test_049`, `test_229` (who wins at the level an area asks for), `test_298`, `test_380_recorded_games`, `test_395` and
  `test_weak_guardians`. No test sees the wiki's clips of its blows, which show the numbers: retake `monster_<id>` and
  `move_<its move>` (`docs/guides/looking.md`).
- **When one of the runs turns red, your number is wrong and not its limit.** How fast talents, levels and gold come is
  Zak's to change. With a later guardian's damage growing by 4% a level the party at home held every talent 10 to 15
  game minutes before `test_sim_home` allows it, and the four were at level 100 at hour 107 in place of 120: the fit was
  8%.
- **Try a guardian's numbers in a script**, not in its file: one in `.shots/` that sets `Content.monster(id).damage` and
  asks a `GuardianFights` who wins tries a dozen values in one run. One that extends `tools/godot/run_sim.gd` and sets
  it in `_start` plays the hours with it.
- **A number that is a `const` is tried in a copy of the tree** under `.shots/`, where it is a `static var` that reads
  an environment variable: any number of games then play side by side, each with its own, while you go on in the tree.
  Play the cheapest test first: the party that stays home is done in half a minute, and it ruled out three growths of
  four before a game of 300 hours was over.
- **Fit a hero by sets of numbers, not one by one.** In 110 random sets of the Clockmaker's at the Deep Maw no number
  alone was worth more than 0.7 of a level (its health a level, from 8 to 6; a cooldown a quarter longer, 0.1 to 0.4),
  and a level there is some 2% more damage and health: the dice hide that. Change the data as a script in a copy of
  the tree starts, many numbers at once, and play those you like on 144 seeds beside the 48 of the row. Cooldowns
  first, then health: they leave every card as it reads, and an ordinary fight, over in 3 to 4 seconds, does not
  notice.
- **A wait shorter than one round of its four changes nothing.** A hero strikes between two abilities, so with all
  four ready it uses one every 1.5 (Rogue), 2.4 (Bard), 3.2 (Knight) or 4 seconds (Mage), and each comes round after
  four times that. The Lamplighter's first waits, 10 to 12 seconds, lay under its 13: it never waited for one.
- **`no <role>`** (`--without`) is how many more levels the other three need with that hero left out: what the role is
  worth. `never`, here or under `level`: the cap is not enough.
- **`--heroes --level=N`** puts each class among the first heroes of the other roles, for 60 seconds against foes who
  do not fall, and prints a second of it: what it `deals`, `heals` and `takes`, what the `shields` it made absorbed
  (whoever wore them), and what it `adds`: how much more the other three deal than they do without it. A guardian's
  fury rises in that minute as in any fight, so at the level it asks for the party falls before the minute is over:
  read it some levels higher, where nobody falls.
- **Read what a buff is worth against the guardian.** Against three monsters a fourth body alone moves `adds`, by how
  far apart the monsters come to stand and so how many an area skill lands on. In the Ember Deep at level 45 a hero who
  does nothing takes 460 a second from the others in the Cleric's place and gives them 540 in the Knight's; against the
  guardian it is 50 at most, in every place and area. Compare heroes of one role in that table, and no more.
- **`adds` is a difference of two fights, so it is the least steady number.** At level 45, where a party deals some
  4,500 a second, three seeds put it some 30 at most from what forty say against the guardian, and 160 against the
  monsters.
- **Read `fallen without it` before `adds`.** The fallen deal nothing, so a healer who keeps the tank standing is given
  all that the tank goes on to deal.
- **A foe who does not fall is never low on health**: the Rogue's Shadowstep has no bonus in those tables.
- **The Camp's ranks are a table**, `PartyStand.CAMP` (`tools/godot/party_stand.gd`), whose comment says how to take them
  again. Do so when a spec moves what that player buys by a guardian; a new area needs a row.
