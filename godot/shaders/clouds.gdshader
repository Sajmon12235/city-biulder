// Warstwa chmur widoczna z góry (przy oddalonej kamerze)
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float fade = 0.0;
uniform float light = 1.0;
global uniform float cloud_cover;
global uniform sampler2D cloud_noise;
varying vec3 wpos;

void vertex() {
	vec3 d = normalize(VERTEX);
	wpos = (d + vec3(d.y * 0.35, 0.0, -d.y * 0.2)) * 45.0;
}

void fragment() {
	// ten sam ruch co cienie chmur na ziemi
	float c = texture(cloud_noise, wpos.xz * 0.022 + TIME * vec2(0.009, 0.004)).r;
	float d = texture(cloud_noise, wpos.xz * 0.09 + TIME * vec2(0.02, 0.01)).r;
	float a = smoothstep(0.76 - cloud_cover * 0.6, 1.0 - cloud_cover * 0.6, c * 0.85 + d * 0.15);
	ALBEDO = vec3(0.92 + d * 0.08) * light;
	ALPHA = a * fade;
}
