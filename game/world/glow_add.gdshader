// Adds the two blurs of the picture of what glows over the world (WorldGlow), each by its
// strength. Drawn by a Sprite2D covering the world's viewport on a canvas layer under the HUD's.
shader_type canvas_item;
render_mode unshaded, blend_add;

uniform sampler2D narrow_tex : filter_linear, repeat_disable;
uniform sampler2D wide_tex : filter_linear, repeat_disable;
uniform float narrow = 0.9;
uniform float wide = 1.0;

void fragment() {
	vec3 n = texture(narrow_tex, UV).rgb;
	vec3 w = texture(wide_tex, UV).rgb;
	COLOR = vec4(n * narrow + w * wide, 1.0);
}
