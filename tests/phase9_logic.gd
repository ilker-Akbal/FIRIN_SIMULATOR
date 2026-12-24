extends SceneTree
## Paid looks and save compatibility. Only a uniquely named test save is written.
const Sim := preload("res://scripts/sim.gd")
const Save := preload("res://scripts/save.gd")
const Prior := preload("res://tests/phase5_logic.gd")
var errors := 0


func check(ok: bool, note: String) -> void:
	if not ok:
		errors += 1
		push_error(note)


func fixture() -> Sim:
	var sim := Prior.fixture(false)
	sim.s.sold.pogaca = 30
	sim.s.busy_unlocked = true
	sim.s.busy_seen = true
	sim.s.oven_upgraded = false
	return sim


func reject(sim: Sim, action: String, id: String) -> void:
	var before := sim.snapshot()
	check(not sim.act(action, id) and sim.s == before, "Reject %s/%s without side effects" % [action, id])


func purchase() -> void:
	var sim := fixture()
	var s := sim.s
	check(s.look == "sunshine" and s.owned_looks == ["sunshine"] and not s.look_seen, "Free default")
	s.busy_unlocked = false
	s.busy_seen = false
	reject(sim, "buy_look", "sage") # Having 180 sales alone does not unlock preparation.
	s.busy_unlocked = true
	reject(sim, "buy_look", "Sage")
	reject(sim, "buy_look", "sunshine")
	reject(sim, "use_look", "blue_tile")
	var changes := []
	sim.changed.connect(func(): changes.append(true))
	s.cash = 239
	reject(sim, "buy_look", "sage")
	s.cash = 240
	check(sim.act("buy_look", "sage") and s.cash == 0 and s.daily.investment == 240
		and s.look == "sage" and s.owned_looks.count("sage") == 1, "Exact funds and automatic use")
	reject(sim, "buy_look", "sage")
	check(changes.size() == 1, "One economic commit for two taps")
	check(sim.act("use_look", "sunshine") and sim.act("use_look", "sage") and s.look == "sage"
		and s.cash == 0 and s.daily.investment == 240, "Free changes even without cash")
	print("239 rejected | 240 -> ", s.cash, " | paid once | owned ", s.owned_looks)


func accounting() -> void:
	var sim := fixture()
	var s := sim.s
	s.cash = 1200
	s.shelf.loaf = 1
	s.shelf.pogaca = 6
	sim.act("accept_bulk")
	sim.act("deliver_bulk")
	sim.act("upgrade")
	Prior.finish(sim)
	check(sim.act("buy_look", "sage") and s.daily.investment == 400, "Shelf plus Sage")
	reject(sim, "buy_look", "sage") # Enough cash for a duplicate.
	sim.act("upgrade_oven")
	sim.act("buy")
	Prior.finish(sim)
	sim.act("prepare")
	sim.step(4)
	sim.toggle_speed()
	var before := sim.snapshot()
	var work: Dictionary = s.job
	var forecast := sim.estimated_profit()
	check(sim.act("buy_look", "blue_tile") and s.look == "blue_tile"
		and s.owned_looks.size() == 3 and s.owned_looks.has("sage"), "Second independent look")
	reject(sim, "buy_look", "blue_tile")
	before.daily.investment += 240
	before.cash -= 240
	before.look = "blue_tile"
	before.owned_looks.append("blue_tile")
	check(s == before and is_same(work, s.job) and s.job.stage == "work" and sim.speed == 2,
		"Only ownership, selection, cash and investment change during production")
	check(s.daily.investment == 880 and sim.profit() == 36 and s.daily.revenue == 66
		and s.daily.cost == 30 and sim.estimated_profit() == forecast, "Investment outside operating profit")
	print("Shelf + Sage 400 | with oven and Blue Tile ", s.daily.investment,
		" | revenue ", s.daily.revenue, " | cost ", s.daily.cost, " | profit ", sim.profit())
	Prior.finish(sim)
	sim.act("bake")
	sim.step(0.25)
	var carry: Dictionary = s.job.duplicate()
	check(sim.act("use_look", "sage") and s.job == carry and s.job.stage == "carry", "Carry uninterrupted")
	Prior.finish(sim)
	check(s.oven.left == 18 and sim.act("open"), "Oven duration and opening unchanged")
	reject(sim, "use_look", "sunshine")
	sim.step(s.left)
	reject(sim, "use_look", "blue_tile")
	check(sim.act("next") and s.daily.investment == 0 and s.look == "sage" and s.owned_looks.size() == 3
		and sim.act("use_look", "blue_tile") and s.daily.investment == 0, "Ownership carries, investment resets")


func version6(sim: Sim) -> Dictionary:
	var data := sim.snapshot()
	for key in ["owned_looks", "look", "look_seen"]: data.erase(key)
	return data


func legacy() -> void:
	var early := Sim.new()
	early.s.day = 2
	early.s.shelf.loaf = 1
	early.act("open")
	early.step(1.5)
	var old := version6(early)
	for version in [5, 4, 3, 2, 1]:
		match version:
			5:
				for key in ["busy_unlocked", "busy_seen", "busy_day", "interval"]: old.erase(key)
				old.daily.erase("promotion")
			4:
				for key in ["pastry_unlocked", "pastry_seen"]: old.erase(key)
				for key in ["menu", "sold", "daily"]: old[key].erase("pogaca")
			3:
				for key in ["oven_upgraded", "oven_seen"]: old.erase(key)
			2:
				for key in ["bulk", "bulk_seen"]: old.erase(key)
				old.shelf.erase("pogaca")
				old.stock.erase("butter")
				for key in ["bulk_cost", "bulk_qty", "bulk_revenue"]: old.daily.erase(key)
			1:
				for key in ["cashier", "cashier_seen", "profile", "profile_seen", "plan", "service"]:
					old.erase(key)
				old.daily.erase("wages")
		var restored := Sim.new()
		check(restored.restore(old, version) and restored.s == early.s, "Free Sunshine only, v%d" % version)
	print("Schemas 1-5 | day two shift preserved, no purchase")


func disk() -> void:
	var sim := fixture()
	sim.s.cash = 1200
	sim.s.shelf.loaf = 2
	for action in ["upgrade", "upgrade_oven", "accept_bulk", "cashier", "busy_day"]:
		sim.act(action)
		Prior.finish(sim)
	for action in ["buy", "prepare", "bake"]:
		sim.act(action, "pogaca")
		Prior.finish(sim)
	var loaded := Sim.new()
	check(loaded.restore(version6(sim), 6) and loaded.s == sim.s and loaded.reason("buy_look", "sage") == "",
		"Eligible v6 preparation retains access, baking and ledger")
	sim.act("open")
	sim.step(0.75)
	var name := "test_looks_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := Save.new(name)
	var body := JSON.stringify({"version":6, "sim":version6(sim), "settings":{"lang":"en", "sound":false}}, "", true, true)
	var envelope := JSON.stringify({"body":body, "digest":body.sha256_text()})
	var file := FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string(envelope)
	file.close()
	store.load_game(loaded)
	check(store.previous_ok and store.settings.lang == "en" and not store.settings.sound and loaded.s == sim.s
		and loaded.s.service.left == 1.25 and loaded.s.oven.left == 29.25 and loaded.s.daily.investment == 400,
		"Busy v6 shift, service, cafe, oven and settings unchanged")
	reject(loaded, "buy_look", "blue_tile")
	check(store.save(loaded) and FileAccess.get_file_as_string(store.path + ".bak") == envelope,
		"Original v6 retained after migration")
	loaded.step(loaded.s.left)
	loaded.act("next")
	loaded.s.look_seen = true
	loaded.toggle_speed()
	check(loaded.act("buy_look", "sage") and store.save(loaded) and loaded.speed == 2, "Save active selection")
	var paid := loaded.snapshot()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.path))
	var stored: Dictionary = JSON.parse_string(saved.body)
	check(stored.version == 7 and stored.sim.look == "sage" and "preview" not in saved.body,
		"Only the applied look is serialized")
	store.load_game(loaded)
	check(loaded.speed == 1 and loaded.s == paid,
		"v7 load at 1x with no repeated purchase or intro")
	for id in ["unknown", "blue_tile"]:
		var invalid := paid.duplicate(true)
		invalid.owned_looks = ["unknown", "sage", "sage"]
		invalid.look = id
		var expected := paid.duplicate(true)
		expected.look = "sunshine"
		check(loaded.restore(invalid) and loaded.s == expected, "Local fallback for " + id)
	var corrupt := paid.duplicate(true)
	corrupt.cash = -1
	check(not loaded.restore(corrupt), "No weaker validation outside look fields")
	check(store.save(loaded), "Rotate valid paid selection to backup")
	file = FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	var fallback := Save.new(name)
	var recovered := Sim.new()
	fallback.load_game(recovered)
	check(fallback.status == "restored" and recovered.s == paid and FileAccess.get_file_as_string(store.path) == "{}",
		"Backup restores paid look and leaves damaged file intact")
	print("v6 -> v7 | oven 29.25 | service 1.25 | investment 400 | v7 reload and fallback ", recovered.s.look)
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(store.path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path + suffix))


func _initialize() -> void:
	purchase()
	accounting()
	legacy()
	disk()
	print("LOOKS: ", "PASS" if errors == 0 else "FAIL")
	quit(int(errors > 0))
