// Budynki, teren, drogi: cieniowanie przy ziemi, cienie chmur, śnieg, mokro,
// a dla brył z kodu także okna, lampy i proste animacje (numer w alfie koloru)
shader_type spatial;
#include "res://shaders/planet.gdshaderinc"

uniform sampler2D tex : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_tex : source_color, hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_tex : source_color, hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_tex : source_color, hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float window = 0.0;
uniform float rough = 0.9;
uniform float metal = 0.0;
uniform float world_uv = 0.0;
// czy alfa koloru to numer materiału (0 dla modeli z plików)
uniform bool ids = false;
// 1 obrót w poziomie, 2 obrót wirnika, 3 huśtawka, 4 ważka, 5 flaga, 6 zwężany walec, 7 taśmociąg, 8 fontanna
uniform int anim = 0;
uniform float anim_speed = 2.0;

global uniform float snow_amt;
global uniform float wet_amt;
global uniform float cloud_cover;
global uniform float lamps;
global uniform sampler2D cloud_noise;

varying vec3 wpos;
varying vec3 wnorm;
varying flat float vid;

vec2 turn(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

void vertex() {
	vid = ids ? floor(COLOR.a * 16.0 + 0.5) : 16.0;
	vec3 o = MODEL_MATRIX[3].xyz;
	float ph = fract(o.x * 3.7 + o.z * 5.3) * 6.2832;
	if (anim > 0) {
		vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		if (anim == 1) {
			vec3 v = VERTEX * s;
			float a = TIME * anim_speed + ph;
			v.xz = turn(v.xz, a);
			NORMAL.xz = turn(NORMAL.xz, a);
			VERTEX = v / s;
		} else if (anim == 2) {
			float a = TIME * anim_speed + ph;
			VERTEX.xy = turn(VERTEX.xy, a);
			NORMAL.xy = turn(NORMAL.xy, a);
		} else if (anim == 3) {
			float a = sin(TIME * anim_speed + ph) * 0.65;
			VERTEX.yz = turn(VERTEX.yz, a);
			NORMAL.yz = turn(NORMAL.yz, a);
		} else if (anim == 4) {
			float a = sin(TIME * anim_speed + ph) * 0.22;
			VERTEX.xy = turn(VERTEX.xy, a);
			NORMAL.xy = turn(NORMAL.xy, a);
		} else if (anim == 5) {
			VERTEX.z += sin(VERTEX.x * 9.0 - TIME * 7.0 + ph) * VERTEX.x * 0.16;
		} else if (anim == 6) {
			VERTEX.xz *= mix(1.0, COLOR.a, clamp(VERTEX.y + 0.5, 0.0, 1.0));
		} else if (anim == 7) {
			VERTEX.x += (fract(TIME * 0.22 + COLOR.a) - 0.5) * 0.4 / s.x;
		} else if (anim == 8) {
			float t = fract(TIME * anim_speed + UV2.x);
			VERTEX.x += cos(UV2.y) * t * 0.14;
			VERTEX.z += sin(UV2.y) * t * 0.14;
			VERTEX.y += t * (1.0 - t) * 0.62;
		}
	}
	if (ids) {
		if (vid == 6.0) {
			VERTEX *= step(fract(TIME * 0.9 + ph), 0.5);
		} else if (vid == 9.0) {
			VERTEX *= step(fract(TIME * 2.6 + ph + o.x * 9.0), 0.5);
		} else if (vid == 8.0) {
			VERTEX *= 0.6 + 0.6 * fract(sin(floor(TIME * 14.0) * 91.7 + o.x * 13.0) * 437.5);
		}
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// efekty liczymy na płaskiej mapie, a dopiero obraz nawijamy na kulę
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(wpos), 1.0)).xyz;
	NORMAL = transpose(mat3(MODEL_MATRIX)) * normalize(bend_dir(wpos, normalize(MODEL_NORMAL_MATRIX * NORMAL)));
}

void fragment() {
	vec2 uv = mix(UV, wpos.xz * world_uv, step(0.0001, world_uv));
	vec3 t;
	if (vid == 1.0) t = texture(brick_tex, uv).rgb;
	else if (vid == 2.0) t = texture(metal_tex, uv).rgb;
	else if (vid == 3.0) t = texture(concrete_tex, uv).rgb;
	else if (vid == 16.0) t = texture(tex, uv).rgb;
	else t = vec3(1.0);
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	vec3 base = t * tint.rgb * col;
	float up = smoothstep(0.55, 0.9, wnorm.y);
	vec3 emit = t * glow * (1.0 + window * lamps * 6.0);
	float r = rough;
	if (vid == 4.0 && up < 0.5) {
		// pas okien: ramy, szprosy i losowo zapalane szyby
		float side = step(abs(wnorm.z), abs(wnorm.x));
		float h = mix(wpos.x, wpos.z, side) * 13.0;
		float frame = step(fract(h), 0.16);
		float k = fract(sin(floor(h) * 12.9898 + floor(wpos.y * 7.0) * 78.233 + floor(mix(wpos.z, wpos.x, side) * 2.0) * 37.7) * 43758.5);
		vec3 glass = base * (0.75 + 0.5 * k) + vec3(0.05, 0.09, 0.14) * smoothstep(0.35, 0.75, fract(h * 0.5 + wpos.y * 4.0));
		base = mix(glass, vec3(0.75, 0.76, 0.74), frame);
		r = mix(0.15, 0.8, frame);
		emit = vec3(1.0, 0.66, 0.28) * step(0.42, k) * (1.0 - frame) * lamps * (0.9 + k * 0.6);
	} else if (vid == 5.0) {
		emit = col * lamps * 2.6;
	} else if (vid >= 6.0 && vid <= 9.0) {
		emit = col * 1.6;
	}
	// przyciemnienie ścian przy ziemi (udawane ambient occlusion)
	base *= mix(mix(0.5, 1.0, smoothstep(0.0, 0.4, wpos.y)), 1.0, up);
	float grain = texture(cloud_noise, wpos.xz * 0.6).r;
	base = mix(base, vec3(0.8, 0.84, 0.9), clamp(snow_amt * up * (0.55 + grain * 0.8), 0.0, 0.95));
	base *= 1.0 - 0.35 * wet_amt * (1.0 - snow_amt * up);
	// cienie płynących chmur
	float c = texture(cloud_noise, wpos.xz * 0.022 + TIME * vec2(0.009, 0.004)).r;
	base *= 1.0 - 0.4 * smoothstep(0.78 - cloud_cover * 0.6, 0.98 - cloud_cover * 0.6, c);
	ALBEDO = base;
	ROUGHNESS = mix(r, 0.18, wet_amt * up);
	METALLIC = metal;
	EMISSION = emit;
}
