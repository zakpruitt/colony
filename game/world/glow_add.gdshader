// Adds the two blurs of the picture of what glows over the world (WorldGlow), each by its
// strength, their sum held under a limit so that many lights at one place do not turn it white: the
// colour stays, only its brightness gives way. Drawn by a Sprite2D covering the world's viewport on a canvas layer under the HUD's.
shader_type canvas_item;
render_mode unshaded, blend_add;

uniform sampler2D narrow_tex : filter_linear, repeat_disable;
uniform sampler2D wide_tex : filter_linear, repeat_disable;
uniform float narrow = 0.9;
uniform float wide = 1.0;
// The brightness from which the light added gives way, and the most of it there can be.
uniform float knee = 0.4;
uniform float limit = 0.62;

void fragment() {
	vec3 n = texture(narrow_tex, UV).rgb;
	vec3 w = texture(wide_tex, UV).rgb;
	vec3 sum = n * narrow + w * wide;
	float peak = max(sum.r, max(sum.g, sum.b));
	if (peak > knee) {
		float room = limit - knee;
		sum *= (knee + room * (1.0 - exp((knee - peak) / room))) / peak;
	}
	COLOR = vec4(sum, 1.0);
}
