# Interfejs tycoon: prędkość gry, pasek celu, dymki i wysuwane panele
extends RefCounted

const Game := preload("res://game.gd")
const Tycoon := preload("res://tycoon.gd")
const INK := Color("#eef6f8")
const DIM := Color("#9fc0cb")
const GOLD := Color("#ffe08a")
const GOOD := Color("#8fe3b0")
const BAD := Color("#ff9a8f")

var main: Node3D
var speeds := {}           # prędkość -> Button
var tabs := {}             # nazwa panelu -> Button
var goal_button: Button
var floating: VBoxContainer
var msg_box: PanelContainer
var news_box: PanelContainer
var news_label: Label
var queue := []
var msg_left := 0.0
var news_left := 0.0
var sheet: PanelContainer
var sheet_title: Label
var scroll: ScrollContainer
var body: VBoxContainer
var open := ""             # "", "goals", "money", "city"
var shown := ""            # podpis treści panelu (żeby nie przebudowywać bez potrzeby)

func setup(m: Node3D) -> void:
	main = m
	var root: Control = main.top_ui.get_parent().get_parent()
	var bar := HBoxContainer.new()
	main.drawer.add_child(bar)
	main.drawer.move_child(bar, 0)
	for a in [[0,"||"],[1,"1x"],[3,"3x"]]:
		var b: Button = main.button(a[1], set_speed.bind(a[0]), 34)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size.x = 38
		bar.add_child(b)
		speeds[a[0]] = b
	speeds[1].button_pressed = true
	for a in [["goals","Cele"],["money","Finanse"],["city","Miasto"]]:
		var b: Button = main.button(a[1], toggle.bind(a[0]), 34)
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 13)
		bar.add_child(b)
		tabs[a[0]] = b
	goal_button = main.button("", toggle.bind("goals"), 30)
	goal_button.add_theme_font_size_override("font_size", 13)
	for s in ["normal","hover","pressed"]: goal_button.add_theme_stylebox_override(s, main.style("#2c4a2e","#8a7a2a",8))
	for s in ["font_color","font_hover_color","font_pressed_color"]: goal_button.add_theme_color_override(s, GOLD)
	main.top_box.add_child(goal_button)

	# dymki nad mapą - nie łapią dotyku i same znikają
	floating = VBoxContainer.new()
	floating.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(floating)
	root.move_child(floating, main.info.get_index())
	msg_box = bubble("#17323bdd")
	main.msg.custom_minimum_size.y = 0
	msg_box.add_child(main.msg)
	news_box = bubble("#4a3d10ee")
	news_label = main.wrap_label(14)
	news_label.add_theme_color_override("font_color", GOLD)
	news_box.add_child(news_label)

	# wysuwany panel
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", main.style("#132b33f8","#3c6676",14))
	sheet.visible = false
	root.add_child(sheet)
	var v := VBoxContainer.new()
	sheet.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	sheet_title = label("", 18, GOLD)
	sheet_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sheet_title)
	var x: Button = main.button("Zamknij", toggle.bind(""), 38)
	x.size_flags_horizontal = Control.SIZE_FILL
	x.custom_minimum_size.x = 90
	head.add_child(x)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	main.get_tree().process_frame.connect(frame)

func bubble(color: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", main.style(color,"",10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	floating.add_child(p)
	return p

func frame() -> void:
	var dt: float = main.get_process_delta_time()
	var view: Vector2 = floating.get_parent_control().size
	var top: float = main.top_ui.size.y
	# dymki nad dolnym menu; panel informacji o budynku leży nad nimi
	floating.size = Vector2(view.x-16, 0)
	floating.position = Vector2(8, view.y - main.bottom_ui.size.y - floating.get_combined_minimum_size().y - 6)
	msg_left -= dt
	news_left -= dt
	msg_box.visible = msg_left > 0 and main.msg.text != "" and open == ""
	if news_left <= 0 and not queue.is_empty():
		news_label.text = queue.pop_front()
		news_left = 4.5 if queue.size() > 0 else 6.0
	news_box.visible = news_left > 0 and open == ""
	if open != "":
		sheet.position = Vector2(6, top+4)
		sheet.size = Vector2(view.x-12, view.y-top-10)
		# nie przebudowuj, gdy palec jest na ekranie (przewijanie, przyciski)
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): fill()

func said() -> void:
	msg_left = 6.0

func news(text: String) -> void:
	queue.append(text)

func reset() -> void:
	queue = []
	news_left = 0.0

func set_speed(v: int) -> void:
	main.set_speed(v)
	for k in speeds: speeds[k].button_pressed = k == v
	main.say("Pauza. Możesz spokojnie budować." if v == 0 else "Prędkość %dx." % v)

func toggle(name_: String) -> void:
	open = "" if open == name_ else name_
	for k in tabs: tabs[k].button_pressed = k == open
	sheet.visible = open != ""
	shown = ""
	scroll.scroll_vertical = 0
	if open != "":
		main.sel = Vector2i(-1,-1)
		main.show_info()
		fill()

func refresh() -> void:
	var t: Tycoon = main.tycoon
	var i := t.current()
	if i < 0:
		goal_button.text = "Wszystkie cele wykonane!"
		return
	var g: Array = Tycoon.GOALS[i]
	var prog := " (%d/%d)" % [mini(t.value(g[0]), g[4]), g[4]] if g[4] > 1 else ""
	goal_button.text = "Cel %d/%d: %s%s" % [i+1, Tycoon.GOALS.size(), g[1], prog]

# --- treść paneli ---
func label(text: String, size := 14, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func text_(text: String, size := 14, color := INK) -> void:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 100
	body.add_child(l)

func pair(a: String, b: String, color := INK) -> void:
	var h := HBoxContainer.new()
	var l := label(a, 14, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	h.add_child(l)
	h.add_child(label(b, 14, color))
	body.add_child(h)

func bar(value: float, color: String) -> void:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size.y = 10
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.max_value = 100
	p.value = value
	p.add_theme_stylebox_override("background", main.style("#0a1a20","",5))
	p.add_theme_stylebox_override("fill", main.style(color,"",5))
	body.add_child(p)

func act_button(into: Control, text: String, fn: Callable, enabled := true) -> void:
	var b: Button = main.button(text, fn, 40)
	b.disabled = not enabled
	b.mouse_filter = Control.MOUSE_FILTER_PASS      # pozwala przewijać panel
	into.add_child(b)

# po akcji gracza w panelu
func done_(message: String) -> void:
	main.say(message)
	main.progress()
	main.refresh()
	main.game.save()
	shown = ""

func fill() -> void:
	var game: Game = main.game
	var t: Tycoon = main.tycoon
	var s := game.st
	var key := str([open, int(game.food), game.month % 12, game.money, game.tax, game.loan, s.pop, s.jobs, s.happy, s.income, s.cap, s.water, s.clean, s.all, s.no_road, s.no_power, game.own.size(), game.ty.get("done", []).size(), game.ty.get("ach", []).size(), game.ty.get("rank", 0), t.value(Tycoon.GOALS[t.current()][0]) if t.current() >= 0 else 0])
	if key == shown: return
	shown = key
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	if open == "goals": goals_panel()
	elif open == "money": money_panel()
	elif open == "city": city_panel()

func goals_panel() -> void:
	var t: Tycoon = main.tycoon
	sheet_title.text = "Cele"
	var i := t.current()
	text_("Wykonane: %d z %d" % [t.done().size(), Tycoon.GOALS.size()], 13, DIM)
	if i < 0:
		text_("Wszystkie cele wykonane. Gratulacje, burmistrzu!", 16, GOOD)
	else:
		var g: Array = Tycoon.GOALS[i]
		var v := mini(t.value(g[0]), g[4])
		text_(g[1], 17, GOLD)
		text_(g[2])
		bar(v*100.0/g[4], "#f2b705")
		pair("Postęp: %d/%d" % [v, g[4]], "Nagroda: %d zł" % g[3])
		var next := 0
		for j in range(i+1, Tycoon.GOALS.size()):
			var n: Array = Tycoon.GOALS[j]
			if t.done().has(n[0]): continue
			if next == 0: text_("Potem", 15, DIM)
			pair(n[1], "%d zł" % n[3], DIM)
			next += 1
			if next == 3: break
	var ach: Array = main.game.ty.get("ach", [])
	text_("Osiągnięcia: %d z %d" % [ach.size(), Tycoon.ACH.size()], 16, GOLD)
	for a in Tycoon.ACH:
		var got := ach.has(a[0])
		text_("%s %s - %s" % ["★" if got else "·", a[1], a[2]], 13, GOOD if got else DIM)

func money_panel() -> void:
	var game: Game = main.game
	var s := game.st
	sheet_title.text = "Finanse"
	pair("W kasie", "%d zł" % game.money)
	pair("Bilans na miesiąc", "%+d zł" % s.income, GOOD if s.income >= 0 else BAD)
	for part in [["Przychody", s.plus, GOOD], ["Koszty", s.minus, BAD]]:
		var sum := 0.0
		for a in part[1]: sum += a[1]
		pair(part[0], "%d zł" % roundi(sum), part[2])
		for a in part[1]:
			if a[1] > 0: pair("    " + a[0], "%d zł" % roundi(a[1]), DIM)
	text_("Podatek: %d%%" % game.tax, 16, GOLD)
	var h := HBoxContainer.new()
	body.add_child(h)
	act_button(h, "Obniż", func(): game.set_tax(game.tax-1); done_("Podatek: %d%%" % game.tax), game.tax > Game.TAX_MIN)
	act_button(h, "Podnieś", func(): game.set_tax(game.tax+1); done_("Podatek: %d%%" % game.tax), game.tax < Game.TAX_MAX)
	var mood := "Normalny poziom."
	if game.tax > 10: mood = "Zadowolenie -%d%%." % roundi((game.tax-10)*2.5)
	elif game.tax < 10: mood = "Zadowolenie +%d%%." % roundi((10-game.tax)*1.5)
	text_(mood + " Obecnie zadowolenie: %d%%." % s.happy, 13, DIM)
	text_("Kredyt", 16, GOLD)
	if game.loan > 0:
		pair("Do spłaty", "%d zł" % game.loan)
		pair("Następna rata z odsetkami", "%d zł" % (s.due + ceili(game.loan*Game.INTEREST)))
		act_button(body, "Spłać całość (%d zł)" % game.loan, func(): done_(game.repay_loan()), game.money >= game.loan)
	else:
		text_("Spłata w %d miesięcznych ratach, odsetki %d%% miesięcznie od długu." % [Game.LOAN_MONTHS, roundi(Game.INTEREST*100)], 13, DIM)
		var r := HBoxContainer.new()
		body.add_child(r)
		for amount in Game.LOANS:
			act_button(r, "%d zł" % amount, func(): done_(game.take_loan(amount)))

func city_panel() -> void:
	var t: Tycoon = main.tycoon
	var s := main.game.st as Dictionary
	sheet_title.text = "Miasto"
	var rank := t.num("rank")
	text_("Ranga: %s" % Tycoon.RANKS[rank][0], 17, GOLD)
	if rank+1 < Tycoon.RANKS.size():
		var next: Array = Tycoon.RANKS[rank+1]
		bar(clampf((s.pop-Tycoon.RANKS[rank][1])*100.0/(next[1]-Tycoon.RANKS[rank][1]), 0, 100), "#f2b705")
		pair("%s: %d/%d mieszk." % [next[0], s.pop, next[1]], "%d zł" % next[2])
	else:
		text_("Najwyższa ranga!", 14, GOOD)
	text_("Żywność", 16, GOLD)
	bar(main.game.food*100.0/s.store, "#8bbf3f")
	pair("Zapas", "%d z %d" % [main.game.food, s.store])
	pair("Pora roku", main.game.SEASONS[main.game.season()])
	for source in s.made:
		if s.made[source] > 0: pair("    " + source, "+%d" % roundi(s.made[source]), GOOD)
	pair("    Zjadają mieszkańcy", "-%d" % roundi(s.eat), BAD)
	if int(main.game.ty.get("grace", 0)) > 0: text_("Okres ochronny: jeszcze %d mies. bez jedzenia." % int(main.game.ty.grace), 13, DIM)
	text_("Zapotrzebowanie", 16, GOLD)
	var colors := ["#4caf6d","#e0a81e","#3b82f6"]
	var i := 0
	for d in t.demand():
		pair(d[0], "duże" if d[1] >= 60 else ("średnie" if d[1] >= 25 else "małe"))
		bar(d[1], colors[i])
		i += 1
	text_("Porady", 16, GOLD)
	var tips := t.tips()
	if tips.is_empty(): text_("Wszystko działa jak należy.", 14, GOOD)
	for tip in tips: text_("• " + tip)
