# Siatki budowane z kodu: auta, ludzie, łódki, ptaki, samolot, drobne elementy
extends RefCounted

# numery części dla shaders/agent.gdshader
const FIX := 0
const PAINT := 1
const HEAD := 2
const TAIL := 3
const GLASS := 4
const LIMB := 5

const GL := Color("#2b4258")
const TYRE := Color("#1a1c1f")
const HUB := Color("#b8bec4")

var st: SurfaceTool
var smooth_uv := true   # kolor w UV (agenci) albo biały wierzchołek (szyldy, bryły)

func _init() -> void:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func done(mat: Material = null) -> ArrayMesh:
	if mat: st.set_material(mat)
	return st.commit()

# wielokąt wypukły; punkty przeciwnie do zegara patrząc z zewnątrz
func poly(pts: Array, col: Color, part := 0) -> void:
	var n: Vector3 = (pts[1]-pts[0]).cross(pts[2]-pts[0]).normalized()
	for i in range(1, pts.size()-1):
		for p in [pts[0], pts[i+1], pts[i]]:
			st.set_normal(n)
			st.set_uv(Vector2(col.r, col.g))
			st.set_uv2(Vector2(col.b, part))
			st.add_vertex(p)

# bryła o dolnym i górnym czworokącie (skosy szyb, dziobów, ogonów)
func hexa(b: Array, t: Array, col: Color, part := 0, side_col := col, side_part := part) -> void:
	poly([t[0], t[1], t[2], t[3]], col, part)
	poly([b[3], b[2], b[1], b[0]], col, part)
	for i in 4:
		var j := (i+1) % 4
		poly([b[i], b[j], t[j], t[i]], side_col, side_part)

# prostopadłościan z osobnym przycięciem góry z przodu (+x) i z tyłu
func slab(x0: float, x1: float, y0: float, y1: float, w: float, col: Color, part := 0, front := 0.0, back := 0.0, narrow := 0.0, side_col := col, side_part := part) -> void:
	var a := w/2
	var c := w/2 - narrow
	var b := [Vector3(x0,y0,a), Vector3(x1,y0,a), Vector3(x1,y0,-a), Vector3(x0,y0,-a)]
	var t := [Vector3(x0+back,y1,c), Vector3(x1-front,y1,c), Vector3(x1-front,y1,-c), Vector3(x0+back,y1,-c)]
	hexa(b, t, col, part, side_col, side_part)

func _box(c: Vector3, s: Vector3, col: Color, part: int) -> void:
	var h := s/2
	var b := [c+Vector3(-h.x,-h.y,h.z), c+Vector3(h.x,-h.y,h.z), c+Vector3(h.x,-h.y,-h.z), c+Vector3(-h.x,-h.y,-h.z)]
	var t := []
	for p in b: t.append(p + Vector3(0, s.y, 0))
	hexa(b, t, col, part)

# walec wzdłuż osi Z (koła)
func wheel(c: Vector3, r: float, w: float, seg := 8) -> void:
	var front := []
	var back := []
	for i in seg:
		var a := TAU*i/seg
		var d := Vector3(cos(a)*r, sin(a)*r, 0)
		front.append(c + d + Vector3(0,0,w/2))
		back.append(c + d - Vector3(0,0,w/2))
	for i in seg:
		var j := (i+1) % seg
		poly([front[i], back[i], back[j], front[j]], TYRE)
	poly(front, TYRE)
	var rev := back.duplicate()
	rev.reverse()
	poly(rev, TYRE)
	var side := 1.0 if c.z >= 0 else -1.0
	var hub := []
	for i in 6:
		var a := TAU*i/6.0*side
		hub.append(c + Vector3(cos(a)*r*0.5, sin(a)*r*0.5, side*(w/2+0.001)))
	poly(hub, HUB)

func wheels(xf: float, xr: float, z: float, r := 0.035) -> void:
	for x in [xf, xr]:
		for s in [z, -z]: wheel(Vector3(x, r, s), r, 0.028)

func lights(front: float, back: float, y: float, z: float) -> void:
	for s in [z, -z]:
		_box(Vector3(front, y, s), Vector3(0.008, 0.02, 0.032), Color("#fff3c0"), HEAD)
		_box(Vector3(back, y, s), Vector3(0.008, 0.02, 0.03), Color("#c32018"), TAIL)

# --- pojazdy (przód w stronę +X) ---
static func car(kind: String, mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	var w := Color.WHITE
	var dark := Color("#2a2e33")
	match kind:
		"sedan", "taxi", "police":
			s.slab(-0.17, 0.17, 0.03, 0.098, 0.17, w, PAINT, 0.02, 0.008, 0.008)
			s.slab(-0.11, 0.075, 0.098, 0.155, 0.158, GL, GLASS, 0.055, 0.03, 0.014)
			s.slab(-0.078, 0.02, 0.155, 0.166, 0.13, w, PAINT, 0.006, 0.006)
			s.slab(-0.04, -0.028, 0.098, 0.156, 0.154, w, PAINT, 0.0, 0.0, 0.012)
			s._box(Vector3(0.171, 0.05, 0), Vector3(0.008, 0.026, 0.12), dark, FIX)
			s.wheels(0.105, -0.105, 0.078)
			s.lights(0.17, -0.171, 0.076, 0.055)
			if kind == "taxi":
				s._box(Vector3(-0.03, 0.18, 0), Vector3(0.03, 0.026, 0.07), Color("#fff1a8"), HEAD)
			if kind == "police":
				s._box(Vector3(-0.03, 0.176, 0.022), Vector3(0.028, 0.02, 0.04), Color("#2255ff"), TAIL)
				s._box(Vector3(-0.03, 0.176, -0.022), Vector3(0.028, 0.02, 0.04), Color("#e02020"), TAIL)
				s._box(Vector3(0.0, 0.07, 0), Vector3(0.11, 0.028, 0.174), Color("#1f3f8f"), FIX)
		"hatch":
			s.slab(-0.14, 0.14, 0.03, 0.1, 0.165, w, PAINT, 0.02, 0.005, 0.008)
			s.slab(-0.135, 0.06, 0.1, 0.162, 0.156, GL, GLASS, 0.055, 0.008, 0.014)
			s.slab(-0.127, 0.008, 0.162, 0.173, 0.13, w, PAINT, 0.006, 0.004)
			s.wheels(0.087, -0.087, 0.076)
			s.lights(0.14, -0.141, 0.076, 0.052)
		"van", "ambulance":
			s.slab(-0.19, 0.19, 0.032, 0.11, 0.175, w, PAINT, 0.018, 0.0, 0.004)
			s.slab(-0.19, 0.13, 0.11, 0.205, 0.172, w, PAINT, 0.05, 0.006, 0.006)
			s.slab(0.06, 0.14, 0.112, 0.17, 0.176, GL, GLASS, 0.035, 0.0, 0.006)
			s.wheels(0.12, -0.12, 0.08)
			s.lights(0.19, -0.191, 0.078, 0.056)
			if kind == "ambulance":
				s._box(Vector3(-0.04, 0.09, 0), Vector3(0.22, 0.022, 0.178), Color("#d62f2f"), FIX)
				for z in [0.0875, -0.0875]:
					s._box(Vector3(-0.07, 0.155, z), Vector3(0.06, 0.02, 0.004), Color("#d62f2f"), FIX)
					s._box(Vector3(-0.07, 0.155, z), Vector3(0.02, 0.06, 0.004), Color("#d62f2f"), FIX)
				s._box(Vector3(0.05, 0.215, 0), Vector3(0.035, 0.022, 0.1), Color("#2a6bff"), TAIL)
		"truck":
			s.slab(0.09, 0.22, 0.035, 0.11, 0.17, w, PAINT, 0.008)
			s.slab(0.09, 0.212, 0.11, 0.19, 0.168, GL, GLASS, 0.035, 0.0, 0.008)
			s.slab(0.09, 0.178, 0.19, 0.203, 0.154, w, PAINT, 0.004)
			s.slab(-0.23, 0.075, 0.07, 0.225, 0.18, Color("#e6e3da"), FIX)
			s._box(Vector3(-0.02, 0.05, 0), Vector3(0.4, 0.03, 0.1), dark, FIX)
			s.wheels(0.155, -0.16, 0.082, 0.04)
			s.wheels(-0.07, -0.07, 0.082, 0.04)
			s.lights(0.22, -0.231, 0.072, 0.055)
		"bus":
			s.slab(-0.26, 0.26, 0.035, 0.105, 0.178, w, PAINT, 0.004, 0.004)
			s.slab(-0.258, 0.258, 0.105, 0.175, 0.176, GL, GLASS, 0.014, 0.006, 0.003)
			for x in [-0.255, -0.15, -0.05, 0.05, 0.15]:
				s._box(Vector3(x, 0.14, 0), Vector3(0.016, 0.07, 0.179), w, PAINT)
			s.slab(-0.252, 0.244, 0.175, 0.2, 0.174, w, PAINT, 0.012, 0.012, 0.014)
			s._box(Vector3(-0.08, 0.208, 0), Vector3(0.11, 0.018, 0.09), Color("#c9ced2"), FIX)
			s.wheels(0.165, -0.165, 0.082, 0.038)
			s.lights(0.261, -0.261, 0.07, 0.058)
		"firetruck":
			var red := Color("#d8271e")
			s.slab(0.09, 0.24, 0.04, 0.13, 0.185, red, FIX, 0.008)
			s.slab(0.09, 0.232, 0.13, 0.205, 0.183, GL, GLASS, 0.03, 0.0, 0.006)
			s.slab(0.09, 0.2, 0.205, 0.225, 0.17, red, FIX, 0.004)
			s.slab(-0.25, 0.08, 0.05, 0.17, 0.185, red, FIX)
			for x in [-0.19, -0.1, -0.01]:
				s._box(Vector3(x, 0.11, 0), Vector3(0.07, 0.085, 0.189), Color("#c9ced2"), FIX)
			s._box(Vector3(-0.005, 0.066, 0), Vector3(0.485, 0.016, 0.19), Color("#f4efe4"), FIX)
			# drabina
			for z in [0.035, -0.035]:
				s._box(Vector3(-0.04, 0.215, z), Vector3(0.44, 0.014, 0.012), Color("#dfe3e6"), FIX)
			for i in 10:
				s._box(Vector3(-0.24 + i*0.045, 0.214, 0), Vector3(0.01, 0.008, 0.07), Color("#dfe3e6"), FIX)
			s._box(Vector3(-0.16, 0.19, 0), Vector3(0.06, 0.045, 0.08), Color("#555b61"), FIX)
			for z in [0.05, -0.05]:
				s._box(Vector3(0.15, 0.234, z), Vector3(0.03, 0.02, 0.04), Color("#2a6bff"), TAIL)
			s.wheels(0.165, -0.175, 0.086, 0.043)
			s.wheels(-0.08, -0.08, 0.086, 0.043)
			s.lights(0.24, -0.251, 0.085, 0.06)
	return s.done(mat)

# ludzik; koszulka bierze kolor instancji
static func person(mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	var skin := Color("#d9a184")
	for z in [0.011, -0.011]:
		s._box(Vector3(0, 0.022, z), Vector3(0.018, 0.044, 0.016), Color("#2c3a55"), LIMB)
		s._box(Vector3(0, 0.063, z*2.6), Vector3(0.015, 0.038, 0.01), skin, FIX)
	s._box(Vector3(0, 0.064, 0), Vector3(0.028, 0.042, 0.042), Color.WHITE, PAINT)
	s.hexa([Vector3(-0.013,0.089,0.013), Vector3(0.013,0.089,0.013), Vector3(0.013,0.089,-0.013), Vector3(-0.013,0.089,-0.013)],
		[Vector3(-0.012,0.112,0.012), Vector3(0.012,0.112,0.012), Vector3(0.012,0.112,-0.012), Vector3(-0.012,0.112,-0.012)], skin)
	s._box(Vector3(-0.002, 0.117, 0), Vector3(0.031, 0.012, 0.028), Color("#4a3124"), FIX)
	return s.done(mat)

static func boat(sail: bool, mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	var white := Color("#f2f0ea")
	# kadłub ze szpiczastym dziobem
	s.hexa([Vector3(-0.2,-0.02,0.06), Vector3(0.1,-0.02,0.06), Vector3(0.1,-0.02,-0.06), Vector3(-0.2,-0.02,-0.06)],
		[Vector3(-0.22,0.06,0.085), Vector3(0.11,0.06,0.085), Vector3(0.11,0.06,-0.085), Vector3(-0.22,0.06,-0.085)], Color.WHITE, PAINT)
	s.hexa([Vector3(0.1,-0.02,0.06), Vector3(0.21,-0.02,0.002), Vector3(0.21,-0.02,-0.002), Vector3(0.1,-0.02,-0.06)],
		[Vector3(0.11,0.06,0.085), Vector3(0.27,0.068,0.003), Vector3(0.27,0.068,-0.003), Vector3(0.11,0.06,-0.085)], Color.WHITE, PAINT)
	s._box(Vector3(-0.055, 0.064, 0), Vector3(0.31, 0.01, 0.14), Color("#b98d5a"), FIX)
	if sail:
		s._box(Vector3(0.02, 0.27, 0), Vector3(0.014, 0.42, 0.014), Color("#8a6a48"), FIX)
		for side in [0.004, -0.004]:
			var a := Vector3(0.03, 0.46, side)
			var b := Vector3(-0.2, 0.11, side)
			var c := Vector3(0.03, 0.11, side)
			var d := Vector3(0.23, 0.09, side)
			var e := Vector3(0.035, 0.4, side)
			if side > 0:
				s.poly([a, b, c], white); s.poly([e, c, d], Color("#e8e4d8"))
			else:
				s.poly([a, c, b], white); s.poly([e, d, c], Color("#e8e4d8"))
	else:
		s.slab(-0.13, 0.03, 0.065, 0.12, 0.11, white, FIX, 0.02, 0.0, 0.006)
		s.slab(-0.12, 0.012, 0.085, 0.108, 0.114, GL, GLASS, 0.012)
		s.slab(-0.14, 0.0, 0.12, 0.132, 0.12, Color.WHITE, PAINT)
		s._box(Vector3(-0.2, 0.09, 0), Vector3(0.008, 0.06, 0.008), Color("#555555"), FIX)
		s._box(Vector3(-0.215, 0.115, 0), Vector3(0.03, 0.02, 0.003), Color("#d2302a"), FIX)
	# ślad na wodzie
	for side in [0.11, -0.11]:
		s._box(Vector3(-0.3, -0.004, side), Vector3(0.16, 0.004, 0.016), Color("#cfe6f2"), FIX)
	return s.done(mat)

static func bird(mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	var white := Color("#eef0f2")
	s.slab(-0.05, 0.05, -0.008, 0.012, 0.022, white, FIX, 0.02, 0.01)
	for side in [1.0, -1.0]:
		var a := Vector3(0.02, 0.008, side*0.008)
		var b := Vector3(-0.02, 0.008, side*0.008)
		var c := Vector3(-0.025, 0.008, side*0.1)
		var up := [a, b, c] if side < 0 else [a, c, b]
		if (up[1]-up[0]).cross(up[2]-up[0]).y < 0: up.reverse()
		s.poly(up, Color("#dde2e6"), LIMB)
		up.reverse()
		s.poly(up, Color("#9aa3ab"), LIMB)
	return s.done(mat)

# samolot pasażerski (przód +X), kolor instancji = ogon i pas
static func plane(mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	var white := Color("#f3f5f6")
	var grey := Color("#c4cbd0")
	s.slab(-0.14, 0.14, 0.06, 0.092, 0.084, grey, FIX)
	s.slab(-0.14, 0.14, 0.092, 0.135, 0.084, white, FIX, 0.0, 0.0, 0.016)
	s.hexa([Vector3(0.14,0.06,0.042), Vector3(0.22,0.082,0.01), Vector3(0.22,0.082,-0.01), Vector3(0.14,0.06,-0.042)],
		[Vector3(0.14,0.135,0.026), Vector3(0.22,0.098,0.008), Vector3(0.22,0.098,-0.008), Vector3(0.14,0.135,-0.026)], white)
	s.hexa([Vector3(-0.25,0.1,0.008), Vector3(-0.14,0.06,0.042), Vector3(-0.14,0.06,-0.042), Vector3(-0.25,0.1,-0.008)],
		[Vector3(-0.25,0.118,0.008), Vector3(-0.14,0.135,0.026), Vector3(-0.14,0.135,-0.026), Vector3(-0.25,0.118,-0.008)], white)
	s._box(Vector3(0.0, 0.112, 0), Vector3(0.26, 0.014, 0.078), GL, GLASS)
	s._box(Vector3(0.168, 0.11, 0), Vector3(0.022, 0.016, 0.05), GL, GLASS)
	for side in [1.0, -1.0]:
		# skrzydła skośne i stateczniki poziome
		var z0: float = side*0.035
		var z1: float = side*0.27
		var wing := [Vector3(0.05,0.082,z0), Vector3(-0.06,0.092,z1), Vector3(-0.1,0.092,z1), Vector3(-0.05,0.082,z0)]
		var tail := [Vector3(-0.17,0.11,z0*0.4), Vector3(-0.235,0.115,z1*0.45), Vector3(-0.26,0.115,z1*0.45), Vector3(-0.23,0.11,z0*0.4)]
		for q in [wing, tail]:
			var low: Array = q.duplicate()
			if (low[1]-low[0]).cross(low[2]-low[0]).y > 0: low.reverse()
			var high := []
			var rev: Array = low.duplicate()
			rev.reverse()
			for p in low: high.append(p + Vector3(0, 0.01, 0))
			s.hexa(low, high, grey)
		s.slab(-0.035, 0.04, 0.047, 0.075, 0.0001, grey)
		s._box(Vector3(0.0, 0.058, side*0.1), Vector3(0.075, 0.032, 0.032), Color.WHITE, PAINT)
		s._box(Vector3(0.04, 0.058, side*0.1), Vector3(0.006, 0.024, 0.024), Color("#20242a"), FIX)
		s._box(Vector3(-0.085, 0.1, side*0.272), Vector3(0.035, 0.02, 0.008), Color("#ff3322") if side < 0 else Color("#22ff66"), TAIL if side < 0 else HEAD)
		s._box(Vector3(-0.04, 0.035, side*0.04), Vector3(0.016, 0.05, 0.012), TYRE, FIX)
	s._box(Vector3(0.13, 0.035, 0), Vector3(0.012, 0.05, 0.012), TYRE, FIX)
	s.hexa([Vector3(-0.24,0.115,0.006), Vector3(-0.16,0.13,0.006), Vector3(-0.16,0.13,-0.006), Vector3(-0.24,0.115,-0.006)],
		[Vector3(-0.275,0.23,0.004), Vector3(-0.235,0.23,0.004), Vector3(-0.235,0.23,-0.004), Vector3(-0.275,0.23,-0.004)], Color.WHITE, PAINT)
	return s.done(mat)

# --- bryły dla shaders/solid.gdshader ---
# dach dwuspadowy 1x1x1, kalenica wzdłuż X
static func gable(mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	var a := Vector3(-0.5,-0.5,0.5)
	var b := Vector3(0.5,-0.5,0.5)
	var c := Vector3(0.5,-0.5,-0.5)
	var d := Vector3(-0.5,-0.5,-0.5)
	var e := Vector3(-0.5,0.5,0)
	var f := Vector3(0.5,0.5,0)
	for q in [[a,b,f,e], [c,d,e,f], [b,c,f], [d,a,e]]: s.uv_poly(q)
	return s.done(mat)

# półwalec (hangar, dach terminalu), 1x1x1 od y=0 w dół do -0.5, oś wzdłuż Z
static func vault(mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	var front := []
	var back := []
	for i in 9:
		var a := PI*i/8.0
		front.append(Vector3(cos(a)*0.5, sin(a)-0.5, 0.5))
		back.append(Vector3(cos(a)*0.5, sin(a)-0.5, -0.5))
	for i in 8: s.uv_poly([front[i], back[i], back[i+1], front[i+1]])
	s.uv_poly(front)
	back.reverse()
	s.uv_poly(back)
	return s.done(mat)

func uv_poly(pts: Array) -> void:
	var n: Vector3 = (pts[1]-pts[0]).cross(pts[2]-pts[0]).normalized()
	for i in range(1, pts.size()-1):
		for p in [pts[0], pts[i+1], pts[i]]:
			st.set_normal(n)
			st.set_uv(Vector2(p.x + p.z, p.y))
			st.add_vertex(p)

# płótno flagi: od masztu (x=0) w stronę +X
static func flag(mat: Material) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2.ONE
	p.orientation = PlaneMesh.FACE_Z
	p.center_offset = Vector3(0.5, 0, 0)
	p.subdivide_width = 6
	p.material = mat
	return p

# huśtawka: punkt obrotu w (0,0,0), siedzisko na dole
static func swing(mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	for x in [-0.025, 0.025]:
		s.uv_box(Vector3(x, -0.075, 0), Vector3(0.006, 0.15, 0.006))
	s.uv_box(Vector3(0, -0.155, 0), Vector3(0.065, 0.012, 0.035))
	s.uv_box(Vector3(0, -0.12, 0), Vector3(0.038, 0.055, 0.025))
	s.uv_box(Vector3(0, -0.08, 0), Vector3(0.025, 0.025, 0.025))
	return s.done(mat)

func uv_box(c: Vector3, s: Vector3) -> void:
	var h := s/2
	var v := func(x: float, y: float, z: float) -> Vector3: return c + Vector3(x*h.x, y*h.y, z*h.z)
	for f in [[[-1,-1,1],[1,-1,1],[1,1,1],[-1,1,1]], [[1,-1,-1],[-1,-1,-1],[-1,1,-1],[1,1,-1]], [[1,-1,1],[1,-1,-1],[1,1,-1],[1,1,1]], [[-1,-1,-1],[-1,-1,1],[-1,1,1],[-1,1,-1]], [[-1,1,1],[1,1,1],[1,1,-1],[-1,1,-1]], [[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1]]]:
		uv_poly(f.map(func(a): return v.call(a[0], a[1], a[2])))

# strumienie fontanny: kropelki o różnych fazach (liczone w shaderze)
static func spray(mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	for k in 56:
		var ph := fmod(k*0.618, 1.0)
		var ang := TAU*(k % 8)/8.0
		var r := 0.009
		var top := Vector3(0, r*1.6, 0)
		var base := [Vector3(r,0,0), Vector3(-r*0.5,0,-r*0.87), Vector3(-r*0.5,0,r*0.87)]
		for i in 3:
			var tri := [base[i], base[(i+1)%3], top]
			var n: Vector3 = (tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()
			for p in [tri[0], tri[2], tri[1]]:
				s.st.set_normal(n)
				s.st.set_uv(Vector2.ZERO)
				s.st.set_uv2(Vector2(ph, ang))
				s.st.add_vertex(p)
	return s.done(mat)

# --- gwiazdki i szyldy (shaders/sign.gdshader) ---
const FONT := {"S":["111","100","111","001","111"], "K":["101","101","110","101","101"], "L":["100","100","100","100","111"],
	"E":["111","100","110","100","111"], "P":["111","101","111","100","100"], "H":["101","101","111","101","101"],
	"O":["111","101","101","101","111"], "T":["111","010","010","010","010"]}

func flat_(pts: Array, outline: float) -> void:
	for i in range(1, pts.size()-1):
		for p in [pts[0], pts[i], pts[i+1]]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(outline, 0))
			st.add_vertex(Vector3(p.x, p.y, 0))

func rect(x: float, y: float, w: float, h: float, outline: float) -> void:
	flat_([Vector2(x,y), Vector2(x+w,y), Vector2(x+w,y+h), Vector2(x,y+h)], outline)

static func sign_text(text: String, px: float, mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	var x0 := -(text.length()*4 - 1)*px/2
	# najpierw obwódka całości, potem litery
	for pass_ in [1.0, 0.0]:
		var m: float = px*0.65*pass_
		for i in text.length():
			var rows: Array = FONT[text[i]]
			for r in 5:
				for c in 3:
					if rows[r][c] == "1": s.rect(x0 + (i*4+c)*px - m, (2-r)*px - m, px+2*m, px+2*m, pass_)
	return s.done(mat)

static func stars(count: int, mat: Material) -> ArrayMesh:
	var s = load("res://shapes.gd").new()
	for k in count:
		var cx := (k - (count-1)/2.0)*0.088
		for pass_ in [1.0, 0.0]:
			var r: float = 0.048 if pass_ > 0 else 0.035
			var pts := []
			for i in 10:
				var a := PI/2 + TAU*i/10.0
				pts.append(Vector2(cx + cos(a)*r*(1.0 if i % 2 == 0 else 0.48), sin(a)*r*(1.0 if i % 2 == 0 else 0.48)))
			for i in 10: s.flat_([Vector2(cx,0), pts[i], pts[(i+1)%10]], pass_)
	return s.done(mat)
