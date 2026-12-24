extends SceneTree
## Controlled reference and short closing-boundary checks. Synthetic saves only.
const Sim := preload("res://scripts/sim.gd")
const Save := preload("res://scripts/save.gd")
const Prior := preload("res://tests/phase5_logic.gd")
const ITEMS := ["loaf", "simit", "pogaca"]
var failures := 0


static func fixture() -> Sim:
	var sim := Prior.fixture()
	sim.s.sold.pogaca = 30
	sim.s.busy_unlocked = true
	sim.s.busy_seen = true
	sim.s.look_seen = true
	sim.s.mastery_seen = true
	return sim


static func _tray(sim: Sim, item: String, slot_time := 0.0) -> void:
	for action in ["buy", "prepare", "bake"]:
		if not sim.act(action, item):
			push_error("Reference rejected " + action + " " + item)
			return
		Prior.finish(sim)
	sim.step(sim.s.oven.left)
	# Sales release slots. The complete tray then travels to the shelf.
	if sim.shelf_count() + 6 > sim.capacity():
		sim.step(maxf(0.0, slot_time - (240 - sim.s.left)))
	if not sim.act("shelve"):
		push_error("Reference cannot shelve " + item)
		return
	Prior.finish(sim)


# The same sequence supplies the rendered tests without assigning an award.
static func prepare_reference() -> Sim:
	var sim := fixture()
	sim.act("busy_day")
	sim.act("toggle", "pogaca")
	sim.act("cashier")
	sim.act("accept_bulk")
	_tray(sim, "pogaca")
	sim.act("deliver_bulk")
	for item in ITEMS: _tray(sim, item)
	return sim


static func open_reference(sim: Sim) -> void:
	sim.act("open")
	_tray(sim, "loaf", 47.01)
	_tray(sim, "simit", 101.01)


static func finish_reference(sim: Sim) -> void:
	_tray(sim, "pogaca", 155.01)
	sim.step(208 - (240 - sim.s.left))


func check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		push_error(note)


func _reference() -> Dictionary:
	var sim := prepare_reference()
	var s := sim.s
	check(s.cash == 264 and s.daily.purchases == 102 and s.daily.bulk_qty == 6 and sim.shelf_count() == 18
		and s.mastery_day == 0, "Preparation does not award mastery")
	open_reference(sim)
	check(sim.daily_sales() == 12 and s.mastery_day == 0 and not sim.mastery_just_earned, "Ongoing shift")
	finish_reference(sim)
	check(sim.daily_sales() == 23 and s.phase == "open" and s.mastery_day == 0
		and is_equal_approx(s.service.left, 1.0), "Final customer still being served")
	var pending := sim.snapshot()
	var late := Sim.new()
	check(late.restore(pending), "Late service fixture")
	late.s.left = 0.5
	late.step(0.5)
	check(late.s.phase == "report" and late.daily_sales() == 23 and late.s.daily.bulk_qty == 6
		and late.s.mastery_day == 0 and not late.mastery_just_earned, "Timeout at 23+6")
	var events := []
	sim.event.connect(func(code: String): events.append(code))
	sim.step(1.1)
	var d: Dictionary = s.daily
	check(events.count("sale") == 1 and events.count("closed") == 1 and events.find("sale") < events.find("closed")
		and s.phase == "report" and s.mastery_day == s.day and sim.mastery_just_earned, "Final sale awards on close")
	check(d.loaf == 8 and d.simit == 8 and d.pogaca == 8 and d.bulk_qty == 6
		and sim.normal_sales() == 204 and s.shelf == {"loaf":4,"simit":4,"pogaca":4}, "24 normal, 6 cafe, stock carried")
	check(d.revenue == 282 and d.purchases == 174 and d.cost == 126 and d.expenses == 12 and d.wages == 18
		and d.promotion == 12 and d.investment == 0 and sim.profit() == 114 and s.cash == 366, "No reward payment")
	print("Reference day ", s.day, " | controlled ", 240 - s.left, " active seconds | cashier | cash 300 -> ", s.cash,
		" | profit ", sim.profit(), " | sales 180 -> ", sim.normal_sales(), " | ", d, " | stock ", s.shelf)
	var won := sim.snapshot()
	sim.mastery_just_earned = false # Simulate the report consuming the notification.
	sim._close()
	check(sim.s == won and not sim.mastery_just_earned, "Repeated close cannot debit or celebrate twice")
	check(sim.act("next") and s.mastery_day == won.day and not sim.mastery_just_earned
		and s.cash == 366 and s.shelf == won.shelf and s.daily.revenue == 0, "Continue with stock, cash and badge")
	sim.act("open")
	sim.step(240)
	check(sim.daily_sales() == 0 and s.mastery_day == won.day and not sim.mastery_just_earned,
		"A later quiet day keeps the first completion date")
	return {"won":won, "pending":pending}


# Compact manual cases use carried stock: room for cafe + 12 items, with a
# cooked tray in the oven and (for 24 orders) one batch waiting on the bench.
func _manual(profile: String, kind: String, expected: Array) -> void:
	var sim := fixture()
	var s := sim.s
	s.profile = profile
	s.oven_upgraded = false
	if profile == "pogaca":
		s.owned_looks.append("blue_tile")
		sim.act("use_look", "blue_tile")
	if kind != "normal": sim.act("busy_day")
	if kind != "pair": sim.act("toggle", "pogaca")
	if profile != "simit": sim.toggle_speed()
	var rate := sim.speed
	var first := "loaf" if profile == "balanced" else profile
	var second := "simit" if profile == "balanced" else profile
	var counts := sim.expected_orders()
	for key in ITEMS: s.shelf[key] = counts.get(key, 0)
	s.shelf[first] -= 6
	s.oven = {"recipe":first, "left":0.0, "rescue":false}
	if sim.demand() == 24:
		s.shelf[second] -= 6
		s.bench = {"recipe":second, "left":0.0, "rescue":false}
	sim.act("accept_bulk")
	if kind == "cancelled":
		sim.act("cancel_bulk")
	else:
		s.shelf.pogaca += 6
		check(sim.shelf_count() <= 18 and sim.act("deliver_bulk"), "Use carried cafe stock")
	sim.act("shelve")
	Prior.finish(sim)
	if not s.bench.is_empty():
		sim.act("bake")
		Prior.finish(sim)
		sim.step(s.oven.left)
	check(sim.act("open"), "Manual opening " + kind)
	for i in sim.demand():
		if i == 18 and kind == "short": break
		if i == 6 and not s.oven.is_empty():
			sim.act("shelve")
			Prior.finish(sim)
		if s.queue.is_empty(): sim.step(s.arrival)
		if not sim.act("sell"): break
		while not s.job.is_empty(): sim.step(0.25 * sim.speed)
	if s.phase == "open": sim.step(s.left)
	var actual := [s.daily.loaf, s.daily.simit, s.daily.pogaca, s.daily.bulk_qty]
	var win := kind == "win"
	check(s.phase == "report" and actual == expected and s.mastery_day == (s.day if win else 0)
		and sim.mastery_just_earned == win, "Manual " + profile + " " + kind + " " + str(actual))
	print("Manual ", rate, "x | ", profile, " ", kind, " | loaf/simit/pastry/cafe ", actual,
		" | mastery day ", s.mastery_day)


func _v7(record: Dictionary) -> Dictionary:
	var data := record.duplicate(true)
	data.erase("mastery_day")
	data.erase("mastery_seen")
	return data


func _legacy(reference: Dictionary) -> void:
	var sim := Sim.new()
	var early := Sim.new()
	early.s.day = 2
	early.s.shelf.loaf = 1
	early.act("open")
	early.step(1.5)
	var data := _v7(early.s)
	for key in ["owned_looks", "look", "look_seen"]: data.erase(key)
	for version in [5, 4, 3, 2, 1]:
		match version:
			5:
				for key in ["busy_unlocked", "busy_seen", "busy_day", "interval"]: data.erase(key)
				data.daily.erase("promotion")
			4:
				for key in ["pastry_unlocked", "pastry_seen"]: data.erase(key)
				for key in ["menu", "sold", "daily"]: data[key].erase("pogaca")
			3:
				for key in ["oven_upgraded", "oven_seen"]: data.erase(key)
			2:
				for key in ["bulk", "bulk_seen"]: data.erase(key)
				data.shelf.erase("pogaca")
				data.stock.erase("butter")
				for key in ["bulk_cost", "bulk_qty", "bulk_revenue"]: data.daily.erase(key)
			1:
				for key in ["cashier", "cashier_seen", "profile", "profile_seen", "plan", "service"]:
					data.erase(key)
				data.daily.erase("wages")
		check(sim.restore(data, version) and sim.s == early.s, "No inferred award on v%d day 2" % version)
	var report := _v7(reference.won)
	for version in [6, 7]:
		var old := report.duplicate(true)
		if version == 6:
			for key in ["look", "look_seen", "owned_looks"]: old.erase(key)
		check(sim.restore(old, version) and sim.s.mastery_day == old.day and not sim.mastery_just_earned
			and sim.s.cash == 366 and sim.s.daily == old.daily, "Recognize proven v%d report silently" % version)
	for field in ["revenue", "expenses", "distribution", "cumulative"]:
		var incomplete := report.duplicate(true)
		if field == "cumulative":
			# Keep overall access valid while contradicting today's pastry sales.
			incomplete.sold.loaf += incomplete.sold.pogaca
			incomplete.sold.pogaca = 0
		elif field == "distribution":
			incomplete.daily.loaf += 1
			incomplete.daily.simit -= 1
		else:
			incomplete.daily[field] -= 1
		check(sim.restore(incomplete, 7) and sim.s.mastery_day == 0, "Inconsistent legacy proof: " + field)
	var high := fixture()
	high.s.sold.loaf = 500
	check(sim.restore(_v7(high.s), 7) and sim.s.mastery_day == 0, "Lifetime total is not proof")
	check(sim.restore(_v7(reference.pending), 7) and sim.s.mastery_day == 0, "Open old day not yet earned")
	sim.step(1.1)
	check(sim.s.mastery_day == reference.won.day and sim.mastery_just_earned, "Legacy shift wins on actual close")
	print("Legacy | v1-5 day two | verified v6/v7 report, incomplete records, cumulative sales, open last sale")


func _disk(reference: Dictionary) -> void:
	# A genuine pre-award schema-7 shape with paid look, oven, bench and cashier active.
	var old := fixture()
	old.s.mastery_seen = false
	old.s.cash = 900
	old.s.shelf.loaf = 2
	old.s.shelf.pogaca = 6
	old.s.player = "bench"
	old.s.stock.flour = 1
	old.s.stock.yeast = 1
	old.s.oven = {"recipe":"loaf", "left":10.0, "rescue":false}
	old.act("buy_look", "sage")
	for action in ["busy_day", "accept_bulk", "deliver_bulk", "cashier", "open", "prepare"]: old.act(action)
	old.step(0.75)
	var name := "test_mastery_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := Save.new(name)
	var body := JSON.stringify({"version":7, "sim":_v7(old.s), "settings":{"lang":"en", "sound":false}}, "", true, true)
	var envelope := JSON.stringify({"body":body, "digest":body.sha256_text()})
	var file := FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string(envelope)
	file.close()
	var sim := Sim.new()
	store.load_game(sim)
	check(store.previous_ok and store.settings.lang == "en" and not store.settings.sound and sim.s == old.s
		and sim.s.oven.left == 9.25 and sim.s.bench.left == 11.25 and sim.s.service.left == 1.25
		and sim.s.look == "sage" and sim.s.daily.investment == 240, "Preserve v7 active state and preferences")
	check(store.save(sim) and FileAccess.get_file_as_string(store.path + ".bak") == envelope,
		"Retain previous version on disk")
	check(sim.restore(reference.won) and store.save(sim), "Save a proven report")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.path))
	check(JSON.parse_string(saved.body).version == 8 and "mastery_just_earned" not in saved.body,
		"Store award but never pending celebration")
	sim.act("next")
	sim.toggle_speed()
	store.load_game(sim)
	# JSON round-trips can shift the fractional clock by a few ulps.
	var expected: Dictionary = reference.won.duplicate(true)
	check(absf(sim.s.left - expected.left) < 1e-9, "Same remaining time")
	expected.left = sim.s.left
	check(sim.speed == 1 and sim.s == expected and not sim.mastery_just_earned,
		"Reload winner silently at 1x")
	var invalid: Dictionary = reference.won.duplicate(true)
	invalid.mastery_day += 1
	check(not sim.restore(invalid) and sim.s == expected, "No future completion date")
	check(sim.act("next") and store.save(sim), "Rotate report to backup")
	file = FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	var recovery := Save.new(name)
	recovery.load_game(sim)
	check(recovery.status == "restored" and sim.s == expected and not sim.mastery_just_earned
		and FileAccess.get_file_as_string(store.path) == "{}", "Silent award recovery and damaged primary retained")
	print("Disk | v7 Sage, oven 9.25, prep 11.25, service 1.25 | v8 report reload and backup")
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(store.path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path + suffix))


func _initialize() -> void:
	var reference := _reference()
	_manual("loaf", "win", [14,5,5,6])
	_manual("simit", "win", [5,14,5,6])
	_manual("pogaca", "win", [5,5,14,6])
	_manual("balanced", "cancelled", [8,8,8,0])
	_manual("balanced", "pair", [12,12,0,6])
	_manual("balanced", "normal", [6,6,6,6])
	_manual("balanced", "short", [6,6,6,6])
	_legacy(reference)
	_disk(reference)
	print("MASTERY: ", "PASS" if failures == 0 else "FAIL")
	quit(int(failures > 0))
