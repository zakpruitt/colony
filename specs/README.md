# Specs

Colony is built from specs. A spec says what a piece of the game must do and how we will know it does; an
implementer lane builds exactly that.

## Board

| # | Spec | Milestone | Status | Depends on |
|---|---|---|---|---|
| — | Harness bootstrap (not a spec: built by the lead), [#1](https://github.com/zakpruitt/colony/pull/1) | M0 | landed | — |
| 071 | [A shared test base](071-shared-test-base/spec.md) | M8 | landed on dev, [#71](https://github.com/zakpruitt/colony/pull/71) | — |
| 069 | [Sim tidy](069-sim-tidy/spec.md) | M8 | landed on dev, [#72](https://github.com/zakpruitt/colony/pull/72) | — |
| 070 | [Game tidy](070-game-tidy/spec.md) | M8 | landed on dev, [#70](https://github.com/zakpruitt/colony/pull/70) | — |
| 068 | [A button bar that says what it opens](068-a-button-bar-that-says-what-it-opens/spec.md) | M7 | landed on dev, [#69](https://github.com/zakpruitt/colony/pull/69), provisional | 058, 059, 062 |
| 066 | [The run's milestones, announced](066-milestones-announced/spec.md) | M7 | landed on dev, [#68](https://github.com/zakpruitt/colony/pull/68), provisional | 019, 049, 061, 062, 063 |
| 067 | [Opens at a size you can read](067-opens-at-a-size-you-can-read/spec.md) | M7 | landed on dev, [#67](https://github.com/zakpruitt/colony/pull/67), provisional | 030, 058 |
| 064 | [The talent tree as a tree, with paragon and skills](064-the-talent-tree-as-a-tree/spec.md) | M7 | landed on dev, [#66](https://github.com/zakpruitt/colony/pull/66), provisional | 028, 051, 055, 060, 063 |
| 065 | [Camp upgrades you can see](065-camp-upgrades-you-can-see/spec.md) | M7 | landed on dev, [#65](https://github.com/zakpruitt/colony/pull/65), provisional | 017, 045, 052, 059, 063 |
| 063 | [A picture for everything you gain, and the moment you gain it](063-pictures-and-the-moment/spec.md) | M7 | landed on dev, [#64](https://github.com/zakpruitt/colony/pull/64), provisional | 017, 028, 051, 055, 058, 059, 060, 062 |
| 062 | [Goals, the stage list and the news on the sharp layer](062-goals-stages-and-news/spec.md) | M7 | landed on dev, [#63](https://github.com/zakpruitt/colony/pull/63), provisional | 019, 027, 031, 033, 037, 041, 042, 043, 047, 053, 058 |
| 061 | [The frame of the screen on the sharp layer](061-the-frame-of-the-screen/spec.md) | M7 | landed on dev, [#62](https://github.com/zakpruitt/colony/pull/62), provisional | 011, 024, 027, 030, 032, 039, 049, 052, 056, 058 |
| 059 | [The shop, the area map and the tally as windows](059-shop-map-and-tally-windows/spec.md) | M7 | landed on dev, [#61](https://github.com/zakpruitt/colony/pull/61), provisional | 017, 022, 045, 052, 053, 056, 058 |
| 060 | [Hero sheets as windows, several at once](060-hero-windows/spec.md) | M7 | landed on dev, [#60](https://github.com/zakpruitt/colony/pull/60), provisional | 026, 028, 034, 051, 055, 058 |
| 058 | [A sharp UI layer, a readable font and windows](058-sharp-ui-and-windows/spec.md) | M7 | landed on dev, [#59](https://github.com/zakpruitt/colony/pull/59), provisional | 009, 011, 027, 030, 035 |
| 057 | [Lively moves](057-lively-moves/spec.md) | M6 | landed on dev, [#58](https://github.com/zakpruitt/colony/pull/58), provisional | 007, 008, 010, 048, 050, 051, 056 |
| 056 | [Abilities on screen](056-abilities-on-screen/spec.md) | M6 | landed on dev, [#57](https://github.com/zakpruitt/colony/pull/57), provisional | 010, 027, 045, 050, 051 |
| 052 | [Resources](052-resources/spec.md) | M6 | landed on dev, [#55](https://github.com/zakpruitt/colony/pull/55), provisional | 016, 017, 022, 031, 049, 051, 053 |
| 055 | [The tree on the hero sheet](055-the-tree-on-the-sheet/spec.md) | M6 | landed on dev, [#56](https://github.com/zakpruitt/colony/pull/56), provisional | 034, 037, 041, 042, 051 |
| 051 | [Talent trees and paragon](051-talent-trees-and-paragon/spec.md) | M6 | landed on dev, [#54](https://github.com/zakpruitt/colony/pull/54), provisional | 029, 049, 050 |
| 054 | [Zones on screen](054-zones-on-screen/spec.md) | M6 | landed on dev, [#53](https://github.com/zakpruitt/colony/pull/53), provisional | 006, 008, 012, 018, 048, 049 |
| 053 | [The area map](053-the-area-map/spec.md) | M6 | landed on dev, [#52](https://github.com/zakpruitt/colony/pull/52), provisional | 030, 037, 042, 049 |
| 049 | [Areas](049-areas/spec.md) | M6 | landed on dev, [#51](https://github.com/zakpruitt/colony/pull/51), provisional | 005, 013, 014, 020, 035 |
| 050 | [Abilities in combat](050-abilities-in-combat/spec.md) | M6 | landed on dev, [#50](https://github.com/zakpruitt/colony/pull/50), provisional | 004, 015 |
| 048 | [A wipe told whole](048-a-wipe-told-whole/spec.md) | M5 | landed on dev, [#49](https://github.com/zakpruitt/colony/pull/49), provisional | 038 |
| 047 | [A ladder that points true](047-a-ladder-that-points-true/spec.md) | M5 | landed on dev, [#48](https://github.com/zakpruitt/colony/pull/48), provisional | 043 |
| 046 | [Notes that stay true](046-notes-that-stay-true/spec.md) | M5 | landed on dev, [#47](https://github.com/zakpruitt/colony/pull/47), provisional | 041, 045 |
| 045 | [The party tally](045-the-party-tally/spec.md) | M5 | landed on dev, [#46](https://github.com/zakpruitt/colony/pull/46), provisional | 006, 025, 026, 029, 030, 037 |
| 043 | [A ladder that warns and can be scrolled](043-a-ladder-that-warns/spec.md) | M5 | landed on dev, [#45](https://github.com/zakpruitt/colony/pull/45), provisional | 033, 036, 042 |
| 044 | [Old saves level up](044-old-saves-level-up/spec.md) | M5 | landed on dev, [#44](https://github.com/zakpruitt/colony/pull/44), provisional | 014, 029, 036 |
| 042 | [Goals you can click](042-goals-you-can-click/spec.md) | M5 | landed on dev, [#43](https://github.com/zakpruitt/colony/pull/43), provisional | 034, 035, 037, 039 |
| 041 | [After a defeat](041-after-a-defeat/spec.md) | M5 | landed on dev, [#42](https://github.com/zakpruitt/colony/pull/42), provisional | 020, 027, 029, 035, 037, 038, 039 |
| 040 | [Orders that hold](040-orders-that-hold/spec.md) | M4 | landed on dev, [#41](https://github.com/zakpruitt/colony/pull/41), provisional | 035, 039 |
| 039 | [The countdown tells the truth](039-the-countdown-tells-the-truth/spec.md) | M5 | landed on dev, [#40](https://github.com/zakpruitt/colony/pull/40), provisional | 027, 036, 037 |
| 038 | [Rough edges on screen](038-rough-edges-on-screen/spec.md) | M5 | landed on dev, [#39](https://github.com/zakpruitt/colony/pull/39), provisional | 008, 010, 012, 020, 028 |
| 036 | [A livelier start](036-a-livelier-start/spec.md) | M5 | landed on dev, [#38](https://github.com/zakpruitt/colony/pull/38), provisional | 005, 016, 020, 025, 029 |
| 037 | [Goals](037-goals/spec.md) | M5 | landed on dev, [#37](https://github.com/zakpruitt/colony/pull/37), provisional | 011, 020, 025, 027, 029, 030, 034 |
| 035 | [Party orders](035-party-orders/spec.md) | M4 | landed on dev, [#36](https://github.com/zakpruitt/colony/pull/36), provisional | 005, 014, 020, 027, 030 |
| 033 | [The depth ladder](033-depth-ladder/spec.md) | M5 | landed on dev, [#34](https://github.com/zakpruitt/colony/pull/34), provisional | 011, 020, 027 |
| 034 | [A hero sheet that fits](034-hero-sheet-tabs/spec.md) | M4 | landed on dev, [#35](https://github.com/zakpruitt/colony/pull/35), provisional | 026, 028, 029 |
| 032 | [Game speed](032-game-speed/spec.md) | M5 | landed on dev, [#33](https://github.com/zakpruitt/colony/pull/33), provisional | 001, 008, 010, 011, 021 |
| 030 | [Help, tooltips and live health](030-help-and-hints/spec.md) | M5 | landed on dev, [#32](https://github.com/zakpruitt/colony/pull/32), provisional | 011, 017, 021, 026, 027 |
| 028 | [Seeing side quests and microskills](028-seeing-side-quests/spec.md) | M4 | landed on dev, [#31](https://github.com/zakpruitt/colony/pull/31), provisional | 008, 010, 011, 021, 025, 026, 027 |
| 031 | [The away report tells the whole story](031-away-report-knows-more/spec.md) | M5 | landed on dev, [#30](https://github.com/zakpruitt/colony/pull/30), provisional | 019, 020, 022, 025 |
| 029 | [Hero training](029-hero-training/spec.md) | M4 | landed on dev, [#29](https://github.com/zakpruitt/colony/pull/29), provisional | 014, 016, 022, 026 |
| 027 | [Reading the party](027-reading-the-party/spec.md) | M5 | landed on dev, [#28](https://github.com/zakpruitt/colony/pull/28), provisional | 008, 010, 011, 020 |
| 025 | [Microskills and side quests](025-microskills-and-side-quests/spec.md) | M4 | landed on dev, [#27](https://github.com/zakpruitt/colony/pull/27), provisional | 005, 020, 023 |
| 026 | [The hero sheet](026-hero-sheet/spec.md) | M4 | landed on dev, [#26](https://github.com/zakpruitt/colony/pull/26), provisional | 011, 016, 017 |
| 002 | [Art foundation](002-art-foundation/spec.md) | M0 | landed on dev, [#4](https://github.com/zakpruitt/colony/pull/4), provisional | — |
| 024 | [Guardian fights](024-guardian-fights/spec.md) | M5 | landed on dev, [#24](https://github.com/zakpruitt/colony/pull/24), provisional | 010, 011, 020, 021 |
| 023 | [Steady monster ids](023-steady-monster-ids/spec.md) | M3 | landed on dev, [#25](https://github.com/zakpruitt/colony/pull/25), provisional | 005, 008, 020 |
| 022 | [Auto-buy](022-auto-buy/spec.md) | M3 | landed on dev, [#23](https://github.com/zakpruitt/colony/pull/23), provisional | 016, 017, 019 |
| 021 | [Sound effects](021-sound-effects/spec.md) | M5 | landed on dev, [#22](https://github.com/zakpruitt/colony/pull/22), provisional; not yet heard by anyone | 008, 010 |
| 020 | [Guardians](020-guardians/spec.md) | M3 | landed on dev, [#21](https://github.com/zakpruitt/colony/pull/21), provisional | 005, 007, 008, 013, 015 |
| 017 | [Upgrade shop](017-upgrade-shop/spec.md) | M4 | landed on dev, [#20](https://github.com/zakpruitt/colony/pull/20), provisional | 011, 016 |
| 018 | [Seeing the loop](018-seeing-the-loop/spec.md) | M5 | landed on dev, [#19](https://github.com/zakpruitt/colony/pull/19), provisional | 008, 010, 011, 012, 015 |
| 016 | [Camp upgrades](016-camp-upgrades/spec.md) | M3 | landed on dev, [#18](https://github.com/zakpruitt/colony/pull/18), provisional | 005, 014 |
| 019 | [Progress while away](019-away-progress/spec.md) | M3 | landed on dev, [#17](https://github.com/zakpruitt/colony/pull/17), provisional | 014 |
| 015 | [Standing room](015-standing-room/spec.md) | M2 | landed on dev, [#16](https://github.com/zakpruitt/colony/pull/16), provisional | 004, 005, 008 |
| 010 | [Combat effects](010-combat-effects/spec.md) | M5 | landed on dev, [#15](https://github.com/zakpruitt/colony/pull/15), provisional | 008, 009 |
| 011 | [HUD](011-hud/spec.md) | M4 | landed on dev, [#14](https://github.com/zakpruitt/colony/pull/14), provisional | 008, 009 |
| 012 | [Ambient life](012-ambient-life/spec.md) | M5 | landed on dev, [#12](https://github.com/zakpruitt/colony/pull/12), provisional | 006 |
| 014 | [Saving progress](014-save-progress/spec.md) | M3 | landed on dev, [#13](https://github.com/zakpruitt/colony/pull/13), provisional | 005 |
| 008 | [World integration](008-world-integration/spec.md) | M2 | landed on dev, [#10](https://github.com/zakpruitt/colony/pull/10), provisional | 005, 006, 007 |
| 013 | [Deeper monsters](013-deeper-monsters/spec.md) | M2 | landed on dev, [#11](https://github.com/zakpruitt/colony/pull/11), provisional | 004, 005, 007 |
| 009 | [Pixel font](009-pixel-font/spec.md) | M0 | landed on dev, [#9](https://github.com/zakpruitt/colony/pull/9), provisional | 002 |
| 007 | [Character sprites](007-character-sprites/spec.md) | M2 | landed on dev, [#7](https://github.com/zakpruitt/colony/pull/7), provisional | 002 |
| 006 | [Labyrinth view](006-labyrinth-view/spec.md) | M1 | landed on dev, [#6](https://github.com/zakpruitt/colony/pull/6), provisional | 002, 003 |
| 005 | [Expedition loop](005-expedition-loop/spec.md) | M3 | landed on dev, [#8](https://github.com/zakpruitt/colony/pull/8), provisional | 001, 003, 004 |
| 004 | [Combat core](004-combat-core/spec.md) | M2 | landed on dev, [#5](https://github.com/zakpruitt/colony/pull/5), provisional | 001 |
| 003 | [Labyrinth generation](003-labyrinth-generation/spec.md) | M1 | landed on dev, [#3](https://github.com/zakpruitt/colony/pull/3), provisional | — |
| 001 | [Simulation clock and background ticking](001-sim-clock/spec.md) | M0 | landed, [#2](https://github.com/zakpruitt/colony/pull/2) | — |

### The cleanup (2026-11-19 on)

Zak asked for a cleanup: a codebase that is clean, idiomatic and easy to extend. It runs in rounds of
"no behaviour change" specs: tidy (069 to 071), then structure (072, 074 to 076), then a fresh survey.
State hashes and old saves stay as they are throughout. New rows go in this table.
On 2026-11-20 Zak asked for standards to extend from (`docs/standards.md`) and left the choice of work to
the lead: 077 on are provisional, land on `dev` only, and wait for his playtest like the rest.

| Spec | Status | Depends on |
|---|---|---|
| 072 | [One content table, and less work per tick](072-content-registry-and-sim-hot-paths/spec.md): landed on dev, [#74](https://github.com/zakpruitt/colony/pull/74) | 069 |
| 074 | [One list of windows, one list of keys](074-one-list-of-windows-and-keys/spec.md): landed on dev, [#73](https://github.com/zakpruitt/colony/pull/73) | 070, 071 |
| 076 | [One pool for effects, one gate for old events](076-one-pool-for-effects/spec.md): landed on dev, [#75](https://github.com/zakpruitt/colony/pull/75) | 070, 071 |
| 075 | [A smaller Hud that works only when something changed](075-a-smaller-hud/spec.md): landed on dev, [#76](https://github.com/zakpruitt/colony/pull/76) | 074, 076 |
| 077 | [A faster check that holds the standards](077-a-faster-check/spec.md): landed on dev, [#77](https://github.com/zakpruitt/colony/pull/77), provisional | 071 |
| 078 | [A base type for content, a cheaper fight tick, and room in Expedition](078-sim-base-types-and-headroom/spec.md): landed on dev, [#79](https://github.com/zakpruitt/colony/pull/79), provisional | 072 |
| 079 | [One base type for effect nodes, and room in the two biggest game files](079-effect-nodes-and-room-in-big-files/spec.md): landed on dev, [#78](https://github.com/zakpruitt/colony/pull/78), provisional | 076 |
| 080 | [Frame pieces share a base type, and an idle frame does nothing](080-frame-pieces-and-an-idle-frame/spec.md): landed on dev, [#80](https://github.com/zakpruitt/colony/pull/80), provisional | 075, 079 |
| 081 | [Shared test fixtures, and a check that keeps helpers shared](081-shared-test-fixtures/spec.md): landed on dev, [#81](https://github.com/zakpruitt/colony/pull/81), provisional | 071, 077, 080 |
| 082 | [Text rules live in the harness; proofs that a refactor happened go](082-text-rules-in-the-harness/spec.md): landed on dev, [#82](https://github.com/zakpruitt/colony/pull/82), provisional | 081 |
| 083 | [Simulation tests that each prove something](083-sim-tests-that-prove-something/spec.md): landed on dev, [#84](https://github.com/zakpruitt/colony/pull/84), provisional | 081 |
| 084 | [The hero window and the talent tree, tested once](084-hero-window-tests-once/spec.md): landed on dev, [#83](https://github.com/zakpruitt/colony/pull/83), provisional | 081 |
| 085 | [The shop, the map, the tally and the bar, tested once](085-window-tests-once/spec.md): landed on dev, [#85](https://github.com/zakpruitt/colony/pull/85), provisional | 081 |
| 086 | [The frame of the screen, tested once and on the screen the game shows](086-frame-tests-once/spec.md): landed on dev, [#86](https://github.com/zakpruitt/colony/pull/86), provisional | 081 |
| 087 | [World, effects and time-away tests that hold](087-world-tests-that-hold/spec.md): landed on dev, [#87](https://github.com/zakpruitt/colony/pull/87), provisional | 081 |

On 2026-11-20 Zak asked for the tests to be cleaned up ("clear and purposeful, very intentional"; he
suspected broken and unneeded tests). Every test was read and given a verdict; 082 to 087 remove what the
audit could show is a duplicate, stale, unable to fail or a proof that a refactor happened, and fix the
tests that hide a failure. They cut no test whose worth is a judgement (balance runs, recorded baselines,
the un-zoned labyrinth view): those wait for Zak.

### The dungeon overhaul (2026-11-21 on)

Zak asked for stages that are more interesting to look at, about twice as long and mysterious to explore,
with chances for the party to leave the main way: side paths a microskill opens, leading to a cache. He
chose: winding caves (a stage two or three floors tall, ladders, a route that doubles back, side paths off
it; fights stay on a flat room floor); the party takes every side path it can open, with an order to press
on instead; a cache pays what exists already (the area's resource, gold, XP); the safe timers stay. The
lead's decisions: the work lands in steps that each leave `dev` playable, the new shape first behind a
switch the game does not use, then on screen, then switched on with the flat generator and the un-zoned
view removed. All are provisional, land on `dev` only, and wait for his playtest.

| Spec | Status | Depends on |
|---|---|---|
| 088 | [The party walks a course](088-the-party-walks-a-course/spec.md): landed on dev, [#88](https://github.com/zakpruitt/colony/pull/88), provisional | 078 |
| 089 | [Winding stages in the simulation](089-winding-stages-in-the-simulation/spec.md) (a second shape of level, used by nothing yet): landed on dev, [#89](https://github.com/zakpruitt/colony/pull/89), provisional | 088 |
| 090 | [A winding stage, drawn](090-a-winding-stage-drawn/spec.md) (rooms on their floors, ladders, doorways, light, the camera's limits, a preview scene): landed on dev, [#90](https://github.com/zakpruitt/colony/pull/90), provisional | 089 |
| 091 | [The party on a winding stage](091-the-party-on-a-winding-stage/spec.md) (monsters, props, the fallen and the crossing in their room; the camera follows up and down): landed on dev, [#91](https://github.com/zakpruitt/colony/pull/91), provisional | 090 |
| 092 | [The game plays winding stages](092-the-game-plays-winding-stages/spec.md) (new games, loaded saves and the showcase; tests that make their own flat simulation stay as they are): landed on dev, [#92](https://github.com/zakpruitt/colony/pull/92), provisional | 091 |
| 093 | [Side paths and caches](093-side-paths-and-caches/spec.md) (gates a microskill opens, caches that pay what exists): landed on dev, [#93](https://github.com/zakpruitt/colony/pull/93), provisional | 092 |
| 094 | [Gates and caches in the world](094-gates-and-caches-in-the-world/spec.md) (each gate closed and open, the opener at work, the cache's burst, a sealed gate's tip): landed on dev, [#95](https://github.com/zakpruitt/colony/pull/95), provisional | 093 |
| 095 | [Gates and caches in words](095-gates-and-caches-in-words/spec.md) (the journal, the tally, the away report, the goal a sealed gate gives): landed on dev, [#94](https://github.com/zakpruitt/colony/pull/94), provisional | 093 |
| 096 | [The order to press on](096-the-order-to-press-on/spec.md) (Explore or Press on, in the Orders window and the save): landed on dev, [#96](https://github.com/zakpruitt/colony/pull/96), provisional | 094, 095 |
| 097 | [Rooms dark until entered](097-rooms-dark-until-entered/spec.md) (torches out until the party walks in; rooms of more shapes are left for after the playtest): landed on dev, [#97](https://github.com/zakpruitt/colony/pull/97), provisional | 094 |
| 098 | The gate's tip on the UI layer (so a window over a gate hides it properly): to write | 096 |
| 099 | [The unseen stage is black](099-the-unseen-stage-is-black/spec.md) (unvisited rooms, their tunnels and the earth round them black; eyes and glints in it; a refilled room goes black again): landed on dev, [#99](https://github.com/zakpruitt/colony/pull/99), provisional | 097 |
| 100 | [Rooms shaped like caves](100-rooms-shaped-like-caves/spec.md) (uneven ceilings, leaning walls, each area cut its own way; drawing only, flat floors): landed on dev, [#98](https://github.com/zakpruitt/colony/pull/98), provisional | 094 |
| 101 | [What stands in a cave](101-what-stands-in-a-cave/spec.md) (stalagmites, columns, stalactites in groups, each area's own decoration from one table): landed on dev, [#100](https://github.com/zakpruitt/colony/pull/100), provisional | 100 |
| later | The old tests move to winding stages, and the flat generator and the un-zoned view go, in batches: to write | 096 |

A trial on 2026-11-22 with winding as the default everywhere failed 47 of 112 test scripts, so the switch
is made for the game alone first (092) and the tests follow as their own work.

### Feel (2026-11-23 on)

| Spec | Status | Depends on |
|---|---|---|
| 102 | [A camp when they rest, and a revival you can see](102-a-camp-when-they-rest/spec.md) (a fire and bedrolls, heroes sit facing the fire; a hero fallen in a won fight rises at camp; one light-and-sparks effect for every revival): landed on dev, [#102](https://github.com/zakpruitt/colony/pull/102), provisional | 012, 038, 048, 057, 076, 097 |
| 103 | [Quests](103-quests/spec.md) ("side quests" become quests in words, code and data; quests and gates are kinds of one `JobDef`; nothing the game does changes): landed on dev, [#103](https://github.com/zakpruitt/colony/pull/103) | 025, 093 |
| 104 | [The skilled party works, and it takes time](104-the-skilled-party-works/spec.md) (quests take 10 to 15 s; every hero with the microskill works, each helper shortening it): landed on dev, [#104](https://github.com/zakpruitt/colony/pull/104) | 103 |
| 105 | [Chat bubbles](105-chat-bubbles/spec.md) (a line over a character's head, sharp on the UI layer, following them; `World.say`): landed on dev, [#105](https://github.com/zakpruitt/colony/pull/105) | 103 |
| 106 | [The quest's stage](106-the-quest-stage/spec.md) (the prop on the far side, every worker at it, the rest sit; props that open, light and walk off; three looks, a tint and dressing so each room differs): landed on dev, [#106](https://github.com/zakpruitt/colony/pull/106) | 104, 105 |
| 107 | [The quest's story](107-the-quest-story/spec.md) (a pose for each job, lines as data said at each beat, the wanderer healed): landed on dev, [#107](https://github.com/zakpruitt/colony/pull/107) | 104, 105, 106 |
| 108 | ["QUEST!" over whoever can do it](108-quest-callout/spec.md) (an orange word pops over each hero who takes on a quest or a gate): landed on dev, [#108](https://github.com/zakpruitt/colony/pull/108) | 104, 107 |

### Skill paths (2026-11-27 on)

Zak asked for the talent tree to become Skyrim-like skill paths: three paths of five a class, nothing
locks, a point every two levels to level 30 and paragon after, and each path ranked by use so its
deeper tiers open as the hero fights with it. Three lanes, each leaving `dev` green and playable: the
new shape and content first, then the ranks, then the window.

| Spec | Status | Depends on |
|---|---|---|
| 109 | [Skill paths: three paths of five](109-skill-paths-three-paths-of-five/spec.md) (the shape, 16 new abilities with pictures, points to 30, highest tier fights first, save 10 with talents refunded, the tab in three plain columns): landed on dev, [#109](https://github.com/zakpruitt/colony/pull/109) | 050, 051, 055, 057, 060, 063, 064 |
| 110 | [Skill paths: ranks earned by use](110-skill-paths-ranks-by-use/spec.md) (path XP from won fights, rank gates on tiers, save 11, a capstone in 25 to 50 minutes of play): landed on dev, [#110](https://github.com/zakpruitt/colony/pull/110) | 109 |
| 111 | [Skill paths: the window](111-skill-paths-the-window/spec.md) (three panels with rank bars, tier rows, rank-held nodes, the rank-up and capstone moments, help, wiki, showcase): landed on dev, [#112](https://github.com/zakpruitt/colony/pull/112) | 109, 110 |
| 112 | [The roster](112-the-roster/spec.md) (new classes are lucky finds: a cache may hold a class's artifact, its hero then waits at camp until its request is paid; one a class; choose the four who go down; the bench earns nothing; save 12): landed on dev, [#113](https://github.com/zakpruitt/colony/pull/113) | 109, 110, 111 |
| 113 | [The party changes on screen](113-the-party-changes-on-screen/spec.md) (the world, frames, hero windows, tally and journal follow a swap; a benched hero's window; a class drawn as the one it looks like): landed on dev, [#115](https://github.com/zakpruitt/colony/pull/115) | 112 |
| 114 | [The Heroes tab at camp](114-the-heroes-tab-at-camp/spec.md) (a second tab in the Camp window: the four, the bench, a swap in two clicks, the heroes waiting with their requests; help, wiki, showcase): landed on dev, [#116](https://github.com/zakpruitt/colony/pull/116) | 112, 113 |
| 115 | [Summoned allies in the simulation](115-summoned-allies-in-the-simulation/spec.md) (an ability effect that brings a short-lived fighter onto the heroes' side, as data, with a lifetime and a cap; for the Ranger, Tinker and Witch Doctor): landed on dev, [#111](https://github.com/zakpruitt/colony/pull/111) | 110 |
| 116 | [Summoned allies on screen](116-summoned-allies-on-screen/spec.md) (a placeholder creature with its puffs and moves; its numbers and tally lines credited to its summoner): landed on dev, [#114](https://github.com/zakpruitt/colony/pull/114) | 113, 115 |
| 117 | [The Ranger](117-the-ranger/spec.md) (the first class found by luck: a Ranger's Whistle in a cache, 300 gold and 40 Glowcaps; Beastcaller, Marksman and Trapper, 15 abilities with pictures, beasts as summons; drawn as the Rogue): landed (#117) | 112, 113, 114, 115, 116 |
| 118 | [The Bard](118-the-bard/spec.md) (a Bard's Lute, 500 gold and 25 clay; Valor, Lullaby and Ballad, 15 songs with pictures, no summons; drawn as the Cleric): landed (#118) | 112, 113, 114, 117 |
| 119 | [The Tinker](119-the-tinker/spec.md) (a Tinker's Wrench, 800 gold and 30 old bones; Turrets, Demolition and Gadgets, 15 abilities with pictures, turrets, a decoy and a clockwork guard as summons; drawn as the Knight): landed (#119) | 112, 113, 114, 115, 116, 118 |
| 120 | [The Witch Doctor](120-the-witch-doctor/spec.md) (the rarest find, a Witch Doctor's Mask, 1200 gold and 25 embers; a healer in the Cleric's place, about 10% under it; Hexer, Totems and Spirits, 15 abilities with pictures, totems as summons; drawn as the Mage): landed (#120) | 112, 113, 114, 115, 116, 119 |

Zak then chose (2026-11-27) more classes over splitting a class, heroes got by recruiting at camp
(every new class a lucky find: an artifact in a cache, then a request to pay),
and four classes to come, each with three paths of five: the Ranger, the Bard, the Tinker and the
Witch Doctor. 112 to 116 are the engine they need; each class is its own later spec. 112 to 114 and
116 touch files 109 to 111 hold, so they start after 111 lands; 115 needs only 110.

### Deepglow (2026-11-30 on)

Zak chose a new look from browser mock-ups (the class sheet, the world sheet, the ability sheet): black
figures with one bright colour each, monsters black with light tinted to their area, very dark caves,
bright effects. This round brings it into the game and removes the old sprites, palette and outline rule.
The format, the colours as data and the light land first, in that order; then heroes, monsters, the world
and the windows can run side by side. Each lane deletes the art it replaces, so `dev` looks mixed until
the round ends. His decisions that day: the class materials are in, the knight has no shield, guardians
are lit by their area's light like every monster (no gold, no ember), monsters move by code written for
each one, and each class keeps four abilities (the ability sheet's) with a tree for each: that last one
changes the game's systems and is its own round, to be designed with him before any ability art lands.

| Spec | Status | Depends on |
|---|---|---|
| 121 | [Deepglow sheets](121-deepglow-sheets/spec.md) (a second colour list, `.px` files that name their own colours, no outline, free monster sizes; no sprite changes): landed on dev, [#123](https://github.com/zakpruitt/colony/pull/123) | 002, 007 |
| 122 | [Deepglow colours the game can ask for](122-deepglow-colours/spec.md) (one reader of the colour list: a class's three colours, an area's light, ramp and flora; nothing on screen changes): landed on dev, [#124](https://github.com/zakpruitt/colony/pull/124), provisional | 121 |
| 123 | [The Deepglow glow](123-deepglow-glow/spec.md) (a blurred picture of what glows, added over the world: effects now, each Deepglow character as its sheet lands; darker caves and the rim light come with the first heroes): landed on dev, [#126](https://github.com/zakpruitt/colony/pull/126), provisional | 121 |
| 130 | [The eight heroes in Deepglow](130-the-eight-heroes-in-deepglow/spec.md) (the approved figures as sheets, each class drawn as itself, the old four gone; the rig draws parts in file order and carries a cape, a pet and a drone): landed on dev, [#129](https://github.com/zakpruitt/colony/pull/129), provisional | 121, 123 |
| 131 | [The rim light on a Deepglow hero](131-the-rim-light/spec.md) (each figure's outline lifted in its class colour, top edges in the cave's light, made once per class and area; the frame pictures get it too): landed on dev, [#130](https://github.com/zakpruitt/colony/pull/130), provisional | 130 |
| 142 | [Caves in their area's colours](142-caves-in-their-areas-colours/spec.md) (the four earth sheets in each area's cave colours, the back wall lighter than the rock; one dark everywhere, lamplight and glow in the area's light): landed on dev, [#144](https://github.com/zakpruitt/colony/pull/144), provisional | 121, 122, 131 |
| 145 | [Soft light](145-soft-light/spec.md) (a pool thins out along a smooth curve in fine dither, no rings; the floor's crust and the walls' faces take half a lamp's light): landed on dev, [#146](https://github.com/zakpruitt/colony/pull/146), provisional | 142 |
| 132 | [Trailing cloth on the heroes](132-trailing-cloth/spec.md) (a ribbon of its colour behind each hero, a short chain that lags and waves): landed on dev, [#131](https://github.com/zakpruitt/colony/pull/131), provisional | 131 |
| 133 | [The moving materials of the eight classes](133-moving-materials/spec.md) (molten, starlight, blood, gilt, leaf, sound, data, spirit smoke, on a hero's lit pixels and its ribbon): landed on dev, [#132](https://github.com/zakpruitt/colony/pull/132), provisional | 132 |
| 134 | [Blinking eyes, the Tinker's drone and its lamp](134-blinks-and-the-drone/spec.md) (the art tool records where eyes are; heroes blink; the drone hovers on its own with spinning blades): landed on dev, [#133](https://github.com/zakpruitt/colony/pull/133), provisional | 133 |
| 135 | [Each class's idle sparks](135-idle-sparks/spec.md) (glints, stars, motes, notes, spirits, fireflies, as the sheet has them; a few pixels each, no node per piece): landed on dev, [#135](https://github.com/zakpruitt/colony/pull/135), provisional | 134 |
| 144 | [Monsters that move by their own script](144-monsters-that-move-by-their-own-script/spec.md) (drawn frames, a script a monster on the mock-up's clock, bits and pieces, the rim and the blink, nothing shown in an unseen room; the slime and the cave bat as drawn; all seventeen sheets and the notes on their moves are in its folder): landed on dev, [#145](https://github.com/zakpruitt/colony/pull/145), provisional | 121, 123, 130, 131, 134 |
| 148 | [The rest of Mossy Hollow's monsters](148-the-rest-of-mossy-hollows-monsters/spec.md) (the spider on its thread, the goblin and the Slime King move by their own scripts in Deepglow): landed on dev, [#149](https://github.com/zakpruitt/colony/pull/149), provisional | 144 |
| 150 | [The Claypits' monsters](150-the-claypits-monsters/spec.md) (the mud golem, the clay hound with its three drawn frames, the two-headed ogre and the Clay Colossus move by their own scripts in Deepglow): landed ([#152](https://github.com/zakpruitt/colony/pull/152)) | 144, 148 |
| 154 | [Ember Deep's monsters](154-ember-deeps-monsters/spec.md) (the fire imp, the crystal beetle, the deep horror and the Deep Maw on their own scripts): landed ([#155](https://github.com/zakpruitt/colony/pull/155)) | 144, 148, 150 |
| 157 | [The Old Crypt's monsters](157-the-old-crypts-monsters/spec.md) (the skeleton, the ghoul, the wraith and the Bone Lord on their own scripts; after it every monster is a Deepglow figure): landed ([#159](https://github.com/zakpruitt/colony/pull/159)) | 144, 148, 150, 154 |
| then | The other eight monsters, an area a lane (the Old Crypt, Ember Deep), each a sheet and a script; then the old body plans go: to write | 144 |
| then | Tiles and backdrops; props, camp and quest objects; loot and hit effects; the HUD and windows: to write | the heroes |
| last | The master palette, the outline rule and every old sheet go; the style bible and the wiki's sprites follow: to write | all of them |

### Four abilities, a tree each (2026-11-30 on)

Zak asked the same day for each class to keep only the four abilities of the ability sheet, and for the
talent tree to become a small tree of augments under each ability, "kinda like diablo": every augment
makes its ability visibly do more (more beams, an explosion), none is a plain number. Points come from
levels alone (one a level; 23 nodes, full at level 24), then paragon. Paths, ranks by use, the 120
abilities and the twelve summons the sheet does not show are deleted; no save is carried over. The
mechanism lands first, used by nothing (124, 125). Then a hero learns to live by either system (126),
so each class moves over in its own lane, deleting its own paths and old abilities as it goes, and the
old system is removed when the last class has left it. One lane that switched all eight at once would
have had to move about fifty test files in one pull request. The classes with summons go first (the
Ranger, the Tinker, the Witch Doctor): their summons fight with abilities borrowed from other classes'
trees, which those classes cannot delete while they are borrowed.

| Spec | Status | Depends on |
|---|---|---|
| 124 | [Abilities with augments, in the simulation](124-abilities-with-augments/spec.md) (an augment adds effects or widens; a class's four abilities; a point a level; used by nothing yet): landed on dev, [#122](https://github.com/zakpruitt/colony/pull/122) | 050, 051, 109 |
| 125 | [Effects that land later, repeat, or stay on the floor](125-effects-that-come-later/spec.md) (a delay, a repeat and a place on the floor for any effect, with events for the view; used by nothing yet): landed on dev, [#125](https://github.com/zakpruitt/colony/pull/125), provisional | 124 |
| 126 | [A hero with four abilities](126-a-hero-with-four-abilities/spec.md) (a hero of a class that lists abilities fights with them, takes a node a level, then paragon; a class with paths is as it was): landed on dev, [#127](https://github.com/zakpruitt/colony/pull/127), provisional | 124, 125 |
| 127 | [The four trees in the hero window](127-four-trees-in-the-hero-window/spec.md) (four columns, an ability at the head of each and its five augments under it, two clicks to learn; a class with paths keeps its tab): landed on dev, [#128](https://github.com/zakpruitt/colony/pull/128), provisional | 126 |
| 128 | [Later effects, seen](128-later-effects-seen/spec.md) (a mark on the floor while a patch lasts and a burst at each landing, in the class's colour; the plain version every ability gets): landed on dev, [#134](https://github.com/zakpruitt/colony/pull/134), provisional | 122, 123, 125 |
| 129 | [The Ranger moves over](129-the-ranger-moves-over/spec.md) (Longshot, Skyward Volley, Pounce, Thornsnare and their 20 augments; its paths, 15 abilities and four beasts deleted; the showcase, help and wiki for a class with trees): landed on dev, [#136](https://github.com/zakpruitt/colony/pull/136), provisional | 126, 127, 128 |
| 136 | [The Tinker moves over](136-the-tinker-moves-over/spec.md) (Gadget Lob, Sentry, Scan Beam, Arc Welder, five augments each; its paths and machines go): landed, [#137](https://github.com/zakpruitt/colony/pull/137) | 129 |
| 137 | [The Witch Doctor moves over](137-the-witch-doctor-moves-over/spec.md) (Hex Swarm, Pinprick, Soul Siphon, Big Juju, five augments each; a support that is half fighter, no longer a healer by role (Zak, 2026-12-01); its paths and totems go, so no class summons): landed, [#139](https://github.com/zakpruitt/colony/pull/139) | 136 |
| 138 | [The Bard moves over](138-the-bard-moves-over/spec.md) (Ballad, Crescendo, Earworm, Bassline, five augments each; its party buffs live in the augments): landed, [#138](https://github.com/zakpruitt/colony/pull/138) | 136 |
| 139 | [The starters move over](139-the-starters-move-over/spec.md) (Knight, Rogue, Mage and Cleric together, since the shared tests hold the four as one; 16 abilities and 80 augments; no class has a path after it; drawn with what exists): landed, [#140](https://github.com/zakpruitt/colony/pull/140) | 137, 138 |
| 140 | [The path system goes](140-the-path-system-goes/spec.md) (paths, ranks, `TalentTreeDef`, the path views; save 13 with no steps before it): landed, [#141](https://github.com/zakpruitt/colony/pull/141) | 139 |
| 141 | [The summon system goes](141-the-summon-system-goes/spec.md) (no ability summons since 137; the beast, turret and drone will be drawn, not fighters): landed, [#142](https://github.com/zakpruitt/colony/pull/142) | 140 |
| 143 | [A drawer for each class's abilities](143-a-drawer-for-each-class/spec.md) (one drawer a class, drawing acts and sparks in the class's colours beside the effects layer; a taken ability is drawn by nothing else; Cinder Cleave as the sheet has it): landed on dev, [#143](https://github.com/zakpruitt/colony/pull/143), provisional | 122, 123, 128, 139 |
| 146 | [The Knight's abilities, drawn](146-the-knights-abilities-drawn/spec.md) (Skyfall's columns and cracked floor, Ember Guard's wall of heat, Whirl of Coals' ring of fire, and a look for each later landing their augments add): landed on dev, [#147](https://github.com/zakpruitt/colony/pull/147), provisional | 143 |
| 147 | [The Ranger's abilities, drawn](147-the-rangers-abilities-drawn/spec.md) (Longshot's streak and stuck arrow, Skyward Volley's marks and falling arrows, Pounce's beast streak and claw marks, Thornsnare's vines, and a look for each later landing): landed on dev, [#148](https://github.com/zakpruitt/colony/pull/148), provisional | 143 |
| 149 | [Drawers paint in one go](149-drawers-paint-in-one-go/spec.md) (a class's drawer hands the engine its pixels together, not a command a pixel; nothing on screen changes): withdrawn: measured, the commands were not the cost ([#150](https://github.com/zakpruitt/colony/pull/150) closed) | 143, 146 |
| 151 | [The Rogue's abilities, drawn](151-the-rogues-abilities-drawn/spec.md) (Crossed Fangs' dripping cross, Fan of Knives' five knives, Shadowstep's smoke and stab from behind, Red Thread's line, and a look for each later landing): landed ([#151](https://github.com/zakpruitt/colony/pull/151)) | 143, 146, 147 |
| 152 | [Hits in Deepglow](152-hits-in-deepglow/spec.md) (a hit's sparks in the striker's colours, no white square over a drawn ability, heals in the healer's colours, bursts in the area's, and a status that keeps a dark figure dark): landed ([#153](https://github.com/zakpruitt/colony/pull/153)) | 143, 144, 148 |
| 155 | [A figure stays dark](155-a-figure-stays-dark/spec.md) (a wind-up glows in the figure's own colour and a hit's flash whitens only its lit pixels, so a dark figure is never washed solid): landed ([#154](https://github.com/zakpruitt/colony/pull/154)) | 152 |
| 153 | [The Mage's abilities, drawn](153-the-mages-abilities-drawn/spec.md) (Star Lance's beam and four-pointed flash, Comet Fall's marked comet and crater, Orbit Darts' circling stars, Eventide Rift's rings and cross, and a look for each later landing): landed ([#156](https://github.com/zakpruitt/colony/pull/156)) | 143, 146, 147, 151 |
| 156 | [The Tinker's abilities, drawn](156-the-tinkers-abilities-drawn/spec.md) (Gadget Lob's square burst, Sentry's turret and brackets, Scan Beam's sweep and filling bar, Arc Welder's held arc, and a look for each later landing): landed ([#157](https://github.com/zakpruitt/colony/pull/157)) | 143, 151, 152 |
| 158 | [The Cleric's abilities, drawn](158-the-clerics-abilities-drawn/spec.md) (Judgment's rings and column, Mend's rings passing down, Consecrate's gold strip, Sunburst's disc and rays, and a look for each later landing): landed ([#158](https://github.com/zakpruitt/colony/pull/158)) | 143, 151, 153 |
| 159 | [A shield in Deepglow](159-a-shield-in-deepglow/spec.md) (the cyan box round a shielded fighter becomes a thin dome in its own colours that wears away and breaks): landed ([#160](https://github.com/zakpruitt/colony/pull/160)) | 152, 155 |
| 160 | [One landing book for the drawers](160-one-landing-book/spec.md) (the six drawers' copies of the landing bookkeeping become one class with one rule; the Ranger and the Rogue gain it): landed ([#162](https://github.com/zakpruitt/colony/pull/162)) | 146, 147, 151, 153, 156, 158 |
| 161 | [The old monster rig goes](161-the-old-monster-rig-goes/spec.md) (the four body plans and the path for a monster with no script are removed; a monster must have a script): landed ([#161](https://github.com/zakpruitt/colony/pull/161)) | 157 |
| 162 | [The Bard's abilities, drawn](162-the-bards-abilities-drawn/spec.md) (Ballad's arcs, Crescendo's three waves and burst, Earworm's staff of wavy lines and dancing notes, Bassline's racing bars, and a look for each later landing): landed ([#164](https://github.com/zakpruitt/colony/pull/164)) | 143, 158, 160 |
| 163 | [The Witch Doctor's abilities, drawn](163-the-witch-doctors-abilities-drawn/spec.md) (Hex Swarm's spirits and curse ring, Pinprick's doll and pins, Soul Siphon's coil of smoke, Big Juju's skull, and a look for each later landing; the tests that needed an undrawn ability use a stand-in): landed ([#167](https://github.com/zakpruitt/colony/pull/167)) | 143, 160, 162 |
| 164 | [The quest props in Deepglow](164-quest-props-in-deepglow/spec.md) (chest, door, rune stone, tripwire, wanderer and their dressing as dark shapes in the area's light, gold only where there is something to gain; the mock-up's props, camp and resource icons pulled into `sheet/`): landed ([#163](https://github.com/zakpruitt/colony/pull/163)) | 142, 144 |
| 165 | [The side paths' gates, caches and doorways in Deepglow](165-side-paths-in-deepglow/spec.md) (the locked gate, rubble and rune seal from the mock-up, the hidden crack, cache and doorway designed by the lane, all in the area's light): landed ([#166](https://github.com/zakpruitt/colony/pull/166)) | 164 |
| 166 | [The caves' things in Deepglow](166-the-caves-things-in-deepglow/spec.md) (the 22 ambience sheets, torches, motes and lights redrawn by the lane in Deepglow: dark shapes, the area's light on their edges, flora glow, gold only on gold; the cave's campfire in ember): landed ([#168](https://github.com/zakpruitt/colony/pull/168)) | 142, 145, 165 |
| 167 | [The camp in Deepglow](167-the-camp-in-deepglow/spec.md) (a rest shows the mock-up's dark tent with a gold pennant behind an ember fire, sparks rising, puffs in Deepglow colours): landed ([#170](https://github.com/zakpruitt/colony/pull/170)) | 166 |
| 168 | [Loot and quest moments in Deepglow](168-loot-and-quest-moments-in-deepglow/spec.md) (a gold coin, resource icons in their areas' light, the quests' dust, flares and sparks in Deepglow colours; coins leave a kill in its light): landed ([#169](https://github.com/zakpruitt/colony/pull/169)) | 152, 164 |
| 169 | [Statuses in Deepglow, and a shield that follows its wearer](169-statuses-in-deepglow/spec.md) (burning, bleeding, chilled and mending in Deepglow colours on lit pixels only; one HitColours; the dome follows a lunge): landed ([#165](https://github.com/zakpruitt/colony/pull/165)) | 152, 155, 159, 161 |
| 170 | [Monster scripts own their walk, share their helpers, and show in portraits](170-monster-scripts-own-their-walk/spec.md) (`MonsterMoves.hop()` replaces the `head` part read; `rect` and `on_body` shared; the area map, milestones and gallery draw a script's pieces at rest). Shares `character_sprite.gd` with 169: not at the same time: landed ([#171](https://github.com/zakpruitt/colony/pull/171)) | 144, 157, 161 |
| 171 | [Follow-ups from the reviews of 164 to 168](171-review-follow-ups/spec.md) (a gate's opener stands clear of its bars, the wanderer's sparkles in Deepglow, glint tones forgotten, a rest that builds no colour a frame, 168's tests tightened, a look at the shorter gates, the style bible's doorway): landed ([#172](https://github.com/zakpruitt/colony/pull/172)) | 164, 165, 166, 167, 168 |
| 172 | [A stunned monster comes to rest](172-a-stunned-monster-comes-to-rest/spec.md) (a stun eases a monster to its rest pose with its pieces, not frozen in mid-air; heroes as before): landed ([#173](https://github.com/zakpruitt/colony/pull/173)) | 144, 161, 169, 170 |
| 173 | [The party waits short of a gate being opened](173-the-party-waits-short-of-a-gate/spec.md) (whoever is not opening a gate waits behind the opener, not on the gate; view only): landed ([#174](https://github.com/zakpruitt/colony/pull/174)) | 165, 171 |
| 174 | [The old spell effects go](174-the-old-spell-effects-go/spec.md) (the effects that drew abilities before the class drawers are deleted; the wanderer's heal light becomes Deepglow): landed ([#176](https://github.com/zakpruitt/colony/pull/176)) | 143, 163, 171 |
| 175 | [The class drawers share their helpers](175-drawers-share-their-helpers/spec.md) (the helpers eight drawers copied get one home each; nothing on screen changes): landed ([#175](https://github.com/zakpruitt/colony/pull/175)) | 143, 163 |
| 176 | [A blow's marks play out through a stun](176-a-blows-marks-play-out-through-a-stun/spec.md) (a monster stunned just after its blow no longer keeps the blow's marks frozen in the air): landed ([#177](https://github.com/zakpruitt/colony/pull/177)) | 170, 172 |
| 177 | [The UI's theme in Deepglow](177-the-ui-theme-in-deepglow/spec.md) (the UI's colours as one list; panels, buttons, key caps, markers, bars, tooltips and tabs as the world sheet's mock-up has them): landed ([#178](https://github.com/zakpruitt/colony/pull/178)) | 058, 062, 122 |
| 178 | [The frame of the screen in Deepglow](178-the-frame-of-the-screen-in-deepglow/spec.md) (hero frames in their class's colour, gold for gain, states said in words and blinking, not colour): landed ([#179](https://github.com/zakpruitt/colony/pull/179)) | 062, 063, 177 |
| 179 | [The windows in Deepglow](179-the-windows-in-deepglow/spec.md) (talent nodes, tooltips, the camp, the map, the tally and the rest in the UI's colours): landed ([#180](https://github.com/zakpruitt/colony/pull/180)) | 059, 060, 061, 177 |
| 180 | [The old palette leaves the game](180-the-old-palette-leaves-the-game/spec.md) (the world's numbers, banners and callouts in Deepglow colours; `Palette` and the old names deleted): landed ([#181](https://github.com/zakpruitt/colony/pull/181)) |
| 181 | [Clean-up after the UI round](181-clean-up-after-the-ui-round/spec.md) (dead code, one copy of each helper; nothing the game does changes): landed ([#183](https://github.com/zakpruitt/colony/pull/183)) |
| 182 | [The style bible and the wiki made true](182-the-style-bible-and-wiki-made-true/spec.md) (docs only: Deepglow first, dead rules deleted, the wiki's colours and numbers checked): landed ([#182](https://github.com/zakpruitt/colony/pull/182)) |
| 183 | [The wiki shows the game moving](183-the-wiki-shows-the-game-moving/spec.md) (every picture retaken from today's game; looping clips of each class, ability, monster and moment, recorded from the game): landed ([#184](https://github.com/zakpruitt/colony/pull/184)) |
| 184 | [Pictures and icons in Deepglow](184-pictures-and-icons-in-deepglow/spec.md) (talent, upgrade, paragon, skill and artifact pictures, the button, status and hud icons, redrawn as dark shapes lit by one colour): landed ([#186](https://github.com/zakpruitt/colony/pull/186)) |
| 185 | [The last old art in the world](185-the-last-old-art-in-the-world/spec.md) (the ladder, the surface, the XP mote, the spark, a stun's stars, mending motes): landed ([#185](https://github.com/zakpruitt/colony/pull/185)) |
| 186 | [The tests run in half the time](186-the-tests-run-in-half-the-time/spec.md) (measure where the suite's 20 minutes go, then cut them at least in half without losing a test): landed ([#187](https://github.com/zakpruitt/colony/pull/187)) |
| 187 | [The master palette leaves](187-the-master-palette-leaves/spec.md) (the fonts become Deepglow sheets, `palette.txt` and the old lint go, the mended wanderer's light is the mender's): landed ([#188](https://github.com/zakpruitt/colony/pull/188)) |
| then | Each other class's four abilities in its drawer, a class a lane (one starter class at a time: they share `test_139`); what a hit leaves on its target; the beast, turret and drone: to write | 143 |
| last | The old spell kinds, the three old class files and the plain later look go; help, wiki, showcase: to write | all eight |

### Room to grow (2026-12-08 on)

With the game wholly in Deepglow, Zak read the `harness` step's list of scripts near a cap (18 of
them at 19 or 20 public methods, six files past 800 lines) as the code reaching the end of what
can be added to it, and asked for it to be optimized and restructured: idiomatic, easy to extend,
efficient and simple. The lead surveyed `dev` at `1e9ab75` (the caps, functions with the same body,
and a minute of his level-60 save profiled frame by frame) and chose the work below. Every spec
changes nothing the game does, keeps state hashes and saves as they are, is provisional, lands on
`dev` only and waits for his playtest. One lane that changes `game/` or `sim/` runs at a time.

What the survey found, largest first: the eight class drawers copy one another's plumbing and each
has its own base for a look (188); `Simulation`, `Expedition`, `Hero` and `Battle` are full, so no
command or question can be added to the simulation (189, 190); eleven monster scripts copy their
helpers (191); a still frame costs about 2.2 ms of script, most of it in `World.sync`, the `Hud`
and the ribbons' and the ambience's drawing (192 measures, 193 cuts); and `World`, `CharacterSprite`, `Hud`,
`StageList`, `QuestProps` and the tally's and hero's windows are at a cap with more than one job
each (194 on).

| Spec | Status | Depends on |
|---|---|---|
| 188 | [One look, and one drawer's worth of plumbing](188-one-look-one-drawer/spec.md) (one `AbilityLook` base for the 32 looks, the drawers' copied plumbing and helpers in one place, room under the caps; the folder from 12,956 lines to 11,734): landed ([#190](https://github.com/zakpruitt/colony/pull/190)) | 143, 160, 175 |
| 189 | [Room in the simulation: commands by their part, and one job a class](189-room-in-the-simulation/spec.md) (the camp's and training's commands as fields of `Simulation` like `Roster`, areas answer for themselves, `Paragon` and `BattleAim`; `Simulation`, `Hero` and `Battle` at 14 public methods or fewer): landed ([#191](https://github.com/zakpruitt/colony/pull/191); `Simulation` 20 public methods to 11, `Hero` 19 to 14, `Battle` 19 to 13) | 078, 112, 188 |
| 190 | [Room in `Expedition`: the chambers and the work are their own](190-room-in-expedition/spec.md) (`Expedition.chambers` and `Expedition.work`; the loop at 13 public methods and 750 lines or fewer): landed ([#192](https://github.com/zakpruitt/colony/pull/192); `Expedition` 19 public methods to 12, 882 lines to 746) | 078, 104, 189 |
| 191 | [Monster scripts share what they copy](191-monster-scripts-share-what-they-copy/spec.md) (`_mock` in eleven scripts and the smaller groups get one home each; about 212 copied lines): landed ([#194](https://github.com/zakpruitt/colony/pull/194)) | 170 |
| 192 | [The frame's cost, measured by one command](192-the-frames-cost-measured/spec.md) (`python tools/dev.py perf`: where a frame's script time goes, by part, step and event, and the slow frames; tools only): landed ([#189](https://github.com/zakpruitt/colony/pull/189)) | 075, 076, 080 |
| 193 | [No frame stalls as a fight begins or a monster dies](193-no-frame-stalls-on-a-fight/spec.md) (frames of 17 to 38 ms of script on the level-60 save: find what they work out, and work it out once or ahead): landed ([#193](https://github.com/zakpruitt/colony/pull/193); the events step's worst 31.4 ms to 1.9, the `HIT` listener's 9.1 to 2.5, at speed 1) | 188, 192 |
| 194 | [A still frame costs less](194-a-still-frame-costs-less/spec.md) (the stage list, the goals, the journal, a closed shop and the cave's decoration work only on a change; `script_ms` down 30%): landed ([#195](https://github.com/zakpruitt/colony/pull/195); script a frame 4.15 ms to 2.92 at speed 1, the frame's update down 56%) | 192, 193 |
| 195 | [A stage is built ahead, not in one frame](195-a-stage-is-built-ahead/spec.md) (`World.sync` is 50 to 102 ms as the stage changes at speed 4; the build and its listeners are spread over the frames before it can be seen): landed ([#198](https://github.com/zakpruitt/colony/pull/198); the stage-change step 93 to 103 ms down to 5 to 9 at speed 4, average within about 1%; a wipe to another stage and a target changed close to the way on still finish the build in one frame) | 192, 193 |
| 196 | [Room in the props: a prop answers for itself](196-room-in-the-props/spec.md) (`QuestProps` 20 public methods and `SideProps` 19 to 9 each): landed ([#196](https://github.com/zakpruitt/colony/pull/196)) | 191 |
| 197 | [Room in the two fullest windows](197-room-in-the-two-fullest-windows/spec.md) (the hero window and the Tally, 19 public methods each to 13; one `UiChoice` for pages, measures and spans): landed ([#197](https://github.com/zakpruitt/colony/pull/197); the hero window 19 to 9 public methods, the Tally 19 to 8) | 196 |
| 198 | [A kill's frame fits](198-a-kills-frame-fits/spec.md) (the busiest frames of a fight, at the one pace: an event reaches only who hears its kind, and what is worked out once an event is worked out once a frame): landed ([#203](https://github.com/zakpruitt/colony/pull/203); listeners hear only their kinds through `World.listeners`, a showing number's box and arc kept; about 1 to 2 ms off a busy frame, but R5 not met: frames with events over 12 ms 14 against 15 on dev, the rest mostly the ~130 effect nodes a kill makes) | 200, 202 |
| 199 | [Room in the frame](199-room-in-the-frame/spec.md) (`HeroFrameView` and `StageList`, 20 public methods each to 13: what a frame shows, the list's scroll and its geometry as classes of their own): landed ([#199](https://github.com/zakpruitt/colony/pull/199); the hero frame 20 to 9 public methods, the stage list 20 to 11; five answers of the list are pinned by no test: the up-arrow's place and its direction when the party's row is the top one, the scroll's easing rate, the snap threshold, the diamond's box) | 194, 197 |
| 200 | [One pace](200-one-pace/spec.md) (no speed button: the game runs at one pace, 1.5 times the old 1x, open or closed, and every time shown is by the wall clock): landed ([#201](https://github.com/zakpruitt/colony/pull/201); 54,000 ticks an hour to the tick; on the level-60 save 1.80 ms of script a frame, no frame over 12 ms in 120 s. Left for later: at the pace 13% of blows find no room for their number, and four heroes levelling together write LEVEL UP over each other, as on dev before) | 032, 195 |
| 201 | [Loose ends of the room round](201-loose-ends-of-the-room-round/spec.md) (tests end a fight one way, a read of a chamber is a read, an expedition follows its own areas, the stage list's five unheld answers held): landed ([#200](https://github.com/zakpruitt/colony/pull/200); a 20-minute run equal to dev's on three seeds) | 190, 199 |
| 202 | [Room in the world](202-room-in-the-world/spec.md) (`world.gd` 993 lines of 1000 to 800, `character_sprite.gd` 977 lines and 20 public methods to 780 and 14: the cast, the bolts, a sprite's looks and seat as classes of their own): landed ([#202](https://github.com/zakpruitt/colony/pull/202); world.gd 646 lines and 12 public methods, character_sprite.gd 771 and 12; on the level-60 save script a frame -1.4%, no step over 2% dearer, the worst frame within its 18 to 29 ms spread between runs of either build) | 195, 200 |

### The UI pass (2026-12-14 on)

Zak played `dev`, found the world finished and the UI a first pass, and asked for the whole
interface to be made sleeker: calm, readable, part of Deepglow, lively without slowing play. The
lead's critique, direction and mock-up are in `203-the-pieces-made-calm/` (`direction.md`,
`mock/ui-direction.html`). The shared pieces and motion come first, then the frame of the screen,
then the windows a few at a time. Every spec is provisional, lands on `dev` only and waits for his
playtest. Shots of every screen before the pass are in `.shots/before/` on the lead's machine.

| Spec | Status | Depends on |
|---|---|---|
| 203 | [The UI's pieces, made calm](203-the-pieces-made-calm/spec.md) (a plain plate and a lifted window; a button's five looks, gold only for what it offers; quiet buttons; hover ease and press; still bars that glint; a tooltip that fades in): landed ([#205](https://github.com/zakpruitt/colony/pull/205); script time a frame 1.87 ms on dev, 1.81 ms after, quiet machine), provisional | 177, 178, 179 |
| 204 | [Windows that stand off the world and ease open](204-windows-that-stand-off-the-world/spec.md) (the title bar a name, a key and a close; the front window told apart; open in 0.12 s and close in 0.08 s): landed ([#206](https://github.com/zakpruitt/colony/pull/206)), provisional | 203 |
| 205 | [Words that find room](205-words-that-find-room/spec.md) (blows that land together join into one number, a number with no room joins instead of vanishing, `LEVEL UP` lines stack): landed ([#204](https://github.com/zakpruitt/colony/pull/204); blows shown in no number 12% to 2.8% in a crowded fight at Mossy Hollow 24, 5.2% to 1.5% on the level-60 save as it stands), provisional | 010, 193, 198, 200 |
| 206 | [The frame's left side](206-the-frames-left-side/spec.md) (one 6-pixel margin; the place plate in two rows with the countdown as its foot; goals as rows parted by hairlines, which move instead of jumping): landed ([#208](https://github.com/zakpruitt/colony/pull/208)), provisional | 203 |
| 207 | [The frame's right side](207-the-frames-right-side/spec.md) (the purse on one line with counts that roll; the stage list a spine with ticks, no heading, rows of 20, as wide as its names): landed ([#210](https://github.com/zakpruitt/colony/pull/210)), provisional | 203, 206 |
| 208 | [The frame's foot](208-the-frames-foot/spec.md) (a hero's health a thin line that trails with the number under it, a level shown on its frame, frames drawn only on a change; the button bar one plate of quiet buttons; a plain ticker): landed ([#207](https://github.com/zakpruitt/colony/pull/207)), provisional | 203 |
| 209 | [The frame's middle](209-the-frames-middle/spec.md) (a guardian's bar thin with its number beside it, arriving and leaving with a short ease; the catch-up plate and the defeat note plain): landed ([#212](https://github.com/zakpruitt/colony/pull/212)), provisional | 203, 206 |
| 210 | [Where windows open](210-where-windows-open/spec.md) (a first place clear of the place plate, the goals and the foot; hero windows opened together each show a title; a chosen place kept): landed ([#215](https://github.com/zakpruitt/colony/pull/215)), provisional | 204, 206 |
| 211 | [The hero's window](211-the-heros-window/spec.md) (one header, no hint line, points to spend at the normal size, trees without boxes and with room, a buy that is felt): landed ([#211](https://github.com/zakpruitt/colony/pull/211)), provisional | 204, 208 |
| 212 | [The Camp](212-the-camp/spec.md) (an upgrade one calm row whose price is gold only when it can be paid; hero cards plain plates; a buy that glints): landed ([#209](https://github.com/zakpruitt/colony/pull/209)), provisional | 204 |
| 213 | [The map and the tally](213-the-map-and-the-tally/spec.md) (areas as rows, here marked without gold; the tally one row of choices over lines that move): landed ([#213](https://github.com/zakpruitt/colony/pull/213)), provisional | 204 |
| 214 | [The reading windows](214-the-reading-windows/spec.md) (journal, orders, help and the away report in three voices, sized to what they hold; the report counts its gains up): landed ([#214](https://github.com/zakpruitt/colony/pull/214)), provisional | 204 |
| 215 | [The moments](215-the-moments/spec.md) (a gain marked by light and a few sparks, a banner as a plate that arrives as a window does, gold felt at the purse): landed ([#216](https://github.com/zakpruitt/colony/pull/216)), provisional | 203, 207, 208 |
| last | Wiki media, style bible, roadmap, summary: done (2026-12-14) | all |
| 216 | [The talents as icon trees](216-talents-as-icon-trees/spec.md) (each ability a cluster: its icon with its five augments as smaller icons branching from it, lines that light as they are taken, the words on the card): landed ([#217](https://github.com/zakpruitt/colony/pull/217)), provisional | 211 |
| 217 | [Tips that keep up](217-tips-that-keep-up/spec.md) (a tip after 0.12 s, and at once while one is showing): landed ([#218](https://github.com/zakpruitt/colony/pull/218)), provisional | 216 |
| 218 | [A hero's window with room](218-a-heros-window-with-room/spec.md) (three quarters of the room wide, centred; larger icons and wider clusters on the Talents page): landed ([#219](https://github.com/zakpruitt/colony/pull/219)), provisional | 216 |
| 219 | [One page for the hero](219-one-page-for-the-hero/spec.md) (two tabs, Hero and Talents; stats and skills side by side on Hero): landed ([#220](https://github.com/zakpruitt/colony/pull/220)), provisional | 218 |
| 220 | [Talents that scroll](220-talents-that-scroll/spec.md) (more room between ranks, the page scrolls; paragon centred at the foot; Shift puts in ten; a double click learns): landed ([#221](https://github.com/zakpruitt/colony/pull/221)), provisional | 219 |

### The economy pass (2026-12-15 on)

Zak asked for a progression and economy pass (every curve quick at first and slow to finish,
upgrades above the heroes, a long but reachable end) and then cosmetics as the endgame's sink. The
lead's audit (headless runs of 60 real hours on three seeds) found all four areas open in 33
minutes, rewards that never grow with the stage, levels without end and millions of gold with
nothing to buy; Zak approved the plan on 2026-12-15: about 300 hours to max everything, a level cap
of 100, gold the only currency for cosmetics, old saves kept loading. The targets and each spec's
measured numbers are in `docs/balance.md` (from 221 on). Every spec is provisional, lands on `dev`
only and waits for his playtest. One lane that changes `sim/` runs at a time.

| Spec | Status | Depends on |
|---|---|---|
| 221 | [The economy, measured by one command](221-the-economy-measured/spec.md) (`sim --travel --series`: a party that follows the areas, a row every so often, each milestone in real hours; tools only): landed ([#222](https://github.com/zakpruitt/colony/pull/222)) | 036, 049, 140, 200 |
| 222 | [Curves with a knee](222-curves-with-a-knee/spec.md) (a kill pays by the monster's level, 6% XP and 8% gold a level; a new XP curve; level 100 the last; the fallen earn XP; old saves load): landed ([#223](https://github.com/zakpruitt/colony/pull/223); the tree full at 0.8 h where it was 0.3, level 50 at 8 h where it was 0.6, the four always at one level) | 221 |
| 223 | [The Camp's prices, re-cut](223-camp-prices-recut/spec.md) (30 ranks for the three long upgrades, a resource price with its own growth, a missing resource paid 4 for 1 in another): landed ([#226](https://github.com/zakpruitt/colony/pull/226); no upgrade jams, gold held under an hour's income; the Camp maxed at 10 h until 224's guardians slow income) | 221, 222 |
| 224 | [Guardians that hold the way](224-guardians-that-hold-the-way/spec.md) (the four guardians as walls a party returns to; a beaten party holds until it has grown or ten minutes pass): landed ([#228](https://github.com/zakpruitt/colony/pull/228); areas open at 0.31, 1.79, 4.88 and 13.77 h on three seeds, 21 wipes at most in three hours) | 221, 222, 223 |
| 230 | [A wardrobe in the simulation](230-a-wardrobe-in-the-simulation/spec.md) (cosmetics as data, owned by the colony and worn by class, bought with gold, saved, changing no power; the first sixteen colourways as data): landed ([#224](https://github.com/zakpruitt/colony/pull/224)) | 189 |
| 231 | [Colourways](231-colourways/spec.md) (a worn colourway replaces a class's three colours for its hero: figure, ribbon, sparks, material, abilities, blows and portraits; the UI's class colours stay): landed ([#225](https://github.com/zakpruitt/colony/pull/225); script a frame 1.95 ms as it is, 1.88 with four worn) | 230 |
| 232 | [A Looks page](232-a-looks-page/spec.md) (a third page of a hero's window: the hero large, the cosmetics that fit, trying on, a buy in two steps): landed ([#227](https://github.com/zakpruitt/colony/pull/227); the open page's figure 0.06 ms a frame) | 230, 231 |
| 225 | [The Colony's shelf](225-the-colonys-shelf/spec.md) (a second shelf of upgrades that open as guardians fall and cost gold and every resource: War Banner, Rampart, Trade Post, Deep Lore; a Colony tab at the Camp): landed ([#231](https://github.com/zakpruitt/colony/pull/231); Colony ranks near 22/22/1/9 at 15 h and 32/32/1/16 at 45 h, Ember Deep at 4.64 h, the Deep Maw at 11.11 h) | 221, 222, 223, 224 |
| 233 | [Hats](233-hats/spec.md) (a hat is a small sheet on the crown of a hero's head, in the wearer's colours, any class; four first hats and their rows on the Looks page): landed ([#229](https://github.com/zakpruitt/colony/pull/229); no cost seen with four worn; the Mage's and Cleric's portraits show only a hat's lowest rows) | 230, 231, 232 |
| 234 | [Prism and Neon](234-prism-and-neon/spec.md) (two effects any hero wears over a colourway and under a hat: the colour turning through the wheel, and a brighter line with a sign's flicker; a hat counts over a head): landed ([#230](https://github.com/zakpruitt/colony/pull/230); no cost seen with four worn) | 230 to 233 |
| 235 | [Ability skins](235-ability-skins/spec.md) (one ability in another colour: a skin for each class's first ability; the Looks list scrolls): landed ([#233](https://github.com/zakpruitt/colony/pull/233); no cost seen with six worn) | 230 to 234 |
| 226 | [The bench at work, and provisions](226-the-bench-at-work/spec.md) (three more Colony upgrades: Drill Yard gives the bench a share of XP, Foragers more resources a benched hero, Provisions up to 24 hours away; it takes in what was planned as 228): landed ([#232](https://github.com/zakpruitt/colony/pull/232); the bench 16 or 17 levels under the four at 45 h; script a frame 2.02 ms with a bench of four against 1.92) | 225 |
| 236 | [Character skins](236-character-skins/spec.md) (a skin is another sheet with its class's rig; two placeholder skins reworked from the Knight's and the Mage's; one answer for which sheet a hero wears): landed ([#235](https://github.com/zakpruitt/colony/pull/235); the Warden and the Stargazer; worn cold in a guardian fight 7.1 to 7.9 ms) | 230 to 235 |
| 238 | [A blink counted on its own clock](238-a-blink-counted-on-its-own-clock/spec.md) (test_216's R8 failed three CI runs by one draw; it sets the shared blink clock first): landed ([#234](https://github.com/zakpruitt/colony/pull/234); the test read the clock a sliver after the nodes did, no node drew twice) | 216 |
| 227 | [Area mastery](227-area-mastery/spec.md) (kills in an area raise its mastery, twenty ranks with a knee, each +4% gold and resources there; seen on the Map): landed ([#236](https://github.com/zakpruitt/colony/pull/236); `KILLS` fitted to 75, an area farmed alone at rank 20 in about 30 h; gold an hour 72 to 88% up at 45 h) | 224, 225, 226 |
| 229 | [Fitted to the hours](229-fitted-to-the-hours/spec.md) (numbers only: every milestone brought into its window on three seeds, measured out to 300 hours; nothing left idle): landed ([#237](https://github.com/zakpruitt/colony/pull/237); seven of nine milestones in their windows on every seed; all eight at 100 near 200 h, not 300, and embers unspent: Zak accepted both, an endgame spec to follow) | 221 to 227 |
| 237 | [What a look costs](237-what-a-look-costs/spec.md) (every look priced by hours of income in the fitted economy; the wardrobe outlasts the upgrades; the wiki and roadmap made true): landed ([#242](https://github.com/zakpruitt/colony/pull/242); the 32 looks cost 55.7 million; a player who buys every rank first fills the wardrobe 42 to 57 h after the Colony; the wiki's pictures are retaken after 241) | 229, 230 to 236, 244 |

### Pets (2026-12-16 on)

Zak asked for pets that join the party, do something of their own and are found at random, as rare
drops are in Terraria: three to begin with, none at the start.

| Spec | Status | Depends on |
|---|---|---|
| 239 | [Pets in the simulation](239-pets-in-the-simulation/spec.md) (three pets as data, each a rare drop of one monster and its area's guardian; one goes down with the party and helps in a fight; saved): landed ([#239](https://github.com/zakpruitt/colony/pull/239); each pet's gold over ten real hours within 2% of none's, so its numbers stand; expedition.gd is at its 750-line cap) | 229 |
| 240 | [A pet at the party's heels](240-a-pet-at-the-partys-heels/spec.md) (three small placeholder figures that follow, idle, and are seen to help): landed ([#241](https://github.com/zakpruitt/colony/pull/241); drawn over the heroes, so a ward does not hide one; each help's shot redrawn to read in a fight) | 239 |
| 241 | [Pets at Camp](241-pets-at-camp/spec.md) (a find announced, a Pets tab to choose one, hints at those not found, the away report): landed ([#243](https://github.com/zakpruitt/colony/pull/243); the find's banner, a fourth Camp tab, hints for those not found) | 239, 240 |

### The overnight run of 2026-12-16

Zak approved 229's merge and the three pets, and asked for a night of work on the game and on this
process. What the lead specs alone tonight is provisional, merges into `dev` and waits for his playtest.

| Spec | Status | Depends on |
|---|---|---|
| 242 | The guides (not a spec: built by the lead): `CLAUDE.md`, which every agent loads whole, cut from 39 KB to 11; its lessons moved word for word to `docs/guides/`, one guide a part of the game, and a tool test holds the size: landed | none |
| 243 | [Big numbers that read](243-big-numbers-that-read/spec.md) (a hero's XP in thousands, a Colony price past 999 that fits its row, a journal that cuts no row in half): landed ([#238](https://github.com/zakpruitt/colony/pull/238); provisional; a swap's line that is still too long leaves the payer to the card) | 229 |
| 244 | [Something to burn](244-something-to-burn/spec.md) (numbers only: the Colony's resource prices set where 229 could not put them, so embers are spent and the Colony lasts to its 250 hours): landed ([#240](https://github.com/zakpruitt/colony/pull/240); provisional; the Colony maxed at 287, 271 and 236 h, embers at 100 h from over a million to about half of one; one quiet stretch of about 15 h on seed 1 and 12 h on seed 2, left for 237's looks to fill) | 229, 239, 243 |

### Finds (2026-12-16 on)

Zak said the pets could be a bit stronger, and to go on improving the game where it is weakest. The
lead's reading: after the fourth area opens, near hour 7, nothing new is ever found and no monster is
worth hunting. All of these are provisional, merge into `dev` and wait for his playtest.

| Spec | Status | Depends on |
|---|---|---|
| 245 | [Pets worth taking](245-pets-worth-taking/spec.md) (each pet's help about doubled; gold still within 5% of none's): landed ([#244](https://github.com/zakpruitt/colony/pull/244)) | 239, 241 |
| 246 | [Charms in the simulation](246-charms-in-the-simulation/spec.md) (one rare drop for each ordinary monster; a hero wears one for a trick; found again it ranks up): **taken out on 2026-12-18, to be revisited**; it had landed ([#245](https://github.com/zakpruitt/colony/pull/245); seven or eight charms found in ten hours, gold +1%, no area over 10.2% sooner) | 245 |
| 247 | [Charms worn and seen](247-charms-worn-and-seen/spec.md) (the collection on the Hero page, the find announced, the charm seen at work): **taken out on 2026-12-18 with 246**; it had landed ([#246](https://github.com/zakpruitt/colony/pull/246)) | 246 |
| 248 | [Champions in the simulation](248-champions/spec.md) (one monster in forty is tougher and worth far more): landed ([#247](https://github.com/zakpruitt/colony/pull/247); gold 3 times, XP and the resource 2; the Colony maxed at 257 h on average, all eight at 100 at 214) | 246 |
| 249 | [Champions seen](249-champions-seen/spec.md) (the ring, the crown, the callout, the journal and the away report): landed ([#248](https://github.com/zakpruitt/colony/pull/248)) | 247, 248 |
| 250 | [A refused save is kept](250-a-refused-save-is-kept/spec.md) (the backup is tried before a new game starts, and a refused file is never written over): landed ([#250](https://github.com/zakpruitt/colony/pull/250)) | 014, 140 |

### Camp works (2026-12-20 on)

Zak asked for a deeper Camp with upgrades that are seen: a living camp to look into, benched heroes sent
gathering, a kiln that combines two zone resources, and one great work raised in stages. His decisions are
in each spec. He approved 251, 253 and 255 himself; on 2026-12-20 he then said to carry on to a finished
first version and he would give feedback after, so the rest are provisional: written by the lead from his
decisions, merged into `dev` only, and waiting for his playtest.

| Spec | Status | Depends on |
|---|---|---|
| 251 | [The living camp](251-the-living-camp/spec.md) (the Camp as the big window: a scene under an open sky, the bench at the fire as real figures, the tabs under it; nothing counted changes): landed ([#252](https://github.com/zakpruitt/colony/pull/252)) | 059, 114, 212, 225, 236, 241 |
| 252 | [Upgrades as things in the camp](252-upgrades-as-things/spec.md) (each owned upgrade at its spot in three looks, swelling when a rank is bought): landed (#255), provisional | 251 |
| 253 | [Gathering trips in the simulation](253-gathering-trips/spec.md) (a benched hero sent to an open area for 2, 4 or 8 hours, back with a haul that waits; commands, events, save; nothing on screen): landed ([#253](https://github.com/zakpruitt/colony/pull/253)) | 049, 052, 112, 226 |
| 254 | [Gathering on screen](254-gathering-on-screen/spec.md) (Send, Call home and Collect on the Heroes tab; the pennant and the returned hero in the camp): landed (#256), provisional | 251, 253 |
| 255 | [The kiln in the simulation](255-the-kiln/spec.md) (clay and embers fired into firebrick a batch at a time; four levels; commands, events, save; nothing on screen): landed ([#254](https://github.com/zakpruitt/colony/pull/254)) | 049, 052, 253 |
| 256 | [The Works tab](256-the-works-tab/spec.md) (a fifth Camp tab: the kiln's recipe, state, queue, levels and store): landed (#258), provisional | 251, 255 |
| 257 | [The Beacon in the simulation](257-the-beacon/spec.md) (four stages paid in firebrick; the stage, the command, the save; changes no count): landed (#257), provisional | 255 |
| 258 | [The Beacon at camp](258-the-beacon-at-camp/spec.md) (its stages paid on the Works tab, rising at its spot, a beam at the last): landed (#262), provisional | 256, 257, 261 |
| 259 | [Something is waiting](259-something-is-waiting/spec.md) (the Camp button and its tabs count a hero back, an idle kiln and a payable stage; the away report tells the works): landed (#261), provisional | 254, 256, 257 |
| 260 | [The works in balance](260-the-works-in-balance/spec.md) (the headless run plays trips, the kiln and the Beacon at a look every two hours; their numbers moved until they fall in bands): landed (#263), provisional | 253, 255, 257 |
| 261 | [The kiln and its potter in the camp](261-the-kiln-and-its-potter/spec.md) (four looks, firing seen, finish by use, the potter at work): landed (#260), provisional | 251, 252, 254, 255 |
| 262 | [The Beacon's light in the labyrinth](262-the-beacons-light/spec.md) (a wider torch, the black further back, side paths glinting, a stage lit to its walls; view only): landed (#259), provisional | 097, 099, 257 |
| 263 | [Any window size](263-any-window-size/spec.md) (the world scaled by any amount to fill the window, crisp at part scales; the UI across the whole window; a backdrop off 16:9): landed ([#300](https://github.com/zakpruitt/colony/pull/300)), provisional (made so by the lead in the run of 2026-12-23) | 058, 061, 067 |

### Camp, second round (2026-12-21 on)

Zak played the camp works and asked for the camp to be made much better, richer and more compelling:
"we're onto something here", it "compliments the gameplay cycle a lot". The lead's plan, each piece its
own slice so any one can be cut: trips that tell a story (a knack, finds, tales), a camp wide enough to
grow that is looked along, a camp that talks, an apothecary so every area's resource has a late use,
draughts (tonics spent on a two-hour boon for the party), a notice board of requests, a second great
work, a trader, and the camp growing through tiers; then a balance run. All are provisional, merge into
`dev` and wait for his playtest. One lane that changes `sim/` runs at a time.

| Spec | Status | Depends on |
|---|---|---|
| 264 | [Trips that tell a story, in the simulation](264-trips-that-tell-a-story/spec.md) (a knack for an area, finds on a whole trip, a tale for every trip, as data; saved): landed ([#265](https://github.com/zakpruitt/colony/pull/265)), provisional | 253, 255 |
| 265 | [A camp with room](265-a-camp-with-room/spec.md) (the scene pans by drag, wheel and arrows over a camp that can be wider than its window; nothing new stands in it): landed ([#264](https://github.com/zakpruitt/colony/pull/264)), provisional | 251, 252, 254, 258, 261 |
| 266 | [The apothecary, and a Works tab for many works](266-the-apothecary/spec.md) (a second workshop opened by the Old Crypt brews glowcaps and old bones into tonics; a row to choose a work, a panel a work; every work counted and told): landed ([#266](https://github.com/zakpruitt/colony/pull/266)), provisional | 255, 256, 257, 258, 259 |
| 267 | [Tales told](267-tales-told/spec.md) (the knack and the chance of a find where a hero is sent; the tale on the card, in a bubble at camp, in the journal and the away report): landed ([#268](https://github.com/zakpruitt/colony/pull/268)), provisional | 254, 259, 264, 265 |
| 268 | [Draughts, in the simulation](268-draughts/spec.md) (tonics poured as one of four two-hour boons to the party's damage, health, gold or XP; saved): landed ([#267](https://github.com/zakpruitt/colony/pull/267)), provisional | 255, 264, 266 |
| 269 | [The camp talks](269-the-camp-talks/spec.md) (heroes at the fire say lines that know what the party is doing, found pets laze by the fire, a trophy for each guardian beaten; view only): landed ([#271](https://github.com/zakpruitt/colony/pull/271)), provisional | 241, 251, 265, 267 |
| 270 | [Draughts, poured and seen](270-draughts-poured-and-seen/spec.md) (a Draughts panel on the Works tab, the one running on the place plate and at the heroes' feet, told when it runs out, counted as waiting): landed ([#272](https://github.com/zakpruitt/colony/pull/272)), provisional | 266, 268 |
| 271 | [The notice board, in the simulation](271-the-notice-board/spec.md) (three requests for the party to do in an area, counted from kills, champions, caches, quests and guardians, handed in for gold and materials; saved): landed ([#270](https://github.com/zakpruitt/colony/pull/270)), provisional | 248, 255, 264, 268 |
| 272 | [The apothecary and its herbalist in the camp](272-the-apothecary-in-the-camp/spec.md) (one class draws any workshop; the apothecary's four looks, brewing seen, its marks, a herbalist from level 3; the Works row pans to what it chooses): landed ([#269](https://github.com/zakpruitt/colony/pull/269)), provisional | 261, 265, 266 |
| 273 | [The notice board on screen](273-the-board-on-screen/spec.md) (a Board tab of three pinned notes, hand in and take down; a board in the camp with a paper a request; the Camp button, journal and away report say when one is done): landed ([#273](https://github.com/zakpruitt/colony/pull/273)), provisional | 259, 265, 267, 271, 272 |
| 274 | [The camp's second round in balance](274-the-second-round-in-balance/spec.md) (the headless run plays knacks, the apothecary, draughts and the board; their numbers moved until they are a reason to look in and not a second income; approved milestones move by 8 % at most): landed ([#278](https://github.com/zakpruitt/colony/pull/278)), provisional | 260, 264, 266, 268, 271 |
| 275 | [A send test that stands whatever ran before it](275-a-send-test-that-stands-alone/spec.md) (test_254's send test fails when it shares a process with the other test_25x scripts; find the leak, fix it at the cause, and the others of its kind): landed ([#274](https://github.com/zakpruitt/colony/pull/274)) | 254, 264, 267 |
| 276 | [The camp at a glance](276-the-camp-at-a-glance/spec.md) (a strip of tiles with a bar for everything the camp runs, on every tab; bars in the scene and on every panel; Collect all, Send again and Queue N; the camp's rank; view only): landed ([#275](https://github.com/zakpruitt/colony/pull/275)), provisional | 251, 254, 256, 258, 266, 267, 270, 272, 273 |
| 277 | [The Camp's panels, a polish pass](277-the-camps-panels/spec.md) (the Beacon as a climb, a queue that reads, the large room used, one look for what can be pressed; built by Codex, reviewed by the lead; view only): landed ([#277](https://github.com/zakpruitt/colony/pull/277)), provisional | 251, 254, 256, 258, 266, 270, 273, 276 |
| 278 | [The Camp watch](278-the-camp-watch/spec.md) (what the Camp has running, with its bars, under the goals on the main screen; view only): landed ([#276](https://github.com/zakpruitt/colony/pull/276)), provisional | 037, 061, 062, 276 |
| 279 | [The trader, in the simulation](279-the-trader/spec.md) (comes to the camp for four hours in ten once the Beacon is begun, with three offers for what is left over; the headless run trades with him): landed ([#279](https://github.com/zakpruitt/colony/pull/279)), provisional | 255, 258, 266, 271, 274 |
| 280 | [The trader on screen](280-the-trader-on-screen/spec.md) (his figure by the Beacon, a Trader tab with his offers, his stay on the main screen, the journal and the away report; view only): landed ([#281](https://github.com/zakpruitt/colony/pull/281)), provisional | 273, 276, 277, 278, 279 |
| 281 | [The Elder Tree](281-the-elder-tree/spec.md) (a second great work, watered with tonics in four stages: seen at the camp, its leaves and petals drifting past the party; no number of the fight): landed ([#282](https://github.com/zakpruitt/colony/pull/282)), provisional | 257, 258, 266, 270, 276, 279 |
| 282 | [The goals know the Camp](282-goals-for-the-camp/spec.md) (one goal names the next thing to build at the Camp, how much of its price is held, and opens it): landed ([#283](https://github.com/zakpruitt/colony/pull/283)), provisional | 037, 042, 254, 257, 276, 281 |
| 283 | [The Camp before it is built](283-the-camp-before-it-is-built/spec.md) (the strip grows with the camp; a closed work, the shut board and the trader's tab say what each will do): landed ([#284](https://github.com/zakpruitt/colony/pull/284)), provisional | 254, 256, 273, 276, 280, 282 |
| 284 | [The Camp, tidied](284-the-camp-tidied/spec.md) (one order for the works, the strip lights where you are, one tile for the great works, nothing said twice, plainer words; view only): landed ([#285](https://github.com/zakpruitt/colony/pull/285)), provisional | 114, 251, 266, 273, 276, 278, 281, 283 |
| 285 | [The Camp says why](285-the-camp-says-why/spec.md) (the second tab is Buildings; a row keeps saying what it does while its price fills; the tabs add up to the Camp button; view only): landed ([#286](https://github.com/zakpruitt/colony/pull/286)), provisional | 212, 225, 256, 259, 284 |
| 286 | [One way to each work](286-one-way-to-each-work/spec.md) (the Works tab loses its second row of buttons: the tiles choose the work, and a heading names what has no tile of its own; view only): landed ([#287](https://github.com/zakpruitt/colony/pull/287)), provisional | 256, 266, 276, 283, 284, 285 |
| 287 | [Requests and the trader](287-requests-and-the-trader/spec.md) (six tabs: the board and the trader share one, all six cards seen at once, an offer reads as a recipe; view only): landed ([#288](https://github.com/zakpruitt/colony/pull/288)), provisional | 273, 280, 283, 284, 285, 286 |
| 288 | [The camp's rank counts](288-the-camps-rank-counts/spec.md) (each rank of the camp gives every hero 2% more XP, and the plate says so): landed ([#289](https://github.com/zakpruitt/colony/pull/289)), provisional | 276, 281, 287 |
| 289 | [The camp, lit](289-the-camp-lit/spec.md) (every fire and lamp of the camp gives a pool of light, what stands there catches it on its edges, the Beacon's beam turns, a darker dusk; view only): landed ([#290](https://github.com/zakpruitt/colony/pull/290)), provisional | 251, 258, 261, 265, 277, 281, 288 |
| 290 | [Bugs found](290-bugs-found/spec.md) (the map can call off a journey that waits for a fight; a trade or a request's reward that pays for something is marked at once; a request's note says what it pays now): landed ([#291](https://github.com/zakpruitt/colony/pull/291)), provisional | 053, 259, 271, 273, 279 |
| 291 | [Abilities with weight](291-abilities-with-weight/spec.md) (every cast gathers light at its caster's feet, a heavy blow bites black out of the light, ten of the weakest abilities land harder; view only): landed ([#294](https://github.com/zakpruitt/colony/pull/294)), provisional | 146, 147, 163 |
| 292 | [A deeper crawl](292-a-deeper-crawl/spec.md) (holes in the back walls with a further place behind them, each area's own walls, air and footing, torches that shine on the rock, things that answer the party as it passes; view only): landed ([#293](https://github.com/zakpruitt/colony/pull/293)), provisional | 097, 099, 100, 101, 166, 194, 195, 262, 281 |
| 293 | [Back from the dark](293-back-from-the-dark/spec.md) (the report after time away opens on the party in its area's light, the haul on plates, the heroes beside the counts, and a button to each thing that waits at the Camp; view only): landed ([#292](https://github.com/zakpruitt/colony/pull/292)), provisional | 031, 062, 214, 260, 289 |
| 294 | [Asleep with the game open](294-asleep-with-the-game-open/spec.md) (a sleep of more than a minute is played as time away, on the game that was open; the report stays until it is closed, and one not yet closed is added to): landed ([#295](https://github.com/zakpruitt/colony/pull/295)), provisional | 001, 019, 062, 226, 293 |
| 295 | [What the party lacks](295-what-the-party-lacks/spec.md) (past the level a guardian is balanced for, its goal, the defeat note and the away report say the talent points not spent, and the goal opens them): landed ([#296](https://github.com/zakpruitt/colony/pull/296)), provisional | 037, 041, 224, 293 |
| 296 | [A fight you can read](296-a-fight-you-can-read/spec.md) (ability names never pile up, numbers find a way past them, coins lie behind the fighters, and many lights at one place no longer turn white; view only): landed ([#297](https://github.com/zakpruitt/colony/pull/297)), provisional | 056, 123, 205, 291 |
| 297 | [Nothing asked is forgotten](297-nothing-asked-is-forgotten/spec.md) (a waiting swap or journey is saved, a guardian once beaten is not a goal again after a load, and a draught is named beside the stat it raises): landed ([#298](https://github.com/zakpruitt/colony/pull/298)), provisional | 014, 037, 112, 268 |

### Refining what is there (2026-12-23 on)

Zak asked for a big run on the game before 2026-12-24: five or six Opus lanes at once, refining and
polishing what exists (animations, sleek and plain UI, mechanics worth having) without bloating it. The
lead's picks, each its own slice so any one can be cut: guardians that do something of their own, the four
abilities spec 291 did not reach, a journey that is not a black screen, a picture that fills any window,
then a settings window, the guardians' moves drawn, and a trick for each ordinary monster. All are
provisional, merge into `dev` and wait for his playtest. One lane that changes `sim/` runs at a time;
lanes leave the full suite to CI.

| Spec | Status | Depends on |
|---|---|---|
| 298 | [Guardians with a move of their own, in the simulation](298-guardians-with-a-move-of-their-own/spec.md) (a monster can hold abilities; Royal Slam, Quake, Grave Chill and Ember Breath; guardians fall when they did): landed ([#304](https://github.com/zakpruitt/colony/pull/304)), provisional | 020, 024, 050, 124, 274 |
| 299 | [The last four, with weight](299-the-last-four-with-weight/spec.md) (Red Thread, Shadowstep, Orbit Darts and Bassline get the moment of impact 291 gave the others; view only): landed ([#301](https://github.com/zakpruitt/colony/pull/301)), provisional | 151, 153, 162, 291, 296 |
| 300 | [A journey you can see](300-a-journey-you-can-see/spec.md) (the ten seconds between areas are the party walking a passage from one light into the other, not a black screen; view only): landed ([#302](https://github.com/zakpruitt/colony/pull/302)), provisional | 049, 053, 054, 099, 292 |
| 301 | [The boss bar tells the fight](301-the-boss-bar-tells-the-fight/spec.md) (the time a guardian fight has left as a line on the plate, and a notch on the health bar for where it must be by now; view only): landed ([#299](https://github.com/zakpruitt/colony/pull/299)), provisional | 024, 061, 209, 215 |
| 302 | [A settings window](302-a-settings-window/spec.md) (sound with a volume, full screen, zoom and putting the windows back in one window where the bar's Reset stood; the keys stay): landed ([#303](https://github.com/zakpruitt/colony/pull/303)), provisional | 021, 058, 067, 068, 263 |
| 303 | [A defeat says why](303-a-defeat-says-why/spec.md) (a fight lost to the time limit is told as out of time, with the health the monsters had left, in the note, the journal, the goal, the plate and the away report): landed ([#305](https://github.com/zakpruitt/colony/pull/305)), provisional | 041, 048, 224, 295, 301 |
| 304 | [Big words keep clear](304-big-words-keep-clear/spec.md) (numbers and ability names keep off LEVEL UP, the wipe's word and a guardian's name; a level up finds a clear row; view only): landed ([#307](https://github.com/zakpruitt/colony/pull/307)), provisional | 205, 303 |
| 305 | [The journal remembers](305-the-journal-remembers/spec.md) (the journal's lines are saved and come back, dimmer, with one line for the time away; the simulation's save untouched): landed ([#306](https://github.com/zakpruitt/colony/pull/306)), provisional | 062, 293, 303 |
| 306 | [An ability you can watch](306-an-ability-you-can-watch/spec.md) (in the hero window the hero's figure idles, and pointing at an ability makes it play that ability's move; view only): landed ([#308](https://github.com/zakpruitt/colony/pull/308)), provisional | 216, 291, 299 |
| 307 | [A guardian's move, seen coming](307-a-guardians-move-seen-coming/spec.md) (the wind-up on the guardian, a mark on the floor where it lands, a strip on the boss bar, and a landing of its own for each of the four moves; view only): landed ([#310](https://github.com/zakpruitt/colony/pull/310)), provisional | 298, 301, 304 |
| 308 | [A trick in every area](308-a-trick-in-every-area/spec.md) (Spider's Web, Ogre's Club Sweep, Wraith's Wither, Fire imp's Ember Spit; data on spec 298's code, the game as long as it was): landed ([#309](https://github.com/zakpruitt/colony/pull/309)), provisional | 298 |

### Quests and skills, reworked (2026-12-24 on)

Zak asked for the quest system and the heroes' sub skills to be overhauled: a skill each hero carries,
mixed and matched by the player, plainer to read, paying more at times and able to grow; quests that
arrive with something to see; and the whole party in the room before a quest begins. The lead
orchestrates and Opus lanes build, about five at once, without waiting for him. The design: every hero
holds one skill of the five, chosen in its window, its class's natural one worked quicker (310, 313); a
skill ranks up as the party uses it (312, 315); a quest is plain, fine or grand (311) and is found as
the party enters, walked to, and begun with everyone in (309), with a reveal on the way (314). All are
provisional, merge into `dev` and wait for his playtest.

| Spec | Status | Depends on |
|---|---|---|
| 309 | [The party gathers at a quest](309-the-party-gathers-at-a-quest/spec.md) (a quest is found at the door, walked to, and begins only with every living hero in the room): landed ([#312](https://github.com/zakpruitt/colony/pull/312)), provisional | 025, 091, 103, 104, 106, 107 |
| 310 | [A skill each, chosen](310-a-skill-each-chosen/spec.md) (every hero holds one skill of the five, set by a command and saved; a class's natural skill works a quarter quicker): landed ([#311](https://github.com/zakpruitt/colony/pull/311)), provisional | 025, 093, 104, 112 |
| 311 | [Quests of three sizes](311-quests-of-three-sizes/spec.md) (plain, fine at three times the pay, grand at ten; told in the events and the journal): landed ([#313](https://github.com/zakpruitt/colony/pull/313)), provisional | 025, 052, 103, 221 |
| 312 | [Skills that grow](312-skills-that-grow/spec.md) (each skill has a rank of 1 to 5 the party shares, raised by quests done and gates opened; a rank works quicker and pays more; saved): landed ([#316](https://github.com/zakpruitt/colony/pull/316)), provisional | 310, 311 |
| 313 | [Choosing a skill](313-choosing-a-skill/spec.md) (the Hero page's Skills section is a row of the five to click, a card for the one held, and a line for what nobody carries; view only): landed ([#314](https://github.com/zakpruitt/colony/pull/314)), provisional | 219, 310 |
| 314 | [A quest, found](314-a-quest-found/spec.md) (light gathers on the prop, each kind stirs, a mark shows the skill it wants and whether anyone has it, fine and grand are dressed; view only): landed ([#315](https://github.com/zakpruitt/colony/pull/315)), provisional | 106, 107, 108, 164, 304, 309, 311 |
| 315 | [A rank you can see](315-a-rank-you-can-see/spec.md) (pips on each slot, a bar of practice on the card, words over the hero when a rank is reached; view only): landed ([#319](https://github.com/zakpruitt/colony/pull/319)), provisional | 108, 312, 313 |
| 316 | [A find, paid out](316-a-find-paid-out/spec.md) (a fine quest's payout is richer, a grand one's is named in big words and answered by the room; view only): landed ([#317](https://github.com/zakpruitt/colony/pull/317)), provisional | 107, 304, 311, 314 |
| 317 | [The news knows the quests](317-the-news-knows-the-quests/spec.md) (goals for a skill nobody carries and for the next rank; the away report and the tally count fine and grand finds and ranks; view only): landed ([#318](https://github.com/zakpruitt/colony/pull/318)), provisional | 037, 042, 293, 310, 311, 312, 313 |

### Read back and made plain (2026-12-24 on)

Zak asked for reviewers to read the code for bugs and needless complexity, and for the Camp's window to be
made plainer to read (pictures, bars, clear sections, less packed at its top), up to six Opus lanes at once,
the lead orchestrating. Four reviewers read `sim/`, the Camp window, the world and the frame; what they
found and the lead confirmed is 319 to 323. The Camp's own passes start at 318. All are provisional, merge
into `dev` and wait for his playtest. One lane that changes `sim/` runs at a time; lanes leave the full
suite to CI.

| Spec | Status | Depends on |
|---|---|---|
| 318 | [One row to find your way](318-one-row-to-find-your-way/spec.md) (tabs with pictures, no strip under the scene, the works' tiles as the Works tab's own row, one count of what waits; view only): landed ([#325](https://github.com/zakpruitt/colony/pull/325)), provisional | 276, 278, 283, 284, 285, 286, 287 |
| 319 | [The Heroes tab tells the truth](319-the-heroes-tab-tells-the-truth/spec.md) (two cards can celebrate at once, the scene and the card say the same haul, a swap offered only where it can happen; view only): landed ([#320](https://github.com/zakpruitt/colony/pull/320)), provisional | 254, 264, 267, 276 |
| 320 | [What the world leaves behind](320-what-the-world-leaves-behind/spec.md) (the defeat's word goes when the party stands, no look holds a freed node, a lost fight ends the landing, a death frame reads no sheet; view only): landed ([#323](https://github.com/zakpruitt/colony/pull/323)), provisional | 010, 048, 076, 291, 298, 303, 307, 316 |
| 321 | [The session holds](321-the-session-holds/spec.md) (a sleep during the catch-up bar is played, a sleep keeps the tally, the wheel raises nothing, one safe writer for settings; view only): landed ([#324](https://github.com/zakpruitt/colony/pull/324)), provisional | 019, 045, 058, 293, 294, 302, 303 |
| 322 | [Goals and news, trimmed](322-goals-and-news-trimmed/spec.md) (skill goals come last and ask only what can be answered, a rank told once, no empty rows in the away report; view only): landed ([#322](https://github.com/zakpruitt/colony/pull/322)), provisional | 037, 042, 293, 305, 312, 315, 317 |
| 323 | [Rules that hold wherever the party stands](323-rules-that-hold-wherever-the-party-stands/spec.md) (gold worth the same in every area, a save while down remembers the defeat, a draught poured twice does not heal; the travel rule moved to 333): landed ([#321](https://github.com/zakpruitt/colony/pull/321)), provisional | 049, 093, 268, 271, 279, 297 |
| 324 | [A workshop you can read](324-a-workshop-you-can-read/spec.md) (the kiln's and the apothecary's panel as named rows: the recipe in pictures, a bar that carries its time, slots you can count; view only): landed ([#330](https://github.com/zakpruitt/colony/pull/330)), provisional | 256, 266, 276, 286, 318 |
| 325 | [Saves that bend, and less in the simulation](325-saves-that-bend-and-less-in-the-simulation/spec.md) (a save outlives retuned content; code only tests call goes; one of each small rule): landed ([#337](https://github.com/zakpruitt/colony/pull/337)), provisional | 014, 264, 268, 271, 279, 323 |
| 326 | [A price you can read](326-a-price-you-can-read/spec.md) (a price as its parts, each with its number, what is short seen where it is short, the row always says what it does; view only): landed ([#326](https://github.com/zakpruitt/colony/pull/326)), provisional | 017, 052, 065, 212, 225, 285 |
| 327 | [A check that takes minutes](327-a-check-that-takes-minutes/spec.md) (CI's 22 to 37 minute job split into four, each part's seconds printed, the shard times refreshed, `test_175` at a frame a tick; tools and tests only): landed ([#327](https://github.com/zakpruitt/colony/pull/327)), provisional | 077 |
| 328 | [Pacing tests that can fail, each run played once](328-pacing-tests-that-can-fail/spec.md) (no long run played twice in a check, one table of milestone hours on twelve seeds, the bands a broken game passes rewritten; tests only): landed ([#336](https://github.com/zakpruitt/colony/pull/336)), provisional | 221, 229, 260, 274, 298, 308, 311, 312, 323, 327 |
| 329 | [Said one way](329-said-one-way/spec.md) (a time in the Camp carries its units, `50 min` and `1 h 24 min` in place of `0:50` and `1:24`; XP, maximum health, the notice board and an unlock each worded one way; words only): landed ([#335](https://github.com/zakpruitt/colony/pull/335)), provisional | 318, 323, 324 |
| 330 | [A backup worth keeping](330-a-backup-worth-keeping/spec.md) (quitting saves once so the backup is the save before, a damaged save is set aside like a refused one, the game writes no save it would refuse; no words on screen): landed ([#329](https://github.com/zakpruitt/colony/pull/329)), provisional | 250, 321 |
| 331 | [Content checks that catch](331-content-checks-that-catch/spec.md) (`validate()` refuses an area with no monster on stage 1, negative numbers on a monster, a request and a class, a guardian stage the goals cannot follow; no content changed): landed ([#328](https://github.com/zakpruitt/colony/pull/328)), provisional | |
| 332 | [The away report counts as the Camp does](332-the-away-report-counts-as-the-camp-does/spec.md) (the report names every work the Works tab's tag counts, a workshop that can be built among them, by the tab's one rule; `WorksTab.waiting` gone): landed ([#332](https://github.com/zakpruitt/colony/pull/332)), provisional | 266, 318 |
| 333 | [An area remembers while the party is away](333-an-area-remembers/spec.md) (a journey no longer refills the area arrived in; was 323's R2, taken out because it moves the Colony's last ranks past 300 hours): built, **awaiting Zak**, not merged (draft [#331](https://github.com/zakpruitt/colony/pull/331); the branch conflicts with `dev` since 328 rebuilt the pacing tests it records, so it is ported again once he has chosen) | 323 |
| 334 | [Counted when the game has stepped](334-counted-when-the-game-has-stepped/spec.md) (what waits at the Camp is counted on a frame the simulation stepped, not by two hand-kept lists of what may have moved it; hidden rows left alone): landed ([#334](https://github.com/zakpruitt/colony/pull/334)), provisional | 259, 273, 318 |
| 335 | [The hero window tells the truth](335-the-hero-window-tells-the-truth/spec.md) (attack speed as fought, worn looks from the first frame, a skin's preview at the game's pace, a Journal that holds still, a bench window on its own hero, a Talents tab not reworded per coin): landed ([#333](https://github.com/zakpruitt/colony/pull/333)), provisional | 060, 200, 214, 232, 233 |
| 336 | [The Camp opens where it was asked](336-the-camp-opens-where-it-was-asked/spec.md) (a click on a watched thing reaches its tab in one step; an id means one thing; widths set once; dead code gone): landed ([#352](https://github.com/zakpruitt/colony/pull/352)), provisional | 287, 293, 318, 329, 334 |
| 337 | [Heard once, typed once](337-heard-once-typed-once/spec.md) (a paragon point heard by one listener, the share of health a party rests below read from the rule and not typed nine times, one test of every talent point earned, dead code gone): landed ([#338](https://github.com/zakpruitt/colony/pull/338)), provisional | 064, 096, 335 |
| 338 | [Sending a hero, on one page](338-sending-a-hero-on-one-page/spec.md) (the party's rows step aside while the sending panel is open, the knack is its star, a find's chance as its percent, no loose times under the camp's pennants): landed ([#342](https://github.com/zakpruitt/colony/pull/342)), provisional | 254, 267, 329 |
| 339 | [A workshop not yet built](339-a-workshop-not-yet-built/spec.md) (what it will make, drawn as a built one draws it, and its price; five lines about what is not there gone): landed ([#341](https://github.com/zakpruitt/colony/pull/341)), provisional | 324, 329 |
| 340 | [A draught says it once](340-a-draught-says-it-once/spec.md) (tonics in the heading, the price as a price, no empty bar, the warning only while one runs): landed ([#339](https://github.com/zakpruitt/colony/pull/339)), provisional | 256, 270, 326, 329 |
| 341 | [Pay in pictures](341-pay-in-pictures/spec.md) (a request's pay as coin and material with numbers, a trade's bar of what is held): landed ([#340](https://github.com/zakpruitt/colony/pull/340)), provisional | 326, 329 |
| 342 | [The frame says where the party is](342-the-frame-says-where-the-party-is/spec.md) (no target chosen for the wrong area during a journey, `Holding` names its reason, a wipe's return stage said truly, no `in 0:00` goal while travelling or reviving): landed ([#344](https://github.com/zakpruitt/colony/pull/344)), provisional | 037, 039, 049, 206 |
| 343 | [The frame, measured once](343-the-frame-measured-once/spec.md) (the ticker's line measured once, one lookup of the area at an index, dead code gone): landed ([#343](https://github.com/zakpruitt/colony/pull/343)), provisional | 329 |
| 344 | [A rule asked of its owner](344-a-rule-asked-of-its-owner/spec.md) (the map asks the mastery for its share, a talent rule without the class it ignores, the Tally keeps its labels): landed ([#345](https://github.com/zakpruitt/colony/pull/345)), provisional | 325, 337 |
| 345 | [A building says what the next rank gives](345-a-building-says-what-the-next-rank-gives/spec.md) (Foragers, the Drill Yard and Provisions show now, an arrow and next as the other rows do; hours as `h`; view only): landed ([#346](https://github.com/zakpruitt/colony/pull/346)), provisional | 326, 329 |
| 346 | [The Heroes tab promises what is there](346-the-heroes-tab-promises-what-is-there/spec.md) (a recruit's price is its button, the swap's instruction beside the heading, no `Recruit below` with nobody to recruit, four at Camp fit the small window; view only): landed ([#347](https://github.com/zakpruitt/colony/pull/347)), provisional | 319, 326, 338 |
| 347 | [A great work priced as a price](347-a-great-work-priced-as-a-price/spec.md) (a stage's price as picture and number, the shortage said once, a recipe short as a price is short, an unbuilt workshop says what its product is for; view only): landed ([#348](https://github.com/zakpruitt/colony/pull/348)), provisional | 324, 339, 340 |
| 348 | [An action lands on someone](348-an-action-lands-on-someone/spec.md) (Shared Wall no longer shortens the Knight's shield, an action that reaches anywhere is aimed when it starts, the wiki's words for strike speed): landed ([#353](https://github.com/zakpruitt/colony/pull/353)), provisional | 328, 344 |
| 349 | [Effects that follow the look](349-effects-that-follow-the-look/spec.md) (sparks in the colourway worn now, a look one tone throughout, push dust at one rate, a lit stage stays lit, small removals; view only): landed ([#349](https://github.com/zakpruitt/colony/pull/349)), provisional | 320 |
| 350 | [A pushed fighter kicks dust](350-a-pushed-fighter-kicks-dust/spec.md) (the dust under a pushed fighter has never shown: the effects read the bare ability and every push comes from an augment; view only): landed ([#350](https://github.com/zakpruitt/colony/pull/350)), provisional | 349 |
| 351 | [The expedition keeps its promises](351-the-expedition-keeps-its-promises/spec.md) (a quest nobody can do no longer closes its room for good; a gate passed in a fight is still taken; a room does not refill around the party; a waiting swap makes the party camp): landed ([#363](https://github.com/zakpruitt/colony/pull/363)), provisional | 025, 093, 310, 348, 358 |
| 352 | [The Camp's rules, said once](352-the-camps-rules-said-once/spec.md) (the board pays no material that has no use left; a hero called home with nothing is simply home; a purse is worth the same wherever the party stands; a little code that cannot run goes): landed ([#384](https://github.com/zakpruitt/colony/pull/384)), provisional | 253, 264, 271, 323, 325, 370, 383 |
| 353 | [A thing named in one place](353-a-thing-named-in-one-place/spec.md) (a material after a count written six times, its maker looked up three times, the coin's size twice: one of each; nothing on screen changes): landed ([#351](https://github.com/zakpruitt/colony/pull/351)), provisional | 325, 341, 347 |
| 354 | [A price shows what will be paid](354-a-price-shows-what-will-be-paid/spec.md) (a price a swap covers shows what leaves the purse, not four pictures with arrows; missing gold is bright as a missing resource is): landed ([#355](https://github.com/zakpruitt/colony/pull/355)), provisional | 326, 345, 353 |
| 355 | [The Camp says what it waits for](355-the-camp-says-what-it-waits-for/spec.md) (an idle workshop names where its input comes from; the frame's goal points at a great work in reach; a request for another area says where the party is; a great work's panel says it brings the trader): landed ([#360](https://github.com/zakpruitt/colony/pull/360)), provisional | 324, 341, 347, 353, 354 |
| 356 | [The Heroes tab in plain words](356-the-heroes-tab-in-plain-words/spec.md) (`Gather` for `Send`; a waiting swap names who and when; `Found` for `Ready to join`; no `Collect all` that does nothing): landed ([#359](https://github.com/zakpruitt/colony/pull/359)), provisional | 336, 338, 346, 354 |
| 357 | [Goals read on a tick](357-goals-read-on-a-tick/spec.md) (the goals asked the simulation some sixty things on every frame to learn nothing had changed, 0.218 ms of a 4.02 ms frame; they ask on a step or a command; nothing on screen changes): landed ([#357](https://github.com/zakpruitt/colony/pull/357)), provisional | 037, 342 |
| 358 | [A journey turned back arrives whole](358-a-journey-turned-back-arrives-whole/spec.md) (a party turned back mid-journey to the area it left arrived with the view never reset: heroes sliding through earth, monsters drawn where the fight is not; a sprite's reach searched for on every frame of a guardian fight; three things that decide nothing): landed ([#354](https://github.com/zakpruitt/colony/pull/354)), provisional | 300, 320 |
| 359 | [The map says what will happen](359-the-map-says-what-will-happen/spec.md) (a guardian's stage judged by its guardian, not `Within reach` twelve levels early; Go says where the party arrives; a journey that waits says so; the map opens with nothing chosen; no target marked on the area being left; mastery says what it gives): landed ([#358](https://github.com/zakpruitt/colony/pull/358)), provisional | 342, 344, 358 |
| 360 | [The Pets tab in real seconds](360-the-pets-tab-in-real-seconds/spec.md) (a pet's times as the clock runs, `every 5.3 s` for `every 8 s`; a burn said as its whole; `Take along` names whom it replaces; a pet not found says it is a rare drop once its area is open): landed ([#356](https://github.com/zakpruitt/colony/pull/356)), provisional | 239, 240, 329 |
| 361 | [An ability says what it does](361-an-ability-says-what-it-does/spec.md) (seven augments that hurt "those beside the target" say they hurt the target too; `4 s cooldown` for `every 4 s`; the wiki's radii, timings and the Witch Doctor's damage as the data has them): landed ([#362](https://github.com/zakpruitt/colony/pull/362)), provisional | 335, 348 |
| 362 | [A push lands last](362-a-push-lands-last/spec.md) (Bash Back threw everyone out of Kindle's and Stagger's reach before they landed: 0 of 26 Guards burned or weakened anyone; `validate()` refuses three kinds of augment that can do nothing): landed ([#370](https://github.com/zakpruitt/colony/pull/370)), provisional | 348, 331 |
| 363 | [Help says what to do first](363-help-says-what-to-do-first/spec.md) (three lines a new player can act on for five that use words not yet met; no key for testing in the list; the zoom's `Near` for `Close`): landed ([#361](https://github.com/zakpruitt/colony/pull/361)), provisional | 030, 074, 329 |
| 364 | [A mark means one thing](364-a-mark-means-one-thing/spec.md) (the number on a hero's frame is points to spend; `Nobody carries` only when it can be put right; no count on the area's name; a level the whole party gains is one line in the Journal): landed ([#366](https://github.com/zakpruitt/colony/pull/366)), provisional | 310, 312, 322, 332, 357, 359, 363 |
| 365 | [Goals that come true](365-goals-that-come-true/spec.md) (a guardian's goal keeps its name after a defeat; no countdown to a stage the party is keeping away from; a guardian met again names its stage; `Visit The Claypits` ends in `Map >`): landed ([#364](https://github.com/zakpruitt/colony/pull/364)), provisional | 322, 342, 357 |
| 366 | [Catching up takes the whole frame](366-catching-up-takes-the-whole-frame/spec.md) (the replay of time away gets four fifths of real time where it had three; what is played is unchanged; measured on a late save): landed ([#365](https://github.com/zakpruitt/colony/pull/365)), provisional | 294, 321 |
| 367 | [Large numbers read](367-large-numbers-read/spec.md) (a blow's number grouped and shortened as the purse's is; a reward of nothing is not said at the level cap): landed ([#374](https://github.com/zakpruitt/colony/pull/374)), provisional | 010, 304, 364 |
| 368 | [The Camp shows what is live](368-the-camp-shows-what-is-live/spec.md) (a tab with nothing in it yet is faint; the window keeps its place as tabs change; a mastered row steps aside and is short; the Camp does not open on a finished tab): landed ([#368](https://github.com/zakpruitt/colony/pull/368)), provisional | 336, 354, 356 |
| 369 | [The Heroes tab leads to who can join](369-the-heroes-tab-leads-to-who-can-join/spec.md) (who can be paid for comes first and is in view; a benched hero's points show on its card; a waiting swap says when it is made): landed ([#372](https://github.com/zakpruitt/colony/pull/372)), provisional | 346, 351, 356, 364 |
| 370 | [Works and Requests show what is there](370-works-and-requests-show-what-is-there/spec.md) (a workshop's levels read as levels; `Looks` for `Marks`; no trader before he can come; request cards line up; a workshop nothing wants is `Done`): landed ([#367](https://github.com/zakpruitt/colony/pull/367)), provisional | 324, 341, 355 |
| 371 | [Small truths in the Camp](371-small-truths-in-the-camp/spec.md) (the rank's tooltip says what moves the bar; the Drill Yard's sentence; a bubble stays with its speaker): landed ([#369](https://github.com/zakpruitt/colony/pull/369)), provisional | 263, 338, 354 |
| 372 | [A window keeps its width and its place](372-a-window-keeps-its-width-and-its-place/spec.md) (the Journal grew to 601 px with a long line and covered the stage list: a long sentence wraps; a window closed mid-drag stays where it was dragged): landed ([#371](https://github.com/zakpruitt/colony/pull/371)), provisional | 058, 214, 305 |
| 373 | [Small truths outside the Camp](373-small-truths-outside-the-camp/spec.md) (no `Further in` count while the party keeps from a guardian; a cut status line whole in its tooltip; a `Reach` goal's click uncovers the stage list; Ctrl+S is not S; the Journal says which guardian; the unshown most-missed skill goes): landed ([#373](https://github.com/zakpruitt/colony/pull/373)), provisional | 364, 365 |
| 374 | [The Map and Orders say what happens](374-the-map-and-orders-say-what-happens/spec.md) (the Map's tooltip named a Go button there is not; a level says whose; `Easy` for an easy stage; mastery says all it gives; Challenge says the party is waiting after a loss; a side path promised only if it can be taken): landed ([#380](https://github.com/zakpruitt/colony/pull/380)), provisional | 359, 365 |
| 375 | [The hero window and the Tally say what is so](375-the-hero-window-and-the-tally-say-what-is-so/spec.md) (a skill grows by its own use; paragon points below the fold are said above; Reset says gold and what it keeps; skill ranks leave the Session page; empty words centred; the defeat note's plain level line): landed ([#381](https://github.com/zakpruitt/colony/pull/381)), provisional | 361, 364 |
| 376 | [The defeat note leaves holding to Orders](376-the-defeat-note-leaves-holding-to-orders/spec.md) (`Hold here` leaves the defeat note: a beaten party already keeps away by itself, and the order stays in Orders; the note offers talent points, a hero to train and an upgrade, all three when all apply): landed ([#375](https://github.com/zakpruitt/colony/pull/375)), approved 2026-12-25 | 041, 046, 224, 365 |
| 377 | [The harness in parts](377-the-harness-in-parts/spec.md) (`tools/dev.py`, 2,389 lines of a function a rule, becomes a package with a table for each thing that is added; the tool tests play each run of the game once; CI is one job with a row a command; the game does not change): landed ([#376](https://github.com/zakpruitt/colony/pull/376)), provisional | 077, 186, 327, 328 |
| 379 | [Game pieces said once](379-game-pieces-said-once/spec.md) (what stands in the Camp's scene has one base and one list; the class drawers' rings, the monsters' blade trails, a figure in a window and the small pictures are each made one way; nothing on screen changes): landed ([#377](https://github.com/zakpruitt/colony/pull/377)), provisional | 175, 188, 191, 251, 306, 377 |
| 380 | [Tests that share](380-tests-that-share/spec.md) (what every monster, class, drawn ability, figure and game is held to is one test over all of them; 260 numbers the game came to leave 36 scripts for one record and one command; each helper has one home and the harness keeps it so; 10,000 lines fewer, and the suite takes five minutes on Zak's machine, not seven): landed ([#379](https://github.com/zakpruitt/colony/pull/379)), provisional | 186, 328, 377, 379, 381 |
| 381 | [A letter measured once](381-a-letter-measured-once/spec.md) (a hero's window is made in 7 ms, not 46, and the main scene in 195, not 340: a letter's width, a tooltip's place in its list and who hears which event are each worked out once; nothing on screen changes): landed ([#378](https://github.com/zakpruitt/colony/pull/378)), provisional | 058, 061, 198, 379 |
| 382 | [Every talent counts](382-every-talent-counts/spec.md) (burns, bleeds and mends add up, so a second one is no longer lost: seven talents gave under a tenth of what they say; a short stun no longer cuts a long one; what lands around a target lands though it fell; the Knight begins a Whirl only with an enemy in reach; amounts trimmed so the pace stays): landed ([#382](https://github.com/zakpruitt/colony/pull/382)), provisional | 050, 125, 348, 361 |
| 383 | [Attack speed is what it says](383-attack-speed-is-what-it-says/spec.md) (a point of Quickness is 3% more strikes: ten gave a Rogue 17% and a Knight 23%; haste and slow are no longer rounded to a tenth of a second; an upgrade or a draught counts in the fight under way): landed ([#383](https://github.com/zakpruitt/colony/pull/383)), provisional | 016, 029, 051, 268, 382 |
| 384 | [A beaten party steps back](384-a-beaten-party-steps-back/spec.md) (four recruits swapped in on stage 12 fell there up to 564 times in three game hours, and a load or a wipe stood a weak party up deeper than where it was sent; a party beaten on a safe stage goes one further back until it finds one it can hold; a party that holds its stages notices nothing): landed ([#385](https://github.com/zakpruitt/colony/pull/385)), provisional | 005, 014, 049, 342, 352 |
| 385 | [Room in the largest files](385-room-in-the-largest-files/spec.md) (the HUD, the goals, the showcase's moments, a stage's decoration and the script the balance numbers come from stood within 70 lines of the 1,000 a file may have; each is split by job and held there; the windows ask one place for a scroll box; nothing the game does changes): landed ([#386](https://github.com/zakpruitt/colony/pull/386)), provisional | 377, 379, 381 |
| 386 | [Words that lead where they say](386-words-that-lead-where-they-say/spec.md) (`Buy an upgrade` opens the Camp at that upgrade; the tally and the away report leave out what came to nothing; the countdown does not promise a stage whose way the guardian bars): landed ([#387](https://github.com/zakpruitt/colony/pull/387)), provisional | 385 |
| 387 | [One LEVEL UP for the party](387-one-level-up-for-the-party/spec.md) (heroes who level on the same tick share one word over the middle of them, clear of the fight; it was a ladder of four, the lowest on the numbers; `Learned …` keeps clear of the names): landed ([#388](https://github.com/zakpruitt/colony/pull/388)), provisional | 205, 304, 316 |

### Four roles, one hero each (2026-12-27 on)

Zak chose a party of one tank, one damage hero, one support and one healer, always, and approved the plan: the roles
and the Camp's four spots (388 to 390); monsters go for the tank; healing that grows; buffs; the Mage brought up to
the Rogue; guardians that hit harder with no clock; equal pay in every area; the hours fitted. The new heroes drawn on
the roster page waited then; they are the next heading. On the evening of 2026-12-27 Zak authorised an unattended run for all of it: "make all the code
changes necessary to enforce this 4 party 4 roles requirement", "rigid but flexible", "change any other game mechanics
that may need to support this change going forward", with up to five Opus lanes at once. So these are provisional, land
on `dev` and wait for his playtest. 388 to 390 share most of their tests, so they are built one after another; beside
them runs one lane in `sim/combat/` at a time.

| Spec | Status | Depends on |
|---|---|---|
| 388 | [The Ranger leaves](388-the-ranger-leaves/spec.md) (damage had three heroes for two places; everything only the Ranger used goes with it, and Trapspotter passes to the Tinker): landed, provisional ([#391](https://github.com/zakpruitt/colony/pull/391)) | 387 |
| 389 | [One hero for each role](389-one-hero-for-each-role/spec.md) (Tank, Damage, Support, Healer; a new game starts with the Knight, the Rogue, the Bard and the Cleric, and the Mage is found; an older save is set aside): landed, provisional ([#394](https://github.com/zakpruitt/colony/pull/394)) | 388 |
| 390 | [Four spots at camp](390-four-spots-at-camp/spec.md) (a row for each role in place of three groups and a two-step swap: any number of heroes to a role, one click swaps): landed, provisional ([#396](https://github.com/zakpruitt/colony/pull/396)) | 389 |
| 391 | [Every party, measured](391-every-party-measured/spec.md) (one command says at what level every party of four roles beats each guardian, what each role is worth and what each hero does a second; the specs that balance the roles are fitted with it): landed, provisional ([#390](https://github.com/zakpruitt/colony/pull/390)) | 387 |
| 392 | [Monsters go for the tank](392-monsters-go-for-the-tank/spec.md) (while the tank stands every ordinary blow is aimed at it; the taunt has no job left and goes): landed, provisional ([#389](https://github.com/zakpruitt/colony/pull/389)) | 387 |
| 393 | [The tally credits a buff to whoever gave it](393-the-tally-credits-a-buff/spec.md) (the part of a blow that a song or a mark added counts for the support, not for the one who struck): landed, provisional ([#392](https://github.com/zakpruitt/colony/pull/392)) | 387 |
| 394 | [Healers heal, supports help, the Mage keeps up](394-healers-heal-and-supports-help/spec.md) (healing grows a level, the Bard's songs speed up and strengthen the party from the first, the Tinker's mend becomes a buff, the Mage brought up to the Rogue): landed, provisional ([#397](https://github.com/zakpruitt/colony/pull/397)) | 389, 392 |
| 395 | [Guardians grow furious, and the clock goes](395-guardians-grow-furious/spec.md) (no fight is lost to the time; a guardian hits 30% harder every ten seconds, too hard for anyone but a tank, and its big move is the healer's to mend): landed, provisional ([#398](https://github.com/zakpruitt/colony/pull/398)) | 392, 394 |
| 396 | [Equally hard stages pay the same](396-equal-pay/spec.md) (the deep stages of the three older areas pay as much as Ember Deep's; the first way through as before): landed, provisional ([#393](https://github.com/zakpruitt/colony/pull/393)) | 387 |
| 397 | [The four roles, fitted](397-the-four-roles-fitted/spec.md) (the last upgrades priced for hour 250 again; CI fails a change that makes any party of four roles a trap or any role not matter; the Witch Doctor's healing grows by two a level; the wiki read from end to end): landed, provisional ([#400](https://github.com/zakpruitt/colony/pull/400)) | 390, 394, 395, 396 |
| 398 | [Heroes at camp keep up](398-heroes-at-camp-keep-up/spec.md) (whoever waits at camp stands at the level of the party, and the Drill Yard goes; Zak, 2026-12-27: "yes if you think its good"): landed ([#401](https://github.com/zakpruitt/colony/pull/401)) | 390, 394, 395, 397 |
| 399 | [A blow says what dealt it](399-a-blow-says-what-dealt-it/spec.md) (the battle names the ability behind every blow and heal, so the tally stops filing later landings under `Strikes`, and the class that guessed it goes): landed, provisional ([#395](https://github.com/zakpruitt/colony/pull/395)) | 393 |
| 400 | [A name makes room for a number](400-a-name-makes-room-for-a-number/spec.md) (a move's name that has been read goes when a damage number needs its place; the new four name more moves than the old and hid more numbers than 296 allows): landed, provisional ([#399](https://github.com/zakpruitt/colony/pull/399)) | 394, 399 |
| 401 | [The long game after the roles](401-the-long-game-after-the-roles/spec.md) (the Deep Maw's later stands fall at hours 30, 60 and 95 again, where the roles made it 45, 115 and never; the level said for them is true; trips and the last prices fitted to three at camp): withdrawn, 420, 416 and 417 do its work | 397, 398 |

### The whole cast (2026-12-27 on)

Zak, evening of 2026-12-27: "i really like the charmer. ok lets move onto implementing the new characters and removing
the old ones and getting this all ready to go before we move onto hero quests." Thirteen heroes: tanks Knight,
Shellback, Charmer; damage Rogue, Mage, Reaper, Enforcer; supports Bard, Lamplighter, Clockmaker; healers Cleric,
Druid, Shepherd. The Tinker and the Witch Doctor leave. An unattended run, as the one before it: these are provisional
(398 has Zak's own yes), land on `dev` and wait for a playtest.

The order: a hero becomes its own files (402), the rules the designs ask for (403), the eight figures (404) and how they
move (405, 419), and guardians that no party can stun without end (420, which takes the later guardians of 401 with it);
then each hero whole, a lane each (406 to 413), not in play until all stand. Beside them the Camp gets room for nine
waiting (416). Then the eight come into play (414) and the two leave (421), and last come the outfits (415), the numbers
fitted once for the whole cast (417) and the wiki (418); beside those two, what the eight's looks share gets one home
(423). The designs are the roster page Zak judged, `.shots/roster_page/` on Zak's machine; each hero's spec holds what
it needs of it.

| Spec | Status | Depends on |
|---|---|---|
| 402 | [A hero is its own files](402-a-hero-is-its-own-files/spec.md) (a new hero is added by its own files, not by a line in 25 tests and five tables; it may stand in the data while it is built, and the game speaks of it only once a cache may hold it; the eight stand there, unfinished): landed, provisional ([#403](https://github.com/zakpruitt/colony/pull/403)) | 397 |
| 403 | [New words for what a move does](403-new-words-for-what-a-move-does/spec.md) (hits turned critical, an enemy blinded, the clock stopped so that every blow lands as it starts again, a blow repeated, a blow taken back, damage kept and paid back; a status nobody ever used goes; no fight of today changes): landed, provisional ([#402](https://github.com/zakpruitt/colony/pull/402)) | 397, 399 |
| 404 | [The eight new figures](404-the-eight-new-figures/spec.md) (the heroes Zak picked stand in the game as drawn on the roster page: colours, ribbons, portraits, the pictures of their artifacts, and the other poses their moves are drawn in): landed, provisional ([#404](https://github.com/zakpruitt/colony/pull/404)) | 402 |
| 405 | [How the eight stand](405-how-the-eight-stand/spec.md) (the Charmer's scarf is a live snake, the Reaper comes apart into mist, the Shellback's eyes go their own ways, the Shepherd has its lamb and the Enforcer its puck; a moving material and idle extras for each of the eight): landed, provisional ([#405](https://github.com/zakpruitt/colony/pull/405)) | 404 |
| 419 | [How the eight strike](419-how-the-eight-strike/spec.md) (an ordinary strike of each hero's own: the snake bites, the shell goes out on a string of slime, the lamb takes a run at it; what a strike does stays as it is): landed, provisional ([#412](https://github.com/zakpruitt/colony/pull/412)) | 404, 405 |
| 420 | [What a guardian withstands](420-what-a-guardian-withstands/spec.md) (after a stun a guardian shakes the next ones off for 5 seconds, where it was stunned for up to half of a fight; a later guardian's damage grows more slowly; as hard as before where each first stands): landed, provisional ([#407](https://github.com/zakpruitt/colony/pull/407)) | 398, 403 |
| 406 | [The Shellback](406-the-shellback/spec.md) (a tank that keeps the damage it takes and pays it back: Duck In, Rollout, Slick, Give It Back): landed, provisional ([#409](https://github.com/zakpruitt/colony/pull/409)) | 402, 403, 404, 405, 420 |
| 407 | [The Charmer](407-the-charmer/spec.md) (a tank with a live snake: Shed Skin, Big Softy, Snake Dance, Swallowed Whole): in-progress | 402, 403, 404, 405, 420, 411 |
| 408 | [The Reaper](408-the-reaper/spec.md) (damage to a whole line: Out of the Mist, Sow and Reap, The Last Straw, Harvest Moon): in-progress | 402, 403, 404, 405, 420 |
| 409 | [The Enforcer](409-the-enforcer/spec.md) (damage with a puck, a shoulder and fists: Slap Shot, Into the Boards, Drop the Gloves, Hat Trick): in-progress | 402, 403, 404, 405, 419, 420, 411 |
| 410 | [The Lamplighter](410-the-lamplighter/spec.md) (a support that turns hits critical: Lit Ground, Moths, Dazzle, Pass the Flame): landed, provisional ([#411](https://github.com/zakpruitt/colony/pull/411)) | 402, 403, 404, 405, 420 |
| 411 | [The Clockmaker](411-the-clockmaker/spec.md) (a support that finds more time: Wind Up, Once More, Turn It Back, Stop the Clock; and a move may say one small word): landed, provisional ([#408](https://github.com/zakpruitt/colony/pull/408)) | 402, 403, 404, 405, 420 |
| 412 | [The Druid](412-the-druid/spec.md) (a healer whose heals grow: Seedling, Barkskin, Old Oak, Great Stag): in-progress | 402, 403, 404, 405, 420 |
| 413 | [The Shepherd](413-the-shepherd/spec.md) (a healer with wool, milk and sheep: Fleece, Warm Milk, Counting Sheep, The Whole Flock): in-progress | 402, 403, 404, 405, 419, 420 |
| 422 | [A few parties stand for all](422-a-few-parties-stand-for-all/spec.md) (with the whole cast there are 108 parties; the checks play twelve, in which every two heroes of different roles meet): landed, provisional ([#414](https://github.com/zakpruitt/colony/pull/414)) | 420 |
| 414 | [The whole cast comes in](414-the-whole-cast-comes-in/spec.md) (the eight can be found, and the wiki tells of each with its clips): provisional | 406 to 413, 416, 422 |
| 421 | [The two leave](421-the-two-leave/spec.md) (the Tinker and the Witch Doctor go, with everything that was theirs; an old save does not load): provisional | 414 |
| 415 | [Outfits for the eight](415-outfits-for-the-eight/spec.md) (two colourways and an effect for the first ability of each, as today's heroes have): provisional | 404 to 413 |
| 423 | [What the looks share](423-what-the-looks-share/spec.md) (what several of the eight's builders each wrote for their own hero gets one home; nothing seen changes): provisional | 407 to 413, 415, 421 |
| 416 | [The Camp with the whole cast](416-the-camp-with-the-whole-cast/spec.md) (nine have a place in the camp and on the Heroes tab, and three at a time go gathering): landed, provisional ([#406](https://github.com/zakpruitt/colony/pull/406)) | 398, 402 |
| 417 | [The whole cast, fitted](417-the-whole-cast-fitted/spec.md) (108 parties within 5 levels of each other, the nine found one after the other through the first 18 hours, the game as long as it is meant to be): provisional | 414, 421, 422 |
| 418 | [The wiki with the whole cast](418-the-wiki-with-the-whole-cast/spec.md) (the new rules told once, the numbers and looks as they ended, every page read): provisional | 415, 417, 421 |
