// Woda w basenach: falowanie i pęcherze z pianą (ilość piany w alfie koloru: 1 - piana)
shader_type spatial;
#include "res://shaders/planet.gdshaderinc"
global uniform sampler2D cloud_noise;
global uniform float snow_amt;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(wpos), 1.0)).xyz;
	NORMAL = transpose(mat3(MODEL_MATRIX)) * normalize(bend_dir(wpos, normalize(MODEL_NORMAL_MATRIX * NORMAL)));
}

void fragment() {
	float foam = 1.0 - COLOR.a;
	float a = texture(cloud_noise, wpos.xz * 0.9 + TIME * vec2(0.03, 0.02)).r;
	float b = texture(cloud_noise, wpos.xz * 2.3 - TIME * vec2(0.05, -0.04)).r;
	float bubbles = smoothstep(0.62, 0.78, texture(cloud_noise, wpos.xz * 4.0 + vec2(sin(TIME * 1.7), TIME * 0.45)).r * 0.6 + b * 0.4);
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * (0.7 + a * 0.6);
	base = mix(base, vec3(0.75, 0.72, 0.62), bubbles * foam);
	ALBEDO = mix(base, vec3(0.6, 0.66, 0.72), snow_amt * 0.25);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
