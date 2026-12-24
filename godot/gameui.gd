# Interfejs w stylu gier o miastach: zasoby z ikonami, okrągłe przyciski po bokach,
# menu budowania z obrazkami i dymki nad budynkami
extends RefCounted

const Game := preload("res://game.gd")
const Planet := preload("res://planet.gd")
const CAT_ICON := {"Dom i drogi":["house","Dom"],"Prąd i fabryki":["bolt","Prąd"],"Usługi":["heart","Usługi"],"Woda i wiatr":["drop","Woda"],"Biznes":["briefcase","Biznes"],"Rolnictwo":["wheat","Farmy"],"Mosty":["bridge","Mosty"]}
const N := 96
const H := (N-1)/2.0

var main: Node3D
var pills := {}
var left: VBoxContainer
var right: VBoxContainer
var badge: Label
var chip: Button
var speed_icon: TextureRect
var bubbles: Control
var pool: Array[Button] = []
var wanted: Array = []        # [indeks pola, ikona, waga]
var timer_ := 0.0
var shown: Array = []

static func icon(name_: String) -> Texture2D:
	return load("res://icons/ui/%s.svg" % name_)

static func thumb(k: String) -> Texture2D:
	var path := "res://icons/thumbs/%s.jpg" % k
	if ResourceLoader.exists(path): return load(path)
	return icon({"pipe":"drop","up":"helmet","doze":"dozer","pan":"hand"}.get(k, "house"))

func picture(tex: Texture2D, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func text_(size: int, color := Color("#f4fbfd")) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("#10222a"))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func skin(b: Button, bg: String, edge: String, radius: int, active := "#f2b705") -> void:
	for s in [["normal",bg,edge],["hover",bg,edge],["disabled",bg,edge],["pressed",active,"#fff3c4"],["hover_pressed",active,"#fff3c4"]]:
		b.add_theme_stylebox_override(s[0], main.style(s[1], s[2], radius))

# --- góra: pastylki z zasobami ---
func pill(key: String, pic: String, wide := 1.0) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = wide
	b.custom_minimum_size.y = 36
	skin(b, "#14303bd8", "#4f7f90", 18, "#14303bd8")
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 4
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(picture(icon(pic), 28))
	var l := text_(15)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	h.add_child(l)
	b.add_child(h)
	b.pressed.connect(func():
		main.stats_open = not main.stats_open
		main.refresh())
	pills[key] = l
	return b

func build_top(tv: VBoxContainer) -> void:
	var a := HBoxContainer.new()
	tv.add_child(a)
	a.add_child(pill("people", "people"))
	a.add_child(pill("food", "food"))
	a.add_child(pill("money", "coin", 1.25))
	var b := HBoxContainer.new()
	tv.add_child(b)
	b.add_child(pill("happy", "smile"))
	b.add_child(pill("income", "chart", 1.6))
	main.menu_button = Button.new()
	main.menu_button.focus_mode = Control.FOCUS_NONE
	main.menu_button.custom_minimum_size = Vector2(52, 36)
	skin(main.menu_button, "#14303bd8", "#4f7f90", 18, "#14303bd8")
	var g := picture(icon("gear"), 28)
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.menu_button.add_child(g)
	main.menu_button.pressed.connect(func(): main.open_drawer(not main.drawer.visible))
	b.add_child(main.menu_button)
	main.stat = text_(14)
	main.stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.stat.add_theme_stylebox_override("normal", main.style("#14303be8","#4f7f90",12))
	main.stat.visible = false
	tv.add_child(main.stat)

# --- okrągłe przyciski po bokach ---
func round_button(pic: String, caption: String, b: Button = null) -> Button:
	if b == null:
		b = Button.new()
		b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(56, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.clip_text = false
	skin(b, "#1d6b8ae8", "#bfe8f5", 28)
	var p := picture(icon(pic), 36)
	p.position = Vector2(10, 6)
	p.size = Vector2(36, 36)
	b.add_child(p)
	var l := text_(10)
	l.text = caption
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(-6, 40)
	l.size = Vector2(68, 14)
	b.add_child(l)
	return b

func column(root: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	return v

func build_sides(root: Control) -> void:
	left = column(root)
	main.build_button = round_button("hammer", "Buduj")
	main.build_button.toggle_mode = true
	main.build_button.pressed.connect(func(): main.open_build(not main.build_box.visible))
	left.add_child(main.build_button)
	for a in [["up","helmet","Rozbuduj"],["doze","dozer","Burz"],["pan","hand","Przesuń"]]:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.pressed.connect(main.pick_tool.bind(a[0]))
		main.buttons[a[0]] = round_button(a[1], a[2], b)
		left.add_child(b)
	badge = text_(12)
	badge.add_theme_stylebox_override("normal", main.style("#e53935","#ffffff",10))
	badge.position = Vector2(36, -4)
	main.buttons["up"].add_child(badge)
	right = column(root)
	for a in [["trophy","Cele","goals"],["chart","Finanse","money"],["city","Miasto","city"]]:
		var b := round_button(a[0], a[1])
		b.pressed.connect(func(): main.hud.toggle(a[2]))
		right.add_child(b)
	var sp := round_button("play", "Tempo")
	speed_icon = sp.get_child(0)
	sp.pressed.connect(func(): main.hud.set_speed({1:3, 3:0, 0:1}[main.speed]))
	right.add_child(sp)
	var view := round_button("globe", "Widok")
	view.pressed.connect(main.next_view)
	right.add_child(view)

# --- dół: menu budowania z obrazkami ---
func card(k: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(92, 118)
	skin(b, "#e9f4f7", "#8cc3d6", 12, "#ffd95e")
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 5; v.offset_right = -5; v.offset_top = 5; v.offset_bottom = -4
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(picture(thumb(k), 72))
	var name_ := Label.new()
	name_.text = Game.T[k][0]
	name_.add_theme_font_size_override("font_size", 12)
	name_.add_theme_color_override("font_color", Color("#17323b"))
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_.clip_text = true
	v.add_child(name_)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(picture(icon("coin"), 15))
	var price := Label.new()
	price.text = str(Game.T[k][1])
	price.add_theme_font_size_override("font_size", 12)
	h.add_child(price)
	v.add_child(h)
	b.set_meta("price", price)
	b.pressed.connect(main.pick_tool.bind(k))
	return b

func build_bottom(screen: VBoxContainer) -> void:
	main.bottom_ui = PanelContainer.new()
	main.bottom_ui.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	main.bottom_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(main.bottom_ui)
	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.bottom_ui.add_child(bv)
	# wybrane narzędzie: dotknięcie odkłada je
	chip = Button.new()
	chip.focus_mode = Control.FOCUS_NONE
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.custom_minimum_size.y = 38
	chip.add_theme_font_size_override("font_size", 14)
	skin(chip, "#14303be8", "#f2b705", 19)
	chip.pressed.connect(func(): main.pick_tool("pan"))
	bv.add_child(chip)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.style("#14303bf2","#4f7f90",14))
	bv.add_child(panel)
	main.build_box = VBoxContainer.new()
	panel.add_child(main.build_box)
	main.build_box.visibility_changed.connect(func(): panel.visible = main.build_box.visible)
	panel.visible = false
	main.build_box.visible = false
	var cats := HBoxContainer.new()
	cats.add_theme_constant_override("separation", 3)
	main.build_box.add_child(cats)
	for name_ in main.CAT:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 50
		skin(b, "#245465", "#3f7486", 10)
		var p := picture(icon(CAT_ICON[name_][0]), 28)
		p.set_anchors_preset(Control.PRESET_TOP_WIDE)
		p.offset_top = 3; p.offset_bottom = 31
		b.add_child(p)
		var l := text_(10)
		l.text = CAT_ICON[name_][1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -17
		b.add_child(l)
		b.pressed.connect(main.show_cat.bind(name_))
		cats.add_child(b)
		main.tabs[name_] = b
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 122
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	main.build_box.add_child(sc)
	main.row = HBoxContainer.new()
	sc.add_child(main.row)
	for k in Game.T:
		if not k in ["up","doze","pan"]: main.buttons[k] = card(k)
	var pad := Control.new()
	pad.custom_minimum_size.y = 14
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_child(pad)

# --- odświeżanie ---
func update() -> void:
	var g: Game = main.game
	var s := g.st
	pills.people.text = str(s.pop)
	pills.food.text = "%d/%d" % [g.food, s.store]
	pills.food.add_theme_color_override("font_color", Color("#ff9a8f") if s.hungry else Color("#f4fbfd"))
	pills.money.text = str(g.money)
	pills.happy.text = "%d%%" % s.happy
	pills.income.text = "%+d zł/mies." % s.income
	pills.income.add_theme_color_override("font_color", Color("#8fe3b0") if s.income >= 0 else Color("#ff9a8f"))
	main.stat.visible = main.stats_open
	if main.stats_open:
		main.stat.text = "Praca %d   Prąd %d/%d\nWoda %d/%d   Kanalizacja %d/%d\nŻywność +%d −%d na miesiąc\nMiesiąc %d, %s" % [s.jobs, s.used, s.cap, s.water, s.all, s.clean, s.all, roundi(s.prod), roundi(s.eat), g.month, Game.SEASONS[g.season()]]
	for k in main.buttons:
		var b: Button = main.buttons[k]
		if b.has_meta("price"):
			(b.get_meta("price") as Label).add_theme_color_override("font_color", Color("#17323b") if g.money >= Game.T[k][1] else Color("#d32f2f"))
	chip.visible = main.tool != "pan"
	var cost: int = Game.T[main.tool][1]
	chip.text = "  %s%s   ✕  " % ["Rozbudowa" if main.tool == "up" else Game.T[main.tool][0], "  •  %d zł" % cost if cost > 0 else ""]
	scan()

# co pokazać w dymkach: najpierw kłopoty, potem możliwe rozbudowy
func scan() -> void:
	var g: Game = main.game
	wanted = []
	var ups := 0
	for i in g.g.size():
		var c: Dictionary = g.g[i]
		var t: String = c.t
		if t == "" or t == "tree" or t == "water" or t == "road" or t == "field": continue
		if not c.on and (t in Game.BIZ or t in ["farm","fish"]):
			wanted.append([i, "road" if not g.by_road(i % N, i / N) else "bolt", 0])
			continue
		var price := g.up_price(c)
		if price > 0 and price <= g.money:
			ups += 1
			wanted.append([i, "helmet", 1])
	badge.visible = ups > 0
	badge.text = " %d " % mini(ups, 99)
	timer_ = 0.0

func bubble() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(44, 48)
	b.size = Vector2(44, 48)
	for s in ["normal","hover","pressed","focus"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	var bg := picture(icon("bubble"), 44)
	bg.size = Vector2(44, 48)
	b.add_child(bg)
	var p := picture(icon("helmet"), 26)
	p.position = Vector2(9, 7)
	p.size = Vector2(26, 26)
	b.add_child(p)
	b.pressed.connect(func():
		var i: int = b.get_meta("cell")
		main.sel = Vector2i(i % N, i / N)
		main.show_info())
	bubbles.add_child(b)
	return b

func spot(i: int) -> Vector3:
	var h: float = main.world.heights.get(i, 0.3)
	return Planet.bend(Vector3(i % N - H, maxf(h, 0.2) + 0.25, i / N - H))

# wybór dymków kilka razy na sekundę: najbliższe środka, bez nakładania
func pick() -> void:
	var view: Vector2 = bubbles.size
	var mid := view/2
	var found := []
	for w in wanted:
		var p3 := spot(w[0])
		if main.cam.is_position_behind(p3) or p3.distance_to(main.cam.position) > 60.0: continue
		var p: Vector2 = main.cam.unproject_position(p3)
		if p.x < 70 or p.x > view.x-70 or p.y < main.top_ui.size.y+50 or p.y > view.y - main.bottom_ui.size.y - 10: continue
		# w trybie rozbudowy kaski są ważniejsze
		var weight: int = 0 if main.tool == "up" and w[1] == "helmet" else w[2]+1
		found.append([weight*10000.0 + p.distance_to(mid), p, w[0], w[1]])
	found.sort_custom(func(a, b): return a[0] < b[0])
	shown = []
	var limit := 10 if main.tool == "up" else 5
	for f in found:
		if shown.size() >= limit: break
		if shown.any(func(o): return o.pos.distance_to(f[1]) < 58.0): continue
		shown.append({"pos":f[1], "cell":f[2], "icon":f[3]})

func frame(dt: float) -> void:
	var view: Vector2 = main.ui_root.size
	var top: float = main.top_ui.size.y
	var free: float = view.y - top - main.bottom_ui.size.y
	for col in [[left, 6.0], [right, view.x - 62.0]]:
		var v: VBoxContainer = col[0]
		var h := v.get_combined_minimum_size().y
		# przy niskim wolnym miejscu kolumna się zmniejsza, żeby nie wchodzić na menu
		var k := clampf((free-8.0)/maxf(h, 1.0), 0.65, 1.0)
		v.scale = Vector2(k, k)
		v.position = Vector2(col[1] + (1.0-k)*(56.0 if v == right else 0.0), top + maxf(4.0, (free - h*k)*0.5))
	speed_icon.texture = icon({0:"pause", 1:"play", 3:"fast"}[main.speed])
	main.build_button.button_pressed = main.build_box.visible
	var hide: bool = main.menu.screen.visible or main.hud.open != "" or main.info.visible or main.dist > 45.0 or main.tool in ["road","pipe","doze","field"]
	bubbles.visible = not hide
	if hide: return
	timer_ -= dt
	if timer_ <= 0.0:
		timer_ = 0.3
		pick()
	while pool.size() < shown.size(): pool.append(bubble())
	for i in pool.size():
		var b := pool[i]
		b.visible = i < shown.size()
		if not b.visible: continue
		var d: Dictionary = shown[i]
		b.set_meta("cell", d.cell)
		(b.get_child(1) as TextureRect).texture = icon(d.icon)
		b.position = main.cam.unproject_position(spot(d.cell)) - Vector2(22, 48)
