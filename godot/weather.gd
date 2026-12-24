# Pogoda: słońce, chmury, deszcz, burza, śnieg, mgła (tylko wygląd, nie zmienia zasad gry)
extends Node3D

const KINDS := [
	{"n":"Słonecznie","sun":1.8,"sc":Color("#fff0d0"),"amb":1.05,"ac":Color("#bcd4f0"),"top":Color("#4a86d0"),"hor":Color("#bfe0f4"),"cover":0.28,"rain":0.0,"snow":0.0,"fog":0.0,"w":5},
	{"n":"Pochmurno","sun":1.1,"sc":Color("#e6ecf2"),"amb":1.15,"ac":Color("#b9c6d4"),"top":Color("#7890a8"),"hor":Color("#c2ced8"),"cover":0.68,"rain":0.0,"snow":0.0,"fog":0.0,"w":3},
	{"n":"Deszcz","sun":1.25,"sc":Color("#c8d4e4"),"amb":1.55,"ac":Color("#98a9bd"),"top":Color("#56687c"),"hor":Color("#98a8b6"),"cover":0.8,"rain":0.6,"snow":0.0,"fog":0.003,"w":2},
	{"n":"Burza","sun":0.85,"sc":Color("#aab8d0"),"amb":1.45,"ac":Color("#7888a4"),"top":Color("#2c3648"),"hor":Color("#5c6a7e"),"cover":0.92,"rain":1.0,"snow":0.0,"fog":0.004,"w":1},
	{"n":"Śnieg","sun":0.95,"sc":Color("#e8efff"),"amb":0.85,"ac":Color("#c4d2e8"),"top":Color("#8a9cb4"),"hor":Color("#d4dee8"),"cover":0.75,"rain":0.0,"snow":1.0,"fog":0.003,"w":2},
	{"n":"Mgła","sun":0.9,"sc":Color("#eef0f0"),"amb":0.95,"ac":Color("#c8d0d6"),"top":Color("#a8b6c2"),"hor":Color("#cfd8de"),"cover":0.55,"rain":0.0,"snow":0.0,"fog":0.017,"w":1}]

var sun: DirectionalLight3D
var env: Environment
var sky_mat := ShaderMaterial.new()
var cloud_mat := ShaderMaterial.new()
var clouds := MeshInstance3D.new()
var rain: MultiMeshInstance3D
const Planet := preload("res://planet.gd")
var air := MeshInstance3D.new()
var air_mat := ShaderMaterial.new()
var snow: MultiMeshInstance3D
var kind := 0
var drop_share := 1.0      # ustawienia grafiki
var clouds_on := true
var now := {}
var wet := 0.0
var cold := 0.0
var until := 40.0
var flash := 0.0
# pora dnia: pełna doba trwa DAY sekund; jasno przez większość czasu, noc krótka
const DAY := 420.0
var clock := DAY*0.08
signal changed(name_: String)

# 0 = dzień, 1 = noc
func night() -> float:
	var t := fmod(clock/DAY, 1.0)
	if t < 0.04: return 1.0 - smoothstep(-0.05, 0.04, t)
	if t > 0.95: return 1.0 - smoothstep(0.95, 1.04, t)
	return smoothstep(0.6, 0.72, t)

# do testów: t w ułamku doby (0.3 = południe, 0.66 = zmierzch, 0.82 = noc)
func set_time(t: float) -> void:
	clock = DAY*t

func setup(sun_: DirectionalLight3D, env_: Environment) -> void:
	sun = sun_
	env = env_
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	cloud_mat.shader = load("res://shaders/clouds.gdshader")
	clouds.mesh = shell(Planet.R + 5.0, cloud_mat)
	clouds.position = Planet.CENTER
	air_mat.shader = load("res://shaders/air.gdshader")
	air.mesh = shell(Planet.R + 3.5, air_mat)
	air.position = Planet.CENTER
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)
	rain = drops(Vector3(0.007, 0.26, 0.007), 1600, 11.0, 0.0, Color(0.75, 0.85, 1.0, 0.45))
	snow = drops(Vector3(0.045, 0.045, 0.045), 1400, 1.1, 0.25, Color(1, 1, 1, 0.92))
	now = KINDS[0].duplicate()
	apply(0.0, 24.0, 0.0, 0.0)

func shell(radius: float, m: Material) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius*2
	s.radial_segments = 96
	s.rings = 48
	s.material = m
	return s

# 0 = blisko ziemi, 1 = widok całego globu
static func space(dist: float) -> float:
	return smoothstep(70.0, 170.0, dist)

func drops(size: Vector3, count: int, speed: float, sway: float, color: Color) -> MultiMeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fall.gdshader")
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("color", color)
	var box := BoxMesh.new()
	box.size = size
	box.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(randf_range(-11,11), randf()*12.0, randf_range(-11,11))))
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-60,-60,-60), Vector3(120,100,120))
	add_child(node)
	return node

func pick(i: int, hold := 45.0) -> void:
	kind = i
	until = hold
	changed.emit(KINDS[i].n)

func next() -> void:
	pick((kind+1) % KINDS.size(), 120.0)

# snap = natychmiast (do testów i startu)
func apply(dt: float, dist: float, vx: float, vz: float, snap := false) -> void:
	until -= dt
	if until <= 0.0:
		var total := 0
		for k in KINDS: total += k.w
		var r := randi() % total
		for i in KINDS.size():
			r -= KINDS[i].w
			if r < 0:
				pick(i, randf_range(35.0, 70.0))
				break
	var goal: Dictionary = KINDS[kind]
	var a: float = 1.0 if snap else clamp(dt*0.6, 0.0, 1.0)
	for key in ["sun","amb","cover","rain","snow","fog"]: now[key] = lerpf(now[key], goal[key], a)
	for key in ["sc","ac","top","hor"]: now[key] = (now[key] as Color).lerp(goal[key], a)
	wet = goal.rain if snap else move_toward(wet, min(1.0, goal.rain*1.4), dt*0.12)
	wet = min(wet, 1.0)
	cold = goal.snow if snap else move_toward(cold, goal.snow, dt*(0.09 if goal.snow > 0 else 0.15))
	# błyskawice
	flash = max(0.0, flash-dt)
	if goal.n == "Burza" and randf() < dt*0.18: flash = 0.16
	var bolt := 1.6 if flash > 0.0 and fmod(flash, 0.08) > 0.03 else 0.0
	clock += dt
	var n := night()
	var dusk := 4.0*n*(1.0-n)*clampf(1.0 - now.cover, 0.2, 1.0)
	# noc to jasne, niebieskie światło księżyca, żeby dało się grać
	sun.light_energy = lerpf(now.sun, 0.66, n) + bolt
	sun.light_color = (now.sc as Color).lerp(Color("#90a8ee"), n).lerp(Color("#ff9a4a"), dusk*0.75)
	env.ambient_light_energy = lerpf(now.amb, 1.2, n) + bolt*0.4
	if not sun.shadow_enabled:
		sun.light_energy *= 1.25
		env.ambient_light_energy *= 1.15
	env.ambient_light_color = (now.ac as Color).lerp(Color("#7d92d0"), n).lerp(Color("#d0a0a0"), dusk*0.3)
	var horizon := (now.hor as Color).lerp(Color("#1c2a50"), n).lerp(Color("#f08a58"), dusk*0.65)
	sky_mat.set_shader_parameter("top_color", (now.top as Color).lerp(Color("#0a1230"), n))
	sky_mat.set_shader_parameter("horizon_color", horizon)
	var far := space(dist)
	sky_mat.set_shader_parameter("space", far)
	sky_mat.set_shader_parameter("up", Planet.frame(Vector3(vx,0,vz)).y)
	air_mat.set_shader_parameter("fade", far)
	air.visible = far > 0.01
	env.fog_enabled = now.fog > 0.0005 and far < 0.5
	env.fog_light_color = horizon
	env.fog_density = now.fog * clamp(30.0/dist, 0.2, 2.0)
	env.fog_sky_affect = 0.3
	RenderingServer.global_shader_parameter_set("cloud_cover", now.cover)
	RenderingServer.global_shader_parameter_set("wet_amt", wet)
	RenderingServer.global_shader_parameter_set("snow_amt", cold)
	RenderingServer.global_shader_parameter_set("lamps", maxf(clampf((1.6-now.sun)*0.9, 0.0, 1.0)*0.7, smoothstep(0.3, 0.75, n)))
	cloud_mat.set_shader_parameter("fade", smoothstep(32.0, 75.0, dist)*lerpf(0.8, 0.5, far))
	cloud_mat.set_shader_parameter("light", clamp(0.35+now.sun*0.35, 0.4, 1.0)*(1.0 - n*0.7))
	clouds.visible = clouds_on and dist > 32.0
	var spread := clampf(dist/24.0, 0.6, 3.0)
	for pair in [[rain, now.rain], [snow, now.snow]]:
		var node: MultiMeshInstance3D = pair[0]
		node.multimesh.visible_instance_count = int(node.multimesh.instance_count * pair[1] * drop_share)
		node.visible = pair[1] > 0.02
		node.position = Vector3(vx, 0, vz)
		node.scale = Vector3(spread, 1.0, spread)
