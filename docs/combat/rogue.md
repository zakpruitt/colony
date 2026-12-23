# Rogue combat checklist

Each check covers an ability or talent in `data/abilities`. The Rogue draws short cuts on specific targets. A wind-up lives with the preparing fighter and disappears on interruption. A later strike only plays when the landing book reports a recipient.

## Crossed Fangs

- [x] **Crossed Fangs** (`crossed_fangs`) parts twin blades at the hand and leaves three leaning, hooded afterimages. The first cut flashes alone, the second completes the X, then the wound cools and drips.
- [x] **Third Fang** (`third_fang`) cuts horizontally through the X, carrying its tip beyond the wound.
- [x] **Deep Cuts** (`deep_cuts`) keeps the mark for the longer bleed and draws two pulsing runs of blood down its lower arms.
- [x] **Opening** (`opening`) closes a pair of targeting brackets around the vulnerable enemy.
- [x] **Flurry** (`flurry`) strikes from four different angles. Each short cut flicks a hot tip through the target on its own hit.
- [x] **Exposed** (`exposed`) snaps the weapon above the cut into two falling pieces to show reduced damage dealt.

## Fan of Knives

- [x] **Fan of Knives** (`fan_of_knives`) spreads five blades in the hand. Each knife arcs with a turning guard and a white point. Three stick in the main enemy, two stick in the floor and each other enemy hit takes a blade.
- [x] **More Knives** (`more_knives`) reverses the spread and flight heights on the second throw, planting the second pair farther forward.
- [x] **Barbed Tips** (`barbed_tips`) hooks the upper and lower blades back out of the wound, leaving two blood trails on each bleeding enemy.
- [x] **Pinning** (`pinning`) drives two tethered knives down beside each slowed fighter.
- [x] **Knives in the Floor** (`knives_in_the_floor`) holds the blades in place and flashes them on each of three pulses. Two rising edges sweep out to the patch radius.
- [x] **Hamstring** (`hamstring`) snaps opposing blades shut at the head of each stunned fighter while the shared stars circle.

## Shadowstep

- [x] **Shadowstep** (`shadowstep`) folds shadow around the feet. Smoke and a floor streak lead to a hooded glint behind the weakest enemy. A dim shape of the Rogue stands there at the stab, and a black slash with a hot leading edge crosses the target as a knife with a crossguard strikes from behind, while the real sprite stays in formation.
- [x] **Slip Away** (`slip_away`) leaves a slipping eye and a trail of wisps moving behind the Rogue throughout the dodge window.
- [x] **Throat Cut** (`throat_cut`) opens a high horizontal wound. Two lines run down it as the bleed starts.
- [x] **Cull** (`cull`) adds a longer, forked second stab. The blade thickens when this blow outweighs the first, and stays white on a kill. Damage comes from the received blows because the event does not expose the low-health multiplier separately.
- [x] **Twist the Knife** (`twist_the_knife`) turns the blade and guard a quarter-turn on the next stab.
- [x] **Smoke Bomb** (`smoke_bomb`) spreads low smoke across the affected radius. Broken blades fall over the weakened enemies.

## Red Thread

- [x] **Red Thread** (`red_thread`) whirls a hooked blade, throws it on a sagging line, draws the line taut and white at the pull as a black, hot-edged cut opens across the target and blood is thrown back along the line, then whips it back in an arc.
- [x] **Longer Thread** (`longer_thread`) leaves three moving blood trails at the renewed wound after the pull, lasting for the renewed bleed.
- [x] **Barbed** (`barbed`) raises three bright hooked teeth along the line at each of the three cuts.
- [x] **Snare** (`snare`) tightens a crossed loop around the slowed target.
- [x] **Rip** (`rip`) splits two plates of armour apart on the last tug.
- [x] **Tangle** (`tangle`) threads a traveling light to each nearby fighter reached by the slow and binds each with its own loop.

See `test_melee_choreography` for spark-free geometry and cancellation checks, and acceptance test 151 for timing, landing recipients, blade counts and cleanup.
