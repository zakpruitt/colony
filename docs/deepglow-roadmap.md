# The Deepglow round: where it stands

Written 2026-12-02, when work paused. The goal Zak set: the whole game in the Deepglow art style
(black figures, one colour a class, very dark caves lit in each area's colour, bright thin effects),
with the new ability system: four abilities a class, a tree of five augments under each.

Everything below is on `dev` as provisional specs. Nothing of this round is on `main`: Zak has not
playtested it. The board with every spec and pull request is `specs/README.md`.

## Where we are in one paragraph

The two big systems are done: every class fights with four abilities and their augment trees, and the
old path, rank and summon systems are deleted. The figures are done: all eight heroes and all
seventeen monsters are Deepglow figures. The caves are in their areas' colours. Six of the eight
classes have their abilities drawn in the new style. What is left is the last two classes' ability
looks, then everything that is not a fighter or an ability: props, camp, loot, the HUD and windows,
and finally deleting the old palette and the old effect code.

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

## In flight when work paused (2026-12-05)

Landed this run: 161 (the old monster rig, PR #161) and 160 (one landing book, PR #162). Specs 162 to
170 are written and on `dev` (see the board).

| Spec | What | State |
|---|---|---|
| 164 | Quest props in Deepglow | PR #163, CI green, lead looked at the crops (good); a reviewer was reading it. Merge when clean. Its lane left `docs/architecture.md`'s "tint" line for the lead |
| 162 | The Bard's abilities drawn | Lane running (branch from c0bdeab); no PR seen yet |
| 169 | Statuses in Deepglow, dome follows its wearer | Lane was told to retire `shown_fade()` (spec amended) and open its PR; check `gh pr list` and its worktree |
| 163, 165 to 168, 170 | Witch Doctor, side paths, cave things, camp, loot, monster scripts | Written, not started. 163 after 162; 165 after 164; 166 after 165; 167 after 166; 170 not beside 169 (both edit `character_sprite.gd`) |

Known: `test_133`'s `test_r7_nothing_is_set_while_it_runs` fails locally on `dev` (150 against 126
material sets) though CI passes; not yet looked into.

## What is left, in order

1. **Land 160 and 161.**
2. **The Bard's and the Witch Doctor's abilities, drawn.** A lane each, built on the landing book.
   After them no class uses the old ability looks.
3. **Things in the caves.** The world mock-up has designs for the quest props (chest, gate, rune
   seal, rubble, the hurt wanderer), the camp, and gold and resources ("props are pale like
   monsters; anything you can gain from carries gold"). Its sources are on this machine under
   `.shots/art_poc/world/`, not in git: the first step is to pull those sprites out into a spec
   folder, as was done for the monsters. The 22 ambience sheets (torch, mushroom, bones, ladder and
   so on) have no approved Deepglow design: Zak ruled on 2026-12-04 that the lanes design them in the
   Deepglow style themselves, and he will rework them after.
4. **Loot.** A kill pays out in the monster's own light; coins and resources fly to the purse.
5. **Small fight leftovers.** Damage numbers (left alone on purpose: their colours carry meaning,
   Zak's call); impact particles and crit sparks; the status marks' colours; the Ranger's beast and
   the Rogue's body not being moved by abilities; a stun freezing a monster's pieces in mid-air.
6. **The HUD and windows.** The mock-up has the screen, hero frames, bars, buttons, a window, talent
   nodes and tooltips. Nothing of it is built. This is the largest piece left.
7. **Portraits.** Sheet-only pictures (the area map's thumbnails, the "Guardian slain" banner) show
   the Bone Lord without hands and the wraith without its lamp, since scripts draw those.
8. **Removal.** The master palette, the old spell kinds, `TinkerEffects`, `BardEffects`,
   `WitchDoctorEffects`, the plain later-effects look, and any old sheet.
9. **Zak playtests `dev`, then promotes it to `main`.**

## Decisions the lead made that Zak has not confirmed

Look for these when you play. Each can be changed with a small spec.

- **Statuses (169):** burning `ember`, bleeding the Rogue's red, chilled the Mage's pale blue, mending
  the Ranger's green. The shield's dome now moves with its wearer.
- **Quest props (164):** the wood tints are gone; the rune stone keeps a quest stone's 24x24 with four
  runes (the mock-up's seal has six); door, tripwire, the wanderer's other looks and the dressing are
  the lane's design.
- **A monster's hop** is still read from a part named `head` until spec 170 lands.
- **Cave things (166):** the lane designed all 22 ambience sheets in Deepglow, for Zak to rework
  (`assets/sprites/ambience/`): bedroll, bones, buried, campfire, chest, coins, column, crate,
  critters, crypt, crystal, eyes, mushroom, nest, puddle, roots, sparkle, stalactite, stalagmite,
  torch, urn, web. Each keeps its master-palette shape, its outline taken off and its colours moved
  to the rule in `docs/style-bible.md` ("Sheets", under "Light and decoration").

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
