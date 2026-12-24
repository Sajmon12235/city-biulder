// Miękki cień kontaktowy pod budynkiem lub autem
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
#include "res://shaders/planet.gdshaderinc"

void vertex() {
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float d = length(max(p - 0.45, 0.0)) / 0.55;
	ALBEDO = vec3(0.0);
	ALPHA = 0.5 * (1.0 - smoothstep(0.0, 1.0, d));
}
