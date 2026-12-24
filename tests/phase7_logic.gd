extends SceneTree
## Busy-day rules and accounting, synthetic state and controlled game-clock steps.
const Sim := preload("res://scripts/sim.gd")
const Save := preload("res://scripts/save.gd")
const Customers := preload("res://scripts/customers.gd")
const Prior := preload("res://tests/phase5_logic.gd")

# Independent acceptance values. Each column is one daily profile.
const PROFILES := ["balanced", "loaf", "simit", "pogaca"]
const ITEMS := ["loaf", "simit", "pogaca"]
const BUSY := [
	[[16,0,0], [24,0,0], [8,0,0], [8,0,0]],
	[[0,16,0], [0,8,0], [0,24,0], [0,8,0]],
	[[0,0,16], [0,0,8], [0,0,8], [0,0,24]],
	[[12,12,0], [18,6,0], [6,18,0], [8,8,0]],
	[[12,0,12], [18,0,6], [8,0,8], [6,0,18]],
	[[0,12,12], [0,8,8], [0,18,6], [0,6,18]],
	[[8,8,8], [14,5,5], [5,14,5], [5,5,14]]
]

var failures := 0
var checks := 0


func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)


func fixture(large := true) -> Sim:
	var sim := Prior.fixture(large)
	sim.s.sold.pogaca = 30
	sim.s.busy_unlocked = true
	sim.s.busy_seen = true
	return sim


func _access() -> void:
	print("A | 179 -> 180 by cashier pastry | no new shelf or oven | old profile cycle continues")
	var sim := Prior.fixture(false)
	var s := sim.s
	s.sold.pogaca = 29
	s.oven_upgraded = false
	s.profile = "loaf"
	s.menu = {"loaf":false, "simit":false, "pogaca":true}
	s.shelf.pogaca = 7
	check(sim.normal_sales() == 179 and not sim.act("busy_day"), "Locked at 179")
	check(sim.act("accept_bulk") and sim.act("deliver_bulk") and sim.normal_sales() == 179,
		"Cafe delivery does not unlock")
	sim.act("cashier")
	sim.act("open")
	var plan: Array = s.plan.duplicate()
	sim.step(2)
	check(sim.normal_sales() == 180 and not s.busy_unlocked and s.interval == 12 and s.plan == plan
		and s.daily.promotion == 0 and not sim.act("busy_day"), "180th sale leaves current shift normal")
	sim.step(240)
	check(sim.act("next") and s.busy_unlocked and not s.busy_seen and not s.busy_day
		and s.profile == "simit" and not s.upgraded and not s.oven_upgraded,
		"First eligible preparation preserves profile cycle")
	sim = Prior.fixture(false)
	sim.s.cash = 0
	sim.s.sold.pogaca = 29
	check(sim.act("rescue") and sim.act("prepare"), "Recovery work still available")
	Prior.finish(sim)
	sim.act("bake")
	Prior.finish(sim)
	sim.step(18)
	sim.act("shelve")
	Prior.finish(sim)
	check(sim.s.daily.labor == 24 and sim.normal_sales() == 179 and not sim.act("busy_day"),
		"Recovery supplies and payments excluded from progress")
	# A subsequent ordinary manual sale suffices without a cashier or cafe order.
	check(_tray(sim, "loaf"), "Recovery pays for a real tray")
	sim.act("open")
	sim.act("sell")
	Prior.finish(sim)
	sim.step(240)
	check(sim.act("next") and sim.s.busy_unlocked and sim.normal_sales() == 180, "Manual access")


func _v5(sim: Sim) -> Dictionary:
	var old := sim.snapshot()
	for key in ["busy_unlocked", "busy_seen", "busy_day", "interval"]: old.erase(key)
	old.daily.erase("promotion")
	return old


func _migration() -> void:
	print("A | v1-4 day 2 | v5 preparation and active service retain the existing Normal day")
	var early := Sim.new()
	early.s.day = 2
	early.s.shelf.loaf = 1
	early.act("open")
	early.step(1.5)
	var record := _v5(early)
	for version in [4, 3, 2, 1]:
		match version:
			4:
				for key in ["pastry_unlocked", "pastry_seen"]: record.erase(key)
				for key in ["menu", "sold", "daily"]: record[key].erase("pogaca")
			3:
				for key in ["oven_upgraded", "oven_seen"]: record.erase(key)
			2:
				for key in ["bulk", "bulk_seen"]: record.erase(key)
				record.shelf.erase("pogaca")
				record.stock.erase("butter")
				for key in ["bulk_cost", "bulk_qty", "bulk_revenue"]: record.daily.erase(key)
			1:
				for key in ["cashier", "cashier_seen", "profile", "profile_seen", "plan", "service"]:
					record.erase(key)
				record.daily.erase("wages")
		var migrated := Sim.new()
		check(migrated.restore(record, version) and migrated.s == early.s and migrated.s.interval == 15,
			"Preserve early Normal timing, schema " + str(version))
	var old := Prior.fixture(false)
	old.s.sold.pogaca = 36
	old.s.profile = "simit"
	old.s.shelf.simit = 2
	old.act("upgrade")
	Prior.finish(old)
	old.act("accept_bulk")
	old.act("cashier")
	old.s.oven = {"recipe":"pogaca", "left":19.0, "rescue":false}
	var sim := Sim.new()
	check(sim.restore(_v5(old), 5) and old.s == sim.s and not sim.act("busy_day"),
		"Eligible old preparation does not change")
	old.act("open")
	old.step(0.75)
	check(sim.restore(_v5(old), 5) and old.s == sim.s and sim.s.interval == 12
		and sim.s.service.left == 1.25 and sim.s.oven.left == 18.25 and sim.s.daily.wages == 18
		and sim.s.daily.investment == 160 and sim.bulk_pending(), "Active old day and all fields preserved")
	sim.step(240)
	check(sim.act("next") and sim.s.profile == "pogaca" and sim.s.busy_unlocked
		and not sim.s.busy_day and sim.act("busy_day"), "Use old progress once the day ends")


func _demand() -> void:
	print("B | independent 7 x 4 busy-day counts and order sequence")
	for row in BUSY:
		for col in PROFILES.size():
			var sim := fixture()
			var s := sim.s
			s.profile = PROFILES[col]
			var counts: Array = row[col]
			var expected := {}
			for i in ITEMS.size():
				s.menu[ITEMS[i]] = counts[i] > 0
				if counts[i] > 0: expected[ITEMS[i]] = counts[i]
			var label: String = s.profile + " " + str(counts)
			sim.act("busy_day")
			var preview := Customers.preview(s)
			check(sim.expected_orders() == expected and preview.size() <= 24 and s.plan.is_empty(),
				"Preview " + label)
			s.shelf[expected.keys()[0]] = 1
			check(sim.act("open") and s.plan == preview and s.interval == 9 and s.arrival == 9
				and s.queue[0].recipe == preview[0], "Freeze plan and admit first customer " + label)
			if col == 0 and expected.size() == 2:
				var alternating := true
				for i in range(1, preview.size()):
					if preview[i] == preview[i - 1]: alternating = false
				check(alternating, "Alternate " + label)
			if col != 0 and expected.size() == 3:
				var spread := true
				for key in expected:
					if preview.find(key) >= 12 or preview.rfind(key) < 12: spread = false
				check(spread, "Minority orders span the day " + label)
	var sim := fixture()
	var s := sim.s
	s.profile = "loaf"
	var normal := Customers.preview(s)
	var minority := []
	for i in normal.size():
		if normal[i] == "simit": minority.append(i+1)
	check(sim.expected_orders() == {"loaf":14,"simit":4} and minority == [3,7,12,16], "Normal 14+4 sequence")
	sim.toggle_speed()
	check(sim.act("busy_day") and sim.speed == 2 and sim.expected_orders() == {"loaf":18,"simit":6},
		"Busy forecast independent of speed")
	sim.act("toggle", "pogaca")
	check(sim.expected_orders() == {"loaf":14,"simit":5,"pogaca":5}, "Busy three-item recalculation")
	check(sim.act("normal_day") and sim.expected_orders() == {"loaf":11,"simit":4,"pogaca":3}
		and s.profile == "loaf" and s.cash == 300 and s.daily.promotion == 0, "Free switches, Normal 11+4+3")
	s.profile = "simit"
	s.menu = {"loaf":true, "simit":false, "pogaca":false}
	sim.act("cashier")
	sim.act("busy_day")
	check(sim.estimated_profit() == -10 and s.cashier and s.busy_day, "Negative forecast retains choices")


func _blocked(sim: Sim, reason: String) -> void:
	var before := sim.snapshot()
	check(sim.reason("open") == reason and not sim.act("open") and sim.s == before,
		"Rejected opening leaves every field unchanged: " + reason)


func _opening() -> void:
	print("C | free switching | manual 11/12, cashier 29/30 | stock and cafe checks before payment")
	for staffed in [false, true]:
		var sim := fixture(false)
		var s := sim.s
		var fee := 30 if staffed else 12
		s.cash = fee - 1
		s.shelf.loaf = 1
		if staffed: sim.act("cashier")
		check(sim.opening_cost() == fee - 12 and sim.act("busy_day") and sim.opening_cost() == fee,
			"Manual and cashier opening totals")
		_blocked(sim, "opening_money")
		s.cash += 1
		check(sim.act("open") and s.cash == 0 and s.daily.wages == fee - 12 and s.daily.promotion == 12
			and s.daily.investment == 0 and s.daily.expenses == 0, "Exact cash, single promo debit")
		var opened := sim.snapshot()
		check(not sim.act("open") and not sim.act("normal_day") and sim.s == opened, "No double open or change")
	var sim := fixture(false)
	sim.act("busy_day")
	sim.act("cashier")
	sim.s.shelf.pogaca = 6
	_blocked(sim, "empty_shelf")
	sim.act("toggle", "simit")
	sim.act("toggle", "pogaca")
	sim.act("accept_bulk")
	_blocked(sim, "bulk_conflict")
	check(sim.estimated_profit() == 78 and sim.act("deliver_bulk") and sim.estimated_profit() == 78,
		"Normal sales forecast excludes cafe")
	sim.act("upgrade")
	_blocked(sim, "busy")
	Prior.finish(sim)
	sim.s.shelf.loaf = 1
	check(sim.act("open") and sim.s.cash == 176 and sim.s.daily.investment == 160
		and sim.s.daily.bulk_revenue == 66 and sim.s.daily.bulk_cost == 30 and sim.profit() == 6,
		"Opening preserves prior cafe and investment, excludes investment from profit")


func _continuation() -> void:
	print("D | isolated schema 6 save/reload in preparation and open shift | patience and 240-second close")
	var sim := fixture(false)
	var store := Save.new("test_busy_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	sim.act("busy_day")
	sim.act("cashier")
	sim.act("accept_bulk")
	sim.act("buy", "pogaca")
	Prior.finish(sim)
	sim.s.shelf.loaf = 1
	sim.s.shelf.pogaca = 1 # Off-menu stock stays on the shelf.
	sim.toggle_speed()
	var prep := sim.snapshot()
	check(store.save(sim) and sim.speed == 2 and Sim.VERSION == 6, "Save preserves active 2x")
	sim.act("normal_day")
	store.load_game(sim)
	check(sim.s == prep and sim.speed == 1 and sim.s.busy_day and sim.s.busy_seen
		and sim.s.daily.promotion == 0 and sim.s.plan.is_empty(), "Same preparation retains unpaid selection")
	check(sim.act("open") and sim.s.cash == 240 and sim.s.service.left == 2, "Successful opening")
	sim.toggle_speed()
	sim.step(0.75)
	var before := sim.snapshot()
	check(store.save(sim) and sim.speed == 2, "Active save leaves speed alone")
	sim.step(1.5)
	store.load_game(sim)
	var s := sim.s
	check(sim.speed == 1 and s == before and s.plan.size() == 24 and s.interval == 9
		and s.arrival == 8.25 and s.service.left == 1.25 and s.daily.promotion == 12, "Open save exact restore")
	var invalid := sim.snapshot()
	invalid.daily.promotion = 0
	check(not sim.restore(invalid) and sim.s == before, "Cannot erase paid promotion")
	invalid = sim.snapshot()
	invalid.interval = 12.0
	check(not sim.restore(invalid) and sim.s == before, "Busy interval cannot silently change")
	sim.step(8.25)
	check(s.arrived == 2 and s.queue[0].left == 45 and s.queue[0].recipe == "simit"
		and s.daily.loaf == 1 and s.cash == 247, "Second customer at nine, missing simit waits")
	sim.step(27)
	check(s.queue.size() == 3 and s.arrived == 4 and s.queue[0].left == 18, "Queue capped at three")
	sim.step(18)
	check(s.queue[0].id == 3 and s.cash == 247, "No penalty for departed customer")
	sim.step(171)
	check(sim.act("prepare", "pogaca"), "Begin late tray with purchased ingredients")
	sim.step(15)
	check(s.phase == "report" and s.left == 0 and s.bulk.status == "expired" and s.cash == 235
		and s.daily.promotion == 12 and s.daily.expenses == 12 and s.shelf.pogaca == 1 and s.bench.left > 0,
		"240-second close, no repeat debit or expired cafe proceeds")
	var report := sim.snapshot()
	check(not sim.act("open") and sim.restore(report) and sim.s == report, "Closed day cannot pay again")
	print("Timed out | cash ", sim.s.cash, " | carried pastry ", sim.s.shelf.pogaca,
		" | production time left ", sim.s.bench.left)
	check(sim.act("next") and sim.s.busy_unlocked and not sim.s.busy_day and sim.s.daily.promotion == 0
		and sim.s.interval == 0 and sim.s.profile == "loaf" and sim.s.job == report.job
		and sim.s.bench == report.bench and sim.s.shelf == report.shelf, "Normal tomorrow, stock and job intact")
	for suffix in ["", ".bak", ".tmp", ".writing"]:
		if FileAccess.file_exists(store.path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path + suffix))


func _tray(sim: Sim, recipe: String, slot_time := 0.0) -> bool:
	for action in ["buy", "prepare", "bake"]:
		if not sim.act(action, recipe): return false
		Prior.finish(sim)
	var s := sim.s
	sim.step(s.oven.left)
	if sim.shelf_count() + 6 > sim.capacity():
		check(not sim.act("shelve") and sim.reason("shelve") == "shelf_full", "No partial transfer")
		sim.step(maxf(0, slot_time - (240 - s.left)))
	if not sim.act("shelve"): return false
	Prior.finish(sim)
	if s.phase == "open":
		print("Refill ", recipe, " finished at ", 240 - s.left, " game seconds | shelf ", s.shelf)
	return s.oven.is_empty() and sim.shelf_count() <= sim.capacity()


func _triple() -> void:
	print("F | controlled simulation, no wall-clock timing | three products, cafe, empty stock, cash 300")
	var sim := fixture()
	var s := sim.s
	check(sim.act("busy_day") and sim.act("toggle", "pogaca") and sim.act("cashier")
		and sim.act("accept_bulk") and sim.estimated_profit() == 78, "Three-product busy forecast")
	check(_tray(sim, "pogaca") and sim.act("deliver_bulk"), "Cafe prepared and delivered")
	for key in ITEMS:
		check(_tray(sim, key), "First normal tray " + key)
	check(sim.shelf_count() == 18 and s.bench.is_empty() and s.oven.is_empty()
		and sim.act("open") and s.daily.purchases == 102 and s.daily.bulk_qty == 6,
		"Start shift with full shelf, cafe and purchases preserved")
	# Sales 6, 12 and 18 free six shelf slots. Transfer itself still takes time.
	for i in ITEMS.size():
		check(_tray(sim, ITEMS[i], 47.01 + 54 * i), "Second tray " + ITEMS[i])
	sim.step(240)
	var d: Dictionary = s.daily
	var carry: int = 3 * s.shelf.loaf + 4 * s.shelf.simit + 5 * s.shelf.pogaca
	print("Triple final | active ", 240 - s.left, " | cash ", s.cash, " | profit ", sim.profit(),
		" | ledger ", d, " | carry ", s.shelf, " | value ", carry)
	check(s.phase == "report" and is_equal_approx(240 - s.left, 209.0) and sim.normal_sales() == 204
		and d.loaf == 8 and d.simit == 8 and d.pogaca == 8 and d.bulk_qty == 6, "24 regular sales and cafe")
	check(d.revenue == 282 and d.bulk_revenue == 66 and d.purchases == 174 and d.cost == 126
		and d.wages == 18 and d.promotion == 12 and d.expenses == 12 and d.investment == 0,
		"Single promotion, wages and overhead included")
	check(s.shelf == {"loaf":4, "simit":4, "pogaca":4} and s.cash == 366 and sim.profit() == 114
		and carry == 48 and sim.profit() - (s.cash - 300) == carry, "Profit less cash change equals carried inventory")
	check(sim.restore(sim.snapshot()) and sim.s.cash == 366 and sim.profit() == 114, "Early close no refund/recharge")


func _initialize() -> void:
	_access()
	_migration()
	_demand()
	_opening()
	_continuation()
	_triple()
	print("PHASE 7 LOGIC: %d / %d passed" % [checks - failures, checks])
	quit(int(failures > 0))
