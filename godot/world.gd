# Świat 3D: teren, budowle (paczki MultiMesh po sektorach 8x8), samochody
extends Node3D

const Game := preload("res://game.gd")
const N := 96
const H := (N-1)/2.0
const CH := 8
const LANE := 0.14

var game: Game
var meshes := {}          # klucz -> Mesh
var items := {}           # indeks pola -> [[klucz, Transform3D, Color]]
var keys := {}            # indeks pola -> stan (do wykrywania zmian)
var chunks := {}          # numer sektora -> Node3D
var extras := {}          # indeks pola -> Node3D (napisy, wiatraki)
var heights := {}         # indeks pola -> wysokość budynku (do dotyku)
var veil := Node3D.new()
var veil_key := ""
var cars := []
var mats := {}

func mat(color := Color.WHITE, tex: Texture2D = null, instanced := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if tex: m.albedo_texture = tex
	m.vertex_color_use_as_albedo = instanced
	return m

const PowerPlant := preload("res://powerplant.gd")
const Industry := preload("res://industry.gd")
const SOLID := preload("res://shaders/solid.gdshader")
const AGENT := preload("res://shaders/agent.gdshader")
const Shapes := preload("res://shapes.gd")
const Civic := preload("res://civic.gd")
const Farm := preload("res://farm.gd")
const Life := preload("res://life.gd")
const Planet := preload("res://planet.gd")
var grass: ShaderMaterial
var sand: ShaderMaterial
var ground := Node3D.new()
var ground_key := 0
const CARS := ["sedan","hatch","van","truck","bus","taxi","police","ambulance","firetruck"]
const NO_SHADOW := ["blob","water","pad","glow","steam","spray","stars1","stars2","sign_sklep","sign_hotel","basin","basin_box","pipe","siren","blink","spark","screen","kid"]
var life: Node3D
var far := false
var life_on := true        # ustawienia grafiki
var building := {}         # indeks pola -> sekundy do końca prac (tylko wygląd)
const BUILD_TIME := 6.0

func solid(color := Color.WHITE, tex: Texture2D = null) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SOLID
	m.set_shader_parameter("tint", color)
	if tex: m.set_shader_parameter("tex", tex)
	return m

func blob_mesh() -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/blob.gdshader")
	p.material = m
	return p

func noise_tex(a: Color, b: Color, freq: float, size := 512) -> Texture2D:
	var nz := FastNoiseLite.new()
	nz.frequency = freq
	nz.fractal_octaves = 4
	var img := nz.get_seamless_image(size, size)
	img.convert(Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			img.set_pixel(x, y, a.lerp(b, clamp((img.get_pixel(x,y).r-0.3)*2.2 + randf()*0.15, 0, 1)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func first_mesh(n: Node) -> Mesh:
	if n is MeshInstance3D: return n.mesh
	for c in n.get_children():
		var m := first_mesh(c)
		if m: return m
	return null

# flaga widoczna z obu stron
func flag_shader() -> Shader:
	var sh := Shader.new()
	sh.code = SOLID.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
	return sh

# materiał dla brył z kodu (z numerami materiałów w alfie koloru)
func kind(anim := 0, speed := 2.0) -> ShaderMaterial:
	var m := solid()
	m.set_shader_parameter("ids", true)
	m.set_shader_parameter("anim", anim)
	m.set_shader_parameter("anim_speed", speed)
	m.set_shader_parameter("brick_tex", load("res://models/T_RedBrick_BaseColor.png"))
	m.set_shader_parameter("metal_tex", load("res://models/T_MetalConcrete_BaseColor.png"))
	m.set_shader_parameter("concrete_tex", load("res://models/T_Concrete_BaseColor.png"))
	return m

func agent(mode := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = AGENT
	m.set_shader_parameter("mode", mode)
	return m

func shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m

func box_mesh(m: Material, size := Vector3.ONE) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	b.material = m
	return b

func rotor_mesh(m: Material) -> ArrayMesh:
	var sh := Shapes.new()
	for k in 3:
		var b := Basis(Vector3.BACK, k*TAU/3)
		var q := [Vector3(-0.035,0.04,0), Vector3(0.05,0.14,0), Vector3(0.008,0.68,0), Vector3(-0.012,0.68,0)]
		var front: Array = q.map(func(p): return b*(p + Vector3(0,0,0.008)))
		var back: Array = q.map(func(p): return b*(p - Vector3(0,0,0.008)))
		back.reverse()
		sh.uv_poly(front)
		sh.uv_poly(back)
	sh.uv_box(Vector3(0,0,0.01), Vector3(0.09,0.09,0.06))
	return sh.done(m)

func _init_meshes() -> void:
	var white := solid()
	meshes.blob = blob_mesh()
	var wb := BoxMesh.new(); wb.size = Vector3.ONE
	var water := ShaderMaterial.new(); water.shader = load("res://shaders/water.gdshader")
	wb.material = water
	meshes.water = wb
	var proc := kind()
	meshes.box = box_mesh(proc)
	meshes.pad = meshes.box
	meshes.tower = PowerPlant.tower_mesh(solid(Color("#e4e2dc"), load("res://models/T_Concrete_BaseColor.png")))
	var saw := PrismMesh.new(); saw.size = Vector3.ONE; saw.left_to_right = 1.0
	saw.material = solid(Color.WHITE, load("res://models/T_MetalConcrete_BaseColor.png"))
	meshes.saw = saw
	# walec, zwężany walec i stożek to jedna siatka (zwężenie w alfie koloru)
	var c := CylinderMesh.new(); c.bottom_radius = 0.5; c.top_radius = 0.5; c.height = 1.0; c.radial_segments = 10; c.rings = 1; c.material = kind(6)
	meshes.cyl = c
	var roof := CylinderMesh.new(); roof.top_radius = 0.0; roof.bottom_radius = sqrt(0.5); roof.height = 1.0; roof.radial_segments = 4; roof.rings = 1; roof.material = white
	meshes.roof = roof
	var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 8; s.rings = 4; s.material = white
	meshes.ball = s
	meshes.gable = Shapes.gable(white)
	meshes.vault = Shapes.vault(white)
	# animowane
	meshes.fan = box_mesh(kind(1, 7.0))
	meshes.slow = box_mesh(kind(1, 0.9))
	meshes.crate = box_mesh(kind(7))
	meshes.seesaw = box_mesh(kind(4, 2.0))
	meshes.swing = Shapes.swing(kind(3, 2.3))
	meshes.rotor = rotor_mesh(kind(2, 1.7))
	meshes.flag = Shapes.flag(kind(5))
	(meshes.flag.material as ShaderMaterial).shader = flag_shader()
	meshes.spray = Shapes.spray(kind(8, 0.8))
	meshes.spark = meshes.box
	var st := QuadMesh.new(); st.material = shader_mat("res://shaders/steam.gdshader")
	st.custom_aabb = AABB(Vector3(-1,-0.5,-1), Vector3(2.5,2.0,2))
	meshes.steam = st
	var basin := shader_mat("res://shaders/basin.gdshader")
	var disc := CylinderMesh.new(); disc.top_radius = 0.5; disc.bottom_radius = 0.5; disc.height = 1.0; disc.radial_segments = 16; disc.rings = 1; disc.material = basin
	meshes.basin = disc
	meshes.basin_box = box_mesh(basin)
	var gp := PlaneMesh.new(); gp.size = Vector2.ONE; gp.material = shader_mat("res://shaders/glow.gdshader")
	meshes.glow = gp
	var sm := shader_mat("res://shaders/sign.gdshader"); sm.render_priority = 2
	meshes.stars1 = Shapes.stars(1, sm)
	meshes.stars2 = Shapes.stars(2, sm)
	meshes.sign_sklep = Shapes.sign_text("SKLEP", 0.019, sm)
	meshes.sign_hotel = Shapes.sign_text("HOTEL", 0.019, sm)
	var am := agent()
	for k in CARS: meshes["car_"+k] = Shapes.car(k, am)
	meshes.person = Shapes.person(am)
	meshes.kid = Shapes.person(agent(2))
	meshes.plane = Shapes.plane(am)
	meshes.flyer = Shapes.plane(agent(6))
	meshes.flyer.custom_aabb = AABB(Vector3(-0.4,-0.1,-0.4), Vector3(0.8,4,10))
	var pm := shader_mat("res://shaders/pipe.gdshader"); pm.render_priority = 1
	meshes.pipe = box_mesh(pm)
	for i in 3:
		var p := PlaneMesh.new(); p.size = Vector2.ONE; p.material = solid(Color.WHITE, load("res://tex/road%d.jpg" % i))
		meshes["road%d" % i] = p
	for k in ["small","medium","large"]:
		var scene: Node = load("res://models/%s.gltf" % k).instantiate()
		var mesh: Mesh = first_mesh(scene).duplicate()
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i) as BaseMaterial3D
			var m := solid(src.albedo_color, src.albedo_texture)
			var name_: String = src.resource_name
			var glass := "Glass" in name_
			var inside := "FakeInterior" in name_
			m.set_shader_parameter("rough", 0.12 if glass else 0.85)
			m.set_shader_parameter("metal", 0.4 if glass else 0.0)
			m.set_shader_parameter("glow", 0.3 if inside else 0.0)
			m.set_shader_parameter("window", 1.0 if inside else 0.0)
			mesh.surface_set_material(i, m)
		meshes[k] = mesh
		scene.free()

func setup(g: Game) -> void:
	game = g
	_init_meshes()
	grass = solid(Color.WHITE, noise_tex(Color("#46702f"), Color("#7c9c48"), 0.012))
	grass.set_shader_parameter("world_uv", 1.0/14.0)
	sand = solid(Color.WHITE, noise_tex(Color("#8f7a4e"), Color("#b5a072"), 0.05, 256))
	sand.set_shader_parameter("world_uv", 1.0/3.0)
	add_child(ground)
	globe()
	add_child(veil)
	life = Life.new()
	add_child(life)
	life.setup(self)

func rnd(x: int, y: int, k := 0) -> float:
	var v := sin(x*127.1 + y*311.7 + k*74.7)*43758.5
	return v - floor(v)

# --- glob i wyspy ---
func globe() -> void:
	var ocean := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = Planet.R - 0.12
	s.height = s.radius*2
	s.radial_segments = 160
	s.rings = 80
	s.material = shader_mat("res://shaders/ocean.gdshader")
	ocean.mesh = s
	ocean.position = Planet.CENTER
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)

# pole, pod którym rysujemy trawę: zarys wyspy i wszystko, co zbudowano poza nim
func is_land(x: int, y: int) -> bool:
	if not game.inside(x, y): return false
	if Game.shape(x, y) >= 0: return true
	var q: Dictionary = game.g[y*N+x]
	return q.br == "" and q.t != "water"

func tri(st: SurfaceTool, pts: Array, alpha := [1.0,1.0,1.0]) -> void:
	# Godot: przód trójkąta jest nawinięty zgodnie z ruchem wskazówek zegara
	var order := [0,1,2]
	if (pts[1]-pts[0]).cross(pts[2]-pts[0]).y > 0: order = [0,2,1]
	for k in order:
		st.set_normal(Vector3.UP)
		st.set_color(Color(1,1,1,alpha[k]))
		st.set_uv(Vector2(pts[k].x, pts[k].z))
		st.add_vertex(pts[k])

func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, al := [1.0,1.0,1.0,1.0]) -> void:
	tri(st, [a,b,c], [al[0],al[1],al[2]])
	tri(st, [a,c,d], [al[0],al[2],al[3]])

# trawa na polach, a wokół brzegu wygładzona, nieregularna plaża i płycizna
func terrain() -> void:
	var land := PackedByteArray()
	land.resize(N*N)
	for i in N*N: land[i] = 1 if is_land(i % N, i / N) else 0
	var key := hash(land)
	if key == ground_key: return
	ground_key = key
	veil_key = ""
	for c in ground.get_children(): c.queue_free()
	var next := {}       # róg brzegu -> następny róg (ląd po prawej stronie)
	var side := [[Vector2i(0,-1), Vector2i(0,0), Vector2i(1,0)], [Vector2i(1,0), Vector2i(1,0), Vector2i(1,1)],
		[Vector2i(0,1), Vector2i(1,1), Vector2i(0,1)], [Vector2i(-1,0), Vector2i(0,1), Vector2i(0,0)]]
	for y in N:
		for x in N:
			if land[y*N+x] == 0: continue
			for s in side:
				var nx: int = x+s[0].x
				var ny: int = y+s[0].y
				if game.inside(nx, ny) and land[ny*N+nx] == 1: continue
				var a: Vector2i = Vector2i(x,y)+s[1]
				if not next.has(a): next[a] = []
				next[a].append(Vector2i(x,y)+s[2])
	# obwody wysp
	var beach := SurfaceTool.new()
	beach.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shallow := SurfaceTool.new()
	shallow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moved := {}      # róg brzegu -> wygładzone położenie (dla trawy)
	while not next.is_empty():
		var start: Vector2i = next.keys()[0]
		var loop: Array = []
		var p := start
		while next.has(p):
			var q: Vector2i = next[p].pop_back()
			if next[p].is_empty(): next.erase(p)
			loop.append(p)
			p = q
		var n := loop.size()
		var coast := soften(loop.map(func(v): return Vector2(v) - Vector2(48,48)), 3)
		var out: Array = []
		var deep: Array = []
		for i in n:
			var along: Vector2 = (coast[(i+2)%n] - coast[(i+n-2)%n]).normalized()
			var away := Vector2(along.y, -along.x)
			var v: Vector2 = loop[i]
			var w := 0.5 + 0.25*sin(v.x*0.9 + v.y*0.53) + 0.15*sin(v.x*0.37 - v.y*1.31)
			out.append(coast[i] + away*w)
			deep.append(coast[i] + away*(w+0.9))
			moved[loop[i]] = coast[i]
		out = soften(out, 3)
		deep = soften(deep, 8)
		for i in n:
			var j := (i+1) % n
			var a := Vector3(coast[i].x, 0.0, coast[i].y)
			var b := Vector3(coast[j].x, 0.0, coast[j].y)
			var c := Vector3(out[j].x, -0.11, out[j].y)
			var d := Vector3(out[i].x, -0.11, out[i].y)
			quad(beach, a, b, c, d)
			quad(shallow, d, c, Vector3(deep[j].x, -0.1, deep[j].y), Vector3(deep[i].x, -0.1, deep[i].y), [1.0,1.0,0.0,0.0])
	var corner := func(cx: int, cy: int) -> Vector3:
		var v: Vector2 = moved.get(Vector2i(cx,cy), Vector2(cx-48, cy-48))
		return Vector3(v.x, 0, v.y)
	var top := {}        # sektor -> SurfaceTool
	for y in N:
		for x in N:
			if land[y*N+x] == 0: continue
			var c := (y/CH)*100 + x/CH
			if not top.has(c):
				top[c] = SurfaceTool.new()
				top[c].begin(Mesh.PRIMITIVE_TRIANGLES)
			quad(top[c], corner.call(x,y), corner.call(x+1,y), corner.call(x+1,y+1), corner.call(x,y+1))
	for c in top:
		var from := Vector3((c%100)*CH-H-1, -0.2, (c/100)*CH-H-1)
		land_mesh(top[c], grass, Planet.bounds(from, from+Vector3(CH+2, 0.4, CH+2)))
	var everywhere := Planet.bounds(Vector3(-49,-0.2,-49), Vector3(49,0.2,49))
	land_mesh(beach, sand, everywhere)
	var water := shader_mat("res://shaders/flat.gdshader")
	water.set_shader_parameter("color", Color(0.1, 0.5, 0.55, 0.45))
	land_mesh(shallow, water, everywhere)

# wygładzanie zamkniętej linii brzegowej
func soften(pts: Array, passes: int) -> Array:
	var n := pts.size()
	for k in passes:
		var out: Array = []
		for i in n: out.append(pts[(i+n-1)%n]*0.25 + pts[i]*0.5 + pts[(i+1)%n]*0.25)
		pts = out
	return pts

func land_mesh(st: SurfaceTool, m: Material, box: AABB) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.custom_aabb = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(mi)

# --- budowanie listy brył dla jednego pola ---
var cur: Array
var org: Vector3

# klucze będące odmianami "box" i "cyl": numer materiału / zwężenie w alfie koloru
const BOX_ID := {"brick":1, "metal":2, "window":4, "lamp":5, "blink":6, "screen":7, "spark":8, "siren":9}
const TAPER := {"taper":0.6, "cone":0.0}
var face := Basis()   # obrót całego modelu wokół środka pola

func put(key: String, size: Vector3, color: String, x := 0.0, y := 0.0, z := 0.0, rot := Vector3.ZERO) -> void:
	var b := Basis.from_euler(rot) * Basis.from_scale(size)
	var col := Color(color)
	if BOX_ID.has(key):
		col.a = BOX_ID[key]/16.0
		key = "box"
	elif TAPER.has(key):
		col.a = TAPER[key]
		key = "cyl"
	elif key == "flare":
		# walec zwężany odwrócony do góry nogami
		col.a = 0.72
		key = "cyl"
		b = Basis.from_euler(rot) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(size)
	cur.append([key, Transform3D(face*b, org + face*Vector3(x,y,z)), col])

func bx(w: float, h: float, d: float, color: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	put("box", Vector3(w,h,d), color, x, y+h/2, z)

# pas okien (szprosy i nocne światła rysuje shader), y = dół
func win(w: float, h: float, d: float, x: float, y: float, z: float, color := "#3a5876") -> void:
	put("window", Vector3(w,h,d), color, x, y+h/2, z)

# bryła świecąca po zmroku, y = dół
func lamp(w: float, h: float, d: float, color: String, x: float, y: float, z: float) -> void:
	put("lamp", Vector3(w,h,d), color, x, y+h/2, z)

func cyl(r: float, h: float, color: String, x := 0.0, y := 0.0, z := 0.0, key := "cyl") -> void:
	put(key, Vector3(r*2,h,r*2), color, x, y+h/2, z)

func ball(r: float, color: String, x: float, y: float, z: float, sy := 1.0) -> void:
	put("ball", Vector3(r*2,r*2*sy,r*2), color, x, y, z)

func tree(x: float, z: float, k: float, seed_: float) -> void:
	cyl(0.035*k, 0.2*k, "#5d4330", x, 0, z)
	put("blob", Vector3(0.42*k, 1, 0.42*k), "#ffffff", x, 0.008, z)
	if seed_ > 0.6:
		for a in [[0.19,0.3,0.1,"#24502f"],[0.15,0.27,0.24,"#2d5e37"],[0.1,0.24,0.38,"#3a7042"]]:
			cyl(a[0]*k, a[1]*k, a[3], x, a[2]*k, z, "cone")
	else:
		for a in [[0.16,0.0,0.27,0.0,"#356a39"],[0.11,0.1,0.33,0.05,"#4a8440"],[0.11,-0.09,0.35,-0.04,"#3f7a40"],[0.1,0.01,0.46,0.0,"#62984a"]]:
			ball(a[0]*k, a[4], x+a[1]*k, a[2]*k, z+a[3]*k)

func kit(key: String, s: float, sy: float, tint: String) -> float:
	var bb: AABB = meshes[key].get_aabb()
	var c := bb.get_center()
	var basis_ := Basis.from_scale(Vector3(s, s*sy, s))
	cur.append([key, Transform3D(basis_, org - basis_*Vector3(c.x, bb.position.y, c.z)), Color(tint)])
	put("blob", Vector3(bb.size.x*s*1.5, 1, bb.size.z*s*1.5), "#ffffff", 0, 0.015, 0)
	return bb.size.y*s*sy

func label(holder: Node3D, text: String, y: float, color := Color("#ffd43b"), size := 40) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size*2
	l.outline_size = 24
	l.modulate = color
	l.pixel_size = 0.0025
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position.y = y
	holder.add_child(l)

func model(i: int, pipes_view: bool) -> void:
	var x := i % N
	var y := i / N
	var q: Dictionary = game.g[i]
	var t: String = q.t
	var l: int = q.l
	cur = []
	face = Basis()
	org = Vector3(x-H, 0, y-H)
	var holder := Node3D.new()
	holder.transform = Planet.place(org)
	var top := 0.0
	match t:
		"water" when Game.shape(x, y) >= 0:
			put("water", Vector3(1, 0.012, 1), "#ffffff", 0, -0.002, 0)
			for d in Game.DIRS:
				var nx: int = x+d.x
				var ny: int = y+d.y
				if game.inside(nx,ny) and game.g[ny*N+nx].t != "water" and game.g[ny*N+nx].br == "":
					bx(0.16 if d.x != 0 else 1.0, 0.02, 0.16 if d.y != 0 else 1.0, "#c9b584", d.x*0.42, 0, d.y*0.42)
		"tree":
			tree(-0.2, -0.15, 0.8+rnd(x,y,2)*0.4, rnd(x,y,7))
			tree(0.2, 0.2, 0.9+rnd(x,y,3)*0.4, rnd(x,y,8))
		"road":
			road(x, y, q)
		"house":
			top = kit("small", [0.04,0.048,0.056][l-1], 1.0, ["#ffffff","#ffd9c0","#d5e4f2","#fff0c4"][int(rnd(x,y,5)*4)])
			tree(-0.38, 0.34, 0.55, rnd(x,y,9))
		"shop":
			var v := int(rnd(x,y,14)*3)
			var s: float = [0.037,0.043,0.049][l-1]
			top = kit("medium", s, 0.78, "#ffffff")
			var w: float = 15.0*s
			var z: float = 13.1*s/2 + 0.05
			bx(w, 0.03, 0.13, ["#8a4b24","#3d7a4a","#2f5f9e"][v], 0, 0.17, z)
			for k in [-2,0,2]: bx(w/8, 0.032, 0.132, "#f4efe4", k*w/5, 0.17, z)
			put("sign_sklep", Vector3.ONE, "#ffd43b", 0, top+0.2, 0)
			if rnd(x,y,21) > 0.45: put("car_"+["sedan","hatch","van"][v], Vector3.ONE*0.8, ["#c0392b","#e8e8e8","#2e6da4"][int(rnd(x,y,22)*3)], -0.12, 0.014, 0.41)
		"office":
			top = kit("large", 0.044, 1.0+(l-1)*0.25, "#ffffff")
			cyl(0.01, 0.35, "#555555", 0, top, 0)
		"hotel":
			top = kit("medium", 0.054, 0.85+l*0.15, "#e8f0ff")
			put("sign_hotel", Vector3.ONE, "#ffd43b", 0, top+0.2, 0)
			put("car_taxi", Vector3.ONE*0.8, "#f2b705", 0.14, 0.014, 0.42)
		"fac":
			top = Industry.factory(self, l, q.on)
		"power":
			top = PowerPlant.build(self, l)
		"sew":
			top = Industry.sewage(self, l)
		"park":
			top = Civic.park(self, l, rnd(x,y,11))
		"school":
			top = Civic.school(self, l)
		"kinder":
			top = Civic.kinder(self, l)
		"clinic":
			top = Civic.clinic(self, l)
		"fire":
			top = Civic.fire(self, l)
		"wind":
			top = Civic.wind(self, l)
		"field":
			top = Farm.field(self, game.season(), q.on, rnd(x,y,31))
		"orchard":
			top = Farm.orchard(self, l, game.season())
		"farm":
			top = Farm.farm(self, l, q.on)
		"fish":
			face = Basis(Vector3.UP, river_yaw(x, y))
			top = Farm.fishery(self, l)
			face = Basis()
		"forage":
			top = Farm.forager(self, l)
		"airport":
			top = Civic.airport(self, l, q.on)
		"pump":
			face = Basis(Vector3.UP, river_yaw(x, y))
			top = Civic.pump(self, l)
			face = Basis()
	if building.has(i):
		scaffold(maxf(top, 0.35))
	if t in ["house","shop","office","hotel"]:
		put("pad", Vector3(0.96, 0.012, 0.96), "#aba89f", 0, 0.006, 0)
	if l > 1 and t != "" and t != "road":
		put("stars1" if l == 2 else "stars2", Vector3.ONE, "#ffd43b", 0, maxf(top,0.3)+0.15 if t in ["fac","sew","power","school","kinder","clinic","fire","airport","pump","wind","farm","fish","forage","orchard"] else 0.14, 0)
	if t == "forage" and not q.on: label(holder, "BRAK DRZEW", maxf(top,0.3)+0.45, Color("#ff5a4f"), 28)
	if t in Game.BIZ:
		var warn := "" if not q.on or not pipes_view else ( "BRAK WODY" if not q.water else ("BRAK KANAL." if not q.sew else ""))
		if warn != "": label(holder, warn, max(top,0.3)+0.45, Color("#ff5a4f"), 28)
	if pipes_view and (q.p or t == "pump" or t == "sew"):
		var color := Color("#1597e5") if q.wet else Color("#3d4148")
		var segs := [Vector4(0,0,0.22,0.22)]
		for d in Game.DIRS:
			var nx: int = x+d.x
			var ny: int = y+d.y
			if game.inside(nx,ny) and game.node_cell(game.g[ny*N+nx]):
				segs.append(Vector4(d.x*0.25, d.y*0.25, 0.5 if d.x != 0 else 0.11, 0.5 if d.y != 0 else 0.11))
		for s in segs:
			put("pipe", Vector3(s.z, 0.05, s.w), "#"+color.to_html(), s.x, 0.08, s.y)
	items[i] = cur
	heights[i] = top
	if extras.has(i): extras[i].queue_free(); extras.erase(i)
	if holder.get_child_count() > 0:
		add_child(holder); extras[i] = holder
	else:
		holder.free()

# rusztowanie, płot i żuraw na czas budowy
func scaffold(top: float) -> void:
	var h := top + 0.08
	for x in [-0.4, 0.4]:
		for z in [-0.4, 0.4]: bx(0.02, h, 0.02, "#c9a15a", x, 0, z)
	var y := 0.2
	while y < h:
		for z in [-0.4, 0.4]: bx(0.82, 0.015, 0.05, "#d9b368", 0, y, z)
		for x in [-0.4, 0.4]: bx(0.05, 0.015, 0.82, "#d9b368", x, y, 0)
		y += 0.22
	for k in [-0.47, 0.47]:
		bx(0.96, 0.1, 0.012, "#2668c9", 0, 0, k)
		bx(0.012, 0.1, 0.96, "#2668c9", k, 0, 0)
	bx(0.035, h+0.35, 0.035, "#f2b705", 0.43, 0, -0.43)
	bx(0.6, 0.03, 0.03, "#f2b705", 0.16, h+0.32, -0.43)
	bx(0.008, 0.18, 0.008, "#333333", -0.1, h+0.14, -0.43)
	bx(0.07, 0.05, 0.07, "#b0763c", -0.1, h+0.1, -0.43)

func construct(i: int) -> void:
	building[i] = BUILD_TIME

# odlicza prace; true = któraś budowa właśnie się skończyła
func work(dt: float) -> bool:
	var done := false
	for i in building.keys():
		building[i] -= dt
		if building[i] <= 0.0:
			building.erase(i)
			done = true
	return done

# strona pola od rzeki (ujęcie wody obraca się frontem do niej)
func river_yaw(x: int, y: int) -> float:
	for d in [Vector2i(0,1), Vector2i(1,0), Vector2i(-1,0), Vector2i(0,-1)]:
		if game.inside(x+d.x, y+d.y):
			var c: Dictionary = game.g[(y+d.y)*N+x+d.x]
			if c.t == "water" or c.br != "": return atan2(d.x, d.y)
	return 0.0

# chodniki wzdłuż krawędzi bez drogi, przejścia dla pieszych i latarnie
func streetside(x: int, y: int, n: Array) -> void:
	var free := Game.DIRS.filter(func(d): return not n.has(d))
	for d in free:
		var along: bool = d.x == 0
		bx(1.0 if along else 0.115, 0.016, 0.115 if along else 1.0, "#b9b6ad", d.x*0.4425, 0.02, d.y*0.4425)
	for a in n:
		for b in n:
			if a.x == 1 or (a.x == -1 and b.x == 0):
				if b.x == 0 and a.y == 0: bx(0.115, 0.017, 0.115, "#b9b6ad", a.x*0.4425, 0.02, b.y*0.4425)
	if n.size() >= 3:
		for d in n:
			for k in [-0.24, -0.12, 0.0, 0.12, 0.24]:
				bx(0.11 if d.x != 0 else 0.055, 0.002, 0.055 if d.x != 0 else 0.11, "#e8e6de", d.x*0.4 + (0.0 if d.x != 0 else k), 0.024, d.y*0.4 + (k if d.x != 0 else 0.0))
	if (x + y) % 2 == 0 and free.size() > 0:
		var d: Vector2i = free[(x + 2*y) % free.size()]
		var p := Vector3(d.x*0.465, 0, d.y*0.465)
		var arm := Vector3(-d.x, 0, -d.y)*0.07
		cyl(0.008, 0.25, "#3a4047", p.x, 0.02, p.z)
		bx(absf(arm.x)+0.012, 0.008, absf(arm.z)+0.012, "#3a4047", p.x+arm.x/2, 0.262, p.z+arm.z/2)
		bx(0.036, 0.012, 0.036, "#3a4047", p.x+arm.x, 0.258, p.z+arm.z)
		lamp(0.028, 0.012, 0.028, "#ffdc96", p.x+arm.x, 0.246, p.z+arm.z)
		put("glow", Vector3(0.62, 1, 0.62), "#ffffff", p.x+arm.x*1.6, 0.04, p.z+arm.z*1.6)

func road(x: int, y: int, q: Dictionary) -> void:
	var n := []
	for d in Game.DIRS:
		if game.type_at(x+d.x, y+d.y) == "road": n.append(d)
	var hz := n.any(func(d): return d.x != 0)
	var vt := n.any(func(d): return d.y != 0)
	var br: String = q.br
	if br != "":
		var along_z := vt and not hz
		var yaw := PI/2 if along_z else 0.0
		var b := Basis(Vector3.UP, yaw)
		var part := func(w: float, h: float, d: float, color: String, px: float, py: float, pz: float, roll := 0.0):
			cur.append(["box", Transform3D(b * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(w,h,d)), org + b*Vector3(px, py+h/2, pz)), Color(color)])
		put("water", Vector3(1, 0.012, 1), "#ffffff", 0, -0.002, 0)
		part.call(1.0, 0.02, 0.6, "#6b3f2a" if br == "bwood" else "#474b4f", 0, 0, 0)
		for z in [-0.31,0.31]:
			if br == "bwood":
				part.call(1.0,0.025,0.025,"#6b3f2a",0,0.16,z)
				for k in [-0.4,0.0,0.4]: part.call(0.045,0.2,0.045,"#5d4330",k,0,z)
			elif br == "bstone":
				part.call(1.0,0.13,0.07,"#a5553f",0,0,z); part.call(1.0,0.03,0.1,"#d5d3ca",0,0.13,z)
				for k in [-0.46,0.46]: part.call(0.1,0.22,0.12,"#cfcdc6",k,0,z)
			elif br == "bsteel":
				part.call(1.0,0.04,0.04,"#b0452f",0,0.42,z)
				for k in [-0.48,0.0,0.48]: part.call(0.04,0.44,0.04,"#b0452f",k,0,z)
				for k in [-0.24,0.24]: part.call(0.64,0.03,0.03,"#b0452f",k,0.21,z,0.72 if k < 0 else -0.72)
			else:
				for k in [-0.48,0.48]: part.call(0.05,0.8,0.05,"#d2483a",k,0,z)
				for k in [-0.24,0.24]: part.call(0.78,0.025,0.025,"#d2483a",k,0.43,z,-0.9 if k < 0 else 0.9)
				for k in [-0.24,0.0,0.24]: part.call(0.012,0.14+abs(k)*1.25,0.012,"#eeeeee",k,0,z)
		if br == "bwood": return
	var k := 0
	var rot := PI/2 if hz else 0.0
	if hz and vt:
		k = 1; rot = 0.0
		if n.size() == 2:
			k = 2
			var dx: int = n[0].x + n[1].x
			var dz: int = n[0].y + n[1].y
			rot = PI/2 * ((0 if dz > 0 else 1) if dx > 0 else (2 if dz < 0 else 3))
	var width := 1.0
	if br != "":
		k = 0; rot = 0.0 if (vt and not hz) else PI/2; width = 0.6
	cur.append(["road%d" % k, Transform3D(Basis(Vector3.UP, rot) * Basis.from_scale(Vector3(width,1,1)), org + Vector3(0,0.024,0)), Color.WHITE])
	if br == "": streetside(x, y, n)

func state_key(i: int, pipes_view: bool) -> String:
	var q: Dictionary = game.g[i]
	var x := i % N
	var y := i / N
	var extra := ""
	if q.t == "pump" or q.t == "fish": extra += str(river_yaw(x, y))
	if q.t == "field" or q.t == "orchard": extra += "s%d" % game.season()
	if q.t == "road" or q.t == "water":
		for d in Game.DIRS:
			var nx: int = x+d.x
			var ny: int = y+d.y
			if game.inside(nx,ny): extra += "%s%s," % ["r" if game.g[ny*N+nx].t == "road" else ("w" if game.g[ny*N+nx].t == "water" else "l"), game.g[ny*N+nx].br]
	var pv := ""
	if pipes_view:
		pv = "%s%s%s" % [q.p, q.wet, q.water and q.sew]
		for j in game.near(i): pv += "1" if game.node_cell(game.g[j]) else "0"
		pv += "%s%s" % [q.water, q.sew]
	return "%s|%d|%s|%s|%s|%s|%s" % [q.t, q.l, q.on, q.br, extra, pv, building.has(i)]

func sync(tool: String) -> void:
	var pv := tool in ["pipe","pump","sew"]
	var dirty := {}
	for i in game.g.size():
		var k := state_key(i, pv)
		if keys.get(i, "") == k: continue
		keys[i] = k
		model(i, pv)
		dirty[(i/N/CH)*100 + (i%N)/CH] = true
	for c in dirty: bake(c)
	terrain()
	locks()
	traffic()
	if not dirty.is_empty(): life.rebuild()

func bake(c: int) -> void:
	if chunks.has(c): chunks[c].queue_free()
	var node := Node3D.new()
	var by := {}
	var cx: int = c % 100
	var cy: int = c / 100
	for y in range(cy*CH, min(N,(cy+1)*CH)):
		for x in range(cx*CH, min(N,(cx+1)*CH)):
			for it in items.get(y*N+x, []):
				if not by.has(it[0]): by[it[0]] = []
				by[it[0]].append(it)
	for key in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key]
		mm.instance_count = by[key].size()
		for j in by[key].size():
			mm.set_instance_transform(j, by[key][j][1])
			mm.set_instance_color(j, by[key][j][2])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var from := Vector3(cx*CH-H-1.5, -0.3, cy*CH-H-1.5)
		mi.custom_aabb = Planet.bounds(from, from+Vector3(CH+3, 6, CH+3)).grow(10.0 if key == "flyer" else 1.0)
		if key.begins_with("road") or key in NO_SHADOW: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif far: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else: mi.add_to_group("shadow")
		if far and not (key.begins_with("road") or key in NO_SHADOW): mi.add_to_group("shadow")
		node.add_child(mi)
	add_child(node)
	chunks[c] = node

func locks() -> void:
	var key := str(game.own)
	if key == veil_key: return
	veil_key = key
	for c in veil.get_children(): c.queue_free()
	var fog := shader_mat("res://shaders/flat.gdshader")
	fog.set_shader_parameter("color", Color(0.87,0.91,0.93,0.55))
	for r in range(1, Game.ISL.size()):
		if not game.locked(r): continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sum := Vector2.ZERO
		var count := 0
		for i in N*N:
			if Game.shape(i % N, i / N) != r: continue
			var p := Vector3(i%N-H-0.5, 0.6, i/N-H-0.5)
			quad(st, p, p+Vector3(1,0,0), p+Vector3(1,0,1), p+Vector3(0,0,1))
			sum += Vector2(i % N - H, i / N - H)
			count += 1
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = fog
		var rc: Rect2i = Game.ISL[r]
		m.custom_aabb = Planet.bounds(Vector3(rc.position.x-H-2, 0, rc.position.y-H-2), Vector3(rc.end.x-H+2, 1, rc.end.y-H+2))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veil.add_child(m)
		var holder := Node3D.new()
		holder.transform = Planet.place(Vector3(sum.x/count, 1.0, sum.y/count))
		veil.add_child(holder)
		label(holder, "ZABLOKOWANE\n%d zł" % Game.PRICE[game.own.size()], 2.0, Color("#ffd43b"), 40)
		(holder.get_child(0) as Label3D).pixel_size = 0.017

# --- samochody ---
func is_road(c: Vector2i) -> bool:
	return game.type_at(c.x, c.y) == "road"

func exits(c: Vector2i) -> Array:
	return Game.DIRS.filter(func(d): return is_road(c+d))

func plan(a: Dictionary) -> void:
	var inn := Vector2(a.din)
	var opts := exits(a.c).filter(func(d): return d != -a.din)
	a.dout = opts.pick_random() if opts.size() > 0 else -a.din
	var out := Vector2(a.dout)
	var c := Vector2(a.c) - Vector2(H,H)
	var p0 := c - inn*0.5 + Vector2(-inn.y, inn.x)*LANE
	var p3 := c + out*0.5 + Vector2(-out.y, out.x)*LANE
	var p1: Vector2
	var p2: Vector2
	if a.dout == -a.din:
		p1 = p0 + inn*0.7; p2 = p3 + inn*0.7
	elif a.dout == a.din:
		p1 = p0 + inn/3; p2 = p3 - out/3
	else:
		var k := c + Vector2(-(inn.y+out.y), inn.x+out.x)*LANE
		p1 = p0.lerp(k, 0.55); p2 = p3.lerp(k, 0.55)
	a.p = [p0,p1,p2,p3]
	a.len = 0.0
	var q := p0
	for s in range(1,9):
		var n := bez(a.p, s/8.0)
		a.len += q.distance_to(n)
		q = n

func bez(p: Array, t: float) -> Vector2:
	return (p[0] as Vector2).bezier_interpolate(p[1], p[2], p[3], t)

const PAINTS := ["#c0392b","#2e6da4","#e8e8e8","#e0a81e","#2f7d55","#3a3f46","#8e44ad","#d97c2b","#8fb7c9"]
const LENGTH := {"sedan":0.34, "hatch":0.28, "van":0.38, "truck":0.45, "bus":0.52, "taxi":0.34, "police":0.34, "ambulance":0.38}
var fleet := {}     # typ -> MultiMesh (wszystkie auta jednego typu to jedno rysowanie)
var shades: MultiMesh
var beams: MultiMesh

func pool(mesh: Mesh, size: int, shadow := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = size
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-60,-60,-60), Vector3(120,70,120))
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm

func new_car() -> Dictionary:
	var r := randf()
	var type := "sedan"
	for pair in [["sedan",0.28],["hatch",0.25],["van",0.12],["truck",0.1],["bus",0.1],["taxi",0.08],["police",0.04],["ambulance",0.03]]:
		r -= pair[1]
		if r <= 0.0:
			type = pair[0]
			break
	var color: String = {"bus": ["#f2b705","#2e8b57","#c0392b"].pick_random(), "taxi":"#f2b705", "police":"#f4f6f7", "ambulance":"#f4f6f7"}.get(type, PAINTS.pick_random())
	return {"type":type, "color":Color(color), "len_":LENGTH[type], "pos":Vector3.ZERO, "h":Vector2.RIGHT}

func traffic() -> void:
	if fleet.is_empty():
		for k in LENGTH: fleet[k] = pool(meshes["car_"+k], 100)
		shades = pool(meshes.blob, 100)
		beams = pool(meshes.glow, 100)
	var roads: Array = []
	for i in game.g.size():
		if game.g[i].t == "road":
			var c := Vector2i(i%N, i/N)
			if exits(c).size() > 0: roads.append(c)
	var want: int = min(80, ceili(roads.size()*0.14))
	for i in range(cars.size()-1, -1, -1):
		var a: Dictionary = cars[i]
		if i >= want or not is_road(a.c) or not is_road(a.c + a.dout):
			cars.remove_at(i)
	for tries in 300:
		if cars.size() >= want: break
		var c: Vector2i = roads.pick_random()
		if cars.any(func(a): return a.c == c): continue
		var a := new_car()
		a.merge({"c":c, "din":exits(c).pick_random(), "t":randf()*0.5, "speed":0.7+randf()*0.35, "wait":0.0})
		plan(a)
		pose(a)
		cars.append(a)
	draw_cars()

func pose(a: Dictionary) -> void:
	var q := bez(a.p, a.t)
	a.h = (bez(a.p, min(1.0,a.t+0.02)) - bez(a.p, max(0.0,a.t-0.02))).normalized()
	a.pos = Vector3(q.x, 0.026, q.y)

func draw_cars() -> void:
	var used := {}
	for k in fleet: used[k] = 0
	var n := 0
	for a in cars:
		var h: Vector2 = a.h
		var basis_ := Basis(Vector3.UP, atan2(-h.y, h.x))
		var mm: MultiMesh = fleet[a.type]
		var j: int = used[a.type]
		mm.set_instance_transform(j, Transform3D(basis_, a.pos))
		mm.set_instance_color(j, a.color)
		used[a.type] = j+1
		var ln: float = a.len_
		shades.set_instance_transform(n, Transform3D(basis_ * Basis.from_scale(Vector3(ln*1.45, 1, 0.3)), a.pos + Vector3(0, 0.002, 0)))
		shades.set_instance_color(n, Color.WHITE)
		beams.set_instance_transform(n, Transform3D(basis_ * Basis.from_scale(Vector3(0.5, 1, 0.28)), a.pos + basis_.x*(ln/2+0.2) + Vector3(0, 0.006, 0)))
		beams.set_instance_color(n, Color.WHITE)
		n += 1
	for k in fleet: (fleet[k] as MultiMesh).visible_instance_count = used[k]
	shades.visible_instance_count = n
	beams.visible_instance_count = n

func animate(dt: float) -> void:
	dt = min(dt, 0.05)
	view()
	for a in cars:
		var blocked := false
		if a.wait < 2.0:
			for b in cars:
				if is_same(a,b) or a.h.dot(b.h) < 0.5: continue
				var d := Vector2(b.pos.x - a.pos.x, b.pos.z - a.pos.z)
				var f := d.dot(a.h)
				if f > 0 and f < (a.len_ + b.len_)/2 + 0.14 and abs(d.cross(a.h)) < 0.15:
					blocked = true
					break
		if blocked:
			a.wait += dt
			continue
		a.wait = 0.0
		a.t += dt*a.speed/a.len
		if a.t >= 1.0:
			var nx: Vector2i = a.c + a.dout
			if not is_road(nx): a.t = 1.0
			else:
				a.c = nx; a.din = a.dout; a.t -= 1.0
				plan(a)
		pose(a)
	draw_cars()

# z daleka: bez cieni budynków i bez pieszych (i tak ich nie widać)
func view() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var from := cam.global_position - Planet.CENTER
	var d := (from.length() - Planet.R) / maxf(0.15, -(-cam.global_basis.z).dot(from.normalized()))
	var now_far := d > (55.0 if far else 62.0)
	life.people.visible = life_on and d < 48.0
	if now_far == far: return
	far = now_far
	for n in get_tree().get_nodes_in_group("shadow"):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
