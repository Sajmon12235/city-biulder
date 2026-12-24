// Plama światła latarni i reflektorów, widoczna tylko po zmroku
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/planet.gdshaderinc"
global uniform float lamps;

void vertex() {
	VERTEX *= step(0.02, lamps);
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.72, 0.36) * pow(max(1.0 - d, 0.0), 1.6) * lamps * 0.7;
}
