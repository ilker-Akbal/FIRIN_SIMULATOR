extends SceneTree
## Controlled frame deltas through the production game loop, not a wall-clock run.
const Game := preload("res://scripts/main.gd")
const Fixtures := preload("res://tests/phase5_logic.gd")

var game := Game.new()
var sim = game.sim
var hud = game.hud
var errors := 0
var events: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, note: String) -> void:
	if not ok:
		errors += 1
		push_error(note)


func advance(seconds: float) -> void:
	while seconds > 1e-9:
		var frame := minf(seconds, 0.25)
		game._process(frame)
		seconds -= frame


func reset(rate: int) -> void:
	check(sim.restore(Fixtures.fixture().snapshot()), "Test fixture")
	if hud.modal != "": hud.hide_card()
	game.skip_step = false
	if rate == 2: sim.toggle_speed()
	game.sync(0)
	events.clear()


func production_and_queue(rate: int) -> void:
	reset(rate)
	var s: Dictionary = sim.s
	s.player = "bench"
	s.stock.flour = 1
	s.stock.yeast = 1
	sim.act("prepare")
	advance(6.0 / rate)
	check(s.bench.left == 6 and s.job.duration == 12, "Halfway through preparation, total unchanged")
	advance(6.0 / rate)
	check(s.job.is_empty() and s.bench.left == 0, "12 game seconds of preparation")
	sim.act("bake")
	var half: float = s.job.duration / 2.0 / rate
	advance(half)
	var mid: Vector2 = Game.B.POSITIONS.bench.lerp(Game.B.POSITIONS.oven, 0.5)
	check(game.people.tray.visible and game.people.baker.position.is_equal_approx(Vector3(mid.x, 0, mid.y)),
		"Tray and baker halfway through carry")
	advance(half + 1e-7)
	check(s.job.is_empty() and is_equal_approx(s.oven.left, 18.0), "Carry starts an 18-second bake")
	s.shelf.loaf = 1
	sim.act("open")
	advance(12.0 / rate)
	check(s.arrived == 2 and s.queue[0].left == 33 and s.left == 228 and is_equal_approx(s.oven.left, 6.0),
		"Bake, arrivals, patience and shift share game time")
	advance(6.0 / rate)
	check(s.oven.left == 0 and sim.shelf_count() == 1 and events.count("baked") == 1, "One ready tray waits")
	advance(27.0 / rate)
	check(s.queue[0].id == 2 and s.left == 195 and events.count("left") == 1, "45 seconds to leave")
	print(rate, "x | prep ", 12.0 / rate, " | bake ", 18.0 / rate, " | arrival ", 12.0 / rate,
		" | patience ", 45.0 / rate, " frame-input seconds | shift remaining ", s.left)


func switch_and_save() -> void:
	reset(1)
	var s: Dictionary = sim.s
	s.oven = {"recipe":"loaf", "left":18.0, "rescue":false}
	advance(1)
	sim.toggle_speed()
	game.save_game()
	var saved := FileAccess.get_file_as_string(game.store.path)
	hud.show_message("Test")
	advance(1.5)
	check(s.oven.left == 14 and is_equal_approx(hud.flash, 0.8) and hud.message.visible,
		"2x oven, 1x notice")
	advance(3.25)
	check(game.autosave == 4.75 and FileAccess.get_file_as_string(game.store.path) == saved,
		"No accelerated periodic save")
	advance(0.5)
	check(game.autosave < 0.5 and FileAccess.get_file_as_string(game.store.path) != saved
		and sim.speed == 2 and not game.save_error, "Periodic save at normal cadence retains 2x")
	sim.toggle_speed()
	advance(1)
	check(s.oven.left == 5.5 and hud.oven_bar.max_value == 18, "18 - 1 - 2*5.25 - 1, fixed total")
	print("Switch 1x / 2x / 1x | 18 -> 5.5 game seconds left | notice and periodic save unscaled")


func pause_and_load() -> void:
	reset(2)
	sim.s.oven = {"recipe":"loaf", "left":10.5, "rescue":false}
	sim.s.shelf.loaf = 1
	sim.act("accept_bulk")
	sim.act("cashier")
	sim.act("open")
	# The customer at checkout has protected patience. Include a waiting guest too.
	sim.s.arrived = 2
	sim.s.queue.append({"recipe":sim.s.plan[1], "id":2, "left":41.5})
	advance(0.25)
	var before: Dictionary = sim.snapshot()
	hud.station("oven")
	await process_frame # Let the card size itself before removing it.
	advance(1)
	check(sim.s == before and game.pause.panel, "Card alone stops both clocks")
	game.pause.manual = true
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	hud.hide_card()
	advance(1)
	check(sim.s == before and game.pause.background and game.pause.manual and not game.pause.panel,
		"Close releases only card")
	game.pause.manual = false
	advance(1)
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	advance(0.25)
	check(sim.s == before and sim.speed == 2, "Background and return frame do not advance time")
	advance(0.25)
	check(sim.s.oven.left == 9.5 and sim.s.service.left == 1 and sim.s.queue[1].left == 40.5,
		"Resumed at 2x")
	game.store.load_game(sim)
	check(sim.speed == 1 and sim.s == before and not sim.s.has("speed") and Game.Sim.VERSION == 5,
		"Background save restores all simulation fields at 1x")
	print("Paused | resumed 2x | loaded 1x | oven ", sim.s.oven.left, " | service ", sim.s.service.left,
		" | waiting patience ", sim.s.queue[1].left, " | shift ", sim.s.left)


func manual_sale() -> void:
	reset(2)
	sim.s.menu = {"loaf":false, "simit":false, "pogaca":true}
	sim.s.shelf.pogaca = 2
	sim.act("open")
	sim.act("sell")
	game.sync(0)
	var before: Dictionary = sim.snapshot()
	var toggled := true
	for i in 6:
		hud.speed_btn.pressed.emit()
		toggled = toggled and sim.speed == 1 + i % 2
	check(toggled and sim.s == before and not sim.act("sell"), "Fast switches leave pending sale intact")
	var half: float = sim.s.job.duration / 4.0
	advance(half)
	var mid: Vector2 = Game.B.POSITIONS.center.lerp(Game.B.POSITIONS.counter, 0.5)
	check(game.people.baker.position.is_equal_approx(Vector3(mid.x, 0, mid.y)), "Manual walk runs at 2x")
	advance(half + 0.401)
	check(events.count("sale") == 1 and sim.s.shelf.pogaca == 1 and sim.s.cash == 311
		and sim.s.daily.cost == 5 and sim.daily_sales() == 1, "One manual pastry handoff")
	print("Manual sale | stock 2 -> ", sim.s.shelf.pogaca, " | cash 300 -> ", sim.s.cash)


func closing_boundary(rate: int) -> void:
	reset(rate)
	var s: Dictionary = sim.s
	s.shelf.loaf = 2
	sim.act("accept_bulk")
	sim.act("cashier")
	sim.act("open")
	s.left = 2.0
	advance(1.5 / rate)
	check(game.people.parcel.visible and game.people.parcel.position.z > 2.63
		and s.service.left == 0.5 and s.left == 0.5 and s.shelf.loaf == 2, "Cashier handoff in progress")
	advance(0.5 / rate)
	await process_frame
	advance(0.5)
	check(s.phase == "report" and events.count("sale") == 1 and events.count("closed") == 1
		and s.shelf.loaf == 1 and s.bulk.status == "expired" and s.daily.bulk_revenue == 0
		and s.cash == 277 and s.daily.revenue == 7 and s.daily.wages == 18 and s.daily.expenses == 12,
		"Sale precedes close, one debit per expense, pending cafe expires")
	check(sim.speed == 1 and sim.act("next") and sim.speed == 1, "Close and next day reset speed")
	print(rate, "x | cashier and closing simultaneous after ", 2.0 / rate, " frame-input seconds | ", events)


func run() -> void:
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	game.set_process(false) # All clock inputs below come from advance().
	sim.event.connect(func(code: String): events.append(code))
	check(game.store.path.begins_with("user://integration_test_"), "Isolated game save")
	print("Controlled frame inputs, maximum 0.25 s each. No wall-clock measurement.")
	for rate in [1, 2]:
		production_and_queue(rate)
		await closing_boundary(rate)
	switch_and_save()
	await pause_and_load()
	manual_sale()
	check(not game.save_error, "Valid write after last sale")
	print("CLOCK: ", "PASS" if errors == 0 else "FAIL")
	quit(int(errors > 0))
