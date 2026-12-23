// The pools of light in the Camp's scene, added over its backdrop and behind all that stands in it,
// so a black figure reads against them. Drawn by CampLight over the whole scene.
shader_type canvas_item;
render_mode unshaded, blend_add;

#include "res://game/ui/windows/camp/camp_light.gdshaderinc"

const float STEPS = 16.0;
// Light lies along the ground: under its line a pool is this many times flatter, and brighter.
const float FLAT = 3.2;
const float LIT_GROUND = 1.2;

// The scene's size and its ground line, in sprite pixels.
uniform vec2 room = vec2(396.0, 74.0);
uniform float ground = 58.0;
// A beam lying level in the air: where it begins, how far it reaches (less than 0, to the left)
// and its strength; none at 0.
uniform vec4 beam = vec4(0.0);
uniform vec3 beam_tone = vec3(0.0);
// How much a beam widens a pixel along it, and its half width as it begins.
const float SPREAD = 0.085;
const float SLIT = 1.0;

void fragment() {
	vec2 pixel = floor(UV * room);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < count; i++) {
		vec2 away = pixel - lights[i].xy;
		float strength = lights[i].w;
		if (pixel.y > ground) {
			// From the ground under the light, not from the light.
			away.y = (pixel.y - ground) * FLAT + (ground - lights[i].y) * 0.5;
			strength *= LIT_GROUND;
		}
		float near = falloff(1.0 - length(away) / lights[i].z);
		sum = max(sum, tones[i] * stepped(near * strength, STEPS, pixel));
	}
	float along = (pixel.x - beam.x) * sign(beam.z);
	if (beam.w > 0.0 && along > 0.0 && along < abs(beam.z)) {
		float wide = SLIT + along * SPREAD;
		float inside = 1.0 - abs(pixel.y - beam.y) / (wide + 0.5);
		float left = 1.0 - along / abs(beam.z);
		if (inside > 0.0) {
			sum += beam_tone * stepped(min(inside * 2.0, 1.0) * left * beam.w, STEPS, pixel);
		}
	}
	COLOR = vec4(sum, COLOR.a);
}
