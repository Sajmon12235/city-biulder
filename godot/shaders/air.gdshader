// Poświata atmosfery wokół globu (widoczna z daleka)
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
uniform float fade = 0.0;

void fragment() {
	float k = abs(dot(NORMAL, VIEW));
	ALBEDO = vec3(0.25, 0.55, 1.0) * smoothstep(0.0, 0.42, k) * fade;
}
