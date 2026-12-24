# Życie miasta: piesi na chodnikach, łódki na rzece, żaglówki na morzu i ptaki.
# Ruch liczony w całości na karcie graficznej; tu tylko rozstawiamy instancje.
extends Node3D

const Shapes := preload("res://shapes.gd")
const N := 96
const H := (N-1)/2.0
const SHIRTS := ["#e5484d","#3b82f6","#f2b705","#35a85a","#f4f4f4","#7b5ea7","#ff8a1f","#2b3440","#f49ac1","#5ab0c8"]
const MAX_PEOPLE := 320

var world
var people: MultiMeshInstance3D
var boats: MultiMeshInstance3D
var yachts: MultiMeshInstance3D
var birds: MultiMeshInstance3D

func setup(w) -> void:
	world = w
	people = pool(Shapes.person(w.agent(1)))
	boats = pool(Shapes.boat(false, w.agent(3)))
	yachts = pool(Shapes.boat(true, w.agent(4)))
	birds = pool(Shapes.bird(w.agent(5)))
	sea()
	flocks()

func pool(mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-60,-60,-60), Vector3(120,75,120))
	add_child(node)
	return node

# list: [[Transform3D, Color, Color(dane)]]
func fill(node: MultiMeshInstance3D, list: Array) -> void:
	var mm := node.multimesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
		mm.set_instance_custom_data(i, list[i][2])

func sea() -> void:
	var list := []
	var k := 0
	for c in [Vector2(-34,-34), Vector2(35,-33), Vector2(-33,35), Vector2(34,34)]:
		for j in 2:
			k += 1
			var r: float = 3.0 + j*4.5 + world.rnd(k, 3)*1.5
			list.append([Transform3D(Basis.from_scale(Vector3.ONE*1.3), Vector3(c.x, -0.1, c.y)), Color(SHIRTS[k % 4]), Color(r, (0.5 if j == 0 else -0.45)/r, world.rnd(k, 5), 0)])
	fill(yachts, list)

func flocks() -> void:
	var list := []
	var centers := [Vector2(-9,-7), Vector2(8,5), Vector2(2,-15), Vector2(-14,12), Vector2(17,-2), Vector2(9,16), Vector2(0,1)]
	for f in centers.size():
		var c: Vector2 = centers[f]
		var turn := 1.0 if f % 2 == 0 else -1.0
		for i in 6:
			var r: float = 2.2 + world.rnd(f, i, 1)*0.7
			list.append([Transform3D(Basis(), Vector3(c.x + world.rnd(f,i,2)*0.6, 2.3 + world.rnd(f,i,3)*0.5, c.y + world.rnd(f,i,4)*0.6)),
				Color.WHITE, Color(r, turn*1.3/r, f*0.13 + i*0.022, 0)])
	fill(birds, list)

# piesi chodzą tam i z powrotem po prostych odcinkach chodnika
func walkers() -> void:
	var game = world.game
	var runs := []
	# strona: kierunek od środka drogi ku chodnikowi; odcinek biegnie prostopadle
	for side in [Vector2i(0,1), Vector2i(0,-1), Vector2i(1,0), Vector2i(-1,0)]:
		var step := Vector2i(1,0) if side.x == 0 else Vector2i(0,1)
		for i in game.g.size():
			var c := Vector2i(i%N, i/N)
			if not walk(game, c, side) or walk(game, c - step, side): continue
			var n := 1
			while walk(game, c + step*n, side): n += 1
			runs.append([c, step, side, n])
	var total := 0
	for r in runs: total += r[3]
	# gęstość: mniej więcej jeden pieszy na 3 pola chodnika
	var per := minf(0.34, float(MAX_PEOPLE)/maxf(1.0, total))
	var list := []
	for r in runs:
		var c: Vector2i = r[0]
		var step: Vector2i = r[1]
		var side: Vector2i = r[2]
		var n: int = r[3]
		var want: float = n*per
		var count := int(want) + (1 if world.rnd(c.x, c.y, side.x + side.y*2 + 9) < want - int(want) else 0)
		for j in count:
			var seed_: float = world.rnd(c.x+j*7, c.y+side.x*3, side.y+j)
			var length := n - 0.25
			var off: float = 0.437 + (world.rnd(c.x, j, 4)-0.5)*0.05
			var start := Vector3(c.x-H, 0.036, c.y-H) + Vector3(step.x, 0, step.y)*(-0.375) + Vector3(side.x, 0, side.y)*off
			var basis_ := Basis(Vector3.UP, -PI/2 if step.y == 1 else 0.0)
			list.append([Transform3D(basis_, start), Color(SHIRTS[int(seed_*997) % SHIRTS.size()]), Color(length, 0.1 + 0.07*seed_, fmod(seed_*13.7, 1.0), 0)])
	fill(people, list)

func walk(game, c: Vector2i, side: Vector2i) -> bool:
	if not game.inside(c.x, c.y): return false
	var q: Dictionary = game.g[c.y*N+c.x]
	return q.t == "road" and q.br == "" and game.type_at(c.x+side.x, c.y+side.y) != "road"

# łódki pływają po odcinkach rzeki między mostami
func river() -> void:
	var game = world.game
	var list := []
	var start := -1
	var k := 0
	for y in range(23, 74):
		var cx := 55 + roundi(3.0*sin((y-32)/4.0))
		var open := y < 73
		if open:
			for dx in [-1, 0, 1]:
				var q: Dictionary = game.g[y*N+cx+dx]
				if q.t != "water" or q.br != "": open = false
		if open and start < 0: start = y
		elif not open and start >= 0:
			var length := y - start - 1.0
			if length >= 2.0:
				var count := clampi(ceili(length/4.0), 1, 14)
				for j in count:
					k += 1
					var lane := 0.45 if j % 2 == 0 else -0.45
					list.append([Transform3D(Basis.from_scale(Vector3.ONE*1.15), Vector3(0, -0.005, start - H)), Color(SHIRTS[(k*3) % SHIRTS.size()]), Color(length, 0.22 + 0.08*world.rnd(k, 1), float(j)/count + world.rnd(k, 2)*0.1, lane)])
			start = -1
	fill(boats, list)

func rebuild() -> void:
	walkers()
	river()
