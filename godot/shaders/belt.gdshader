// Skrzynki jadące po taśmociągu
shader_type spatial;
#include "res://shaders/planet.gdshaderinc"
uniform sampler2D tex : source_color, hint_default_white;
uniform float len = 0.4;
uniform float speed = 0.09;

void vertex() {
	float p = fract(TIME * speed / len + INSTANCE_CUSTOM.x);
	VERTEX.x += (p - 0.5) * len;
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
	NORMAL = transpose(mat3(MODEL_MATRIX)) * normalize(bend_dir(fp, normalize(MODEL_NORMAL_MATRIX * NORMAL)));
}

void fragment() {
	ALBEDO = texture(tex, UV).rgb * vec3(1.3, 0.95, 0.55);
	ROUGHNESS = 0.8;
}
