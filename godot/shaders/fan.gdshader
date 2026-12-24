// Obracający się wentylator
shader_type spatial;
#include "res://shaders/planet.gdshaderinc"
uniform vec4 color : source_color = vec4(0.82, 0.85, 0.87, 1.0);
uniform float speed = 7.0;

void vertex() {
	float a = TIME * speed;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
	NORMAL = transpose(mat3(MODEL_MATRIX)) * normalize(bend_dir(fp, normalize(MODEL_NORMAL_MATRIX * NORMAL)));
}

void fragment() {
	ALBEDO = color.rgb;
	METALLIC = 0.5;
	ROUGHNESS = 0.4;
}
