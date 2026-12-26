extends RefCounted
## İki kuşaklık yerel kayıt. Yüklenemeyen bir dosya her zaman saklanır.
const Sim = preload("res://scripts/sim.gd")
const VERSION = Sim.VERSION
var path: String
var status := ""
var blocked := false
var previous_ok := false
var settings := {"lang":"tr", "sound":true}

func _init(name := "bakery"):
	path = "user://" + name + ".json"

func _read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var raw := FileAccess.get_file_as_string(file_path)
	# A partial write is recoverable. Check the parse result before trying
	# the next generation, without emitting an engine error on startup.
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return {}
	var envelope = parser.data
	if not envelope is Dictionary or not envelope.get("body") is String:
		return {}
	if envelope.body.sha256_text() != envelope.get("digest"):
		return {}
	if parser.parse(envelope.body) != OK:
		return {}
	var data = parser.data
	if not data is Dictionary or typeof(data.get("version")) not in [TYPE_INT, TYPE_FLOAT]:
		return {}
	if data.version != int(data.version):
		return {}
	if not data.get("sim") is Dictionary or not data.get("settings") is Dictionary:
		return {}
	if not data.settings.get("sound") is bool or not data.settings.get("lang") in ["tr","en"]:
		return {}
	var verified := Sim.new()
	if not verified.restore(data.sim, int(data.version)):
		return {}
	data.sim = verified.snapshot()
	return data

func load_game(sim) -> void:
	var found := false
	for name in [path, path + ".tmp", path + ".bak"]:
		if not FileAccess.file_exists(name):
			continue
		found = true
		var data := _read(name)
		if not data.is_empty() and sim.restore(data.sim):
			settings = data.settings.duplicate()
			previous_ok = name == path
			if not previous_ok:
				status = "restored"
			return
	if found:
		status = "damaged"
		blocked = true

func _move(src: String, dst: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path(dst)) == OK

func _preserve(name: String) -> bool:
	if not FileAccess.file_exists(name):
		return true
	var suffix := str(Time.get_unix_time_from_system()).replace(".", "_")
	return _move(name, name + ".old-" + suffix)

func save(sim) -> bool:
	if blocked:
		return false
	var body := JSON.stringify({"version":VERSION, "sim":sim.snapshot(), "settings":settings}, "", true, true)
	var temp := path + ".tmp"
	# Write and verify separately, keeping any recoverable temp until commit.
	var staging := path + ".writing"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"body":body, "digest":body.sha256_text()}))
	file.flush()
	file.close()
	if _read(staging).is_empty():
		return false
	if not _preserve(temp) or not _move(staging, temp):
		return false
	if FileAccess.file_exists(path):
		if previous_ok and not _read(path).is_empty():
			if not _move(path, path + ".bak"):
				return false
		elif not _preserve(path):
			return false
	if not _move(temp, path):
		return false
	previous_ok = true
	return true
