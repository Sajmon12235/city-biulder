// Nawijanie płaskiej mapy na kulę (to samo co planet.gd)
const float PR = 45.0;

vec3 bend_point(vec3 f) {
	float d = length(f.xz);
	if (d < 0.0001) return f;
	vec2 u = f.xz / d;
	float a = d / PR;
	return vec3(u.x * sin(a) * (PR + f.y), cos(a) * (PR + f.y) - PR, u.y * sin(a) * (PR + f.y));
}

// obrót kierunków (normalnych) z płaskiej mapy na powierzchnię kuli
vec3 bend_dir(vec3 f, vec3 n) {
	float d = length(f.xz);
	if (d < 0.0001) return n;
	vec2 u = f.xz / d;
	float a = d / PR;
	vec3 er = vec3(u.x * cos(a), -sin(a), u.y * cos(a));
	vec3 et = vec3(-u.y, 0.0, u.x);
	vec3 up = vec3(u.x * sin(a), cos(a), u.y * sin(a));
	return er * dot(n.xz, u) + et * dot(n.xz, vec2(-u.y, u.x)) + up * n.y;
}
