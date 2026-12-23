// One area's side of the passage a party walks between two areas (JourneyPassage). While it is
// the area ahead, only what a front has passed is drawn, thinning out over width pixels in the
// world's ordered dither (AmbienceMood.DITHER); and what is drawn in PropLight.HOME's colours
// is shown in the area's own, as AmbienceSwap shows it.
shader_type canvas_item;

uniform vec4 from_colors[6];
uniform vec4 to_colors[6];
uniform int count = 0;
// Where the front is in world pixels, the way the party walks (1 right, -1 left), how wide the
// front is; and whether there is one: without, all of it is drawn.
uniform float front = 0.0;
uniform float facing = 1.0;
uniform float width = 96.0;
uniform bool fronted = false;

varying vec2 world;

const float DITHER[16] = {
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
};

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	for (int i = 0; i < 6; i++) {
		if (i < count && distance(COLOR.rgb, from_colors[i].rgb) < 0.01) {
			COLOR.rgb = to_colors[i].rgb;
			break;
		}
	}
	if (fronted) {
		vec2 cell = mod(floor(world), 4.0);
		float threshold = (DITHER[int(cell.y) * 4 + int(cell.x)] + 0.5) / 16.0;
		if (facing * (floor(world.x) + 0.5 - front) / width < threshold) {
			COLOR.a = 0.0;
		}
	}
}
