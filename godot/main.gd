# Kamera, sterowanie dotykiem i menu
extends Node3D

const Game := preload("res://game.gd")
const World := preload("res://world.gd")
const Weather := preload("res://weather.gd")
const Updater := preload("res://updater.gd")
const Tycoon := preload("res://tycoon.gd")
const Hud := preload("res://hud.gd")
const Menu := preload("res://menu.gd")
const Graphics := preload("res://graphics.gd")
const GameUi := preload("res://gameui.gd")
const Planet := preload("res://planet.gd")
const MONTH := 4.0         # sekund na miesiąc przy 1x
const N := 96
const H := (N-1)/2.0
const CAT := {"Dom i drogi":["road","house","shop","park"],"Prąd i fabryki":["power","fac"],"Usługi":["fire","kinder","school","clinic"],"Woda i wiatr":["pipe","pump","sew","wind"],"Biznes":["office","hotel","airport"],"Rolnictwo":["field","orchard","farm","fish","forage"],"Mosty":["bwood","bstone","bsteel","bsusp"]}
const CARE := ["school","kinder","clinic","fire"]
const VIEWS := [["Ukośny",0.75,34.0],["Z góry",1.54,120.0],["Z ulicy",0.2,9.0],["Glob",1.5,330.0]]

var game := Game.new()
var world := World.new()
var weather := Weather.new()
var updater := Updater.new()
var tycoon := Tycoon.new()
var hud := Hud.new()
var menu := Menu.new()
var graphics := Graphics.new()
var ui := GameUi.new()
var ui_root: Control
var drawer: VBoxContainer      # rozwijany pasek na górze
var build_box: VBoxContainer   # rozwijany pasek budowania
var menu_button: Button
var build_button: Button
var stats_open := false
var last_paint := Vector2i(-1,-1)
var timer := Timer.new()
var speed := 1             # 0 = pauza, 1, 3
var last_save := 0
var top_box: VBoxContainer
var update_button: Button
var sun := DirectionalLight3D.new()
var cam := Camera3D.new()
var mark := MeshInstance3D.new()
var tool := "pan"
var sel := Vector2i(-1,-1)
var vx := 0.0
var vz := 0.0
var yaw := PI/4
var pitch := 0.75
var dist := 24.0
var view_i := 0
var touches := {}
var moved := 0.0
var multi := false
var stat: Label
var msg: Label
var row: HBoxContainer
var buttons := {}
var tabs := {}
var info: PanelContainer
var info_box: VBoxContainer
var top_ui: Control
var bottom_ui: Control

func style(c: String, border := "", radius := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(c)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(6)
	if border != "":
		s.set_border_width_all(2)
		s.border_color = Color(border)
	return s

func theme_() -> Theme:
	var t := Theme.new()
	t.default_font_size = 14
	t.set_stylebox("normal","Button", style("#1d4250","#3c6676"))
	t.set_stylebox("hover","Button", style("#1d4250","#3c6676"))
	t.set_stylebox("pressed","Button", style("#f2b705"))
	t.set_stylebox("hover_pressed","Button", style("#f2b705"))
	t.set_stylebox("focus","Button", StyleBoxEmpty.new())
	for c in ["font_pressed_color","font_hover_pressed_color"]: t.set_color(c,"Button", Color("#17323b"))
	t.set_color("font_color","Button", Color("#eef6f8"))
	t.set_color("font_hover_color","Button", Color("#eef6f8"))
	t.set_stylebox("panel","PanelContainer", style("#17323bee","",0))
	return t

func button(text: String, fn: Callable, min_h := 40) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = min_h
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.pressed.connect(fn)
	return b

func wrap_label(size := 14) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	return l

func _ready() -> void:
	game.load_game()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment = e
	add_child(env)
	sun.rotation = Vector3(-0.72, -0.35, 0)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	add_child(weather)
	weather.setup(sun, e)
	weather.changed.connect(func(n): say("Pogoda: " + n))
	add_child(world)
	world.setup(game)
	cam.fov = 40
	cam.far = 900
	add_child(cam)
	var p := PlaneMesh.new(); p.size = Vector2.ONE
	var mm := StandardMaterial3D.new(); mm.albedo_color = Color(1,1,1,0.45); mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material = mm
	mark.mesh = p; mark.visible = false
	add_child(mark)
	build_ui()
	tycoon.game = game
	hud.setup(self)
	timer.wait_time = MONTH
	timer.autostart = true
	timer.timeout.connect(month_passed)
	add_child(timer)
	progress()
	refresh()
	graphics.load_level()
	graphics.apply(self)
	menu.setup(self, ui_root)
	menu.open()
	farm_news()
	get_tree().quit_on_go_back = false

func month_passed() -> void:
	var before := game.season()
	var was_hungry: bool = game.st.hungry
	game.tick()
	if game.st.hungry and not was_hungry: hud.news("Głód w mieście! Buduj farmy, pola i przystanie rybackie.")
	elif game.season() != before and game.st.n.field + game.st.n.orchard > 0:
		hud.news(["Wiosna: pola obsiane.", "Lato: zboże rośnie.", "Jesień: czas zbiorów!", "Zima: pola odpoczywają, korzystaj z zapasów."][game.season()])
	progress(true)
	refresh()
	# przy 3x nie zapisujemy co miesiąc, żeby telefon nie przycinał
	if Time.get_ticks_msec() - last_save > 3500:
		last_save = Time.get_ticks_msec()
		game.save()

# cele, ranga, osiągnięcia i (co miesiąc) zdarzenia
func progress(month_end := false) -> void:
	for text in tycoon.update(month_end): hud.news(text)

func set_speed(v: int) -> void:
	speed = v
	timer.paused = v == 0
	if v > 0:
		var left: float = timer.time_left*timer.wait_time
		timer.wait_time = MONTH/v
		timer.start(clampf(left/MONTH/v, 0.05, MONTH/v))
		timer.wait_time = MONTH/v

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_()
	layer.add_child(root)
	ui_root = root
	var screen := VBoxContainer.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(screen)
	ui.main = self
	# dymki nad budynkami leżą najniżej
	ui.bubbles = Control.new()
	ui.bubbles.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.bubbles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ui.bubbles)
	root.move_child(ui.bubbles, 0)
	# góra
	top_ui = PanelContainer.new()
	top_ui.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	top_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(top_ui)
	var tv := VBoxContainer.new()
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 26)
	m.add_theme_constant_override("margin_left", 6)
	m.add_theme_constant_override("margin_right", 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(tv)
	top_ui.add_child(m)
	ui.build_top(tv)
	msg = wrap_label(13)
	msg.add_theme_color_override("font_color", Color("#ffe08a"))
	top_box = tv       # msg trafia do dymka nad mapą (hud.gd)
	drawer = VBoxContainer.new()
	drawer.visible = false
	tv.add_child(drawer)
	var ctl := HBoxContainer.new()
	drawer.add_child(ctl)
	for a in [["<", func(): turn(-PI/8,0,1)],[">", func(): turn(PI/8,0,1)],["▲", func(): turn(0,0.2,1)],["▼", func(): turn(0,-0.2,1)],["+", func(): turn(0,0,0.8)],["−", func(): turn(0,0,1.25)],["Widok", next_view],["Pogoda", weather.next]]:
		var b := button(a[0], a[1], 36)
		if a[0].length() < 3:
			b.size_flags_horizontal = Control.SIZE_FILL
			b.custom_minimum_size.x = 34
		else:
			b.add_theme_font_size_override("font_size", 13)
		ctl.add_child(b)
	var last := HBoxContainer.new()
	drawer.add_child(last)
	last.add_child(button("Zapisz / wczytaj / nowa gra", func():
		open_drawer(false)
		game.save()
		menu.open(), 38))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(gap)
	ui.build_bottom(screen)
	ui.build_sides(root)
	add_child(updater)
	updater.status.connect(func(text, available):
		var b: Button = menu.update_button
		b.text = text
		for s in ["normal","hover","pressed"]:
			if available: b.add_theme_stylebox_override(s, style("#2e8b57","#8fe3b0"))
			else: b.remove_theme_stylebox_override(s)
		if available: say("Jest nowa wersja gry. Stuknij koło zębate i zapisy, by ją pobrać."))
	updater.check.call_deferred()
	# panel statystyk
	info = PanelContainer.new()
	info.add_theme_stylebox_override("panel", style("#ffffff","",14))
	info.visible = false
	info_box = VBoxContainer.new()
	info_box.custom_minimum_size.x = 200
	info.add_child(info_box)
	root.add_child(info)
	show_cat("Dom i drogi")
	buttons[tool].button_pressed = true

func show_cat(name_: String) -> void:
	for c in row.get_children(): row.remove_child(c)
	for k in CAT[name_]: row.add_child(buttons[k])
	for n in tabs: tabs[n].button_pressed = n == name_

func open_drawer(on: bool) -> void:
	drawer.visible = on

func open_build(on: bool) -> void:
	build_box.visible = on
	if on:
		open_drawer(false)
		sel = Vector2i(-1,-1)
		show_info()
	elif tool != "up" and tool != "doze": pick_tool("pan")

# po wczytaniu lub nowej grze
func world_changed() -> void:
	sel = Vector2i(-1,-1)
	world.building.clear()
	hud.reset()
	progress()
	refresh()
	farm_news()

# miasto sprzed rolnictwa: powiedz, ile ma czasu
func farm_news() -> void:
	var grace := int(game.ty.get("grace", 0))
	if grace > 0: hud.news("Nowość: rolnictwo! Masz %d miesięcy na farmy i pola, zanim ludzie zaczną potrzebować jedzenia." % grace)

func pick_tool(k: String) -> void:
	tool = k
	sel = Vector2i(-1,-1)
	for n in buttons: buttons[n].button_pressed = n == k
	if k in ["up","doze","pan"]: build_box.visible = false
	say({"pan":"Stuknij budynek, by zobaczyć statystyki. Przeciągaj, by przesuwać mapę.","up":"Stuknij budynek, by go ulepszyć (maks. poziom 3).","pipe":"Przeciągaj, by kłaść rury. Mogą iść pod drogą.","pump":"Postaw przy rzece i połącz rurami z domami.","field":"Przeciągaj, by orać pola. Muszą być do 4 pól od farmy.","farm":"Farma musi stać przy drodze. Obsługuje pola w pobliżu i ma krowy.","orchard":"Sad nie potrzebuje farmy. Najwięcej owoców daje jesienią.","fish":"Przystań: przy wodzie i z drogą obok. Łowi cały rok.","forage":"Chata zbieracza: im więcej drzew w pobliżu, tym więcej jedzenia.","sew":"Połącz rurami z domami, by odbierać ścieki.","road":"Przeciągaj palcem, by rysować drogę. Dwoma palcami przesuwasz i obracasz."}.get(k,""))
	refresh()

func say(text: String) -> void:
	msg.text = text
	hud.said()

func refresh() -> void:
	world.sync(tool)
	ui.update()
	hud.refresh()
	show_info()

func next_view() -> void:
	view_i = (view_i+1) % 3
	pitch = VIEWS[view_i][1]
	dist = VIEWS[view_i][2]
	say("Kamera: " + VIEWS[view_i][0])

func turn(dyaw: float, dp: float, z: float) -> void:
	yaw += dyaw
	pitch = clamp(pitch+dp, 0.15, 1.54)
	dist = clamp(dist*z, 4, 330)

func move(d: Vector2) -> void:
	var k := minf(dist, 130.0)*0.0017
	vx = clamp(vx - cos(yaw)*d.x*k - sin(yaw)*d.y*k, -46, 46)
	vz = clamp(vz + sin(yaw)*d.x*k - cos(yaw)*d.y*k, -46, 46)

func place_camera() -> void:
	var h := cos(pitch)*dist
	# im dalej, tym bardziej patrzymy z góry na środek globu (przesuwanie obraca wtedy Ziemię)
	var w := smoothstep(45.0, 190.0, dist)
	var p := lerpf(pitch, 1.52, w)
	h = cos(p)*dist
	var q := Planet.frame(Vector3(vx,0,vz))
	var target := Planet.bend(Vector3(vx,0,vz)) - q.y*(w*Planet.R)
	cam.position = target + q*Vector3(sin(yaw)*h, sin(p)*dist, cos(yaw)*h)
	cam.look_at(target, q.y)
	cam.near = clampf(dist*0.01, 0.05, 2.0)
	sun.basis = q*Basis.from_euler(Vector3(-0.72, -0.35, 0))

func _process(dt: float) -> void:
	place_camera()
	sun.directional_shadow_max_distance = clamp(dist*2.2, 18.0, 160.0)
	weather.apply(dt, dist, vx, vz)
	world.animate(dt*speed)
	if world.work(dt): world.sync(tool)
	ui.frame(dt)
	mark.visible = sel.x >= 0
	if sel.x >= 0:
		mark.transform = Planet.place(Vector3(sel.x-H, 0.05, sel.y-H))
		place_info()

func ground_pick(pos: Vector2) -> Vector2i:
	var p := Planet.pick(cam.project_ray_origin(pos), cam.project_ray_normal(pos))
	if p.x == INF: return Vector2i(-1,-1)
	var c := Vector2i(floori(p.x + N/2.0), floori(p.y + N/2.0))
	return c if game.inside(c.x,c.y) else Vector2i(-1,-1)

# stuknięcie w bryłę budynku (także w dach wysokiego)
func building_pick(pos: Vector2) -> Vector2i:
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	var best := INF
	var out := Vector2i(-1,-1)
	for i in world.heights:
		var h: float = world.heights[i]
		if h <= 0.05: continue
		var t := Planet.place(Vector3(i%N-H, 0, i/N-H))
		# budynki po drugiej stronie globu są zasłonięte
		if t.basis.y.dot(o - t.origin) <= 0.0: continue
		var lo: Vector3 = t.affine_inverse()*o
		var ld: Vector3 = t.basis.inverse()*d
		var hit = AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, h, 0.8)).intersects_ray(lo, ld)
		if hit != null and lo.distance_to(hit) < best:
			best = lo.distance_to(hit)
			out = Vector2i(i%N, i/N)
	return out

func act(c: Vector2i) -> void:
	if c.x < 0: return
	var q: Dictionary = game.g[c.y*N+c.x]
	if game.locked(game.region(c.x,c.y)):
		sel = c
		say("Ta wyspa jest zablokowana. Kup ją, by budować.")
		show_info()
		return
	if tool == "pan":
		sel = c if (q.t != "" and q.t != "tree" and q.t != "water") or q.p else Vector2i(-1,-1)
		show_info()
		return
	if not is_paint() and tool != "up" and q.t != "road" and Game.T.has(q.t):
		sel = c
		show_info()
		return
	sel = Vector2i(-1,-1)
	var before := game.money
	var text := game.build(tool, c.x, c.y)
	say(text)
	if before != game.money:
		if not is_paint() and tool != "pipe": world.construct(c.y*N+c.x)
		progress()
		refresh()
		game.save()
	else:
		show_info()

# pola między poprzednim a obecnym dotykiem (bok w bok), żeby szybki ruch nie zostawiał dziur
static func line_cells(a: Vector2i, b: Vector2i) -> Array:
	var out := []
	var d := (b - a).abs()
	var step := (b - a).sign()
	var c := a
	var ix := 0
	var iy := 0
	while ix < d.x or iy < d.y:
		if iy >= d.y or (ix < d.x and (0.5+ix)/d.x < (0.5+iy)/d.y):
			c.x += step.x
			ix += 1
		else:
			c.y += step.y
			iy += 1
		out.append(c)
	return out

func paint_to(c: Vector2i) -> void:
	if c.x < 0 or c == last_paint: return
	if last_paint.x < 0:
		act(c)
	else:
		act(last_paint)
		for p in line_cells(last_paint, c): act(p)
	last_paint = c

func is_paint() -> bool:
	return tool in ["road","doze","pipe","field"] or tool.begins_with("b")

func two() -> Array:
	var a: Array = touches.values()
	return [a[0].distance_to(a[1]), (a[1]-a[0]).angle(), (a[0].y+a[1].y)/2]

func _unhandled_input(ev: InputEvent) -> void:
	if menu.screen.visible: return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if touches.is_empty():
				moved = 0.0
				multi = false
			touches[ev.index] = ev.position
			if touches.size() > 1: multi = true
			else: last_paint = ground_pick(ev.position)
		elif touches.has(ev.index):
			touches.erase(ev.index)
			if not multi and (moved <= 14 or is_paint()):
				var c := Vector2i(-1,-1)
				if not is_paint(): c = building_pick(ev.position)
				act(c if c.x >= 0 else ground_pick(ev.position))
	elif ev is InputEventScreenDrag and touches.has(ev.index):
		var was: Array = two() if touches.size() == 2 else []
		var d: Vector2 = ev.position - touches[ev.index]
		touches[ev.index] = ev.position
		moved += abs(d.x) + abs(d.y)
		if not was.is_empty():
			var now := two()
			turn(wrapf(now[1]-was[1], -PI, PI), (now[2]-was[2])*0.006, was[0]/max(now[0],1.0))
			# dwa palce: przesuwanie mapy
			move(d*0.5)
		elif not multi:
			if is_paint(): paint_to(ground_pick(ev.position))
			elif moved > 14: move(d)

func line(a: String, b: String) -> void:
	var h := HBoxContainer.new()
	for t in [a,b]:
		var l := Label.new()
		l.text = t
		l.add_theme_color_override("font_color", Color("#17323b"))
		l.add_theme_font_size_override("font_size", 13)
		h.add_child(l)
	h.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_box.add_child(h)

func show_info() -> void:
	info.visible = sel.x >= 0
	if sel.x < 0: return
	for c in info_box.get_children():
		info_box.remove_child(c)
		c.queue_free()
	var i := sel.y*N+sel.x
	var q: Dictionary = game.g[i]
	var t: String = q.t
	var l: int = q.l
	var r := game.region(sel.x, sel.y)
	var ok := func(v): return "tak" if v else "brak"
	if game.locked(r):
		var fields := 0
		for k in Game.N*Game.N:
			if Game.shape(k % Game.N, k / Game.N) == r: fields += 1
		line("Wyspa " + Game.NAMES[r], "%d pól" % fields)
		info_box.add_child(button("Kup za %d zł" % Game.PRICE[game.own.size()], func():
			say(game.buy(r))
			if not game.locked(r): sel = Vector2i(-1,-1)
			progress(); refresh(); game.save()))
	else:
		var upg := Game.T.has(t) and t not in ["road","field"]
		var head := HBoxContainer.new()
		info_box.add_child(head)
		var key: String = q.br if q.br != "" else (t if Game.T.has(t) else "pipe")
		head.add_child(ui.picture(ui.thumb(key), 54))
		var title := Label.new()
		title.text = "Most" if q.br != "" else (Game.T[t][0] if Game.T.has(t) else "Rura")
		if upg: title.text += "\n" + "★".repeat(l) + "☆".repeat(3-l)
		title.add_theme_color_override("font_color", Color("#17323b"))
		title.add_theme_font_size_override("font_size", 16)
		head.add_child(title)
		if t in Game.BIZ:
			line("Działa", "tak" if q.on else "nie")
			line("Droga obok", ok.call(game.by_road(sel.x,sel.y)))
			line("Zużycie prądu", str(Game.NEED.get(t,1)))
			line("Woda", ok.call(q.water))
			line("Kanalizacja", ok.call(q.sew))
			if t == "house":
				line("Mieszkańcy", str(l*6 if q.on else 0))
				line("Podatki", "%d zł/mies." % (roundi(l*6*1.2*game.tax/10.0) if q.on else 0))
			else:
				line("Miejsca pracy", str(Game.JOBS[t]*l if q.on else 0))
				line("Dochód z pracy", "do %d zł/mies." % (roundi(Game.JOBS[t]*l*1.5*game.tax/10.0) if q.on else 0))
			if t == "hotel":
				var full: float = game.hotel_guests(game.st.lv.hotel, game.st.pop) / maxf(1.0, game.st.lv.hotel)
				line("Obłożenie", "%d%%" % roundi(full*100))
				line("Goście", "%d zł/mies." % (roundi(l*(50 if game.st.airport else 25)*full) if q.on else 0))
				line("Utrzymanie", "%d zł/mies." % (l*Game.HOTEL_COST))
			if t == "airport": line("Loty", "%d zł/mies." % (roundi(l*60*game.airport_share(game.st.pop)) if q.on else 0))
		if t == "field":
			line("Uprawiane", "tak" if q.on else "nie (brak farmy)")
			line("Plon teraz", "%d porcji/mies." % (roundi(Game.FIELD_FOOD*Game.YIELD.field[game.season()]) if q.on else 0))
		if t == "farm":
			line("Działa", "tak" if q.on else "nie (brak drogi)")
			line("Obsługuje", "do %d pól w zasięgu %d" % [Game.FIELDS_PER_FARM*l, Game.FARM_RANGE])
			line("Spichlerz", "+%d porcji" % (200*l))
		if t == "orchard": line("Plon teraz", "%d porcji/mies." % roundi(5*l*Game.YIELD.orchard[game.season()]))
		if t == "fish":
			line("Działa", "tak" if q.on else "nie (droga i woda)")
			line("Połów teraz", "%d porcji/mies." % (roundi(14*l*Game.YIELD.fish[game.season()]) if q.on else 0))
		if t == "forage":
			line("Działa", "tak" if q.on else "nie (brak drzew)")
			line("Zbiera", "do %d porcji/mies." % (10*l))
		if t == "power" or t == "wind": line("Moc", str((30 if t == "power" else 10)*l))
		if t == "pump" or t == "sew": line("Wydajność", str(30*l))
		if t == "park": line("Zadowolenie", "+%d%%" % (4*l))
		if t in CARE: line("Obsługuje", "do %d mieszk." % (200*l))
		if Game.UP.has(t): line("Utrzymanie", "%d zł/mies." % Game.UP[t])
		if q.p: line("Rura pod spodem", "z wodą" if q.wet else "bez wody")
		var price := game.up_price(q) if upg else 0
		if price > 0:
			line("Po rozbudowie", up_gain(t, l))
			var up := button("Rozbuduj za %d zł" % price, func():
				var before: int = game.money
				say(game.build("up", sel.x, sel.y))
				if game.money != before: world.construct(sel.y*N+sel.x)
				progress(); refresh(); game.save(), 48)
			up.icon = ui.icon("helmet")
			up.expand_icon = true
			up.add_theme_constant_override("icon_max_width", 30)
			for st in ["normal","hover","pressed"]: up.add_theme_stylebox_override(st, style("#2e8b57","#8fe3b0"))
			up.disabled = game.money < price
			info_box.add_child(up)
	info_box.add_child(button("Zamknij", func(): sel = Vector2i(-1,-1); show_info(), 32))
	info.reset_size.call_deferred()

# co da następny poziom
func up_gain(t: String, l: int) -> String:
	var n := l+1
	if t == "house": return "%d mieszkańców" % (n*6)
	if t in Game.JOBS: return "%d miejsc pracy" % (Game.JOBS[t]*n)
	if t == "power": return "moc %d" % (30*n)
	if t == "wind": return "moc %d" % (10*n)
	if t == "pump" or t == "sew": return "wydajność %d" % (30*n)
	if t == "park": return "zadowolenie +%d%%" % (4*n)
	if t in CARE: return "do %d mieszk." % (200*n)
	if t == "farm": return "%d pól" % (Game.FIELDS_PER_FARM*n)
	return "więcej plonów"

func place_info() -> void:
	if not info.visible: return
	var p := cam.unproject_position(Planet.bend(Vector3(sel.x-H, 0.5, sel.y-H)))
	var view: Vector2 = info.get_parent_control().size
	var s := info.size
	var x := p.x+30 if p.x + 30 + s.x < view.x else p.x-30-s.x
	var y := clampf(p.y - s.y/2, top_ui.size.y+4, max(top_ui.size.y+4, view.y - bottom_ui.size.y - s.y - 4))
	info.position = Vector2(clampf(x, 4, view.x-s.x-4), y)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# przycisk "wstecz" w telefonie: otwiera menu, a w menu wychodzi z gry
		if menu.screen.visible:
			menu.quit_game()
		elif build_box.visible or info.visible or hud.open != "":
			# najpierw zamykamy to, co otwarte w grze
			build_box.visible = false
			sel = Vector2i(-1,-1)
			show_info()
			if hud.open != "": hud.toggle("")
		else:
			game.save()
			menu.open()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not game.g.is_empty(): game.save()
