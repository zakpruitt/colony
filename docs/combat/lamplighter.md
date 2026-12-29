# Lamplighter combat checklist

One lantern, and its light lent to the others. It shows on whoever is better or worse off for it: what an ally holds shines, moths sit on the one every hit is harder on, stars turn before the eyes of those who miss, and a flame burns on each weapon that is keener. The shapes are thin and the flashes short, so the numbers stay readable over them.

What it has sent out goes on whatever becomes of the Lamplighter. A stun, a fall and another ability end only the light still gathering in the lamp. What shines on somebody is out at once when that one falls, and a moment after the fight is won.

## Lit Ground

- [x] **Lit Ground** (`lit_ground`) draws motes into the lamp and drops a streak of light at the ally's feet, there as the ability is used. A pool opens on the floor, with a low dome of light over it and motes going up. It goes along with an ally that still runs in, and lies where that one first stands. What the ally holds shines, and each critical hit throws a few sparks.
- [x] **Room for Everyone** (`room_for_everyone`) runs the pool out along the floor under the whole party, with a small dome over each. All their weapons shine.
- [x] **Come Along** (`come_along`) hangs a small light over the ally's head, and a beam falls from it to the pool. Both go wherever the ally goes, for longer.
- [x] **Night Light** (`night_light`) makes the motes half as fast, and twice as big for as long as the ally mends.
- [x] **Flying Sparks** (`flying_sparks`) lets one spark at a time jump out of the pool in an arc. It is at the nearest enemy as its blow lands, and ends in a small star.
- [x] **Last Flare** (`last_flare`) draws the pool together and turns it white. It runs out along the floor in a low crest, and flares up at the feet of every enemy as it burns them.

## Moths

- [x] **Moths** (`moths`) empties the lantern. They leave it one after another, fly over in loops and sit on the strongest enemy, the first of them there with the mark. Their wings open and close, and at each hit on it they flutter up and settle again. They fly home as the mark ends or the enemy falls, and until then the lantern has none.
- [x] **Second Cloud** (`second_cloud`) sends a smaller lot to another enemy.
- [x] **Wing Dust** (`wing_dust`) lets fine dust fall round the eyes of the one they sit on, for as long as it misses.
- [x] **The Big Moth** (`the_big_moth`) sends one as big as a hero's head as well. It circles before the enemy. At each of its three blows it dives through and comes up on the far side, dust flying off its wings.
- [x] **Moth-Eaten** (`moth_eaten`) eats small black holes into the enemy, just inside its outline, one more each second.
- [x] **To the Next Light** (`to_the_next_light`) has them fly on to another enemy in place of going home, the first there as that one is marked. If theirs falls before that they are off at once, and fly round the next until they may sit.

## Dazzle

- [x] **Dazzle** (`dazzle`) draws rays into the lamp, and opens its shutter for one hard flash: white at the lamp, long thin rays, the longest toward the enemies, and a ring. The floor lights up, but for the shadows of all who stand on it, which are thrown away from the lamp. Small stars turn before the eyes of each enemy it has blinded. One that misses has struck the other way: it swings round with its blow, and the blow comes down behind it. A guardian only shudders.
- [x] **Double Flash** (`double_flash`) has the shutter go once more as the second flash lands.
- [x] **Wrong One** (`wrong_one`) sends each enemy at the one beside it, there as the blow lands. One alone swings a blow all the way round itself, which ends on its own head.
- [x] **Behind the Light** (`behind_the_light`) stands a thin bright rim before each ally until its shield is gone.
- [x] **White Hot** (`white_hot`) leaves a glowing edge on the side of each enemy that the rays fell on. It burns away with the burn.
- [x] **Long Shadows** (`long_shadows`) has each enemy's own shadow stand up behind it, taller than its owner, and hold it by the arms until the stun ends.

## Pass the Flame

- [x] **Pass the Flame** (`pass_the_flame`) lets the flame in the lamp grow, and two leave it. One goes over to the enemy and burns there. The other hops onto what the nearest ally holds, and from that one to the next, until all four burn. Whoever it has yet to come to has an ember already, for they are keen from the first moment. The flames die down before they are out, and each blow of a weapon that burns leaves sparks.
- [x] **Hotter and Hotter** (`hotter_and_hotter`) makes the flames on their weapons twice as tall.
- [x] **Keep It Going** (`keep_it_going`) takes the flame round a second time as it begins to die down.
- [x] **Warm Hands** (`warm_hands`) lets motes go up from their hands for as long as they mend.
- [x] **Jumping Flame** (`jumping_flame`) has it hop along the enemies as it did along the party.
- [x] **Last Throw** (`last_throw`) has them throw what is left of their flames, one after another, in four small arcs. A weapon that has thrown its flame is dark until the second round lights it again.

See acceptance test 410 for what each card promises second by second, the beat each shape is seen on, and how it all lets go. What the looks share is the light on a weapon (`LamplighterWeapons`), what they find on a monster's body, such as its eyes, its edge and where a moth can sit (`LamplighterBody`), and the canvas behind the figures (`LamplighterBehind`).
