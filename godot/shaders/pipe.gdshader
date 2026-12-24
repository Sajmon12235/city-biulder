// Rury widoczne przez ziemię
shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/planet.gdshaderinc"

void vertex() {
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
}
