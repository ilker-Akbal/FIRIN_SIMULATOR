extends SceneTree
## Phase 5. Deterministic simulation checks with synthetic saves only.
const Sim := preload("res://scripts/sim.gd")
const Save := preload("res://scripts/save.gd")
const Customers := preload("res://scripts/customers.gd")
const ITEMS := ["loaf", "simit", "pogaca"]
const PROFILES := ["balanced", "loaf", "simit", "pogaca"]
# Counts are independent of the production planner. Columns follow PROFILES.
const DEMAND := [
	[[12,0,0], [18,0,0], [6,0,0], [6,0,0]],
	[[0,12,0], [0,6,0], [0,18,0], [0,6,0]],
	[[0,0,12], [0,0,6], [0,0,6], [0,0,18]],
	[[9,9,0], [14,4,0], [4,14,0], [6,6,0]],
	[[9,0,9], [14,0,4], [6,0,6], [4,0,14]],
	[[0,9,9], [0,6,6], [0,14,4], [0,4,14]],
	[[6,6,6], [11,4,3], [4,11,3], [4,3,11]]
]

var checks := 0
var failures := 0


static func fixture(upgraded := true) -> Sim:
	var sim := Sim.new()
	var s := sim.s
	s.day = 12
	s.cash = 300
	s.stock = {"flour": 0, "yeast": 0, "sesame": 0, "butter": 0}
	s.sold.loaf = 100
	s.sold.simit = 50
	s.unlocked = true
	s.pastry_unlocked = true
	s.upgraded = upgraded
	s.oven_upgraded = true
	s.tutorial = 5
	s.profile = "balanced"
	s.menu.simit = true
	s.bulk = Sim.offer(s.day)
	for flag in ["profile_seen", "cashier_seen", "bulk_seen", "oven_seen", "pastry_seen"]:
		s[flag] = true
	return sim


static func finish(sim: Sim) -> void:
	while not sim.s.job.is_empty() and sim.s.phase != "report":
		sim.step(sim.s.job.left)


func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)


func _before_access(sales := 149) -> Sim:
	var sim := fixture()
	sim.s.sold.loaf = sales - sim.s.sold.simit
	sim.s.pastry_unlocked = false
	sim.s.pastry_seen = false
	return sim


func _access() -> void:
	print("Access | cafe stays distinct below 150 | first eligible preparation starts balanced")
	var sim := _before_access()
	check(sim.bulk_unlocked() and not sim.act("toggle", "pogaca"), "Cafe only at 149")
	sim.s.shelf.pogaca = 6
	check(sim.act("accept_bulk") and sim.act("deliver_bulk") and sim.normal_sales() == 149, "No cafe progress")
	sim.s.shelf.loaf = 1
	sim.act("open")
	sim.step(240)
	check(sim.act("next") and sim.s.profile == "loaf" and not sim.s.pastry_unlocked, "Old cycle at 149")
	sim.act("cashier")
	sim.act("open")
	var previous: Array = sim.s.plan.duplicate()
	sim.step(2)
	check(sim.normal_sales() == 150 and not sim.s.pastry_unlocked and sim.s.plan == previous,
		"150th regular sale keeps today's confirmed plan")
	sim.step(240)
	check(sim.act("next") and sim.s.pastry_unlocked and not sim.s.pastry_seen and not sim.s.menu.pogaca,
		"New menu available only in next preparation, no forced selection")
	for profile in ["balanced", "loaf", "simit", "pogaca", "balanced"]:
		sim.s.pastry_seen = true
		check(sim.restore(sim.snapshot()) and sim.s.profile == profile and sim.s.pastry_unlocked
			and sim.s.pastry_seen, "Persistent cycle " + profile)
		sim.s.shelf.loaf = 1
		sim.act("open")
		sim.step(240)
		sim.act("next")
	sim = _before_access(150)
	sim.s.sold = {"loaf":150, "simit":0, "pogaca":0}
	sim.s.upgraded = false
	sim.s.profile = ""
	sim.s.shelf.loaf = 1
	sim.act("open")
	sim.step(240)
	check(sim.act("next") and sim.s.profile == "balanced" and sim.restore(sim.snapshot())
		and sim.s.pastry_unlocked, "No simit-sales or shelf prerequisite for normal pastry")


func _menus() -> void:
	var sim := fixture(false)
	var before := sim.snapshot()
	check(sim.menu_limit() == 2 and sim.menu_count() == 2 and sim.reason("toggle", "pogaca") == "menu_full"
		and not sim.act("toggle", "pogaca") and sim.s == before, "Third item leaves both selections intact")
	var invalid := sim.snapshot()
	invalid.menu.pogaca = true
	check(not sim.restore(invalid) and sim.s == before, "Invalid triple selection cannot bypass standard shelf")
	invalid.menu = {"loaf":false, "simit":false, "pogaca":false}
	check(not sim.restore(invalid) and sim.s == before, "Loaded menu must keep at least one item")
	check(sim.act("toggle", "loaf") and sim.act("toggle", "pogaca") and sim.act("toggle", "simit")
		and sim.menu_count() == 1 and not sim.act("toggle", "pogaca"), "Keep one, including pastry alone")
	check(sim.act("toggle", "loaf") and not sim.act("toggle", "simit"), "Loaf and pastry on standard shelf")
	sim.s.shelf = {"loaf":3, "simit":3, "pogaca":6}
	check(sim.act("accept_bulk") and sim.restore(sim.snapshot()) and sim.shelf_count() == 12,
		"Three physical products, two normal selections")
	check(sim.act("upgrade") and sim.menu_limit() == 3 and sim.s.cash == 140
		and sim.act("toggle", "simit") and sim.menu_count() == 3, "Third choice after shelf purchase")
	sim = fixture()
	sim.act("toggle", "pogaca")
	sim.act("cashier")
	sim.act("accept_bulk")
	check(sim.estimated_profit() == 60, "Triple regular forecast excludes accepted cafe order")
	sim.s.shelf.pogaca = 6
	sim.act("deliver_bulk")
	check(sim.estimated_profit() == 60, "Triple regular forecast excludes cafe revenue after delivery")
	for modern in [false, true]:
		var cases := 0
		for column in range(4 if modern else 3):
			for row in DEMAND:
				var wanted: Array = row[column]
				if not modern and wanted[2] > 0:
					continue
				cases += 1
				sim = fixture() if modern else _before_access()
				sim.s.profile = PROFILES[column]
				var expected := {}
				for i in ITEMS.size():
					sim.s.menu[ITEMS[i]] = wanted[i] > 0
					if wanted[i] > 0:
						expected[ITEMS[i]] = wanted[i]
				var label: String = sim.s.profile + " " + str(wanted)
				var plan := Customers.preview(sim.s)
				check(sim.expected_orders() == expected and plan.size() <= 18 and sim.s.plan.is_empty(),
					"Preview " + label)
				if wanted == [14,4,0] or wanted == [4,14,0]:
					var minority: Array = []
					for i in plan.size():
						if plan[i] != sim.s.profile: minority.append(i + 1)
					check(minority == [3,7,12,16], "Original two-item order placement")
				# One in-menu unit is enough to open. Check admissions without playing 37 shifts.
				sim.s.shelf[plan[0]] = 1
				check(sim.act("open") and sim.s.plan == plan and sim.restore(sim.snapshot())
					and sim.s.plan == plan, "Confirm and reload " + label)
				var arrived: Array = []
				while not sim.s.queue.is_empty():
					arrived.append(sim.s.queue.pop_front().recipe)
					sim.s.arrival = 0.0
					Customers.admit(sim.s)
				check(arrived == plan, "Customer order matches preview " + label)
		check(cases == (28 if modern else 9), "Menu matrix dimensions")
		print("Demand | modern ", modern, " | ", cases, " menu/profile cells | preview, plan, reload, admission")


func _cafe() -> void:
	print("Cafe gate | blocked open is inert | delivery, cancellation and menu removal")
	for solution in ["deliver_bulk", "cancel_bulk", "toggle"]:
		var sim := fixture()
		sim.s.shelf = {"loaf":3, "simit":3, "pogaca":6}
		sim.act("toggle", "pogaca")
		sim.act("cashier")
		sim.act("accept_bulk")
		var before := sim.snapshot()
		check(sim.reason("open") == "bulk_conflict" and not sim.act("open") and sim.s == before,
			"No shift, plan, stock change or fee while conflict persists")
		check(sim.act(solution, "pogaca"), "Resolve conflict via " + solution)
		if solution == "deliver_bulk":
			check(sim.s.shelf.pogaca == 0 and sim.s.cash == 366 and sim.s.daily.bulk_qty == 6
				and sim.s.daily.bulk_cost == 30 and sim.s.daily.bulk_revenue == 66
				and sim.normal_sales() == 150 and sim.daily_sales() == 0, "Independent bulk ledger")
			before = sim.snapshot()
			check(not sim.act("deliver_bulk") and sim.s == before, "No second delivery")
		else:
			check(sim.s.shelf.pogaca == 6 and sim.s.cash == 300, "Stock remains intact")
		check(sim.act("open") and sim.s.daily.wages == 18 and not sim.act("toggle", "pogaca"),
			"Confirmed opening and frozen menu " + solution)
		if solution == "toggle":
			check(sim.bulk_pending() and not sim.s.plan.has("pogaca") and sim.act("deliver_bulk")
				and sim.s.service.left == 2.0, "Concurrent cafe handoff keeps normal service")
			sim.step(2)
			check(sim.s.daily.bulk_qty == 6 and sim.daily_sales() == 1 and sim.normal_sales() == 151,
				"Concurrent sale counters")
		check(sim.restore(sim.snapshot()), "Resolved conflict can be saved " + solution)
	var trial := fixture()
	trial.s.shelf.loaf = 1
	trial.act("toggle", "pogaca")
	check(trial.act("open") and not trial.act("accept_bulk") and not trial.act("toggle", "simit"),
		"Offer does not block opening and cannot be accepted in shift")
	var invalid := trial.snapshot()
	invalid.bulk.status = "accepted"
	check(not trial.restore(invalid), "Reject saved active conflict")
	# Keep the original two-product service running while the baker makes a cafe tray.
	for sim in [_before_access(90), fixture(false)]:
		var start: int = sim.normal_sales()
		sim.s.oven_upgraded = false
		sim.s.oven_seen = false
		sim.s.shelf = {"loaf":3, "simit":3, "pogaca":0}
		check(sim.act("accept_bulk") and sim.act("cashier") and sim.act("open")
			and not sim.s.plan.has("pogaca"), "Regular orders alongside cafe at " + str(start))
		_tray(sim, "pogaca")
		check(sim.daily_sales() == 6 and sim.s.shelf.pogaca == 6 and sim.restore(sim.snapshot()),
			"Six walk-ins served while pastry completes")
		check(sim.act("deliver_bulk") and sim.normal_sales() == start + 6 and sim.s.daily.revenue == 114
			and sim.s.daily.bulk_qty == 6 and sim.shelf_count() == 0, "Separate cafe delivery during shift")


func _sales() -> void:
	print("Normal pastry | cancellation stock | manual and cashier sale | resume mid-service")
	for cashier in [false, true]:
		var sim := fixture(false)
		sim.act("toggle", "simit")
		sim.act("toggle", "pogaca")
		sim.act("toggle", "loaf")
		sim.s.shelf.pogaca = 6
		sim.act("accept_bulk")
		sim.act("cancel_bulk")
		if cashier: sim.act("cashier")
		check(sim.act("open") and sim.s.queue[0].recipe == "pogaca", "Cancelled order converted only by sale")
		var cash: int = sim.s.cash
		if cashier:
			check(sim.s.service.left == 2 and not sim.act("sell"), "Cashier starts normal service")
			sim.step(0.75)
			var loaded := Sim.new()
			check(loaded.restore(sim.snapshot()) and loaded.s == sim.s and loaded.s.service.left == 1.25,
				"Service, menu, plan and status intact")
			sim = loaded
			sim.step(1.0)
			check(sim.s.shelf.pogaca == 6 and sim.s.cash == cash, "No early handoff")
			sim.step(0.25)
		else:
			check(sim.act("sell") and not sim.act("sell") and sim.restore(sim.snapshot()),
				"Manual command cannot be stacked, remains valid on reload")
			finish(sim)
		check(sim.s.shelf.pogaca == 5 and sim.s.cash == cash + 11 and sim.s.daily.revenue == 11
			and sim.s.daily.cost == 5 and sim.s.daily.bulk_qty == 0, "One sale for 11, cost 5")
		check(sim.s.sold.pogaca == 1 and sim.s.daily.pogaca == 1 and sim.daily_sales() == 1
			and sim.normal_sales() == 151 and sim.restore(sim.snapshot()), "Separate normal counters persist")
		check(not sim.act("sell") and sim.s.cash == cash + 11, "No replay on expired front order")


func _tray(sim: Sim, recipe: String, earliest := 0.0) -> void:
	for action in ["buy", "prepare", "bake"]:
		if not sim.act(action, recipe):
			check(false, recipe + " " + action + " rejected: " + sim.reason(action, recipe))
			return
		finish(sim)
	sim.step(maxf(sim.s.oven.left, earliest - (240.0 - sim.s.left)))
	check(sim.act("shelve"), "Room for a full tray: " + recipe)
	finish(sim)


func _production() -> void:
	print("Production | cafe limit before access | repeated pastry trays | full shelf | contract")
	var sim := _before_access()
	check(sim.reason("prepare", "pogaca") == "bulk_required", "Old cafe production requires acceptance")
	sim.act("accept_bulk")
	_tray(sim, "pogaca")
	sim.act("buy", "pogaca")
	finish(sim)
	var before := sim.snapshot()
	check(not sim.act("prepare", "pogaca") and before == sim.s, "One tray only at 149")
	sim.act("cancel_bulk")
	sim.s.cash = 0
	sim.s.stock = {"flour":0, "yeast":0, "sesame":0, "butter":0}
	check(sim.can_rescue() and not sim.act("open"), "Cancelled pastry cannot fund walk-in trade below 150")
	sim = fixture(false)
	sim.act("accept_bulk")
	_tray(sim, "pogaca")
	_tray(sim, "pogaca")
	check(sim.s.shelf.pogaca == 12 and sim.restore(sim.snapshot()), "Multiple pastry batches")
	check(sim.act("deliver_bulk") and sim.s.shelf.pogaca == 6 and sim.restore(sim.snapshot()),
		"Delivery uses six, no stale six-pastry limit")
	_tray(sim, "pogaca")
	check(sim.s.shelf.pogaca == 12 and sim.s.daily.purchases == 90 and not sim.act("deliver_bulk"),
		"Production continues after single delivery")
	sim.s.shelf.pogaca = 7
	sim.s.oven = {"recipe":"pogaca", "left":0.0, "rescue":false}
	before = sim.snapshot()
	check(sim.reason("shelve") == "shelf_full" and not sim.act("shelve") and sim.s == before
		and sim.restore(before), "Five free slots leave entire tray waiting")
	sim = fixture(false)
	sim.s.cash = 0
	sim.s.shelf.pogaca = 1
	check(not sim.can_rescue() and sim.reason("open") == "empty_shelf", "Off-menu recoverable stock")
	sim.act("toggle", "simit")
	sim.act("toggle", "pogaca")
	check(sim.act("open"), "One pastry opens mixed menu at zero cash")
	sim = fixture(false)
	sim.s.cash = 0
	sim.act("accept_bulk")
	check(sim.act("rescue") and not sim.act("prepare", "pogaca") and not sim.act("deliver_bulk"),
		"Contract supplies excluded from pastry and cafe")
	sim.act("prepare")
	finish(sim)
	sim.act("bake")
	finish(sim)
	sim.step(18)
	check(sim.act("shelve") and not sim.act("open"), "Contract tray cannot be sold to walk-ins")
	finish(sim)
	check(sim.s.cash == 24 and sim.s.daily.labor == 24 and sim.shelf_count() == 0
		and sim.normal_sales() == 150 and sim.bulk_pending(), "Labor only, no cafe or normal sale")


func _standard_day() -> void:
	var sim := fixture(false)
	sim.act("toggle", "simit")
	sim.act("toggle", "pogaca")
	_tray(sim, "loaf")
	_tray(sim, "pogaca")
	check(sim.shelf_count() == 12 and sim.capacity() == 12 and sim.act("cashier")
		and sim.estimated_profit() == 60 and sim.act("open"), "Regular loaf and pastry opening")
	_tray(sim, "loaf", 63.0)
	_tray(sim, "pogaca", 135.0)
	sim.step(240)
	var s := sim.s
	check(s.phase == "report" and sim.normal_complete() and s.daily.loaf == 9 and s.daily.pogaca == 9
		and sim.daily_sales() == 18 and sim.normal_sales() == 168, "Completed 9+9 loaf and pastry sales")
	check(s.daily.revenue == 162 and s.daily.cost == 72 and s.daily.purchases == 96 and s.cash == 336
		and sim.profit() == 60 and s.shelf == {"loaf":3,"simit":0,"pogaca":3}, "Standard shelf accounting")
	print("Fast 12-slot loaf + pastry | cash 300 to ", s.cash, " | profit ", sim.profit(),
		" | active shift ", 240 - s.left, " | carry ", s.shelf, " | ledger ", s.daily)
	check(sim.act("next") and sim.restore(sim.snapshot()) and sim.s.sold.pogaca == 9
		and sim.s.shelf.pogaca == 3 and sim.s.daily.pogaca == 0, "Carry stock and lifetime count only")


func _version4(sim: Sim) -> Dictionary:
	var data := sim.snapshot()
	for field in ["sold", "daily", "menu"]:
		data[field].erase("pogaca")
	data.erase("pastry_seen")
	data.erase("pastry_unlocked")
	return data


func _migration() -> void:
	print("Isolated v4 prep, delivered order, cashier and unfinished cafe production | v5 save and fallback")
	var sim := _before_access(164)
	sim.s.profile = "loaf"
	sim.s.shelf = {"loaf":3, "simit":3, "pogaca":6}
	sim.act("accept_bulk")
	sim.act("deliver_bulk")
	var legacy := _version4(sim)
	var old := Sim.new()
	check(old.restore(legacy, 4) and old.s == sim.s and not old.act("toggle", "pogaca")
		and old.s.daily.bulk_qty == 6 and old.s.sold.pogaca == 0 and old.s.daily.pogaca == 0,
		"Existing preparation keeps its menu and delivered quantities separate")
	check(old.act("open") and old.expected_orders() == {"loaf":14,"simit":4}, "Old demand completes today")
	old.step(240)
	check(old.act("next") and old.s.pastry_unlocked and not old.s.menu.pogaca
		and old.s.profile == "balanced", "Prior 164 real sales recognized at next prep")
	sim = _before_access(164)
	sim.s.upgraded = false
	sim.s.profile = "loaf"
	sim.s.shelf.loaf = 3
	sim.act("upgrade")
	finish(sim)
	sim.act("accept_bulk")
	for action in ["buy", "prepare", "bake"]:
		sim.act(action, "pogaca")
		finish(sim)
	sim.act("cashier")
	sim.act("open")
	sim.step(0.75)
	var name := "test_menu_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := Save.new(name)
	var body := JSON.stringify({"version":4, "sim":_version4(sim),
		"settings":{"lang":"en", "sound":false}}, "", true, true)
	var envelope := JSON.stringify({"body":body, "digest":body.sha256_text()})
	var file := FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string(envelope)
	file.close()
	var loaded := Sim.new()
	store.load_game(loaded)
	check(store.previous_ok and loaded.s == sim.s and not store.settings.sound and store.settings.lang == "en",
		"All v4 fields, queue, profile, plan and preferences preserved")
	check(loaded.s.oven.left == 29.25 and loaded.s.service.left == 1.25 and loaded.bulk_pending()
		and loaded.s.daily.investment == 160 and loaded.s.daily.wages == 18, "Existing production, service, fees")
	check(store.save(loaded) and FileAccess.get_file_as_string(store.path + ".bak") == envelope,
		"Original v4 backup after migration")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.path))
	check(JSON.parse_string(saved.body).version == 5, "Schema version 5")
	loaded.step(1.25)
	check(loaded.s.daily.loaf == 1 and loaded.s.oven.left == 28 and store.save(loaded),
		"Only remaining service time charged, unfinished tray retained")
	file = FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	var recovered := Sim.new()
	var fallback := Save.new(name)
	fallback.load_game(recovered)
	check(fallback.status == "restored" and recovered.s == sim.s and FileAccess.get_file_as_string(store.path) == "{}",
		"Known-good v5 fallback, corrupt primary retained")
	for suffix in ["", ".bak", ".tmp", ".writing"]:
		if FileAccess.file_exists(store.path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path + suffix))


func _initialize() -> void:
	_access()
	_menus()
	_cafe()
	_sales()
	_production()
	_standard_day()
	_migration()
	print("PHASE 5 LOGIC: %d / %d passed" % [checks - failures, checks])
	quit(int(failures > 0))
