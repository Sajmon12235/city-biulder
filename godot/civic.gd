# Usługi i obiekty miejskie: szkoła, przedszkole, przychodnia, straż, park, ujęcie wody, wiatrak, lotnisko.
# Wszystko to bryły w paczkach sektora (world.put), więc animacje nie dokładają rysowań.
extends RefCounted

const GLASS := "#35506a"
const STONE := "#e9e4d8"
const METAL := "#9aa3a8"

# bryła z pasami okien na piętrach i gzymsem
static func wing(w, width: float, h: float, depth: float, color: String, x: float, z: float, floors: int, tex := "box", trim := STONE) -> void:
	w.put(tex, Vector3(width, h, depth), color, x, h/2+0.012, z)
	for f in floors:
		var y := 0.012 + h*(f+0.3)/floors
		w.win(width-0.05, h*0.45/floors, depth+0.008, x, y, z)
		w.win(width+0.008, h*0.45/floors, depth-0.07, x, y, z)
	w.bx(width+0.02, 0.022, depth+0.02, trim, x, h+0.012, z)
	w.put("blob", Vector3(width*1.4, 1, depth*1.5), "#ffffff", x, 0.017, z)

static func door(w, x: float, z: float, color := "#6b4128") -> void:
	w.bx(0.085, 0.11, 0.014, STONE, x, 0.012, z)
	w.bx(0.065, 0.095, 0.018, color, x, 0.012, z)

static func flagpole(w, x: float, z: float, h: float, color := "#d81f34") -> void:
	w.cyl(0.008, h, "#c8ccd0", x, 0, z)
	w.ball(0.014, "#f2b705", x, h, z)
	w.put("flag", Vector3(0.17, 0.052, 1), "#f6f6f6", x+0.006, h-0.04, z)
	w.put("flag", Vector3(0.17, 0.052, 1), color, x+0.006, h-0.092, z)

static func fence(w, color: String, z: float, x0: float, x1: float, colors: Array = []) -> void:
	var n := int((x1-x0)/0.06)
	for i in n+1:
		var c: String = color if colors.is_empty() else colors[i % colors.size()]
		w.bx(0.012, 0.065, 0.012, c, x0 + (x1-x0)*i/n, 0.012, z)
	w.bx(x1-x0, 0.008, 0.006, color, (x0+x1)/2, 0.055, z)

static func bench(w, x: float, z: float, yaw := 0.0) -> void:
	var r := Vector3(0, yaw, 0)
	var back := Basis(Vector3.UP, yaw) * Vector3(0, 0, -0.022)
	w.put("box", Vector3(0.11, 0.01, 0.038), "#a9703f", x, 0.05, z, r)
	w.put("box", Vector3(0.11, 0.032, 0.008), "#a9703f", x+back.x, 0.076, z+back.z, r)
	var side := Basis(Vector3.UP, yaw) * Vector3(0.045, 0, 0)
	for k in [-1.0, 1.0]:
		w.put("box", Vector3(0.01, 0.04, 0.034), "#3a4046", x+side.x*k, 0.03, z+side.z*k, r)

static func lantern(w, x: float, z: float) -> void:
	w.cyl(0.007, 0.15, "#32383e", x, 0.012, z)
	w.lamp(0.026, 0.03, 0.026, "#ffe0a0", x, 0.165, z)
	w.put("glow", Vector3(0.34, 1, 0.34), "#ffffff", x, 0.052, z)

# ---------- szkoła ----------
static func school(w, level: int) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#b5ab98", 0, 0.008, 0)
	var floors := 2 + (1 if level >= 3 else 0)
	var h := 0.17*floors
	# skrzydło główne z dwuspadowym dachem i boczne
	wing(w, 0.66, h, 0.26, "#e9b25a", -0.12, -0.3, floors, "brick")
	w.put("gable", Vector3(0.7, 0.15, 0.31), "#a4482f", -0.12, h+0.109, -0.3)
	wing(w, 0.24, h-0.06, 0.34, "#e9b25a", -0.33, 0.0, floors-1, "brick")
	w.put("gable", Vector3(0.38, 0.11, 0.28), "#a4482f", -0.33, h+0.029, 0.0, Vector3(0, PI/2, 0))
	# wejście: kolumny, naczółek i wieżyczka z zegarem
	for x in [-0.15, -0.09, 0.03, 0.09]:
		w.cyl(0.011, 0.17, STONE, x, 0.012, -0.135)
	w.put("gable", Vector3(0.13, 0.08, 0.3), STONE, -0.03, 0.222, -0.19, Vector3(0, PI/2, 0))
	w.bx(0.28, 0.012, 0.1, "#cfc8b8", -0.03, 0.012, -0.12)
	door(w, -0.03, -0.165)
	w.put("box", Vector3(0.15, 0.2, 0.15), STONE, -0.03, h+0.17, -0.28)
	w.put("roof", Vector3(0.18, 0.13, 0.18), "#3e6b5c", -0.03, h+0.335, -0.28, Vector3(0, PI/4, 0))
	w.put("cyl", Vector3(0.095, 0.012, 0.095), "#fbfaf4", -0.03, h+0.185, -0.203, Vector3(PI/2, 0, 0))
	w.bx(0.007, 0.036, 0.004, "#222222", -0.03, h+0.183, -0.195)
	w.bx(0.028, 0.007, 0.004, "#222222", -0.018, h+0.183, -0.195)
	# boisko do koszykówki
	w.bx(0.5, 0.006, 0.34, "#c4673f", 0.19, 0.012, 0.13)
	for z in [-0.03, 0.13, 0.29]:
		w.bx(0.46, 0.002, 0.008, "#f4efe4", 0.19, 0.0185, z)
	for x in [-0.04, 0.42]:
		w.bx(0.008, 0.002, 0.32, "#f4efe4", x, 0.0185, 0.13)
	w.cyl(0.008, 0.17, METAL, 0.425, 0.012, 0.13)
	w.bx(0.012, 0.07, 0.1, "#f4f4f4", 0.415, 0.165, 0.13)
	w.bx(0.035, 0.006, 0.035, "#e8601c", 0.39, 0.165, 0.13)
	for k in 4:
		w.put("kid", Vector3.ONE, ["#e5484d", "#3b82f6", "#f2b705", "#35a85a"][k], [0.06, 0.21, 0.3, 0.12][k], 0.019, [0.06, 0.2, 0.05, 0.22][k])
	# autobus szkolny, flaga, drzewa i ogrodzenie
	w.put("car_bus", Vector3.ONE*0.85, "#f2b705", -0.14, 0.014, 0.37)
	flagpole(w, 0.3, -0.18, 0.55 + 0.08*level)
	fence(w, "#4a5560", 0.465, 0.14, 0.47)
	w.tree(0.4, -0.37, 0.75, 0.2)
	w.tree(0.42, 0.37, 0.55, 0.8)
	if level >= 2:
		w.tree(0.27, -0.39, 0.6, 0.8)
		for i in 4: w.put("metal", Vector3(0.09, 0.012, 0.07), "#31507a", -0.36+i*0.11, h+0.12, -0.22, Vector3(0.45, 0, 0))
	return h + 0.42

# ---------- przedszkole ----------
static func kinder(w, level: int) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#8fbf5e", 0, 0.008, 0)
	var h := 0.19 + 0.04*level
	wing(w, 0.36, h, 0.28, "#f6d365", -0.26, -0.29, 1)
	w.put("gable", Vector3(0.4, 0.15, 0.34), "#e5604d", -0.26, h+0.108, -0.29)
	wing(w, 0.26, h-0.03, 0.24, "#7ec8e3", 0.06, -0.31, 1)
	w.put("gable", Vector3(0.3, 0.12, 0.3), "#3f9d8f", 0.06, h+0.063, -0.31)
	wing(w, 0.19, h+0.08, 0.2, "#f49ac1", 0.31, -0.32, 2)
	w.put("roof", Vector3(0.23, 0.17, 0.23), "#7b5ea7", 0.31, h+0.2, -0.32, Vector3(0, PI/4, 0))
	door(w, -0.26, -0.148, "#3b82f6")
	# okrągłe okienko i słońce na dachu
	w.put("cyl", Vector3(0.075, 0.012, 0.075), GLASS, -0.26, h+0.085, -0.135, Vector3(PI/2, 0, 0))
	w.ball(0.028, "#ffd43b", 0.31, h+0.31, -0.32)
	w.bx(0.07, 0.006, 0.32, "#d9cdb4", -0.26, 0.012, 0.02)
	# piaskownica
	w.bx(0.2, 0.012, 0.17, "#ecd28f", -0.02, 0.012, 0.07)
	for z in [-0.02, 0.16]: w.bx(0.22, 0.03, 0.016, "#b4713f", -0.02, 0.012, z)
	for x in [-0.125, 0.085]: w.bx(0.016, 0.03, 0.19, "#b4713f", x, 0.012, 0.07)
	w.ball(0.022, "#e5484d", 0.02, 0.04, 0.09)
	# huśtawki (bujają się)
	for x in [0.17, 0.42]:
		for k in [-1.0, 1.0]:
			w.put("box", Vector3(0.014, 0.235, 0.014), "#2e6da4", x, 0.12, 0.02+k*0.06, Vector3(-k*0.48, 0, 0))
	w.put("box", Vector3(0.27, 0.014, 0.014), "#2e6da4", 0.295, 0.222, 0.02)
	for x in [0.24, 0.35]:
		w.put("swing", Vector3.ONE, "#e5484d" if x < 0.3 else "#35a85a", x, 0.222, 0.02)
	# zjeżdżalnia
	w.bx(0.09, 0.014, 0.09, "#e5484d", -0.36, 0.15, 0.13)
	for x in [-0.4, -0.32]:
		for z in [0.09, 0.17]: w.bx(0.012, 0.14, 0.012, "#3b82f6", x, 0.012, z)
	w.put("box", Vector3(0.065, 0.01, 0.23), "#f2b705", -0.36, 0.09, 0.27, Vector3(0.6, 0, 0))
	for k in 4: w.bx(0.07, 0.007, 0.008, "#3b82f6", -0.36, 0.045+k*0.032, 0.02+k*0.012)
	# ważka
	w.put("cyl", Vector3(0.05, 0.05, 0.05), "#555555", 0.2, 0.037, 0.27)
	w.put("seesaw", Vector3(0.26, 0.016, 0.038), "#f2b705", 0.2, 0.072, 0.27)
	for k in 4:
		w.put("kid", Vector3.ONE*0.85, ["#e5484d", "#7b5ea7", "#f2b705", "#3b82f6"][k], [-0.2, 0.3, -0.04, -0.2][k], 0.014, [0.12, 0.14, 0.3, 0.33][k])
	fence(w, "#f4efe4", 0.45, -0.46, 0.46, ["#e5484d", "#f2b705", "#3b82f6", "#35a85a"])
	for x in [-0.46, 0.46]:
		for i in 9:
			w.bx(0.012, 0.065, 0.012, ["#e5484d", "#f2b705", "#3b82f6", "#35a85a"][i % 4], x, 0.012, -0.1+i*0.065)
	w.tree(0.39, 0.37, 0.55, 0.2)
	return h + 0.4

# ---------- przychodnia ----------
static func clinic(w, level: int) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#a9adae", 0, 0.008, 0)
	var floors := 2 + level
	var h := 0.15*floors
	wing(w, 0.48, h, 0.34, "#f4f6f7", -0.19, -0.25, floors, "box", "#d62f2f")
	# skrzydło z lądowiskiem
	wing(w, 0.34, 0.27, 0.4, "#e3eaee", 0.26, -0.22, 2)
	w.put("cyl", Vector3(0.28, 0.01, 0.28), "#5d6a72", 0.26, 0.31, -0.22)
	w.put("cyl", Vector3(0.24, 0.012, 0.24), "#3f8f62", 0.26, 0.311, -0.22)
	for x in [-0.035, 0.035]: w.bx(0.018, 0.004, 0.11, "#ffffff", 0.26+x, 0.316, -0.22)
	w.bx(0.07, 0.004, 0.018, "#ffffff", 0.26, 0.316, -0.22)
	for k in 4: w.put("blink", Vector3(0.016, 0.016, 0.016), "#ffb020", 0.26+cos(k*PI/2)*0.125, 0.32, -0.22+sin(k*PI/2)*0.125)
	# czerwony krzyż na froncie i na dachu
	w.bx(0.14, 0.14, 0.012, "#ffffff", -0.19, h-0.11, -0.072)
	w.lamp(0.11, 0.036, 0.018, "#e02a2a", -0.19, h-0.04, -0.07)
	w.lamp(0.036, 0.11, 0.019, "#e02a2a", -0.19, h-0.04, -0.07)
	w.bx(0.22, 0.012, 0.07, "#d62f2f", -0.19, h+0.034, -0.25); w.bx(0.07, 0.013, 0.22, "#d62f2f", -0.19, h+0.034, -0.25)
	for x in [-0.36, -0.04]:
		w.put("metal", Vector3(0.07, 0.05, 0.07), "#cfd5da", x, h+0.058, -0.35)
		w.put("fan", Vector3(0.05, 0.006, 0.012), "#4a5258", x, h+0.088, -0.35)
	# wejście z daszkiem
	w.bx(0.14, 0.11, 0.016, GLASS, -0.19, 0.012, -0.078)
	w.bx(0.007, 0.11, 0.02, STONE, -0.19, 0.012, -0.078)
	w.bx(0.24, 0.018, 0.13, "#d62f2f", -0.19, 0.14, -0.02)
	for x in [-0.29, -0.09]: w.cyl(0.008, 0.13, METAL, x, 0.012, 0.03)
	w.bx(0.09, 0.006, 0.18, "#d9d6cc", -0.19, 0.012, 0.02)
	# podjazd, karetka, parking
	w.bx(0.94, 0.005, 0.24, "#4a4f55", 0, 0.012, 0.23)
	for i in 4: w.bx(0.008, 0.002, 0.13, "#ffffff", 0.08+i*0.12, 0.018, 0.27)
	w.put("car_ambulance", Vector3.ONE*0.95, "#f6f8f9", -0.22, 0.016, 0.21)
	w.put("car_hatch", Vector3.ONE*0.85, "#2e6da4", 0.14, 0.016, 0.27, Vector3(0, PI/2, 0))
	w.put("car_sedan", Vector3.ONE*0.85, "#c0392b", 0.38, 0.016, 0.27, Vector3(0, PI/2, 0))
	for x in [-0.42, -0.3, -0.08, 0.06]: w.tree(x, 0.42, 0.45, 0.2)
	w.put("person", Vector3.ONE, "#ffffff", -0.13, 0.014, 0.06)
	w.put("person", Vector3.ONE, "#5ab0c8", -0.26, 0.014, 0.05)
	lantern(w, 0.4, 0.08)
	return h + 0.15

# ---------- straż pożarna ----------
static func fire(w, level: int) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#9a9893", 0, 0.008, 0)
	var h := 0.27 + 0.03*level
	# garaże z trzema bramami
	w.put("brick", Vector3(0.66, h, 0.34), "#d8604a", 0.13, h/2+0.012, -0.28)
	w.bx(0.69, 0.03, 0.37, "#f4efe4", 0.13, h+0.012, -0.28)
	w.put("metal", Vector3(0.62, 0.02, 0.3), "#7c868d", 0.13, h+0.052, -0.28)
	w.put("blob", Vector3(0.9, 1, 0.52), "#ffffff", 0.13, 0.017, -0.28)
	w.win(0.6, 0.05, 0.352, 0.13, h-0.07, -0.28)
	for i in 3:
		var x := -0.08 + i*0.21
		w.bx(0.175, 0.17, 0.008, "#f4efe4", x, 0.012, -0.108)
		w.bx(0.15, 0.155, 0.01, "#23282d", x, 0.012, -0.106)
		if i != 1:
			for k in 4: w.bx(0.148, 0.03, 0.006, "#c93a2e", x, 0.014+k*0.038, -0.1)
		else:
			w.lamp(0.13, 0.014, 0.006, "#ffdf9a", x, 0.15, -0.1)
	# wóz wyjeżdżający z garażu i drugi na placu
	w.put("car_firetruck", Vector3.ONE*0.82, "#d8271e", 0.13, 0.016, -0.04, Vector3(0, -PI/2, 0))
	if level >= 2:
		w.put("car_firetruck", Vector3.ONE*0.82, "#d8271e", -0.08, 0.016, 0.0, Vector3(0, -PI/2, 0))
	for i in 3:
		var x := -0.08 + i*0.21
		w.bx(0.012, 0.003, 0.24, "#f2d21f", x-0.095, 0.016, 0.06)
	for i in 9: w.bx(0.035, 0.003, 0.018, "#f2d21f" if i % 2 == 0 else "#23282d", -0.19+i*0.08, 0.016, 0.2)
	# wieża do suszenia węży z syreną
	var th := 0.66 + 0.09*level
	w.put("brick", Vector3(0.18, th, 0.2), "#d8604a", -0.34, th/2+0.012, -0.3)
	w.put("blob", Vector3(0.3, 1, 0.32), "#ffffff", -0.34, 0.017, -0.3)
	for k in 4:
		w.win(0.06, 0.07, 0.208, -0.34, 0.12+k*th*0.18, -0.3)
	w.bx(0.22, 0.025, 0.24, "#f4efe4", -0.34, th+0.012, -0.3)
	w.win(0.14, 0.09, 0.16, -0.34, th+0.037, -0.3)
	w.put("roof", Vector3(0.24, 0.1, 0.26), "#8f2a22", -0.34, th+0.177, -0.3, Vector3(0, PI/4, 0))
	w.cyl(0.006, 0.12, "#555b61", -0.34, th+0.21, -0.3)
	w.put("siren", Vector3(0.04, 0.035, 0.04), "#ff2a18", -0.34, th+0.34, -0.3)
	# napis-pasek, hydrant, strażacy, flaga
	w.bx(0.66, 0.025, 0.006, "#f2b705", 0.13, h-0.035, -0.107)
	w.cyl(0.018, 0.055, "#d8271e", 0.4, 0.012, 0.28); w.ball(0.02, "#d8271e", 0.4, 0.068, 0.28)
	w.bx(0.055, 0.012, 0.012, "#f2b705", 0.4, 0.042, 0.28)
	for p in [Vector2(-0.22, 0.1), Vector2(-0.27, 0.14), Vector2(0.33, 0.08)]:
		w.put("person", Vector3.ONE, "#26344f", p.x, 0.014, p.y)
		w.ball(0.019, "#f2b705", p.x, 0.135, p.y, 0.7)
	flagpole(w, -0.4, 0.3, 0.5)
	for x in [-0.14, 0.02, 0.18]: w.tree(x, 0.4, 0.45, 0.8)
	lantern(w, 0.43, 0.42)
	return th + 0.25

# ---------- park ----------
static func park(w, level: int, variant: float) -> float:
	w.put("pad", Vector3(0.98, 0.016, 0.98), "#79b04c", 0, 0.008, 0)
	# alejki i plac
	w.bx(0.13, 0.004, 0.98, "#d9c9a0", 0, 0.015, 0)
	w.bx(0.98, 0.005, 0.13, "#d9c9a0", 0, 0.015, 0)
	w.put("cyl", Vector3(0.52, 0.008, 0.52), "#cbb98e", 0, 0.02, 0)
	# fontanna z tryskającą wodą
	w.put("cyl", Vector3(0.33, 0.05, 0.33), STONE, 0, 0.045, 0)
	w.put("basin", Vector3(0.29, 0.02, 0.29), "#4aa3d6d0", 0, 0.066, 0)
	w.cyl(0.028, 0.14, STONE, 0, 0.06, 0)
	w.put("cyl", Vector3(0.11, 0.022, 0.11), STONE, 0, 0.2, 0)
	w.ball(0.018, STONE, 0, 0.23, 0)
	w.put("spray", Vector3.ONE*(0.85 + 0.12*level), "#bfe6ff", 0, 0.12, 0)
	# drzewa, klomby, ławki, latarnie, ludzie
	var spots := [Vector2(-0.34,-0.34), Vector2(0.34,-0.32), Vector2(0.33,0.34), Vector2(-0.33,0.33), Vector2(-0.18,-0.39), Vector2(0.4,-0.16)]
	for i in 2 + level:
		var p: Vector2 = spots[i]
		w.tree(p.x, p.y, 0.95 if i < 2 else 0.7, fmod(variant + i*0.37, 1.0))
	var beds := [Vector2(0.2,-0.19), Vector2(-0.2,0.2), Vector2(-0.33,0.33), Vector2(0.33,0.34)]
	for i in level+1:
		if i == 2 and level >= 2: continue
		var p: Vector2 = beds[i]
		w.put("cyl", Vector3(0.15, 0.018, 0.15), "#7a5236", p.x, 0.022, p.y)
		for k in 7:
			var a := TAU*k/6.0
			var r := 0.047 if k < 6 else 0.0
			w.ball(0.02, ["#e5484d", "#f2b705", "#f49ac1", "#ffffff"][(i+k/2) % 4], p.x+cos(a)*r, 0.042, p.y+sin(a)*r, 0.8)
	bench(w, -0.11, -0.28, 0.0)
	bench(w, 0.28, 0.11, -PI/2)
	bench(w, -0.28, -0.11, PI/2)
	lantern(w, 0.11, -0.4)
	lantern(w, -0.4, 0.11)
	for x in [-0.46, 0.46]:
		for i in 6:
			var z := -0.42 + i*0.17
			if abs(z) > 0.1: w.ball(0.035, "#4c8a3d", x, 0.035, z, 0.75)
	w.put("person", Vector3.ONE, "#e5484d", 0.09, 0.016, 0.34)
	w.put("person", Vector3.ONE, "#3b82f6", 0.03, 0.016, 0.37)
	w.put("kid", Vector3.ONE*0.8, "#f2b705", -0.2, 0.016, -0.2)
	return 0.45

# ---------- ujęcie wody (front +Z jest od strony rzeki) ----------
static func pump(w, level: int) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#a7a89f", 0, 0.008, 0)
	# budynek pompowni
	w.put("brick", Vector3(0.38, 0.22, 0.28), "#e0a878", -0.24, 0.122, -0.04)
	w.put("gable", Vector3(0.43, 0.13, 0.34), "#2e6da4", -0.24, 0.297, -0.04)
	w.put("blob", Vector3(0.54, 1, 0.42), "#ffffff", -0.24, 0.017, -0.04)
	for x in [-0.34, -0.14]: w.win(0.07, 0.08, 0.29, x, 0.09, -0.04)
	door(w, -0.24, 0.103, "#2b4a68")
	# zbiornik na nogach
	var th := 0.4 + 0.05*level
	for x in [-0.36, -0.14]:
		for z in [-0.4, -0.22]: w.cyl(0.012, th, METAL, x, 0.012, z)
	w.put("box", Vector3(0.25, 0.012, 0.012), METAL, -0.25, th*0.55, -0.22)
	w.cyl(0.155, 0.2+0.02*level, "#4aa8e0", -0.25, th, -0.31)
	w.cyl(0.16, 0.025, "#dfe8ee", -0.25, th+0.07, -0.31)
	w.cyl(0.165, 0.09, "#2e6da4", -0.25, th+0.2+0.02*level, -0.31, "cone")
	w.put("blob", Vector3(0.46, 1, 0.34), "#ffffff", -0.25, 0.018, -0.31)
	# zbiorniki filtrów z wodą
	for i in mini(level+1, 3):
		var z: float = -0.34 + i*0.22
		w.put("cyl", Vector3(0.19, 0.09, 0.19), "#c9ccc4", 0.3, 0.057, z)
		w.put("basin", Vector3(0.16, 0.012, 0.16), "#3f9fc8e0", 0.3, 0.104, z)
		w.put("slow", Vector3(0.17, 0.008, 0.012), "#d8a13a", 0.3, 0.118, z)
	# grube rury z zaworami
	w.put("cyl", Vector3(0.055, 0.42, 0.055), "#2f7fc0", 0.02, 0.07, 0.17, Vector3(PI/2, 0, 0))
	w.put("cyl", Vector3(0.055, 0.28, 0.055), "#2f7fc0", 0.14, 0.07, -0.04, Vector3(0, 0, PI/2))
	w.put("cyl", Vector3(0.055, 0.1, 0.055), "#2f7fc0", -0.07, 0.07, -0.04, Vector3(0, 0, PI/2))
	for z in [0.08, 0.26]:
		w.cyl(0.04, 0.015, "#2a3138", 0.02, 0.03, z)
		w.cyl(0.006, 0.07, METAL, 0.02, 0.09, z)
		w.put("slow", Vector3(0.075, 0.008, 0.012), "#d8271e", 0.02, 0.16, z)
		w.put("slow", Vector3(0.012, 0.009, 0.075), "#d8271e", 0.02, 0.16, z)
	# pomost ssawny nad wodą i koło wodne
	w.bx(0.2, 0.025, 0.2, "#c9ccc4", 0.02, 0.02, 0.39)
	for x in [-0.07, 0.11]:
		w.bx(0.01, 0.07, 0.01, "#f2b705", x, 0.045, 0.47)
		w.bx(0.01, 0.07, 0.01, "#f2b705", x, 0.045, 0.33)
		w.bx(0.006, 0.006, 0.15, "#f2b705", x, 0.11, 0.4)
	w.put("rotor", Vector3(0.3, 0.3, 0.6), "#8a5a34", 0.22, 0.11, 0.43, Vector3(0, PI/2, 0))
	w.bx(0.04, 0.12, 0.04, "#6f777d", 0.17, 0.012, 0.43)
	fence(w, "#5d666e", 0.45, -0.45, -0.12)
	lantern(w, -0.42, 0.3)
	w.tree(-0.28, 0.29, 0.55, 0.2)
	return th + 0.35

# ---------- wiatrak ----------
static func wind(w, level: int) -> float:
	w.put("pad", Vector3(0.96, 0.012, 0.96), "#86b65a", 0, 0.006, 0)
	var h := 1.2 + 0.18*level
	w.put("cyl", Vector3(0.34, 0.04, 0.34), "#c6c8c2", 0, 0.03, 0)
	w.put("taper", Vector3(0.13, h, 0.13), "#eef1f2", 0, h/2+0.04, 0)
	w.put("blob", Vector3(0.4, 1, 0.4), "#ffffff", 0, 0.052, 0)
	door(w, 0, 0.063, "#6f8590")
	# gondola, wirnik, światło ostrzegawcze
	var top := h + 0.04
	w.put("box", Vector3(0.1, 0.085, 0.17), "#f4f6f7", 0, top, -0.01)
	w.bx(0.102, 0.018, 0.12, "#d8271e", 0, top-0.009, -0.03)
	w.put("rotor", Vector3.ONE*(0.92 + 0.1*level), "#f7f9fa", 0, top, 0.095)
	w.put("blink", Vector3(0.028, 0.028, 0.028), "#ff2a12", 0, top+0.058, -0.06)
	# skrzynka transformatora, płotek, krzaki
	w.put("metal", Vector3(0.11, 0.1, 0.09), "#7d939e", 0.3, 0.062, -0.27)
	w.bx(0.12, 0.012, 0.1, "#f2b705", 0.3, 0.112, -0.27)
	for x in [0.27, 0.33]: w.cyl(0.01, 0.05, "#e8d9b0", x, 0.124, -0.27)
	w.bx(0.07, 0.004, 0.42, "#cbb98e", 0, 0.012, 0.27)
	fence(w, "#d8d4c8", 0.45, -0.45, -0.08)
	fence(w, "#d8d4c8", 0.45, 0.08, 0.45)
	fence(w, "#d8d4c8", -0.45, -0.45, 0.45)
	w.tree(-0.34, -0.28, 0.6, 0.8)
	for p in [Vector2(-0.36,0.22), Vector2(0.34,0.3), Vector2(0.38,0.02), Vector2(-0.2,-0.36)]:
		w.ball(0.045, "#4f9142", p.x, 0.035, p.y, 0.7)
	return h + 0.45

# ---------- lotnisko ----------
static func airport(w, level: int, working: bool) -> float:
	w.put("pad", Vector3(0.98, 0.014, 0.98), "#8b9b6c", 0, 0.008, 0)
	# pas startowy (wzdłuż Z) i płyta postojowa
	w.bx(0.24, 0.006, 0.98, "#3a3e43", -0.33, 0.012, 0)
	for k in 6: w.bx(0.018, 0.003, 0.08, "#ffffff", -0.33, 0.018, -0.29+k*0.13)
	for x in [-0.39, -0.36, -0.3, -0.27]:
		for z in [-0.44, 0.44]: w.bx(0.014, 0.003, 0.07, "#ffffff", x, 0.018, z)
	for i in 8:
		for x in [-0.46, -0.2]:
			w.lamp(0.016, 0.014, 0.016, "#ffd23b" if i > 0 and i < 7 else "#35ff6a", x, 0.018, -0.46+i*0.13)
	w.bx(0.64, 0.005, 0.46, "#8f9296", 0.14, 0.012, 0.0)
	w.bx(0.008, 0.002, 0.42, "#f2d21f", -0.08, 0.018, 0.0)
	for z in [-0.14, 0.1]: w.bx(0.3, 0.002, 0.008, "#f2d21f", 0.07, 0.018, z)
	# terminal: przeszklona hala z łukowym dachem
	w.put("box", Vector3(0.24, 0.13, 0.5), "#e8ecef", 0.33, 0.077, 0.0)
	w.win(0.256, 0.085, 0.47, 0.33, 0.03, 0.0)
	w.put("vault", Vector3(0.29, 0.085, 0.53), "#4d7fa8", 0.33, 0.141+0.02, 0.0)
	w.bx(0.3, 0.02, 0.54, "#f4f6f7", 0.33, 0.14, 0.0)
	w.put("blob", Vector3(0.4, 1, 0.66), "#ffffff", 0.33, 0.018, 0.0)
	w.put("box", Vector3(0.12, 0.03, 0.045), "#c9ced2", 0.16, 0.09, 0.1)
	# wieża kontrolna z radarem
	var th := 0.62 + 0.08*level
	w.put("taper", Vector3(0.12, th, 0.12), "#e4e6e8", 0.32, th/2+0.012, -0.37)
	w.put("flare", Vector3(0.19, 0.1, 0.19), "#bfe6f5", 0.32, th+0.062, -0.37)
	w.win(0.13, 0.06, 0.13, 0.32, th+0.035, -0.37)
	w.cyl(0.11, 0.022, "#d8271e", 0.32, th+0.112, -0.37)
	w.cyl(0.008, 0.07, "#555b61", 0.32, th+0.13, -0.37)
	w.put("slow", Vector3(0.13, 0.035, 0.018), "#f4f6f7", 0.32, th+0.215, -0.37)
	w.put("blink", Vector3(0.022, 0.022, 0.022), "#ff2a12", 0.32, th+0.255, -0.37)
	w.put("blob", Vector3(0.24, 1, 0.24), "#ffffff", 0.32, 0.018, -0.37)
	# hangar
	w.put("vault", Vector3(0.3, 0.17, 0.25), "#aab4bc", 0.02, 0.182, -0.36)
	w.bx(0.21, 0.11, 0.008, "#2b3137", 0.02, 0.012, -0.231)
	w.bx(0.3, 0.02, 0.25, "#8b979e", 0.02, 0.012, -0.36)
	# samoloty na płycie, obsługa i rękaw z wiatrem
	w.put("plane", Vector3.ONE*0.8, "#2e6da4", 0.02, 0.0, 0.1)
	if level >= 2: w.put("plane", Vector3.ONE*0.7, "#d8271e", 0.02, 0.0, -0.12)
	w.put("car_hatch", Vector3.ONE*0.55, "#f2b705", 0.05, 0.016, 0.3, Vector3(0, PI/2, 0))
	for k in mini(level, 3): w.put("car_van", Vector3.ONE*0.6, ["#ffffff","#2e6da4","#f2b705"][k], -0.05+k*0.16, 0.016, 0.41)
	for p in [Vector2(-0.09,0.22), Vector2(0.14,0.19)]:
		w.put("person", Vector3.ONE*0.85, "#ff8a1f", p.x, 0.016, p.y)
	w.cyl(0.006, 0.16, "#c8ccd0", -0.14, 0.012, 0.44)
	w.put("flag", Vector3(0.11, 0.045, 1), "#ff6a1f", -0.14, 0.15, 0.44)
	# samolot startujący co jakiś czas
	if working: w.put("flyer", Vector3.ONE*0.85, "#35a85a", -0.33, 0.015, -0.38)
	return th + 0.25
