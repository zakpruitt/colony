# The Deepglow round: where it stands

Written 2026-12-02, when work paused; brought up to date 2026-12-16. The goal Zak set: the whole game in the Deepglow art style
(black figures, one colour a class, very dark caves lit in each area's colour, bright thin effects),
with the new ability system: four abilities a class, a tree of five augments under each.

Everything below is on `dev` as provisional specs. Nothing of this round is on `main`: Zak has not
playtested it. The board with every spec and pull request is `specs/README.md`.

## Where we are in one paragraph

The art round is finished: the whole game is in Deepglow (one list of colours,
`assets/style/deepglow.txt`), every class fights with four abilities and their augment trees, and
the old systems and art are deleted. A clean-up round followed (specs 188 to 203): the code's
crowded classes were split so each has room, the frames of a fight and of a change of stage were
measured and made cheaper, and the speed button gave way to one pace. A UI pass followed on 2026-12-14 (specs 203 to
215): every piece of the frame and every window redrawn calm and thin. An economy and cosmetics
pass followed on 2026-12-15 and 16 (specs 221 to 237, 243, 244): the game fitted to real hours and
looks to spend its gold on. What
is left needs Zak: play `dev`, judge the decisions below, then promote it to `main`.

## Done

### 1. The foundation (specs 121 to 123)
- A second colour list and sprite sheets that name their own colours.
- One place the game asks for a class's three colours or an area's light.
- The glow: a blurred picture of whatever is lit, added over the world.

### 2. The talent revamp (specs 124 to 129, 136 to 141)
- An ability can have augments that add effects, widen it, repeat it, land later or stay on the
  floor. A hero has four abilities and takes one node a level; at 24 the trees are full and paragon
  points begin.
- The hero window shows the four trees: an ability at the head of each column, its five augments
  under it.
- Every class moved over: Ranger, Tinker, Witch Doctor, Bard, then Knight, Rogue, Mage and Cleric
  together. That is 32 abilities and 160 augments.
- Deleted: the three-paths-of-five system, ranks by use, the 120 old abilities, and summons as
  fighters (the beast, turret and drone are drawn, not simulated). Saves are version 13 with no
  migration from before.

### 3. Heroes (specs 130 to 135)
- The eight approved figures as sheets, with the rim light in the class colour.
- A trailing ribbon, the moving materials (molten, starlight, blood, gilt, leaf, sound, data, spirit
  smoke), blinking eyes, the Tinker's drone, and each class's idle sparks.

### 4. Caves (specs 142, 145)
- The four areas' earth in their own cave colours, and soft light without rings.

### 5. Monsters (specs 144, 148, 150, 154, 157)
- Every monster is a sheet plus a script of its own moves, taken from the approved mock-up: Mossy
  Hollow (5), the Claypits (4), Ember Deep (4), the Old Crypt (4).

### 6. Abilities drawn in the new style (specs 143, 146, 147, 151, 153, 156, 158)
- One drawer a class paints its abilities in the class's colours, with a look for every augment's
  later landing.
- Done: Knight, Ranger, Rogue, Mage, Tinker, Cleric.

### 7. Fights read as Deepglow (specs 152, 155, 159)
- Hits, heals and death bursts in the striker's, healer's and area's colours.
- A wind-up glows in the figure's own colour and a hit whitens only its lit pixels, so a dark figure
  is never washed out.
- A shield is a thin dome in the wearer's colour that wears from whole to dashed to dotted, and
  breaks into motes. The cyan box is gone.

### 8. Every class drawn, the world in Deepglow (specs 160 to 166, 169)
- One landing book tells every drawer whom a later landing reached (160); the old monster rig is gone (161).
- The Bard (162) and the Witch Doctor (163) have their own drawers: no class uses the old ability looks.
- Quest props (164), the side paths' gates, caches and doorway (165) and the caves' 22 ambience sheets,
  torches, eyes and rest camp (166) are dark shapes in the area's light, gold only where there is
  something to gain.
- Statuses take Deepglow colours on lit pixels only, and the shield's dome follows its wearer (169).

## The run of 2026-12-06

Zak paused the run for a new direction and resumed it the same day. Landed since: 167 (#170), 168
(#169), 170 (#171), 171 (#172), 172 (#173), 173 (#174), 174 (#176), 175 (#175), 176 (#177).
`test_133`'s `test_r7_nothing_is_set_while_it_runs` no longer fails alone: the 24 extra material
sets were the four heroes' sheets being measured once a process (`SpriteBounds.reach`), and the
test now lets a first fight pass before it counts.

### 9. The camp, loot and quest moments (specs 167, 168)
- A rest shows a dark tent with a waving gold pennant, ember sparks rising from the fire, and
  dust and smoke in Deepglow colours.
- The coin is gold and each resource icon is in the light of the area it comes from (embers in
  ember on a dark coal). A kill's coins flash in the area's light for a tenth of a second, then are
  gold; a cache's and a chest's are gold from the start. A quest's dust, flares and sparks take the
  light of the area the party is in.
- Left in the old colours: the cyan XP motes and twinkles beside loot.

### 10. Monster scripts own their walk, and portraits (spec 170)
- A script says its own hop; the copied helpers are one copy each, held by a harness rule.
- The area map's thumbs, the milestone banners and the gallery show what a script draws: the Bone
  Lord has its hands and the wraith its lamp.

### 11. Follow-ups, gates and stuns (specs 171 to 173, 176)
- A gate's opener stands clear of the gate and the rest of the party lines up behind it, facing it.
- A stunned monster eases to its rest pose, and its blow's marks finish in their own time.
- A mended wanderer's sparkles and heal light are the Ranger's green.

### 12. Old code out (specs 174, 175)
- The effects that drew abilities before the class drawers are deleted.
- The helpers the eight drawers copied from each other have one home each.

### 13. The clean base (specs 188 to 203, 2026-12-06 to 12-11)
- One pace (200): no speed button. The game runs at 1.5 times the old normal speed, open or closed,
  and up to 8 hours are played on return; every time shown is in real seconds.
- Room to grow (188 to 191, 196, 197, 199, 201, 202): every class that had reached the code
  checker's cap of 20 public methods or 1000 lines was split into small classes with one job each
  (the simulation's commands, the expedition, the props, the hero, tally and frame windows, the
  stage list, the world and a character's sprite); tighter caps in `tools/dev.py` keep them there.
- Frames (192 to 195, 198): `python tools/dev.py perf` measures where a frame goes. The stalls as
  a fight begins are gone, a still frame costs less, a stage is built ahead (a crossing went from
  93 to 103 ms to 5 to 9 ms), and an event reaches only the views that hear its kind. On the
  level-60 save the game's script is about 1.9 ms of a frame's 16.7.

### 14. The UI pass (specs 203 to 215, 2026-12-14)
Zak's brief: the world looks finished and the UI looked like a first pass. The direction is
`specs/203-the-pieces-made-calm/direction.md`: fewer boxes, gold only for what is yours to take
or was just gained, three voices of text (bold bone, plain bone, soft), thin still bars that
glint, and short motion that never slows play.
- The pieces (203): a button draws itself in five looks, bars are still and glint on a gain, a
  tooltip fades in.
- Windows (204, 210): lifted off the world with a short open and close; a first place is worked
  out as a window opens, clear of the frame and of open windows, hero windows cascading with
  every title showing.
- Words in the world (205): numbers that would overlap join, so blows that find no room fell
  from 12% to under 3%; `LEVEL UP` texts stand apart.
- The frame (206 to 209): a two-row place plate, goals as rows on a hairline, a one-line purse
  whose counts roll, the stage list on one spine, the button bar as one plate, hero frames with
  a thin health line, a thin boss bar with its number beside it.
- The windows (211 to 214): the hero's window with one header and trees without boxes; the Camp,
  the map and the tally as rows parted by hairlines; the journal, orders, help and away report
  in three voices, sized to what they hold.
- The moments (215): a gain is a thin gold outline and six rising sparks, a banner a plate that
  arrives as a window does, a coin landing felt at the purse.
- Cost: pieces that reworded or redrew every frame (the boss bar's number, the map's and tally's
  rows, a bursting control) now do so on a change; `perf` pairs on the level-60 save were level
  with `dev` or under for each spec that touched a frame's path.

### 15. The economy fitted to the hours (spec 229, 2026-12-16)
Numbers only, measured over 300 hours on seeds 1 to 3 (`docs/balance.md`): the Claypits open near
22 minutes, the Old Crypt near 2.2 hours, the tree is full near 3, Ember Deep opens near 6, the Deep
Maw falls near 14, the Camp is maxed near 39, the four reach level 100 near 129 and the Colony is
maxed near 214. All eight at level 100 comes near 200 hours, short of its 250 to 360; embers
piled up (a million at 100 hours) while the shop row held a price to three figures. Spec 243 gave the
row five figures and spec 244 set the Colony's resource prices to spend them: War Banner's and
Rampart's last ranks ask 42,568 of each resource, Deep Lore's 8,119, so a party holds 40 to 45% of the
embers it has gathered at 100 hours, goes back to the old areas to gather late on, and maxes the Colony
at 236 to 287 hours (all eight at level 100 near 216, still short of its window).

### 16. The economy and cosmetics pass (specs 221 to 237 and 243, 244, 2026-12-15 to 12-16)
The plan Zak approved on 2026-12-15: an economy measured in real hours, a level cap of 100, and looks
bought with gold as the endgame's sink. What landed:
- Measured (221): one command plays the whole game headless and names when each milestone first
  held, in real hours; `docs/balance.md` holds every table.
- The curves (222 to 224): a kill pays by the monster's level, the XP curve has a knee and stops at
  100, the Camp's three long upgrades have 30 ranks and a resource price, and each area's guardian is
  a wall a young party is turned back from.
- The Colony (225 to 227): a second shelf of seven upgrades that open as guardians fall and cost gold
  and every resource; the bench earns XP and resources; each area's mastery grows with its kills.
- Fitted (229, 244): every milestone in its window on three seeds but all eight at level 100; the
  Colony's last ranks ask embers in the tens of thousands, so the Colony lasts to 236 to 288 hours.
- The wardrobe (230 to 236): colourways, hats, Prism and Neon, ability skins and two character
  skins, owned by the colony and worn by class, tried on and bought on a hero window's Looks page,
  changing no power.
- Big numbers (243): a hero's XP in thousands, a Colony price past 999 that fits its row.
- Priced (237): each look worth hours of income at the point of the game it is for (a first
  colourway an hour's gold at 10 hours, an effect ten hours' at 100); a player who buys every rank
  first owns the whole wardrobe 42 to 57 hours after the Colony's last. A count of one resource reads
  in the singular, and a bought look's sparks keep inside the list and off its words.

### 17. Pets (specs 239 to 241, 2026-12-16)
Three pets that monsters drop rarely, one going down at a time: the simulation and the drops (239), the
figures that trail the party and their help in a fight (240), and the find's banner, the Camp's Pets tab
and the hints for those not found (241). Over ten real hours on seeds 1 to 3 a party finds Gloop 18% of
the time, Wick 73%, Singe 29%, any of them 84%.

### 18. Things to keep finding (specs 245 to 249, 2026-12-16)
Nothing new dropped after about hour 15, so: pets that help a little more (245); 13 charms, one a kind of
monster at 1 in 500 a kill, worn one a hero, ranked up by finding them again (246), with their place on the
Hero page, a banner and a picture over the head as they help (247); champions, one ordinary monster in 40
from stage 2 on (248), in a gold ring with gold lines, a crown and the only health bar over a monster (249).
Over 300 hours on seeds 1 to 3 the Colony is maxed at 257 hours on average and all eight heroes reach level
100 at 214 (265 and 216 before champions).

## What is left, in order

1. **Zak plays `dev`.** Nothing since 2026-12-02 has been played by him. Look for the decisions
   below as you go; each is a small spec to change.
2. **Iterate on the UI with Zak.** The pass of 2026-12-14 (203 to 215) is the lead's; its
   calls are listed under the decisions below.
3. **Small fight leftovers** that need Zak's eye: impact particles and crit sparks; abilities that
   do not move a body (the Ranger's beast, the Rogue's Shadowstep, Sunburst's lift); a taller rubble
   (34x20 reads as a low heap); the soft spots below.
4. **Feel left from the clean base:** a kill's frame still passes 12 ms a few times in two minutes
   on the level-60 save (mostly the ~130 particles, coins and motes a kill makes, so changing it
   changes what is seen); both of the words' faults (numbers with no room, `LEVEL UP` overlapping) went in spec 205.
5. **Zak promotes `dev` to `main`.**

## Decisions the lead made that Zak has not confirmed

Look for these when you play. Each can be changed with a small spec.

- **The UI pass (177 to 179):** a first pass for Zak to iterate on. Things to look at: the column of `!` ticks on the stage list at level 1; the price on a Buy button in one colour (gold when you can pay, grey when not) with a dashed line under what is short; a tooltip's kind on its own line under the name; the dim step of a blinking mark; the camp's upgrade pictures and the button icons, still the old art; two `LEVEL UP` texts overlapping when two heroes level together.
- **The world's words (180):** a hit on a monster is white, a critical hit gold, a hit on a hero its class colour, a heal's `+N` pale white, `WIPED` pale white, gains and `GUARDIAN SLAIN` gold, a guardian's line its area's light, an ability's name its hero's class colour, a miss grey. A heal differs from a hit only by its plus; the Rogue's colour is red, so a hit on the Rogue still reads as red for harm; a bolt is its caster's colour, heal or not.
- **Statuses (169):** burning `ember`, bleeding the Rogue's red, chilled the Mage's pale blue, mending
  the Ranger's green. The shield's dome now moves with its wearer.
- **Quest props (164):** the wood tints are gone; the rune stone keeps a quest stone's 24x24 with four
  runes (the mock-up's seal has six); door, tripwire, the wanderer's other looks and the dressing are
  the lane's design.
- **Monster portraits (170):** every thumb, banner and gallery picture is the monster posed at rest
  with what its script draws, cut to the sheet's box (the spider's thread is cut, the wraith loses
  its lowest pixels), so each may differ a little from before. Parts keep the sheet's colours and are
  not rimmed in the area's light. Five monsters hop 3 pixels (slime, Slime King, ogre, crystal
  beetle, Deep Maw), the rest 1.5, as they did.
- **Side paths (165):** the gate, rubble and seal take the mock-up's sizes (34x44, 34x20, 30x32); the hidden crack, cache and doorway are the lane's design.
- **Witch Doctor (163):** the doll and the skull's bone are dim violet (in the class colour they bloomed into a pale ghost); the curse mark flashes as a thin white X, then a violet cross.
- **Cave things (166):** the lane designed all 22 ambience sheets in Deepglow, for Zak to rework
  (`assets/sprites/ambience/`): bedroll, bones, buried, campfire, chest, coins, column, crate,
  critters, crypt, crystal, eyes, mushroom, nest, puddle, roots, sparkle, stalactite, stalagmite,
  torch, urn, web. Each keeps its master-palette shape, its outline taken off and its colours moved
  to the rule in `docs/style-bible.md` ("Sheets", under "Light and decoration").

- **The camp (167):** the tent stands over the far bedroll, past the sitting heroes, not beside the
  fire as the mock-up has it: there the black heroes hid the black tent. The camp's own fire is
  mostly hidden behind the heroes, as it was. In the Claypits, warm all over, the camp is not
  clearly the one warm place.
- **Follow-ups (171):** a gate's opener stands half the gate's width plus 8 pixels from its middle
  (25, 25, 23, and 20 for the hidden crack; it was 11); a mended wanderer's sparkles are the Ranger's
  green, its hot shade and white. The cyan XP motes beside loot are left: cyan is XP's colour.
- **Waiting at a gate (173):** while a gate is opened, everyone but the opener lines up behind it
  in party order, 14 pixels apart, facing the gate; the simulation's places do not change. A hero
  who dies between ticks keeps its place in the line until the next tick.
- **The wanderer's heal light (174):** the light over a wanderer mended at a quest is the Ranger's
  green with a pale core, where it was pale gold; the showcase's later-effect moment plays the
  Knight's Scorched Floor and Backswing. Its `statuses` and `glow` moments were not shot before and
  after: the proof that the deleted classes drew nothing for any of the 32 abilities stands in.
- **The drawers' other copies (175):** a dozen small public helpers (`keep`, `shape_of`,
  `floor_row` and others) are still repeated in the drawers; `LaterLayout.on_foes` has no caller.
- **A blow's marks through a stun (176):** they finish in their own time and are gone, where they
  hung for the whole stun. The Bone Lord's spikes that rise as it settles into a stun throw no
  shards; the fire imp's ball and the wraith's wisps finish but do not flicker while stunned; at
  60 frames a second a mark can sit one pixel from where it was on some frames.
- **A stun (172):** a stunned monster eases to its rest pose in 0.15 s and stands or floats there,
  where it froze in the pose it was caught in; one stunned mid-step comes down to the floor. It still
  blinks. The stun's stars are still the old yellow with a dark outline.
- **Loot (168):** a done quest's burst takes its prop's colours with the area's light swapped in;
  door dust is the area's dim and plain light, the rune flare its plain light, the wire's snip its
  hot light. The old bones icon is low in contrast on the HUD's dark panel.
- **Abilities:** 5 augments an ability, 23 nodes a class, full at 24. The beast, turret and drone
  are drawn, not fighters. Abilities do not move a hero's body (Sunburst does not lift the Cleric,
  Shadowstep does not move the Rogue, Eventide Rift does not squeeze its target).
- **Monsters:** no gold or ember on any monster, guardians included; the Slime King's crown keeps
  its shape in the area's light. The deep horror's tentacles close in on an attack; the Deep Maw's
  jaw numbers differ from the notes. Every monster eases into a wind-up that interrupts its last
  attack. The clay hound never trots home in a long fight.
- **Fights:** death rings on monsters; no death pop; a faint hit flash on dark pixels (8%); wind-up
  glow in the class's or area's hot colour.
- **The shield's dome** is the lead's design, not from a sheet. It stays put while a figure lunges
  out from under it, and the nearly spent step is faint on the Mage.
- **Caves:** the back wall is lighter than the rock.
- **Costs near their limits:** a room of eight Old Crypt monsters (+0.3 ms at the 99th percentile
  against a 0.35 limit); four Clerics casting constantly (0.72 ms of drawing against 1 ms).

- **The UI pass (203 to 215):** the lead made every call. To judge in play: gold kept for what
  can be taken or was just gained (a chosen tab is bone with a line, not gold); the goals with no
  heading and a hairline of progress; the stage list with no heading and no boxes; the purse on
  one line; the boss bar's number beside its name; the hero's window with no hint line (the keys
  are in tooltips); hero windows shortened together when three or more are open at 960x540;
  windows opening beside the goals; the banner no longer sent away by a click (it leaves after
  2.5 s and clicks pass through it); the burst as an outline and six sparks; the journal's rows
  as one sentence with a marker; the tally's caption cut to what its buttons do not say.
- **Left over from the UI pass:** a hero window whose tab scrolls is 12 pixels wider than one
  that does not; `UiMoment.banner_clicked` is now only a test's helper and wants
  a new name.

- **The economy pass (229, 244):** all eight heroes reach level 100 near 216 hours, not 300 (its
  window was 250 to 360); the Colony's last ranks are slow, waits of about 15 hours on seed 1 and 12
  on seed 2 with no rank, level or mastery gained (244; the looks are what such hours are for now);
  an old save's heroes restarted their level once when the XP curve moved (229).
- **Left over from the economy pass:** levels come faster for a while after each push deeper; a hero
  window's Hero page has an empty lower half.

- **Charms and champions (245 to 249):** whether 7 or 8 of the 13 in the first ten hours is too fast; whether
  champions at 1 in 40 are too many (10 to 21 an hour over 300 hours); whether 4 times the health drags; the gold
  of a champion beside a Cleric's and the coins'.
- **Pets (239 to 241):** how rare each is, and that its help is small; the pet stands over the
  heroes, so a ward does not hide it; Wick's pale blue is close to the Wraith's, told apart by size
  and shape; the bursts where a help lands are hard to pick out in a melee (the number or mark after
  them is clearer).

## Soft spots seen in shots

- The Rogue's cross and stab are hard to see at melee distance; Orbit Darts' stars are faint.
- Judgment's column blooms white for its first two frames.
- The Tinker's turret stands on the side it faces even if the enemies are behind.
- Hits on small monsters read mostly through sparks and numbers.

## Housekeeping

- Clean as of 2026-12-14: only `dev` and `main` on GitHub and locally, no worktrees, no open pull
  requests. `.shots/` keeps only the art sources (`art_poc/`), the glow lab (`glow/`) and the copies
  of Zak's save used by `perf`; old spec shots were deleted.
- Harness changes made by lanes, for Zak to read: `CLAUDE.md` (caps and where a new job goes, how a
  listener hears events, what a frame costs) and the skills under `.claude/skills/`.
