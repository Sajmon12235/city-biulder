// Auta, ludzie, łódki, ptaki i samoloty. Kolor instancji maluje karoserię/koszulkę,
// reszta kolorów jest zapisana w UV (r,g) i UV2 (b, numer części).
// Numery: 0 stały, 1 lakier, 2 reflektor, 3 światło tylne, 4 szyba, 5 noga/skrzydło
shader_type spatial;
#include "res://shaders/planet.gdshaderinc"

// 0 stoi (ruch z CPU), 1 pieszy po chodniku, 2 dziecko w kółko, 3 łódka na rzece,
// 4 żaglówka, 5 ptak, 6 samolot startujący
uniform int mode = 0;
global uniform float lamps;
global uniform float snow_amt;
global uniform float wet_amt;

varying flat float part;
varying vec3 fixed_col;
varying float up_;

vec2 turn(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

// środek rzeki (ta sama krzywa co w zasadach gry)
float river(float z) {
	return 55.0 - 47.5 + 3.0 * sin((z + 47.5 - 32.0) / 4.0);
}

void vertex() {
	part = floor(UV2.y + 0.5);
	fixed_col = vec3(UV, UV2.x);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec4 d = INSTANCE_CUSTOM;
	float ph = fract(o.x * 3.7 + o.z * 5.3);
	if (mode == 1) {
		// d: długość odcinka, prędkość, faza
		float t = fract(TIME * d.y / (2.0 * d.x) + d.z);
		float dir = t < 0.5 ? 1.0 : -1.0;
		if (part == 5.0) VERTEX.x += sin(TIME * 11.0 + d.z * 40.0) * 0.022 * sign(VERTEX.z) * (1.0 - VERTEX.y / 0.045);
		VERTEX.y += abs(sin(TIME * 11.0 + d.z * 40.0)) * 0.006;
		VERTEX.xz *= dir;
		NORMAL.xz *= dir;
		VERTEX.x += d.x * (1.0 - abs(2.0 * t - 1.0));
	} else if (mode == 2) {
		float a = TIME * (1.3 + ph) + ph * 6.28;
		if (part == 5.0) VERTEX.x += sin(TIME * 13.0 + ph * 9.0) * 0.022 * sign(VERTEX.z);
		VERTEX.y += abs(sin(TIME * 9.0 + ph * 9.0)) * 0.012;
		VERTEX.xz = turn(VERTEX.xz, a + 1.5708);
		NORMAL.xz = turn(NORMAL.xz, a + 1.5708);
		VERTEX.xz += vec2(cos(a), sin(a)) * 0.075;
	} else if (mode == 3) {
		// d: długość odcinka rzeki, prędkość, faza, bok
		float t = fract(TIME * d.y / (2.0 * d.x) + d.z);
		float dir = t < 0.5 ? 1.0 : -1.0;
		float z = o.z + d.x * (1.0 - abs(2.0 * t - 1.0));
		float slope = 0.75 * cos((z + 15.5) / 4.0);
		float a = atan(dir, slope * dir);
		VERTEX.xz = turn(VERTEX.xz, a);
		NORMAL.xz = turn(NORMAL.xz, a);
		VERTEX.x += (river(z) + d.w * dir - o.x) / length(MODEL_MATRIX[0].xyz);
		VERTEX.z += (z - o.z) / length(MODEL_MATRIX[2].xyz);
		VERTEX.y += sin(TIME * 2.3 + d.z * 30.0) * 0.006;
	} else if (mode == 4) {
		// d: promień, prędkość kątowa, faza
		float a = TIME * d.y + d.z * 6.28;
		float h = a + 1.5708 * sign(d.y);
		VERTEX.xz = turn(VERTEX.xz, h);
		NORMAL.xz = turn(NORMAL.xz, h);
		VERTEX.xz += vec2(cos(a), sin(a)) * d.x;
		VERTEX.y += sin(TIME * 1.6 + d.z * 30.0) * 0.015;
	} else if (mode == 5) {
		float a = TIME * d.y + d.z * 6.28;
		float h = a + 1.5708 * sign(d.y);
		if (part == 5.0) VERTEX.y += sin(TIME * 10.0 + d.z * 50.0) * abs(VERTEX.z) * 0.9;
		VERTEX.xz = turn(VERTEX.xz, h);
		NORMAL.xz = turn(NORMAL.xz, h);
		VERTEX.xz += vec2(cos(a), sin(a)) * d.x;
		VERTEX.y += sin(TIME * 0.7 + d.z * 20.0) * 0.25;
		VERTEX *= step(lamps, 0.7);
	} else if (mode == 6) {
		// lot: postój na pasie, rozbieg wzdłuż +Z, wznoszenie
		float t = fract(TIME / 22.0 + ph);
		float run = max(t - 0.3, 0.0) / 0.7;
		float z = run * run * 9.0;
		float y = max(z - 0.8, 0.0) * 0.42;
		float pitch = smoothstep(0.55, 1.1, z) * 0.36;
		VERTEX.xy = turn(VERTEX.xy, pitch);
		NORMAL.xy = turn(NORMAL.xy, pitch);
		VERTEX.xz = turn(VERTEX.xz, 1.5708);
		NORMAL.xz = turn(NORMAL.xz, 1.5708);
		VERTEX *= 1.0 - smoothstep(0.9, 1.0, run);
		VERTEX.z += z;
		VERTEX.y += y;
	}
	up_ = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	vec3 fp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bend_point(fp), 1.0)).xyz;
	NORMAL = transpose(mat3(MODEL_MATRIX)) * normalize(bend_dir(fp, normalize(MODEL_NORMAL_MATRIX * NORMAL)));
}

void fragment() {
	vec3 c = part == 1.0 ? COLOR.rgb : fixed_col;
	vec3 base = pow(c, vec3(2.2));
	float up = smoothstep(0.55, 0.9, up_);
	base = mix(base, vec3(0.8, 0.84, 0.9), snow_amt * up * 0.55);
	base *= 1.0 - 0.25 * wet_amt;
	ALBEDO = base;
	ROUGHNESS = part == 4.0 ? 0.12 : (part == 1.0 ? 0.35 : 0.8);
	METALLIC = part == 4.0 ? 0.35 : 0.0;
	EMISSION = vec3(0.0);
	if (part == 2.0) EMISSION = vec3(1.0, 0.92, 0.7) * lamps * 3.0;
	if (part == 3.0) EMISSION = vec3(1.0, 0.05, 0.02) * (0.15 + lamps * 1.6);
}
