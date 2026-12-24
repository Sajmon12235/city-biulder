// Migające lampy ostrzegawcze i przeskakujące iskry na transformatorze
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://shaders/planet.gdshaderinc"
uniform vec4 color : source_color = vec4(1.0, 0.1, 0.05, 1.0);
uniform float rate = 1.0;
uniform float duty = 0.45;
uniform float jitter = 0.0;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = TIME * rate + fract(o.x * 3.7 + o.z * 5.3);
	float on = step(fract(t), duty);
	float r = fract(sin(floor(TIME * 18.0) * 91.7 + o.x * 13.0) * 437.5);
	VERTEX *= mix(1.0 - step(0.5, jitter), 1.0, on) * mix(1.0, 0.4 + r, jitter);
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
}

void fragment() {
	ALBEDO = color.rgb;
	EMISSION = color.rgb * 2.0;
}
