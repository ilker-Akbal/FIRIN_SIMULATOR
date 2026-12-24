extends SceneTree
## Focused, in-memory checks for the prep preview and a low-cash closing.
## Normal-speed gameplay and screen layout are verified separately.

const Sim := preload("res://scripts/sim.gd")
const Customers := preload("res://scripts/customers.gd")
const B := preload("res://scripts/balance.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	var sim := Sim.new()
	_check_plan(sim, {"loaf": 12})
	sim.s.day = 3
	sim.s.sold.loaf = B.UNLOCK
	sim.s.unlocked = true
	_check_plan(sim, {"loaf": 18})
	check(sim.act("toggle", "simit"), "Include simit")
	_check_plan(sim, {"loaf": 9, "simit": 9})
	check(sim.act("toggle", "loaf"), "Only simit")
	_check_plan(sim, {"simit": 18})
	_low_cash()
	print("PLAN CHECKS: %d / %d passed" % [checks - failures, checks])
	quit(int(failures > 0))


func check(passed: bool, description: String) -> void:
	checks += 1
	if not passed:
		failures += 1
		push_error(description)


func _check_plan(sim: Sim, expected: Dictionary) -> void:
	var before := sim.snapshot()
	var preview := sim.expected_orders()
	check(preview == expected and preview.is_read_only(), "Read-only plan %s" % expected)
	check(sim.expected_orders() == preview and sim.s == before, "Repeat preview without side effects")
	var actual := {}
	# Probe each scheduled arrival on a separate copy, never mutating the preview state.
	var matches := true
	for index in sim.demand():
		var state := sim.snapshot()
		state.phase = "open"
		state.arrived = index
		if not Customers.admit(state) or state.queue.size() != 1:
			matches = false
			break
		var recipe: String = state.queue[0].recipe
		actual[recipe] = actual.get(recipe, 0) + 1
		if state.queue[0].id != index + 1 or state.arrival != Customers.traffic(state.day).interval:
			matches = false
		if preview.size() == 2 and recipe != ("loaf" if index % 2 == 0 else "simit"):
			matches = false
	check(matches and preview == actual, "Admitted orders match preview %s" % expected)


func _low_cash() -> void:
	# A single frame before closing with five units on hand and no sales.
	var sim := Sim.new()
	sim.s.phase = "open"
	sim.s.cash = 5
	sim.s.left = 1.0 / 60.0
	sim.step(sim.s.left)
	check(sim.s.phase == "report" and sim.s.daily.expenses == 12, "Full expense accrued")
	check(sim.paid_expense() == 5 and sim.s.cash == 0, "Only available cash charged")
	check(sim.s.daily.waived == 7 and sim.profit() == -12, "Shortfall distinct from profit")
	var summary := sim.snapshot()
	var loaded := Sim.new()
	check(loaded.restore(summary), "Reopen report")
	loaded.step(1.0 / 60.0)
	check(loaded.s == summary and loaded.paid_expense() == 5, "No second payment")
	check(loaded.act("next") and loaded.s.cash == 0 and loaded.s.daily == Sim.LEDGER, "No debt carried")
