# Charmer combat checklist

The Charmer is hard to hit, and its snake does the work: a player sees blows go at a skin and miss, and a big snake that is fond of everybody. The snake is one, whatever it does: black with yellow stripes and a dim edge, on the hood while nothing goes on, and taken from there for as long as a move has it. It grows for Big Softy and Swallowed Whole. What is big and black lies on a canvas that gives no light, as the glow would turn it grey; only stripes, eyes and frost shine.

A stun, a fall, another ability and the end of the fight give the figure and the snake back at once. A step and a strike of its own end only the pose with the flute. What the snake has sent out, or has in it, still lands where it is seen.

## Shed Skin

- [x] **Shed Skin** (`shed_skin`) lets an outline run down over the Charmer from the top. At the use it hops half a tile back out of that, and an empty skin with two holes for eyes stands in its place, which leans over and sheds bits at every blow. Then the skin falls in, a `?` stands over the nearest enemy, and the snake shoots along the line and bites whoever is near.
- [x] **Spare Skin** (`spare_skin`) brings a second, thinner outline up round the figure. It trembles at a blow and goes to pieces with the shield.
- [x] **Itchy** (`itchy`) sends flakes of the skin at each enemy beside it, three times, with a small star where they sting.
- [x] **Good as New** (`good_as_new`) lights the stripes of the snake one after another, from its head to its tail.
- [x] **Paper Thin** (`paper_thin`) has the skin burst into scraps, and one sticks over the face of each for as long as it is blind.
- [x] **Loose Fit** (`loose_fit`) hangs loose folds on the arms of every enemy that hits softer.

## Big Softy

- [x] **Big Softy** (`big_softy`) sends the snake round the party, bigger and bigger, until it lies there in two loops, half of each before the heroes and half behind, with their heads looking out. Its own head is over the end the enemies are at and flicks its tongue. A blow that a shield takes ripples along its back, and scales fly off. As the last shield ends it draws together into a scarf.
- [x] **Another Loop** (`another_loop`) adds a third loop, and the head looks over the top of it.
- [x] **Cold Blood** (`cold_blood`) turns its stripes pale, with frost that glints on them, and cold air runs along the floor round the feet of whoever it slows.
- [x] **Tight Squeeze** (`tight_squeeze`) brings a loop up round the feet of each enemy that came too close and closes it three times. They are pressed thin; a guardian shudders.
- [x] **Head on Your Lap** (`head_on_your_lap`) lays the head, asleep, on the top loop beside the ally that mends, for as long as it mends.
- [x] **Tail End** (`tail_end`) shoots the tail out along the floor under their feet and lays them on their backs.

## Snake Dance

- [x] **Snake Dance** (`snake_dance`) lifts the flute. Notes float over to every enemy, the snake sways out over the hood, and they sway along with a spiral before their eyes. On the last note the snake shoots along the line and bites every one of them, and they hop. Over a step or a strike the flute is down, and the tune goes on.
- [x] **Second Verse** (`second_verse`) keeps them swaying after the bite, two notes going round each head, and has the flute up again.
- [x] **Off Key** (`off_key`) bends the notes, which burst on their heads.
- [x] **Slow Number** (`slow_number`) hangs long low notes round their feet, on a slow wave, for as long as they are slowed.
- [x] **Two Left Feet** (`two_left_feet`) has those who stand beside each other come together and knock heads under a star. One alone falls on its back.
- [x] **Fangs Out** (`fangs_out`) brings two long white fangs down over each of them.

## Swallowed Whole

- [x] **Swallowed Whole** (`swallowed_whole`) rears the snake up, grows it to a head as big as a barrel and closes that over the strongest enemy (`GULP`). Nobody stands there any more. A round lump with two eyes goes over the hood and down behind the Charmer's back, a step every half second, comes up again and flies out at the nearest of the others, slime bursts on everyone the blow reaches, and they are thrown off their feet. A guardian is too big: the snake winds round it twice, looks it in the face, presses at every step, and springs open with a slap. If it shook the stun off, the snake bites into it and shakes.
- [x] **Chew First** (`chew_first`) squeezes the lump at every step: its eyes shut and slime flies.
- [x] **Big Mouth** (`big_mouth`) swallows another along with it: two lumps, and two that fly out.
- [x] **Full Up** (`full_up`) lights the stripes one by one, from whoever is in the snake to the hood, once a second, on the scarf too.
- [x] **Excuse Me** (`excuse_me`) sends a ring of bubbles out with the blow, as far as it stuns.
- [x] **Aftertaste** (`aftertaste`) leaves two rows of tooth marks on the one that bleeds, as big as it is. They flash white as it hurts.

Whoever is in the snake when that is cut short is coughed up, falls on its back in its own place and is up again as the blow lands. One that dies in there shuts its eyes, and a ball of slime flies out in its place.

See acceptance test 407 for what each shows and when, and for how every move lets go of the snake. The pieces the moves share are the snake as it is painted (`CharmerSnake`), its neck out from the hood (`CharmerNeck`), its jaws round whoever it bites (`CharmerJaws`), the light on the scarf (`CharmerStripes`), where an enemy's body and eyes are (`CharmerFaces`), and what is painted in one stroke (`CharmerInk`), unlit (`CharmerUnlit`) or behind the figures (`CharmerBehind`).
