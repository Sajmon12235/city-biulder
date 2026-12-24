# Zasady gry: mapa, pieniądze, prąd, woda, kanalizacja, wyspy, ulepszenia
extends RefCounted

const N := 96
const ISL := [Rect2i(23,23,50,50), Rect2i(33,2,30,18), Rect2i(33,76,30,18), Rect2i(2,33,18,30), Rect2i(76,33,18,30)]
const NAMES := ["główna","północna","południowa","zachodnia","wschodnia"]
const PRICE := [3000,5000,8000,12000]
const T := {"road":["Droga",10],"house":["Dom",50],"shop":["Sklep",80],"fac":["Fabryka",120],"power":["Prąd",300],"park":["Park",40],"pipe":["Rury",5],"pump":["Ujęcie wody",200],"sew":["Oczyszczalnia",350],"wind":["Wiatrak",100],"school":["Szkoła",200],"clinic":["Przychodnia",250],"fire":["Straż",180],"kinder":["Przedszkole",150],"office":["Biurowiec",300],"hotel":["Hotel",250],"airport":["Lotnisko",800],"bwood":["Drewniany",60],"bstone":["Kamienny",120],"bsteel":["Stalowy",180],"bsusp":["Wiszący",250],"field":["Pole",15],"orchard":["Sad",60],"farm":["Farma",150],"fish":["Rybak",120],"forage":["Zbieracz",70],"up":["Ulepsz",0],"doze":["Burz",5],"pan":["Info",0]}
const BIZ := ["house","shop","fac","office","hotel","airport"]
const NEED := {"fac":3,"office":3,"hotel":2,"airport":6}
const JOBS := {"shop":8,"fac":20,"office":30,"hotel":12,"airport":40}
const UP := {"power":15,"park":3,"wind":4,"pump":10,"sew":20,"school":20,"clinic":25,"fire":15,"kinder":15,"road":1}
const DIRS := [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const SAVE := "user://miasto.json"
const TAX_MIN := 5
const TAX_MAX := 20
const LOANS := [2000, 5000, 10000]
const INTEREST := 0.01      # odsetki miesięczne od pozostałego długu
const LOAN_MONTHS := 40
const HOTEL_POP := 40       # mieszkańców na poziom hotelu
const AIRPORT_POP := 300    # mieszkańców, by lotnisko zarabiało w pełni
const HOTEL_COST := 8       # utrzymanie poziomu hotelu
# --- żywność ---
const SEASONS := ["wiosna","lato","jesień","zima"]
const EAT := 0.2            # porcji na mieszkańca miesięcznie
const FIELD_FOOD := 5.0
const FIELDS_PER_FARM := 12 # na poziom farmy
const FARM_RANGE := 4
const YIELD := {"field":[0.8,1.2,1.8,0.2], "orchard":[0.5,1.0,2.5,0.0], "fish":[1.0,1.0,1.0,0.6], "forage":[1.0,1.2,1.4,0.4]}
const SELL := 0.5           # zł za porcję nadwyżki
const GRACE := 60           # miesięcy bez jedzenia dla miast sprzed rolnictwa

var g: Array = []
var money := 2000
var month := 0
var own: Array = []
var st := {}
var tax := 10              # stawka podatku w %
var loan := 0              # pozostały dług
var loan_pay := 0          # rata kapitałowa na miesiąc
var food := 150.0
var ty := {}               # cele, ranga, osiągnięcia, zdarzenia (tycoon.gd)

static var shape_cache := PackedInt32Array()

# nieregularny zarys wysp (stały, taki sam w każdej grze); -1 = morze
static func shape(x: int, y: int) -> int:
	if shape_cache.is_empty():
		shape_cache.resize(N*N)
		shape_cache.fill(-1)
		for r in ISL.size():
			var rc: Rect2i = ISL[r]
			var half := Vector2(rc.size)/2.0
			var mid := Vector2(rc.position) + half
			# o jedno pole poza prostokąt, żeby między wyspami zawsze zostało morze
			var area: Rect2i = rc.grow(1).intersection(Rect2i(0, 0, N, N))
			var s := 1.7 + r*2.39
			for py in range(area.position.y, area.end.y):
				for px in range(area.position.x, area.end.x):
					var d := (Vector2(px+0.5, py+0.5) - mid)/half
					var a := d.angle()
					var far := pow(pow(absf(d.x), 3.0) + pow(absf(d.y), 3.0), 1.0/3.0)
					var edge := 0.96 + 0.09*sin(3*a+s) + 0.07*sin(5*a+s*2.3) + 0.045*sin(8*a+s*4.1) + 0.03*sin(13*a+s*7.0)
					if far <= edge: shape_cache[py*N+px] = r
	return shape_cache[y*N+x]

func region(x: int, y: int) -> int:
	var s := shape(x, y)
	if s >= 0: return s
	return old_region(x, y)

# dawne prostokątne wyspy (stare zapisy mogą mieć tam budynki)
static func old_region(x: int, y: int) -> int:
	for r in ISL.size():
		if ISL[r].has_point(Vector2i(x,y)): return r
	return -1

func locked(r: int) -> bool:
	return r > 0 and not own.has(r)

func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < N and y < N

func type_at(x: int, y: int) -> String:
	return g[y*N+x].t if inside(x,y) else "-"

func by_road(x: int, y: int) -> bool:
	for d in DIRS:
		if type_at(x+d.x, y+d.y) == "road": return true
	return false

func cell(t: String) -> Dictionary:
	return {"t":t,"l":1,"p":false,"br":"","on":false,"water":false,"sew":false,"wet":false}

func fresh() -> void:
	g = []
	money = 2000
	month = 0
	own = []
	tax = 10
	loan = 0
	loan_pay = 0
	ty = {}
	food = 150.0
	for y in N:
		for x in N:
			var r := shape(x,y)
			var t := "water"
			if r >= 0 and not (r == 0 and abs(x - 55 - roundi(3.0*sin((y-32)/4.0))) < 2):
				var chance := 0.1 if r > 0 else (0.35 if x < 29 or y < 29 else 0.05)
				t = "tree" if randf() < chance else ""
			g.append(cell(t))
	calc()

func save(path := SAVE) -> void:
	var cells := []
	for c in g: cells.append([c.t, c.l, c.p, c.br])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"g":cells,"money":money,"month":month,"own":own,"tax":tax,"loan":loan,"loan_pay":loan_pay,"ty":ty,"food":food}))

func load_game(path := SAVE) -> void:
	if FileAccess.file_exists(path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary and d.get("g", []).size() == N*N:
			g = []
			for a in d.g:
				var c := cell(a[0])
				c.l = int(a[1])
				c.p = bool(a[2])
				c.br = a[3]
				g.append(c)
			reshape()
			money = int(d.money)
			month = int(d.month)
			own = []
			for r in d.own: own.append(int(r))
			tax = clampi(int(d.get("tax", 10)), TAX_MIN, TAX_MAX)
			loan = int(d.get("loan", 0))
			loan_pay = int(d.get("loan_pay", 0))
			var saved = d.get("ty", {})
			ty = saved if saved is Dictionary else {}
			# miasto sprzed rolnictwa dostaje czas na zbudowanie farm
			if d.has("food"): food = float(d.food)
			else:
				food = 150.0
				ty["grace"] = GRACE
			calc()
			return
	fresh()

# dopasowanie zapisu do zarysu wysp: puste rogi stają się morzem, wypustki lądem.
# Wszystko, co gracz zbudował, zostaje na swoim miejscu.
func reshape() -> void:
	for i in g.size():
		var c: Dictionary = g[i]
		if c.br != "" or c.p: continue
		var m := shape(i % N, i / N)
		var old := old_region(i % N, i / N)
		if m < 0 and old >= 0 and (c.t == "" or c.t == "tree"): c.t = "water"
		elif m >= 0 and old < 0 and c.t == "water": c.t = ""

func near(i: int) -> Array:
	var a := [i]
	if i % N > 0: a.append(i-1)
	if i % N < N-1: a.append(i+1)
	if i >= N: a.append(i-N)
	if i + N < N*N: a.append(i+N)
	return a

func node_cell(c: Dictionary) -> bool:
	return c.p or c.t == "pump" or c.t == "sew"

func season() -> int:
	return (month / 3) % 4

# trzyma w kwadracie o boku 2r+1 wokół pola
func around(i: int, r: int) -> Array:
	var out := []
	for y in range(maxi(0, i/N-r), mini(N, i/N+r+1)):
		for x in range(maxi(0, i%N-r), mini(N, i%N+r+1)): out.append(y*N+x)
	return out

func by_water(i: int) -> bool:
	for j in near(i):
		if j != i and (g[j].t == "water" or g[j].br != ""): return true
	return false

# farmy obsługują pobliskie pola; zwraca produkcję wg źródła i liczbę miejsc pracy
func farming() -> Dictionary:
	var s := season()
	var made := {"Pola":0.0, "Farmy (hodowla)":0.0, "Sady":0.0, "Rybołówstwo":0.0, "Zbieractwo":0.0}
	var work := 0
	var fields := 0
	var idle := 0
	for i in g.size():
		var c: Dictionary = g[i]
		match c.t:
			"farm":
				if not by_road(i % N, i / N): continue
				c.on = true
				work += 6*c.l
				made["Farmy (hodowla)"] += 6.0*c.l
				var left: int = FIELDS_PER_FARM*c.l
				for j in around(i, FARM_RANGE):
					if left > 0 and g[j].t == "field" and not g[j].on:
						g[j].on = true
						left -= 1
						fields += 1
						made["Pola"] += FIELD_FOOD*YIELD.field[s]
			"orchard":
				c.on = true
				made["Sady"] += 5.0*c.l*YIELD.orchard[s]
			"fish":
				if not by_road(i % N, i / N) or not by_water(i): continue
				c.on = true
				work += 5*c.l
				made["Rybołówstwo"] += 14.0*c.l*YIELD.fish[s]
			"forage":
				var trees := 0
				for j in around(i, 2):
					if g[j].t == "tree": trees += 1
				if trees == 0: continue
				c.on = true
				work += 2*c.l
				made["Zbieractwo"] += minf(2.0*trees, 10.0*c.l)*YIELD.forage[s]
	for c in g:
		if c.t == "field" and not c.on: idle += 1
	return {"made":made, "work":work, "fields":fields, "idle":idle}

func calc() -> void:
	var n := {}
	var lv := {}
	for k in T: n[k] = 0; lv[k] = 0
	var pop := 0; var jobs := 0; var used := 0; var hot := 0; var air := 0
	var all := 0; var dry := 0; var dirty := 0; var pipes := 0; var cap := 0
	var net := {}
	var onn := {}          # działające budynki wg typu
	for k in BIZ: onn[k] = 0
	var no_road := 0; var no_power := 0; var shop_jobs := 0
	var bridges := {}
	for c in g:
		if c.br != "": bridges[c.br] = true
		c.water = false; c.sew = false; c.wet = false
		if c.t == "power": cap += 30*c.l
		elif c.t == "wind": cap += 10*c.l
	for i in g.size():
		var c: Dictionary = g[i]
		if c.p: pipes += 1
		if not node_cell(c) or net.has(i): continue
		var k := {"w":0,"s":0,"cells":[i]}
		net[i] = k
		var a := 0
		while a < k.cells.size():
			var j: int = k.cells[a]
			if g[j].t == "pump": k.w += 30*g[j].l
			if g[j].t == "sew": k.s += 30*g[j].l
			for m in near(j):
				if not net.has(m) and node_cell(g[m]):
					net[m] = k
					k.cells.append(m)
			a += 1
		if k.w > 0:
			for j in k.cells: g[j].wet = true
	for i in g.size():
		var c: Dictionary = g[i]
		var t: String = c.t
		if n.has(t): n[t] += 1; lv[t] += c.l
		c.on = false
		if t in BIZ:
			var need: int = NEED.get(t, 1)
			var road_ok := by_road(i % N, i / N)
			if not road_ok: no_road += 1
			elif used + need > cap: no_power += 1
			if road_ok and used + need <= cap:
				c.on = true
				onn[t] += 1
				if t == "shop": shop_jobs += JOBS[t]*c.l
				used += need
				if t == "house": pop += c.l*6
				else: jobs += JOBS[t]*c.l
				if t == "hotel": hot += c.l
				if t == "airport": air += c.l
			var w = null
			var s = null
			for j in near(i):
				if net.has(j):
					if w == null and net[j].w >= need: w = net[j]
					if s == null and net[j].s >= need: s = net[j]
			all += 1
			if w != null: w.w -= need; c.water = true
			else: dry += 1
			if s != null: s.s -= need; c.sew = true
			else: dirty += 1
	var farms := farming()
	jobs += farms.work
	var prod := 0.0
	for k in farms.made: prod += farms.made[k]
	var eat: float = 0.0 if int(ty.get("grace", 0)) > 0 else pop*EAT
	var store: float = 200.0 + 200.0*lv.farm
	var hungry: bool = eat > 0.0 and food + prod < eat
	# nadwyżkę ponad spichlerz kupuje rynek (im większe miasto, tym więcej)
	var sold := clampf(food + prod - eat - store, 0.0, 50.0 + pop*EAT)
	var happy: float = 70.0 + lv.park*4 - n.fac*3 - n.airport*4 - max(0, pop-jobs)/3.0 - (15 if n.house > 4 and n.shop == 0 else 0)
	if all > 0: happy -= 15.0*dry/all + 15.0*dirty/all
	for k in ["school","clinic","fire","kinder"]:
		if n[k] > 0 and lv[k]*200 >= pop: happy += 6
		elif pop > 60: happy -= 4
	# podatek: powyżej 10% ludzie narzekają, poniżej są zadowoleni
	happy -= (tax-10)*2.5 if tax > 10 else (tax-10)*1.5
	if hungry: happy -= 20
	elif eat > 0.0 and food >= eat*6.0: happy += 3
	var fx: Dictionary = ty.get("fx", {})
	if fx.get("k", "") == "fest": happy += 8
	var k_tax := tax/10.0
	var plus := [["Podatki mieszkańców", pop*1.2*k_tax], ["Podatki od firm", min(jobs,pop)*1.5*k_tax], ["Hotele", hotel_guests(hot, pop)*(50 if air > 0 else 25)], ["Lotnisko", air*60*airport_share(pop)]]
	if fx.get("k", "") == "tour": plus.append(["Turyści", float(fx.get("v", 0))])
	if sold >= 1.0: plus.append(["Sprzedaż żywności", sold*SELL])
	var due := mini(loan_pay, loan)
	var interest := ceili(loan*INTEREST)
	var minus := [["Drogi", float(n.road)], ["Elektrownie i wiatraki", float(n.power*15 + n.wind*4)], ["Woda, ścieki i rury", n.pump*10 + n.sew*20 + pipes*0.2], ["Parki", float(n.park*3)], ["Rolnictwo", n.farm*8 + n.field*0.5 + n.orchard*2 + n.fish*6 + n.forage*3], ["Hotele - utrzymanie", float(lv.hotel*HOTEL_COST)], ["Szkoły i usługi", float(n.school*20 + n.clinic*25 + n.fire*15 + n.kinder*15)], ["Rata kredytu", float(due)], ["Odsetki od kredytu", float(interest)]]
	var sum := 0.0
	for a in plus: sum += a[1]
	for a in minus: sum -= a[1]
	st = {"pop":pop,"jobs":jobs,"used":used,"cap":cap,"happy":roundi(clamp(happy,0,100)),"income":roundi(sum),"water":all-dry,"clean":all-dirty,"all":all,"net":net,"airport":air > 0,
		"n":n,"lv":lv,"on":onn,"no_road":no_road,"no_power":no_power,"shop_jobs":shop_jobs,"bridges":bridges.size(),"plus":plus,"minus":minus,"due":due,
		"made":farms.made,"prod":prod,"eat":eat,"store":store,"hungry":hungry,"fields":farms.fields,"idle":farms.idle}

# tylu "poziomów hoteli" ma gości: jeden poziom na HOTEL_POP mieszkańców
func hotel_guests(levels: int, pop: int) -> float:
	return minf(levels, float(pop)/HOTEL_POP)

func airport_share(pop: int) -> float:
	return minf(1.0, float(pop)/AIRPORT_POP)

func take_loan(amount: int) -> String:
	if loan > 0: return "Najpierw spłać poprzedni kredyt."
	loan = amount
	loan_pay = ceili(float(amount)/LOAN_MONTHS)
	money += amount
	calc()
	return "Bank pożyczył %d zł. Rata co miesiąc: %d zł + odsetki." % [amount, loan_pay]

func repay_loan() -> String:
	if loan <= 0: return ""
	if money < loan: return "Do spłaty zostało %d zł. Brakuje pieniędzy." % loan
	money -= loan
	loan = 0
	loan_pay = 0
	ty["repaid"] = true
	calc()
	return "Kredyt spłacony."

func set_tax(v: int) -> void:
	tax = clampi(v, TAX_MIN, TAX_MAX)
	calc()

func tick() -> void:
	# st jest aktualne (każda zmiana mapy woła calc), więc liczymy tylko raz - po miesiącu
	month += 1
	var paid: bool = money + st.income >= 0     # bez pieniędzy rata nie jest spłacona
	money = maxi(0, money + st.income)
	if loan > 0 and paid:
		loan -= st.due
		if loan <= 0:
			loan = 0
			loan_pay = 0
			ty["repaid"] = true
	# spichlerz: zbiory minus to, co zjedli mieszkańcy
	food = clampf(food + st.prod - st.eat, 0.0, st.store)
	var grace := int(ty.get("grace", 0))
	if grace > 0: ty["grace"] = grace - 1
	for c in g:
		if st.hungry and c.t == "house" and c.l > 1 and randf() < 0.08: c.l -= 1
		if c.t == "house" and c.on:
			var top := 3 if c.water and c.sew else 1
			if st.happy > 60 and not st.hungry and c.l < top and randf() < 0.08: c.l += 1
			elif st.happy < 35 and c.l > 1 and randf() < 0.1: c.l -= 1
	calc()

func up_price(c: Dictionary) -> int:
	if not T.has(c.t) or c.t in ["road","field"] or c.l >= 3: return 0
	return roundi(T[c.t][1]*c.l*0.8)

# Zwraca komunikat ("" = bez komunikatu). Zmienione pole -> calc().
func build(tool: String, x: int, y: int) -> String:
	var c: Dictionary = g[y*N+x]
	var cost: int = T[tool][1]
	if tool.begins_with("b"):
		if c.t != "water": return "Most można budować tylko na wodzie."
		if money < cost: return "Za mało pieniędzy. Poczekaj na podatki."
		money -= cost; c.t = "road"; c.br = tool; c.l = 1
		calc()
		return ""
	if c.t == "water": return "Na wodzie nie można budować."
	if tool == "up":
		if c.t in ["","road","tree","field"]: return "Tu nie ma czego ulepszyć."
		if c.l >= 3: return "To już najwyższy poziom."
		var price := up_price(c)
		if money < price: return "Ulepszenie kosztuje %d zł. Brakuje pieniędzy." % price
		money -= price; c.l += 1
		calc()
		return "%s: poziom %d (−%d zł)." % [T[c.t][0], c.l, price]
	if tool == "pipe":
		if c.p: return ""
	elif tool == "pump":
		var river := false
		for d in DIRS:
			var j: Vector2i = Vector2i(x,y)+d
			if inside(j.x,j.y) and (g[j.y*N+j.x].t == "water" or g[j.y*N+j.x].br != ""): river = true
		if not river: return "Ujęcie wody musi stać przy rzece."
		if c.t == tool: return ""
		if c.t not in ["","tree"]: return "To pole jest zajęte. Najpierw je zburz."
	elif tool == "fish":
		if not by_water(y*N+x): return "Przystań rybacka musi stać przy wodzie."
		if c.t == tool: return ""
		if c.t not in ["","tree"]: return "To pole jest zajęte. Najpierw je zburz."
	elif tool == "doze":
		if c.t == "" and not c.p: return ""
	elif c.t == tool: return ""
	elif c.t not in ["","tree"]: return "To pole jest zajęte. Najpierw je zburz."
	if tool == "doze" and money < cost: cost = 0      # bankrut może burzyć za darmo, żeby nie utknąć
	if money < cost: return "Za mało pieniędzy. Poczekaj na podatki."
	money -= cost
	if tool == "pipe": c.p = true
	elif tool == "doze":
		c.p = false
		c.t = "water" if c.br != "" else ""
		c.br = ""; c.l = 1
	else:
		c.t = tool; c.l = 1
	calc()
	if c.t in BIZ and not c.on: return "Budynek potrzebuje drogi obok i wolnego prądu."
	return ""

func buy(r: int) -> String:
	var price: int = PRICE[own.size()]
	if money < price: return "Wyspa kosztuje %d zł. Brakuje pieniędzy." % price
	money -= price
	own.append(r)
	calc()
	return "Wyspa %s jest Twoja. Połącz ją mostem." % NAMES[r]
