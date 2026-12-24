extends SceneTree
## Focused checks for the café order, with isolated test files only.
const Sim := preload("res://scripts/sim.gd")
const Save := preload("res://scripts/save.gd")
const B := preload("res://scripts/balance.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_unlocks()
	_production()
	_service()
	_closing()
	_recovery()
	_disk()
	print("PHASE 3 LOGIC: %d / %d passed" % [checks - failures, checks])
	quit(int(failures > 0))


func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)


func fixture() -> Sim:
	var sim := Sim.new()
	sim.s.day = 9
	sim.s.cash = 208
	sim.s.stock = {"flour": 0, "yeast": 0, "sesame": 0, "butter": 0}
	sim.s.sold = {"loaf": 63, "simit": 27}
	sim.s.unlocked = true
	sim.s.tutorial = 5
	sim.s.profile = "balanced"
	sim.s.menu.simit = true
	sim.s.bulk = Sim.offer(9)
	return sim


func reload_state(sim: Sim) -> void:
	var before := sim.snapshot()
	var body := JSON.stringify(before, "", true, true)
	check(sim.restore(JSON.parse_string(body)) and sim.s == before, "JSON round trip")


func finish(sim: Sim) -> void:
	while not sim.s.job.is_empty():
		sim.step(sim.s.job.left)


func _production() -> void:
	print("Ingredients, timing, capacity and single tray")
	var sim := fixture()
	check(not sim.act("prepare", "pogaca") and sim.reason("prepare", "pogaca") == "bulk_required", "Requires order")
	check(sim.act("accept_bulk") and not sim.act("accept_bulk") and sim.s.cash == 208, "One free acceptance")
	reload_state(sim)
	check(sim.price("pogaca") == 30 and sim.act("buy", "pogaca") and not sim.act("buy", "pogaca"), "Buy tray once")
	finish(sim)
	check(sim.s.stock == {"flour": 1, "yeast": 1, "sesame": 0, "butter": 1}, "One butter portion, no sesame")
	check(sim.s.cash == 178 and sim.s.daily.purchases == 30 and sim.act("prepare", "pogaca"), "Commit tray")
	check(not sim.act("prepare", "pogaca") and sim.s.bench.left == 22 and sim.pastry_in_production() == 6, "One batch only")
	check(sim.s.stock == {"flour": 0, "yeast": 0, "sesame": 0, "butter": 0}, "One deduction only")
	reload_state(sim)
	finish(sim)
	check(sim.act("bake") and sim.pastry_in_production() == 6, "Count carried tray only once")
	finish(sim)
	check(sim.s.oven.left == 36 and sim.reason("prepare", "pogaca") == "bulk_preparing", "Baking blocks duplicate")
	sim.step(36)
	sim.s.shelf.loaf = 7
	check(sim.reason("shelve") == "shelf_full", "Physical capacity")
	sim.s.shelf.loaf = 6
	check(sim.act("shelve") and sim.pastry_in_production() == 6, "Shelf transfer")
	finish(sim)
	check(sim.shelf_count() == 12 and sim.s.shelf.pogaca == 6 and sim.pastry_in_production() == 0, "One stocked tray")
	check(sim.reason("prepare", "pogaca") == "bulk_ready", "Ready blocks duplicate")
	reload_state(sim)
	check(sim.act("deliver_bulk") and sim.s.daily.cost == 30 and sim.s.daily.revenue == 66 and sim.s.cash == 244, "Single delivery")
	check(sim.act("cashier") and sim.act("open") and sim.s.daily.revenue == 66 and sim.s.daily.cost == 30, "Keep prep revenue")
	reload_state(sim)
	check(not sim.act("deliver_bulk") and sim.s.sold.loaf + sim.s.sold.simit == 90, "No duplicate or progress")


func _unlocks() -> void:
	print("Normal progression, deferred offer and existing menus")
	var day_one := Sim.new()
	check(day_one.s.bulk.is_empty() and not day_one.bulk_unlocked() and not day_one.act("accept_bulk"), "Early days")
	check(not day_one.act("prepare", "pogaca") and not day_one.act("buy", "pogaca"), "No early recipe")
	for cashier in [false, true]:
		var sim := fixture()
		sim.s.sold.loaf = 62
		sim.s.bulk = {}
		sim.s.shelf.loaf = 6
		check(not sim.bulk_unlocked() and not sim.act("accept_bulk"), "Locked at 89")
		if cashier: sim.act("cashier")
		check(sim.act("open"), "Open")
		if not cashier: sim.act("sell")
		sim.step(3)
		check(sim.bulk_unlocked() and sim.s.bulk.is_empty() and not sim.act("accept_bulk"), "90 during shift")
		reload_state(sim)
		sim.step(B.SHIFT)
		check(sim.s.bulk.is_empty() and sim.act("next") and sim.s.bulk == Sim.offer(10), "First next prep")
		check(not sim.s.upgraded and not sim.s.cashier and sim.act("accept_bulk"), "Independent of shelf and cashier")
	var table := {
		"balanced": [[12, 0], [9, 9], [0, 12]],
		"loaf": [[18, 0], [14, 4], [0, 6]],
		"simit": [[6, 0], [4, 14], [0, 18]]
	}
	for profile in table:
		for menu in 3:
			var sim := fixture()
			sim.s.profile = profile
			sim.s.menu = {"loaf": menu != 2, "simit": menu != 0}
			var expected: Array = table[profile][menu]
			var preview := sim.expected_orders()
			var plan := Sim.Customers.preview(sim.s)
			check(sim.act("accept_bulk") and not sim.act("toggle", "pogaca"), "No walk-in pastry")
			check(preview.get("loaf", 0) == expected[0] and preview.get("simit", 0) == expected[1]
				and preview == sim.expected_orders(), "Menu %s %d" % [profile, menu])
			check(sim.estimated_profit() == expected[0] * 4 + expected[1] * 5 - 12, "Forecast normal only")
			sim.s.shelf.loaf = 6
			sim.s.shelf.simit = 6
			check(sim.act("open") and sim.s.plan == plan and sim.s.queue.size() == 1
				and not sim.s.plan.has("pogaca"), "Original sequence and queue")


func _service() -> void:
	print("Cashier, concurrent baking, one payment, unchanged normal order")
	var sim := fixture()
	sim.s.shelf.loaf = 6
	sim.s.shelf.pogaca = 6
	check(sim.act("accept_bulk") and sim.act("cashier") and sim.act("open"), "Paid cashier")
	sim.step(0.75)
	reload_state(sim)
	var before := sim.snapshot()
	check(not sim.act("sell") and sim.act("deliver_bulk", "loaf", 9), "Delivery allowed during service")
	check(sim.s.queue == before.queue and sim.s.service == before.service and sim.s.service.left == 1.25,
		"Order and timer unchanged")
	check(sim.s.shelf.loaf == 6 and sim.s.shelf.pogaca == 0 and sim.s.cash == 256
		and sim.s.daily.wages == 18 and sim.s.daily.bulk_qty == 6 and sim.s.sold == before.sold, "Only bulk was paid")
	check(not sim.act("deliver_bulk") and not sim.act("cancel_bulk") and not sim.act("accept_bulk"), "Terminal order")
	reload_state(sim)
	sim.step(1.25)
	check(sim.s.sold.loaf == 64 and sim.s.shelf.loaf == 5 and sim.s.cash == 263
		and sim.s.daily.revenue == 73 and sim.s.daily.cost == 33, "One normal sale after resume")
	sim = fixture()
	sim.s.shelf.loaf = 6
	sim.act("accept_bulk")
	sim.act("buy", "pogaca")
	finish(sim)
	sim.act("cashier")
	sim.act("open")
	check(sim.act("prepare", "pogaca"), "Baker can make pastry during checkout")
	sim.step(2)
	check(sim.s.daily.loaf == 1 and sim.s.job.recipe == "pogaca" and sim.pastry_in_production() == 6,
		"Cashier completes while preparing pastry")


func _closing() -> void:
	print("Early close, deadline, stale cards, stock and production carry")
	for action in ["deliver_bulk", "cancel_bulk", "skip", "timeout"]:
		var sim := fixture()
		sim.s.profile = "simit"
		sim.s.menu.simit = false
		sim.s.shelf.loaf = 6
		sim.s.shelf.pogaca = 6
		if action != "skip":
			sim.act("accept_bulk")
		sim.act("cashier")
		sim.act("open")
		check(not sim.act("accept_bulk"), "No acceptance after opening")
		sim.step(62)
		check(sim.s.daily.loaf == 6 and sim.normal_complete() and sim.s.queue.is_empty(), "Normal sales complete")
		if action == "skip":
			check(sim.s.phase == "report" and sim.s.bulk.status == "offered", "Offer alone never delays early closing")
			continue
		check(sim.s.phase == "open" and sim.s.left == 178 and sim.bulk_pending(), "Accepted order defers early close")
		reload_state(sim)
		if action == "timeout":
			sim.step(178)
			check(sim.s.bulk.status == "expired" and sim.s.left == 0, "240 s hard limit")
		else:
			check(sim.act(action) and sim.s.left == 178, "Immediate close on " + action)
		var delivered: bool = action == "deliver_bulk"
		check(sim.s.phase == "report" and sim.s.cash == (286 if delivered else 220) and sim.s.daily.expenses == 12,
			"One charge, no penalty")
		check(sim.s.shelf.pogaca == (0 if delivered else 6) and sim.profit() == (30 if delivered else -6),
			"Stock and profit")
		reload_state(sim)
		check(not sim.act("deliver_bulk"), "No late payment")
		sim.act("next")
		check(sim.s.bulk == Sim.offer(10) and sim.s.daily == Sim.LEDGER, "Single fresh offer")
		if not delivered:
			check(sim.act("accept_bulk") and not sim.act("deliver_bulk", "loaf", 9)
				and sim.act("deliver_bulk", "loaf", 10), "Carried pastry and stale card rejection")
	var sim := fixture()
	sim.s.shelf.loaf = 1
	sim.act("accept_bulk")
	sim.act("buy", "pogaca")
	finish(sim)
	sim.act("open")
	sim.step(234)
	sim.act("prepare", "pogaca")
	sim.step(6)
	check(sim.s.phase == "report" and sim.s.bulk.status == "expired" and sim.s.bench.left > 0, "Expire in production")
	var bench: Dictionary = sim.s.bench.duplicate()
	reload_state(sim)
	sim.act("next")
	check(sim.s.bulk.status == "offered" and sim.s.bench == bench and sim.act("accept_bulk"), "Carry work only")
	finish(sim)
	check(sim.reason("prepare", "pogaca") == "bulk_preparing" and sim.act("bake"), "No second batch")
	finish(sim)
	sim.step(36)
	sim.act("shelve")
	finish(sim)
	check(sim.act("deliver_bulk") and sim.s.daily.purchases == 0 and sim.s.daily.cost == 30, "Cost when sold")


func _recovery() -> void:
	print("Zero cash, cancelled production, customer ingredients")
	var sim := fixture()
	sim.s.cash = 0
	sim.s.shelf.pogaca = 6
	check(not sim.act("open") and sim.act("accept_bulk") and not sim.can_rescue(), "Deliver without opening")
	check(sim.act("deliver_bulk") and sim.s.cash == 66 and sim.act("buy"), "Fund normal production")
	sim = fixture()
	sim.s.cash = 30
	sim.act("accept_bulk")
	sim.act("buy", "pogaca")
	finish(sim)
	check(sim.act("prepare", "pogaca") and sim.s.cash == 0 and sim.act("cancel_bulk"), "Cancel while preparing")
	reload_state(sim)
	check(not sim.act("accept_bulk") and not sim.act("deliver_bulk") and not sim.act("cancel_bulk"), "Cancellation persists")
	finish(sim)
	check(not sim.can_rescue() and sim.act("bake"), "Keep existing dough and continue for free")
	finish(sim)
	sim.step(36)
	check(sim.act("shelve"), "Stock cancelled pastry without cash")
	finish(sim)
	check(sim.s.shelf.pogaca == 6 and sim.s.cash == 0 and sim.can_rescue() and sim.act("rescue"), "Rescue despite unsellable stock")
	check(not sim.act("prepare", "pogaca") and not sim.act("buy", "pogaca") and sim.act("prepare"), "No customer butter")
	finish(sim)
	sim.act("bake")
	finish(sim)
	sim.step(24)
	sim.act("shelve")
	finish(sim)
	check(sim.s.cash == 24 and sim.s.shelf.pogaca == 6 and sim.s.sold.loaf + sim.s.sold.simit == 90,
		"One rescue fee, no stock loss or normal progress")
	sim = fixture()
	sim.act("accept_bulk")
	sim.act("buy", "pogaca")
	check(sim.act("cancel_bulk") and sim.s.cash == 178 and sim.s.stock.butter == 1, "Cancellation keeps ingredients and no refund")
	reload_state(sim)
	finish(sim)
	check(sim.reason("prepare", "pogaca") == "bulk_closed" and sim.price("pogaca") == 0, "Unspent ingredients saved")


func _write_legacy(store: Save, sim: Sim, version: int) -> String:
	var data := sim.snapshot()
	data.erase("bulk")
	data.erase("bulk_seen")
	data.shelf.erase("pogaca")
	data.stock.erase("butter")
	for key in ["bulk_cost", "bulk_qty", "bulk_revenue"]:
		data.daily.erase(key)
	if version == 1:
		for key in ["cashier", "cashier_seen", "profile", "profile_seen", "plan", "service"]:
			data.erase(key)
		data.daily.erase("wages")
		data.job.erase("id")
	var body := JSON.stringify({"version": version, "settings": {"lang": "en", "sound": false}, "sim": data}, "", true, true)
	var envelope := JSON.stringify({"body": body, "digest": body.sha256_text()})
	var file := FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string(envelope)
	file.close()
	return envelope


func _disk() -> void:
	print("Disk: v1/v2 prep, v2 active service and production, v3 transactions and backup")
	var prefix := "test_cafe_%d_%d_" % [OS.get_process_id(), Time.get_ticks_usec()]
	for version in [1, 2]:
		var store := Save.new(prefix + str(version))
		var old := fixture()
		old.s.upgraded = true
		old.s.shelf.loaf = 4
		old.s.shelf.simit = 8
		old.s.stock.sesame = 1
		if version == 2:
			old.s.profile_seen = true
			old.s.cashier_seen = true
			old.act("cashier")
		var first := _write_legacy(store, old, version)
		var sim := Sim.new()
		store.load_game(sim)
		check(store.previous_ok and store.settings.lang == "en" and not store.settings.sound, "Read old settings")
		check(sim.s.day == 9 and sim.s.cash == old.s.cash and sim.s.unlocked and sim.s.upgraded
			and sim.s.sold == old.s.sold and sim.s.stock == old.s.stock and sim.s.shelf == old.s.shelf, "Old prep state")
		check(sim.s.bulk == Sim.offer(9) and not sim.s.bulk_seen and sim.s.daily == Sim.LEDGER, "One prep offer")
		check(sim.s.cashier == old.s.cashier and sim.s.profile_seen == old.s.profile_seen
			and sim.s.cashier_seen == old.s.cashier_seen, "Keep selection and introductions")
		sim.s.bulk_seen = true
		check(sim.act("accept_bulk") and store.save(sim) and FileAccess.get_file_as_string(store.path + ".bak") == first,
			"Save v3 and preserve previous generation")
		var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.path))
		check(JSON.parse_string(envelope.body).version == 3, "Writes v3")
		var resumed := Sim.new()
		store.load_game(resumed)
		check(resumed.s == sim.s and resumed.s.bulk_seen and not resumed.act("accept_bulk"), "No second acceptance")
		check(resumed.act("cancel_bulk") and store.save(resumed), "Save cancellation")
		store.load_game(sim)
		check(sim.s.bulk.status == "cancelled" and not sim.act("accept_bulk"), "No new offer after reload")
		_clean_test(store)
	var active := fixture()
	active.s.bulk = {}
	active.s.shelf.loaf = 6
	active.s.oven = {"recipe": "simit", "left": 27.0, "rescue": false}
	active.act("cashier")
	active.act("open")
	active.step(0.75)
	var file := Save.new(prefix + "open")
	_write_legacy(file, active, 2)
	var loaded := Sim.new()
	file.load_game(loaded)
	check(file.previous_ok and loaded.s == active.s and loaded.bulk_unlocked() and loaded.s.bulk.is_empty(),
		"v2 frozen plan, queue, oven, paid wage, service preserved and no mid-day offer")
	loaded.step(1.25)
	check(loaded.s.daily.loaf == 1 and loaded.s.daily.wages == 18 and loaded.s.cash == 197, "Resume exactly once")
	loaded.step(B.SHIFT)
	check(loaded.act("next") and loaded.s.bulk == Sim.offer(10), "First offer on following day")
	loaded.s.shelf.loaf = 6
	loaded.s.shelf.pogaca = 6
	loaded.s.bulk_seen = true
	check(loaded.act("accept_bulk") and loaded.act("cashier") and loaded.act("open"), "Start fresh paid shift")
	loaded.step(0.75)
	check(loaded.act("deliver_bulk") and file.save(loaded), "Save active delivery")
	var after := Sim.new()
	file.load_game(after)
	check(after.s == loaded.s and not after.act("deliver_bulk") and after.s.service.get("left") == 1.25,
		"Reload keeps service and paid status")
	var bad := after.snapshot()
	bad.bulk.status = "accepted"
	check(not after.restore(bad) and after.s == loaded.s, "Reject reopened paid order")
	bad = after.snapshot()
	bad.bulk.price = 99
	check(not after.restore(bad), "Reject altered amount")
	bad = after.snapshot()
	bad.shelf.pogaca = 6
	check(not after.restore(bad), "No duplicate paid tray")
	check(file.save(after), "Verified backup")
	var corrupt := FileAccess.open(file.path, FileAccess.WRITE)
	corrupt.store_string("{}")
	corrupt.close()
	var backup := Save.new(prefix + "open")
	var fallback := Sim.new()
	backup.load_game(fallback)
	check(backup.status == "restored" and fallback.s == loaded.s and not fallback.act("deliver_bulk")
		and FileAccess.get_file_as_string(backup.path) == "{}", "Corrupt primary preserved and paid backup recovered")
	_clean_test(file)


func _clean_test(store: Save) -> void:
	assert(store.path.begins_with("user://test_cafe_"))
	for suffix in ["", ".bak", ".tmp", ".writing"]:
		var path: String = store.path + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
