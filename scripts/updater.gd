extends Node
## v2.2 auto-update (autoload "Updater").
## Reads version.json from the "updates" branch of the public GitHub repo.
## PC: downloads the exe in parts, checks sha256, writes Valdrith-<ver>.exe next to the
## running one, starts it and quits. Android: opens the APK link; the system asks to install.

const DEFAULT_BASE := "https://raw.githubusercontent.com/kleimanntom-afk/valdrith/updates/"
const CODE := 24
const NAME := "2.2.0"

signal changed

var info := {}
## idle, checking, none, available, downloading, ready, error
var state := "idle"
var progress := 0.0
var message := ""
var _http: HTTPRequest
var _parts: Array = []
var _part_i := 0
var _out: FileAccess
var _out_path := ""
var BASE := DEFAULT_BASE
var _dir_override := ""
var _no_launch := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.timeout = 60.0
	add_child(_http)
	_http.request_completed.connect(_on_done)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--update-base="):
			BASE = a.substr(14)
		elif a.begins_with("--update-dir="):
			_dir_override = a.substr(13)
		elif a == "--update-nolaunch":
			_no_launch = true


func available() -> bool:
	return state in ["available", "downloading", "ready"]


func check() -> void:
	if state in ["checking", "downloading"]:
		return
	state = "checking"
	_http.download_file = ""
	var err := _http.request(BASE + "version.json?t=%d" % Time.get_unix_time_from_system())
	if err != OK:
		_fail("Keine Verbindung zum Update-Server.")


func _fail(m: String) -> void:
	state = "error"
	message = m
	if _out:
		_out.close()
		_out = null
	changed.emit()


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if state == "checking":
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			state = "none"
			message = "Update-Prüfung fehlgeschlagen (%d)." % code
			changed.emit()
			return
		var j = JSON.parse_string(body.get_string_from_utf8())
		if typeof(j) != TYPE_DICTIONARY:
			state = "none"
			changed.emit()
			return
		info = j
		state = "available" if int(info.get("code", 0)) > CODE else "none"
		message = "Neue Version %s verfügbar!" % str(info.get("name", "")) if state == "available" else "Du hast die neueste Version (%s)." % NAME
		changed.emit()
		return
	if state == "downloading":
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			_fail("Download abgebrochen (Teil %d, Fehler %d). Versuch es später noch einmal." % [_part_i + 1, code])
			return
		_out.store_buffer(body)
		_part_i += 1
		progress = float(_part_i) / float(_parts.size())
		changed.emit()
		if _part_i < _parts.size():
			_next_part()
		else:
			_out.close()
			_out = null
			var want := str(info["win"].get("sha256", ""))
			if want != "" and FileAccess.get_sha256(_out_path) != want:
				_fail("Die heruntergeladene Datei ist beschädigt. Bitte erneut versuchen.")
				return
			state = "ready"
			message = "Update geladen. Valdrith startet neu …"
			changed.emit()
			await get_tree().create_timer(1.2).timeout
			_launch()


## Start the update for this platform.
func install() -> void:
	if not available() or state == "downloading":
		return
	if OS.get_name() == "Android":
		OS.shell_open(BASE + str(info["apk"]["file"]))
		message = "Der Download läuft im Browser. Danach die Datei antippen und „Installieren“ wählen."
		changed.emit()
		return
	if not info.has("win"):
		_fail("Für dieses System gibt es kein automatisches Update.")
		return
	_parts = info["win"]["parts"]
	_part_i = 0
	var dir := OS.get_executable_path().get_base_dir() if _dir_override == "" else _dir_override
	_out_path = dir.path_join("Valdrith-%s.exe" % str(info.get("name", "neu")).trim_suffix(".0"))
	if _out_path == OS.get_executable_path():
		_out_path = dir.path_join("Valdrith-%s-neu.exe" % str(info.get("name", "neu")))
	_out = FileAccess.open(_out_path, FileAccess.WRITE)
	if _out == null:
		_fail("Kann nicht in den Spielordner schreiben (%s)." % dir)
		return
	state = "downloading"
	progress = 0.0
	message = "Lade Version %s …" % str(info.get("name", ""))
	changed.emit()
	_next_part()


func _next_part() -> void:
	var err := _http.request(BASE + str(_parts[_part_i]))
	if err != OK:
		_fail("Download konnte nicht starten.")


func _launch() -> void:
	if _no_launch:
		state = "launched"
		changed.emit()
		return
	Game.save_game()
	var pid := OS.create_process(_out_path, [])
	if pid <= 0:
		_fail("Neue Version liegt bereit: %s. Bitte von Hand starten." % _out_path.get_file())
		return
	get_tree().quit()
