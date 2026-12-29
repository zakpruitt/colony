# Druid combat checklist

The Druid plants something and lets it grow. What it plants is seen to grow, on whoever the heal is for, so that a player can tell from the picture alone that the heal is on its way: a sprout with one more leaf at every beat, bark that closes, a tree with a light going up its trunk. Its flowers, bark and leaves are small and in front, on the one that has them. The oak and the stag are the biggest things any hero draws: they are made of light and stand behind all the figures.

## Seedling

- [x] **Seedling** (`seedling`) flicks a seed from the log onto the weakest ally's head. A sprout comes up there, then two leaves, then a bud, a step higher with each heal. On the last beat it opens into a flower as big as the head it stands on, light falls from it down the ally, and the petals fly. If the ally falls the plant stands on the floor there for what it has still to do, and withers.
- [x] **Two Seeds** (`two_seeds`) flicks a second one onto another ally, whose flower opens with the last of its own mending, on the same beat as the first.
- [x] **Dandelion** (`dandelion`) opens them as dandelion clocks. A parachute floats from the first of them to every ally and sinks onto its head with the heal.
- [x] **Pollen** (`pollen`) lets a cloud out of the bud that is at the enemies as the flower opens. They draw breath as it comes, and each sneezes, big ones less.
- [x] **Blooms Twice** (`blooms_twice`) closes the bare clock to a bud, which bursts into a flower with the second heal.
- [x] **Snapdragon** (`snapdragon`) gives the bud jaws. They yawn on the ally's head, dart out on a thorny stalk, wide open, snap shut on the nearest enemy at each of the three bites, and are drawn back.

## Barkskin

- [x] **Barkskin** (`barkskin`) brings plates of bark from all round, which slam shut on the ally from the feet up. Each blow it takes knocks a chip off and shakes it, on the side the blow came from. Once the shield is used up the last thin layer stays on, and takes no more. On the beat it flies apart, and a green light runs up the ally with the heal.
- [x] **Sap** (`sap`) runs bright drops down both sides inside the plates.
- [x] **Splinters** (`splinters`) sends its plates off as shards just before the beat. They are in every enemy with it, and stick there for a moment.
- [x] **Shelter** (`shelter`) stands one plate in front of each of the others, until its shield is used up or its time is over.
- [x] **Evergreen** (`evergreen`) closes thinner plates on the ally again, a small leaf on each, for the second shield. They fall to pieces at the end of it.
- [x] **Heartwood** (`heartwood`) runs the rings of a tree outwards through the plates for as long as the ally hits harder.

## Old Oak

- [x] **Old Oak** (`old_oak`) plants the log. Lights run along the floor to the middle of the party, and an oak made of light grows out of it there: its trunk, its boughs, then a crown as wide as the party stands. The crown is bright as it opens. Before each heal a light goes up the trunk and through the leaves. On the beat it is on every ally, and falls to its feet, and leaves come down. Between two heals the crown stands dark and calm, so that the names and numbers in front of it can be read. After the last of what it does the oak goes from the top down.
- [x] **Squirrel** (`squirrel`) sits one on a bough on the enemies' side. It winds up and throws, and each of its five nuts is at the nearest enemy with its blow, and drops off it.
- [x] **Falling Leaves** (`falling_leaves`) rocks one big leaf down onto each ally's head, there as the shield comes up.
- [x] **Another Ring** (`another_ring`) makes the trunk one ring thicker with every heal, bright at first, and lets it stand for two more.
- [x] **Cool Shade** (`cool_shade`) reaches the crown's shade out over the enemies and drops it on each of them as they weaken. The oak stands for as long as they are weak.
- [x] **Ripe Acorns** (`ripe_acorns`) drops an acorn on each ally's head with the last heal, and it bounces off.

## Great Stag

- [x] **Great Stag** (`great_stag`) opens a ring of light behind the Druid. A stag of light comes out of it and runs through the party, leaves whirling up round each ally as it heals them, lowers its antlers and charges through every enemy. They hop as it strikes, big ones less. Grass and leaves fly in its track, which glows on the floor for a moment. A guardian shudders and stays on its feet, whatever the move does to the others.
- [x] **The Herd** (`the_herd`) runs two hinds behind it, half its size, each through the enemies as its own blow lands. A few leaves more go up round the allies.
- [x] **Trample** (`trample`) presses each enemy flat on the floor with hoof marks on it, for as long as it is stunned.
- [x] **Fresh Grass** (`fresh_grass`) brings grass up along the floor wherever the stag has run. It sways, and lights up with every heal, for as long as it mends.
- [x] **Round Again** (`round_again`) has the stag rear past the last enemy, where the room is high enough, turn and come back the same way: through the enemies, through the party, and into the ring.
- [x] **On the Horns** (`on_the_horns`) takes the strongest enemy up on its antlers. It turns over in the air and comes down where the others lie.

See acceptance test 412 for what each shows and when, and for how every move lets go of whoever it has hold of. The pieces the moves share are the pictures of light in the class's colours (`DruidStamp`), the leaves that fall (`DruidLeaves`), the plant (`DruidPlant`, `DruidJaws`), the bark (`DruidBark`), the oak (`DruidCrown`, `DruidSquirrel`, `DruidWindfall`) and the stag (`DruidDeer`, `DruidRun`, `DruidGrass`, `DruidTrampled`).
