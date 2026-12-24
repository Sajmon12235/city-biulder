// Ocean na całej kuli, z czapami lodowymi i dalekimi lądami po drugiej stronie globu
shader_type spatial;

global uniform float snow_amt;
global uniform float wet_amt;
global uniform float cloud_cover;
global uniform sampler2D cloud_noise;
const float PR = 45.0;

varying vec3 dir;
varying vec3 wn;

void vertex() {
	dir = normalize(VERTEX);
	wn = dir;
}

float tri(vec3 p, float s) {
	vec3 w = abs(dir);
	w /= w.x + w.y + w.z;
	return texture(cloud_noise, p.yz * s).r * w.x + texture(cloud_noise, p.xz * s).r * w.y + texture(cloud_noise, p.xy * s).r * w.z;
}

float wave(vec2 p) {
	return texture(cloud_noise, p * 0.11 + TIME * vec2(0.018, 0.011)).r
		+ texture(cloud_noise, p * 0.23 - TIME * vec2(0.022, -0.015)).r
		+ wet_amt * texture(cloud_noise, p * 1.3 + TIME * vec2(0.21, 0.17)).r * 0.5;
}

// fale rzutowane z trzech stron, żeby nigdzie na kuli się nie rozciągały
float wave3(vec3 p, vec3 w) {
	return wave(p.yz) * w.x + wave(p.xz) * w.y + wave(p.xy) * w.z;
}

void fragment() {
	vec3 p = dir * PR;
	float e = 0.12;
	vec3 up = normalize(dir);
	vec3 w = pow(abs(up), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 side = normalize(cross(up, vec3(0.3, 0.2, 1.0)));
	vec3 fwd = cross(side, up);
	float h = wave3(p, w);
	vec3 n = normalize(up + side * (h - wave3(p + side * e, w)) * 1.6 + fwd * (h - wave3(p + fwd * e, w)) * 1.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 deep = mix(vec3(0.012, 0.07, 0.13), vec3(0.03, 0.14, 0.2), clamp(h - 0.6, 0.0, 1.0));
	vec3 base = mix(deep, mix(vec3(0.3, 0.55, 0.75), vec3(0.3, 0.34, 0.38), cloud_cover), fres);
	base += smoothstep(1.35, 1.6, h) * 0.12;
	base = mix(base, vec3(0.45, 0.55, 0.62), snow_amt * 0.35);
	float rough = 0.12 + wet_amt * 0.2;
	// dalekie kontynenty: tylko po stronie globu, na której nie ma mapy
	float far = smoothstep(0.05, -0.25, up.y);
	float land = (tri(p, 0.017) * 0.7 + tri(p, 0.07) * 0.3) * far;
	float coast = smoothstep(0.52, 0.55, land);
	vec3 ground = mix(vec3(0.07, 0.17, 0.05), vec3(0.3, 0.24, 0.11), smoothstep(0.55, 0.75, tri(p, 0.05)));
	base = mix(base, vec3(0.05, 0.3, 0.32), smoothstep(0.47, 0.52, land) * (1.0 - coast));
	base = mix(base, ground, coast);
	// bieguny
	float ice = smoothstep(0.945, 0.965, abs(up.z) + (tri(p, 0.09) - 0.5) * 0.09);
	base = mix(base, vec3(0.75, 0.8, 0.86), ice);
	ALBEDO = base;
	ROUGHNESS = mix(rough, 0.85, max(coast, ice));
	SPECULAR = 0.6 * (1.0 - max(coast, ice));
}
