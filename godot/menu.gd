# Ekran startowy: kontynuuj, nowa gra, wczytaj i zapisz (3 miejsca)
extends RefCounted

const SLOTS := 3

var main: Node3D
var screen: ColorRect
var list: VBoxContainer
var update_button: Button
var armed := ""            # przycisk czekający na potwierdzenie
var playing := false       # czy gracz jest już w mieście

func slot_path(i: int) -> String:
	return "user://zapis%d.json" % i

func info(path: String) -> String:
	if not FileAccess.file_exists(path): return ""
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or not d.has("money"): return ""
	return "%d zł, miesiąc %d" % [int(d.money), int(d.month)]

func setup(m: Node3D, root: Control) -> void:
	main = m
	screen = ColorRect.new()
	screen.color = Color(0.05, 0.13, 0.17, 0.82)
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(screen)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 300
	v.add_theme_constant_override("separation", 10)
	center.add_child(v)
	var icon := TextureRect.new()
	icon.texture = load("res://icons/app.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size.y = 120
	v.add_child(icon)
	var title: Label = main.wrap_label(30)
	title.text = "City Builder 2026"
	title.add_theme_color_override("font_color", Color("#ffe08a"))
	v.add_child(title)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	v.add_child(list)
	update_button = main.button(main.updater.idle_text(), func(): main.updater.press(), 34)
	update_button.add_theme_font_size_override("font_size", 12)
	v.add_child(update_button)
	var latest: Button = main.button("Pobierz najnowszą z GitHuba", func(): main.updater.download_latest(), 34)
	latest.add_theme_font_size_override("font_size", 12)
	v.add_child(latest)

func add(text: String, fn: Callable, main_one := false) -> Button:
	var b: Button = main.button(text, fn, 48)
	b.add_theme_font_size_override("font_size", 16)
	if main_one:
		for s in ["normal","hover","pressed"]: b.add_theme_stylebox_override(s, main.style("#2e8b57","#8fe3b0"))
	list.add_child(b)
	return b

func clear(header := "") -> void:
	armed = ""
	for c in list.get_children():
		c.visible = false      # przycisk może właśnie obsługiwać dotyk, usuwamy go na końcu klatki
		c.queue_free()
	if header != "":
		var l: Label = main.wrap_label(15)
		l.text = header
		list.add_child(l)

# pierwszy dotyk prosi o potwierdzenie, drugi wykonuje
func confirm(b: Button, key: String, question: String, fn: Callable) -> void:
	if armed == key:
		fn.call()
		return
	armed = key
	b.text = question

func open() -> void:
	screen.visible = true
	main.timer.paused = true
	home()

func close() -> void:
	screen.visible = false
	playing = true
	main.timer.paused = main.speed == 0

func home() -> void:
	clear()
	var cur := info(main.Game.SAVE)
	if playing: add("Wróć do gry", close, true)
	elif cur != "": add("Kontynuuj  (%s)" % cur, close, true)
	var nb := add("Nowa gra", func(): pass, not playing and cur == "")
	nb.pressed.connect(func():
		if cur == "" and not playing: new_game()
		else: confirm(nb, "new", "Zastąpić obecne miasto? Stuknij", new_game))
	add("Wczytaj zapis", load_list)
	if playing or cur != "": add("Zapisz grę", save_list)
	add("Grafika: %s" % main.graphics.NAMES[main.graphics.level], graphics_list)
	add("Wyjdź z gry", quit_game)

func graphics_list() -> void:
	clear("Jakość grafiki")
	for i in [2, 1, 0]:
		add(main.graphics.NAMES[i], set_graphics.bind(i), i == main.graphics.level)
	var l: Label = main.wrap_label(13)
	l.text = main.graphics.INFO[main.graphics.level]
	list.add_child(l)
	add("Wstecz", home)

func set_graphics(i: int) -> void:
	main.graphics.level = i
	main.graphics.save_level()
	main.graphics.apply(main)
	graphics_list()

# zapisuje tylko wtedy, gdy gracz był w mieście, żeby nie tworzyć pustego zapisu
func quit_game() -> void:
	if playing: main.game.save()
	main.get_tree().quit()

func new_game() -> void:
	main.game.fresh()
	main.game.save()
	main.world_changed()
	close()
	main.say("Nowe miasto. Stuknij młotek i zacznij od elektrowni, drogi i domów.")

func load_list() -> void:
	clear("Wczytaj zapis")
	var any := false
	for i in range(1, SLOTS+1):
		var text := info(slot_path(i))
		var b := add("Zapis %d: %s" % [i, text if text != "" else "pusty"], func(): pass)
		if text == "":
			b.disabled = true
			continue
		any = true
		b.pressed.connect(func(): confirm(b, "load%d" % i, "Wczytać zapis %d? Stuknij" % i, load_slot.bind(i)))
	if not any:
		var l: Label = main.wrap_label(13)
		l.text = "Nie masz jeszcze zapisów. Użyj „Zapisz grę”."
		list.add_child(l)
	add("Wstecz", home)

func load_slot(i: int) -> void:
	main.game.load_game(slot_path(i))
	main.game.save()
	main.world_changed()
	close()
	main.say("Wczytano zapis %d." % i)

func save_list() -> void:
	clear("Zapisz obecne miasto")
	for i in range(1, SLOTS+1):
		var text := info(slot_path(i))
		var b := add("Zapis %d: %s" % [i, text if text != "" else "pusty"], func(): pass)
		b.pressed.connect(func():
			if text == "": save_slot(i)
			else: confirm(b, "save%d" % i, "Nadpisać zapis %d? Stuknij" % i, save_slot.bind(i)))
	add("Wstecz", home)

func save_slot(i: int) -> void:
	main.game.save(slot_path(i))
	clear("Zapisano w miejscu %d." % i)
	add("Dalej", home, true)
