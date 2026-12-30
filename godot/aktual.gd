class_name Aktual
extends Node
# Aktualizacja z GitHuba: sprawdza numer wersji, pobiera plik, porównuje sumę kontrolną i otwiera instalator telefonu.

signal zmiana
const PLIK := "user://KrewIStal_nowa.apk"
var baza := "https://raw.githubusercontent.com/Sajmon12235/Krew-i-stal/godot-test/"
var stan := ""             # "", sprawdza, brak, jest, pobiera, gotowe, blad
var opis := ""
var moja := {}
var nowa := {}
var http: HTTPRequest
var postep := 0.0
var test := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	moja = JSON.parse_string(FileAccess.get_file_as_string("res://wersja.json"))
	http = HTTPRequest.new()
	http.use_threads = true
	add_child(http)


func _ust(s: String, o := "") -> void:
	stan = s
	opis = o
	zmiana.emit()


func sprawdz(cicho := false) -> void:
	if stan in ["sprawdza", "pobiera"]:
		return
	_ust("sprawdza")
	http.download_file = ""
	http.timeout = 15.0
	if http.request(baza + "wersja_godot.json?t=%d" % int(Time.get_unix_time_from_system())) != OK:
		_ust("" if cicho else "blad", "Nie udało się połączyć z GitHubem.")
		return
	var r: Array = await http.request_completed
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else null
	if not j is Dictionary or not j.has("kod") or not j.has("sha256"):
		_ust("" if cicho else "blad", "Nie udało się sprawdzić wersji. Zobacz, czy telefon ma internet.")
		return
	nowa = j
	if int(j.kod) <= int(moja.kod):
		DirAccess.remove_absolute(PLIK)
		_ust("brak")
	elif FileAccess.file_exists(PLIK) and FileAccess.get_sha256(PLIK) == String(j.sha256):
		_ust("gotowe")
	else:
		_ust("jest")


func pobierz() -> void:
	if stan == "pobiera":
		return
	postep = 0.0
	_ust("pobiera")
	http.download_file = PLIK
	http.timeout = 0.0
	if http.request(baza + "KrewIStal_Godot.apk?v=%d" % int(nowa.kod)) != OK:
		_ust("blad", "Nie udało się zacząć pobierania.")
		return
	var r: Array = await http.request_completed
	http.download_file = ""
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		DirAccess.remove_absolute(PLIK)
		_ust("blad", "Pobieranie przerwane. Spróbuj jeszcze raz.")
		return
	if FileAccess.get_sha256(PLIK) != String(nowa.sha256):
		DirAccess.remove_absolute(PLIK)
		_ust("blad", "Plik jest niepełny albo dopiero się odświeża. Spróbuj za kilka minut.")
		return
	_ust("gotowe")
	instaluj()


func instaluj() -> void:
	if test:
		return
	if OS.shell_open(ProjectSettings.globalize_path(PLIK)) != OK:
		przegladarka()


func przegladarka() -> void:
	OS.shell_open("https://github.com/Sajmon12235/Krew-i-stal/raw/godot-test/KrewIStal_Godot.apk")


func _process(_dt: float) -> void:
	if stan == "pobiera":
		var c := http.get_body_size()
		if c <= 0:
			c = int(nowa.get("bajty", 0))
		postep = float(http.get_downloaded_bytes()) / c if c > 0 else 0.0
