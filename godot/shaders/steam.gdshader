// Para i dym: kłęby unoszą się, rosną i znikają (liczone na karcie graficznej).
// Instancja: skala X = 1 + faza, skala Y = wysokość wznoszenia, kolor z przezroczystością
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
#include "res://shaders/planet.gdshaderinc"

global uniform float lamps;
global uniform sampler2D cloud_noise;
varying float age;
varying float seed;
varying vec4 tone;

void vertex() {
	seed = length(MODEL_MATRIX[0].xyz) - 1.0;
	float rise = length(MODEL_MATRIX[1].xyz);
	tone = COLOR;
	age = fract(TIME * 0.2 + seed);
	float size = mix(0.14, 0.55, age);
	vec3 base = MODEL_MATRIX[3].xyz;
	base.y += age * rise;
	base.x += age * age * 0.55 + sin(TIME * 0.9 + seed * 20.0) * 0.04 * age;
	base.z -= age * age * 0.25;
	// kwadrat zawsze zwrócony do kamery
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(bend_point(base), 1.0));
	VERTEX *= size;
}

void fragment() {
	vec2 p = UV - 0.5;
	float n = texture(cloud_noise, UV * 0.45 + vec2(seed, TIME * 0.05)).r;
	float a = smoothstep(0.5, 0.12, length(p) + (n - 0.5) * 0.35);
	ALBEDO = pow(tone.rgb, vec3(2.2)) * (0.82 + n * 0.3) * (1.0 - lamps * 0.55);
	ALPHA = a * tone.a * smoothstep(0.0, 0.12, age) * (1.0 - age);
}
