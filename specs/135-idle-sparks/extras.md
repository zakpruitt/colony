# Each class's idle extras, as the approved mock-up draws them

Copied from the notes taken when the class sheet's figures were extracted. `t` is seconds; "feet" is the
canvas pivot 15,31; "tip" is the class's weapon tip; rates are per second; numbers in brackets are line
numbers in the mock-up's source and can be ignored. Eye blinks, the head bob, the Tinker's lamp and the
drone are spec 134's or not built; they are listed here only because the notes list them.

Weapon tips, in each class's `weapon` part at rest (canvas pixels): knight 20,2; mage 20,2; rogue 20,11;
cleric 20,4; ranger 24,15; bard 22,14; tinker 20,8; witch_doctor 22,3.

- **Eyes blink** (351): eye pixels turn `fill` while `(t + 1.37 id) mod (3.1 + 0.6 (id mod 3)) < 0.11`
  (ids: knight 1, mage 2, cleric 5, rogue 6, ranger 12, bard 13, tinker 14, witch 15). Hit: whole figure
  ICE e2ffff for 0.08 s (the game has its own flash shader).
- **Head bob** in the cards: `head = sin(4.6t) > 0.3 ? 1 : 0` px, applied to head, arm (and so weapon) and the
  cloth anchor together; arm sways `4 sin(3t)` degrees (184).
- **knight**: a white glint climbs the blade, weapon pixel (21, 20 -> 2) over 0.45 s every 2.6 s; sparks rise
  off the blade (5/s, from tip + (0..2, 0..18)).
- **mage**: seven stars twinkle at fixed sprite points, head (16,4) (14,7), body (11,24) (18,27) (12,28)
  (15,25) (19,23), phases 0, 2.1, 1.2, 3.3, 5.1, 0.6, 2.7: `q = sin(1.7t + 2.3 ph)`, shown for q > 0.1, hot
  when q > 0.8 else `<id> x (0.5 + 0.5q)`. Two motes orbit the orb tip, ellipse 6 x 2.4, 2.6 rad/s, hot and
  base. A falling star (thin ray) from above the hat 0.45/s, origin feet + (-16..2, -46..-38), off the canvas.
- **rogue**: a white glint runs up the blade, weapon (19 -> 20, 18 -> 11) over 0.3 s every 3.1 s; a blood drop
  falls from tip + (1,8) 1.3/s and sticks on the floor, cooling to cave colour 1 over 1.5 s; dark 2 px shards
  drift back near the feet 4/s.
- **cleric**: four sparks wheel round the sun (the tip) at radius 7, 0.9 rad/s, hot and base alternating;
  motes rise from the tip 3/s; glints (white cross, 0.4 s) open on the robe 1.1/s in feet + (-6..8, -30..-6).
- **ranger**: three fireflies (bloom only, no pixel) circle feet + (-2, -16) at radii 12-18 x 8-12; a leaf
  falls 0.9/s from feet + (-10..6, -30..-24). The pet does not move.
- **bard**: a note every 0.55 s from feet + (2..12, -24), drifting up-right for 1.1 s; drawn as six pixels
  (401): two along the foot, a three-pixel stem, a hot flag of two.
- **tinker**: the pack lamp, body pixel (7,14) (the antenna's `O`), shows `tinker_dim` while `t mod 1.3 > 0.3`,
  so the sheet's hot pixel is lit only 0.3 s in 1.3; a burst of four falling sparks from the pack 0.9/s.
  The **drone** bobs `round(2 sin(3.2t))` px and is drawn at the hero's feet without its lean or squash (357);
  its blades are drawn one row above it (canvas y 2 + bob), alternating frames at 22 fps: x 1..7 on one
  frame (all seven), x 2,3,5,6 on the other, in `tinker`.
- **witch_doctor**: three spirits orbit the skull staff tip, centre tip + (0,2), ellipse 8 x 3.6, 2.1 rad/s,
  each a four-pixel tail (head hot, tail `<id> x (1 - 0.25 q)`), wobbling `1.5 sin(1.3t + i)`; smoke rises
  off the hat 3/s from feet + (-3..3, -31).
