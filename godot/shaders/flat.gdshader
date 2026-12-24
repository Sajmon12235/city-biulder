// Płaskie barwne plamy na kuli: mgła nad zamkniętą wyspą i płytka woda przy brzegu
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/planet.gdshaderinc"
uniform vec4 color : source_color = vec4(1.0);

void vertex() {
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a * COLOR.a;
}
