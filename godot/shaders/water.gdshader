// Woda: fale, odblaski i kręgi od deszczu
shader_type spatial;
#include "res://shaders/planet.gdshaderinc"

global uniform float snow_amt;
global uniform float wet_amt;
global uniform float cloud_cover;
global uniform sampler2D cloud_noise;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(wpos), 1.0)).xyz;
}

float wave(vec2 p) {
	return texture(cloud_noise, p * 0.11 + TIME * vec2(0.018, 0.011)).r
		+ texture(cloud_noise, p * 0.23 - TIME * vec2(0.022, -0.015)).r
		+ wet_amt * texture(cloud_noise, p * 1.3 + TIME * vec2(0.21, 0.17)).r * 0.5;
}

void fragment() {
	float e = 0.12;
	float h = wave(wpos.xz);
	vec3 n = normalize(vec3((h - wave(wpos.xz + vec2(e, 0.0))) * 1.6, 1.0, (h - wave(wpos.xz + vec2(0.0, e))) * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(bend_dir(wpos, n), 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 deep = mix(vec3(0.012, 0.07, 0.13), vec3(0.03, 0.14, 0.2), clamp(h - 0.6, 0.0, 1.0));
	vec3 base = mix(deep, mix(vec3(0.3, 0.55, 0.75), vec3(0.3, 0.34, 0.38), cloud_cover), fres);
	base += smoothstep(1.35, 1.6, h) * 0.12;
	ALBEDO = mix(base, vec3(0.45, 0.55, 0.62), snow_amt * 0.35);
	ROUGHNESS = 0.12 + wet_amt * 0.2;
	SPECULAR = 0.6;
}
