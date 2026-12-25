# The simulation and its content

Read this before changing `sim/` or `data/`, or naming anything new.

- **The guardians are walls** (spec 224): a young party loses to them, and a beaten party is wary,
  keeping from the guardian for ten game minutes or a level. A test whose subject is not a
  guardian's strength but needs one beaten (a run past the first guardian, a guardian's kill)
  calls `WeakGuardians.lower(gut)` (`tests/support/`), which sets the four weak until that test
  ends (a `before_all` that lowers calls `WeakGuardians.restore()` itself); a test that sends a
  beaten party back at a guardian gives a guardian order first.

- **Old ids are banned words.** The moves-over tests (129, 136 to 139) fail on a removed ability's id in
  `sim/`, `game/`, `tools/` or `data/`, comments included (most as a whole word, such as `bomb`; 139 when
  quoted or joined by an underscore), and 140 fails on the path system's names. Run
  `test --only=test_129`, `test_13` and `test_140` after naming new things. A plain new id can be one of
  them (the Colony's first upgrades were to be `war_banner` and `bulwark`, both in test_139's `OLD_IDS`):
  a spec greps its new ids against `OLD_IDS` in those tests before it is approved.

- **A new `class_name` can be an inner class's name already.** `tools/godot/run_sim.gd` keeps its
  players as inner classes (`GatherPlayer` was `Gathering` until spec 253 named a sim class so), and
  an inner class of that name hides the global one there, so the tool fails to compile and only the
  `compile` step says so. Grep `class <Name>:` across `sim/`, `game/` and `tools/` before naming a
  class; a spec that renames one lists the file in its Paths.
- **Hours away through the whole simulation cost about 50 microseconds a tick.** Eight real hours
  are 432,000 ticks: an `AwayReplay` of them is some 21 seconds of a test, and the same hours stepped
  a second time for a tick-at-a-time twin double it (spec 255's first draft of `test_r8_saved` took 42).
  Replay the hours once, through `AwayReplay` (the only way "at once" means anything), and step the
  twin by the part's own `apply(tick)`, which is the part alone and costs next to nothing.
- **A class the expedition holds that holds it back keeps it in a `WeakRef`**, as `QuestWork` and
  `BenchWork` do: otherwise `dev.py sim` ends with "N resources still in use at exit" while the
  GUT tests stay silent.
- **A new upgrade is listed in `tools/tests/godot/test_016_sim_upgrades.py`** (`UPGRADE_IDS`),
  which only the `tools` step runs: a spec that adds one names it in its Paths. A helper in
  `tests/support/` is not named like a loop variable its callers use (`row`): shadowing is an error.
- **Fit a price from the last baseline before running.** A long `sim` round is 10 to 25 minutes a
  seed; a price curve's whole ask can be weighed first against the last baseline's series (its
  `resources_gathered` and ranks every 10 hours). A Colony rank's resource price is asked of each of
  four resources, and a party in one area pays the other three through the swap: seven of its own
  for each one of the price once the Trade Post is built. Spec 244 fitted War Banner's and Rampart's
  curve this way and its first full round landed inside every window. An exponential price spends
  almost all of its total in its last few ranks, so a step of 0.001 in a growth near 1.24 moves the
  Colony maxed by 5 to 10 hours.
- **A find common enough to happen in a test's run moves its recorded hash.** Pets are found too
  rarely to meet the recorded-hash tests, but a drop at one kill in 500 is found in the first
  12,000 ticks of some of their seeds, and a hash part of its own moves `test_016`, `093`, `100`,
  `101` and `239`. Run every test that records a hash
  (`grep -rlE "HASHES|hash it had|hashes as" tests`) as soon as the find is in. Where the find
  changes no fight, add its part to the hash only once something is found and compare through a
  helper in `tests/support/` that sets that part aside, which shows the hash moved only for the
  find, rather than re-recording the numbers.
- **A quest has a size.** One in seven is fine or grand (`Chambers.quest_size`) and
  pays 3 or 10 times as much, so a test that finds a quest by its seed and asserts its pay or its ticks
  asks for the size too (`QuestDef.Size.PLAIN`), or multiplies by the tables on `QuestDef`. A rule that tells
  of a quest puts its size on the event's `grade` (`QuestWork.tell`). To fit what quests pay, read the
  summary's `quests` (done, missed, gold, xp) on seeds 1 to 3 together: a handful of grand ones moves a
  seed's XP by 10% either way.
- **A change to what a monster is moves every recorded hash that meets it, and more.** Champions
  (spec 248, one ordinary monster in 40 from stage 2) are met within the first 12,000 ticks of most
  recorded seeds, and nothing can be set aside: a champion changes the fight.
  Show first that the old numbers hold with the change out of reach (`Champions.ONE_IN` set huge),
  then re-record. GUT's failure message cuts arrays short, so put a temporary
  `print("REC|<test>|%d|%s" % [seed_value, JSON.stringify(hashes)])` beside each recorded assert,
  run the tests one at a time (`test --only=test_016 --jobs=1`; the print shows in the output of a
  failing script), write the numbers back with a small script, and `git checkout` the prints away.
  Quicker for many at once (spec 312): in a copy of the tree under `.shots/`, have GUT's own `assert_eq`
  (`addons/gut/test.gd`) print `[got, expected]` as JSON when they differ, run the scripts, and map each old
  number to its new one across `tests/`.
  Such a change also moves asserts that pin what a played stretch gives, not only its hash: a drop
  "as much as its size and stage give" (`test_052_resources`) and the ranks a run reaches in 30
  minutes (`test_052_resources_kept` R10). Grep the tests for the numbers you multiply.
- **A change to where the party walks breaks what assumed the old walk.** Such code is often in a file
  far from yours, so run the scripts that cut or place a party (`test_092`, `103`, `314`, `321`) before you
  re-record a hash. `Expedition.x` and `PartyPlaces.course(run)` are the side path's own while the party is on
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
- **A guardian's fight is a race, not a brawl.** With the parties the game sends, nobody falls to a guardian;
  a loss is the 90-second limit. So making its blows a quarter lighter (measured) moves no milestone, while
  anything that costs the party its own (a slow, a stun, a weaken) does, and by jumps: a party that just
  misses comes back ten game minutes or a level later, so 2% less damage dealt moved the Bone Lord by 10% of
  its hour on one seed and 0% on another. Read a change on the mean of seeds 1 to 3, end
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
- **The hours of the game are one table, in the tool test `test_328_the_game_by_the_hour.py`.** A spec that
  moves a milestone on purpose records its row again there; it does not add a table, a band or a run of its own. A
  new question about that player (`--winding --travel --buy-upgrades --spend-talents`) reads the runs that module
  has: the row of its hour (`at`), on seeds 1 to 3 for 1350 game minutes. No two tool tests play one seed with one
  set of flags: a short run of a new test takes a seed no other test plays with its flags.
- **A band is tried on a second set of seeds and on a broken game before it is trusted** (spec 328). Copy the tree
  into `.shots/`, take the guarded rule out there and run the module: a band that still passes guards nothing.
  Three seeds' dice alone move a mean by up to 13%, twelve seeds' by 5%. A number that grows with the stage
  (what a quest pays) moves with how deep the dice took the party: the pay of a quest differed by 16% between
  two sets of seeds, the same pay told in fights won by 1%.
- **Wipes an hour are the guardian's clock, not danger.** Every ordinary monster striking three times as hard left
  them where they were; a party wary for half as long after a loss wiped 54% oftener. To see that ordinary
  fights got harder, read the early milestones.
- **The kiln's hour comes in steps of two**, as the works player looks every two hours: a purse some hundreds of
  gold short at one look builds it at the next. Its band (7 to 12 hours on the mean) needs a run with
  `--recruit --rotate --gather --works` of 1,085 minutes on each seed. Change an area's monsters from the last
  area back: a Fire imp's numbers move the kiln and none of the guardians before Ember Deep.
- **A quest begins well after its room is entered** (spec 309): `QUEST_FOUND` comes at the door, the start or
  the miss when the party stands at the quest's place with everyone in, up to some 50 ticks later. A test that
  puts the party a step outside a quest's room steps until `QUEST_STARTED` or `QUEST_MISSED`, not once, or asks
  `QuestBrink.stand` (`tests/support/`), which leaves one step to go; one
  that moves the party by hand on the way (`x`, `depth`) ends the walk, and the quest is found anew.
- **How a fight was lost is on `PARTY_WIPED`** (`flag`: the time limit; `amount`: the monsters' health left, in
  thousandths), and `Expedition.last_wipe` keeps it for a view that did not hear it; never worked out by a view: by then the survivors are healed and the battle is gone. A
  level-1 to 8 party mostly loses to a guardian on time, so a test of a lost guardian fight that wants the
  heroes fallen puts them at 0 health itself (`HudFixture._lose_next_fight`).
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
  moves every recorded hash that meets one.
- **A change to what a journey or an area does is measured over 300 hours**, with `--gather --works`: after hour 160
  that run changes area many times an hour to gather for the last Colony ranks, and the tool tests all stop at 27
  hours, before it begins. To learn which of two rules moved a milestone, copy the tree into `.shots/`, take one rule
  out there and play the same seed; a staged scene can show the opposite of the real run.
- **Do not let an action that lands on nobody keep its cooldown** (spec 348 built it and took it out). A Whirl of
  Coals lost because its enemy stands past its two tiles looks like a cooldown wasted, but `BattleAbilities.choose`
  takes the action ready the longest, so one that is not spent is chosen again first: with an enemy 2 to 3.3 tiles
  off the Knight alternates a lost Whirl and a plain strike and uses nothing else. Over 400 game minutes that rule
  alone took the Whirls lost from 39 to 75 on seed 1 (the most in a row from 3 to 8) and from 18 to 24 on seed 2,
  for 3 more landed on each. The cure is where an action is begun from. Count what is wound up against what lands
  (`pending_action` on its `strike_tick`, then `Combatant.uses`) with and without the rule, all else the same.
- **An ability's effects land in the data's order, but a push after every other** due on the same tick
  (`BattleAbilities.use`): thrown first, everyone is out of the others' reach. An augment that adds a push can
  stand anywhere in the tree. An effect that can do nothing (a widening with no radius, a burn under a second,
  healing power on a class with none) is refused by the class's `validate()` (`DefChecks.idle_problems`), not the
  ability's, as only the class knows its healing power.
