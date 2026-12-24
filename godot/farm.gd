# Rolnictwo i pokarm: pola, sad, farma, przystań rybacka, chata zbieracza (bryły z world.put)
extends RefCounted

# pole wygląda inaczej w każdej porze roku (0 wiosna, 1 lato, 2 jesień, 3 zima)
static func field(w, season: int, worked: bool, variant: float) -> float:
	var soil := "#c29663" if season != 3 else "#b3a899"
	if not worked: soil = "#b3a272"
	w.put("pad", Vector3(0.98, 0.012, 0.98), soil, 0, 0.006, 0)
	var along := variant > 0.5
	for k in 6:
		var p := -0.375 + k*0.15
		var x := p if along else 0.0
		var z := 0.0 if along else p
		var h := 0.022
		var color := "#b4ea72"
		if not worked: color = "#b5b677"
		elif season == 1: color = "#92d454"; h = 0.06
		elif season == 2: color = "#ffdc6a"; h = 0.075
		elif season == 3: color = "#e8ecef"; h = 0.008
		w.bx(0.07 if along else 0.9, h, 0.9 if along else 0.07, color, x, 0.012, z)
	if worked and season == 2 and variant > 0.78:
		w.put("cyl", Vector3(0.13, 0.11, 0.13), "#c99a2e", 0.075, 0.075, 0.1, Vector3(0, 0, PI/2))
	return 0.1

static func orchard(w, level: int, season: int) -> float:
	w.put("pad", Vector3(0.98, 0.012, 0.98), "#5f8a3a" if season != 3 else "#9aa690", 0, 0.006, 0)
	var crown: String = ["#e9b6c9", "#3f8a39", "#6f8f32", "#6b5a4a"][season]
	for ix in 3:
		for iz in 3:
			var x := -0.3 + ix*0.3
			var z := -0.3 + iz*0.3
			w.cyl(0.016, 0.09, "#5d4330", x, 0.01, z)
			var r := 0.075 + 0.008*level if season != 3 else 0.045
			w.ball(r, crown, x, 0.14, z)
			if season == 1 or season == 2:
				var fruit := "#d8362f" if season == 2 else "#c9d64a"
				w.ball(0.018, fruit, x+r*0.75, 0.13, z+0.02)
				w.ball(0.018, fruit, x-0.02, 0.15, z+r*0.85)
	if season == 2: w.bx(0.09, 0.05, 0.07, "#b0763c", 0.14, 0.012, 0.42)
	return 0.25

static func cow(w, x: float, z: float, yaw: float) -> void:
	var r := Vector3(0, yaw, 0)
	var b := Basis(Vector3.UP, yaw)
	w.put("box", Vector3(0.11, 0.055, 0.055), "#f4f2ee", x, 0.07, z, r)
	w.put("box", Vector3(0.04, 0.045, 0.058), "#2c2a29", x - b.x.x*0.015, 0.075, z - b.x.z*0.015, r)
	w.put("box", Vector3(0.042, 0.04, 0.04), "#f4f2ee", x + b.x.x*0.07, 0.1, z + b.x.z*0.07, r)
	for k in [-0.035, 0.035]:
		w.put("box", Vector3(0.016, 0.035, 0.045), "#3a3634", x + b.x.x*k, 0.03, z + b.x.z*k, r)

static func farm(w, level: int, working: bool) -> float:
	w.put("pad", Vector3(0.98, 0.012, 0.98), "#a58d62", 0, 0.006, 0)
	# stodoła
	var h := 0.19 + 0.03*level
	w.put("box", Vector3(0.44, h, 0.34), "#b03a2e", -0.2, 0.012+h/2, -0.22)
	w.put("gable", Vector3(0.48, 0.17, 0.39), "#5b3a2e", -0.2, h+0.095, -0.22)
	w.bx(0.14, 0.14, 0.012, "#f1ead8", -0.2, 0.012, -0.045)
	w.bx(0.11, 0.125, 0.016, "#6b3f2a", -0.2, 0.012, -0.045)
	# silosy rosną z poziomem
	for k in level:
		var x := 0.14 + k*0.13
		var sh := 0.38 + 0.03*level - k*0.05
		w.cyl(0.062, sh, "#c9ced2", x, 0.012, -0.3)
		w.ball(0.062, "#9aa3a8", x, sh+0.012, -0.3, 0.7)
	# zagroda z krowami
	for z in [0.13, 0.43]:
		w.bx(0.46, 0.008, 0.01, "#8a5a32", -0.2, 0.06, z)
		for i in 7: w.bx(0.012, 0.07, 0.012, "#8a5a32", -0.43+i*0.0767, 0.012, z)
	cow(w, -0.31, 0.24, 0.5)
	cow(w, -0.1, 0.32, 2.7)
	if level > 1: cow(w, -0.24, 0.36, -1.0)
	# traktor
	var tx := 0.26
	w.bx(0.17, 0.06, 0.09, "#2f7d3a", tx, 0.05, 0.2)
	w.bx(0.075, 0.075, 0.085, "#2f7d3a", tx-0.04, 0.11, 0.2)
	w.win(0.078, 0.04, 0.088, tx-0.04, 0.135, 0.2)
	for dz in [-0.052, 0.052]:
		w.put("cyl", Vector3(0.1, 0.028, 0.1), "#22211f", tx-0.05, 0.06, 0.2+dz, Vector3(PI/2, 0, 0))
		w.put("cyl", Vector3(0.062, 0.028, 0.062), "#22211f", tx+0.065, 0.04, 0.2+dz, Vector3(PI/2, 0, 0))
	if not working: w.bx(0.14, 0.02, 0.012, "#ff5a4f", 0.26, 0.012, 0.4)
	return 0.45

# przystań: przód (+Z) wychodzi na wodę
static func fishery(w, level: int) -> float:
	w.put("pad", Vector3(0.96, 0.012, 0.96), "#b9a577", 0, 0.006, 0)
	w.put("box", Vector3(0.36, 0.17, 0.26), "#5b84a6", -0.2, 0.097, -0.24)
	w.put("gable", Vector3(0.4, 0.12, 0.31), "#3b4a57", -0.2, 0.24, -0.24)
	w.win(0.2, 0.06, 0.27, -0.2, 0.07, -0.24)
	# pomost na palach
	w.bx(0.2, 0.022, 0.62, "#9a6b3f", 0.1, 0.035, 0.34)
	for z in [0.18, 0.42, 0.62]:
		for x in [0.01, 0.19]: w.cyl(0.015, 0.09, "#5d4330", x, -0.03, z)
	# łódki
	for k in mini(level, 2):
		var x := 0.3 if k == 0 else -0.11
		w.bx(0.1, 0.04, 0.24, "#c0392b" if k == 0 else "#2e6da4", x, 0.0, 0.56)
		w.bx(0.07, 0.012, 0.18, "#e8dcc0", x, 0.04, 0.56)
		w.cyl(0.006, 0.17, "#5d4330", x, 0.04, 0.56)
	# skrzynki i sieci na żerdziach
	for i in 1+level: w.bx(0.07, 0.05, 0.07, "#b0763c", 0.3, 0.012, -0.3+i*0.085)
	for x in [-0.42, -0.14]: w.cyl(0.008, 0.16, "#5d4330", x, 0.012, 0.14)
	w.bx(0.28, 0.06, 0.006, "#7a8f7a", -0.28, 0.09, 0.14)
	return 0.3

static func forager(w, level: int) -> float:
	w.put("pad", Vector3(0.94, 0.012, 0.94), "#5f7a3a", 0, 0.006, 0)
	w.put("box", Vector3(0.32, 0.16, 0.26), "#8a5a32", -0.08, 0.092, -0.14)
	for y in [0.05, 0.1, 0.14]: w.bx(0.335, 0.008, 0.275, "#6b4128", -0.08, y, -0.14)
	w.put("gable", Vector3(0.38, 0.15, 0.32), "#4f6b33", -0.08, 0.245, -0.14)
	w.bx(0.07, 0.1, 0.012, "#3d2a1c", -0.08, 0.012, -0.006)
	# stos drewna i kosze z jagodami oraz grzybami
	for i in 3:
		w.put("cyl", Vector3(0.05, 0.2, 0.05), "#7a5234", 0.27, 0.04+0.045*i, -0.12, Vector3(PI/2, 0, 0))
	for i in 1+level:
		var x := -0.3 + i*0.15
		w.cyl(0.045, 0.05, "#b0763c", x, 0.012, 0.24)
		w.ball(0.035, "#b8223a" if i % 2 == 0 else "#c98a4a", x, 0.066, 0.24, 0.6)
	w.tree(0.3, 0.32, 0.7, 0.9)
	w.tree(-0.34, -0.36, 0.65, 0.2)
	return 0.32
