# Fabryka i oczyszczalnia ścieków z teksturami i animacjami
extends RefCounted

const PP := preload("res://powerplant.gd")

static func factory(w, level: int, working: bool) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#8b8a85", 0, 0.008, 0)
	# hala z cegły z dachem pilastym (świetliki od przodu)
	var h := 0.24 + level*0.025
	w.put("brick", Vector3(0.66, h, 0.46), "#ffffff", -0.13, h/2+0.012, -0.17)
	w.put("blob", Vector3(0.9, 1, 0.68), "#ffffff", -0.13, 0.017, -0.17)
	for i in 4:
		var x := -0.3775 + i*0.165
		w.put("saw", Vector3(0.165, 0.11, 0.47), "#aab4bc", x, h+0.067, -0.17)
		w.put("box", Vector3(0.006, 0.09, 0.42), "#7fc4e8", x+0.0815, h+0.062, -0.17)
	# okna i brama
	for i in 5:
		w.put("screen" if working else "box", Vector3(0.06, 0.085, 0.006), "#ffe29a" if working else "#31485c", -0.38 + i*0.125, h*0.62, 0.062)
	w.bx(0.14, 0.13, 0.012, "#3b4248", 0.08, 0.012, 0.062)
	w.bx(0.17, 0.018, 0.02, "#f2b705", 0.08, 0.145, 0.064)
	# dwa lub trzy ceglane kominy z dymem
	var chimneys := [Vector3(0.31, 0, -0.36), Vector3(0.31, 0, -0.17)]
	if level >= 3: chimneys.append(Vector3(0.41, 0, -0.265))
	for i in chimneys.size():
		var p: Vector3 = chimneys[i]
		var top := 0.7 + level*0.07 - i*0.09
		w.cyl(0.048, top, "#9c5a44", p.x, 0, p.z, "taper")
		w.cyl(0.036, 0.035, "#2f2f31", p.x, top, p.z)
		w.cyl(0.04, 0.025, "#e9e6df", p.x, top*0.82, p.z)
		if working:
			PP.steam(w, 7 + level*2, "#5c5c63c0", 0.75, p.x, top, p.z)
	# silosy i rurociąg
	for x in [0.27, 0.42]:
		w.cyl(0.065, 0.26, "#c8ced2", x, 0.012, 0.05)
		w.cyl(0.067, 0.045, "#8b979e", x, 0.272, 0.05, "cone")
		w.cyl(0.069, 0.02, "#d8a13a", x, 0.13, 0.05)
	w.put("box", Vector3(0.2, 0.028, 0.028), "#d8a13a", 0.245, 0.25, -0.03)
	# wentylator na ścianie hali
	w.put("fan", Vector3(0.1, 0.008, 0.02), "#d1d9de", 0.27, 0.318, 0.05)
	w.put("fan", Vector3(0.02, 0.008, 0.1), "#d1d9de", 0.27, 0.318, 0.05)
	# taśmociąg ze skrzynkami
	w.put("box", Vector3(0.5, 0.025, 0.09), "#3a3f44", -0.2, 0.085, 0.25)
	for x in [-0.42, -0.2, 0.02]:
		w.put("box", Vector3(0.022, 0.07, 0.08), "#777f85", x, 0.047, 0.25)
	for z in [0.198, 0.302]:
		w.put("box", Vector3(0.5, 0.02, 0.012), "#f2b705", -0.2, 0.1, z)
	# faza skrzynki siedzi w alfie koloru
	for i in 4:
		if working: w.put("crate", Vector3(0.055, 0.05, 0.055), "#d9a25f" + "%02x" % (i*64), -0.2, 0.125, 0.25)
		else: w.put("box", Vector3(0.055, 0.05, 0.055), "#d9a25f", -0.36 + i*0.11, 0.125, 0.25)
	# ciężarówka przy rampie
	w.put("car_truck", Vector3.ONE*0.9, "#2e6da4", 0.24, 0.016, 0.37)
	return 0.9

static func ring(w, x: float, z: float, r: float, h: float, color: String) -> void:
	for i in 20:
		var a := TAU*i/20.0
		w.put("box", Vector3(TAU*r/20.0+0.008, h, 0.022), color, x+cos(a)*r, h/2+0.012, z+sin(a)*r, Vector3(0, -a+PI/2, 0))

static func sewage(w, level: int) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#8d9186", 0, 0.008, 0)
	# dwa okrągłe osadniki z obracającymi się zgarniaczami
	var tanks := [[-0.24, -0.23, 0.215, "#6e5a32"], [0.23, -0.23, 0.2, "#3f7a70"]]
	for t in tanks:
		var r: float = t[2]
		ring(w, t[0], t[1], r, 0.09, "#d6d3c8")
		# alfa = 1 - ilość piany
		w.put("basin", Vector3(r*2, 0.012, r*2), t[3] + "d9", t[0], 0.072, t[1])
		var arm := "slow" if level < 3 else "fan"
		w.put(arm, Vector3(r*2.05, 0.014, 0.028), "#c9402f", t[0], 0.118, t[1])
		w.put(arm, Vector3(r*2.05, 0.006, 0.008), "#e8e8e8", t[0], 0.142, t[1])
		w.cyl(0.032, 0.13, "#9aa3a8", t[0], 0.012, t[1])
	# komory napowietrzania z pęcherzami
	for i in 3:
		var z := 0.09 + i*0.13
		w.put("basin_box", Vector3(0.46, 0.012, 0.1), "#7a5f2e1a", -0.22, 0.062, z)
		for dz in [-0.062, 0.062]:
			w.put("box", Vector3(0.5, 0.07, 0.022), "#d6d3c8", -0.22, 0.047, z+dz)
		for dx in [-0.24, 0.24]:
			w.put("box", Vector3(0.022, 0.07, 0.11), "#d6d3c8", -0.22+dx, 0.047, z)
	w.put("box", Vector3(0.05, 0.012, 0.42), "#6f777d", -0.22, 0.095, 0.22)
	# komory fermentacyjne z kopułami i pochodnia gazu
	for x in [0.13, 0.31]:
		w.cyl(0.078, 0.17, "#b7c1b0", x, 0.012, 0.09)
		w.ball(0.078, "#5f8f6e", x, 0.182, 0.09, 0.65)
		w.cyl(0.081, 0.018, "#8b979e", x, 0.1, 0.09)
	w.put("box", Vector3(0.18, 0.024, 0.024), "#d8a13a", 0.22, 0.245, 0.09)
	w.cyl(0.012, 0.36, "#8b979e", 0.44, 0.012, 0.02)
	w.put("spark", Vector3(0.045, 0.085, 0.045), "#ff8a1f", 0.44, 0.4, 0.02)
	# budynek pomp i rury
	w.put("brick", Vector3(0.3, 0.15, 0.18), "#ffffff", 0.24, 0.087, 0.33)
	w.put("metal", Vector3(0.33, 0.03, 0.21), "#9fb4c0", 0.24, 0.175, 0.33)
	w.put("blob", Vector3(0.44, 1, 0.3), "#ffffff", 0.24, 0.017, 0.33)
	for i in 3:
		w.bx(0.045, 0.06, 0.006, "#31485c", 0.15+i*0.09, 0.07, 0.421)
	w.put("box", Vector3(0.03, 0.03, 0.2), "#3f8fc4", -0.01, 0.05, -0.1)
	w.put("box", Vector3(0.2, 0.03, 0.03), "#3f8fc4", 0.07, 0.05, 0.22)
	return 0.55
