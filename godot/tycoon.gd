# Warstwa tycoon: cele, ranga miasta, osiągnięcia, zdarzenia, popyt i porady.
# Stan trzymany w game.ty (zapisywany razem z miastem). Nie przegląda mapy co klatkę:
# korzysta z liczników, które game.calc() i tak liczy.
extends RefCounted

const Game := preload("res://game.gd")

# [id, tytuł, podpowiedź, nagroda, ile trzeba]
const GOALS := [
	["power","Zbuduj elektrownię","Zakładka Prąd i fabryki. Wiatrak też się liczy.",100,1],
	["road","Połóż 5 pól drogi","Dom i drogi > Droga, potem przeciągaj palcem.",50,5],
	["house","Postaw 3 działające domy","Dom musi stać przy drodze i mieć prąd.",150,3],
	["shop","Otwórz sklep","Sklep daje pracę i poprawia nastroje.",150,1],
	["farm","Załóż farmę i obsiej 6 pól","Zakładka Rolnictwo. Farma przy drodze, pola obok niej.",200,6],
	["fac","Uruchom fabrykę","Fabryka zużywa 3 prądu i daje dużo pracy.",200,1],
	["pop50","Zamieszkaj 50 osób","Buduj więcej domów przy drodze.",200,50],
	["park","Załóż park","Parki podnoszą zadowolenie.",150,1],
	["food","Zgromadź 300 porcji żywności","Więcej pól, sadów i przystani. Zimą zbiory maleją.",250,300],
	["water","Doprowadź wodę do 3 budynków","Ujęcie wody przy rzece, potem rury do domów.",300,3],
	["sew","Podłącz kanalizację do 3 budynków","Oczyszczalnia i rury obok budynków.",300,3],
	["up","Ulepsz dowolny budynek","Przycisk Rozbuduj (kask), potem stuknij budynek.",200,1],
	["pop150","Zamieszkaj 150 osób","Pamiętaj o miejscach pracy i prądzie.",400,150],
	["fire","Zbuduj straż pożarną","Zakładka Usługi. Straż chroni przed pożarami.",250,1],
	["edu","Zbuduj przedszkole i szkołę","Zakładka Usługi.",400,2],
	["clinic","Otwórz przychodnię","Zakładka Usługi.",300,1],
	["happy","Zadowolenie 75% przy 150 mieszkańcach","Parki, usługi, woda i umiarkowany podatek.",500,75],
	["isle","Kup wyspę","Stuknij zamgloną wyspę.",1000,1],
	["office","Uruchom biurowiec","Zakładka Biznes.",600,1],
	["hotel","Uruchom hotel","Zakładka Biznes.",500,1],
	["pop600","Zamieszkaj 600 osób","Ulepszaj domy i zagospodaruj wyspy.",1500,600],
	["air","Otwórz lotnisko","Zakładka Biznes. Hotele zarobią wtedy dwa razy więcej.",2000,1]]

# [nazwa, od ilu mieszkańców, nagroda]
const RANKS := [["Osada",0,0],["Wieś",50,200],["Miasteczko",150,500],["Miasto",400,1000],["Duże miasto",1000,2500],["Metropolia",2500,5000],["Megalopolis",6000,10000]]

# [id, nazwa, opis]
const ACH := [
	["roads","Drogowiec","100 pól dróg"],
	["green","Zielone miasto","10 parków"],
	["rich","Skarbiec","20 000 zł na koncie"],
	["magnate","Magnat","100 000 zł na koncie"],
	["joy","Sielanka","zadowolenie 90% przy 100 mieszkańcach"],
	["bridges","Mostowniczy","wszystkie 4 rodzaje mostów"],
	["islands","Władca archipelagu","wszystkie wyspy"],
	["hero","Ognisko opanowane","straż ugasiła pożar"],
	["debt","Czyste konto","spłacony kredyt"],
	["thousand","Tysiącznik","1000 mieszkańców"],
	["harvest","Spichlerz","100 uprawianych pól"]]

const EVENT_GAP := 10      # minimum miesięcy między zdarzeniami

var game: Game

func num(key: String, def := 0) -> int:
	return int(game.ty.get(key, def))

func done() -> Array:
	return game.ty.get("done", [])

# pierwszy niezaliczony cel (-1 = wszystkie zrobione)
func current() -> int:
	for i in GOALS.size():
		if not done().has(GOALS[i][0]): return i
	return -1

func value(id: String) -> int:
	var s := game.st
	var n: Dictionary = s.n
	var on: Dictionary = s.on
	match id:
		"power": return n.power + n.wind
		"road": return n.road
		"house", "shop", "fac", "office", "hotel": return on[id]
		"air": return on.airport
		"pop50", "pop150", "pop600": return s.pop
		"park", "fire", "clinic": return n[id]
		"water": return s.water
		"sew": return s.clean
		"edu": return mini(n.school, 1) + mini(n.kinder, 1)
		"up":
			for k in n:
				if k != "road" and s.lv[k] > n[k]: return 1
			return 0
		"happy": return s.happy if s.pop >= 150 else 0
		"isle": return game.own.size()
		"farm": return s.fields
		"food": return int(game.food)
	return 0

func earned(id: String) -> bool:
	var s := game.st
	match id:
		"roads": return s.n.road >= 100
		"green": return s.n.park >= 10
		"rich": return game.money >= 20000
		"magnate": return game.money >= 100000
		"joy": return s.happy >= 90 and s.pop >= 100
		"bridges": return s.bridges >= 4
		"islands": return game.own.size() >= Game.ISL.size()-1
		"hero": return num("fires") > 0
		"debt": return game.ty.get("repaid", false)
		"thousand": return s.pop >= 1000
		"harvest": return s.fields >= 100
	return false

# Zwraca listę komunikatów do pokazania graczowi.
func update(month_end := false) -> Array:
	var out := []
	if month_end: _events(out)
	var list: Array = done().duplicate()
	var got := []
	var reward := 0
	# zaliczamy każdy spełniony cel (także poza kolejnością - ważne dla starych miast)
	for g in GOALS:
		if not list.has(g[0]) and value(g[0]) >= g[4]:
			list.append(g[0])
			got.append(g[1])
			reward += g[3]
	if not got.is_empty():
		game.ty["done"] = list
		game.money += reward
		if got.size() == 1: out.append("Cel wykonany: %s. Nagroda %d zł." % [got[0], reward])
		else: out.append("Zaliczone cele: %d. Nagrody razem: %d zł." % [got.size(), reward])
	var rank := num("rank")
	var bonus := 0
	while rank+1 < RANKS.size() and game.st.pop >= RANKS[rank+1][1]:
		rank += 1
		bonus += RANKS[rank][2]
	if rank != num("rank"):
		game.ty["rank"] = rank
		game.money += bonus
		out.append("Awans! Twoja miejscowość to teraz: %s. Premia %d zł." % [RANKS[rank][0], bonus])
	var ach: Array = game.ty.get("ach", []).duplicate()
	var fresh_ach := []
	for a in ACH:
		if not ach.has(a[0]) and earned(a[0]):
			ach.append(a[0])
			fresh_ach.append(a[1])
	if not fresh_ach.is_empty():
		game.ty["ach"] = ach
		out.append("Osiągnięcie: " + ", ".join(fresh_ach))
	return out

# --- zdarzenia losowe: rzadkie, głównie miłe ---
func _events(out: Array) -> void:
	var fx: Dictionary = game.ty.get("fx", {})
	if not fx.is_empty():
		fx["m"] = int(fx.m) - 1
		if fx.m <= 0:
			game.ty.erase("fx")
			game.calc()
		return
	var wait := num("wait", EVENT_GAP) - 1
	game.ty["wait"] = maxi(wait, 0)
	if wait > 0 or game.st.pop < 30 or randf() > 0.12: return
	var kinds := ["grant", "fire"]
	if game.st.n.park > 0: kinds.append("fest")
	if game.st.n.park + game.st.on.hotel > 1: kinds.append("tour")
	out.append(event(kinds.pick_random()))

func event(kind: String) -> String:
	game.ty["wait"] = EVENT_GAP
	var pop: int = game.st.pop
	var text := ""
	match kind:
		"grant":
			var v := mini(150 + pop, 3000)
			game.money += v
			text = "Dotacja z województwa: +%d zł." % v
		"fire":
			if game.st.n.fire > 0:
				game.ty["fires"] = num("fires") + 1
				var v := mini(50 + pop/4, 500)
				game.money += v
				text = "Pożar! Straż ugasiła go w porę. Ubezpieczyciel wypłaca premię %d zł." % v
			else:
				# nic nie burzymy; koszt mały i nigdy nie wpędza w długi
				var v := clampi(game.money/20, 0, 250)
				game.money -= v
				text = "Pożar w mieście! Naprawy kosztowały %d zł. Straż pożarna by temu zapobiegła." % v
		"fest":
			game.ty["fx"] = {"k":"fest", "m":6}
			text = "Festyn w parku! Zadowolenie +8% przez 6 miesięcy."
		"tour":
			var v := mini(40 + pop/5, 600)
			game.ty["fx"] = {"k":"tour", "m":6, "v":v}
			text = "Przyjechali turyści! +%d zł/mies. przez 6 miesięcy." % v
	game.calc()
	return text

# --- popyt 0..100 ---
func demand() -> Array:
	var s := game.st
	var pop: int = s.pop
	var jobs: int = s.jobs
	var homes := 100.0 if pop == 0 else (jobs-pop)*100.0/maxf(jobs, 30)
	if homes >= 0 and s.happy > 70 and game.tax <= 10: homes += 15
	var work := (pop-jobs)*100.0/maxf(pop, 30)
	var want: float = pop*0.25
	var trade: float = (want-s.shop_jobs)*100.0/maxf(want, 8) if pop >= 12 else 0.0
	return [["Mieszkania", clampi(roundi(homes), 0, 100)], ["Praca", clampi(roundi(work), 0, 100)], ["Handel", clampi(roundi(trade), 0, 100)]]

# porady od najważniejszej
func tips() -> Array:
	var s := game.st
	var n: Dictionary = s.n
	var out := []
	if s.hungry: out.append("Głód! Dobuduj farmy z polami, sady albo przystanie rybackie.")
	elif s.eat > s.prod: out.append("Zjadacie więcej niż produkujecie: zapasy topnieją.")
	if s.idle > 0: out.append("Pól bez farmy w pobliżu: %d." % s.idle)
	if s.cap == 0: out.append("Brakuje prądu: zbuduj elektrownię albo wiatrak.")
	elif s.no_power > 0: out.append("Bez prądu stoi budynków: %d. Dobuduj lub ulepsz elektrownię." % s.no_power)
	if s.no_road > 0: out.append("Bez drogi obok stoi budynków: %d." % s.no_road)
	if s.income < 0: out.append("Miasto traci %d zł miesięcznie. Zajrzyj do finansów." % -s.income)
	if s.pop == 0: out.append("Nikt tu jeszcze nie mieszka: postaw domy przy drodze.")
	if s.pop - s.jobs > 10: out.append("Brakuje pracy dla %d osób: sklepy, fabryki, biura." % (s.pop-s.jobs))
	elif s.jobs - s.pop > 20: out.append("Firmy szukają pracowników: buduj domy.")
	if s.pop >= 30 and n.shop == 0: out.append("Ludzie nie mają gdzie robić zakupów: postaw sklep.")
	if game.tax > 12: out.append("Wysoki podatek (%d%%) psuje nastroje." % game.tax)
	if s.all >= 4 and s.water*2 < s.all: out.append("Większość budynków nie ma wody. Domy z wodą i kanalizacją same rosną.")
	elif s.all >= 4 and s.clean*2 < s.all: out.append("Brakuje kanalizacji: oczyszczalnia i rury.")
	elif s.water < s.all: out.append("Bez wody zostało budynków: %d." % (s.all-s.water))
	if s.pop > 60:
		var miss := []
		for a in [["school","szkoła"],["clinic","przychodnia"],["fire","straż"],["kinder","przedszkole"]]:
			if n[a[0]] == 0 or s.lv[a[0]]*200 < s.pop: miss.append(a[1])
		if not miss.is_empty(): out.append("Za mało usług: %s." % ", ".join(miss))
	if s.happy < 50 and n.park < 3: out.append("Nastroje są słabe: parki pomogą.")
	return out
