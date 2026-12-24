extends SceneTree
## Focused oven tests. Simulated time, no player files.
const Sim := preload("res://scripts/sim.gd")
const Save := preload("res://scripts/save.gd")
const B := preload("res://scripts/balance.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_unlock()
	_purchase()
	_timings()
	_disk()
	_accounting()
	print("PHASE 4 LOGIC: %d / %d passed" % [checks - failures, checks])
	quit(int(failures > 0))


func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)


static func fixture() -> Sim:
	var sim := Sim.new()
	sim.s.day = 10
	sim.s.cash = 500
	sim.s.stock = {"flour": 0, "yeast": 0, "sesame": 0, "butter": 0}
	sim.s.sold = {"loaf": 80, "simit": 40}
	sim.s.unlocked = true
	sim.s.tutorial = 5
	sim.s.profile = "balanced"
	sim.s.menu.simit = true
	sim.s.bulk = Sim.offer(sim.s.day)
	sim.s.profile_seen = true
	sim.s.cashier_seen = true
	sim.s.bulk_seen = true
	sim.s.oven_seen = true
	return sim


static func finish(sim: Sim) -> void:
	while not sim.s.job.is_empty() and sim.s.phase != "report":
		sim.step(sim.s.job.left)


static func _tray(sim: Sim, recipe: String, earliest := 0.0) -> void:
	for action in ["buy", "prepare", "bake"]:
		if not sim.act(action, recipe):
			push_error("Reference tray rejected: %s %s" % [action, recipe])
			return
		finish(sim)
	# Let walk-in sales clear six display slots before adding the next tray.
	sim.step(maxf(sim.s.oven.left, earliest - (B.SHIFT - sim.s.left)))
	if not sim.act("shelve"):
		push_error("Reference tray rejected at shelf: " + recipe)
		return
	finish(sim)


# Shared with the rendered report test. After setup every change is a normal
# action or an advance of the game clock, including all 18 actual cashier sales.
static func reference_day() -> Sim:
	var sim := fixture()
	sim.act("upgrade_oven")
	sim.act("accept_bulk")
	_tray(sim, "pogaca")
	sim.act("deliver_bulk")
	_tray(sim, "loaf")
	_tray(sim, "simit")
	sim.act("cashier")
	sim.act("open")
	_tray(sim, "loaf", 63.0)
	_tray(sim, "simit", 135.0)
	sim.step(sim.s.left)
	return sim


func _accounting() -> void:
	print("Fast accounting reference, simulated clock from empty pantry and empty 12-slot shelf")
	var sim := reference_day()
	var s := sim.s
	var d: Dictionary = s.daily
	check(s.phase == "report" and is_equal_approx(B.SHIFT - s.left, 206.0), "Early close after 18 customers")
	check(s.oven_upgraded and not s.upgraded and d.investment == 240 and sim.capacity() == 12, "One oven only")
	check(d.loaf == 9 and d.simit == 9 and d.bulk_qty == 6 and d.bulk_revenue == 66, "9 + 9 + 6 items")
	check(s.sold == {"loaf": 89, "simit": 49} and s.arrived == 18, "Only normal sales advanced")
	check(d.revenue == 210 and d.purchases == 114 and d.cost == 93, "Sales, purchases and cost of goods")
	check(sim.paid_expense() == 12 and d.wages == 18 and d.labor == 0, "Daily expenses and cashier")
	check(s.cash == 326 and s.cash - 500 == -174 and sim.profit() == 87, "Investment affects cash once")
	check(s.shelf == {"loaf": 3, "simit": 3, "pogaca": 0} and d.purchases - d.cost == 21, "Ending inventory")
	print("Day %d | start 500 | closing %d | cash change %d | profit %d | shift %.2f active seconds" %
		[s.day, s.cash, s.cash - 500, sim.profit(), B.SHIFT - s.left])
	print("Ledger ", d, " | shelf ", s.shelf, " | carry value ", d.purchases - d.cost)
	check(sim.act("next") and s.oven_upgraded and s.oven_seen and s.daily.investment == 0
		and s.cash == 326 and s.shelf.loaf == 3 and s.shelf.simit == 3, "Carry stock and ownership only")
	check(not sim.act("upgrade_oven") and s.cash == 326, "No repurchase on later day")


func _unlock() -> void:
	print("Access depends exclusively on normal sales")
	var first := Sim.new()
	check(not first.oven_unlocked() and first.reason("upgrade_oven") == "locked"
		and first.s.tutorial == 0 and not first.s.oven_seen, "No first-day offer")
	for cashier in [false, true]:
		var sim := fixture()
		sim.s.sold.loaf -= 1
		sim.s.oven_seen = false
		sim.s.shelf.pogaca = 6
		check(sim.act("accept_bulk") and sim.act("deliver_bulk") and sim.s.cash == 566, "Bulk delivery")
		check(not sim.oven_unlocked() and not sim.act("upgrade_oven") and sim.s.cash == 566, "Still locked at 119")
		sim.s.shelf.loaf = 1
		if cashier: sim.act("cashier")
		sim.act("open")
		if not cashier: sim.act("sell")
		sim.step(3)
		check(sim.s.sold.loaf == 80 and sim.oven_unlocked() and not sim.s.oven_upgraded, "120 unlocks access only")
		_reject(sim, "not_prep")
		sim.step(B.SHIFT)
		_reject(sim, "closed")
		check(sim.act("next") and sim.act("upgrade_oven"), "Available on next prep")


func _reject(sim: Sim, reason: String) -> void:
	var before := sim.snapshot()
	check(sim.reason("upgrade_oven") == reason and not sim.act("upgrade_oven") and sim.s == before,
		"Blocked without side effects: " + reason)


func _purchase() -> void:
	print("Idle, walking, carrying, baking, cooked, active bench and one-time payment")
	var sim := fixture()
	sim.s.cash = 239
	_reject(sim, "money")
	sim.s.cash = 240
	var states := []
	var events := []
	sim.changed.connect(func(): states.append(true))
	sim.event.connect(func(message: String): events.append(message))
	check(sim.act("upgrade_oven") and sim.s.oven_upgraded and sim.s.cash == 0 and sim.s.daily.investment == 240,
		"Exact 240 accepted")
	_reject(sim, "oven_owned")
	check(states.size() == 1 and events == ["oven_upgraded"] and sim.s.job.is_empty(),
		"One publish, no automatic job")
	check(sim.profit() == 0 and sim.can_rescue() and sim.act("rescue") and sim.act("prepare"),
		"Zero cash can take customer-supplied contract")
	finish(sim)
	sim.act("bake")
	finish(sim)
	check(sim.s.oven.left == 18, "Contract tray uses same oven")
	sim.step(18)
	sim.act("shelve")
	finish(sim)
	check(sim.s.cash == 24 and sim.s.daily.labor == 24 and sim.s.sold.loaf == 80 and sim.s.sold.simit == 40,
		"Recovery does not affect normal counters")
	sim = fixture()
	sim.s.cash = 240
	sim.s.stock = B.INITIAL_STOCK.duplicate()
	check(sim.act("upgrade_oven") and sim.s.cash == 0 and not sim.can_rescue() and sim.act("prepare"),
		"Stock usable at zero cash")
	sim = fixture()
	sim.s.stock = B.INITIAL_STOCK.duplicate()
	sim.act("prepare")
	sim.step(4)
	var task: Dictionary = sim.s.job.duplicate()
	check(sim.act("upgrade_oven") and sim.s.job == task and sim.s.bench.left > 0, "Kneading uninterrupted")
	finish(sim)
	sim = fixture()
	sim.s.bench = {"recipe": "loaf", "left": 0.0, "rescue": false}
	sim.act("bake")
	check(sim.s.job.stage == "walk", "Walking to load")
	_reject(sim, "oven_busy")
	sim.step(sim.s.job.left)
	check(sim.s.job.stage == "carry", "Carrying to oven")
	_reject(sim, "oven_busy")
	finish(sim)
	_reject(sim, "oven_busy")
	sim.step(24)
	_reject(sim, "oven_busy")
	sim.act("buy")
	finish(sim)
	sim.act("shelve")
	check(sim.s.job.stage == "walk", "Walking to unload")
	_reject(sim, "oven_busy")
	sim.step(sim.s.job.left)
	check(sim.s.job.stage == "carry", "Carrying to shelf")
	_reject(sim, "oven_busy")
	finish(sim)
	check(sim.act("upgrade_oven") and sim.s.shelf.loaf == 6, "Upgrade after unloading")
	for oven_first in [true, false]:
		sim = fixture()
		if oven_first: sim.act("upgrade_oven")
		sim.act("upgrade")
		if not oven_first: sim.act("upgrade_oven")
		finish(sim)
		check(sim.capacity() == 18 and sim.s.oven_upgraded and sim.s.cash == 100 and sim.s.daily.investment == 400
			and sim.profit() == 0 and sim.s.daily.cost == 0, "Both investment orders accumulate")
		print("Shelf + oven | oven first ", oven_first, " | total ", sim.s.daily.investment, " | cash ", sim.s.cash)


func _timings() -> void:
	print("Per-recipe timings and costs, including dough made before purchase")
	var table := {"loaf": [12, 24, 18, 18], "simit": [16, 30, 24, 24], "pogaca": [22, 36, 30, 30]}
	check(B.RECIPES.loaf.price == 7 and B.RECIPES.simit.price == 9 and B.BULK_PRICE == 66, "Price list")
	for key in table:
		var row: Array = table[key]
		for upgraded in [false, true]:
			var sim := fixture()
			if key == "pogaca": sim.act("accept_bulk")
			sim.act("buy", key)
			finish(sim)
			sim.act("prepare", key)
			check(sim.s.bench.left == row[0] and sim.s.daily.purchases == row[3], "Prep and cost " + key)
			finish(sim)
			if upgraded: sim.act("upgrade_oven")
			check(sim.s.oven.is_empty() and sim.s.job.is_empty() and sim.s.bench.recipe == key,
				"Ready dough waits for manual loading")
			sim.act("bake")
			finish(sim)
			var expected: int = row[2] if upgraded else row[1]
			check(B.bake_time(key, upgraded) == expected and sim.s.oven.left == expected, "Preview and start " + key)
			sim.step(expected - 0.25)
			check(not sim.act("shelve") and not sim.act("bake") and sim.s.oven.left == 0.25, "One busy oven")
			sim.step(0.25)
			check(sim.act("shelve"), "Ready on time")
			finish(sim)
			check(sim.s.shelf[key] == 6 and sim.shelf_count() == 6 and sim.capacity() == 12, "Tray and shelf unchanged")
		print(key, " | prep ", row[0], " | standard ", row[1], " | upgraded ", row[2], " | tray cost ", row[3])


func _legacy(sim: Sim) -> Dictionary:
	var data := sim.snapshot()
	data.erase("oven_seen")
	data.erase("oven_upgraded")
	return data


func _disk() -> void:
	print("Isolated v3 active save, v3 report, v4 reload and recovery")
	var sim := fixture()
	sim.s.oven_seen = false
	sim.s.shelf.loaf = 6
	sim.act("upgrade")
	finish(sim)
	sim.act("accept_bulk")
	sim.act("buy", "loaf")
	finish(sim)
	sim.act("prepare", "loaf")
	finish(sim)
	sim.act("bake")
	finish(sim)
	sim.act("cashier")
	sim.act("open")
	sim.step(0.75)
	var stem := "test_oven_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := Save.new(stem)
	var body := JSON.stringify({"version": 3, "sim": _legacy(sim),
		"settings": {"lang": "en", "sound": false}}, "", true, true)
	var envelope := JSON.stringify({"body": body, "digest": body.sha256_text()})
	var file := FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string(envelope)
	file.close()
	var restored := Sim.new()
	store.load_game(restored)
	check(store.previous_ok and store.settings.lang == "en" and not store.settings.sound, "Older settings")
	check(restored.s == sim.s and restored.oven_unlocked() and not restored.s.oven_upgraded,
		"All existing v3 fields unchanged, no automatic charge")
	check(restored.s.oven.left == 23.25 and restored.s.service.left == 1.25 and restored.s.daily.investment == 160,
		"Keep active standard oven, service, shelf investment")
	_reject(restored, "not_prep")
	restored.step(1.25)
	check(restored.s.oven.left == 22 and restored.s.daily.loaf == 1 and restored.s.daily.wages == 18,
		"Continue without restarting timers")
	restored.step(B.SHIFT)
	var report := Sim.new()
	check(report.restore(_legacy(restored), 3) and report.s == restored.s and report.s.daily.investment == 160,
		"Legacy report investment counted once")
	restored.act("next")
	_reject(restored, "oven_busy")
	restored.act("shelve")
	finish(restored)
	check(restored.act("upgrade_oven") and restored.s.daily.investment == 240, "Upgrade after inherited tray")
	restored.s.oven_seen = true
	restored.act("buy")
	finish(restored)
	restored.act("prepare")
	finish(restored)
	restored.act("bake")
	finish(restored)
	restored.step(4.25)
	check(store.save(restored) and FileAccess.get_file_as_string(store.path + ".bak") == envelope,
		"Original v3 envelope remains backup")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.path))
	check(JSON.parse_string(saved.body).version == 4, "New schema")
	var loaded := Sim.new()
	store.load_game(loaded)
	check(loaded.s == restored.s and loaded.s.oven_upgraded and loaded.s.oven_seen and loaded.s.oven.left == 13.75,
		"Owned oven, seen introduction and remaining bake time")
	_reject(loaded, "oven_owned")
	var bad := loaded.snapshot()
	bad.oven_upgraded = "invalid"
	check(not loaded.restore(bad) and loaded.s == restored.s, "Reject malformed ownership")
	bad = loaded.snapshot()
	bad.oven.left = 24
	check(not loaded.restore(bad) and loaded.s == restored.s, "Reject contradictory upgraded time")
	loaded.step(13.75)
	check(loaded.s.oven.left == 0 and loaded.act("shelve"), "Finish remaining time only")
	check(store.save(loaded), "Rotate valid generations")
	file = FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	var fallback := Save.new(stem)
	var from_backup := Sim.new()
	fallback.load_game(from_backup)
	check(fallback.status == "restored" and from_backup.s == restored.s and not from_backup.act("upgrade_oven")
		and FileAccess.get_file_as_string(store.path) == "{}", "Preserved damaged primary, owned backup")
	for suffix in ["", ".bak", ".tmp", ".writing"]:
		var path: String = store.path + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
