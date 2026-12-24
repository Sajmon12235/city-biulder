// Krople deszczu i płatki śniegu: spadanie liczone na karcie graficznej
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
#include "res://shaders/planet.gdshaderinc"

uniform float speed = 9.0;
uniform float sway = 0.0;
uniform float height = 12.0;
uniform vec4 color : source_color = vec4(0.75, 0.85, 1.0, 0.5);

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float y = mod(o.y - TIME * speed, height);
	VERTEX.y += (y - o.y) / length(MODEL_MATRIX[1].xyz);
	VERTEX.x += sin(TIME * 1.7 + o.x * 3.0 + o.y) * sway / length(MODEL_MATRIX[0].xyz);
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
