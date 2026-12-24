# Elektrownia: chłodnie kominowe, maszynownia, komin, transformator i animacje.
# Wszystko trafia do paczek sektora (world.put), bez osobnych węzłów.
extends RefCounted

# hiperboloida chłodni (powłoka zewnętrzna i wewnętrzna)
static func tower_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 24
	var rings := 10
	var radius := func(h: float) -> float: return 0.5 * sqrt(0.36 + pow((h - 0.72) / 0.62, 2.0) * 0.48)
	for side in [1.0, -1.0]:
		var k := 1.0 if side > 0 else 0.9
		for j in rings:
			for i in seg:
				var quad := []
				for c in [[0,0],[1,0],[1,1],[0,1]]:
					var h: float = float(j + c[1]) / rings
					var a: float = TAU * (i + c[0]) / seg
					var r: float = radius.call(h) * k
					var slope: float = (radius.call(h + 0.01) - radius.call(h - 0.01)) / 0.02
					var n: Vector3 = Vector3(cos(a), -slope, sin(a)).normalized() * side
					quad.append([Vector3(cos(a) * r, h, sin(a) * r), n, Vector2(2.0 * (i + c[0]) / seg, 1.0 - h)])
				var order := [0,1,2,0,2,3] if side > 0 else [0,2,1,0,3,2]
				for v in order:
					st.set_normal(quad[v][1])
					st.set_uv(quad[v][2])
					st.set_color(Color.WHITE)
					st.add_vertex(quad[v][0])
	st.set_material(mat)
	return st.commit()

# kłęby pary/dymu (shaders/steam.gdshader): jedna instancja na kłąb
static func steam(w, count: int, color: String, rise: float, x: float, y: float, z: float) -> void:
	for i in count:
		w.put("steam", Vector3(1.0 + float(i)/count, rise, 1.0), color, x, y, z)

# w = świat (world.gd), holder = węzeł pola na animacje
static func build(w, level: int) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#8d8f8c", 0, 0.008, 0)
	# chłodnie
	var towers := [Vector3(-0.24, 0.0, -0.22), Vector3(0.22, 0.0, -0.25)]
	var h := 0.68
	for i in towers.size():
		var p: Vector3 = towers[i]
		var s := 0.42 if i == 0 else 0.36
		w.put("tower", Vector3(s, h, s), "#ffffff", p.x, 0.012, p.z)
		w.put("blob", Vector3(s*1.5, 1, s*1.5), "#ffffff", p.x, 0.017, p.z)
		steam(w, 10 + level*3, "#f5f7fcd9", 0.9 + level*0.15, p.x, h - 0.02, p.z)
	# maszynownia z cegły, okna i dach
	w.put("brick", Vector3(0.52, 0.22, 0.28), "#ffffff", -0.16, 0.12, 0.26)
	w.put("metal", Vector3(0.55, 0.035, 0.31), "#b9c2c8", -0.16, 0.248, 0.26)
	w.put("blob", Vector3(0.72, 1, 0.45), "#ffffff", -0.16, 0.017, 0.26)
	for k in 5:
		w.put("screen", Vector3(0.05, 0.09, 0.006), "#ffd97a", -0.36 + k*0.1, 0.13, 0.401)
	# rury z chłodni do maszynowni
	for x in [-0.24, 0.02]:
		w.put("metal", Vector3(0.045, 0.045, 0.26), "#d8a13a", x, 0.07, 0.03)
	# wentylatory na dachu
	for x in [-0.3, -0.04]:
		w.cyl(0.062, 0.03, "#5b646b", x, 0.265, 0.26)
		w.put("fan", Vector3(0.11, 0.008, 0.022), "#d1d9de", x, 0.302, 0.26)
		w.put("fan", Vector3(0.022, 0.008, 0.11), "#d1d9de", x, 0.302, 0.26)
	# komin w pasy, z lampą ostrzegawczą i dymem
	var top := 0.75 + level*0.12
	for k in 6:
		w.cyl(0.042 - k*0.003, top/6.0, "#c9362c" if k % 2 == 1 else "#e9e6df", 0.37, k*top/6.0, 0.1)
	w.put("blink", Vector3(0.045, 0.045, 0.045), "#ff2a12", 0.37, top + 0.025, 0.14)
	steam(w, 8, "#8c9199a0", 0.8, 0.37, top, 0.1)
	# transformatory i iskry
	for x in [0.18, 0.36]:
		w.put("metal", Vector3(0.11, 0.1, 0.13), "#6f8590", x, 0.064, 0.33)
		for dx in [-0.03, 0.03]:
			w.cyl(0.012, 0.07, "#e8d9b0", x+dx, 0.11, 0.33)
	w.put("box", Vector3(0.24, 0.006, 0.006), "#2b2f33", 0.27, 0.182, 0.33)
	for x in [0.24, 0.31]:
		w.put("spark", Vector3(0.04, 0.04, 0.04), "#7fd4ff", x, 0.19, 0.33, Vector3(0.6, 0.4, 0.7))
	return top
