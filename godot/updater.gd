# Aktualizacje: sprawdza wersja.json na GitHubie i otwiera pobieranie nowej instalki
extends Node

const CODE := 13            # musi być równe version/code w export_presets.cfg
const NAME := "2.2"
const INFO := "https://raw.githubusercontent.com/Sajmon12235/city-biulder/main/wersja.json"
const PAGE := "https://github.com/Sajmon12235/city-biulder/"
const LATEST := PAGE + "raw/main/CityBuilder2026.apk"

var url := INFO
var http := HTTPRequest.new()
var apk := ""
var manual := false
signal status(text: String, available: bool)

func _ready() -> void:
	http.timeout = 12.0
	add_child(http)
	http.request_completed.connect(_done)

func idle_text() -> String:
	return "Sprawdź aktualizacje (wersja %s)" % NAME

func check(by_user := false) -> void:
	manual = by_user
	if http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED: return
	if by_user: status.emit("Sprawdzam…", false)
	if http.request("%s?t=%d" % [url, int(Time.get_unix_time_from_system())]) != OK:
		_fail("Nie udało się sprawdzić aktualizacji.")

func _fail(text: String) -> void:
	# przy cichym sprawdzeniu po starcie nie zawracamy głowy błędami
	status.emit(text if manual else idle_text(), false)

func _done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail("Brak połączenia z internetem. Spróbuj ponownie.")
		return
	var d = JSON.parse_string(body.get_string_from_utf8()) if code == 200 else null
	if not d is Dictionary or not d.has("code") or not str(d.get("apk","")).begins_with(PAGE):
		_fail("Nie ma jeszcze informacji o aktualizacjach.")
		return
	if int(d.code) > CODE:
		apk = d.apk
		status.emit("Pobierz nową wersję %s" % d.get("name",""), true)
	else:
		apk = ""
		status.emit("Masz najnowszą wersję (%s)" % NAME, false)

# pobiera to, co teraz leży na GitHubie, bez sprawdzania numeru wersji
func download_latest() -> void:
	OS.shell_open("%s?t=%d" % [LATEST, int(Time.get_unix_time_from_system())])

func press() -> void:
	if apk != "": OS.shell_open(apk)
	else: check(true)
