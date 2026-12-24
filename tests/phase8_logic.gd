extends SceneTree
## Controlled game time and a synthetic save. Reuse the existing fixture, never its test runner.
const Sim := preload("res://scripts/sim.gd")
const Save := preload("res://scripts/save.gd")
const Prior := preload("res://tests/phase5_logic.gd")
var errors := 0


func check(ok: bool, note: String) -> void:
	if not ok:
		errors += 1
		push_error(note)


# Each expected row is [normal, cafe, on shelf, in production, extra trays].
func expect_plan(sim: Sim, expected: Dictionary, note: String) -> void:
	var before := sim.snapshot()
	var rate := sim.speed
	var rows := sim.production_plan()
	var actual := {}
	for key in rows:
		var row: Dictionary = rows[key]
		actual[key] = [row.normal, row.bulk, row.shelf, row.production, row.trays]
	check(expected == actual, note + " expected " + str(expected) + " got " + str(actual))
	check(sim.production_plan() == rows and sim.s == before and sim.speed == rate, "Read only: " + note)
	print(note, " | ", actual)


func _busy() -> void:
	var sim := Prior.fixture()
	var s := sim.s
	s.sold.pogaca = 30
	s.busy_unlocked = true
	s.busy_seen = true
	s.shelf = {"loaf":6, "simit":6, "pogaca":6}
	sim.act("toggle", "pogaca")
	sim.act("busy_day")
	var triple := [8,0,6,0,1]
	expect_plan(sim, {"loaf":triple, "simit":triple, "pogaca":triple}, "Busy triple")
	sim.act("toggle", "simit")
	expect_plan(sim, {"loaf":[12,0,6,0,1], "simit":[0,0,6,0,0], "pogaca":[12,0,6,0,1]}, "Off-menu stock")
	s.shelf.simit = 0
	sim.act("normal_day")
	expect_plan(sim, {"loaf":[9,0,6,0,1], "pogaca":[9,0,6,0,1]}, "Normal pair")
	sim.act("busy_day")
	sim.act("cashier")
	s.stock.flour = 2
	s.stock.yeast = 2
	s.stock.butter = 1
	expect_plan(sim, {"loaf":[12,0,6,0,1], "pogaca":[12,0,6,0,1]}, "Busy pair, unused ingredients")
	sim.act("open")
	sim.step(20)
	sim.act("prepare", "loaf")
	Prior.finish(sim)
	sim.act("bake")
	Prior.finish(sim)
	sim.act("prepare", "pogaca")
	sim.step(47.5 - (240 - s.left))
	check(s.daily.loaf == 3 and s.daily.pogaca == 3 and s.oven.left > 0 and s.bench.left > 0,
		"Six sales, both jobs active")
	var active := {"loaf":[9,0,3,6,0], "pogaca":[9,0,3,6,0]}
	expect_plan(sim, active, "Three sales apiece")
	sim.step(7)
	check(s.plan.is_read_only() and s.service.id == s.queue[0].id, "Locked sequence with service and future orders")
	sim.toggle_speed()
	var save := Save.new("test_plan_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	check(save.save(sim) and sim.speed == 2, "Save active work without altering speed")
	save.load_game(sim)
	check(sim.speed == 1 and sim.s.plan.is_read_only() and sim.s.job.action == "prepare"
		and sim.s.service.recipe == "loaf" and Save.VERSION == 6, "Same service and production after load")
	expect_plan(sim, active, "Recomputed after schema 6 reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.path))
	sim.step(sim.s.left)
	check(sim.s.phase == "report" and sim.s.arrived < sim.s.plan.size(), "Timeout with unarrived orders")
	expect_plan(sim, {"loaf":[0,0,0,6,0], "pogaca":[0,0,0,6,0]}, "Report ignores future orders")


func _cafe() -> void:
	var sim := Prior.fixture(false)
	sim.act("toggle", "simit")
	sim.act("toggle", "pogaca")
	sim.act("toggle", "loaf")
	sim.s.shelf.pogaca = 6
	sim.act("accept_bulk")
	expect_plan(sim, {"pogaca":[12,6,6,0,2]}, "Cafe shares stock")
	check(sim.reason("open") == "bulk_conflict", "Plan keeps opening gate")
	var accepted := sim.snapshot()
	sim.act("deliver_bulk")
	expect_plan(sim, {"pogaca":[12,0,0,0,2]}, "Delivered")
	sim.restore(accepted)
	sim.act("cancel_bulk")
	expect_plan(sim, {"pogaca":[12,0,6,0,1]}, "Cancelled")

	# A cancelled job can leave owned pastry dough even before regular sales unlock.
	sim = Prior.fixture(false)
	sim.s.sold.loaf -= 1
	sim.s.pastry_unlocked = false
	sim.s.pastry_seen = false
	sim.act("accept_bulk")
	sim.act("buy", "pogaca")
	Prior.finish(sim)
	sim.act("prepare", "pogaca")
	sim.act("cancel_bulk")
	check(sim.restore(sim.snapshot()) and not sim.act("toggle", "pogaca"), "Pastry remains locked")
	expect_plan(sim, {"loaf":[9,0,0,0,2], "simit":[9,0,0,0,2], "pogaca":[0,0,0,6,0]}, "Off-menu dough at 149 sales")


func _queue() -> void:
	var sim := Prior.fixture(false)
	sim.act("toggle", "simit")
	sim.act("accept_bulk") # Keep shift open after last regular sale.
	sim.s.shelf.loaf = 12
	sim.act("cashier")
	sim.act("open")
	sim.step(133)
	check(sim.s.service.id == 12 and sim.s.service.left == 1, "Last customer in service")
	expect_plan(sim, {"loaf":[1,0,1,0,0], "pogaca":[0,6,0,0,1]}, "Cashier item remains on shelf")
	sim.step(1)
	expect_plan(sim, {"loaf":[0,0,0,0,0], "pogaca":[0,6,0,0,1]}, "After handoff")
	sim.step(106)
	expect_plan(sim, {"loaf":[0,0,0,0,0]}, "Cafe expired")

	sim = Prior.fixture(false)
	sim.act("toggle", "simit")
	sim.s.shelf.loaf = 9
	sim.act("open")
	for i in 6:
		if i > 0: sim.step(sim.s.arrival)
		sim.act("sell")
		Prior.finish(sim)
	sim.step(142 - (240 - sim.s.left))
	check(sim.s.arrived == 12 and sim.daily_sales() == 6 and sim.s.queue.size() == 3, "Three guests left")
	expect_plan(sim, {"loaf":[3,0,3,0,0]}, "12 orders, 6 sold, 3 left")
	sim.step(sim.s.left)
	expect_plan(sim, {"loaf":[0,0,3,0,0]}, "Report drops unmet demand")
	check(sim.act("next"), "Advance after timeout")
	expect_plan(sim, {"loaf":[18,0,3,0,3]}, "New profile with carried stock")


func _transfer() -> void:
	var sim := Sim.new()
	sim.s.day = 2
	sim.act("prepare")
	Prior.finish(sim)
	var tray := {"loaf":[12,0,0,6,1]}
	expect_plan(sim, tray, "Ready dough")
	for action in ["bake", "shelve"]:
		sim.act(action)
		sim.step(0.25)
		check(sim.s.job.stage == "carry", "Tray in motion")
		expect_plan(sim, tray, "Carry " + action)
		Prior.finish(sim)
		if action == "bake":
			sim.step(24)
			expect_plan(sim, tray, "Cooked tray waiting")
	expect_plan(sim, {"loaf":[12,0,6,0,1]}, "Transfer complete")

	sim.s.cash = 0
	sim.s.shelf.loaf = 0
	sim.s.stock.flour = 0
	check(sim.act("rescue") and sim.act("prepare"), "Customer supplies")
	Prior.finish(sim)
	sim.act("bake")
	Prior.finish(sim)
	expect_plan(sim, {"loaf":[12,0,0,0,2]}, "Customer-owned tray excluded")


func _initialize() -> void:
	print("Derived production plan | normal / cafe / shelf / started / extra trays")
	_busy()
	_cafe()
	_queue()
	_transfer()
	print("PRODUCTION PLAN: ", "PASS" if errors == 0 else "FAIL")
	quit(int(errors > 0))
