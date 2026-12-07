# The Deepglow round: where it stands

Written 2026-12-02, when work paused. The goal Zak set: the whole game in the Deepglow art style
(black figures, one colour a class, very dark caves lit in each area's colour, bright thin effects),
with the new ability system: four abilities a class, a tree of five augments under each.

Everything below is on `dev` as provisional specs. Nothing of this round is on `main`: Zak has not
playtested it. The board with every spec and pull request is `specs/README.md`.

## Where we are in one paragraph

The two big systems are done: every class fights with four abilities and their augment trees, and the
old path, rank and summon systems are deleted. Everything in the world is Deepglow: all eight heroes,
all seventeen monsters, the caves, the props, the camp, loot, and every class's abilities, drawn by a
drawer of its own; the old effect code is deleted. What is left is the UI over it (panels, the frame of
the screen, the windows), which is being built from the world sheet's mock-up, and then deleting the old
palette.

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

## What is left, in order

1. **Clean-up and the docs**, as Zak asked for after the UI pass: spec 181 (dead code, one copy of
   each helper, #183, landed) and spec 182 (the style bible and the wiki made true, #182, landed). Spec 183 (every wiki picture retaken, 69 clips recorded from the game, `python tools/wiki_media.py` to retake them, #184, landed).
2. **Iterate on the UI with Zak.** The first pass is on `dev`: 177 the colours, theme and shared
   pieces (#178), 178 the frame of the screen (#179), 179 the windows (#180), 180 the world's words
   and the old palette out of the code (#181). The mock-up is
   `specs/177-the-ui-theme-in-deepglow/mock/ui-mock.html`.
3. **The last art into Deepglow.** Spec 185 (the ladder, the surface, the XP mote, the spark, a
   stun's stars, mending motes in the mender's colour, #185, landed). Spec 184 (every picture and
   icon on the UI, #186, landed). Spec 187 (the fonts become Deepglow sheets, `palette.txt` and the old lint
   go, the mended wanderer's light is the mender's, #188, landed). **The game is wholly in
   Deepglow:** one list of colours, `assets/style/deepglow.txt`.
   Also landed: spec 186 (the tests run in several processes, about three minutes, #187).
4. **Small fight leftovers** that need Zak: impact particles and crit sparks; the Ranger's beast and
   the Rogue's body not being moved by abilities; a taller rubble (34x20 reads as a low heap); the
   stun's stars, still yellow with a dark outline.
5. **Zak playtests `dev`, then promotes it to `main`.**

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

## Soft spots seen in shots

- The Rogue's cross and stab are hard to see at melee distance; Orbit Darts' stars are faint.
- Judgment's column blooms white for its first two frames.
- The Tinker's turret stands on the side it faces even if the enemies are behind.
- Hits on small monsters read mostly through sparks and numbers.

## Housekeeping

- Merged lane branches are still on GitHub: the lead is not permitted to delete remote branches.
- Leftover worktree folders under `.claude/worktrees/` that are not the lead's:
  `agent-ab3f5770475a29b83` (empty, busy), `agent-a878b8825a7d62fde`, `agent-af0bfb0a98e343779`,
  `flip-probe`.
- Harness changes made by lanes this round, for Zak to read: `CLAUDE.md` (the cost of drawing
  single pixels, banned old ids, the glow pass brightening about threefold) and the
  `godot-headless-test` and `write-spec` skills (several traps from the lanes).
- Shots of each spec's result are kept under `.shots/<spec number>/` on this machine.
