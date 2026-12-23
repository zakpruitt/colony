// Lights the edges of what stands in the Camp's scene: a dark pixel with an empty one beside it is
// lifted toward each light it faces, by how near that is, and one with nothing above it toward the
// dusk. What a sheet draws lit stays as drawn, and no pixel is made opaque or empty.
shader_type canvas_item;
render_mode unshaded;

#include "res://game/ui/windows/camp/camp_light.gdshaderinc"

const float STEPS = 6.0;
// The brightest channel at or under which a pixel is dark.
const float DARK = 0.5;
// An edge is lit from further off than the air is, and more brightly.
const float FURTHER = 1.8;
const float BRIGHTER = 2.8;

// Where the scene's corner is on its canvas, and how many of its pixels make one of a sprite.
uniform vec2 origin = vec2(0.0);
uniform float zoom = 2.0;
// True for a picture drawn still on a control of its own: its pixels are the control's.
uniform bool alone = false;
uniform vec3 dusk : source_color = vec3(0.0);

varying vec2 at;

void vertex() {
	at = alone ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (COLOR.a >= 0.5 && max(COLOR.r, max(COLOR.g, COLOR.b)) <= DARK) {
		vec2 pixel = floor((at - origin) / zoom);
		// Which way the sheet's x runs on screen: a mirrored sprite's runs back.
		float way = dFdx(UV.x) < 0.0 ? -1.0 : 1.0;
		vec2 texel = TEXTURE_PIXEL_SIZE;
		bool left = texture(TEXTURE, UV - vec2(texel.x * way, 0.0)).a < 0.5;
		bool right = texture(TEXTURE, UV + vec2(texel.x * way, 0.0)).a < 0.5;
		bool above = texture(TEXTURE, UV - vec2(0.0, texel.y)).a < 0.5;
		vec3 lit = above ? dusk : vec3(0.0);
		for (int i = 0; i < count; i++) {
			vec2 to = lights[i].xy - pixel;
			float far = max(length(to), 1.0);
			to /= far;
			float faces = 0.0;
			if (left) faces = max(faces, -to.x);
			if (right) faces = max(faces, to.x);
			if (above) faces = max(faces, 0.35 - to.y * 0.65);
			float near = falloff(1.0 - far / (lights[i].z * FURTHER)) * lights[i].w * BRIGHTER;
			lit = max(lit, tones[i] * min(stepped(near * faces, STEPS, pixel), 1.0));
		}
		COLOR.rgb = max(COLOR.rgb, lit);
	}
}
