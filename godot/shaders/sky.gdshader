// Niebo z chmurami, a po oddaleniu kamery kosmos z gwiazdami
shader_type sky;

uniform vec3 top_color : source_color = vec3(0.3, 0.55, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.86, 0.95);
uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform float space = 0.0;
global uniform float cloud_cover;
global uniform sampler2D cloud_noise;

void sky() {
	float y = max(dot(EYEDIR, up), 0.0);
	vec3 col = mix(horizon_color, top_color, pow(y, 0.5));
	vec2 uv = EYEDIR.xz / (abs(EYEDIR.y) + 0.18) * 0.22 + TIME * vec2(0.004, 0.002);
	float c = texture(cloud_noise, uv).r * 0.75 + texture(cloud_noise, uv * 2.7).r * 0.25;
	float a = smoothstep(0.82 - cloud_cover * 0.65, 1.05 - cloud_cover * 0.65, c) * smoothstep(0.0, 0.12, y);
	col = mix(col, mix(vec3(1.0), horizon_color * 0.75, cloud_cover), a);
	vec3 g = floor(EYEDIR * 260.0);
	float star = step(0.9965, fract(sin(dot(g, vec3(12.9898, 78.233, 37.719))) * 43758.5453));
	vec3 night = vec3(0.004, 0.008, 0.022) + star * vec3(0.75, 0.8, 0.9);
	COLOR = mix(col, night, space);
}
