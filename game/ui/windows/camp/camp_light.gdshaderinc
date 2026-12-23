// The lights of the Camp's scene (CampLight), as both of its shaders read them: up to MOST, each a
// place in sprite pixels of the scene, a reach and a strength, and a colour. All is worked out on
// whole sprite pixels in even steps, the step between two by a 4x4 ordered dither.
const int MOST = 10;

uniform int count = 0;
// x, y, reach, strength.
uniform vec4 lights[MOST];
uniform vec3 tones[MOST];

const float DITHER[16] = float[16](
	0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

// How much of a light reaches a pixel a share a of the way in from its reach.
float falloff(float a) {
	a = clamp(a, 0.0, 1.0);
	return a * a * (3.0 - 2.0 * a);
}

// strength in one of steps even levels, the nearer below or above by the dither at pixel.
float stepped(float strength, float steps, vec2 pixel) {
	int cell = int(mod(pixel.y, 4.0)) * 4 + int(mod(pixel.x, 4.0));
	return floor(strength * steps + (DITHER[cell] + 0.5) / 16.0) / steps;
}
